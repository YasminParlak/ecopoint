import 'dart:io';

void main() {
  final re = RegExp(r'Widget\s+build\s*\(\s*BuildContext\s+context\s*\)\s*\{');
  var files = 0, edits = 0;
  for (final e in Directory('lib').listSync(recursive: true)) {
    if (e is! File || !e.path.endsWith('.dart')) continue;
    final src = e.readAsStringSync();
    var count = 0;
    final res = src.replaceAllMapped(re, (m) {
      count++;
      return '${m[0]}\n    Theme.of(context);';
    });
    files++;
    if (count > 0) {
      e.writeAsStringSync(res);
      edits++;
    }
  }
  stdout.writeln('theme_deps: scanned $files files, patched $edits');
}