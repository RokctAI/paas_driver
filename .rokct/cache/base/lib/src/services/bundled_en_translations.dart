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

// Bundled English (en) UI strings for the base_sdk keys whose humanized
// fallback is NOT their copy.
//
// Keys are BACKEND translation keys (the values TrKeys constants hold),
// not Dart field names. Served-translation rows from the backend always
// win; these values are the offline/unseeded fallback consulted by
// BundledTranslations before the humanized-key fallback
// (AppHelpers.getTranslation), and the English value TranslationSeeder
// offers the backend for the key instead of the humanized one.
//
// English is otherwise meant to survive through AppHelpers.humanizeTrKey,
// which works for keys named after their copy (`reset_password` ->
// "Reset password") and fails for keys that NAME a string instead of
// spelling it: `maintenance_title` humanizes to the literal
// "Maintenance title", which is what the maintenance page rendered on a
// tenant whose Translation doctype had no `en` row for it. Only such keys
// belong here; a key whose humanized form already reads as its copy gains
// nothing from a row. Locale 'en' is left-to-right.
const Map<String, String> kBaseEnTranslations = {
  // Both of these NAME a string rather than spelling it: humanizing them
  // gives the clipped "Could not reach server" / "Server took too long"
  // instead of copy, which is exactly what this map is for.
  'could_not_reach_server':
      "We couldn't reach the server. Please try again.",
  'server_took_too_long':
      'The server took too long to respond. Please try again.',
  'maintenance_title': 'Under maintenance',
  'maintenance_brief':
      'We are doing some maintenance. Please try again shortly.',
  'update_required_title': 'Update needed',
  'update_required_brief':
      'This version of the app is too old. Please update it to keep going.',
  'update_now': 'Update',
  // Customer subscriptions (loyalty_sdk).
  'payment_overdue_benefits_are_paused':
      'Payment overdue. Your benefits are paused until it goes through.',
  'the_payment_did_not_go_through': "The payment didn't go through.",
  // Profile data-used badge (DataUsageBadge).
  'wi-fi': 'Wi-Fi',
  'data.used.note':
      "Counted on this device from the app's own requests. Your phone's "
      'data screen may show a little more.',
  // Humanizing this misspelt legacy key read "Restauran home" on the
  // driver's active-job sheet (tour 1114b, driver 05-driver_home).
  'restauran_home': 'Shop to customer',
  // Hardcoded UI copy moved to trkeys (Ray, 2026-11-20).
  'check_connection_and_try_again': 'Please check your internet connection and try again.',
  'continue_offline': 'Continue offline',
  'skip_guide': 'Skip guide',
  'current_password': 'Current password',
  'enter_your_current_password': 'Enter your current password.',

  // Filled by scripts/trkeys-gaps (every key the SDK uses now has copy).
  'how_are_you_finding_the_app': 'How are you finding the app?',
  'offline': 'Offline',
  'online': 'Online',
  'rate_this_app': 'Rate this app',
  'licences': 'Licences',
  'rate_us_in_the_store': 'Rate us in the store',
  'whats_new': 'What\'s new',
  'whats_new_in': 'What\'s new in',
  'new_version_available': 'New version',
  'you_have_version': 'You have version',
  'downloading': 'Downloading',
  'update_ready': 'Update ready',
  'install': 'Install',
  'download_failed_try_again': 'The download stopped. Try again.',
  'update_download_stopped': 'Download stopped',
  'update_try_again': 'Try again',
  // {app} and {version} are filled in on the phone (UpdateWatchBridge).
  'update_notice_title': '{app} {version} is ready',
  'update_notice_body': 'Tap to download and install the update',
  'app_updates': 'App updates',
  'later': 'Later',
  'cancel': 'Cancel',
  'got_it': 'Got it',
  'send_feedback': 'Send feedback',
  'tell_us_what_we_can_do_better': 'Tell us what we can do better',
  'thanks_for_your_rating': 'Thanks for your rating',
  'this_page_is_not_available_yet': 'This page is not available yet',
  'log_out_keeps_details':
      "For up to 30 days, this device keeps your name, email and profile picture so you can sign back in quickly.",
  'remove_from_this_device':
      "Remove from this device",
  'use_another_account':
      "Use another account",
  // Delete account sheet (delete_account_sheet.dart).
  'delete_your_account':
      "Delete your account?",
  'delete_account_cannot_be_undone':
      "This can't be undone. Here is what goes with it.",
  'hold_to_delete_account':
      "Hold to delete account",
  'deleting_your_account':
      "Deleting your account…",
  'keep_my_account':
      "Keep my account",
  'delete_account_password_to_confirm':
      "Your password, to confirm",
  'could_not_delete_account_check_password':
      "Couldn't delete the account. Check the password and try again.",
  'delete_gone_sign_in':
      "Your sign-in",
  'delete_gone_sign_in_sub':
      "You are signed out and can't sign in with this account again.",
  'delete_gone_driver_work':
      "Your deliveries",
  'delete_gone_driver_work_sub':
      "You get no more orders. Deliveries you already made stay in the business's records.",
  'delete_gone_manager_work':
      "Your shop's records",
  'delete_gone_manager_work_sub':
      "Orders, products and payments stay with the business. Only your own access goes.",
  'delete_gone_learner_work':
      "Your learning",
  'delete_gone_learner_work_sub':
      "Your progress, marks and lessons can no longer be opened.",
  'connectors': 'Connectors',
  'connectors_connect_once': 'Connect once. Every part of the app and your Sticks use the same connection.',
  'connectors_card_sub': 'Email and more, shared across the app',
  'connector_connected': 'Connected',
  'connector_available': 'Available',
  'connector_connect': 'Connect',
  'connector_disconnect': 'Disconnect',
  'connector_any_mailbox': 'Any mailbox: Outlook, Yahoo, your own domain',
  'connector_email_address': 'Email address',
  'connector_incoming_server': 'Incoming server (IMAP)',
  'connector_outgoing_server': 'Outgoing server (SMTP)',
  'connector_password_stays_here': 'Your password is kept safely on your server and never shown to anyone, Sticks included.',
  'connector_could_not_connect': 'We could not connect. Please try again.',
  // "How is it going?" check-in card, moved from the Sticks app 2026-12-20.
  'check_in_how_is_it_going': 'How is it going?',
  'check_in_line': 'Tell us how {0} is working for you.',
  'check_in_good': 'Good',
  'check_in_fine': 'Fine',
  'check_in_bad': 'Bad',
  'check_in_thanks': 'Thanks for telling us.',
  'copy_code': 'Copy code',
  'connection_x_waiting_to_send': '{0} waiting to send',
};
