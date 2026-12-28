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

import 'blind_mode.dart' show blindText;
import 'one_press.dart';
import 'one_press_words.dart';

/// How [OnePressPage] looks. An app gives its own; [OnePressLook.of] takes
/// the app's theme.
class OnePressLook {
  final TextStyle title, body, stepNumber, step, help, button;

  /// Behind a step's number, its ring, and the wide button.
  final Color card, rule, buttonColor;

  const OnePressLook({
    required this.title,
    required this.body,
    required this.stepNumber,
    required this.step,
    required this.help,
    required this.button,
    required this.card,
    required this.rule,
    required this.buttonColor,
  });

  factory OnePressLook.of(BuildContext context) {
    final t = Theme.of(context);
    final c = t.colorScheme;
    final body = t.textTheme.bodyLarge ?? const TextStyle(fontSize: 16);
    final label = t.textTheme.titleMedium ?? const TextStyle(fontSize: 16);
    return OnePressLook(
      title: t.textTheme.headlineMedium ?? const TextStyle(fontSize: 28),
      body: body.copyWith(color: c.onSurfaceVariant, height: 1.4),
      stepNumber: label.copyWith(fontSize: 14),
      step: body,
      help: body.copyWith(color: c.onSurfaceVariant, fontSize: 14.5),
      button: label.copyWith(color: c.surface),
      card: c.surfaceContainerHighest,
      rule: c.outlineVariant,
      buttonColor: c.onSurface,
    );
  }
}

/// The settings page for one press. Laid out like Claude Duet's "one press"
/// page (Ray, 2026-12-19: "One press should be like this"): who a press
/// reaches, a big centred title, short paragraphs, two numbered steps and one
/// wide button at the bottom. What the app says about itself ([title],
/// [paragraphs]) comes from the app; the steps are the same in every app.
/// Show the way to it only while [onePressOffered].
class OnePressPage extends StatefulWidget {
  /// The app's way back, at the top left.
  final Widget? leading;

  /// Who a press reaches, drawn by the app.
  final Widget mark;
  final String title;
  final List<String> paragraphs;

  /// The app's own name, as the phone's assistant list shows it.
  final String appName;
  final OnePressLook? look;
  final String Function(String key)? translate;

  const OnePressPage({
    super.key,
    this.leading,
    required this.mark,
    required this.title,
    required this.paragraphs,
    required this.appName,
    this.look,
    this.translate,
  });

  @override
  State<OnePressPage> createState() => _OnePressPageState();
}

class _OnePressPageState extends State<OnePressPage> {
  /// True after a press when the phone opened no settings page at all.
  bool _failed = false;

  String _t(String key, [List<Object?> args = const []]) => blindText(key, args, widget.translate);

  Future<void> _open() async {
    final ok = await OnePress.openSettings();
    if (mounted && ok == _failed) setState(() => _failed = !ok);
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.look ?? OnePressLook.of(context);
    Widget step(String n, String what) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(children: [
          Container(
              width: 34, height: 34, alignment: Alignment.center,
              decoration: BoxDecoration(color: l.card, shape: BoxShape.circle, border: Border.all(color: l.rule)),
              child: Text(n, style: l.stepNumber)),
          const SizedBox(width: 14),
          Expanded(child: Text(what, style: l.step)),
        ]));
    return Column(children: [
      Expanded(
          child: ListView(padding: const EdgeInsets.fromLTRB(16, 6, 16, 16), children: [
        if (widget.leading != null) Align(alignment: Alignment.centerLeft, child: widget.leading),
        const SizedBox(height: 22),
        Center(child: widget.mark),
        const SizedBox(height: 22),
        Text(widget.title, textAlign: TextAlign.center, style: l.title),
        for (final (i, p) in widget.paragraphs.indexed) ...[
          SizedBox(height: i == 0 ? 14 : 16),
          Text(p, textAlign: TextAlign.center, style: l.body),
        ],
        const SizedBox(height: 26),
        step('1', _t(OnePressWords.step1)),
        step('2', _t(OnePressWords.step2, [widget.appName])),
      ])),
      SafeArea(
          top: false,
          child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                // Just above the button, so it shows without scrolling.
                if (_failed)
                  Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(_t(OnePressWords.failed),
                          key: const ValueKey('one_press.failed'), textAlign: TextAlign.center, style: l.help)),
                GestureDetector(
                  key: const ValueKey('one_press.open'),
                  onTap: _open,
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
                    decoration: BoxDecoration(color: l.buttonColor, borderRadius: BorderRadius.circular(999)),
                    child: Text(_t(OnePressWords.open), maxLines: 1, overflow: TextOverflow.ellipsis, style: l.button),
                  ),
                ),
              ]))),
    ]);
  }
}
