import 'dart:io';

const refs = ['AppColors', 'AppTextStyles'];

bool _ident(int c) =>
    (c >= 65 && c <= 90) || (c >= 97 && c <= 122) || (c >= 48 && c <= 57) || c == 95 || c == 36;
bool _upper(String c) => c.codeUnitAt(0) >= 65 && c.codeUnitAt(0) <= 90;

int _match(String s, int open, String close) {
  final openCh = s[open];
  var depth = 0, inStr = false;
  var quote = '';
  for (var i = open; i < s.length; i++) {
    final c = s[i];
    if (inStr) {
      if (c == '\\') {
        i++;
      } else if (c == quote) {
        inStr = false;
      }
      continue;
    }
    if (c == '"' || c == "'") {
      inStr = true;
      quote = c;
      continue;
    }
    if (c == openCh) {
      depth++;
    } else if (c == close) {
      depth--;
      if (depth == 0) return i;
    }
  }
  return -1;
}

String strip(String src) {
  final out = StringBuffer();
  var i = 0, changed = false;
  while (i < src.length) {
    if (src.startsWith('const', i) && (i == 0 || !_ident(src.codeUnitAt(i - 1)))) {
      final j = i + 5;
      var k = j;
      while (k < src.length && (src[k] == ' ' || src[k] == '\n' || src[k] == '\r' || src[k] == '\t')) {
        k++;
      }
      if (k < src.length) {
        final ch = src[k];
        var open = -1;
        var close = '';
        if (ch == '[') {
          open = k;
          close = ']';
        } else if (_upper(ch)) {
          var m = k;
          while (m < src.length && _ident(src.codeUnitAt(m))) {
            m++;
          }
          var n = m;
          while (n < src.length && (src[n] == ' ' || src[n] == '\n')) {
            n++;
          }
          if (n < src.length && src[n] == '(') {
            open = n;
            close = ')';
          }
        }
        if (open >= 0) {
          final end = _match(src, open, close);
          if (end > open && refs.any(src.substring(open, end + 1).contains)) {
            out.write(src.substring(j, k));
            i = k;
            changed = true;
            continue;
          }
        }
      }
    }
    out.write(src[i]);
    i++;
  }
  return changed ? out.toString() : src;
}

void main() {
  var files = 0, edits = 0;
  for (final e in Directory('lib').listSync(recursive: true)) {
    if (e is! File || !e.path.endsWith('.dart')) continue;
    final src = e.readAsStringSync();
    final res = strip(src);
    files++;
    if (!identical(res, src)) {
      e.writeAsStringSync(res);
      edits++;
    }
  }
  stdout.writeln('strip_const: scanned $files files, updated $edits');
}