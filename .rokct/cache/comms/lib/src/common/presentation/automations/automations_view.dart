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

import 'package:base_sdk/src/presentation/components/app_sheet.dart';
import 'package:base_sdk/src/presentation/components/loading/skeleton.dart';
import 'package:base_sdk/src/services/error_presenter.dart';
import 'package:flutter/material.dart';
import 'package:jiffy/jiffy.dart';
import 'package:remixicon/remixicon.dart';

import '../blind/blind_mode.dart' show blindText;
import 'automation_words.dart';
import 'automations_data.dart';
import 'automations_repository.dart';

/// The ready-made emails a business sends its customers by itself (agent queue
/// item 468): each with a switch, all off at first. The first switch-on opens
/// the exact words, and the owner's tap there is the one yes Pulsar asks for;
/// other words or days open them again. Below them, what went out.
///
/// Draws only the content, in a column: the page around it (title, way back,
/// scrolling) is the app's. [look] and [wrap] dress it and its sheets like the
/// app's own; by default they follow base_sdk's sheets.
class AutomationsView extends StatefulWidget {
  final AutomationsRepository? repository;
  final AppSheetLook? look;
  final Widget Function(Widget child)? wrap;
  final String Function(String key)? translate;

  const AutomationsView({super.key, this.repository, this.look, this.wrap, this.translate});

  @override
  State<AutomationsView> createState() => AutomationsViewState();
}

class AutomationsViewState extends State<AutomationsView> {
  late final AutomationsRepository _repository = widget.repository ?? AutomationsRepository();
  AutomationsBoard? _board;
  String? _problem;

  /// The automation whose switch waits for the server.
  String? _busy;

  @override
  void initState() {
    super.initState();
    reload();
  }

  String _t(String key, [List<Object?> args = const []]) => blindText(key, args, widget.translate);
  AppSheetLook get _look => widget.look ?? AppSheetLook.of(context);

  /// Reads the page again, for an app's pull to refresh.
  Future<void> reload() async {
    try {
      final board = await _repository.board();
      if (mounted) setState(() {
        _board = board;
        _problem = null;
      });
    } catch (e) {
      if (mounted) setState(() => _problem = ErrorPresenter.words(e));
    }
  }

  Future<T?> _sheet<T>(WidgetBuilder builder) => showAppSheet<T>(context, builder, look: widget.look, wrap: widget.wrap);

  Future<void> _switch(ReadyAutomation a, bool on) async {
    if (on && !a.approved) return _open(a);
    setState(() {
      _busy = a.key;
      _problem = null;
    });
    try {
      final board = on ? await _repository.switchOn(a.key) : await _repository.switchOff(a.key);
      if (mounted) setState(() => _board = board);
    } catch (e) {
      if (mounted) setState(() => _problem = ErrorPresenter.words(e));
    }
    if (mounted) setState(() => _busy = null);
  }

  Future<void> _open(ReadyAutomation a) async {
    final board = await _sheet<AutomationsBoard>(
        (_) => _WordsSheet(a, mayChange: _board!.mayChange, sender: _board!.sender, repository: _repository, t: _t));
    if (board != null && mounted) setState(() {
      _board = board;
      _problem = null;
    });
  }

  Future<void> _answers() async {
    final board = await _sheet<AutomationsBoard>((_) => _AnswersSheet(_board!.answersTo, repository: _repository, t: _t));
    if (board != null && mounted) setState(() => _board = board);
  }

  @override
  Widget build(BuildContext context) {
    final l = _look, board = _board;
    final small = l.body(13, l.soft).copyWith(height: 1.4);
    if (board == null) {
      if (_problem == null) return const _Loading();
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SizedBox(height: 18),
        Text('${_t(AutomationWords.failed)} $_problem', style: l.body(14, l.ink2)),
        const SizedBox(height: 12),
        Theme(
            data: Theme.of(context).copyWith(extensions: [...Theme.of(context).extensions.values.where((e) => e is! AppSheetLook), l]),
            child: AppSheetButton(_t(AutomationWords.again), kind: AppSheetButtonKind.outline, onTap: () {
              setState(() => _problem = null);
              reload();
            })),
      ]);
    }
    if (board.automations.isEmpty) {
      return Padding(padding: const EdgeInsets.only(top: 18), child: Text(_t(AutomationWords.none), style: l.body(14, l.soft)));
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      _Group(look: l, children: [
        _Line(
          key: const ValueKey('automations.answers'),
          look: l,
          icon: RemixIcons.mail_send_line,
          title: _t(AutomationWords.sentAs, [board.sender]),
          sub: board.answersTo.isEmpty ? _t(AutomationWords.answersNone) : _t(AutomationWords.answersTo, [board.answersTo]),
          onTap: board.mayChange ? _answers : null,
        ),
      ]),
      for (final g in board.groups) ...[
        Padding(
          padding: const EdgeInsets.only(top: 16, bottom: 6),
          child: Text(g.toUpperCase(), style: l.label(11.5, l.soft).copyWith(letterSpacing: 1.4)),
        ),
        _Group(look: l, children: [
          for (final a in board.automations.where((a) => a.group == g))
            _Line(
              key: ValueKey('automations.${a.key}'),
              look: l,
              title: a.title,
              sub: [a.whenWith(), if (a.sent > 0) _t(AutomationWords.xSent, [a.sent])].join(' · '),
              onTap: () => _open(a),
              trailing: Semantics(
                label: a.title,
                child: Switch(
                  key: ValueKey('automations.${a.key}.switch'),
                  value: a.on,
                  onChanged: board.mayChange && _busy == null ? (v) => _switch(a, v) : null,
                ),
              ),
            ),
        ]),
      ],
      if (_problem != null)
        Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(_problem!, key: const ValueKey('automations.problem'), style: l.body(13.5, l.alert))),
      const SizedBox(height: 16),
      _Group(look: l, children: [
        _Line(
          key: const ValueKey('automations.went_out'),
          look: l,
          icon: RemixIcons.history_line,
          title: _t(AutomationWords.wentOut),
          sub: _t(AutomationWords.wentOutSub),
          onTap: () => _sheet<void>((_) => _WentOutSheet(repository: _repository, mayChange: board.mayChange, t: _t)),
        ),
      ]),
      const SizedBox(height: 10),
      Text(_t(AutomationWords.hours), style: small),
      if (!board.mayChange) Padding(padding: const EdgeInsets.only(top: 6), child: Text(_t(AutomationWords.ownerOnly), style: small)),
    ]);
  }
}

typedef _Words = String Function(String key, [List<Object?> args]);

/// Rows in one rounded card with hairlines between them.
class _Group extends StatelessWidget {
  final AppSheetLook look;
  final List<Widget> children;
  const _Group({required this.look, required this.children});

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(color: look.card, border: Border.all(color: look.rule), borderRadius: BorderRadius.circular(16)),
        clipBehavior: Clip.antiAlias,
        child: Column(children: [
          for (final (i, c) in children.indexed)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(border: i == 0 ? null : Border(top: BorderSide(color: look.rule))),
              child: c,
            ),
        ]),
      );
}

class _Line extends StatelessWidget {
  final AppSheetLook look;
  final IconData? icon;
  final String title, sub;
  final VoidCallback? onTap;
  final Widget? trailing;
  const _Line({super.key, required this.look, this.icon, required this.title, required this.sub, this.onTap, this.trailing});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Row(children: [
          if (icon != null) Padding(padding: const EdgeInsets.only(right: 12), child: Icon(icon, size: 20, color: look.ink2)),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: look.label(14.5, look.ink)),
              if (sub.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 2), child: Text(sub, style: look.body(12.5, look.soft))),
            ]),
          ),
          if (trailing != null)
            Padding(padding: const EdgeInsets.only(left: 8), child: trailing)
          else if (onTap != null)
            Padding(padding: const EdgeInsets.only(left: 6), child: Icon(RemixIcons.arrow_right_s_line, size: 20, color: look.soft)),
        ]),
      );
}

/// The page's own shape while it loads: who sends, a heading, four rows.
class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => Skeleton(
        key: const ValueKey('automations.loading'),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          const SkeletonListTile(leadingSize: 20, titleWidth: 150, subtitleWidth: 200),
          const SizedBox(height: 16),
          const SkeletonText(width: 80, fontSize: 11.5),
          for (final w in [120.0, 160.0, 110.0, 140.0]) SkeletonListTile(hasLeading: false, titleWidth: w, subtitleWidth: 180, trailingWidth: 44),
        ]),
      );
}

/// One automation: when it goes, the words as a customer reads them, and the
/// owner's yes. Closes with the page as it then stands.
class _WordsSheet extends StatefulWidget {
  final ReadyAutomation a;
  final bool mayChange;
  final String sender;
  final AutomationsRepository repository;
  final _Words t;
  const _WordsSheet(this.a, {required this.mayChange, required this.sender, required this.repository, required this.t});

  @override
  State<_WordsSheet> createState() => _WordsSheetState();
}

class _WordsSheetState extends State<_WordsSheet> {
  late final _subject = TextEditingController(text: widget.a.subject);
  late final _message = TextEditingController(text: widget.a.message);
  final _messageFocus = FocusNode();
  final _subjectFocus = FocusNode();
  late int? _days = widget.a.days;
  bool _editing = false, _waiting = false, _inSubject = false;
  String? _problem;

  ReadyAutomation get a => widget.a;
  bool get _changed => _subject.text != a.subject || _message.text != a.message || _days != a.days;

  @override
  void initState() {
    super.initState();
    _subjectFocus.addListener(() {
      if (_subjectFocus.hasFocus) _inSubject = true;
    });
    _messageFocus.addListener(() {
      if (_messageFocus.hasFocus) _inSubject = false;
    });
  }

  @override
  void dispose() {
    for (final c in [_subject, _message]) {
      c.dispose();
    }
    _messageFocus.dispose();
    _subjectFocus.dispose();
    super.dispose();
  }

  Future<void> _act(Future<AutomationsBoard> Function() what) async {
    setState(() {
      _waiting = true;
      _problem = null;
    });
    try {
      final board = await what();
      if (mounted) Navigator.pop(context, board);
    } catch (e) {
      if (mounted) setState(() {
        _waiting = false;
        _problem = ErrorPresenter.words(e);
      });
    }
  }

  /// Puts {word} where the cursor is, in the box last typed in.
  void _add(String word) {
    final c = _inSubject ? _subject : _message;
    final at = c.selection.isValid ? c.selection : TextSelection.collapsed(offset: c.text.length);
    c.value = TextEditingValue(
      text: c.text.replaceRange(at.start, at.end, '{$word}'),
      selection: TextSelection.collapsed(offset: at.start + word.length + 2),
    );
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l = AppSheetLook.of(context), t = widget.t;
    final small = l.body(12.5, l.soft).copyWith(height: 1.4);
    final box = BoxDecoration(color: l.card, border: Border.all(color: l.rule), borderRadius: BorderRadius.circular(16));
    Widget field(TextEditingController c, FocusNode f, String label, Key key, {int lines = 1, int? max}) => TextField(
          key: key,
          controller: c,
          focusNode: f,
          minLines: lines,
          maxLines: lines == 1 ? 1 : 12,
          maxLength: max,
          style: l.body(14.5, l.ink),
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(labelText: label, counterText: ''),
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      AppSheetHead(icon: RemixIcons.mail_send_line, tag: a.group, title: a.title, sub: a.whenWith(_days)),
      Text(t(AutomationWords.preview), style: l.label(13, l.ink)),
      const SizedBox(height: 6),
      Container(
        key: const ValueKey('automations.preview'),
        padding: const EdgeInsets.all(14),
        decoration: box,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(widget.sender, style: l.body(12.5, l.soft)),
          const SizedBox(height: 2),
          Text(a.filled(_subject.text), style: l.label(15, l.ink)),
          Divider(height: 18, color: l.rule),
          Text(a.filled(_message.text), style: l.body(14.5, l.ink).copyWith(height: 1.45)),
        ]),
      ),
      const SizedBox(height: 6),
      Text(t(AutomationWords.previewHint), style: small),
      if (widget.mayChange) ...[
        if (_editing) ...[
          const SizedBox(height: 6),
          field(_subject, _subjectFocus, t(AutomationWords.subject), const ValueKey('automations.subject'), max: 120),
          field(_message, _messageFocus, t(AutomationWords.message), const ValueKey('automations.message'), lines: 4, max: 2000),
          const SizedBox(height: 10),
          Text(t(AutomationWords.blanks), style: small),
          const SizedBox(height: 6),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final b in a.blanks)
              GestureDetector(
                key: ValueKey('automations.blank.${b.word}'),
                onTap: () => _add(b.word),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(color: l.card, borderRadius: BorderRadius.circular(999), border: Border.all(color: l.rule)),
                  child: Text(b.label, style: l.label(12.5, l.ink2)),
                ),
              ),
          ]),
        ] else
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: const ValueKey('automations.change'),
              style: TextButton.styleFrom(padding: EdgeInsets.zero, foregroundColor: l.ink),
              onPressed: () => setState(() => _editing = true),
              icon: const Icon(RemixIcons.edit_line, size: 17),
              label: Text(t(AutomationWords.change), style: l.label(13.5, l.ink)),
            ),
          ),
        if (_days != null) _daysRow(l, t),
        const SizedBox(height: 12),
        if (_problem != null)
          Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(_problem!, key: const ValueKey('automations.sheet.problem'), style: l.body(13.5, l.alert))),
        if (a.on && !_changed)
          AppSheetButton(t(AutomationWords.switchOff),
              key: const ValueKey('automations.off'),
              kind: AppSheetButtonKind.outline,
              onTap: _waiting ? null : () => _act(() => widget.repository.switchOff(a.key)))
        else ...[
          AppSheetButton(t(a.on ? AutomationWords.approveNew : AutomationWords.approveOn),
              key: const ValueKey('automations.approve'),
              icon: RemixIcons.check_line,
              onTap: _waiting || _subject.text.trim().isEmpty || _message.text.trim().isEmpty
                  ? null
                  : () => _act(() => widget.repository.switchOn(a.key, subject: _subject.text, message: _message.text, days: _days))),
          const SizedBox(height: 8),
          Text(t(AutomationWords.approveNote), textAlign: TextAlign.center, style: small),
        ],
      ],
    ]);
  }

  Widget _daysRow(AppSheetLook l, _Words t) {
    Widget step(IconData icon, int by, Key key) {
      final to = _days! + by;
      final ok = to >= a.fewestDays && to <= a.mostDays;
      return IconButton(key: key, onPressed: ok ? () => setState(() => _days = to) : null, icon: Icon(icon, size: 20, color: ok ? l.ink : l.rule));
    }

    return Row(children: [
      Expanded(child: Text(t(AutomationWords.days), style: l.label(14, l.ink))),
      step(RemixIcons.subtract_line, -1, const ValueKey('automations.days.less')),
      Text('$_days', key: const ValueKey('automations.days'), style: l.label(15, l.ink)),
      step(RemixIcons.add_line, 1, const ValueKey('automations.days.more')),
    ]);
  }
}

/// Where customers' answers go.
class _AnswersSheet extends StatefulWidget {
  final String now;
  final AutomationsRepository repository;
  final _Words t;
  const _AnswersSheet(this.now, {required this.repository, required this.t});

  @override
  State<_AnswersSheet> createState() => _AnswersSheetState();
}

class _AnswersSheetState extends State<_AnswersSheet> {
  late final _email = TextEditingController(text: widget.now);
  bool _waiting = false;
  String? _problem;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _waiting = true;
      _problem = null;
    });
    try {
      final board = await widget.repository.answersTo(_email.text.trim());
      if (mounted) Navigator.pop(context, board);
    } catch (e) {
      if (mounted) setState(() {
        _waiting = false;
        _problem = ErrorPresenter.words(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppSheetLook.of(context), t = widget.t;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      AppSheetHead(icon: RemixIcons.reply_line, tag: t(AutomationWords.title), title: t(AutomationWords.answersTitle), sub: t(AutomationWords.answersSub)),
      TextField(
        key: const ValueKey('automations.answers.email'),
        controller: _email,
        keyboardType: TextInputType.emailAddress,
        autocorrect: false,
        style: l.body(15, l.ink),
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(labelText: t(AutomationWords.answersField), errorText: _problem, errorMaxLines: 3),
      ),
      const SizedBox(height: 16),
      AppSheetButton(t(AutomationWords.save),
          key: const ValueKey('automations.answers.save'), onTap: _waiting || _email.text.trim().isEmpty ? null : _save),
    ]);
  }
}

/// What went out, what waits, and what didn't go and why. A tap on one opens
/// its words, and there the owner can stop these for that person.
class _WentOutSheet extends StatefulWidget {
  final AutomationsRepository repository;
  final bool mayChange;
  final _Words t;
  const _WentOutSheet({required this.repository, required this.mayChange, required this.t});

  @override
  State<_WentOutSheet> createState() => _WentOutSheetState();
}

class _WentOutSheetState extends State<_WentOutSheet> {
  List<AutomationMessage>? _messages;
  String? _problem;
  int? _open;
  bool _waiting = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final messages = await widget.repository.sent();
      if (mounted) setState(() {
        _messages = messages;
        _problem = null;
      });
    } catch (e) {
      if (mounted) setState(() => _problem = ErrorPresenter.words(e));
    }
  }

  Future<void> _stop(AutomationMessage m) async {
    setState(() => _waiting = true);
    try {
      await widget.repository.stopFor(m.recipient, !m.stopped);
      await _load();
    } catch (e) {
      if (mounted) setState(() => _problem = ErrorPresenter.words(e));
    }
    if (mounted) setState(() => _waiting = false);
  }

  String _state(AutomationMessage m) => switch (m.status) {
        AutomationMessageStatus.waiting => widget.t(AutomationWords.waiting),
        AutomationMessageStatus.sent =>
          widget.t(AutomationWords.sent, [m.at == null ? '' : Jiffy.parseFromDateTime(m.at!).format(pattern: 'd MMM, HH:mm')]).trim(),
        AutomationMessageStatus.notSent => [widget.t(AutomationWords.notSent), if (m.reason.isNotEmpty) m.reason].join(': '),
      };

  @override
  Widget build(BuildContext context) {
    final l = AppSheetLook.of(context), t = widget.t, messages = _messages;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      AppSheetHead(icon: RemixIcons.history_line, tag: t(AutomationWords.title), title: t(AutomationWords.wentOut)),
      if (_problem != null) Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(_problem!, style: l.body(13.5, l.alert))),
      if (messages == null && _problem == null)
        Skeleton(
            child: Column(children: [
          for (final w in [140.0, 120.0, 150.0]) SkeletonListTile(hasLeading: false, titleWidth: w, subtitleWidth: 200),
        ]))
      else if (messages != null && messages.isEmpty)
        Text(t(AutomationWords.wentOutNone), style: l.body(14, l.soft))
      else if (messages != null)
        _Group(look: l, children: [
          for (final (i, m) in messages.indexed)
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              GestureDetector(
                key: ValueKey('automations.message.$i'),
                behavior: HitTestBehavior.opaque,
                onTap: () => setState(() => _open = _open == i ? null : i),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${m.title} · ${m.recipient}', style: l.label(14, l.ink)),
                      const SizedBox(height: 2),
                      Text(_state(m), style: l.body(12.5, l.soft)),
                    ]),
                  ),
                  Icon(_open == i ? RemixIcons.arrow_up_s_line : RemixIcons.arrow_down_s_line, size: 20, color: l.soft),
                ]),
              ),
              if (_open == i) ...[
                const SizedBox(height: 10),
                Text(m.subject, style: l.label(14, l.ink)),
                const SizedBox(height: 4),
                Text(m.message, style: l.body(14, l.ink2).copyWith(height: 1.45)),
                if (m.stopped)
                  Padding(padding: const EdgeInsets.only(top: 8), child: Text(t(AutomationWords.stopped), style: l.body(12.5, l.soft))),
                if (widget.mayChange) ...[
                  const SizedBox(height: 12),
                  AppSheetButton(t(m.stopped ? AutomationWords.startPerson : AutomationWords.stopPerson),
                      key: ValueKey('automations.stop.$i'), kind: AppSheetButtonKind.outline, onTap: _waiting ? null : () => _stop(m)),
                  const SizedBox(height: 4),
                ],
              ],
            ]),
        ]),
    ]);
  }
}
