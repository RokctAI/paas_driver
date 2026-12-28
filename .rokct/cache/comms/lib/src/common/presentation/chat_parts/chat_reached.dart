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

/// How far a person's newest chat message has got (queue item 161; first
/// built in the Sticks app, Ray 2026-12-19, as Claude Duet shows it).
enum ChatReached {
  /// On its way to the server.
  sending,

  /// The server has it.
  sent,

  /// The other side took it up.
  seen,
}

/// The small white dot of a [ChatReachedMark], fainter while the message is
/// still [ChatReached.sending]. [round] is how round its corners are (1 a
/// circle), for a chat that grows the dot into something else.
class ChatReachedDot extends StatelessWidget {
  final ChatReached state;
  final double round;

  /// The thin rim that keeps the white dot seen on a light page.
  final Color rim;
  const ChatReachedDot({super.key, required this.state, required this.rim, this.round = 1});

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final size = box.biggest.shortestSide.isFinite ? box.biggest.shortestSide : ChatReachedMark.dot;
        return Opacity(
          opacity: state == ChatReached.sending ? .45 : 1,
          child: DecoratedBox(
            key: const ValueKey('chat.reached.dot'),
            decoration: ShapeDecoration(
              color: Colors.white,
              shape: RoundedSuperellipseBorder(
                borderRadius: BorderRadius.circular(size / 2 * round.clamp(0.0, 1.0)),
                side: BorderSide(color: rim, width: .8),
              ),
            ),
          ),
        );
      });
}

/// Under a person's newest message, while nothing from the other side is
/// below it: a small white dot and one word, Sending, Sent, then Seen. No
/// ticks, and no mark under older messages. [word] is the app's own word
/// for [state].
class ChatReachedMark extends StatelessWidget {
  final ChatReached state;
  final String word;

  /// The word's colour; the page's hint colour when null.
  final Color? color;

  /// The dot's rim; the page's divider colour when null.
  final Color? rim;
  const ChatReachedMark({super.key, required this.state, required this.word, this.color, this.rim});

  static const dot = 7.0;

  @override
  Widget build(BuildContext context) {
    final style = DefaultTextStyle.of(context).style.merge(TextStyle(color: color ?? Theme.of(context).hintColor, fontSize: 12));
    return Semantics(
      label: word,
      excludeSemantics: true,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        SizedBox.square(dimension: dot, child: ChatReachedDot(state: state, rim: rim ?? Theme.of(context).dividerColor)),
        const SizedBox(width: 5),
        Text(word, key: ValueKey('chat.reached.${state.name}'), style: style),
      ]),
    );
  }
}
