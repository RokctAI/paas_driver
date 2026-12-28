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

import 'dart:convert';
import 'dart:typed_data';

import 'package:base_sdk/src/handlers/platform_gateway.dart';

import 'business_rooms_data.dart';

/// One call to the tenant backend: the cmd and its payload. [PlatformGateway.tenant] by default; tests and renders pass
/// a fake, and an app whose person works in several businesses with one sign-in adds the business they are in.
typedef BusinessRoomsCall = Future<dynamic> Function(String cmd, Map<String, dynamic> payload);

/// Rooms with other businesses, over Pulsar's `api.rooms.*`: the owner's own calls. Every one throws when the server
/// refuses, and the page shows its reason.
class BusinessRoomsRepository {
  static const String _api = 'api.rooms';

  final BusinessRoomsCall _call;
  BusinessRoomsRepository([BusinessRoomsCall? call]) : _call = call ?? const PlatformGateway().tenant;

  static List<String> _names(Iterable<RoomTopic> topics) => [for (final t in topics) t.name];

  Future<BusinessRooms> all() async => BusinessRooms.fromReply(await _call('$_api.list', const {}));
  Future<RoomPage> room(String id) async => RoomPage.fromReply(await _call('$_api.room', {'room': id}));

  /// Asks the owner with this email address. Pulsar never says whether anybody has it.
  Future<BusinessRooms> invite(String email, {String? stick, required Iterable<RoomTopic> shares}) async =>
      BusinessRooms.fromReply(await _call('$_api.invite', {'email': email.trim(), 'stick': stick, 'shares': _names(shares)}));

  Future<BusinessRooms> takeBack(String id) async => BusinessRooms.fromReply(await _call('$_api.take_back', {'room': id}));

  Future<BusinessRooms> accept(String id, {String? stick, required Iterable<RoomTopic> shares}) async =>
      BusinessRooms.fromReply(await _call('$_api.answer_invitation', {'room': id, 'yes': 1, 'stick': stick, 'shares': _names(shares)}));

  Future<BusinessRooms> decline(String id) async => BusinessRooms.fromReply(await _call('$_api.answer_invitation', {'room': id, 'yes': 0}));

  Future<RoomPage> change(String id, {String? stick, required Iterable<RoomTopic> shares}) async =>
      RoomPage.fromReply(await _call('$_api.change', {'room': id, 'stick': stick, 'shares': _names(shares)}));

  Future<RoomPage> ask(String id, RoomAsked q) async => RoomPage.fromReply(await _call('$_api.ask', {
        'room': id,
        'topic': q.topic.name,
        'what': q.what.trim(),
        'many': q.many.trim(),
        if (q.needed != null) 'needed': q.needed!.toIso8601String().substring(0, 10),
      }));

  /// The owner's yes to exactly the words of [draft].
  Future<RoomPage> send(RoomDraft draft) async => RoomPage.fromReply(await _call('$_api.answer', {'question': draft.question, 'words': draft.words}));

  /// An answer in the owner's own words.
  Future<RoomPage> answer(String question, String text) async =>
      RoomPage.fromReply(await _call('$_api.answer', {'question': question, 'text': text.trim()}));

  /// The times this owner picked for a question about meeting.
  Future<RoomPage> offerTimes(String question, Iterable<RoomTime> times) async =>
      RoomPage.fromReply(await _call('$_api.offer_times', {'question': question, 'times': [for (final t in times) t.at]}));

  /// The one of their times that suits: it goes into both calendars.
  Future<RoomPage> takeTime(String line, RoomTime time) async => RoomPage.fromReply(await _call('$_api.take_time', {'line': line, 'at': time.at}));

  /// Opens the room between this business and another one of the same person.
  Future<RoomPage> openOwn(String business) async => RoomPage.fromReply(await _call('$_api.open_own', {'which': business}));

  Future<RoomPage> sendJob(String room, {required String title, required String text, DateTime? needed, List<RoomFile> files = const []}) async =>
      RoomPage.fromReply(await _call('$_api.send_job', {
        'room': room,
        'title': title.trim(),
        'text': text.trim(),
        if (needed != null) 'needed': needed.toIso8601String().substring(0, 10),
        ..._along(files),
      }));

  static Map<String, dynamic> _along(List<RoomFile> files) => files.isEmpty ? const {} : {'files': [for (final f in files) f.id]};

  /// The largest file that goes along; Pulsar refuses more.
  static const maxFileBytes = 7 * 1024 * 1024, mostFiles = 5;

  /// Puts a file ready: it goes over with the brief or the work that names it.
  Future<RoomFile> addFile(String name, Uint8List bytes) async =>
      RoomFile.fromReply(await _call('$_api.add_file', {'name': name, 'data': base64Encode(bytes)}));

  /// What is in a file. [line] is the line, or the waiting brief, that it came along with.
  Future<Uint8List> fileBytes(String line, RoomFile file) async {
    final r = await _call('$_api.open_file', {'line': line, 'file': file.id});
    final m = r is Map && r['message'] is Map ? r['message'] as Map : r as Map;
    return base64Decode('${m['data']}');
  }

  /// The owner's yes to exactly the words of [brief].
  Future<RoomPage> sendBrief(RoomBrief brief) async => RoomPage.fromReply(await _call('$_api.send_job', {'draft': brief.id, 'words': brief.words}));
  Future<void> dropBrief(String id) => _call('$_api.drop_brief', {'draft': id});

  Future<RoomPage> sendWork(String job, String text, [List<RoomFile> files = const []]) async =>
      RoomPage.fromReply(await _call('$_api.send_work', {'job': job, 'text': text.trim(), ..._along(files)}));
  Future<RoomPage> changeJob(String job, String text) async => RoomPage.fromReply(await _call('$_api.change_job', {'job': job, 'text': text.trim()}));
  Future<RoomPage> jobDone(String job) async => RoomPage.fromReply(await _call('$_api.job_done', {'job': job}));
  Future<RoomPage> stopJob(String job) async => RoomPage.fromReply(await _call('$_api.stop_job', {'job': job}));

  Future<void> skip(String question) => _call('$_api.skip', {'question': question});
  Future<RoomPage> end(String id) async => RoomPage.fromReply(await _call('$_api.end', {'room': id}));
}
