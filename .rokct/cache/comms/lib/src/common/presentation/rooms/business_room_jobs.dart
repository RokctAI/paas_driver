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
import 'package:flutter/material.dart';
import 'package:remixicon/remixicon.dart';

import 'business_rooms_data.dart';
import 'business_rooms_parts.dart';
import 'business_rooms_repository.dart';
import 'business_rooms_words.dart';

/// What a room between two businesses of one owner holds (agent queue item 1004; Ray 2026-12-25: "We plan to have cortex as
/// agency for digital marketing for our businesses"): the briefs that wait to be sent, each job with everything said about
/// it, and the way to give a new one. The brief, a change and the yes are the owner's own presses.
class RoomJobs extends StatefulWidget {
  final RoomPage page;
  final BusinessRoomsRepository repository;
  final RoomsDress dress;

  /// The room as it is afterwards; null when it must be read again.
  final void Function(RoomPage? page) onChanged;
  const RoomJobs(this.page, {super.key, required this.repository, required this.dress, required this.onChanged});

  @override
  State<RoomJobs> createState() => _RoomJobsState();
}

class _RoomJobsState extends State<RoomJobs> with RoomAsks {
  /// Finished jobs the owner opened; the running ones are always open.
  final _opened = <String>{};

  RoomsDress get _d => widget.dress;
  BusinessRoom get _room => widget.page.room;

  Future<void> _show(Future<RoomPage> Function() what) => asks(() async => widget.onChanged(await what()));

  Future<void> _give([RoomBrief? from]) async {
    final page = await _d.sheet<RoomPage>(context, (_) => _BriefSheet(_room, takesFiles: widget.page.takesFiles, from: from, repository: widget.repository, dress: _d));
    if (page != null) widget.onChanged(page);
  }

  void Function(RoomFile)? _opener(String line) => _d.openFile == null ? null : (f) => _d.openFile!(context, f.name, widget.repository.fileBytes(line, f));

  Future<void> _work(RoomLine j) {
    final attach = RoomAttach(widget.repository, more: widget.page.takesFiles);
    return _write('job.work', _d.t(RoomWords.jobWrite), _d.t(RoomWords.jobWork), _d.t(RoomWords.sendIt), 12000,
        (text) => widget.repository.sendWork(j.id, text, attach.files), attach);
  }

  Future<void> _write(String key, String title, String label, String send, int max, Future<RoomPage> Function(String) onSend, [RoomAttach? attach]) async {
    final page = await _d.sheet<RoomPage>(
        context, (_) => RoomWriteSheet(dress: _d, keyName: key, tag: _room.name, title: title, label: label, send: send, max: max, onSend: onSend, attach: attach));
    if (page != null) widget.onChanged(page);
  }

  Future<void> _drop(RoomBrief b) async {
    if (!await _d.sure(context,
        title: _d.t(RoomWords.briefDropTitle), sub: _d.t(RoomWords.briefDropSub), yes: _d.t(RoomWords.briefDrop), no: _d.t(RoomWords.endNo), danger: true)) {
      return;
    }
    if (!mounted) return;
    await asks(() async {
      await widget.repository.dropBrief(b.id);
      widget.onChanged(null);
    });
  }

  Future<void> _stop(RoomLine job) async {
    if (!await _d.sure(context,
        title: _d.t(RoomWords.jobStopTitle), sub: _d.t(RoomWords.jobStopSub), yes: _d.t(RoomWords.jobStop), no: _d.t(RoomWords.endNo), danger: true)) {
      return;
    }
    if (mounted) await _show(() => widget.repository.stopJob(job.id));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppSheetLook.of(context), r = _room;
    final jobs = [for (final x in widget.page.lines) if (x.kind == RoomLineKind.job) x];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      for (final x in widget.page.lines)
        if (x.kind == RoomLineKind.ended) RoomEvent(_d.t(RoomWords.endedBy, [x.by, _d.moment(x.at)]), look: l),
      if (r.open)
        for (final b in widget.page.briefs) _brief(b, l),
      if (jobs.isEmpty) Padding(padding: const EdgeInsets.only(bottom: 14), child: Text(_d.t(RoomWords.jobNone), style: l.body(14, l.soft).copyWith(height: 1.4))),
      for (final j in jobs.reversed) ..._job(j, l),
      problemLine(l),
      if (r.open) ...[
        if (!r.theyCanAnswer) Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(_d.t(RoomWords.cantAnswer, [r.name]), style: l.body(13, l.soft))),
        AppSheetButton(_d.t(RoomWords.jobGive),
            key: const ValueKey('rooms.job.give'), icon: RemixIcons.briefcase_line, onTap: waiting || !r.theyCanAnswer ? null : () => _give()),
        const SizedBox(height: 16),
      ],
    ]);
  }

  /// A brief the chief of staff wrote: read it, then send it, change it or drop it.
  Widget _brief(RoomBrief b, AppSheetLook l) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: RoomCard(
          key: ValueKey('rooms.brief.${b.id}'),
          look: l,
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(_d.t(RoomWords.briefTitle, [_room.name]), style: l.head(17, l.ink)),
            const SizedBox(height: 6),
            Text(_d.t(RoomWords.briefSub), style: l.body(13.5, l.soft).copyWith(height: 1.4)),
            const SizedBox(height: 12),
            Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: l.paper, borderRadius: BorderRadius.circular(12), border: Border.all(color: l.rule)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_titled(b.title, b.needed), style: l.label(14.5, l.ink)),
                  const SizedBox(height: 6),
                  Text(b.text, style: l.body(14.5, l.ink).copyWith(height: 1.4)),
                  if (b.files.isNotEmpty) RoomFiles(b.files, dress: _d, onOpen: _opener(b.id)),
                ])),
            const SizedBox(height: 14),
            AppSheetButton(_d.t(RoomWords.jobSend),
                key: const ValueKey('rooms.brief.send'), onTap: waiting || !_room.theyCanAnswer ? null : () => _show(() => widget.repository.sendBrief(b))),
            const SizedBox(height: 8),
            AppSheetButton(_d.t(RoomWords.changeIt),
                key: const ValueKey('rooms.brief.change'), kind: AppSheetButtonKind.outline, onTap: waiting ? null : () => _give(b)),
            const SizedBox(height: 8),
            AppSheetButton(_d.t(RoomWords.briefDrop),
                key: const ValueKey('rooms.brief.drop'), kind: AppSheetButtonKind.outline, onTap: waiting ? null : () => _drop(b)),
          ]),
        ),
      );

  String _titled(String title, DateTime? needed) => needed == null ? title : '$title, ${_d.t(RoomWords.by, [_d.date(needed)])}';

  String _state(RoomLine j) => _d.t(switch (j.jobStatus) {
        RoomJobStatus.doing => RoomWords.jobDoing,
        RoomJobStatus.back => j.ours ? RoomWords.jobToRead : RoomWords.jobSentBack,
        RoomJobStatus.stopped => RoomWords.jobStopped,
        RoomJobStatus.done || null => RoomWords.jobDone,
      });

  /// One job: its name and how it stands, and under a running or an opened one everything that was said.
  List<Widget> _job(RoomLine j, AppSheetLook l) {
    final running = _room.open && (j.jobStatus == RoomJobStatus.doing || j.jobStatus == RoomJobStatus.back);
    final open = running || _opened.contains(j.id);
    return [
      RoomRow(
          key: ValueKey('rooms.job.${j.id}'),
          look: l,
          disc: false,
          icon: RemixIcons.briefcase_line,
          title: j.title,
          sub: [_state(j), if (j.needed != null) _d.t(RoomWords.by, [_d.date(j.needed!)])].join(', '),
          trailing: running ? const SizedBox.shrink() : null,
          onTap: running ? null : () => setState(() => _opened.contains(j.id) ? _opened.remove(j.id) : _opened.add(j.id))),
      if (open) ...[
        const SizedBox(height: 4),
        _said(j, l),
        for (final x in widget.page.lines)
          if (x.job == j.id && (x.kind == RoomLineKind.work || x.kind == RoomLineKind.change)) _said(x, l),
        if (running) ..._next(j, l),
        const SizedBox(height: 8),
      ],
    ];
  }

  Widget _said(RoomLine x, AppSheetLook l) {
    final when = _d.moment(x.at), name = _room.name;
    return RoomBubble(
        key: ValueKey('rooms.line.${x.id}'),
        look: l,
        ours: x.ours,
        copy: true,
        who: switch (x.kind) {
          RoomLineKind.work => x.ours ? _d.t(RoomWords.workOurs) : _d.t(RoomWords.workTheirs, [name]),
          RoomLineKind.change => x.ours ? _d.t(RoomWords.changeOurs) : _d.t(RoomWords.changeTheirs, [name]),
          _ => x.ours ? _d.t(RoomWords.jobOurs) : _d.t(RoomWords.jobTheirs, [name]),
        },
        what: x.text,
        files: x.files.isEmpty ? null : RoomFiles(x.files, dress: _d, dark: x.ours, onOpen: _opener(x.id)),
        // Work a Stick handed in went back without a press; a brief it wrote was sent by its owner.
        foot: x.stick.isEmpty
            ? '${x.by}, $when'
            : x.kind == RoomLineKind.work
                ? '${x.stick}, $when'
                : _d.t(RoomWords.writtenBy, [x.stick, x.by, when]));
  }

  /// What this owner can do with a running job.
  List<Widget> _next(RoomLine j, AppSheetLook l) {
    final toRead = j.jobStatus == RoomJobStatus.back;
    Widget line(String text) => Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(text, style: l.body(13, l.soft).copyWith(height: 1.4)));
    AppSheetButton button(String key, String label, VoidCallback onTap, {bool first = false}) => AppSheetButton(label,
        key: ValueKey('rooms.job.$key.${j.id}'), kind: first ? AppSheetButtonKind.filled : AppSheetButtonKind.outline, onTap: waiting ? null : onTap);
    return [
      if (j.ours && toRead) ...[
        button('yes', _d.t(RoomWords.jobYes), () => _show(() => widget.repository.jobDone(j.id)), first: true),
        const SizedBox(height: 8),
        button(
            'change',
            _d.t(RoomWords.jobAskChange),
            () => _write('job.change', _d.t(RoomWords.jobAskChange), _d.t(RoomWords.jobChangeHint), _d.t(RoomWords.sendIt), 2000,
                (text) => widget.repository.changeJob(j.id, text))),
        const SizedBox(height: 8),
      ] else if (j.ours)
        line(_d.t(RoomWords.jobThere, [_room.name]))
      else if (toRead)
        line(_d.t(RoomWords.jobRead))
      else ...[
        line(_d.t(RoomWords.jobHere)),
        button('write', _d.t(RoomWords.jobWrite), () => _work(j)),
        const SizedBox(height: 8),
      ],
      button('stop', _d.t(RoomWords.jobStop), () => _stop(j)),
    ];
  }
}

/// A brief in the owner's own words; [from] is the one their chief of staff wrote, which then goes.
class _BriefSheet extends StatefulWidget {
  final BusinessRoom room;
  final RoomBrief? from;
  final bool takesFiles;
  final BusinessRoomsRepository repository;
  final RoomsDress dress;
  const _BriefSheet(this.room, {required this.takesFiles, this.from, required this.repository, required this.dress});

  @override
  State<_BriefSheet> createState() => _BriefSheetState();
}

class _BriefSheetState extends State<_BriefSheet> with RoomAsks {
  late final _title = TextEditingController(text: widget.from?.title), _text = TextEditingController(text: widget.from?.text);
  late DateTime? _needed = widget.from?.needed;
  late final _attach = RoomAttach(widget.repository, files: widget.from?.files ?? const [], more: widget.takesFiles);
  bool _adding = false;
  late final _by = TextEditingController(text: _needed == null ? '' : widget.dress.date(_needed!));

  @override
  void dispose() {
    _title.dispose();
    _text.dispose();
    _by.dispose();
    super.dispose();
  }

  Future<void> _day() async {
    final now = DateUtils.dateOnly(DateTime.now()), needed = _needed;
    final day = await showDatePicker(
        context: context, initialDate: needed == null || needed.isBefore(now) ? now : needed, firstDate: now, lastDate: now.add(const Duration(days: 366)));
    if (day == null || !mounted) return;
    setState(() {
      _needed = day;
      _by.text = widget.dress.date(day);
    });
  }

  Future<void> _send() => asks(() async {
        final page = await widget.repository.sendJob(widget.room.id, title: _title.text, text: _text.text, needed: _needed, files: _attach.files),
            from = widget.from;
        if (from == null) {
          if (mounted) Navigator.pop(context, page);
          return;
        }
        await widget.repository.dropBrief(from.id);
        final after = await widget.repository.room(widget.room.id);
        if (mounted) Navigator.pop(context, after);
      });

  @override
  Widget build(BuildContext context) {
    final d = widget.dress, l = AppSheetLook.of(context);
    void typed() => setState(() => problem = null);
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      AppSheetHead(
          icon: RemixIcons.briefcase_line,
          tag: d.t(RoomWords.ownTitle).toUpperCase(),
          title: d.t(RoomWords.jobGiveTitle, [widget.room.name]),
          sub: d.t(RoomWords.jobGiveSub)),
      RoomField(d.t(RoomWords.jobTitle), _title, key: const ValueKey('rooms.job.title'), max: 120, onChanged: typed),
      RoomField(d.t(RoomWords.jobBrief), _text,
          key: const ValueKey('rooms.job.text'), hint: d.t(RoomWords.jobBriefHint), max: 4000, lines: 4, onChanged: typed),
      RoomField(d.t(RoomWords.needed), _by, key: const ValueKey('rooms.job.needed'), onTap: _day, onChanged: typed),
      const SizedBox(height: 4),
      RoomAttachList(_attach, dress: d, onWaiting: (v) => setState(() => _adding = v)),
      problemLine(l),
      AppSheetButton(d.t(RoomWords.jobSend),
          key: const ValueKey('rooms.job.send'),
          icon: RemixIcons.send_plane_line,
          onTap: waiting || _adding || _title.text.trim().isEmpty || _text.text.trim().isEmpty ? null : _send),
      const SizedBox(height: 10),
      AppSheetButton(d.t(RoomWords.cancel), kind: AppSheetButtonKind.outline, onTap: waiting ? null : () => Navigator.pop(context)),
    ]);
  }
}
