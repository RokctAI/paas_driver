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
import 'package:remixicon/remixicon.dart';

import 'business_rooms_data.dart';
import 'business_rooms_parts.dart';
import 'business_rooms_repository.dart';
import 'business_rooms_words.dart';

/// The businesses this one works with on the platform (agent queue item 299; Ray 2026-12-23: "Yes and renders fine"):
/// suppliers and customers with other owners. An owner invites another by email address; that owner says yes in their own
/// app. Then either may ask the other for a price, a delivery time or stock, and every answer waits for its owner's yes.
///
/// Draws only the content, in a column: the page around it (title, way back, scrolling) is the app's.
class BusinessRoomsView extends StatefulWidget {
  final BusinessRoomsRepository? repository;
  final RoomsDress dress;

  /// Opens one room. On the way back the app reads the list again with [BusinessRoomsViewState.reload].
  final ValueChanged<BusinessRoom> onOpen;
  const BusinessRoomsView({super.key, this.repository, this.dress = const RoomsDress(), required this.onOpen});

  @override
  State<BusinessRoomsView> createState() => BusinessRoomsViewState();
}

class BusinessRoomsViewState extends State<BusinessRoomsView> with RoomAsks {
  late final BusinessRoomsRepository _repository = widget.repository ?? BusinessRoomsRepository();
  BusinessRooms? _all;
  String? _failed;

  RoomsDress get _d => widget.dress;

  @override
  void initState() {
    super.initState();
    reload();
  }

  /// Reads the page again, for an app's pull to refresh.
  Future<void> reload() async {
    try {
      final all = await _repository.all();
      if (mounted) setState(() {
        _all = all;
        _failed = null;
      });
    } catch (e) {
      if (mounted) setState(() => _failed = ErrorPresenter.words(e));
    }
  }

  void _show(BusinessRooms? all) {
    if (all != null && mounted) setState(() => _all = all);
  }

  String _said(BusinessRoom r) {
    if (!r.open) return _d.t(RoomWords.ended);
    if (r.own) {
      return _d.t(switch (r.lastJob) {
        RoomLastJob.nothing => RoomWords.ownNew,
        RoomLastJob.toRead => RoomWords.lastToRead,
        RoomLastJob.there => RoomWords.lastThere,
        RoomLastJob.here => RoomWords.lastHere,
        RoomLastJob.sentBack => RoomWords.lastSentBack,
        RoomLastJob.done => RoomWords.lastDone,
        RoomLastJob.stopped => RoomWords.lastStopped,
      });
    }
    final topic = r.lastTopic;
    if (topic == null) return _d.t(RoomWords.nothingYet);
    // What waits for an answer from here comes first.
    final key = r.waiting > 0 && r.last != RoomLast.theySentTimes ? RoomLast.theyAsked : r.last;
    return _d.t(
        switch (key) {
          RoomLast.nothing => RoomWords.nothingYet,
          RoomLast.weAsked => RoomWords.weAsked,
          RoomLast.theyAsked => RoomWords.theyAsk,
          RoomLast.weAnswered => RoomWords.weAnswered,
          RoomLast.theyAnswered => RoomWords.theyAnswered,
          RoomLast.theySentTimes => RoomWords.lastTimes,
          RoomLast.meeting => RoomWords.lastMeeting,
        },
        [_d.about(topic)]);
  }

  Widget _room(BusinessRoom r, AppSheetLook l) => RoomRow(
      key: ValueKey('rooms.room.${r.id}'),
      look: l,
      icon: r.own ? RemixIcons.briefcase_line : RemixIcons.store_2_line,
      title: r.name,
      sub: _said(r),
      onTap: () => widget.onOpen(r));

  /// One press opens the room between two businesses of the same person, and goes there.
  Future<void> _open(OwnBusiness b) => asks(() async {
        final page = await _repository.openOwn(b.id);
        await reload();
        if (mounted) widget.onOpen(page.room);
      });

  @override
  Widget build(BuildContext context) {
    final l = _d.lookOf(context), all = _all;
    return Theme(
      data: Theme.of(context).copyWith(extensions: [...Theme.of(context).extensions.values.where((e) => e is! AppSheetLook), l]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        problemLine(l),
        if (all == null && _failed == null)
          const RoomsLoading()
        else if (all == null) ...[
          Text('${_d.t(RoomWords.failed)} $_failed', style: l.body(14, l.ink2)),
          const SizedBox(height: 12),
          AppSheetButton(_d.t(RoomWords.again), key: const ValueKey('rooms.again'), kind: AppSheetButtonKind.outline, onTap: () {
            setState(() => _failed = null);
            reload();
          }),
        ] else
          ..._page(all, l),
      ]),
    );
  }

  List<Widget> _page(BusinessRooms all, AppSheetLook l) => [
        for (final i in all.received)
          RoomRow(
              key: ValueKey('rooms.received.${i.id}'),
              look: l,
              icon: RemixIcons.store_2_line,
              title: i.name,
              sub: _d.t(RoomWords.wants),
              onTap: () async => _show(await _d.sheet<BusinessRooms>(context, (_) => _InvitationSheet(i, repository: _repository, dress: _d)))),
        if (all.own.isNotEmpty || all.rooms.any((r) => r.own)) ...[
          RoomHeading(_d.t(RoomWords.ownTitle), look: l),
          Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(_d.t(RoomWords.ownSub), style: l.body(13, l.soft).copyWith(height: 1.4))),
          for (final b in all.briefs)
            if (all.rooms.where((r) => r.id == b.room).firstOrNull case final room?)
              RoomRow(
                  key: ValueKey('rooms.brief.${b.id}'),
                  look: l,
                  icon: RemixIcons.quill_pen_line,
                  title: b.title,
                  sub: _d.t(RoomWords.briefRow, [b.name]),
                  onTap: () => widget.onOpen(room)),
          for (final r in all.rooms)
            if (r.own) _room(r, l),
          for (final b in all.own)
            RoomRow(
                key: ValueKey('rooms.own.${b.id}'),
                look: l,
                icon: RemixIcons.briefcase_line,
                title: b.name,
                sub: _d.t(RoomWords.ownClosed),
                trailing: RoomChip(_d.t(RoomWords.ownOpen), key: ValueKey('rooms.own.open.${b.id}'), look: l, onTap: waiting ? null : () => _open(b))),
          RoomHeading(_d.t(RoomWords.othersTitle), look: l),
        ],
        for (final r in all.rooms)
          if (!r.own) _room(r, l),
        if (all.rooms.every((r) => r.own) && all.received.isEmpty)
          Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(_d.t(RoomWords.empty), style: l.body(14, l.soft).copyWith(height: 1.4))),
        if (all.confirmEmail)
          Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(_d.t(RoomWords.confirmEmail), key: const ValueKey('rooms.confirm_email'), style: l.body(13, l.soft).copyWith(height: 1.4))),
        if (all.sent.isNotEmpty) RoomHeading(_d.t(RoomWords.invited), look: l),
        for (final s in all.sent)
          RoomRow(
              key: ValueKey('rooms.sent.${s.id}'),
              look: l,
              icon: RemixIcons.mail_send_line,
              title: s.to,
              sub: switch (s.status) {
                RoomSentStatus.waiting => _d.t(RoomWords.noAnswerYet, [s.until == null ? '' : _d.date(s.until!)]),
                RoomSentStatus.declined => _d.t(RoomWords.saidNo),
                RoomSentStatus.late => _d.t(RoomWords.tooLate),
              },
              trailing: s.status == RoomSentStatus.waiting
                  ? RoomChip(_d.t(RoomWords.takeBack),
                      key: ValueKey('rooms.take_back.${s.id}'), look: l, onTap: waiting ? null : () => asks(() async => _show(await _repository.takeBack(s.id))))
                  : null),
        const SizedBox(height: 10),
        AppSheetButton(_d.t(RoomWords.invite),
            key: const ValueKey('rooms.invite'),
            icon: RemixIcons.add_line,
            onTap: () async => _show(await _d.sheet<BusinessRooms>(context, (_) => _InviteSheet(repository: _repository, dress: _d)))),
      ];
}

/// The page's own shape while it loads.
class RoomsLoading extends StatelessWidget {
  const RoomsLoading({super.key});

  @override
  Widget build(BuildContext context) => Skeleton(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (var i = 0; i < 3; i++) const Padding(padding: EdgeInsets.only(bottom: 8), child: SkeletonBox(height: 66, radius: 16)),
        ]),
      );
}

class _InviteSheet extends StatefulWidget {
  final BusinessRoomsRepository repository;
  final RoomsDress dress;
  const _InviteSheet({required this.repository, required this.dress});

  @override
  State<_InviteSheet> createState() => _InviteSheetState();
}

class _InviteSheetState extends State<_InviteSheet> with RoomAsks {
  final _email = TextEditingController();
  Set<RoomTopic> _shares = {RoomTopic.price, RoomTopic.delivery};
  String? _stick;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.dress, l = AppSheetLook.of(context);
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      AppSheetHead(icon: RemixIcons.store_2_line, tag: d.t(RoomWords.title).toUpperCase(), title: d.t(RoomWords.invite), sub: d.t(RoomWords.inviteSub)),
      TextField(
          key: const ValueKey('rooms.invite.email'),
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          autocorrect: false,
          style: l.body(15, l.ink),
          onChanged: (_) => setState(() => problem = null),
          decoration: InputDecoration(hintText: d.t(RoomWords.ownersEmail))),
      RoomHeading(d.t(RoomWords.mayAsk), look: l),
      RoomChoices(
          dress: d,
          shares: _shares,
          stick: _stick,
          suggest: true,
          onChanged: (shares, stick) => setState(() {
                _shares = shares;
                _stick = stick;
              })),
      problemLine(l),
      AppSheetButton(d.t(RoomWords.send),
          key: const ValueKey('rooms.invite.send'),
          icon: RemixIcons.mail_send_line,
          onTap: waiting || _email.text.trim().isEmpty || _shares.isEmpty
              ? null
              : () => asks(() async {
                    final all = await widget.repository.invite(_email.text, stick: _stick, shares: _shares);
                    if (context.mounted) Navigator.pop(context, all);
                  })),
      const SizedBox(height: 10),
      AppSheetButton(d.t(RoomWords.cancel), kind: AppSheetButtonKind.outline, onTap: waiting ? null : () => Navigator.pop(context)),
    ]);
  }
}

class _InvitationSheet extends StatefulWidget {
  final RoomInvitation invitation;
  final BusinessRoomsRepository repository;
  final RoomsDress dress;
  const _InvitationSheet(this.invitation, {required this.repository, required this.dress});

  @override
  State<_InvitationSheet> createState() => _InvitationSheetState();
}

class _InvitationSheetState extends State<_InvitationSheet> with RoomAsks {
  Set<RoomTopic> _shares = {RoomTopic.price, RoomTopic.delivery};
  String? _stick;

  Future<void> _answer(Future<BusinessRooms> Function() what) => asks(() async {
        final all = await what();
        if (mounted) Navigator.pop(context, all);
      });

  @override
  Widget build(BuildContext context) {
    final d = widget.dress, l = AppSheetLook.of(context), i = widget.invitation;
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      AppSheetHead(
          icon: RemixIcons.store_2_line,
          tag: d.t(RoomWords.invitation).toUpperCase(),
          title: d.t(RoomWords.wantsTitle, [i.name]),
          sub: d.t(RoomWords.wantsSub, [i.by, i.email, d.topicsAnd(i.shares)])),
      RoomChoices(
          dress: d,
          shares: _shares,
          stick: _stick,
          suggest: true,
          onChanged: (shares, stick) => setState(() {
                _shares = shares;
                _stick = stick;
              })),
      Text(d.t(RoomWords.everyAnswer), style: l.body(13, l.soft).copyWith(height: 1.4)),
      const SizedBox(height: 14),
      problemLine(l),
      AppSheetButton(d.t(RoomWords.accept),
          key: const ValueKey('rooms.accept'),
          onTap: waiting || _shares.isEmpty ? null : () => _answer(() => widget.repository.accept(i.id, stick: _stick, shares: _shares))),
      const SizedBox(height: 10),
      AppSheetButton(d.t(RoomWords.decline),
          key: const ValueKey('rooms.decline'),
          kind: AppSheetButtonKind.outline,
          onTap: waiting ? null : () => _answer(() => widget.repository.decline(i.id))),
    ]);
  }
}
