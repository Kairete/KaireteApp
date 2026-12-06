import 'dart:convert';

/// Prefer XenForo's rendered HTML; safely render common inline BBCode
/// when only the original message is available.
class ContentMarkup {
  ContentMarkup._();

  static final _tags = RegExp(
    r'\[(\/?)(b|i|u|s|color|size|url|quote|code|icode|user)(?:=([^\]\r\n]*))?\]',
    caseSensitive: false,
  );
  static const _escape = HtmlEscape();

  static String resolve(String? html, String? message) {
    if (html != null && html.trim().isNotEmpty) return html;
    return fromBbCode(message ?? '');
  }

  /// Plain previews are cleaned before truncation; attachments have their own UI.
  static String preview(String text) => text
      .replaceAll(RegExp(r'\[(attach|img|media|spoiler|ispoiler)(?:[=\s][^\]]*)?\].*?\[/\1\]', caseSensitive: false, dotAll: true), ' ')
      .replaceAll(RegExp(r'\[(attach|img|media|spoiler|ispoiler)(?:[=\s][^\]]*)?\][\s\S]*(String text) => _tags.hasMatch(text);

  static String fromBbCode(String text) {
    final out = StringBuffer();
    final stack = <({String name, String close})>[];
    var offset = 0;
    for (final m in _tags.allMatches(text)) {
      out.write(_plain(text.substring(offset, m.start)));
      offset = m.end;
      final name = m.group(2)!.toLowerCase();
      final closing = m.group(1) == '/';
      final arg = (m.group(3) ?? '').trim().replaceAll(RegExp(r'^["\x27]|["\x27]$'), '');
      if (closing) {
        if (stack.isNotEmpty && stack.last.name == name) {
          out.write(stack.removeLast().close);
        } else {
          out.write(_plain(m.group(0)!));
        }
        continue;
      }
      String? open;
      String? close;
      switch (name) {
        case 'b': open = '<strong>'; close = '</strong>'; break;
        case 'i': open = '<em>'; close = '</em>'; break;
        case 'u': open = '<u>'; close = '</u>'; break;
        case 's': open = '<s>'; close = '</s>'; break;
        case 'quote': open = '<blockquote>'; close = '</blockquote>'; break;
        case 'code': open = '<pre>'; close = '</pre>'; break;
        case 'icode': open = '<code>'; close = '</code>'; break;
        case 'user': open = '<span>@'; close = '</span>'; break;
        case 'color':
          if (RegExp(r'^(#[0-9a-f]{3}|#[0-9a-f]{6}|[a-z]{3,20})$', caseSensitive: false).hasMatch(arg)) {
            open = '<span style="color:' + _escape.convert(arg) + '">'; close = '</span>';
          }
          break;
        case 'size':
          final n = int.tryParse(arg.replaceFirst(RegExp(r'px$', caseSensitive: false), ''));
          if (n != null) {
            final px = (n <= 7 ? 8 + n * 3 : n).clamp(8, 36);
            open = '<span style="font-size:' + px.toString() + 'px">'; close = '</span>';
          }
          break;
        case 'url':
          final uri = Uri.tryParse(arg);
          if (uri != null && (uri.scheme == 'https' || uri.scheme == 'http') && uri.host.isNotEmpty) {
            open = '<a href="' + _escape.convert(arg) + '">'; close = '</a>';
          }
          break;
      }
      if (open == null || close == null) {
        out.write(_plain(m.group(0)!));
      } else {
        out.write(open);
        stack.add((name: name, close: close));
      }
    }
    out.write(_plain(text.substring(offset)));
    for (final item in stack.reversed) {
      out.write(item.close);
    }
    return out.toString();
  }

  static String _plain(String value) =>
      _escape.convert(value).replaceAll('\r\n', '\n').replaceAll('\n', '<br>');
}
, caseSensitive: false), '')
      .replaceAll(RegExp(r'\[/?(?:b|i|u|s|size|color|font|url|quote|code|icode|user|list|left|right|center|indent|heading|table|tr|td|th|hr|attach|img|media|spoiler|ispoiler|\*)(?:[=\s][^\]]*)?\]', caseSensitive: false), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  static bool hasBbCode(String text) => _tags.hasMatch(text);

  static String fromBbCode(String text) {
    final out = StringBuffer();
    final stack = <({String name, String close})>[];
    var offset = 0;
    for (final m in _tags.allMatches(text)) {
      out.write(_plain(text.substring(offset, m.start)));
      offset = m.end;
      final name = m.group(2)!.toLowerCase();
      final closing = m.group(1) == '/';
      final arg = (m.group(3) ?? '').trim().replaceAll(RegExp(r'^["\x27]|["\x27]$'), '');
      if (closing) {
        if (stack.isNotEmpty && stack.last.name == name) {
          out.write(stack.removeLast().close);
        } else {
          out.write(_plain(m.group(0)!));
        }
        continue;
      }
      String? open;
      String? close;
      switch (name) {
        case 'b': open = '<strong>'; close = '</strong>'; break;
        case 'i': open = '<em>'; close = '</em>'; break;
        case 'u': open = '<u>'; close = '</u>'; break;
        case 's': open = '<s>'; close = '</s>'; break;
        case 'quote': open = '<blockquote>'; close = '</blockquote>'; break;
        case 'code': open = '<pre>'; close = '</pre>'; break;
        case 'icode': open = '<code>'; close = '</code>'; break;
        case 'user': open = '<span>@'; close = '</span>'; break;
        case 'color':
          if (RegExp(r'^(#[0-9a-f]{3}|#[0-9a-f]{6}|[a-z]{3,20})$', caseSensitive: false).hasMatch(arg)) {
            open = '<span style="color:' + _escape.convert(arg) + '">'; close = '</span>';
          }
          break;
        case 'size':
          final n = int.tryParse(arg.replaceFirst(RegExp(r'px$', caseSensitive: false), ''));
          if (n != null) {
            final px = (n <= 7 ? 8 + n * 3 : n).clamp(8, 36);
            open = '<span style="font-size:' + px.toString() + 'px">'; close = '</span>';
          }
          break;
        case 'url':
          final uri = Uri.tryParse(arg);
          if (uri != null && (uri.scheme == 'https' || uri.scheme == 'http') && uri.host.isNotEmpty) {
            open = '<a href="' + _escape.convert(arg) + '">'; close = '</a>';
          }
          break;
      }
      if (open == null || close == null) {
        out.write(_plain(m.group(0)!));
      } else {
        out.write(open);
        stack.add((name: name, close: close));
      }
    }
    out.write(_plain(text.substring(offset)));
    for (final item in stack.reversed) {
      out.write(item.close);
    }
    return out.toString();
  }

  static String _plain(String value) =>
      _escape.convert(value).replaceAll('\r\n', '\n').replaceAll('\n', '<br>');
}
