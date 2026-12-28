// Copyright (c) 2026 ROKCT INTELLIGENCE (PTY) LTD
//
// This program is free software: you can redistribute it and/or modify
// it under the terms of the GNU Affero General Public License as published
// by the Free Software Foundation, version 3.
//
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
// GNU Affero General Public License for more details.
//
// You should have received a copy of the GNU Affero General Public License
// along with this program. If not, see <https://www.gnu.org/licenses/>.

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:url_launcher/url_launcher.dart' as launcher;

import 'package:base_sdk/src/services/app_helpers.dart';
import 'package:base_sdk/src/services/tr_keys.dart';

import 'viewer_words.dart';

/// Shows Markdown the way it is meant to read, for any app's messages and
/// pages (queue items 162 and 295; first built in the Sticks app, Ray 2026-11-08: "If a file is MD
/// can't we give ability to open it formated?"): headings,
/// bold, italics, strikethrough, code (with a copy button), lists, quotes,
/// rules and tables. Links, web and email addresses and phone numbers can
/// be tapped. Anything it doesn't know shows as plain text.
class AppMarkdown extends StatelessWidget {
  final String text;

  /// Body text size; chat bubbles use a smaller one.
  final double fontSize;

  /// Whether the text can be selected. Off in chat bubbles, where a
  /// selection area would fight the list's own taps and scrolling.
  final bool selectable;

  /// Whether a single line break stays a line break, as people expect in a
  /// chat, instead of joining the lines into one paragraph.
  final bool keepLineBreaks;

  /// Told the words selected, while [selectable] (Quote uses it).
  final ValueChanged<String>? onSelected;

  /// When set, a file path in the words (bots/x/report.pdf, ~/notes.md) is
  /// a link, and tapping it calls this with the path (Ray, 2026-11-09: a
  /// Stick wrote a path instead of attaching the file).
  final ValueChanged<String>? onPath;

  /// The app's own word reader; base's getTranslation by default.
  final String Function(String key)? translate;
  const AppMarkdown(this.text,
      {super.key, this.fontSize = 14, this.selectable = true, this.keepLineBreaks = false, this.onSelected, this.onPath, this.translate});

  /// [onPath] while this widget's spans are made (build is synchronous).
  static ValueChanged<String>? _pathTap;

  /// A file path: at least one folder and a file ending, as a Stick writes
  /// one. Web addresses are matched before it.
  static const _path = r'((?<![\w/.:@-])(?:~/|/)?(?:[\w.-]+/)+[\w.-]*\w\.[a-z0-9]{1,6}(?![\w/]))';

  /// Whether [s] (the words of a code span) is a file path.
  /// Inside code a name may have spaces in it.
  static bool isPath(String s) => RegExp(r'^(?:~/|/)?(?:[^/\s`][^/`]*/)+[^/`]*\w\.[a-z0-9]{1,6}$', caseSensitive: false).hasMatch(s.trim());

  static TextSpan _pathLink(String words, String path, [TextStyle? style]) {
    final on = _pathTap;
    final tap = on == null ? null : (TapGestureRecognizer()..onTap = () => on(path));
    if (tap != null) lastHref[tap] = 'file:$path';
    return TextSpan(text: words, style: (style ?? const TextStyle()).copyWith(decoration: on == null ? null : TextDecoration.underline), recognizer: tap);
  }

  /// The words of [text] without the Markdown marks, as they read on screen:
  /// for reading aloud, copying the words and quoting.
  static String plainText(String text) {
    final out = <String>[];
    for (final raw in text.replaceAll('\r\n', '\n').split('\n')) {
      var l = raw.trimRight();
      if (RegExp(r'^\s*```').hasMatch(l) || RegExp(r'^\s*(-{3,}|\*{3,}|_{3,})\s*$').hasMatch(l)) continue;
      if (RegExp(r'^\s*\|?[\s:|-]+\|?\s*$').hasMatch(l) && l.contains('-') && l.contains('|')) continue;
      l = l
          .replaceFirst(RegExp(r'^\s*#{1,6}\s+'), '')
          .replaceFirst(RegExp(r'^\s*>\s?'), '')
          .replaceFirstMapped(RegExp(r'^(\s*)([-*+])\s+(\[[ xX]\]\s+)?'), (m) => m[1]!)
          .replaceAllMapped(RegExp(r'\[([^\]]+)\]\([^)]+\)'), (m) => m[1]!)
          .replaceAllMapped(RegExp(r'(\*\*|__|~~)(.+?)\1'), (m) => m[2]!)
          .replaceAllMapped(RegExp(r'`([^`]+)`'), (m) => m[1]!)
          .replaceAllMapped(RegExp(r'(?<![\w*])\*([^*\s][^*]*)\*(?![\w*])'), (m) => m[1]!)
          .replaceAllMapped(RegExp(r'(?<!\w)_([^_\s][^_]*)_(?!\w)'), (m) => m[1]!);
      if (l.trimLeft().startsWith('|')) {
        l = l.trim().replaceAll(RegExp(r'^\||\|$'), '').split('|').map((c) => c.trim()).join('  ');
      }
      out.add(l);
    }
    return out.join('\n').replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();
  }

  /// Whether a file is Markdown, by its name or type.
  static bool isMarkdown(String name, String type) {
    final n = name.toLowerCase();
    return type == 'text/markdown' || type == 'text/x-markdown' || n.endsWith('.md') || n.endsWith('.markdown');
  }

  @override
  Widget build(BuildContext context) {
    _pathTap = onPath;
    try {
      return _build(context);
    } finally {
      _pathTap = null;
    }
  }

  Widget _build(BuildContext context) {
    final theme = Theme.of(context);
    final t = translate ?? AppHelpers.getTranslation;
    final base = theme.textTheme.bodyMedium!.copyWith(fontSize: fontSize, height: 1.4);
    final soft = base.color?.withValues(alpha: .7);
    final codeBg = theme.colorScheme.onSurface.withValues(alpha: .07);
    final out = <Widget>[];
    final lines = text.replaceAll('\r\n', '\n').split('\n');
    var i = 0;
    final para = <String>[];

    void flush() {
      if (para.isEmpty) return;
      out.add(_gap(Text.rich(_inline(para.join(keepLineBreaks ? '\n' : ' '), base, codeBg))));
      para.clear();
    }

    while (i < lines.length) {
      final raw = lines[i];
      final line = raw.trim();
      if (line.isEmpty) {
        flush();
        i++;
        continue;
      }
      // Code block.
      if (line.startsWith('```')) {
        flush();
        final code = <String>[];
        i++;
        while (i < lines.length && !lines[i].trim().startsWith('```')) {
          code.add(lines[i]);
          i++;
        }
        i++;
        final source = code.join('\n');
        out.add(_gap(Stack(children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(10, 10, 36, 10),
            decoration: BoxDecoration(color: codeBg, borderRadius: BorderRadius.circular(8)),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Text(source, style: base.copyWith(fontFamily: 'monospace', fontSize: 12.5)),
            ),
          ),
          if (source.trim().isNotEmpty)
            Positioned(
              top: 0,
              right: 0,
              child: Builder(
                builder: (ctx) => IconButton(
                  key: const ValueKey('markdown.copy_code'),
                  tooltip: t(TrKeys.copyCode),
                  visualDensity: VisualDensity.compact,
                  iconSize: 16,
                  icon: Icon(Icons.copy_rounded, color: soft),
                  onPressed: () async {
                    final m = ScaffoldMessenger.maybeOf(ctx);
                    await Clipboard.setData(ClipboardData(text: source));
                    m?.showSnackBar(SnackBar(content: Text(t(ViewerWords.copied))));
                  },
                ),
              ),
            ),
        ])));
        continue;
      }
      // Heading.
      final h = RegExp(r'^(#{1,6})\s+(.*)$').firstMatch(line);
      if (h != null) {
        flush();
        final level = h.group(1)!.length;
        final size = const [22.0, 19.0, 17.0, 15.5, 14.5, 14.0][level - 1];
        out.add(Padding(
          padding: EdgeInsets.only(top: out.isEmpty ? 0 : 8, bottom: 6),
          child: Text.rich(_inline(h.group(2)!, base.copyWith(fontSize: size, fontWeight: FontWeight.w700, height: 1.25), codeBg)),
        ));
        i++;
        continue;
      }
      // Rule.
      if (RegExp(r'^(-{3,}|\*{3,}|_{3,})$').hasMatch(line)) {
        flush();
        out.add(const Divider(height: 20));
        i++;
        continue;
      }
      // Table: a row of pipes followed by a |---| line.
      if (line.startsWith('|') && i + 1 < lines.length && RegExp(r'^\|?[\s:|-]+\|?$').hasMatch(lines[i + 1].trim()) && lines[i + 1].contains('-')) {
        flush();
        List<String> cells(String l) {
          var s = l.trim();
          if (s.startsWith('|')) s = s.substring(1);
          if (s.endsWith('|')) s = s.substring(0, s.length - 1);
          return s.split('|').map((c) => c.trim()).toList();
        }

        final head = cells(line);
        final rows = <List<String>>[];
        i += 2;
        while (i < lines.length && lines[i].trim().startsWith('|')) {
          rows.add(cells(lines[i]));
          i++;
        }
        final n = head.length;
        TableRow row(List<String> c, {bool bold = false}) => TableRow(children: [
              for (var k = 0; k < n; k++)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  child: Text.rich(_inline(k < c.length ? c[k] : '', bold ? base.copyWith(fontWeight: FontWeight.w700) : base, codeBg)),
                ),
            ]);
        out.add(_gap(SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Table(
            defaultColumnWidth: const IntrinsicColumnWidth(),
            border: TableBorder.all(color: theme.dividerColor, width: .6),
            children: [row(head, bold: true), for (final r in rows) row(r)],
          ),
        )));
        continue;
      }
      // Quote.
      if (line.startsWith('>')) {
        flush();
        final q = <String>[];
        while (i < lines.length && lines[i].trim().startsWith('>')) {
          q.add(lines[i].trim().substring(1).trim());
          i++;
        }
        out.add(_gap(Container(
          padding: const EdgeInsets.only(left: 10),
          decoration: BoxDecoration(border: Border(left: BorderSide(color: theme.dividerColor, width: 3))),
          child: Text.rich(_inline(q.join(' '), base.copyWith(color: soft), codeBg)),
        )));
        continue;
      }
      // List item.
      final li = RegExp(r'^(\s*)([-*+]|\d+[.)])\s+(.*)$').firstMatch(raw);
      if (li != null) {
        flush();
        final depth = (li.group(1)!.replaceAll('\t', '  ').length ~/ 2).clamp(0, 4);
        final mark = li.group(2)!;
        var body = li.group(3)!;
        String bullet = RegExp(r'\d').hasMatch(mark) ? mark : '•';
        final box = RegExp(r'^\[( |x|X)\]\s+').firstMatch(body);
        if (box != null) {
          bullet = box.group(1)!.trim().isEmpty ? '☐' : '☑';
          body = body.substring(box.end);
        }
        out.add(Padding(
          padding: EdgeInsets.only(left: 4 + depth * 16.0, bottom: 3),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(width: 22, child: Text(bullet, style: base)),
            Expanded(child: Text.rich(_inline(body, base, codeBg))),
          ]),
        ));
        i++;
        continue;
      }
      para.add(line);
      i++;
    }
    flush();
    if (out.isNotEmpty) {
      final last = out.removeLast();
      // No trailing gap under the last block.
      out.add(last is Padding && last.padding == const EdgeInsets.only(bottom: 10) ? last.child! : last);
    }
    final body = Column(
      key: const ValueKey('markdown'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: out,
    );
    if (!selectable) return body;
    final told = onSelected;
    return SelectionArea(
      onSelectionChanged: told == null ? null : (c) => told(c?.plainText ?? ''),
      child: body,
    );
  }

  static Widget _gap(Widget w) => Padding(padding: const EdgeInsets.only(bottom: 10), child: w);

  /// Where each link goes, for tests.
  @visibleForTesting
  static final lastHref = Expando<String>();

  /// [_inline] for tests.
  @visibleForTesting
  static TextSpan inlineForTest(String s, {ValueChanged<String>? onPath}) {
    _pathTap = onPath;
    try {
      return _inline(s, const TextStyle(), const Color(0x00000000));
    } finally {
      _pathTap = null;
    }
  }

  /// An email address, as written in a message. It starts only where a
  /// run of address characters starts, so a long blob (base64, hex) in a
  /// message is read once, not once per character.
  static const _email = r'((?<![a-z0-9._%+-])[a-z0-9._%+-]+@[a-z0-9-]+(?:\.[a-z0-9-]+)*\.[a-z]{2,})';

  /// A web address written without http, as WhatsApp links it: one or more
  /// labels and a known ending (example.co.za, www.shop.example.com:8080/a),
  /// with an optional port and path. Only known endings, so a file name such
  /// as setup.py or notes.md stays text.
  static const _domain = r'((?<![\w@./-])(?:[a-z0-9](?:[a-z0-9-]*[a-z0-9])?\.)+'
      r'(?:com|net|org|info|biz|io|co|ai|app|dev|me|tv|us|uk|za|africa|joburg|capetown|durban|edu|gov|mil|int|eu|de|fr|nl|be|ch|it|es|pt|ie|se|no|dk|fi|pl|au|nz|ca|in|jp|cn|hk|sg|ae|ru|br|mx|ng|ke|gh|tz|zw|bw|na|sz|ls|mz|zm|ug|rw|eg|ma|online|site|store|shop|tech|xyz|cloud|page|link|news|blog|live|email|services|agency|digital|website)'
      r'(?::\d{2,5})?(?:/[^\s<>()\[\]]*[^\s<>()\[\].,;:!?])?(?![\w@-]))';

  /// Something that may be a phone number: digits with spaces, dashes or
  /// brackets, perhaps starting + or (, like (082) 898-3968. [_inline] checks it before linking it.
  static const _phone = r'((?<![\w+/.(-])(?:\+|\()?\d[\d ()-]{7,18}\d(?![\w-]))';

  /// A link's words, underlined. Web, mail and phone links open outside the
  /// app; anything else stays text.
  static TextSpan _link(String words, Uri? url) {
    final safe = url != null && const ['http', 'https', 'mailto', 'tel'].contains(url.scheme);
    final tap = safe ? (TapGestureRecognizer()..onTap = () => launcher.launchUrl(url, mode: launcher.LaunchMode.externalApplication)) : null;
    if (tap != null) lastHref[tap] = url.toString();
    return TextSpan(text: words, style: const TextStyle(decoration: TextDecoration.underline), recognizer: tap);
  }

  /// Bold, italics, code, struck-out words and links inside a line. Links
  /// are found as WhatsApp finds them: written as links, web addresses with
  /// or without http, email addresses and phone numbers.
  static TextSpan _inline(String s, TextStyle style, Color codeBg) {
    final spans = <InlineSpan>[];
    final re = RegExp(
      r'(`[^`]+`)|(\*\*[^*]+\*\*|__[^_]+__)|(\*[^*\s][^*]*\*|_[^_\s][^_]*_)|(\[[^\]]+\]\([^)]+\))|(~~[^~]+~~)'
      r'|(https?://[^\s<>()\[\]]+[^\s<>()\[\].,;:!?])'
      '|$_email|$_domain|$_phone|$_path',
      caseSensitive: false,
    );
    var at = 0;
    for (final m in re.allMatches(s)) {
      if (m.start > at) spans.add(TextSpan(text: s.substring(at, m.start)));
      final t = m.group(0)!;
      if (m.group(1) != null) {
        final code = t.substring(1, t.length - 1);
        final look = TextStyle(fontFamily: 'monospace', fontSize: (style.fontSize ?? 14) - 1, backgroundColor: codeBg);
        spans.add(_pathTap != null && isPath(code) ? _pathLink(code, code.trim(), look) : TextSpan(text: code, style: look));
      } else if (m.group(2) != null) {
        spans.add(TextSpan(children: [_inline(t.substring(2, t.length - 2), const TextStyle(), codeBg)], style: const TextStyle(fontWeight: FontWeight.w700)));
      } else if (m.group(3) != null) {
        spans.add(TextSpan(children: [_inline(t.substring(1, t.length - 1), const TextStyle(), codeBg)], style: const TextStyle(fontStyle: FontStyle.italic)));
      } else if (m.group(5) != null) {
        spans.add(TextSpan(children: [_inline(t.substring(2, t.length - 2), const TextStyle(), codeBg)], style: const TextStyle(decoration: TextDecoration.lineThrough)));
      } else if (m.group(6) != null) {
        spans.add(_link(t, Uri.tryParse(t)));
      } else if (m.group(7) != null) {
        spans.add(_link(t, Uri(scheme: 'mailto', path: t)));
      } else if (m.group(8) != null) {
        spans.add(_link(t, Uri.tryParse('https://$t')));
      } else if (m.group(10) != null) {
        spans.add(_pathTap != null ? _pathLink(t, t) : TextSpan(text: t));
      } else if (m.group(9) != null) {
        final digits = t.replaceAll(RegExp(r'[^\d]'), '');
        final plus = t.startsWith('+');
        // A phone number as WhatsApp sees one: starting + or 0, 9 to 15
        // digits. Anything else (a date, an amount, an ID) stays text.
        final phone = (plus || t.replaceFirst('(', '').startsWith('0')) && digits.length >= 9 && digits.length <= 15;
        spans.add(phone ? _link(t, Uri(scheme: 'tel', path: '${plus ? '+' : ''}$digits')) : TextSpan(text: t));
      } else {
        final close = t.indexOf('](');
        spans.add(_link(t.substring(1, close), Uri.tryParse(t.substring(close + 2, t.length - 1).trim())));
      }
      at = m.end;
    }
    if (at < s.length) spans.add(TextSpan(text: s.substring(at)));
    return TextSpan(style: style, children: spans);
  }
}
