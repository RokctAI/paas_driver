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

// Rooms between two businesses, with different owners (agent queue item 299) or run by one person (item 1004): what
// Pulsar's api.rooms.* answers.

Map _map(dynamic v) => v is Map ? v : const {};
List<Map> _rows(dynamic v) => [for (final x in v is List ? v : const []) if (x is Map) x];
Map _reply(dynamic r) => _map(_map(r)['message'] is Map ? _map(r)['message'] : r);
String _text(dynamic v) => '${v ?? ''}'.trim();

/// Pulsar's moments are on the server's clock (UTC); a day ("2026-12-30") is only a day.
DateTime? _moment(dynamic v) {
  final t = DateTime.tryParse(_text(v));
  return t == null ? null : DateTime.utc(t.year, t.month, t.day, t.hour, t.minute, t.second).toLocal();
}

/// What one business may ask the other about.
enum RoomTopic {
  price,
  delivery,
  stock,
  meeting;

  static RoomTopic? of(dynamic v) => values.where((t) => t.name == _text(v)).firstOrNull;
  static List<RoomTopic> listOf(dynamic v) => [for (final x in v is List ? v : const []) of(x)].nonNulls.toList();
}

/// What was asked, in the few short fields a question has. For a time to meet, [many] is how many minutes and [needed] the
/// first day that suits.
class RoomAsked {
  final RoomTopic topic;
  final String what, many;
  final DateTime? needed;
  const RoomAsked(this.topic, this.what, {this.many = '', this.needed});

  static RoomAsked? fromMap(Map m) {
    final topic = RoomTopic.of(m['topic']);
    return topic == null ? null : RoomAsked(topic, _text(m['what']), many: _text(m['many']), needed: DateTime.tryParse(_text(m['needed'])));
  }
}

/// The last thing said in a room, for the list.
enum RoomLast { nothing, weAsked, theyAsked, weAnswered, theyAnswered, theySentTimes, meeting }

/// How a job between two businesses of one owner stands.
enum RoomJobStatus {
  doing('Being done'),
  back('Sent back'),
  done('Done'),
  stopped('Stopped');

  final String wire;
  const RoomJobStatus(this.wire);
  static RoomJobStatus? of(dynamic v) => values.where((s) => s.wire == _text(v)).firstOrNull;
}

/// The last thing about a job, for the list: what waits for this owner, then what happened.
enum RoomLastJob { nothing, toRead, there, here, sentBack, done, stopped }

/// A time to meet: the moment both businesses mean, and what this business's clock says then.
class RoomTime {
  final String at;
  final DateTime wall;
  const RoomTime(this.at, this.wall);
  static List<RoomTime> listOf(dynamic v) => [
        for (final m in _rows(v))
          if (DateTime.tryParse(_text(m['wall'])) case final wall?) RoomTime(_text(m['at']), wall),
      ];
}

/// Another business of the same owner that has no room with this one yet.
class OwnBusiness {
  final String id, name;
  const OwnBusiness(this.id, this.name);
}

/// A file that goes along with a brief or with work.
class RoomFile {
  final String id, name, type;
  final int size;
  const RoomFile(this.id, this.name, {this.type = '', this.size = 0});

  factory RoomFile.fromReply(dynamic r) {
    final m = _reply(r);
    if (_text(m['file']).isEmpty) throw StateError('no file');
    return RoomFile._of(m);
  }
  RoomFile._of(Map m) : this(_text(m['file']), _text(m['name']), type: _text(m['type']), size: int.tryParse(_text(m['size'])) ?? 0);
  static List<RoomFile> listOf(dynamic v) => [for (final m in _rows(v)) RoomFile._of(m)];

  bool get picture => type.startsWith('image/');
}

/// A brief that this business's chief of staff wrote and its owner hasn't sent. [words] marks exactly these words.
class RoomBrief {
  final String id, room, name, title, text, words;
  final DateTime? needed;
  final List<RoomFile> files;
  const RoomBrief(
      {required this.id,
      required this.room,
      required this.title,
      required this.text,
      required this.words,
      this.name = '',
      this.needed,
      this.files = const []});

  static List<RoomBrief> listOf(dynamic v) => [
        for (final m in _rows(v))
          RoomBrief(
              id: _text(m['draft']),
              room: _text(m['room']),
              name: _text(m['with']),
              title: _text(m['title']),
              text: _text(m['text']),
              words: _text(m['words']),
              needed: DateTime.tryParse(_text(m['needed'])),
              files: RoomFile.listOf(m['files'])),
      ];
}

/// One room, as this side sees it.
class BusinessRoom {
  /// [name] is the other business, [person] its owner.
  final String id, name, person;
  final bool open, theyCanAnswer;

  /// Both businesses are this person's: the room is for jobs, not for questions.
  final bool own;

  /// What we may ask them, and what they may ask us.
  final List<RoomTopic> theyShare, weShare;

  /// Our Stick that writes the answers; null when the owner writes them.
  final String? stick;
  final RoomLast last;
  final RoomTopic? lastTopic;
  final RoomLastJob lastJob;

  /// How many things of theirs wait for this owner: questions, times to pick from, and work to read.
  final int waiting;
  const BusinessRoom(
      {required this.id,
      required this.name,
      this.person = '',
      this.open = true,
      this.theyCanAnswer = true,
      this.own = false,
      this.theyShare = const [],
      this.weShare = const [],
      this.stick,
      this.last = RoomLast.nothing,
      this.lastTopic,
      this.lastJob = RoomLastJob.nothing,
      this.waiting = 0});

  factory BusinessRoom.fromMap(Map m) {
    final last = _map(m['last']), ours = last['ours'] == true, waiting = int.tryParse(_text(m['waiting'])) ?? 0;
    return BusinessRoom(
      id: _text(m['room']),
      name: _text(m['with']),
      person: _text(m['person']),
      open: m['status'] == 'Open',
      theyCanAnswer: m['they_can_answer'] == true,
      own: m['own'] == true,
      theyShare: RoomTopic.listOf(m['they_share']),
      weShare: RoomTopic.listOf(m['we_share']),
      stick: _text(m['stick']).isEmpty ? null : _text(m['stick']),
      last: switch (last['kind']) {
        'question' => ours ? RoomLast.weAsked : RoomLast.theyAsked,
        'answer' => ours ? RoomLast.weAnswered : RoomLast.theyAnswered,
        'times' => ours ? RoomLast.weAnswered : RoomLast.theySentTimes,
        'meeting' => RoomLast.meeting,
        _ => RoomLast.nothing,
      },
      lastTopic: RoomTopic.of(last['topic']),
      lastJob: waiting > 0
          ? RoomLastJob.toRead
          : switch (last['kind']) {
              'job' || 'change' => ours ? RoomLastJob.there : RoomLastJob.here,
              'work' => RoomLastJob.sentBack,
              'done' => RoomLastJob.done,
              'stopped' => RoomLastJob.stopped,
              _ => RoomLastJob.nothing,
            },
      waiting: waiting,
    );
  }
}

enum RoomSentStatus { waiting, declined, late }

/// An invitation this business sent.
class RoomSent {
  final String id, to;
  final RoomSentStatus status;
  final DateTime? until;
  const RoomSent(this.id, this.to, this.status, this.until);
}

/// An invitation to this owner.
class RoomInvitation {
  /// [name] is the business, [by] and [email] who invites.
  final String id, name, by, email;
  final List<RoomTopic> shares;
  const RoomInvitation({required this.id, required this.name, required this.by, required this.email, required this.shares});
}

/// What our own Stick wrote and its owner hasn't sent. [note] says where the Stick has it from; it never leaves here.
class RoomDraft {
  final String question, room, name, stick, text, note, words;
  final RoomAsked? asked;
  const RoomDraft(
      {required this.question, required this.text, required this.words, this.room = '', this.name = '', this.stick = '', this.note = '', this.asked});

  factory RoomDraft.fromMap(Map m, {String? question}) => RoomDraft(
        question: question ?? _text(m['question']),
        room: _text(m['room']),
        name: _text(m['with']),
        stick: _text(m['stick']),
        text: _text(m['text']),
        note: _text(m['note']),
        words: _text(m['words']),
        asked: RoomAsked.fromMap(m),
      );
}

/// Everything on the Other businesses page.
class BusinessRooms {
  /// The owner's email isn't confirmed, so invitations to it can't be shown yet.
  final bool confirmEmail;
  final List<BusinessRoom> rooms;
  final List<RoomSent> sent;
  final List<RoomInvitation> received;
  final List<RoomDraft> toRead;

  /// This person's other businesses that have no room with this one yet, and the briefs that wait to be sent.
  final List<OwnBusiness> own;
  final List<RoomBrief> briefs;
  const BusinessRooms(
      {this.confirmEmail = false,
      this.rooms = const [],
      this.sent = const [],
      this.received = const [],
      this.toRead = const [],
      this.own = const [],
      this.briefs = const []});

  factory BusinessRooms.fromReply(dynamic r) {
    final m = _reply(r);
    if (m['rooms'] is! List) throw StateError('no list of rooms');
    return BusinessRooms(
      confirmEmail: m['confirm_email'] == true,
      rooms: [for (final x in _rows(m['rooms'])) BusinessRoom.fromMap(x)],
      sent: [
        for (final x in _rows(m['sent']))
          RoomSent(
              _text(x['room']),
              _text(x['to']),
              switch (x['status']) { 'Invited' => RoomSentStatus.waiting, 'Declined' => RoomSentStatus.declined, _ => RoomSentStatus.late },
              _moment(x['until'])),
      ],
      received: [
        for (final x in _rows(m['received']))
          RoomInvitation(
              id: _text(x['room']), name: _text(x['from']), by: _text(x['by']), email: _text(x['email']), shares: RoomTopic.listOf(x['shares'])),
      ],
      toRead: [for (final x in _rows(m['to_read'])) RoomDraft.fromMap(x)],
      own: [for (final x in _rows(m['own'])) OwnBusiness(_text(x['business']), _text(x['name']))],
      briefs: RoomBrief.listOf(m['briefs']),
    );
  }
}

enum RoomLineKind { accepted, question, answer, times, meeting, job, work, change, done, stopped, ended }

/// How a question stands.
enum RoomQuestionStatus { waiting, answered, skipped, late }

/// One line that both owners read.
class RoomLine {
  final String id, by, text;
  final RoomLineKind kind;
  final bool ours;
  final DateTime? at;
  final RoomAsked? asked;
  final RoomQuestionStatus? status;

  /// Which Stick wrote this answer, by name.
  final String stick;

  /// Times that were sent to pick from (or the one that was picked), the moment that was picked, and, with their question,
  /// when this owner is free.
  final List<RoomTime> times, free;
  final String taken;

  /// A job's title, the day it is needed and how it stands; and which job a later line is about.
  final String title, job;
  final DateTime? needed;
  final RoomJobStatus? jobStatus;

  /// What came along with a brief or with work.
  final List<RoomFile> files;
  const RoomLine(
      {required this.id,
      required this.kind,
      required this.by,
      required this.ours,
      this.text = '',
      this.at,
      this.asked,
      this.status,
      this.stick = '',
      this.times = const [],
      this.free = const [],
      this.taken = '',
      this.title = '',
      this.job = '',
      this.needed,
      this.jobStatus,
      this.files = const []});

  static RoomLine? fromMap(Map m) {
    final kind = RoomLineKind.values.where((k) => k.name == m['kind']).firstOrNull;
    if (kind == null) return null;
    return RoomLine(
      id: _text(m['name']),
      kind: kind,
      by: _text(m['by']),
      ours: m['ours'] == true,
      text: _text(m['text']),
      at: _moment(m['at']),
      asked: kind == RoomLineKind.question ? RoomAsked.fromMap(m) : null,
      status: kind != RoomLineKind.question
          ? null
          : switch (m['status']) {
              'Waiting' => RoomQuestionStatus.waiting,
              'Answered' => RoomQuestionStatus.answered,
              'Not answered' => RoomQuestionStatus.skipped,
              _ => RoomQuestionStatus.late,
            },
      stick: _text(m['stick']),
      times: RoomTime.listOf(m['times']),
      free: RoomTime.listOf(m['free']),
      taken: _text(m['taken']),
      title: _text(m['title']),
      job: _text(m['job']),
      needed: DateTime.tryParse(_text(m['needed'])),
      jobStatus: kind == RoomLineKind.job ? RoomJobStatus.of(m['status']) : null,
      files: RoomFile.listOf(m['files']),
    );
  }
}

/// A room with everything said in it.
class RoomPage {
  final BusinessRoom room;
  final List<RoomLine> lines;

  /// Our Stick's answers that wait for the owner, by question.
  final Map<String, RoomDraft> drafts;

  /// Briefs that wait for the owner to send them there.
  final List<RoomBrief> briefs;

  /// The server takes files along with a brief or with work.
  final bool takesFiles;
  const RoomPage(this.room, this.lines, this.drafts, [this.briefs = const [], this.takesFiles = false]);

  factory RoomPage.fromReply(dynamic r) {
    final m = _reply(r);
    if (m['lines'] is! List) throw StateError('no room');
    return RoomPage(
      BusinessRoom.fromMap(m),
      [for (final x in _rows(m['lines'])) RoomLine.fromMap(x)].nonNulls.toList(),
      {for (final MapEntry(:key, :value) in _map(m['drafts']).entries) '$key': RoomDraft.fromMap(_map(value), question: '$key')},
      RoomBrief.listOf(m['briefs']),
      m['takes_files'] == true,
    );
  }
}
