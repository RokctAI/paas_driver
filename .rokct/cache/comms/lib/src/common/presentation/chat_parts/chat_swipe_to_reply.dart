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
import 'dart:math' as math;

import 'package:base_sdk/src/presentation/theme/app_style.dart' show AppStyle;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:remixicon/remixicon.dart';

/// Swipe a chat message to the right to reply to it, for any app's chat
/// (queue item 161, Ray 2026-12-20: "If in comms or base SDK not in agent
/// they all get it"; first built in the Sticks app, Ray 2026-12-17 and
/// 2026-12-19). The message follows the finger up to [replyAt], and passing
/// [replyAt] buzzes once. While the message moves, a round reply mark shows
/// in the space it leaves: dimmed until letting go would reply, then filled.
/// At rest it doesn't show. Letting go past it replies; pulling back first
/// cancels. A drag that starts at the screen's left edge is left to back
/// navigation, and a mostly up-and-down drag stays a scroll. On a computer
/// it is off (a mouse clicks rather than swipes), so a chat keeps a small
/// Reply button as well.
class ChatSwipeToReply extends StatefulWidget {
  final Widget child;

  /// Null turns the swipe off (a message that can't be replied to).
  final VoidCallback? onReply;

  /// The buzz when the swipe passes [replyAt]. Null gives a light tap;
  /// an app with a "no vibration" setting passes its own.
  final void Function(BuildContext context)? buzz;

  /// The mark's colours: [markColor] when letting go would reply (the
  /// app's main colour when null), [restColor] and [restIconColor] before.
  final Color? markColor;
  final Color? restColor;
  final Color? restIconColor;

  const ChatSwipeToReply({
    super.key,
    required this.child,
    required this.onReply,
    this.buzz,
    this.markColor,
    this.restColor,
    this.restIconColor,
  });

  /// How far the message moves before letting go replies.
  static const replyAt = 56.0;

  /// The furthest the message moves.
  static const furthest = 72.0;

  /// Drags that start this close to the left edge are back navigation.
  static const edge = 32.0;

  /// The round reply mark shown while a message is swiped.
  static const mark = 34.0;

  /// Phones and the web swipe; computers only tap. Tests set it.
  static bool Function() on = () =>
      kIsWeb || !const [TargetPlatform.windows, TargetPlatform.linux, TargetPlatform.macOS].contains(defaultTargetPlatform);

  @override
  State<ChatSwipeToReply> createState() => _ChatSwipeToReplyState();
}

class _ChatSwipeToReplyState extends State<ChatSwipeToReply> with SingleTickerProviderStateMixin {
  // Made on the first swipe: a row that was never swiped makes none, so
  // nothing is made in dispose after the row has left the screen.
  AnimationController? _backMade;
  AnimationController get _back =>
      _backMade ??= AnimationController(vsync: this, duration: const Duration(milliseconds: 150))..addListener(_follow);
  double _dx = 0;
  double _from = 0;
  bool _armed = false;
  bool _live = false;

  void _follow() => setState(() => _dx = _from * (1 - _back.value));

  void _start(DragStartDetails d) {
    _back.stop();
    _live = d.globalPosition.dx > ChatSwipeToReply.edge;
    _armed = false;
  }

  void _move(DragUpdateDetails d) {
    if (!_live) return;
    // A left swipe never turns into a reply; past the reply point the
    // message moves at a third of the finger's speed.
    var dx = math.max(0.0, _dx + d.delta.dx * (_dx > ChatSwipeToReply.replyAt ? 1 / 3 : 1));
    dx = math.min(dx, ChatSwipeToReply.furthest);
    final armed = dx >= ChatSwipeToReply.replyAt;
    if (armed && !_armed) (widget.buzz ?? (_) => HapticFeedback.selectionClick())(context);
    setState(() {
      _dx = dx;
      _armed = armed;
    });
  }

  void _end([DragEndDetails? _]) {
    final reply = _live && _armed;
    _live = false;
    _armed = false;
    _from = _dx;
    _back.forward(from: 0);
    if (reply) widget.onReply?.call();
  }

  @override
  void dispose() {
    _backMade?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.onReply == null || !ChatSwipeToReply.on()) return widget.child;
    return GestureDetector(
      key: const ValueKey('chat.message.swipe'),
      behavior: HitTestBehavior.translucent,
      onHorizontalDragStart: _start,
      onHorizontalDragUpdate: _move,
      onHorizontalDragEnd: _end,
      onHorizontalDragCancel: _end,
      child: Stack(clipBehavior: Clip.none, fit: StackFit.passthrough, children: [
        Transform.translate(offset: Offset(_dx, 0), child: widget.child),
        if (_dx > 0)
          Positioned(
            left: 10,
            top: 0,
            bottom: 0,
            child: IgnorePointer(
              child: Center(
                child: ChatSwipeReplyMark(
                  key: const ValueKey('chat.message.swipe.mark'),
                  progress: _dx / ChatSwipeToReply.replyAt,
                  ready: _armed,
                  color: widget.markColor,
                  restColor: widget.restColor,
                  restIconColor: widget.restIconColor,
                ),
              ),
            ),
          ),
      ]),
    );
  }
}

/// The round reply mark beside a swiped message: it grows in with the swipe,
/// dimmed, and fills in [color] once letting go would reply.
class ChatSwipeReplyMark extends StatelessWidget {
  /// How far the swipe is toward the reply point, 0 to 1 (more past it).
  final double progress;

  /// Letting go now replies.
  final bool ready;

  final Color? color;
  final Color? restColor;
  final Color? restIconColor;
  const ChatSwipeReplyMark({super.key, required this.progress, required this.ready, this.color, this.restColor, this.restIconColor});

  @override
  Widget build(BuildContext context) {
    final t = progress.clamp(0.0, 1.0);
    final rest = restColor ?? Theme.of(context).dividerColor;
    final restIcon = restIconColor ?? Theme.of(context).hintColor;
    return Opacity(
      opacity: ready ? 1 : (0.4 + 0.6 * t).clamp(0.0, 1.0),
      child: AnimatedScale(
        scale: ready ? 1.0 : 0.6 + 0.3 * t,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutBack,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          width: ChatSwipeToReply.mark,
          height: ChatSwipeToReply.mark,
          decoration: BoxDecoration(shape: BoxShape.circle, color: ready ? (color ?? AppStyle.primary) : rest),
          child: Icon(RemixIcons.reply_line, size: 18, color: ready ? Colors.white : restIcon),
        ),
      ),
    );
  }
}
