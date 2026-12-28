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


library comms_sdk;

// Import concrete files via package:comms_sdk/src/common/...
export 'src/common/di/comms_di.dart';

// The standard list language on the manager notification list (approved
// design strip frame 38b, Ray 2026-08-30 12:23Z): the All/Unread
// read-state filter and the shipped row + unread dot, in the 33 dress.
export 'src/common/presentation/notifications/notification_list_language.dart';
export 'src/common/presentation/notifications/notification_inbox_page.dart';
export 'src/common/presentation/notifications/notification_bell.dart';
export 'src/common/local_notifications.dart';
export 'src/common/notify_look.dart';
export 'src/common/services/device_live_activity_sink.dart';
export 'src/common/services/push_message_dispatcher.dart';
export 'src/common/services/desktop_notification_poller.dart';

// The single guarded entry point for the OS notification-permission
// prompt — platform allowlist + fail-open catch (comms' FCM boot-hook
// idiom) plus in-flight de-duplication so a second sign-in in one process
// cannot trip the platform channel's concurrent-request error.
export 'src/common/services/push_permission_service.dart';
// Asks once, after the first real sign-in: subscribed to base_sdk's
// SessionStartHooks by this SDK's comms-push-permission-on-sign-in hook.
export 'src/common/services/push_permission_prompt.dart';

// The one read of a site's privacy policy, as Markdown an app can show
// (queue item 152): comms' getPolicy and the Sticks Privacy policy page.
export 'src/common/infrastructure/policy_reader.dart';

// Blind mode: one person to talk to by voice and volume keys, off unless an
// app switches it on (queue item 304, Ray 2026-12-22 "Move it").
export 'src/common/presentation/blind/blind_mode.dart';

// One press: the app as the phone's assistant app, set up before blind mode
// or from a settings page, off unless an app switches it on (queue item 314,
// Ray 2026-12-22 "Bible I think will use it").
export 'src/common/presentation/blind/one_press.dart';
export 'src/common/presentation/blind/one_press_page.dart';

// Chat parts any chat can use (queue item 161, Ray 2026-12-20: "If in comms
// or base SDK not in agent they all get it"): swipe to reply, the Sending /
// Sent / Seen mark, voice typing and reading a message aloud. First built in
// the Sticks app, which now uses these.
export 'src/common/presentation/chat_parts/chat_swipe_to_reply.dart';
export 'src/common/presentation/chat_parts/chat_reached.dart';
export 'src/common/presentation/chat_parts/chat_dictation.dart';
export 'src/common/presentation/chat_parts/chat_read_aloud.dart';

// What a message or a page brings, shown to read: Markdown and a PDF's first
// page. In comms, not base: only apps that show messages need them (queue
// item 295, Ray 2026-12-21).
export 'src/common/presentation/viewers/app_markdown.dart';
export 'src/common/presentation/viewers/app_pdf_card.dart';

// The ready-made emails a business sends its customers by itself, switched on
// by its owner after one yes to the words (agent queue item 468). Pulsar keeps
// and sends them; any app can show the page.
export 'src/common/presentation/automations/automations_data.dart';
export 'src/common/presentation/automations/automations_repository.dart';
export 'src/common/presentation/automations/automations_view.dart';
export 'src/common/presentation/rooms/business_rooms_data.dart';
export 'src/common/presentation/rooms/business_rooms_parts.dart' show RoomStick, RoomsDress;
export 'src/common/presentation/rooms/business_rooms_repository.dart';
export 'src/common/presentation/rooms/business_rooms_view.dart' show BusinessRoomsView, BusinessRoomsViewState;
export 'src/common/presentation/rooms/business_room_view.dart' show BusinessRoomView, BusinessRoomViewState, RoomAnswer;
