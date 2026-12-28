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

library auth_sdk;

// Import concrete files via package:auth_sdk/src/common/...
export 'src/common/di/auth_di.dart';
// Referenced by the composed app's generated main() via this SDK's
// manifest boot_hooks entry (PendingOtpGate.install();) — main.dart already
// imports package:auth_sdk/auth_sdk.dart for AuthSdkDependencies, so the
// hook needs no wiring import of its own.
export 'src/common/presentation/services/pending_otp_gate.dart';
// Registration capability flags a composing app's home SDK may flip (see
// AuthRegistrationConfig — e.g. lms_sdk enabling date-of-birth capture).
export 'src/common/services/registration_config.dart';
// Google Sign-In: the app sets GoogleSignInConfig.serverClientId (its OAuth
// web client id) so Android returns the ID token the backend verifies.
export 'src/common/domain/interface/google_id_token_sign_in.dart'
    show GoogleSignInConfig;
// Android Restore Credentials. The platform seam is exported so a composed
// app can install core's channel implementation into
// RestoreCredentialPlatform.instance at startup; the service is exported so
// the app shell can drive the launch-time retrieval and the sign-out clear.
export 'src/common/domain/interface/restore_credential_platform.dart';
export 'src/common/infrastructure/repositories/restore_credential_repository.dart';
export 'src/common/services/restore_credential_service.dart';
// The boot-hook driver named by the manifest's auth_restore_credential_gate
// entry; also the re-entry point the Android BackupAgent calls after a
// data restore, and the sign-out clear an app shell reaches for.
export 'src/common/presentation/services/restore_credential_gate.dart';
// Shared sign-in between same-key fleet apps: the boot-hook driver named by
// the manifest's auth_session_handoff_gate entry, and the service behind it.
export 'src/common/presentation/services/session_handoff_gate.dart';
export 'src/common/services/session_handoff_service.dart';
export 'src/common/domain/interface/session_handoff_exchange.dart';
// The two-factor code at sign-in (queue item 155): the sheet any app opens
// when its backend answers a password with a code challenge. auth_sdk's own
// login opens it itself; an app with its own sign-in client (Sticks) opens
// it from there, with its own sheet look.
export 'src/common/presentation/pages/auth/login/two_factor_code_sheet.dart'
    show askTwoFactorCode, twoFactorWrongCodeText, TwoFactorCodeSheet;
export 'src/common/presentation/pages/auth/login/login_page_on_screen.dart';
// Finding a person's business address from their work email (Link your
// workspace), for every app; each app draws its own screens (queue item 156).
export 'src/common/services/workspace_link.dart';
