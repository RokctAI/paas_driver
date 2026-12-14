import 'package:intl_phone_field/phone_number.dart';

/// True when [number] is a whole, valid phone number. The phone field's own
/// check throws (NumberTooShortException) while the number is still being
/// typed; that counts as not valid yet, never as a crash (Sticks error
/// report, 2026-12-14).
bool phoneIsValid(PhoneNumber? number) {
  if (number == null) return false;
  try {
    return number.isValidNumber();
  } catch (_) {
    return false;
  }
}
