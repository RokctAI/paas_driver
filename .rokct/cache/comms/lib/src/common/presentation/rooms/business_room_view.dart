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
import 'package:base_sdk/src/services/error_presenter.dart';
import 'package:flutter/material.dart';
import 'package:remixicon/remixicon.dart';

import 'business_room_jobs.dart';
import 'business_room_times.dart';
import 'business_rooms_data.dart';
import 'business_rooms_parts.dart';
import 'business_rooms_repository.dart';
import 'business_rooms_view.dart' show RoomsLoading;
import 'business_rooms_words.dart';

/// One room with another business (agent queue item 299): what both owners read, a question to ask, their questions to
/// answer, what they may ask, and the way out. Nothing goes to the other side without the owner's own press.
///
/// Draws only the content, in a column: the page around it (the other business's name, way back, scrolling) is the app's.
class BusinessRoomView extends StatefulWidget {
  final String room;
  final BusinessRoomsRepository? repository;
  final RoomsDress dress;

  /// Called with the room each time it is read, for the page's title.
  final ValueChanged<BusinessRoom>? onRoom;
  const BusinessRoomView(this.room, {super.key, this.repository, this.dress = const RoomsDress(), this.onRoom});

  @override
  State<BusinessRoomView> createState() => BusinessRoomViewState();
}

class BusinessRoomViewState extends State<BusinessRoomView> with RoomAsks {
  late final BusinessRoomsRepository _repository = widget.repository ?? BusinessRoomsRepository();
  RoomPage? _page;
  String? _failed;
  RoomsDress get _d => widget.dress;

  @override
  void initState() {
    super.initState();
    reload();
  }

  /// Reads the room again, for an app's pull to refresh.
  Future<void> reload() async {
    try {
      _show(await _repository.room(widget.room));
    } catch (e) {
      if (mounted) setState(() => _failed = ErrorPresenter.words(e));
    }
  }

  void _show(RoomPage? page) {
    if (page == null || !mounted) return;
    setState(() {
      _page = page;
      _failed = null;
    });
    widget.onRoom?.call(page.room);
  }

  Future<void> _end(BusinessRoom r) async {
    if (!await _d.sure(context,
        title: _d.t(r.own ? RoomWords.ownEndTitle : RoomWords.endTitle, [r.name]),
        sub: _d.t(RoomWords.endSub),
        yes: _d.t(r.own ? RoomWords.ownEndYes : RoomWords.endYes),
        no: _d.t(RoomWords.endNo), danger: true)) {
      return;
    }
    if (mounted) await asks(() async => _show(await _repository.end(r.id)));
  }

  @override
  Widget build(BuildContext context) {
    final l = _d.lookOf(context), page = _page;
    return Theme(
      data: Theme.of(context).copyWith(extensions: [...Theme.of(context).extensions.values.where((e) => e is! AppSheetLook), l]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        if (page == null && _failed == null)
          const RoomsLoading()
        else if (page == null) ...[
          Text('${_d.t(RoomWords.failed)} $_failed', style: l.body(14, l.ink2)),
          const SizedBox(height: 12),
          AppSheetButton(_d.t(RoomWords.again), key: const ValueKey('rooms.again'), kind: AppSheetButtonKind.outline, onTap: () {
            setState(() => _failed = null);
            reload();
          }),
        ] else
          ..._content(page, l),
      ]),
    );
  }

  List<Widget> _content(RoomPage page, AppSheetLook l) {
    final r = page.room;
    if (r.own) {
      return [
        RoomJobs(page, repository: _repository, dress: _d, onChanged: _again),
        problemLine(l),
        if (r.open) _endRow(r, l),
      ];
    }
    final waits = page.lines.any((x) => x.ours && x.status == RoomQuestionStatus.waiting);
    return [
      for (final x in page.lines) ..._line(page, x, l),
      if (r.open && waits) Padding(padding: const EdgeInsets.only(bottom: 16), child: Text(_d.t(RoomWords.waitingFor, [r.name]), style: l.body(13, l.soft))),
      problemLine(l),
      if (r.open) ...[
        if (!r.theyCanAnswer) Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(_d.t(RoomWords.cantAnswer, [r.name]), style: l.body(13, l.soft))),
        AppSheetButton(_d.t(RoomWords.askSomething),
            key: const ValueKey('rooms.ask'),
            icon: RemixIcons.question_line,
            onTap: waiting || !r.theyCanAnswer || r.theyShare.isEmpty
                ? null
                : () async => _show(await _d.sheet<RoomPage>(context, (_) => _AskSheet(r, repository: _repository, dress: _d)))),
        const SizedBox(height: 16),
        RoomRow(
            key: const ValueKey('rooms.shares'),
            look: l,
            disc: false,
            icon: RemixIcons.eye_line,
            title: _d.t(RoomWords.whatTheyMayAsk),
            sub: _d.topics(r.weShare),
            onTap: waiting ? null : () async => _show(await _d.sheet<RoomPage>(context, (_) => _SharesSheet(r, repository: _repository, dress: _d)))),
        _endRow(r, l),
      ],
    ];
  }

  void _again(RoomPage? page) => page == null ? reload() : _show(page);

  Widget _endRow(BusinessRoom r, AppSheetLook l) => RoomRow(
      key: const ValueKey('rooms.end'),
      look: l,
      disc: false,
      icon: RemixIcons.close_circle_line,
      title: _d.t(r.own ? RoomWords.ownEnd : RoomWords.endThis),
      sub: _d.t(r.own ? RoomWords.ownEndSub : RoomWords.endThisSub),
      onTap: waiting ? null : () => _end(r));

  List<Widget> _line(RoomPage page, RoomLine x, AppSheetLook l) {
    final d = _d, r = page.room, when = d.moment(x.at);
    Widget event(String text) => RoomEvent(text, look: l);
    switch (x.kind) {
      case RoomLineKind.accepted:
        return [event(d.t(RoomWords.saidYes, [x.by, when]))];
      case RoomLineKind.ended:
        return [event(d.t(RoomWords.endedBy, [x.by, when]))];
      case RoomLineKind.meeting:
        return [if (x.times.isNotEmpty) event(d.t(RoomWords.meetingSet, [d.clock(x.times.first)]))];
      case RoomLineKind.times:
        return [
          RoomBubble(
              key: ValueKey('rooms.line.${x.id}'),
              look: l,
              ours: x.ours,
              who: x.ours ? d.t(RoomWords.timesOurs) : d.t(RoomWords.timesTheirs, [r.name]),
              what: x.times.map(d.clock).join('\n'),
              foot: '${x.by}, $when'),
          if (r.open && !x.ours && x.taken.isEmpty) RoomTimesToPick(x, repository: _repository, dress: d, onChanged: _again),
        ];
      case RoomLineKind.job || RoomLineKind.work || RoomLineKind.change || RoomLineKind.done || RoomLineKind.stopped:
        return const []; // only in a room between two businesses of one owner, which RoomJobs draws
      case RoomLineKind.answer:
        return [
          RoomBubble(
              key: ValueKey('rooms.line.${x.id}'),
              look: l,
              ours: x.ours,
              who: x.ours ? d.t(RoomWords.youAnswered) : r.name,
              what: x.text,
              foot: x.stick.isEmpty ? '${x.by}, $when' : d.t(RoomWords.writtenBy, [x.stick, x.by, when])),
        ];
      case RoomLineKind.question:
        final a = x.asked;
        if (a == null) return const [];
        final draft = page.drafts[x.id];
        return [
          RoomBubble(
              key: ValueKey('rooms.line.${x.id}'),
              look: l,
              ours: x.ours,
              who: x.ours ? d.t(RoomWords.youAsked, [d.topic(a.topic).toLowerCase()]) : d.t(RoomWords.theyAsked, [r.name, d.topic(a.topic).toLowerCase()]),
              what: d.asked(a),
              foot: '${x.by}, $when'),
          if (x.status == RoomQuestionStatus.skipped) event(d.t(RoomWords.notAnswered)),
          if (x.status == RoomQuestionStatus.late) event(d.t(RoomWords.answeredLate)),
          if (r.open && !x.ours && x.status == RoomQuestionStatus.waiting)
            Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: a.topic == RoomTopic.meeting
                    ? RoomTimesToSend(x, name: r.name, repository: _repository, dress: d, onChanged: _again)
                    : RoomAnswer(question: x.id, asked: a, name: r.name, draft: draft, repository: _repository, dress: d, onChanged: _again)),
        ];
    }
  }
}

/// A question that waits for this owner: the answer their Stick wrote, to send, change or leave; or, without one, the way
/// to write it. Shown in the room and, by an app, with the Stick that wrote it.
class RoomAnswer extends StatefulWidget {
  final String question, name;
  final RoomAsked asked;
  final RoomDraft? draft;
  final BusinessRoomsRepository repository;
  final RoomsDress dress;

  /// The room as it is after the answer; null when it must be read again.
  final void Function(RoomPage? page) onChanged;
  const RoomAnswer(
      {super.key,
      required this.question,
      required this.asked,
      required this.name,
      this.draft,
      required this.repository,
      this.dress = const RoomsDress(),
      required this.onChanged});

  @override
  State<RoomAnswer> createState() => _RoomAnswerState();
}

class _RoomAnswerState extends State<RoomAnswer> with RoomAsks {
  RoomsDress get _d => widget.dress;

  Future<void> _write() async {
    final page = await _d.sheet<RoomPage>(
        context, (_) => RoomWriteSheet(
            dress: _d,
            tag: _d.topic(widget.asked.topic),
            title: _d.t(RoomWords.answerTitle, [widget.name]),
            sub: _d.asked(widget.asked),
            label: _d.t(RoomWords.yourAnswer),
            send: _d.t(RoomWords.sendIt),
            max: 600,
            text: widget.draft?.text ?? '',
            onSend: (text) => widget.repository.answer(widget.question, text)));
    if (page != null) widget.onChanged(page);
  }

  Future<void> _skip() async {
    if (!await _d.sure(context, title: _d.t(RoomWords.skipTitle), sub: _d.t(RoomWords.skipSub, [widget.name]), yes: _d.t(RoomWords.dontAnswer), no: _d.t(RoomWords.cancel))) {
      return;
    }
    if (!mounted) return;
    await asks(() async {
      await widget.repository.skip(widget.question);
      widget.onChanged(null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = _d.lookOf(context), draft = widget.draft, a = widget.asked;
    return Theme(
      data: Theme.of(context).copyWith(extensions: [...Theme.of(context).extensions.values.where((e) => e is! AppSheetLook), l]),
      child: RoomCard(
        look: l,
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(_d.t(draft == null ? RoomWords.answerTitle : RoomWords.sendTitle, [widget.name]), style: l.head(17, l.ink)),
          const SizedBox(height: 10),
          Text(
              _d.t(
                  switch (a.topic) {
                    RoomTopic.price => RoomWords.askedPrice,
                    RoomTopic.delivery => RoomWords.askedDelivery,
                    RoomTopic.stock => RoomWords.askedStock,
                    RoomTopic.meeting => RoomWords.askedMeeting,
                  },
                  [_d.asked(a)]),
              style: l.body(13.5, l.soft).copyWith(height: 1.4)),
          if (draft != null) ...[
            const SizedBox(height: 12),
            Container(
                key: const ValueKey('rooms.draft'),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: l.paper, borderRadius: BorderRadius.circular(12), border: Border.all(color: l.rule)),
                child: Text(draft.text, style: l.body(15, l.ink).copyWith(height: 1.4))),
            if (draft.note.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(draft.note, key: const ValueKey('rooms.draft.note'), style: l.body(12.5, l.soft).copyWith(height: 1.4)),
            ],
          ],
          const SizedBox(height: 14),
          problemLine(l),
          if (draft != null) ...[
            AppSheetButton(_d.t(RoomWords.sendIt),
                key: const ValueKey('rooms.draft.send'),
                onTap: waiting ? null : () => asks(() async => widget.onChanged(await widget.repository.send(draft)))),
            const SizedBox(height: 8),
          ],
          AppSheetButton(_d.t(draft == null ? RoomWords.writeIt : RoomWords.changeIt),
              key: const ValueKey('rooms.answer.write'),
              kind: draft == null ? AppSheetButtonKind.filled : AppSheetButtonKind.outline,
              onTap: waiting ? null : _write),
          const SizedBox(height: 8),
          AppSheetButton(_d.t(RoomWords.dontAnswer),
              key: const ValueKey('rooms.answer.skip'), kind: AppSheetButtonKind.outline, onTap: waiting ? null : _skip),
        ]),
      ),
    );
  }
}

class _AskSheet extends StatefulWidget {
  final BusinessRoom room;
  final BusinessRoomsRepository repository;
  final RoomsDress dress;
  const _AskSheet(this.room, {required this.repository, required this.dress});

  @override
  State<_AskSheet> createState() => _AskSheetState();
}

class _AskSheetState extends State<_AskSheet> with RoomAsks {
  late RoomTopic _topic = widget.room.theyShare.first;
  final _what = TextEditingController(), _many = TextEditingController(), _by = TextEditingController();
  DateTime? _needed;
  int _minutes = 30;
  bool get _meeting => _topic == RoomTopic.meeting;

  @override
  void dispose() {
    _what.dispose();
    _many.dispose();
    _by.dispose();
    super.dispose();
  }

  Future<void> _day() async {
    final now = DateTime.now();
    final day = await showDatePicker(context: context, initialDate: _needed ?? now, firstDate: now, lastDate: now.add(const Duration(days: 366)));
    if (day == null || !mounted) return;
    setState(() {
      _needed = day;
      _by.text = widget.dress.date(day);
    });
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.dress, l = AppSheetLook.of(context);
    Widget field(String key, String label, TextEditingController c, {int? max, VoidCallback? onTap}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
            key: ValueKey('rooms.ask.$key'),
            controller: c,
            readOnly: onTap != null,
            onTap: onTap,
            maxLength: max,
            style: l.body(15, l.ink),
            onChanged: (_) => setState(() => problem = null),
            decoration: InputDecoration(labelText: label, counterText: '')));
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      AppSheetHead(
          icon: RemixIcons.question_line, tag: d.t(RoomWords.ask).toUpperCase(), title: d.t(RoomWords.askTitle, [widget.room.name]), sub: d.t(RoomWords.askSub)),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final x in widget.room.theyShare)
          RoomChip(d.topic(x), key: ValueKey('rooms.ask.topic.${x.name}'), look: l, on: x == _topic, onTap: () => setState(() => _topic = x)),
      ]),
      const SizedBox(height: 14),
      field('what', d.t(RoomWords.what), _what, max: 120),
      if (_meeting) ...[
        Text(d.t(RoomWords.meetLong), style: l.body(13, l.soft)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final n in roomMinutes)
            RoomChip(d.t(RoomWords.minutes, [n]), key: ValueKey('rooms.ask.minutes.$n'), look: l, on: n == _minutes, onTap: () => setState(() => _minutes = n)),
        ]),
        const SizedBox(height: 14),
      ] else
        field('many', d.t(RoomWords.many), _many, max: 40),
      field('needed', d.t(_meeting ? RoomWords.notBefore : RoomWords.needed), _by, onTap: _day),
      const SizedBox(height: 4),
      problemLine(l),
      AppSheetButton(d.t(RoomWords.askThem),
          key: const ValueKey('rooms.ask.send'),
          onTap: waiting || _what.text.trim().isEmpty
              ? null
              : () => asks(() async {
                    final page = await widget.repository.ask(widget.room.id, RoomAsked(_topic, _what.text, many: _meeting ? '$_minutes' : _many.text, needed: _needed));
                    if (context.mounted) Navigator.pop(context, page);
                  })),
      const SizedBox(height: 10),
      AppSheetButton(d.t(RoomWords.cancel), kind: AppSheetButtonKind.outline, onTap: waiting ? null : () => Navigator.pop(context)),
    ]);
  }
}

class _SharesSheet extends StatefulWidget {
  final BusinessRoom room;
  final BusinessRoomsRepository repository;
  final RoomsDress dress;
  const _SharesSheet(this.room, {required this.repository, required this.dress});

  @override
  State<_SharesSheet> createState() => _SharesSheetState();
}

class _SharesSheetState extends State<_SharesSheet> with RoomAsks {
  late Set<RoomTopic> _shares = {...widget.room.weShare};
  late String? _stick = widget.room.stick;

  @override
  Widget build(BuildContext context) {
    final d = widget.dress, l = AppSheetLook.of(context);
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      AppSheetHead(
          icon: RemixIcons.eye_line, tag: d.t(RoomWords.title).toUpperCase(), title: d.t(RoomWords.whatTheyMayAsk), sub: d.t(RoomWords.sharesSub, [widget.room.name])),
      RoomChoices(
          dress: d,
          shares: _shares,
          stick: _stick,
          onChanged: (shares, stick) => setState(() {
                _shares = shares;
                _stick = stick;
              })),
      problemLine(l),
      AppSheetButton(d.t(RoomWords.save),
          key: const ValueKey('rooms.shares.save'),
          onTap: waiting || _shares.isEmpty
              ? null
              : () => asks(() async {
                    final page = await widget.repository.change(widget.room.id, stick: _stick, shares: _shares);
                    if (context.mounted) Navigator.pop(context, page);
                  })),
      const SizedBox(height: 10),
      AppSheetButton(d.t(RoomWords.cancel), kind: AppSheetButtonKind.outline, onTap: waiting ? null : () => Navigator.pop(context)),
    ]);
  }
}
