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

import 'dart:typed_data';

import 'package:base_sdk/src/presentation/components/app_sheet.dart';
import 'package:base_sdk/src/services/error_presenter.dart';
import 'package:flutter/material.dart';
import 'package:jiffy/jiffy.dart';
import 'package:remixicon/remixicon.dart';

import '../blind/blind_mode.dart' show blindText;
import 'business_rooms_data.dart';
import 'business_rooms_repository.dart';
import 'business_rooms_words.dart';

/// A Stick of this business that can write the answers.
class RoomStick {
  final String id, name;
  const RoomStick(this.id, this.name);
}

/// How an app shows the rooms: its look, its sheets, its words, and its Sticks (the first one is suggested).
class RoomsDress {
  final AppSheetLook? look;
  final Widget Function(Widget child)? wrap;
  final String Function(String key)? translate;

  /// A day in words, "6 January".
  final String Function(DateTime day)? dateWords;
  final Future<List<RoomStick>> Function()? sticks;

  /// Lets the owner pick a file on their phone (null when they picked none), and shows one or keeps it. An app without them
  /// shows the names only.
  final Future<({String name, Uint8List bytes})?> Function()? pickFile;
  final void Function(BuildContext context, String name, Future<Uint8List> bytes)? openFile;
  const RoomsDress({this.look, this.wrap, this.translate, this.dateWords, this.sticks, this.pickFile, this.openFile});

  String t(String key, [List<Object?> args = const []]) => blindText(key, args, translate);
  AppSheetLook lookOf(BuildContext context) => look ?? AppSheetLook.of(context);
  String date(DateTime d) => dateWords?.call(d) ?? Jiffy.parseFromDateTime(d).format(pattern: 'd MMMM');

  String moment(DateTime? at) {
    if (at == null) return '';
    final time = Jiffy.parseFromDateTime(at).format(pattern: 'HH:mm');
    return '${DateUtils.isSameDay(at, DateTime.now()) ? t(RoomWords.today) : date(at)} $time';
  }

  Future<T?> sheet<T>(BuildContext context, WidgetBuilder builder) => showAppSheet<T>(context, builder, look: look, wrap: wrap);

  Future<bool> sure(BuildContext context, {required String title, required String sub, required String yes, required String no, bool danger = false}) =>
      askAppConfirm(context,
          icon: RemixIcons.close_circle_line,
          tag: t(RoomWords.title).toUpperCase(),
          title: title,
          sub: sub,
          yes: yes,
          no: no,
          danger: danger,
          yesKey: const ValueKey('rooms.sure'),
          look: look,
          wrap: wrap);

  /// A time on this business's own clock, "5 January 09:30".
  String clock(RoomTime at) => '${date(at.wall)} ${Jiffy.parseFromDateTime(at.wall).format(pattern: 'HH:mm')}';

  /// "Maize meal, 10 kg, 50 bags, by 5 January", or "The new price list, 30 minutes, from 5 January".
  String asked(RoomAsked a) => a.topic == RoomTopic.meeting
      ? [a.what, if (a.many.isNotEmpty) t(RoomWords.minutes, [a.many]), if (a.needed != null) t(RoomWords.fromDay, [date(a.needed!)])].join(', ')
      : [a.what, if (a.many.isNotEmpty) a.many, if (a.needed != null) t(RoomWords.by, [date(a.needed!)])].join(', ');

  String topic(RoomTopic x) => t(switch (x) {
        RoomTopic.price => RoomWords.price,
        RoomTopic.delivery => RoomWords.delivery,
        RoomTopic.stock => RoomWords.stock,
        RoomTopic.meeting => RoomWords.meeting,
      });

  /// "a price", as in "Answered you about a price".
  String about(RoomTopic x) => switch (x) {
        RoomTopic.price => t(RoomWords.aPrice),
        RoomTopic.delivery => t(RoomWords.aDelivery),
        RoomTopic.stock => topic(x).toLowerCase(),
        RoomTopic.meeting => t(RoomWords.aMeeting),
      };

  /// "Prices, delivery times": what may be asked about.
  String topics(Iterable<RoomTopic> all) {
    final words = [for (final x in all) t(plural(x))];
    return [...words.take(1), for (final w in words.skip(1)) w.toLowerCase()].join(', ');
  }

  /// The same inside a sentence: "prices, delivery times and stock".
  String topicsAnd(Iterable<RoomTopic> all) {
    final words = [for (final x in all) t(plural(x)).toLowerCase()];
    return words.length < 2 ? words.join() : t(RoomWords.and, [words.sublist(0, words.length - 1).join(', '), words.last]);
  }

  static String plural(RoomTopic x) => switch (x) {
        RoomTopic.price => RoomWords.prices,
        RoomTopic.delivery => RoomWords.deliveries,
        RoomTopic.stock => RoomWords.stock,
        RoomTopic.meeting => RoomWords.meetings,
      };
}

/// One call at a time, and its reason when the server refuses.
mixin RoomAsks<W extends StatefulWidget> on State<W> {
  bool waiting = false;
  String? problem;

  Future<void> asks(Future<void> Function() what) async {
    setState(() {
      waiting = true;
      problem = null;
    });
    try {
      await what();
    } catch (e) {
      if (mounted) setState(() => problem = ErrorPresenter.words(e));
    }
    if (mounted) setState(() => waiting = false);
  }

  Widget problemLine(AppSheetLook l) => problem == null
      ? const SizedBox.shrink()
      : Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(problem!, key: const ValueKey('rooms.problem'), style: l.body(13.5, l.alert)));
}

class RoomCard extends StatelessWidget {
  final AppSheetLook look;
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  const RoomCard({super.key, required this.look, required this.child, this.padding = const EdgeInsets.all(12), this.onTap});

  @override
  Widget build(BuildContext context) => Semantics(
        button: onTap != null,
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: Container(
              padding: padding,
              decoration: BoxDecoration(color: look.card, borderRadius: BorderRadius.circular(16), border: Border.all(color: look.rule)),
              child: child),
        ),
      );
}

/// A card row: a picture, a name, a line under it, and what stands at its end.
class RoomRow extends StatelessWidget {
  final AppSheetLook look;
  final IconData icon;
  final String title, sub;

  /// The picture on a disc, as a business or a Stick has it.
  final bool disc;
  final Widget? trailing;
  final VoidCallback? onTap;
  const RoomRow({super.key, required this.look, required this.icon, required this.title, required this.sub, this.disc = true, this.trailing, this.onTap});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: RoomCard(
          look: look,
          onTap: onTap,
          child: Row(children: [
            if (disc)
              Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: look.rule, shape: BoxShape.circle),
                  child: Icon(icon, size: 18, color: look.ink2))
            else
              Icon(icon, size: 20, color: look.ink2),
            const SizedBox(width: 12),
            Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: look.label(14.5, look.ink)),
              if (sub.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 2), child: Text(sub, style: look.body(12.5, look.soft))),
            ])),
            if (trailing != null)
              Padding(padding: const EdgeInsets.only(left: 10), child: trailing)
            else if (onTap != null)
              Text('›', style: look.label(18, look.soft)),
          ]),
        ),
      );
}

class RoomChip extends StatelessWidget {
  final String label;
  final AppSheetLook look;
  final bool on;
  final VoidCallback? onTap;
  const RoomChip(this.label, {super.key, required this.look, this.on = false, this.onTap});

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: on,
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(
                color: on ? look.ink : look.card, borderRadius: BorderRadius.circular(999), border: Border.all(color: on ? look.ink : look.rule)),
            child: Text(label, style: look.label(12, on ? look.onInk : look.ink)),
          ),
        ),
      );
}

class RoomHeading extends StatelessWidget {
  final String text;
  final AppSheetLook look;
  const RoomHeading(this.text, {super.key, required this.look});

  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 6),
      child: Text(text.toUpperCase(), style: look.label(11.5, look.soft).copyWith(letterSpacing: 1.4)));
}

/// What the other business may ask about, and the Stick that writes the answers. The owner reads each one first.
class RoomChoices extends StatefulWidget {
  final RoomsDress dress;
  final Set<RoomTopic> shares;
  final String? stick;

  /// A new choice of Stick: suggest the first one.
  final bool suggest;
  final void Function(Set<RoomTopic> shares, String? stick) onChanged;
  const RoomChoices({super.key, required this.dress, required this.shares, required this.stick, this.suggest = false, required this.onChanged});

  @override
  State<RoomChoices> createState() => _RoomChoicesState();
}

class _RoomChoicesState extends State<RoomChoices> {
  late final _shares = {...widget.shares};
  late String? _stick = widget.stick;
  List<RoomStick> _sticks = const [];

  @override
  void initState() {
    super.initState();
    widget.dress.sticks?.call().then((all) {
      if (!mounted) return;
      setState(() => _sticks = all);
      if (widget.suggest && _stick == null && all.isNotEmpty) _set(() => _stick = all.first.id);
    }, onError: (_) {});
  }

  void _set(VoidCallback change) {
    setState(change);
    widget.onChanged({..._shares}, _stick);
  }

  Future<void> _change() async {
    final d = widget.dress;
    final pick = await askAppMenu<(String?,)>(
        context,
        [
          for (final s in _sticks) AppSheetChoice((s.id,), RemixIcons.quill_pen_line, s.name, key: ValueKey('rooms.stick.${s.id}')),
          AppSheetChoice((null,), RemixIcons.user_line, d.t(RoomWords.nobody), sub: d.t(RoomWords.nobodySub), key: const ValueKey('rooms.stick.none')),
        ],
        head: AppSheetHead(icon: RemixIcons.quill_pen_line, title: d.t(RoomWords.whoWrites)),
        look: d.look,
        wrap: d.wrap);
    if (pick != null && mounted) _set(() => _stick = pick.$1);
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.dress, l = AppSheetLook.of(context);
    final stick = _sticks.where((s) => s.id == _stick).firstOrNull;
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final (topic, sub) in [
        (RoomTopic.price, RoomWords.pricesSub),
        (RoomTopic.delivery, RoomWords.deliveriesSub),
        (RoomTopic.stock, RoomWords.stockSub),
        (RoomTopic.meeting, RoomWords.meetingsSub),
      ])
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(children: [
            Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(d.t(RoomsDress.plural(topic)), style: l.label(14.5, l.ink)),
              Padding(padding: const EdgeInsets.only(top: 2), child: Text(d.t(sub), style: l.body(12.5, l.soft))),
            ])),
            Switch(
                key: ValueKey('rooms.share.${topic.name}'),
                value: _shares.contains(topic),
                onChanged: (v) => _set(() => v ? _shares.add(topic) : _shares.remove(topic))),
          ]),
        ),
      RoomRow(
          key: const ValueKey('rooms.stick'),
          look: l,
          icon: stick == null ? RemixIcons.user_line : RemixIcons.quill_pen_line,
          title: stick?.name ?? d.t(RoomWords.nobody),
          sub: d.t(stick == null ? RoomWords.nobodySub : RoomWords.writes),
          trailing: _sticks.isEmpty ? const SizedBox.shrink() : RoomChip(d.t(RoomWords.change), key: const ValueKey('rooms.stick.change'), look: l, onTap: _change)),
      const SizedBox(height: 6),
    ]);
  }
}

/// The files that came along with a brief or with work. A tap opens one.
class RoomFiles extends StatelessWidget {
  final List<RoomFile> files;
  final RoomsDress dress;

  /// On our own dark bubble.
  final bool dark;
  final void Function(RoomFile file)? onOpen, onTakeOff;
  const RoomFiles(this.files, {super.key, required this.dress, this.dark = false, this.onOpen, this.onTakeOff});

  static String _size(int bytes) => bytes >= 1024 * 1024 ? '${(bytes / 1024 / 1024).toStringAsFixed(1)} MB' : '${(bytes / 1024).ceil()} KB';

  @override
  Widget build(BuildContext context) {
    final l = AppSheetLook.of(context), ink = dark ? l.onInk : l.ink, soft = dark ? l.onInk.withValues(alpha: .7) : l.soft;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final f in files)
        Semantics(
          button: onOpen != null,
          child: GestureDetector(
            key: ValueKey('rooms.file.${f.id}'),
            onTap: onOpen == null ? null : () => onOpen!(f),
            behavior: HitTestBehavior.opaque,
            child: Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: dark ? l.onInk.withValues(alpha: .35) : l.rule)),
              child: Row(children: [
                Icon(f.picture ? RemixIcons.image_line : RemixIcons.file_line, size: 18, color: ink),
                const SizedBox(width: 10),
                Expanded(child: Text(f.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: l.label(13.5, ink))),
                if (f.size > 0) Padding(padding: const EdgeInsets.only(left: 8), child: Text(_size(f.size), style: l.body(12, soft))),
                if (onTakeOff != null)
                  IconButton(
                      key: ValueKey('rooms.file.off.${f.id}'),
                      tooltip: dress.t(RoomWords.fileOff),
                      visualDensity: VisualDensity.compact,
                      icon: Icon(RemixIcons.close_line, size: 18, color: soft),
                      onPressed: () => onTakeOff!(f)),
              ]),
            ),
          ),
        ),
    ]);
  }
}

/// The files the owner puts with a brief or with work, before it is sent.
class RoomAttach {
  final BusinessRoomsRepository repository;
  final List<RoomFile> files;

  /// Whether the owner can add one here.
  final bool more;
  RoomAttach(this.repository, {List<RoomFile> files = const [], this.more = true}) : files = [...files];
}

/// The files that go along, each with a way to take it off, and the button that adds one.
class RoomAttachList extends StatefulWidget {
  final RoomAttach attach;
  final RoomsDress dress;
  final ValueChanged<bool> onWaiting;
  const RoomAttachList(this.attach, {super.key, required this.dress, required this.onWaiting});

  @override
  State<RoomAttachList> createState() => _RoomAttachListState();
}

class _RoomAttachListState extends State<RoomAttachList> with RoomAsks {
  Future<void> _add() async {
    final d = widget.dress, picked = await d.pickFile!();
    if (picked == null || !mounted) return;
    if (picked.bytes.length > BusinessRoomsRepository.maxFileBytes) {
      setState(() => problem = d.t(RoomWords.fileTooBig));
      return;
    }
    widget.onWaiting(true);
    await asks(() async => widget.attach.files.add(await widget.attach.repository.addFile(picked.name, picked.bytes)));
    if (mounted) widget.onWaiting(false);
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.dress, l = AppSheetLook.of(context), files = widget.attach.files;
    final more = d.pickFile != null && widget.attach.more && files.length < BusinessRoomsRepository.mostFiles;
    if (!more && files.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (files.isNotEmpty) ...[
          RoomFiles(files, dress: d, onTakeOff: waiting ? null : (f) => setState(() => files.remove(f))),
          const SizedBox(height: 10),
        ],
        problemLine(l),
        if (more)
          AppSheetButton(d.t(RoomWords.fileAdd),
              key: const ValueKey('rooms.file.add'), kind: AppSheetButtonKind.outline, icon: RemixIcons.attachment_2, onTap: waiting ? null : _add),
      ]),
    );
  }
}

/// Something one of the two said.
class RoomBubble extends StatelessWidget {
  final AppSheetLook look;
  final String who, what, foot;
  final bool ours;

  /// The words can be picked and copied, for work that is used somewhere else.
  final bool copy;

  /// What came along, under the words.
  final Widget? files;
  const RoomBubble(
      {super.key, required this.look, required this.who, required this.what, required this.foot, required this.ours, this.copy = false, this.files});

  @override
  Widget build(BuildContext context) {
    final l = look;
    return Padding(
      padding: EdgeInsets.only(bottom: 12, left: ours ? 36 : 0, right: ours ? 0 : 36),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: ours ? l.ink : l.card, borderRadius: BorderRadius.circular(16), border: Border.all(color: ours ? l.ink : l.rule)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(who, style: l.label(12.5, ours ? l.onInk : l.ink2)),
          const SizedBox(height: 4),
          if (copy)
            SelectableText(what, style: l.body(14.5, ours ? l.onInk : l.ink).copyWith(height: 1.4))
          else
            Text(what, style: l.body(14.5, ours ? l.onInk : l.ink).copyWith(height: 1.4)),
          if (files != null) files!,
          const SizedBox(height: 6),
          Text(foot, style: l.body(12, ours ? l.onInk.withValues(alpha: .7) : l.soft)),
        ]),
      ),
    );
  }
}

/// Something that happened, on a line of its own.
class RoomEvent extends StatelessWidget {
  final String text;
  final AppSheetLook look;
  const RoomEvent(this.text, {super.key, required this.look});

  @override
  Widget build(BuildContext context) =>
      Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(text, textAlign: TextAlign.center, style: look.body(12.5, look.soft)));
}

/// A field in a sheet of the rooms.
class RoomField extends StatelessWidget {
  final String label;
  final String? hint;
  final TextEditingController text;
  final int? max;
  final int lines;
  final VoidCallback? onTap;
  final VoidCallback onChanged;
  const RoomField(this.label, this.text, {super.key, this.hint, this.max, this.lines = 1, this.onTap, required this.onChanged});

  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
          controller: text,
          readOnly: onTap != null,
          onTap: onTap,
          maxLength: max,
          minLines: lines > 1 ? lines : null,
          maxLines: lines > 1 ? 12 : 1,
          textCapitalization: TextCapitalization.sentences,
          style: AppSheetLook.of(context).body(15, AppSheetLook.of(context).ink),
          onChanged: (_) => onChanged(),
          decoration: InputDecoration(labelText: label, helperText: hint, helperMaxLines: 3, counterText: '')));
}

/// Longer words in a sheet, with one button that sends them: an answer, a change, the work.
class RoomWriteSheet extends StatefulWidget {
  final RoomsDress dress;
  final String tag, title, label, send, text;
  final String? sub;
  final int max;
  final String keyName;
  final Future<RoomPage> Function(String text) onSend;

  /// Files that go along, for work.
  final RoomAttach? attach;
  const RoomWriteSheet(
      {super.key,
      required this.dress,
      required this.tag,
      required this.title,
      required this.label,
      required this.send,
      required this.onSend,
      required this.max,
      this.keyName = 'answer',
      this.attach,
      this.sub,
      this.text = ''});

  @override
  State<RoomWriteSheet> createState() => _RoomWriteSheetState();
}

class _RoomWriteSheetState extends State<RoomWriteSheet> with RoomAsks {
  late final _text = TextEditingController(text: widget.text);
  bool _adding = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget, d = w.dress, l = AppSheetLook.of(context);
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      AppSheetHead(icon: RemixIcons.quill_pen_line, tag: w.tag.toUpperCase(), title: w.title, sub: w.sub),
      TextField(
          key: ValueKey('rooms.${w.keyName}.text'),
          controller: _text,
          minLines: 2,
          maxLines: 8,
          maxLength: w.max,
          textCapitalization: TextCapitalization.sentences,
          style: l.body(15, l.ink),
          onChanged: (_) => setState(() => problem = null),
          decoration: InputDecoration(labelText: w.label)),
      const SizedBox(height: 12),
      if (w.attach != null) RoomAttachList(w.attach!, dress: d, onWaiting: (v) => setState(() => _adding = v)),
      problemLine(l),
      AppSheetButton(w.send,
          key: ValueKey('rooms.${w.keyName}.send'),
          onTap: waiting || _adding || _text.text.trim().isEmpty
              ? null
              : () => asks(() async {
                    final page = await w.onSend(_text.text);
                    if (context.mounted) Navigator.pop(context, page);
                  })),
      const SizedBox(height: 10),
      AppSheetButton(d.t(RoomWords.cancel), kind: AppSheetButtonKind.outline, onTap: waiting ? null : () => Navigator.pop(context)),
    ]);
  }
}
