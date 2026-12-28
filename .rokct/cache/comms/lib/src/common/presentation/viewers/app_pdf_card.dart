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

import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:remixicon/remixicon.dart';

import 'package:base_sdk/src/presentation/components/app_sheet.dart' show AppSheetLook;
import 'package:base_sdk/src/services/app_helpers.dart';

import 'viewer_words.dart';

/// The first page of a PDF and how many pages it has.
typedef PdfFirstPage = ({ui.Image page, int pages});

/// Reads the first page of a PDF's bytes; null when it is not a readable
/// PDF. The app gives it, so an app without PDFs builds no PDF library.
typedef PdfFirstPageReader = Future<PdfFirstPage?> Function(Uint8List bytes);

/// A PDF shown as a card with the top of its first page, its name and how
/// many pages it has, for any app's messages (queue items 162 and 295; first
/// built in the Sticks app, Ray 2026-11-27: "thats fine" on the render). Tapping it
/// opens the file. While it loads it shows a blank sheet; when the file
/// can't be read it shows [unreadable].
class AppPdfCard extends StatefulWidget {
  /// The file's name, shown under the page.
  final String name;

  /// Fetches the file's bytes.
  final Future<List<int>> Function() load;

  /// Reads the first page; the app's PDF library.
  final PdfFirstPageReader readFirstPage;

  /// Opens the file (tapping the card or its button).
  final VoidCallback onOpen;

  /// Shown in place of the card when the file can't be fetched or read.
  final Widget unreadable;

  /// Overrides the theme's look.
  final AppSheetLook? look;

  /// The app's own word reader; base's getTranslation by default.
  final String Function(String key)? translate;

  const AppPdfCard({
    super.key,
    required this.name,
    required this.load,
    required this.readFirstPage,
    required this.onOpen,
    required this.unreadable,
    this.look,
    this.translate,
  });

  /// Whether a file is a PDF, by its name.
  static bool isPdf(String name) => name.toLowerCase().endsWith('.pdf');

  @override
  State<AppPdfCard> createState() => _AppPdfCardState();
}

class _AppPdfCardState extends State<AppPdfCard> {
  PdfFirstPage? _first;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _read());
  }

  Future<void> _read() async {
    try {
      final bytes = await widget.load();
      final first = await widget.readFirstPage(Uint8List.fromList(bytes));
      if (!mounted) {
        first?.page.dispose();
        return;
      }
      setState(() => first == null ? _failed = true : _first = first);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _first?.page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) return widget.unreadable;
    final t = widget.translate ?? AppHelpers.getTranslation;
    final l = widget.look ?? AppSheetLook.of(context);
    final first = _first;
    return GestureDetector(
      key: const ValueKey('pdf.card'),
      onTap: widget.onOpen,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(color: l.card, borderRadius: BorderRadius.circular(14), border: Border.all(color: l.rule)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          // The top of the first page; a blank sheet while it loads.
          Container(
            height: 180,
            color: Colors.white,
            child: first == null ? null : RawImage(image: first.page, fit: BoxFit.fitWidth, alignment: Alignment.topCenter),
          ),
          Container(height: 1, color: l.rule),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
            child: Row(children: [
              Icon(RemixIcons.file_pdf_2_line, size: 22, color: l.alert),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(widget.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: l.label(13.5, l.ink)),
                  Text(first == null ? 'PDF' : t(ViewerWords.pdfXPages).replaceAll('{0}', '${first.pages}'), // i18n-ignore: file type
                      style: TextStyle(color: l.soft, fontSize: 12)),
                ]),
              ),
              IconButton(
                key: const ValueKey('pdf.card.open'),
                tooltip: t(ViewerWords.pdfOpen),
                onPressed: widget.onOpen,
                icon: Icon(RemixIcons.more_2_fill, color: l.soft, size: 20),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
