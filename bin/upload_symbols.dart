import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

// Uploads debug files to Shake by hand, so crash reports of the app can be symbolicated. It uploads what you give it,
// it does not look for files or read versions from your build.
//
//   dart run shake_flutter:upload_symbols --os android --app-id com.example.app --version-name 1.2.0 --version-code 4 \
//       --symbols-dir build/symbols --mapping path/to/mapping.txt
//   dart run shake_flutter:upload_symbols --os ios --app-id com.example.app --version-name 1.2.0 --version-code 4 \
//       --symbols-dir build/symbols --dsym path/to/Runner.app.dSYM
//
// Release builds can upload these files themselves: see android/upload-debug-files.gradle and ios/upload-debug-files.sh
// of this package, which run this command with the values of the build.

const _endpointPath = '/api/2.0/crash_reporting/app_debug_file';
const _defaultEndpointUrl = 'https://api.shakebugs.com';
const _logPrefix = 'SHAKE_SCRIPT:';

const _usage = '''
Uploads Dart symbols, R8 mapping and dSYM files to Shake.

Usage: dart run shake_flutter:upload_symbols --os <android|ios> --app-id <id> --version-name <name> --version-code <code> [files]

  --os <android|ios>        Platform of the build. Required.
  --app-id <id>             Application id (Android) or bundle identifier (iOS). Required.
  --version-name <name>     Version name of the build. Required.
  --version-code <code>     Version code (Android) or build number (iOS) of the build. Required.
  --api-key <key>           Api key of the Flutter app for that platform. Defaults to the SHAKE_API_KEY environment
                            variable. Without a key nothing is uploaded.
  --endpoint-url <url>      Default: $_defaultEndpointUrl.
  -h, --help                Shows this help.

Files (pass at least one):
  --symbols-dir <dir>       The directory you passed to --split-debug-info. Its app.<os>-<arch>.symbols files of the
                            platform are uploaded.
  --mapping <file>          Android: R8 mapping.txt.
  --dsym <path>             iOS: a directory with .dSYM bundles, or one .dSYM. Every dSYM in the directory is uploaded.

The upload is opt-in. Apps that turn crash reporting off with Shake.setCrashReportingEnabled(false) should not run it.
''';

const _valueOptions = {
  'os',
  'app-id',
  'api-key',
  'version-name',
  'version-code',
  'endpoint-url',
  'symbols-dir',
  'mapping',
  'dsym',
};

Future<void> main(List<String> arguments) async {
  exitCode = await _run(arguments);
}

Future<int> _run(List<String> arguments) async {
  final Map<String, String> options;
  try {
    options = _parseArguments(arguments);
  } on FormatException catch (e) {
    stderr.writeln('$_logPrefix ${e.message}\n\n$_usage');
    return 64;
  }
  if (options.containsKey('help')) {
    stdout.write(_usage);
    return 0;
  }

  final os = options['os'];
  if (os != 'android' && os != 'ios') {
    stderr.writeln('$_logPrefix --os must be android or ios.');
    return 64;
  }
  final appId = _nonEmpty(options['app-id']);
  if (appId == null) {
    stderr.writeln('$_logPrefix --app-id is required.');
    return 64;
  }

  final apiKey = _nonEmpty(options['api-key']) ??
      _nonEmpty(Platform.environment['SHAKE_API_KEY']);
  if (apiKey == null) {
    // No key means the app did not opt in (for example crash reporting is off), so this is not an error.
    stdout.writeln(
        '$_logPrefix no api key (--api-key or SHAKE_API_KEY), debug files are not uploaded.');
    return 0;
  }

  final versionName = _nonEmpty(options['version-name']);
  final versionCode = _nonEmpty(options['version-code']);
  if (versionName == null || versionCode == null) {
    stderr
        .writeln('$_logPrefix --version-name and --version-code are required.');
    return 64;
  }
  final version = _Version(versionName, versionCode);

  if (os == 'ios' && options.containsKey('mapping')) {
    stderr.writeln('$_logPrefix --mapping is for Android only.');
    return 64;
  }
  if (os == 'android' && options.containsKey('dsym')) {
    stderr.writeln('$_logPrefix --dsym is for iOS only.');
    return 64;
  }

  final entries = _collectFiles(os!, options);
  if (entries == null) return 1;
  if (entries.isEmpty) {
    stderr.writeln('$_logPrefix nothing to upload, pass --symbols-dir and '
        '${os == 'android' ? '--mapping' : '--dsym'}.');
    return 64;
  }

  stdout.writeln('$_logPrefix uploading ${entries.length} file(s) '
      '(version ${version.name}, build ${version.code}, app $appId)');
  final archive = _zip(entries);
  final endpoint =
      '${options['endpoint-url'] ?? _defaultEndpointUrl}$_endpointPath';

  try {
    final result = await _upload(
      endpoint: endpoint,
      apiKey: apiKey,
      os: os == 'android' ? 'Android' : 'iOS',
      appId: appId,
      version: version,
      archive: archive,
    );
    if (result.status == 200) {
      stdout.writeln('$_logPrefix debug files uploaded successfully.');
      return 0;
    }
    stderr.writeln(
        '$_logPrefix debug files not uploaded. Status: ${result.status}. ${result.body}'
            .trim());
  } on Exception catch (e) {
    stderr.writeln('$_logPrefix debug files not uploaded: $e');
  }
  return 1;
}

String? _nonEmpty(String? value) =>
    value == null || value.trim().isEmpty ? null : value.trim();

// Accepts `--name value` and `--name=value`.
Map<String, String> _parseArguments(List<String> arguments) {
  final options = <String, String>{};
  for (var i = 0; i < arguments.length; i++) {
    final argument = arguments[i];
    if (argument == '-h' || argument == '--help') {
      options['help'] = 'true';
      continue;
    }
    if (!argument.startsWith('--'))
      throw FormatException('Unexpected argument "$argument".');

    final separator = argument.indexOf('=');
    final name =
        argument.substring(2, separator == -1 ? argument.length : separator);
    if (!_valueOptions.contains(name))
      throw FormatException('Unknown option "--$name".');

    if (separator != -1) {
      options[name] = argument.substring(separator + 1);
    } else if (i + 1 < arguments.length) {
      options[name] = arguments[++i];
    } else {
      throw FormatException('Option "--$name" needs a value.');
    }
  }
  return options;
}

class _Version {
  _Version(this.name, this.code);

  final String name;
  final String code;
}

// Archive entry name -> file. Null (after printing why) when a given file or directory is unusable.
Map<String, File>? _collectFiles(String os, Map<String, String> options) {
  final entries = <String, File>{};

  final mapping = options['mapping'];
  if (mapping != null) {
    final file = File(mapping);
    if (!file.existsSync()) {
      stderr.writeln('$_logPrefix mapping file $mapping does not exist.');
      return null;
    }
    entries['mapping.txt'] = file;
  }

  final dsym = options['dsym'];
  if (dsym != null && !_addDsyms(dsym, entries)) return null;

  final symbolsDir = options['symbols-dir'];
  if (symbolsDir != null &&
      !_addDartSymbols(
          symbolsDir, os == 'android' ? 'app.android-' : 'app.ios-', entries)) {
    return null;
  }
  return entries;
}

// Adds the `app.<os>-<arch>.symbols` files written by --split-debug-info. False on an unusable directory.
bool _addDartSymbols(String dir, String prefix, Map<String, File> entries) {
  final symbolsDir = Directory(dir);
  if (!symbolsDir.existsSync()) {
    stderr.writeln('$_logPrefix symbols directory $dir does not exist.');
    return false;
  }
  final symbols = symbolsDir
      .listSync()
      .whereType<File>()
      .where((f) =>
          p.basename(f.path).startsWith(prefix) && f.path.endsWith('.symbols'))
      .toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  for (final file in symbols) {
    entries[p.basename(file.path)] = file;
  }
  return true;
}

// Adds every file of every .dSYM bundle, keeping the `Name.dSYM/...` layout. False on an unusable path.
bool _addDsyms(String path, Map<String, File> entries) {
  final root = Directory(path);
  if (!root.existsSync()) {
    stderr.writeln('$_logPrefix dSYM path $path does not exist.');
    return false;
  }
  final bundles = path.endsWith('.dSYM')
      ? [root]
      : root
          .listSync()
          .whereType<Directory>()
          .where((d) => d.path.endsWith('.dSYM'))
          .toList();
  if (bundles.isEmpty) {
    stderr.writeln('$_logPrefix no .dSYM bundles in $path.');
    return false;
  }
  for (final bundle in bundles) {
    final base = p.dirname(bundle.path);
    final files = bundle.listSync(recursive: true).whereType<File>().toList()
      ..sort((a, b) => a.path.compareTo(b.path));
    for (final file in files) {
      entries[p.posix.joinAll(p.split(p.relative(file.path, from: base)))] =
          file;
    }
  }
  return true;
}

class _UploadResult {
  _UploadResult(this.status, this.body);

  final int status;
  final String body;
}

Future<_UploadResult> _upload({
  required String endpoint,
  required String apiKey,
  required String os,
  required String appId,
  required _Version version,
  required Uint8List archive,
}) async {
  final boundary = '----ShakeBoundary${DateTime.now().microsecondsSinceEpoch}';
  final body = BytesBuilder(copy: false);

  void field(String name, String value) {
    body.add(utf8.encode(
        '--$boundary\r\nContent-Disposition: form-data; name="$name"\r\n\r\n$value\r\n'));
  }

  field('app_version_name', version.name);
  field('app_version_code', version.code);
  body.add(utf8.encode(
      '--$boundary\r\nContent-Disposition: form-data; name="file"; filename="debug-files.zip"\r\n'
      'Content-Type: application/zip\r\n\r\n'));
  body.add(archive);
  body.add(utf8.encode('\r\n--$boundary--\r\n'));
  final payload = body.takeBytes();

  final client = HttpClient();
  try {
    final request = await client.postUrl(Uri.parse(endpoint));
    request.headers
      ..set('X-API-KEY', apiKey)
      ..set('X-OS', os)
      ..set('X-PLATFORM', 'Flutter')
      ..set('X-APP-ID', appId)
      ..set(HttpHeaders.contentTypeHeader,
          'multipart/form-data; boundary=$boundary')
      ..contentLength = payload.length;
    request.add(payload);

    final response = await request.close();
    final text = await utf8.decodeStream(response);
    return _UploadResult(
        response.statusCode, text.length > 300 ? text.substring(0, 300) : text);
  } finally {
    client.close();
  }
}

// Minimal zip writer (deflate, no zip64), so the command needs no dependencies and no zip tool.
Uint8List _zip(Map<String, File> entries) {
  final output = BytesBuilder(copy: false);
  final central = BytesBuilder(copy: false);
  final deflate = ZLibCodec(raw: true);
  const dosDate =
      (0 << 9) | (1 << 5) | 1; // 1980-01-01, keeps the archive reproducible

  var count = 0;
  entries.forEach((name, file) {
    final data = file.readAsBytesSync();
    final compressed = Uint8List.fromList(deflate.encode(data));
    final crc = _crc32(data);
    final nameBytes = utf8.encode(name);
    final offset = output.length;

    final local = ByteData(30)
      ..setUint32(0, 0x04034b50, Endian.little)
      ..setUint16(4, 20, Endian.little)
      ..setUint16(6, 0x0800, Endian.little) // UTF-8 names
      ..setUint16(8, 8, Endian.little)
      ..setUint16(10, 0, Endian.little)
      ..setUint16(12, dosDate, Endian.little)
      ..setUint32(14, crc, Endian.little)
      ..setUint32(18, compressed.length, Endian.little)
      ..setUint32(22, data.length, Endian.little)
      ..setUint16(26, nameBytes.length, Endian.little)
      ..setUint16(28, 0, Endian.little);
    output
      ..add(local.buffer.asUint8List())
      ..add(nameBytes)
      ..add(compressed);

    final header = ByteData(46)
      ..setUint32(0, 0x02014b50, Endian.little)
      ..setUint16(4, 20, Endian.little)
      ..setUint16(6, 20, Endian.little)
      ..setUint16(8, 0x0800, Endian.little)
      ..setUint16(10, 8, Endian.little)
      ..setUint16(12, 0, Endian.little)
      ..setUint16(14, dosDate, Endian.little)
      ..setUint32(16, crc, Endian.little)
      ..setUint32(20, compressed.length, Endian.little)
      ..setUint32(24, data.length, Endian.little)
      ..setUint16(28, nameBytes.length, Endian.little)
      ..setUint32(42, offset, Endian.little);
    central
      ..add(header.buffer.asUint8List())
      ..add(nameBytes);
    count++;
  });

  final centralOffset = output.length;
  final centralBytes = central.takeBytes();
  output.add(centralBytes);

  final end = ByteData(22)
    ..setUint32(0, 0x06054b50, Endian.little)
    ..setUint16(8, count, Endian.little)
    ..setUint16(10, count, Endian.little)
    ..setUint32(12, centralBytes.length, Endian.little)
    ..setUint32(16, centralOffset, Endian.little);
  output.add(end.buffer.asUint8List());
  return output.takeBytes();
}

final List<int> _crcTable = List<int>.generate(256, (n) {
  var c = n;
  for (var k = 0; k < 8; k++) {
    c = (c & 1) != 0 ? 0xedb88320 ^ (c >> 1) : c >> 1;
  }
  return c;
});

int _crc32(List<int> data) {
  var crc = 0xffffffff;
  for (final byte in data) {
    crc = _crcTable[(crc ^ byte) & 0xff] ^ (crc >> 8);
  }
  return crc ^ 0xffffffff;
}
