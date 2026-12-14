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

import 'package:flutter/material.dart';
import 'package:remixicon/remixicon.dart';

import '../../services/app_helpers.dart';
import '../../services/tr_keys.dart';
import '../../services/whats_new.dart';
import 'app_sheet.dart';

/// "What's new in <version>": shown once after an update, from the note the
/// release packed into this build ([WhatsNew]). Opened by the splash page
/// when it hands over to the main screen. Drawn on the shared sheet (Ray,
/// 2026-11-29), with the note's markdown bullets and **bold** shown as
/// formatting instead of raw stars.
class WhatsNewSheet extends StatelessWidget {
  final WhatsNewNote note;
  const WhatsNewSheet({super.key, required this.note});

  static Future<void> show(BuildContext context, WhatsNewNote note) =>
      showAppSheet<void>(context, (_) => WhatsNewSheet(note: note), scroll: false);

  /// Shows the note when this version has one the person has not seen.
  static Future<void> maybeShow(BuildContext context) async {
    final note = await WhatsNew.due() ?? await WhatsNew.serverDue();
    if (note == null || !context.mounted) return;
    await show(context, note);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppHelpers.getTranslation;
    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.75),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            key: const ValueKey('whats_new_sheet'),
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppSheetHead(icon: RemixIcons.sparkling_line, title: note.serverTitle == null ? '${t(TrKeys.whatsNewIn)} ${note.version}' : (note.serverTitle!.isEmpty ? t(TrKeys.whatsNew) : '${t(TrKeys.whatsNew)}: ${note.serverTitle}')),
              // Long notes scroll, but no scrollbar shows (Ray, 2026-11-27).
              Flexible(
                child: ScrollConfiguration(
                  behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
                  child: SingleChildScrollView(
                    key: const ValueKey('whats_new_scroll'),
                    child: NoteText(note.notes),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              AppSheetButton(
                t(TrKeys.gotIt),
                key: const ValueKey('whats_new_ok'),
                onTap: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A release note as written: lines starting "- " or "* " become bullets,
/// "#" lines become small headings, and **text** is bold. Anything else is
/// a plain paragraph. Empty bullets ("- **Heading**:" with nothing after)
/// keep their bold words.
class NoteText extends StatelessWidget {
  final String text;
  const NoteText(this.text, {super.key});

  /// Splits [line] on ** pairs into plain and bold spans.
  static List<TextSpan> spans(String line, TextStyle plain, TextStyle bold) {
    final out = <TextSpan>[];
    final parts = line.split('**');
    for (var i = 0; i < parts.length; i++) {
      if (parts[i].isEmpty) continue;
      // An unpaired trailing ** leaves an odd part out: show it plain.
      final isBold = i.isOdd && i < parts.length - 1;
      out.add(TextSpan(text: parts[i], style: isBold ? bold : plain));
    }
    return out;
  }

  static final _headingRe = RegExp(r'^#{1,6}\s+');

  /// The note's non-empty lines, without any heading that has nothing under
  /// it before the next heading or the end (Ray, 2026-11-30: empty sections
  /// are hidden).
  static List<String> visibleLines(String text) {
    final lines = [for (final raw in text.split('\n')) if (raw.trim().isNotEmpty) raw.trim()];
    final out = <String>[];
    for (var i = 0; i < lines.length; i++) {
      if (_headingRe.hasMatch(lines[i]) && (i == lines.length - 1 || _headingRe.hasMatch(lines[i + 1]))) continue;
      out.add(lines[i]);
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppSheetLook.of(context);
    final plain = l.body(15, l.ink2).copyWith(height: 1.45);
    final bold = l.label(15, l.ink).copyWith(height: 1.45);
    final rows = <Widget>[];
    for (final line in visibleLines(text)) {
      final bullet = RegExp(r'^[-*\u2022]\s+').firstMatch(line);
      final heading = _headingRe.firstMatch(line);
      if (heading != null) {
        rows.add(Padding(
          padding: EdgeInsets.only(top: rows.isEmpty ? 0 : 8, bottom: 6),
          child: Text(line.substring(heading.end).replaceAll('**', ''), style: l.head(16, l.ink)),
        ));
      } else if (bullet != null) {
        rows.add(Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.only(top: 8, right: 10),
              child: Container(width: 6, height: 6, decoration: BoxDecoration(color: l.ink, shape: BoxShape.circle)),
            ),
            Expanded(child: Text.rich(TextSpan(children: spans(line.substring(bullet.end), plain, bold)))),
          ]),
        ));
      } else {
        rows.add(Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text.rich(TextSpan(children: spans(line, plain, bold))),
        ));
      }
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: rows);
  }
}
