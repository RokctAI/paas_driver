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

import 'package:flutter/material.dart';

import 'package:base_sdk/src/presentation/adaptive/planes.dart';

/// A drop-in for `ListView.builder` on the driver's list screens.
///
/// A phone gets the same one-column list as before. A tablet lays the same
/// cards out side by side, one column per plane (two or three, from
/// [PlaneHost.planeCountFor]), so a wide screen is not one stretched card
/// per row. Cards keep their own height: each row is as tall as its
/// tallest card.
class DriverPlaneList extends StatelessWidget {
  const DriverPlaneList({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.padding,
    this.physics,
    this.shrinkWrap = false,
    this.spacing = 16,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final EdgeInsetsGeometry? padding;
  final ScrollPhysics? physics;
  final bool shrinkWrap;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints box) {
        final int columns = box.maxWidth.isFinite
            ? PlaneHost.planeCountFor(box.maxWidth)
            : 1;
        if (columns <= 1) {
          return ListView.builder(
            padding: padding,
            physics: physics,
            shrinkWrap: shrinkWrap,
            itemCount: itemCount,
            itemBuilder: itemBuilder,
          );
        }
        final int rows = (itemCount + columns - 1) ~/ columns;
        return ListView.builder(
          padding: padding,
          physics: physics,
          shrinkWrap: shrinkWrap,
          itemCount: rows,
          itemBuilder: (BuildContext context, int row) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                for (int c = 0; c < columns; c++) ...<Widget>[
                  if (c > 0) SizedBox(width: spacing),
                  Expanded(
                    child: row * columns + c < itemCount
                        ? itemBuilder(context, row * columns + c)
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            );
          },
        );
      },
    );
  }
}
