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

import 'business_rooms_data.dart';
import 'business_rooms_parts.dart';
import 'business_rooms_repository.dart';
import 'business_rooms_words.dart';

/// How long two owners can meet, in minutes (Pulsar's pulsar.business_meetings).
const List<int> roomMinutes = [15, 30, 45, 60, 90, 120];

/// The other owner wants to meet: this one ticks up to three of their own free times and sends those (Ray 2026-12-25:
/// "let your stick talk to my stick and arrange date"). The other side sees only what is sent.
class RoomTimesToSend extends StatefulWidget {
  final RoomLine question;
  final String name;
  final BusinessRoomsRepository repository;
  final RoomsDress dress;

  /// The room as it is afterwards; null when it must be read again.
  final void Function(RoomPage? page) onChanged;
  const RoomTimesToSend(this.question, {super.key, required this.name, required this.repository, required this.dress, required this.onChanged});

  @override
  State<RoomTimesToSend> createState() => _RoomTimesToSendState();
}

class _RoomTimesToSendState extends State<RoomTimesToSend> with RoomAsks {
  static const _most = 3;
  late final Set<String> _picked = {...widget.question.free.take(_most).map((t) => t.at)};

  Future<void> _words() async {
    final d = widget.dress, q = widget.question;
    final page = await d.sheet<RoomPage>(
        context,
        (_) => RoomWriteSheet(
            dress: d,
            tag: d.t(RoomWords.meeting),
            title: d.t(RoomWords.answerTitle, [widget.name]),
            sub: d.asked(q.asked!),
            label: d.t(RoomWords.yourAnswer),
            send: d.t(RoomWords.sendIt),
            max: 600,
            onSend: (text) => widget.repository.answer(q.id, text)));
    if (page != null) widget.onChanged(page);
  }

  Future<void> _skip() async {
    final d = widget.dress;
    if (!await d.sure(context,
        title: d.t(RoomWords.skipTitle), sub: d.t(RoomWords.skipSub, [widget.name]), yes: d.t(RoomWords.dontAnswer), no: d.t(RoomWords.cancel))) {
      return;
    }
    if (!mounted) return;
    await asks(() async {
      await widget.repository.skip(widget.question.id);
      widget.onChanged(null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.dress, l = d.lookOf(context), free = widget.question.free;
    return RoomCard(
      look: l,
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(d.t(RoomWords.timesTitle, [widget.name]), style: l.head(17, l.ink)),
        const SizedBox(height: 10),
        Text(free.isEmpty ? d.t(RoomWords.timesNone) : d.t(RoomWords.timesSub, [widget.name]), style: l.body(13.5, l.soft).copyWith(height: 1.4)),
        const SizedBox(height: 12),
        if (free.isNotEmpty) ...[
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final t in free)
              RoomChip(d.clock(t),
                  key: ValueKey('rooms.free.${t.at}'),
                  look: l,
                  on: _picked.contains(t.at),
                  onTap: waiting || (!_picked.contains(t.at) && _picked.length >= _most)
                      ? null
                      : () => setState(() => _picked.contains(t.at) ? _picked.remove(t.at) : _picked.add(t.at))),
          ]),
          const SizedBox(height: 14),
        ],
        problemLine(l),
        if (free.isNotEmpty) ...[
          AppSheetButton(d.t(RoomWords.timesSend),
              key: const ValueKey('rooms.times.send'),
              onTap: waiting || _picked.isEmpty
                  ? null
                  : () => asks(() async => widget.onChanged(
                      await widget.repository.offerTimes(widget.question.id, [for (final t in free) if (_picked.contains(t.at)) t])))),
          const SizedBox(height: 8),
        ],
        AppSheetButton(d.t(RoomWords.timesWords),
            key: const ValueKey('rooms.answer.write'),
            kind: free.isEmpty ? AppSheetButtonKind.filled : AppSheetButtonKind.outline,
            onTap: waiting ? null : _words),
        const SizedBox(height: 8),
        AppSheetButton(d.t(RoomWords.dontAnswer),
            key: const ValueKey('rooms.answer.skip'), kind: AppSheetButtonKind.outline, onTap: waiting ? null : _skip),
      ]),
    );
  }
}

/// Times the other owner sent: one of them goes into both calendars.
class RoomTimesToPick extends StatefulWidget {
  final RoomLine line;
  final BusinessRoomsRepository repository;
  final RoomsDress dress;
  final void Function(RoomPage? page) onChanged;
  const RoomTimesToPick(this.line, {super.key, required this.repository, required this.dress, required this.onChanged});

  @override
  State<RoomTimesToPick> createState() => _RoomTimesToPickState();
}

class _RoomTimesToPickState extends State<RoomTimesToPick> with RoomAsks {
  RoomTime? _pick;

  @override
  Widget build(BuildContext context) {
    final d = widget.dress, l = d.lookOf(context), pick = _pick;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: RoomCard(
        look: l,
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(d.t(RoomWords.timesPick), style: l.body(13.5, l.soft).copyWith(height: 1.4)),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final t in widget.line.times)
              RoomChip(d.clock(t), key: ValueKey('rooms.pick.${t.at}'), look: l, on: t.at == pick?.at, onTap: waiting ? null : () => setState(() => _pick = t)),
          ]),
          const SizedBox(height: 14),
          problemLine(l),
          AppSheetButton(d.t(RoomWords.timesTake),
              key: const ValueKey('rooms.times.take'),
              onTap: waiting || pick == null ? null : () => asks(() async => widget.onChanged(await widget.repository.takeTime(widget.line.id, pick)))),
        ]),
      ),
    );
  }
}
