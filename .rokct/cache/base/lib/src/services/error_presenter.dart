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

import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter/widgets.dart';

import 'package:base_sdk/src/handlers/log_redaction.dart';
import 'package:base_sdk/src/services/app_helpers.dart';
import 'package:base_sdk/src/services/telemetry.dart';
import 'package:base_sdk/src/services/tr_keys.dart';

/// Standing rule (decision-log entry 56): a student sees only a friendly
/// line; the real cause — the verbatim server/exception detail plus status
/// code — goes to admins through the one telemetry door ([TelemetryClient],
/// backend `log_frontend_error` pipeline).
///
/// This is the fleet-general promotion of auth_sdk's `AuthErrorPresenter`
/// (users repo, PR #36), which itself generalised two compliant patterns
/// from the agent repo:
///
///  * the assistant-chat pattern (assistant_service.dart):
///    `TelemetryClient.I.logError(type: ..., context: {status_code,
///    server_message, ...})`, then only a friendly line on screen;
///  * the homework refusal split (http_homework_repository.dart):
///    a server reply whose copy is authored for the student is shown
///    verbatim; every other failure is technical detail for telemetry.
///
/// It is the documented partner of `NetworkHelpers.errorHandler`: that
/// helper extracts the raw (admin-grade) detail string, and this class
/// decides what the person at the screen is allowed to see — either a
/// server-authored 4xx line meant for them, or a friendly translated
/// fallback while the detail rides to telemetry. Student-facing surfaces
/// should reach it through `NetworkHelpers.friendlyErrorHandler` (string
/// producing) or [show]/[showTechnical] (snackbar producing); admin
/// surfaces may keep consuming the raw `errorHandler` string directly.
abstract class ErrorPresenter {
  ErrorPresenter._();

  /// Mirrors NetworkExceptions.getDioStatus semantics: connection failures
  /// and timeouts surface as 500/408, so only a concrete 4xx is a
  /// definitive backend rejection — the statuses on which this backend's
  /// `message` field carries copy written for the person at the screen
  /// (wrong password, email already registered, code not accepted).
  static bool isDefinitiveRejection(int? status) =>
      status != null && status >= 400 && status < 500 && status != 408;

  /// The raw extraction chains (NetworkHelpers.errorHandler,
  /// AppHelpers.errorHandler) degrade to `e.toString()` / HTML `<title>`
  /// scraping when the reply carries no server-authored `message`; those
  /// strings are technical detail, never student copy.
  static bool looksTechnical(String message) {
    final trimmed = message.trim();
    if (trimmed.isEmpty) return true;
    final lower = trimmed.toLowerCase();
    return lower == 'null' ||
        lower.contains('exception') ||
        lower.contains('stack trace') ||
        lower.contains('<html') ||
        lower.contains('<!doctype') ||
        lower.contains('xmlhttprequest') ||
        lower == 'internal error' ||
        lower.startsWith('bad state') ||
        lower.startsWith('instance of') ||
        lower.startsWith('null check operator') ||
        lower.startsWith("type '") ||
        lower.contains('nosuchmethod') ||
        // the text of an exception class: "RemoteError(403): ..."
        RegExp(r'^\w*(Error|Failure)\b.*:').hasMatch(trimmed) ||
        // an address on the server: "get /internal/files failed"
        RegExp(r'(^|\s)/\w[\w.-]*/').hasMatch(trimmed);
  }

  /// The one place that turns something caught into words for the person at the screen, whatever was thrown: what the
  /// server said, else [friendly], else "something went wrong". It never gives the text of an exception (Ray 2026-12-28,
  /// to a page that read "DioException [bad response]: ... status code of 403"); that goes to telemetry.
  static String words(Object? e, {String? friendly}) {
    String said;
    if (e is DioException) {
      said = AppHelpers.errorHandler(e);
      // Nothing readable came back: what the caller has to say about it is better than the general line.
      if (friendly != null && e.response != null && AppHelpers.serverWords(e) == null) return friendly;
    } else if (RegExp(r'^(Socket|Client|Http|Handshake|Tls|Timeout)Exception').hasMatch('$e')) {
      return _noServer();
    } else {
      said = _wordsOf(e).trim();
      // A fault of the code or of the phone speaks to a programmer, unless somebody wrote a whole sentence.
      final own = e is! Error && e is! PlatformException && e is! FormatException;
      if (!RegExp(own ? r'^[^a-z]' : r'^[^a-z].*[.!?]$', dotAll: true).hasMatch(said)) said = '';
    }
    if (!looksTechnical(said)) return said;
    unawaited(TelemetryClient.I.logError(type: 'error_without_words', context: {'message': redactLogText('$e')}));
    return friendly ?? _defaultFriendly();
  }

  /// The server wasn't reached at all.
  static String _noServer() {
    try {
      final line = AppHelpers.getTranslation(TrKeys.couldNotReachServer).trim();
      if (line.isNotEmpty && line != 'null') return line;
    } catch (_) {
      // Before LocalStorage is there: the literal below.
    }
    return kCouldNotReachServerLine;
  }

  /// What an exception carries: its `message` when it has one, else its own text.
  static String _wordsOf(Object? e) {
    try {
      final message = (e as dynamic).message;
      if (message is String) return message;
    } catch (_) {
      // It has none.
    }
    return '$e'.replaceFirst(RegExp(r'^Exception: '), '');
  }

  /// Pure string form of [show], for surfaces that render an error string
  /// themselves (state fields, inline text) rather than a snackbar.
  ///
  /// A definitive 4xx whose [detail] reads as server-authored user copy is
  /// returned verbatim (an expected user outcome — no telemetry); every
  /// other failure fires fire-and-forget telemetry carrying the verbatim
  /// [detail] (+ status code) and returns only [friendly] — defaulting to
  /// [detail] itself when it is already one of the fleet's authored
  /// connection-failure lines (see [_authoredConnectionLine]), and to the
  /// translated "something went wrong" line otherwise.
  static String resolve({
    required String type,
    required String detail,
    int? statusCode,
    String? friendly,
    Map<String, String> extra = const {},
  }) {
    if (isDefinitiveRejection(statusCode) && !looksTechnical(detail)) {
      return detail;
    }
    unawaited(
      TelemetryClient.I.logError(
        type: type,
        context: {
          'status_code': '${statusCode ?? ''}',
          'server_message': detail,
          ...extra,
        },
      ),
    );
    return friendly ?? _authoredConnectionLine(detail) ?? _defaultFriendly();
  }

  /// Failure branch of an ApiResult: a definitive 4xx whose message reads
  /// as server-authored user copy is shown verbatim (an expected user
  /// outcome — no telemetry, same as a homework refusal); everything else
  /// shows only [friendly] while the raw detail goes to telemetry.
  static void show(
    BuildContext context, {
    required String type,
    required String failure,
    required int statusCode,
    String? friendly,
    Map<String, String> extra = const {},
  }) {
    if (isDefinitiveRejection(statusCode) && !looksTechnical(failure)) {
      AppHelpers.showCheckTopSnackBar(context, failure);
      return;
    }
    showTechnical(
      context,
      type: type,
      detail: failure,
      statusCode: statusCode,
      friendly: friendly,
      extra: extra,
    );
  }

  /// Unconditional technical branch, for failures that are never student
  /// copy (thrown exceptions, third-party SDK error text): fire-and-forget
  /// telemetry carrying the verbatim [detail] (+ status code), then only a
  /// friendly line on screen — [detail] itself when it is already one of
  /// the fleet's authored connection-failure lines (see
  /// [_authoredConnectionLine]), else the translated fallback.
  static void showTechnical(
    BuildContext context, {
    required String type,
    required String detail,
    int? statusCode,
    String? friendly,
    Map<String, String> extra = const {},
  }) {
    unawaited(
      TelemetryClient.I.logError(
        type: type,
        context: {
          'status_code': '${statusCode ?? ''}',
          'server_message': detail,
          ...extra,
        },
      ),
    );
    AppHelpers.showCheckTopSnackBar(
      context,
      friendly ?? _authoredConnectionLine(detail) ?? _defaultFriendly(),
    );
  }

  /// [detail] when it is already one of the two connection-failure lines
  /// `AppHelpers.errorHandler` authors for a response-less failure, else
  /// null.
  ///
  /// The technical branch exists because a raw `detail` is never student
  /// copy — but `errorHandler` has one arm where it is: a request that
  /// never got a response comes back as the honest "we couldn't reach the
  /// server" / "the server took too long" line, with the verbatim cause
  /// already dispatched to telemetry (`network_unreachable`). Replacing
  /// that with the generic `something_went_wrong_with_the_server` fallback
  /// is what put "Something went wrong with the server" on the launcher's
  /// login screen while the very same failure read "We couldn't reach the
  /// server. Please try again." on the profile page, which renders
  /// `failure` directly. The telemetry above still fires, so the call
  /// site's event type (which fetch failed) is not lost — only the line on
  /// screen changes, and it changes to the more honest of the two.
  ///
  /// Nothing else is admitted: the match is exact against the values that
  /// helper can produce.
  static String? _authoredConnectionLine(String detail) =>
      AppHelpers.isAuthoredConnectionMessage(detail) ? detail.trim() : null;

  /// Translated friendly line, with a hard fallback for callers that run
  /// before LocalStorage is initialized (same guard as
  /// AppHelpers._presentable).
  static String _defaultFriendly() {
    try {
      final line = AppHelpers.getTranslation(
        TrKeys.somethingWentWrongWithTheServer,
      ).trim();
      if (line.isNotEmpty && line != 'null') return line;
    } catch (_) {
      // Fall through to the literal below.
    }
    return 'Something went wrong. Please try again.';
  }
}
