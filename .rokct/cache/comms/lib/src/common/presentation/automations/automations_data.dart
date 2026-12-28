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

// The ready-made automations a business switches on for its customers (agent
// queue item 468): booking confirmations, invoice reminders. Pulsar keeps and
// sends them (core pulsar automations_api.py, `api.automations.*`); any app
// with comms_sdk can show them.

/// One blank the words may hold: {name}, what it is, and an example.
class AutomationBlank {
  final String word, label, sample;
  const AutomationBlank(this.word, this.label, this.sample);
}

String _s(Map m, String k) => m[k] == null ? '' : '${m[k]}'.trim();
int? _i(Map m, String k) => m[k] == null ? null : int.tryParse('${m[k]}');

class ReadyAutomation {
  final String key, group, title, when, subject, message;
  final bool on;

  /// The owner said yes to [subject] and [message] before, so switching it on
  /// again needs no new yes.
  final bool approved;

  /// The number of days, where the owner may pick it; else null.
  final int? days;
  final int fewestDays, mostDays, sent;
  final List<AutomationBlank> blanks;

  const ReadyAutomation({
    required this.key,
    required this.group,
    required this.title,
    required this.when,
    required this.subject,
    required this.message,
    this.on = false,
    this.approved = false,
    this.days,
    this.fewestDays = 1,
    this.mostDays = 1,
    this.sent = 0,
    this.blanks = const [],
  });

  factory ReadyAutomation.from(Map m) => ReadyAutomation(
        key: _s(m, 'key'),
        group: _s(m, 'group'),
        title: _s(m, 'title'),
        when: _s(m, 'when'),
        subject: _s(m, 'subject'),
        message: _s(m, 'message'),
        on: m['on'] == true || m['on'] == 1,
        approved: m['approved'] == true || m['approved'] == 1,
        days: _i(m, 'days'),
        fewestDays: _i(m, 'fewest_days') ?? 1,
        mostDays: _i(m, 'most_days') ?? 1,
        sent: _i(m, 'sent') ?? 0,
        blanks: [
          for (final b in (m['blanks'] as List? ?? const []))
            if (b is Map) AutomationBlank(_s(b, 'word'), _s(b, 'label'), _s(b, 'sample')),
        ],
      );

  /// When it goes, in words, with [picked] days (or the ones kept).
  String whenWith([int? picked]) => when.replaceAll('{days}', '${picked ?? days ?? ''}');

  /// [words] as a customer would read them, with the examples filled in.
  String filled(String words) {
    for (final b in blanks) {
      words = words.replaceAll('{${b.word}}', b.sample);
    }
    return words;
  }
}

/// Everything the page shows.
class AutomationsBoard {
  final List<ReadyAutomation> automations;

  /// Only the owner switches them; a manager may look.
  final bool mayChange;

  /// The name customers see, and the address their answers go to.
  final String sender, answersTo;

  const AutomationsBoard({this.automations = const [], this.mayChange = false, this.sender = '', this.answersTo = ''});

  factory AutomationsBoard.fromReply(dynamic r) {
    final m = _body(r);
    return AutomationsBoard(
      automations: [
        for (final a in (m['automations'] as List? ?? const []))
          if (a is Map) ReadyAutomation.from(a),
      ],
      mayChange: m['may_change'] == true || m['may_change'] == 1,
      sender: _s(m, 'sender'),
      answersTo: _s(m, 'answers_to'),
    );
  }

  /// The headings in the order Pulsar gave them.
  List<String> get groups => [for (final a in automations) a.group].toSet().toList();
}

enum AutomationMessageStatus { waiting, sent, notSent }

/// One message that went, waits, or didn't go.
class AutomationMessage {
  final String title, recipient, subject, message, reason;
  final AutomationMessageStatus status;

  /// The business's own time.
  final DateTime? at;

  /// This person gets none of these messages any more.
  final bool stopped;

  const AutomationMessage({
    required this.title,
    required this.recipient,
    required this.subject,
    required this.message,
    this.reason = '',
    this.status = AutomationMessageStatus.waiting,
    this.at,
    this.stopped = false,
  });

  factory AutomationMessage.from(Map m) => AutomationMessage(
        title: _s(m, 'title'),
        recipient: _s(m, 'recipient'),
        subject: _s(m, 'subject'),
        message: _s(m, 'message'),
        reason: _s(m, 'reason'),
        status: switch (_s(m, 'status')) {
          'Sent' => AutomationMessageStatus.sent,
          'Not sent' => AutomationMessageStatus.notSent,
          _ => AutomationMessageStatus.waiting,
        },
        at: DateTime.tryParse(_s(m, _s(m, 'sent_at').isEmpty ? 'at' : 'sent_at')),
        stopped: m['stopped'] == true || m['stopped'] == 1,
      );

  static List<AutomationMessage> listFromReply(dynamic r) => [
        for (final m in (_body(r)['messages'] as List? ?? const []))
          if (m is Map) AutomationMessage.from(m),
      ];
}

Map _body(dynamic r) => r is Map ? (r['message'] is Map ? r['message'] as Map : r) : const {};
