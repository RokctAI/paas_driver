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

import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:in_app_review/in_app_review.dart';

/// The answer on the shared "How is it going?" card ([CheckInCard]).
enum CheckInAnswer {
  good,
  fine,
  bad;

  /// Good and Fine open the store's rate-this-app prompt (once ever).
  bool get asksForRating => this != bad;

  static CheckInAnswer? parse(Object? v) => CheckInAnswer.values.where((a) => a.name == v).firstOrNull;
}

/// Where the "How is it going?" card stands on this install (Ray,
/// 2026-12-19: "The modals once but this how is it going many times. If they
/// ignored it show them once a day or two. If they react to it show them once
/// in a while like once a week or two"). Moved from the Sticks app
/// 2026-12-20 (queue item 150). The app keeps it on the phone: the answer
/// and its times, never anything the person wrote.
class CheckInState {
  /// When the app first looked at the card's timing.
  final DateTime? firstSeen;

  /// When the card is due next.
  final DateTime? nextAt;

  /// When the card now up was first shown; null when none is up.
  final DateTime? shownAt;

  /// The last answer and when it was given.
  final CheckInAnswer? lastAnswer;
  final DateTime? answeredAt;

  /// The store's rating prompt was asked for. It is never asked again.
  final bool ratingAsked;

  const CheckInState({this.firstSeen, this.nextAt, this.shownAt, this.lastAnswer, this.answeredAt, this.ratingAsked = false});

  CheckInState copyWith({DateTime? firstSeen, DateTime? nextAt, DateTime? shownAt, bool clearShown = false, CheckInAnswer? lastAnswer, DateTime? answeredAt, bool? ratingAsked}) => CheckInState(
    firstSeen: firstSeen ?? this.firstSeen,
    nextAt: nextAt ?? this.nextAt,
    shownAt: clearShown ? null : (shownAt ?? this.shownAt),
    lastAnswer: lastAnswer ?? this.lastAnswer,
    answeredAt: answeredAt ?? this.answeredAt,
    ratingAsked: ratingAsked ?? this.ratingAsked,
  );

  Map<String, dynamic> toJson() => {
    if (firstSeen != null) 'first': firstSeen!.toUtc().toIso8601String(),
    if (nextAt != null) 'next': nextAt!.toUtc().toIso8601String(),
    if (shownAt != null) 'shown': shownAt!.toUtc().toIso8601String(),
    if (lastAnswer != null) 'answer': lastAnswer!.name,
    if (answeredAt != null) 'answered_at': answeredAt!.toUtc().toIso8601String(),
    if (ratingAsked) 'rating_asked': true,
  };

  static CheckInState fromJson(Object? v) {
    if (v is! Map) return const CheckInState();
    DateTime? at(String k) => DateTime.tryParse('${v[k] ?? ''}');
    return CheckInState(
      firstSeen: at('first'),
      nextAt: at('next'),
      shownAt: at('shown'),
      lastAnswer: CheckInAnswer.parse(v['answer']),
      answeredAt: at('answered_at'),
      ratingAsked: v['rating_asked'] == true,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is CheckInState &&
      other.firstSeen == firstSeen &&
      other.nextAt == nextAt &&
      other.shownAt == shownAt &&
      other.lastAnswer == lastAnswer &&
      other.answeredAt == answeredAt &&
      other.ratingAsked == ratingAsked;

  @override
  int get hashCode => Object.hash(firstSeen, nextAt, shownAt, lastAnswer, answeredAt, ratingAsked);
}

/// The card's timing. Pure; tested.
class CheckInRules {
  /// The first card comes a while after the app is first used.
  static const firstWait = Duration(days: 2);

  /// Closed, or left without an answer: back in a day or two.
  static const ignoredWait = (Duration(days: 1), Duration(days: 2));

  /// Answered: back in a week or two.
  static const answeredWait = (Duration(days: 7), Duration(days: 14));

  /// A card left up without an answer counts as ignored after this long.
  static const upFor = Duration(hours: 8);

  /// A time between [range]'s two ends after [from].
  static DateTime after(DateTime from, (Duration, Duration) range, Random random) => from.add(range.$1 + (range.$2 - range.$1) * random.nextDouble());

  /// Whether the card shows at [now], and the state to keep. [canShow] is
  /// whether the screen has room for it right now; a due card only counts as
  /// shown when it can.
  static (bool, CheckInState) look(CheckInState s, DateTime now, {required bool canShow, Random? random}) {
    final r = random ?? Random();
    if (s.firstSeen == null) return (false, s.copyWith(firstSeen: now, nextAt: now.add(firstWait)));
    if (s.shownAt != null) {
      // Up for long enough with no answer: ignored, so back in a day or two.
      if (now.difference(s.shownAt!) >= upFor) {
        return (false, s.copyWith(clearShown: true, nextAt: after(s.shownAt!, ignoredWait, r)));
      }
      return (canShow, s);
    }
    final due = s.nextAt == null || !now.isBefore(s.nextAt!);
    if (!due || !canShow) return (false, s);
    return (true, s.copyWith(shownAt: now));
  }

  /// The card was closed ([answer] null) or answered.
  static CheckInState answered(CheckInState s, CheckInAnswer? answer, DateTime now, {Random? random}) {
    final r = random ?? Random();
    return answer == null ? s.copyWith(clearShown: true, nextAt: after(now, ignoredWait, r)) : s.copyWith(clearShown: true, nextAt: after(now, answeredWait, r), lastAnswer: answer, answeredAt: now);
  }

  /// After [answered]: whether this answer should open the store's rating
  /// prompt (Good or Fine, and never asked before).
  static bool asksForRating(CheckInState s, CheckInAnswer? answer) => answer != null && answer.asksForRating && !s.ratingAsked;
}

/// The store's own rate-this-app prompt for the check-in (Ray, 2026-12-19: a
/// Good or Fine on "How is it going?" opens it, and only once ever). Android
/// and iPhone only: on Windows and elsewhere there is no store prompt, so
/// nothing opens. Answers whether the prompt was asked for. Tests swap [ask].
class CheckInRating {
  CheckInRating._();

  static Future<bool> Function() ask = _store;

  static Future<bool> _store() async {
    if (kIsWeb || !(defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS)) return false;
    try {
      final review = InAppReview.instance;
      if (!await review.isAvailable()) return false;
      // The store decides whether it actually shows; it is asked for once.
      await review.requestReview();
      return true;
    } catch (_) {
      return false;
    }
  }
}
