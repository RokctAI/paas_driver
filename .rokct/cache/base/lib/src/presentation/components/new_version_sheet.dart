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
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show MethodChannel;
import 'package:path_provider/path_provider.dart';
import 'package:remixicon/remixicon.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../services/app_helpers.dart';
import '../../services/new_version.dart';
import '../../services/tr_keys.dart';
import 'app_sheet.dart';
import 'whats_new_sheet.dart' show NoteText;

/// "New version available" (Ray, 2026-12-05): drawn on the shared sheet like
/// [WhatsNewSheet], with the release's notes and a download progress bar.
/// Only repo installs see it ([NewVersionCheck]); stores update their own.
class NewVersionSheet extends StatefulWidget {
  final NewVersion update;

  /// Starts at this fraction (0..1) instead of the offer. Renders only.
  final double? progress;
  const NewVersionSheet({super.key, required this.update, this.progress});

  static Future<void> show(BuildContext context, NewVersion update) =>
      showAppSheet<void>(context, (_) => NewVersionSheet(update: update), scroll: false);

  /// Checks once and shows the sheet when a newer release exists.
  /// Also starts watching for the app coming back to the foreground, so a
  /// copy that lives in the background for days still hears about a new
  /// release (Ray 2026-12-12: v1.2.27 was never offered on v1.2.26).
  static Future<void> maybeShow(BuildContext context) async {
    if (_lastCheck == null) unawaited(NewVersionDownload.clearOld());
    _ResumeCheck.watch(context);
    _lastCheck = DateTime.now();
    final update = await NewVersionCheck.check(repo: repo);
    if (update == null || !context.mounted) return;
    if (_open || NewVersionDownload.running) return;
    _open = true;
    try {
      await show(context, update);
    } finally {
      _open = false;
    }
  }

  /// The repo asked for releases. Tests set it; apps get RELEASES_REPO.
  @visibleForTesting
  static String repo = NewVersionCheck.releasesRepo;

  /// Least time between two checks made on resume.
  static Duration resumeEvery = const Duration(minutes: 30);
  static DateTime? _lastCheck;
  static bool _open = false;

  /// Forgets the last check and stops watching for resume. Tests only.
  @visibleForTesting
  static void resetChecks() {
    _lastCheck = null;
    _open = false;
    _ResumeCheck.stop();
  }

  /// Hands a downloaded APK to Android's installer through the template's
  /// ApkInstallBridge. Answers "started", or "needs_permission" when Android
  /// first asks the person to allow installs from this app. Tests replace it;
  /// null makes the browser download the APK instead.
  static Future<String?> Function(File apk)? installApk = _installApk;

  static const _apkChannel = MethodChannel('rokct.base_sdk/apk_install');

  static Future<String?> _installApk(File apk) =>
      _apkChannel.invokeMethod<String>('install', {'path': apk.path});

  @override
  State<NewVersionSheet> createState() => _NewVersionSheetState();
}

/// The one update download, kept outside the sheet so closing the sheet
/// never stops it or loses its progress (Ray, 2026-12-09). Reopening the
/// sheet shows where it stands; only Cancel stops it.
class NewVersionDownload {
  NewVersionDownload._();

  /// 0..1 while downloading; null when idle.
  static final progress = ValueNotifier<double?>(null);
  static final failed = ValueNotifier<bool>(false);
  static String? _url;

  /// The version being downloaded, for the nav line.
  static String? version;
  static CancelToken? _cancel;

  static bool get running => _cancel != null;

  static void cancel() {
    _cancel?.cancel();
    _cancel = null;
    _url = null;
    progress.value = null;
  }

  /// The finished download, kept so a second try installs it without
  /// downloading again (Ray, 2026-12-12: after allowing installs, nothing
  /// happened). Null until a download completes.
  static final ready = ValueNotifier<File?>(null);
  static String? _readyUrl;
  static bool _waitingForPermission = false;
  static _InstallResume? _resume;

  /// Starts [url], or carries on if it is already going. Resolves the
  /// installer's answer, or null when cancelled or failed. A file this
  /// session already downloaded from [url] goes straight to the installer.
  static Future<String?> start(String url, {String? version}) async {
    if (running && _url == url) return null;
    final have = ready.value;
    if (have != null && _readyUrl == url && have.existsSync()) return install();
    cancel();
    final token = CancelToken();
    _cancel = token;
    _url = url;
    NewVersionDownload.version = version;
    failed.value = false;
    progress.value = 0;
    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/${Uri.parse(url).pathSegments.last}');
      await Dio().download(url, file.path, cancelToken: token, onReceiveProgress: (got, total) {
        if (total > 0 && !token.isCancelled) progress.value = got / total;
      });
      if (token.isCancelled) return null;
      _cancel = null;
      _url = null;
      progress.value = null;
      if (Platform.isWindows) {
        await Process.start(file.path, const [], mode: ProcessStartMode.detached);
        exit(0);
      }
      _readyUrl = url;
      ready.value = file;
      return await install();
    } catch (_) {
      if (token.isCancelled) return null;
      _cancel = null;
      _url = null;
      progress.value = null;
      failed.value = true;
      return null;
    }
  }

  /// Hands the finished file to Android's installer. When Android first
  /// asks to allow installs from this app, the install tries once more by
  /// itself when the person comes back from that page.
  static Future<String?> install() async {
    final file = ready.value;
    if (file == null || NewVersionSheet.installApk == null) return null;
    final answer = await NewVersionSheet.installApk!(file);
    _waitingForPermission = answer == 'needs_permission';
    if (_waitingForPermission) {
      _resume ??= _InstallResume();
      WidgetsBinding.instance.removeObserver(_resume!);
      WidgetsBinding.instance.addObserver(_resume!);
    }
    return answer;
  }

  /// Back from the "allow installs" page: one more try, never a loop.
  static Future<void> _backFromPermission() async {
    if (!_waitingForPermission) return;
    _waitingForPermission = false;
    WidgetsBinding.instance.removeObserver(_resume!);
    final file = ready.value;
    if (file == null || NewVersionSheet.installApk == null) return;
    final answer = await NewVersionSheet.installApk!(file);
    // Still not allowed: stay ready, so the nav's Install tries again.
    if (answer == 'needs_permission') _waitingForPermission = false;
  }

  /// Deletes update files left in the app's cache by earlier downloads
  /// (an installed or abandoned app-vX.apk / setup .exe), keeping only the
  /// one this session is holding for install. Run once per cold start.
  static Future<void> clearOld({Directory? dir}) async {
    try {
      final d = dir ?? await getTemporaryDirectory();
      final keep = ready.value?.path;
      await for (final f in d.list()) {
        final name = f.uri.pathSegments.last;
        final update = name.endsWith('.apk') || (name.startsWith('sticks-windows-setup') && name.endsWith('.exe'));
        if (f is File && update && f.path != keep) await f.delete();
      }
    } catch (_) {}
  }

  /// Forgets the kept file. Tests only.
  @visibleForTesting
  static void resetReady() {
    ready.value = null;
    _readyUrl = null;
    _waitingForPermission = false;
    if (_resume != null) WidgetsBinding.instance.removeObserver(_resume!);
  }
}

class _InstallResume with WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(NewVersionDownload._backFromPermission());
  }
}

class _NewVersionSheetState extends State<NewVersionSheet> {
  @override
  void initState() {
    super.initState();
    if (widget.progress != null) NewVersionDownload.progress.value = widget.progress;
    NewVersionDownload.progress.addListener(_changed);
    NewVersionDownload.failed.addListener(_changed);
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    // Closing the sheet keeps the download going.
    NewVersionDownload.progress.removeListener(_changed);
    NewVersionDownload.failed.removeListener(_changed);
    super.dispose();
  }

  bool get _canDownload =>
      (Platform.isWindows && widget.update.url.endsWith('.exe')) ||
      (Platform.isAndroid && widget.update.url.endsWith('.apk') && NewVersionSheet.installApk != null);

  Future<void> _start() async {
    final url = widget.update.url;
    if (!_canDownload) {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      if (mounted) Navigator.of(context).pop();
      return;
    }
    final answer = await NewVersionDownload.start(url, version: widget.update.version);
    // "needs_permission": Android's "allow installs" page is open; Update
    // tries again after.
    if (answer == 'started' && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppHelpers.getTranslation;
    final l = AppSheetLook.of(context);
    final p = NewVersionDownload.progress.value;
    final u = widget.update;
    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.75),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            key: const ValueKey('new_version_sheet'),
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppSheetHead(
                icon: RemixIcons.download_2_line,
                tag: t(TrKeys.newVersionAvailable),
                title: '${t(TrKeys.whatsNewIn)} ${u.version}',
                sub: '${t(TrKeys.youHaveVersion)} ${u.current}',
              ),
              if (u.notes.isNotEmpty)
                Flexible(
                  child: ScrollConfiguration(
                    behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
                    child: SingleChildScrollView(child: NoteText(u.notes)),
                  ),
                ),
              const SizedBox(height: 16),
              if (p != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    key: const ValueKey('new_version_progress'),
                    value: p,
                    minHeight: 8,
                    backgroundColor: l.rule,
                    valueColor: AlwaysStoppedAnimation(l.ink),
                  ),
                ),
                const SizedBox(height: 8),
                Text('${t(TrKeys.downloading)} ${(p * 100).round()}%', style: l.body(13, l.soft)),
                const SizedBox(height: 12),
                AppSheetButton(t(TrKeys.cancel), kind: AppSheetButtonKind.outline, onTap: () {
                  NewVersionDownload.cancel();
                  Navigator.of(context).pop();
                }),
              ] else ...[
                if (NewVersionDownload.failed.value) ...[
                  Text(t(TrKeys.downloadFailed), style: l.body(13, l.alert)),
                  const SizedBox(height: 8),
                ],
                AppSheetButton(t(TrKeys.updateNow), key: const ValueKey('new_version_update'), icon: RemixIcons.download_2_line, onTap: _start),
                const SizedBox(height: 8),
                AppSheetButton(t(TrKeys.later), kind: AppSheetButtonKind.outline, onTap: () => Navigator.of(context).pop()),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Runs [NewVersionSheet.maybeShow] again when the app returns to the
/// foreground, at most once per [NewVersionSheet.resumeEvery].
class _ResumeCheck with WidgetsBindingObserver {
  _ResumeCheck._(this.context);
  static _ResumeCheck? _one;
  BuildContext context;

  static void watch(BuildContext context) {
    if (_one != null) {
      _one!.context = context;
      return;
    }
    _one = _ResumeCheck._(context);
    WidgetsBinding.instance.addObserver(_one!);
  }

  static void stop() {
    if (_one != null) WidgetsBinding.instance.removeObserver(_one!);
    _one = null;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed || !context.mounted) return;
    final last = NewVersionSheet._lastCheck;
    if (last != null && DateTime.now().difference(last) < NewVersionSheet.resumeEvery) return;
    unawaited(NewVersionSheet.maybeShow(context));
  }
}
