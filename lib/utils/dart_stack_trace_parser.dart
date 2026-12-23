/// Frames of a stack trace, and the binaries those frames run in.
///
/// Binary images are only found in a trace that holds machine addresses,
/// where they are what the backend needs to turn those addresses into names.
class ParsedStackTrace {
  final List<Map<String, dynamic>> frames;
  final List<Map<String, dynamic>> binaryImages;

  const ParsedStackTrace(this.frames, this.binaryImages);

  static const ParsedStackTrace empty = ParsedStackTrace([], []);
}

/// Parses a Dart stack trace into frames the native SDKs understand.
///
/// Only this class knows the Dart stack trace format. A crash of another
/// runtime reaches the same native crash reporting through its own parser.
///
/// Two formats are understood:
///  - source frames, "#0 main (package:app/main.dart:10:5)", of debug builds
///    and builds that are not obfuscated.
///  - machine frames, "#00 abs 7045c58f8f virt 334f8f _kDartIsolateSnapshotInstructions+0x16e08f",
///    of release builds compiled with --split-debug-info. They are sent the way a native
///    crash is, as addresses and binary images, and resolved to names on the backend.
class DartStackTraceParser {
  static final RegExp _frame = RegExp(r'^#\d+\s+(.+?)\s+\((.+)\)$');

  /// The virtual address is not printed on every platform, an iOS trace has the absolute one only.
  static final RegExp _machineFrame = RegExp(r'^#\d+\s+abs\s+([0-9a-fA-F]+)(?:\s+virt\s+[0-9a-fA-F]+)?\s+(\S+)');
  static final RegExp _buildId = RegExp(r"build_id:\s*'([0-9a-fA-F]+)'");
  static final RegExp _os = RegExp(r'\bos:\s*(\w+)');
  static final RegExp _isolateBase = RegExp(r'isolate_dso_base:\s*([0-9a-fA-F]+)');
  static final RegExp _vmBase = RegExp(r'vm_dso_base:\s*([0-9a-fA-F]+)');
  static final RegExp _isolateInstructions = RegExp(r'isolate_instructions:\s*([0-9a-fA-F]+)');
  static final RegExp _vmInstructions = RegExp(r'vm_instructions:\s*([0-9a-fA-F]+)');

  static const String _vmSymbol = '_kDartVmSnapshotInstructions';

  static const List<String> _libraryPrefixes = [
    'dart:',
    'package:flutter/',
    'package:flutter_test/',
    'package:shake_flutter/',
  ];

  /// Parses [stackTrace] into frames.
  ///
  /// Returns no frames for a trace in a format that is not known, which stays
  /// readable only as text.
  ParsedStackTrace parse(String? stackTrace) {
    if (stackTrace == null || stackTrace.isEmpty) return ParsedStackTrace.empty;

    final lines = stackTrace.split('\n').map((line) => line.trim()).toList();

    return _parseMachineFrames(stackTrace, lines) ?? ParsedStackTrace(_parseSourceFrames(lines), const []);
  }

  List<Map<String, dynamic>> _parseSourceFrames(List<String> lines) {
    final frames = <Map<String, dynamic>>[];

    for (final line in lines) {
      final frame = _parseFrame(line);
      if (frame != null) frames.add(frame);
    }

    return frames;
  }

  /// Returns null when the trace holds no machine frames, or lacks the header that locates them.
  ParsedStackTrace? _parseMachineFrames(String stackTrace, List<String> lines) {
    final matches = lines.map(_machineFrame.firstMatch).whereType<RegExpMatch>().toList();
    if (matches.isEmpty) return null;

    final buildId = _buildId.firstMatch(stackTrace)?.group(1);
    final isolateBase = _hex(_isolateBase.firstMatch(stackTrace)?.group(1));
    final isolateInstructions = _hex(_isolateInstructions.firstMatch(stackTrace)?.group(1));
    if (buildId == null || isolateBase == null || isolateInstructions == null) return null;

    final vmBase = _hex(_vmBase.firstMatch(stackTrace)?.group(1)) ?? isolateBase;
    final vmInstructions = _hex(_vmInstructions.firstMatch(stackTrace)?.group(1)) ?? isolateInstructions;

    final imageName = _imageName(_os.firstMatch(stackTrace)?.group(1));
    final frames = <Map<String, dynamic>>[];
    final imageBases = <int>{};

    for (final match in matches) {
      final address = _hex(match.group(1));
      final symbol = match.group(2)!;
      if (address == null) continue;

      final isVm = symbol.startsWith(_vmSymbol);
      final base = isVm ? vmBase : isolateBase;

      imageBases.add(base);

      /// The symbol is the section the code lives in, not a function, so it is left out
      /// and the offset stays in the method. Naming the function is up to the backend.
      frames.add({
        'file': imageName,
        'method': symbol,
        'is_application': true,
        'object_name': imageName,
        'object_addr': base,
        'instruction_addr': address,
        'symbol_addr': isVm ? vmInstructions : isolateInstructions,
      });
    }

    if (frames.isEmpty) return null;

    final images = imageBases.map((base) => {'name': imageName, 'uuid': buildId, 'image_addr': base}).toList();

    return ParsedStackTrace(frames, images);
  }

  /// Name of the binary the Dart code is compiled into.
  String _imageName(String? os) {
    switch (os) {
      case 'ios':
      case 'macos':
        return 'App.framework/App';
      case 'windows':
        return 'app.so';
      default:
        return 'libapp.so';
    }
  }

  int? _hex(String? value) {
    return value == null ? null : int.tryParse(value, radix: 16);
  }

  Map<String, dynamic>? _parseFrame(String line) {
    final match = _frame.firstMatch(line);
    if (match == null) return null;

    final method = match.group(1)!;
    final location = match.group(2)!;
    final segments = location.split(':');

    /// A location ends with ":line:column" or ":line". Everything before that
    /// is the file, which holds a colon of its own in "package:app/main.dart".
    var file = location;
    var lineNumber = '';

    if (segments.length >= 3 && _isNumber(segments[segments.length - 1]) && _isNumber(segments[segments.length - 2])) {
      lineNumber = segments[segments.length - 2];
      file = segments.sublist(0, segments.length - 2).join(':');
    } else if (segments.length >= 2 && _isNumber(segments.last)) {
      lineNumber = segments.last;
      file = segments.sublist(0, segments.length - 1).join(':');
    }

    return {
      'file': file,
      'line': lineNumber,
      'method': method,
      'is_application': _isApplication(file),
    };
  }

  bool _isApplication(String file) {
    return !_libraryPrefixes.any((prefix) => file.startsWith(prefix));
  }

  bool _isNumber(String value) {
    return value.isNotEmpty && int.tryParse(value) != null;
  }
}
