import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

// Uploads the debug files of a release build to Shake, so crash reports of the app can be symbolicated.
//
//   dart run shake_flutter:upload_symbols --os android --app-id com.example.app
//   dart run shake_flutter:upload_symbols --os ios --app-id com.example.app
//
// Run it after `flutter build ... --split-debug-info=build/symbols`. The Android Gradle hook and the iOS scheme
// post-action do the same during the build, this command is for CI and for builds that do not use them.

const _endpointPath = '/api/2.0/crash_reporting/app_debug_file';
const _defaultEndpointUrl = 'https://api.shakebugs.com';
const _defaultSymbolsDir = 'build/symbols';
const _logPrefix = 'SHAKE_SCRIPT:';

const _usage = '''
Uploads Dart symbols, R8 mapping and dSYM files to Shake.

Usage: dart run shake_flutter:upload_symbols --os <android|ios> --app-id <id> [options]

  --os <android|ios>        Platform of the build. Required.
  --app-id <id>             Application id (Android) or bundle identifier (iOS). Required.
  --api-key <key>           Api key of the Flutter app for that platform. Defaults to the SHAKE_API_KEY environment
                            variable. Without a key nothing is uploaded.
  --symbols-dir <dir>       Directory passed to --split-debug-info. Default: $_defaultSymbolsDir.
  --mapping <file>          R8 mapping.txt. Default: the only build/app/outputs/mapping/*/mapping.txt. Android only.
  --dsym <dir>              Directory with the .dSYM bundles (or one .dSYM). Default: the only
                            build/ios/archive/*.xcarchive/dSYMs. iOS only.
  --version-name <name>     Defaults to the version name in pubspec.yaml.
  --version-code <code>     Defaults to the build number in pubspec.yaml.
  --pubspec <file>          Default: pubspec.yaml.
  --endpoint-url <url>      Default: $_defaultEndpointUrl.
  -h, --help                Shows this help.

The upload is opt-in. Apps that turn crash reporting off with Shake.setCrashReportingEnabled(false) should not run it.
''';

const _valueOptions = {
  'os',
  'app-id',
  'api-key',
  'symbols-dir',
  'mapping',
  'dsym',
  'version-name',
  'version-code',
  'pubspec',
  'endpoint-url',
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
  final appId = options['app-id'];
  if (appId == null || appId.isEmpty) {
    stderr.writeln('$_logPrefix --app-id is required.');
    return 64;
  }

  final apiKey = _nonEmpty(options['api-key']) ?? _nonEmpty(Platform.environment['SHAKE_API_KEY']);
  if (apiKey == null) {
    // No key means the app did not opt in (for example crash reporting is off), so this is not an error.
    stdout.writeln(
        '$_logPrefix no api key (--api-key or SHAKE_API_KEY), debug files are not uploaded.');
    return 0;
  }

  final version = _resolveVersion(options);
  if (version == null) {
    stderr.writeln(
        '$_logPrefix could not read the version from ${options['pubspec'] ?? 'pubspec.yaml'}. '
        'Pass --version-name and --version-code.');
    return 64;
  }

  final entries = os == 'android' ? _collectAndroidFiles(options) : _collectIosFiles(options);
  if (entries == null) return 1;
  if (entries.isEmpty) {
    stderr.writeln('$_logPrefix no debug files found, nothing to upload.');
    return 1;
  }

  stdout.writeln('$_logPrefix uploading ${entries.length} file(s) '
      '(version ${version.name}, build ${version.code}, app $appId)');
  final archive = _zip(entries);
  final endpoint = '${options['endpoint-url'] ?? _defaultEndpointUrl}$_endpointPath';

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
        '$_logPrefix debug files not uploaded. Status: ${result.status}. ${result.body}'.trim());
  } on Exception catch (e) {
    stderr.writeln('$_logPrefix debug files not uploaded: $e');
  }
  return 1;
}

String? _nonEmpty(String? value) => value == null || value.trim().isEmpty ? null : value.trim();

// Accepts `--name value` and `--name=value`.
Map<String, String> _parseArguments(List<String> arguments) {
  final options = <String, String>{};
  for (var i = 0; i < arguments.length; i++) {
    final argument = arguments[i];
    if (argument == '-h' || argument == '--help') {
      options['help'] = 'true';
      continue;
    }
    if (!argument.startsWith('--')) throw FormatException('Unexpected argument "$argument".');

    final separator = argument.indexOf('=');
    final name = argument.substring(2, separator == -1 ? argument.length : separator);
    if (!_valueOptions.contains(name)) throw FormatException('Unknown option "--$name".');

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

// Same source as Flutter: `version: <name>+<build number>` in pubspec.yaml.
_Version? _resolveVersion(Map<String, String> options) {
  var name = _nonEmpty(options['version-name']);
  var code = _nonEmpty(options['version-code']);

  if (name == null || code == null) {
    final pubspec = File(options['pubspec'] ?? 'pubspec.yaml');
    if (pubspec.existsSync()) {
      final match = RegExp(r'^version:\s*([^\s+#]+)(?:\+([^\s#]+))?', multiLine: true)
          .firstMatch(pubspec.readAsStringSync());
      name ??= match?.group(1);
      code ??= match?.group(2);
    }
  }
  return name == null || code == null ? null : _Version(name, code);
}

// Archive entry name -> file.
Map<String, File>? _collectAndroidFiles(Map<String, String> options) {
  final entries = <String, File>{};

  File? mapping;
  if (options['mapping'] != null) {
    mapping = File(options['mapping']!);
    if (!mapping.existsSync()) {
      stderr.writeln('$_logPrefix mapping file ${mapping.path} does not exist.');
      return null;
    }
  } else {
    final found = _findMappingFiles();
    if (found.length > 1) {
      stderr.writeln(
          '$_logPrefix more than one mapping.txt found (${found.map((f) => f.path).join(', ')}), '
          'pass --mapping <file>.');
      return null;
    }
    mapping = found.isEmpty ? null : found.single;
  }
  if (mapping != null) entries['mapping.txt'] = mapping;

  if (!_addDartSymbols(options, 'app.android-', entries)) return null;
  return entries;
}

// Adds the `app.<os>-<arch>.symbols` files written by --split-debug-info. False on an unusable --symbols-dir.
bool _addDartSymbols(Map<String, String> options, String prefix, Map<String, File> entries) {
  final symbolsDir = Directory(options['symbols-dir'] ?? _defaultSymbolsDir);
  if (!symbolsDir.existsSync()) {
    if (options['symbols-dir'] != null) {
      stderr.writeln('$_logPrefix symbols directory ${symbolsDir.path} does not exist.');
      return false;
    }
    stdout.writeln(
        '$_logPrefix $_defaultSymbolsDir not found. Pass --split-debug-info=<dir> to flutter build '
        'and --symbols-dir <dir> to this command to upload Dart symbols.');
    return true;
  }

  final symbols = symbolsDir
      .listSync()
      .whereType<File>()
      .where((f) => p.basename(f.path).startsWith(prefix) && f.path.endsWith('.symbols'))
      .toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  for (final file in symbols) {
    entries[p.basename(file.path)] = file;
  }
  return true;
}

// Archive entry name -> file, keeping the `Name.dSYM/...` layout the native script uploads.
Map<String, File>? _collectIosFiles(Map<String, String> options) {
  final Directory dsymRoot;
  if (options['dsym'] != null) {
    dsymRoot = Directory(options['dsym']!);
    if (!dsymRoot.existsSync()) {
      stderr.writeln('$_logPrefix dSYM directory ${dsymRoot.path} does not exist.');
      return null;
    }
  } else {
    final archives = Directory('build/ios/archive').existsSync()
        ? Directory('build/ios/archive')
            .listSync()
            .whereType<Directory>()
            .map((d) => Directory(p.join(d.path, 'dSYMs')))
            .where((d) => d.existsSync())
            .toList()
        : <Directory>[];
    if (archives.length != 1) {
      stderr.writeln(archives.isEmpty
          ? '$_logPrefix no dSYMs found in build/ios/archive/*.xcarchive. Run flutter build ipa or pass --dsym <dir>.'
          : '$_logPrefix more than one archive found in build/ios/archive, pass --dsym <dir>.');
      return null;
    }
    dsymRoot = archives.single;
  }

  final bundles = dsymRoot.path.endsWith('.dSYM')
      ? [dsymRoot]
      : dsymRoot.listSync().whereType<Directory>().where((d) => d.path.endsWith('.dSYM')).toList();
  final entries = <String, File>{};
  for (final bundle in bundles) {
    final base = p.dirname(bundle.path);
    final files = bundle.listSync(recursive: true).whereType<File>().toList()
      ..sort((a, b) => a.path.compareTo(b.path));
    for (final file in files) {
      entries[p.posix.joinAll(p.split(p.relative(file.path, from: base)))] = file;
    }
  }
  // The dSYMs resolve native frames, the Dart symbols resolve Dart frames (matched by version and build number).
  if (!_addDartSymbols(options, 'app.ios-', entries)) return null;
  return entries;
}

List<File> _findMappingFiles() {
  final root = Directory('build/app/outputs/mapping');
  if (!root.existsSync()) return [];
  return root
      .listSync()
      .whereType<Directory>()
      .map((d) => File(p.join(d.path, 'mapping.txt')))
      .where((f) => f.existsSync())
      .toList();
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
    body.add(utf8
        .encode('--$boundary\r\nContent-Disposition: form-data; name="$name"\r\n\r\n$value\r\n'));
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
      ..set(HttpHeaders.contentTypeHeader, 'multipart/form-data; boundary=$boundary')
      ..contentLength = payload.length;
    request.add(payload);

    final response = await request.close();
    final text = await utf8.decodeStream(response);
    return _UploadResult(response.statusCode, text.length > 300 ? text.substring(0, 300) : text);
  } finally {
    client.close();
  }
}

// Minimal zip writer (deflate, no zip64), so the command needs no dependencies and no zip tool.
Uint8List _zip(Map<String, File> entries) {
  final output = BytesBuilder(copy: false);
  final central = BytesBuilder(copy: false);
  final deflate = ZLibCodec(raw: true);
  const dosDate = (0 << 9) | (1 << 5) | 1; // 1980-01-01, keeps the archive reproducible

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
