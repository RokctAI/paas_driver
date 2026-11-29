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

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:remixicon/remixicon.dart';

import '../../services/app_helpers.dart';
import '../../services/tr_keys.dart';
import 'app_sheet.dart';

/// The open-source licences the app ships, on the shared sheet (Ray,
/// 2026-11-29: Flutter's own licence page was the old look). A list of
/// packages; tapping one opens its licence text in a second sheet. The
/// entries come from [LicenseRegistry], the same source as the old page.
class AppLicencesSheet extends StatelessWidget {
  const AppLicencesSheet({super.key});

  static Future<void> show(BuildContext context) =>
      showAppSheet<void>(context, (_) => const AppLicencesSheet(), scroll: false);

  /// Package name to its licence paragraphs, packages sorted by name.
  static Future<Map<String, List<String>>> load() async {
    final byPackage = <String, List<String>>{};
    await for (final entry in LicenseRegistry.licenses) {
      final text = entry.paragraphs.map((p) => p.text).join('\n\n');
      for (final pkg in entry.packages) {
        byPackage.putIfAbsent(pkg, () => []).add(text);
      }
    }
    final names = byPackage.keys.toList()..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return {for (final n in names) n: byPackage[n]!};
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            AppSheetHead(
              icon: RemixIcons.scales_3_line,
              title: AppHelpers.getTranslation(TrKeys.licences),
              sub: AppHelpers.getAppName(),
            ),
            Flexible(
              // No spinner while the list is read: it is local and quick,
              // so the sheet shows its heading and the rows arrive.
              child: FutureBuilder<Map<String, List<String>>>(
                future: load(),
                builder: (context, snap) {
                  final data = snap.data ?? const <String, List<String>>{};
                  return ListView(
                    key: const ValueKey('app_licences_list'),
                    shrinkWrap: true,
                    children: [
                      for (final e in data.entries)
                        AppSheetOption(
                          key: ValueKey('app_licence_${e.key}'),
                          icon: RemixIcons.file_text_line,
                          title: e.key,
                          sub: e.value.length > 1 ? '${e.value.length}' : null,
                          onTap: () => showAppSheet<void>(context, (_) => _LicenceText(name: e.key, texts: e.value), scroll: false),
                        ),
                    ],
                  );
                },
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _LicenceText extends StatelessWidget {
  final String name;
  final List<String> texts;
  const _LicenceText({required this.name, required this.texts});

  @override
  Widget build(BuildContext context) {
    final l = AppSheetLook.of(context);
    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            AppSheetHead(icon: RemixIcons.file_text_line, title: name),
            Flexible(
              child: SingleChildScrollView(
                child: Text(texts.join('\n\n— — —\n\n'), style: l.body(13, l.ink2).copyWith(height: 1.45)),
              ),
            ),
            const SizedBox(height: 16),
            AppSheetButton(AppHelpers.getTranslation(TrKeys.close), kind: AppSheetButtonKind.outline, onTap: () => Navigator.of(context).pop()),
          ]),
        ),
      ),
    );
  }
}
