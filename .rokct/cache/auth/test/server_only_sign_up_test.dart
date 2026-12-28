// AuthEntryConfig.offlineSignUp (queue item 267): an app whose next step takes
// payment for the new account (Sticks) must not go on with an account that is
// only on the phone. RegisterNotifier cannot be constructed standalone (see
// login_offline_is_not_an_error_test.dart), so the branch is pinned.

import 'dart:io';

import 'package:auth_sdk/src/common/services/entry_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every app keeps the offline sign-up unless it turns it off', () {
    expect(AuthEntryConfig.offlineSignUp, isTrue);
  });

  test('register() asks before it writes the account on the phone', () {
    final src = File('lib/src/common/application/auth/register/register_notifier.dart').readAsStringSync();
    final register = src.substring(
      src.indexOf('Future<void> register(BuildContext context)'),
      src.indexOf('void _askForEmailCode('),
    );
    final asks = register.indexOf('!AuthEntryConfig.offlineSignUp');
    final refuses = register.indexOf('OfflineAuthResult.fail(', asks);
    final writes = register.indexOf('_offlineAuth.registerOffline(');
    expect(asks, isNonNegative);
    expect(refuses, greaterThan(asks));
    expect(writes, greaterThan(refuses));
  });
}
