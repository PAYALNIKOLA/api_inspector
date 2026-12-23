/// Best-effort source location extracted from a Dart stack trace.
class CallSiteInfo {
  const CallSiteInfo({
    this.file,
    this.function,
    this.line,
    this.frames = const <String>[],
  });

  final String? file;
  final String? function;
  final int? line;
  final List<String> frames;

  factory CallSiteInfo.capture({StackTrace? stackTrace}) {
    final trace = (stackTrace ?? StackTrace.current).toString();
    final frames = trace
        .split('\n')
        .map((line) => line.trim())
        .where(
          (line) =>
              line.isNotEmpty &&
              !line.contains('api_inspector') &&
              !line.contains('package:http/') &&
              !line.contains('dart:async'),
        )
        .take(30)
        .toList(growable: false);

    if (frames.isEmpty) return const CallSiteInfo();

    final first = frames.first;
    final match = RegExp(r'(.+)\s+\((.+):(\d+):(\d+)\)$').firstMatch(first);
    if (match == null) return CallSiteInfo(frames: frames);

    return CallSiteInfo(
      function: match.group(1),
      file: match.group(2),
      line: int.tryParse(match.group(3)!),
      frames: frames,
    );
  }
}
