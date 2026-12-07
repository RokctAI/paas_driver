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
  static Future<void> maybeShow(BuildContext context) async {
    final update = await NewVersionCheck.check();
    if (update == null || !context.mounted) return;
    await show(context, update);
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

class _NewVersionSheetState extends State<NewVersionSheet> {
  double? _progress;
  bool _failed = false;
  final _cancel = CancelToken();

  @override
  void initState() {
    super.initState();
    _progress = widget.progress;
  }

  @override
  void dispose() {
    _cancel.cancel();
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
    setState(() {
      _progress = 0;
      _failed = false;
    });
    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/${Uri.parse(url).pathSegments.last}');
      await Dio().download(url, file.path, cancelToken: _cancel, onReceiveProgress: (got, total) {
        if (total > 0 && mounted) setState(() => _progress = got / total);
      });
      if (Platform.isWindows) {
        await Process.start(file.path, const [], mode: ProcessStartMode.detached);
        exit(0);
      }
      final answer = await NewVersionSheet.installApk!(file);
      if (!mounted) return;
      if (answer == 'needs_permission') {
        // Android's "allow installs" page is open; Update tries again after.
        setState(() => _progress = null);
        return;
      }
      Navigator.of(context).pop();
    } catch (_) {
      if (mounted) setState(() {
        _progress = null;
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppHelpers.getTranslation;
    final l = AppSheetLook.of(context);
    final p = _progress;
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
                AppSheetButton(t(TrKeys.cancel), kind: AppSheetButtonKind.outline, onTap: () => Navigator.of(context).pop()),
              ] else ...[
                if (_failed) ...[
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
