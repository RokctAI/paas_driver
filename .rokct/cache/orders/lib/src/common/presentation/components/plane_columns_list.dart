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

import 'package:base_sdk/src/presentation/adaptive/planes.dart';
import 'package:flutter/material.dart';

/// A drop-in for ListView.builder: one column on phones, and on tablets the
/// same items laid out full width in 2-3 columns (PlaneHost.planeCountFor).
class PlaneColumnsList extends StatelessWidget {
  const PlaneColumnsList({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.padding,
    this.shrinkWrap = false,
    this.physics,
    this.gap = 12,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final EdgeInsetsGeometry? padding;
  final bool shrinkWrap;
  final ScrollPhysics? physics;
  final double gap;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) {
          final cols = PlaneHost.planeCountFor(box.maxWidth);
          if (cols <= 1) {
            return ListView.builder(
              shrinkWrap: shrinkWrap,
              physics: physics,
              padding: padding,
              itemCount: itemCount,
              itemBuilder: itemBuilder,
            );
          }
          return ListView.builder(
            shrinkWrap: shrinkWrap,
            physics: physics,
            padding: padding,
            itemCount: (itemCount + cols - 1) ~/ cols,
            itemBuilder: (context, row) => Padding(
              padding: EdgeInsets.symmetric(horizontal: gap / 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var c = 0; c < cols; c++)
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: gap / 2),
                        child: row * cols + c < itemCount
                            ? itemBuilder(context, row * cols + c)
                            : const SizedBox.shrink(),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      );
}
