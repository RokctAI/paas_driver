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

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'package:base_sdk/src/handlers/log_redaction.dart';
import 'package:base_sdk/src/constants/app_constants.dart';
import 'package:base_sdk/src/handlers/http_service.dart';
import 'package:base_sdk/src/handlers/platform_gateway.dart';
import 'package:base_sdk/src/services/local_storage.dart';
import 'package:base_sdk/src/services/secure_storage.dart';
import 'package:base_sdk/src/services/stored_time.dart';

/// How one refresh-token exchange ended ([TokenRefreshService.exchange]).
enum RefreshOutcome {
  /// The backend gave a new access token (and usually a new refresh token).
  renewed,

  /// The backend said no: 401 or 403, `{status: false}`, or an answer with
  /// no access token. The refresh token is spent; the person signs in again.
  refused,

  /// No verdict: no connection, a timeout, a 5xx or any other answer that
  /// is not a refusal. Keep the sign-in and try again later.
  offline,
}

/// The result of one refresh-token exchange.
class RefreshExchange {
  const RefreshExchange._(this.outcome, [this.accessToken = '', this.refreshToken, this.expiresAt]);

  const RefreshExchange.refused() : this._(RefreshOutcome.refused);
  const RefreshExchange.offline() : this._(RefreshOutcome.offline);
  const RefreshExchange.renewed(String access, {String? refresh, String? expiresAt})
      : this._(RefreshOutcome.renewed, access, refresh, expiresAt);

  final RefreshOutcome outcome;

  /// The new access token; empty unless [outcome] is renewed.
  final String accessToken;

  /// The rotated refresh token, null when the backend sent none (the old
  /// one then stays in use).
  final String? refreshToken;

  /// The new token's expiry as the backend wrote it, null when not sent.
  final String? expiresAt;

  bool get renewed => outcome == RefreshOutcome.renewed;
}

/// Single-flight client for the backend's token-rotation endpoint
/// (gateway cmd [refreshCmd] — users/auth/frappe/src/api/auth/auth.py).
///
/// The backend rotates EVERYTHING on each call (api_key, api_secret,
/// refresh token, expiry), and the refresh token is single-use: two
/// concurrent refresh calls would race, with the loser invalidating the
/// winner's freshly-minted session. [HttpService] builds a new Dio per
/// repository call, so per-instance state cannot serialize the calls —
/// the in-flight future is static and shared process-wide instead: the
/// first caller starts the exchange, every concurrent caller awaits the
/// same future.
///
/// Failure contract (from the backend): an invalid/unknown refresh token
/// comes back as HTTP 200 with `{status: false}` — NOT as an HTTP error —
/// so the body is branched on, not the status code. Auth-level failures
/// clear the session credentials and fire [onSessionExpired]; transient
/// network errors leave the stored session untouched so a later attempt
/// can still succeed.
///
/// [exchange] is the same exchange for a refresh token an app keeps itself,
/// outside this app session (Sticks' Pulsar sign-in, queue item 154), so
/// every app reads the answer the same way.
abstract class TokenRefreshService {
  TokenRefreshService._();

  /// Gateway cmd (prefix-free tenant alias of `auth.api.auth.auth.refresh`,
  /// registered in the auth module's frappe manifest). The exchange is a
  /// `POST` to [kPlatformGatewayPath] carrying this cmd.
  static const String refreshCmd = 'api.auth.refresh';

  /// Seconds of clock skew tolerated when deciding an access token is
  /// about to expire ([isAccessTokenExpired]). The stored `expires_at` is a
  /// moment on the server's clock, read with [StoredTime.moment]; the
  /// 401-retry path in [TokenRefreshInterceptor] is the safety net.
  static const int expirySkewSeconds = 60;

  /// Optional host hook fired after refresh fails at the auth level and
  /// the stored session credentials have been cleared. base_sdk holds no
  /// navigator/context, so it cannot route to login itself; a host app
  /// may assign this to do so globally. When left unset, the existing
  /// per-notifier `401 -> replaceLoginRoute` handling remains the
  /// fallback: the original request's 401 still propagates to its caller.
  static void Function()? onSessionExpired;

  /// Test seam: replaces the bare Dio used for the refresh call itself.
  @visibleForTesting
  static Dio Function()? dioFactoryOverride;

  static Future<bool>? _inFlight;

  /// Exchanges under way, by refresh token: the token is single-use, so two
  /// callers with the same one share one call.
  static final Map<String, Future<RefreshExchange>> _exchanges = {};

  @visibleForTesting
  static void resetForTesting() {
    _inFlight = null;
    _exchanges.clear();
    dioFactoryOverride = null;
    onSessionExpired = null;
  }

  /// True when a rotation exchange is currently running.
  static bool get isRefreshing => _inFlight != null;

  /// Whether the stored access token is past (or within
  /// [expirySkewSeconds] of) its recorded `expires_at`. False when no
  /// expiry is recorded (e.g. sessions minted by flows that return no
  /// refresh contract), so those sessions are never proactively expired.
  static bool isAccessTokenExpired() {
    final String stored = LocalStorage.getTokenExpiry();
    if (stored.isEmpty) return false;
    final DateTime? expiry = StoredTime.moment(stored);
    if (expiry == null) return false;
    return DateTime.now()
        .add(const Duration(seconds: expirySkewSeconds))
        .isAfter(expiry);
  }

  /// Rotate the session using the stored refresh token. Returns true when
  /// a new access token has been persisted. Concurrent callers share one
  /// backend call (single-flight).
  static Future<bool> refresh() {
    final Future<bool>? running = _inFlight;
    if (running != null) return running;
    final Future<bool> attempt = _doRefresh().whenComplete(() {
      _inFlight = null;
    });
    _inFlight = attempt;
    return attempt;
  }

  static Future<bool> _doRefresh() async {
    final String refreshToken = await SecureStorage.getRefreshToken();
    if (refreshToken.isEmpty) {
      // Nothing to renew with: the session cannot be recovered silently.
      await _expireSession();
      return false;
    }
    final RefreshExchange answer = await exchange(refreshToken, post: _postWithDio);
    switch (answer.outcome) {
      case RefreshOutcome.renewed:
        try {
          // setToken clears the stored refresh contract, so persist the
          // rotated pair strictly after it.
          await LocalStorage.setToken(answer.accessToken);
          await SecureStorage.setRefreshToken(answer.refreshToken);
          await LocalStorage.setTokenExpiry(answer.expiresAt);
          return true;
        } catch (e) {
          debugPrint('==> token refresh failure: ${redactLogText(e)}');
          return false;
        }
      case RefreshOutcome.refused:
        await _expireSession();
        return false;
      case RefreshOutcome.offline:
        // Transient (timeout, connectivity, 5xx): keep the stored session;
        // the original request's failure propagates to its caller.
        return false;
    }
  }

  /// Trades [refreshToken] for a new access token over [post], which sends
  /// the gateway request body (`{cmd: api.auth.refresh, payload}`) to the
  /// platform gateway of the right site and returns the HTTP status and the
  /// answer (a decoded map or the raw JSON text). Status 0 means no answer
  /// arrived. [post] may also throw; that counts as no connection.
  ///
  /// Nothing is stored here: the caller keeps the new tokens wherever it
  /// keeps its sign-in. Concurrent callers with the same refresh token share
  /// one call, because the backend accepts each refresh token once.
  static Future<RefreshExchange> exchange(
    String refreshToken, {
    required Future<(int, Object?)> Function(Map<String, dynamic> request) post,
  }) {
    if (refreshToken.isEmpty) return Future.value(const RefreshExchange.refused());
    // A block body on purpose: `=> _exchanges.remove(..)` would return this
    // future to whenComplete, which would then wait on itself.
    return _exchanges[refreshToken] ??= _exchange(refreshToken, post).whenComplete(() {
      _exchanges.remove(refreshToken);
    });
  }

  static Future<RefreshExchange> _exchange(
    String refreshToken,
    Future<(int, Object?)> Function(Map<String, dynamic> request) post,
  ) async {
    try {
      final (int status, Object? body) = await post({
        'cmd': refreshCmd,
        'payload': {'refresh_token': refreshToken},
      });
      return readAnswer(status, body);
    } catch (e) {
      debugPrint('==> token refresh failure: ${redactLogText(e)}');
      return const RefreshExchange.offline();
    }
  }

  /// Reads one answer of the refresh cmd. 401 and 403 are refusals; any
  /// other non-2xx status (0 for no answer) is no verdict. A 2xx answer is
  /// read under Frappe's `message` wrapper or bare: `{status: false}` or no
  /// access token is a refusal (the backend does not know the refresh
  /// token), otherwise the tokens come from `data` (or the answer itself).
  static RefreshExchange readAnswer(int status, Object? body) {
    if (status == 401 || status == 403) return const RefreshExchange.refused();
    if (status < 200 || status >= 300) return const RefreshExchange.offline();
    Object? m = body;
    if (m is String) {
      try {
        m = jsonDecode(m);
      } catch (_) {
        m = null;
      }
    }
    if (m is Map && m['message'] is Map) m = m['message'];
    if (m is! Map) return const RefreshExchange.refused();
    if (m['status'] == false) return const RefreshExchange.refused();
    final Map data = m['data'] is Map ? m['data'] as Map : m;
    final String access = data['access_token']?.toString() ?? '';
    if (access.isEmpty) return const RefreshExchange.refused();
    final String refresh = data['refresh_token']?.toString() ?? '';
    final String expires = data['expires_at']?.toString() ?? '';
    return RefreshExchange.renewed(
      access,
      refresh: refresh.isEmpty ? null : refresh,
      expiresAt: expires.isEmpty ? null : expires,
    );
  }

  /// The app session's own transport for [exchange]: a bare Dio to the
  /// app's base URL. An HTTP error with an answer gives its status.
  static Future<(int, Object?)> _postWithDio(Map<String, dynamic> request) async {
    try {
      final Dio dio = (dioFactoryOverride ?? _bareDio)();
      final Response<dynamic> response = await dio.post(kPlatformGatewayPath, data: request);
      return (response.statusCode ?? 200, response.data as Object?);
    } on DioException catch (e) {
      final Response<dynamic>? r = e.response;
      if (r == null) debugPrint('==> token refresh transport failure: ${redactLogText(e)}');
      return (r?.statusCode ?? 0, r?.data as Object?);
    }
  }

  /// Bare client for the refresh call: deliberately NO TokenInterceptor
  /// (the exchange authenticates with the refresh token in the body, and
  /// an interceptor-bearing client could recurse into refresh) and no
  /// FrappeResponseInterceptor (the body is unwrapped in [readAnswer]).
  static Dio _bareDio() => Dio(
        BaseOptions(
          baseUrl: AppConstants.baseUrl,
          connectTimeout: const Duration(seconds: 30),
          receiveTimeout: const Duration(seconds: 30),
          sendTimeout: const Duration(seconds: 30),
          headers: {
            'Accept': 'application/json',
            'Content-type': 'application/json',
            'X-Client-Type': 'mobile',
          },
        ),
      );

  static Future<void> _expireSession() async {
    await LocalStorage.setToken('');
    await SecureStorage.deleteRefreshToken();
    await LocalStorage.deleteTokenExpiry();
    onSessionExpired?.call();
  }
}

/// Error interceptor wired into every [HttpService] client: a 401 on an
/// authenticated request triggers ONE single-flight refresh, then retries
/// the original request exactly once with the rotated token.
///
/// Loop guards:
///  * requests without an Authorization header are ignored (a refresh
///    cannot help an unauthenticated call);
///  * the refresh endpoint itself is never refreshed-and-retried;
///  * a retried request is stamped in `RequestOptions.extra`, so a second
///    401 on the retry propagates instead of looping.
class TokenRefreshInterceptor extends Interceptor {
  const TokenRefreshInterceptor();

  @visibleForTesting
  static const String retriedFlag = 'tokenRefreshRetried';

  /// Test seam: replaces the client used to resend the original request.
  @visibleForTesting
  static Future<Response<dynamic>> Function(RequestOptions options)?
      retrySenderOverride;

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    final RequestOptions options = err.requestOptions;
    final bool isAuthed = options.headers.containsKey('Authorization');
    // Every call shares the gateway path, so the refresh exchange is
    // identified by its cmd in the request body, not by path.
    final dynamic body = options.data;
    final bool isRefreshCall = options.path == kPlatformGatewayPath &&
        body is Map &&
        body['cmd'] == TokenRefreshService.refreshCmd;
    final bool alreadyRetried = options.extra[retriedFlag] == true;
    if (err.response?.statusCode != 401 ||
        !isAuthed ||
        isRefreshCall ||
        alreadyRetried) {
      return handler.next(err);
    }
    try {
      final bool refreshed = await TokenRefreshService.refresh();
      if (!refreshed) return handler.next(err);
      options.extra[retriedFlag] = true;
      // Drop the stale header; the retry client's TokenInterceptor
      // re-reads the rotated token from storage.
      options.headers.remove('Authorization');
      final Response<dynamic> response = await _resend(options);
      return handler.resolve(response);
    } on DioException catch (retryError) {
      return handler.next(retryError);
    } catch (_) {
      return handler.next(err);
    }
  }

  static Future<Response<dynamic>> _resend(RequestOptions options) {
    final Future<Response<dynamic>> Function(RequestOptions)? sender =
        retrySenderOverride;
    if (sender != null) return sender(options);
    // Full HttpService chain so the retried response gets the same
    // treatment as any other (fresh token header, Frappe unwrap). The
    // retried-flag above keeps this from recursing.
    return HttpService().client(requireAuth: true).fetch(options);
  }
}
