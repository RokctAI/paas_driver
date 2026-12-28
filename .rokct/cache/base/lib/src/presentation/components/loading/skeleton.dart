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
import 'package:shimmer/shimmer.dart';

import 'package:base_sdk/src/presentation/components/loading.dart'
    show AppShimmer;
import 'package:base_sdk/src/presentation/theme/app_style.dart';

/// Shape-matching shimmer pieces (Ray, 2026-11-28: shimmers must "mimic the
/// element that will load", the way the Customer home's do, fleet wide).
///
/// A loading state is built from the SAME layout as the real widget, with
/// each picture swapped for a [SkeletonBox] and each line of text for a
/// [SkeletonText] of the real font size, then wrapped once in [Skeleton].
/// Never a generic stack of grey bars: if the real screen is a grid of
/// icons, the shimmer is a grid of icons.

/// Wraps a skeleton layout in the fleet shimmer for the current theme.
class Skeleton extends StatelessWidget {
  final Widget child;

  const Skeleton({super.key, required this.child});

  @override
  Widget build(BuildContext context) => AppShimmer(child: child);
}

/// A placeholder for a picture, icon, avatar, button or card: the real
/// element's size and corner radius, filled with the card colour.
class SkeletonBox extends StatelessWidget {
  final double? width;
  final double? height;
  final double radius;
  final bool circle;

  const SkeletonBox({
    super.key,
    this.width,
    this.height,
    this.radius = 10,
    this.circle = false,
  });

  /// A round avatar of [size].
  const SkeletonBox.circle({super.key, required double size})
      : width = size,
        height = size,
        radius = 0,
        circle = true;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppStyle.cardFor(Theme.of(context).brightness),
        shape: circle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: circle ? null : BorderRadius.circular(radius),
      ),
    );
  }
}

/// The small one, for a pressed button, a row's action or a corner of a card
/// that waits: a bar the shape of a short label, shimmering in the colour of
/// the text around it, so it reads on a coloured button too. Never a spinner
/// (Ray, 2026-12-22: "no spinners, shimmers only").
class ShimmerMark extends StatelessWidget {
  final double width;
  final double height;

  /// The bar's colour; the surrounding text's (or icon's) when left out.
  final Color? color;

  const ShimmerMark({super.key, this.width = 40, this.height = 10, this.color});

  @override
  Widget build(BuildContext context) {
    final Color c = color ??
        DefaultTextStyle.of(context).style.color ??
        IconTheme.of(context).color ??
        Theme.of(context).colorScheme.onSurface;
    return Center(
      widthFactor: 1,
      heightFactor: 1,
      child: Shimmer.fromColors(
        baseColor: c.withValues(alpha: 0.35),
        highlightColor: c.withValues(alpha: 0.9),
        child: Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: c,
            borderRadius: BorderRadius.circular(height / 2),
          ),
        ),
      ),
    );
  }
}

/// A placeholder for one line of text at [fontSize]: the bar is the height
/// of the glyphs and sits in a box the height of the real line, so the
/// skeleton keeps the real widget's vertical rhythm.
class SkeletonText extends StatelessWidget {
  final double width;
  final double fontSize;

  const SkeletonText({super.key, required this.width, this.fontSize = 14});

  @override
  Widget build(BuildContext context) {
    final double bar = (fontSize * 0.75).roundToDouble();
    return SizedBox(
      height: (fontSize * 1.3).roundToDouble(),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        widthFactor: 1,
        child: SkeletonBox(width: width, height: bar, radius: bar / 2),
      ),
    );
  }
}

/// The common list row: a leading picture, a title and an optional
/// subtitle, optionally a trailing value. Matches a ListTile-style row; a
/// screen whose row looks different composes its own from the pieces above.
class SkeletonListTile extends StatelessWidget {
  final double leadingSize;
  final bool circleLeading;
  final bool hasLeading;
  final double titleWidth;
  final double? subtitleWidth;
  final double? trailingWidth;
  final EdgeInsetsGeometry padding;

  const SkeletonListTile({
    super.key,
    this.leadingSize = 40,
    this.circleLeading = false,
    this.hasLeading = true,
    this.titleWidth = 140,
    this.subtitleWidth = 90,
    this.trailingWidth,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        children: <Widget>[
          if (hasLeading) ...<Widget>[
            circleLeading
                ? SkeletonBox.circle(size: leadingSize)
                : SkeletonBox(width: leadingSize, height: leadingSize),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                SkeletonText(width: titleWidth, fontSize: 14),
                if (subtitleWidth != null) ...<Widget>[
                  const SizedBox(height: 4),
                  SkeletonText(width: subtitleWidth!, fontSize: 12),
                ],
              ],
            ),
          ),
          if (trailingWidth != null) SkeletonText(width: trailingWidth!),
        ],
      ),
    );
  }
}

/// [count] rows built by [itemBuilder], with widths varied by index so the
/// rows read as real names rather than a grid of identical bars.
class SkeletonList extends StatelessWidget {
  final int count;
  final Widget Function(BuildContext context, int index) itemBuilder;
  final EdgeInsetsGeometry padding;

  const SkeletonList({
    super.key,
    this.count = 6,
    required this.itemBuilder,
    this.padding = EdgeInsets.zero,
  });

  /// Rows of [SkeletonListTile] with varied title widths.
  factory SkeletonList.tiles({
    Key? key,
    int count = 6,
    double leadingSize = 40,
    bool circleLeading = false,
    bool hasLeading = true,
    bool subtitle = true,
    double? trailingWidth,
  }) {
    return SkeletonList(
      key: key,
      count: count,
      itemBuilder: (BuildContext context, int i) => SkeletonListTile(
        leadingSize: leadingSize,
        circleLeading: circleLeading,
        hasLeading: hasLeading,
        titleWidth: skeletonWidth(i, 110, 60),
        subtitleWidth: subtitle ? skeletonWidth(i + 1, 70, 50) : null,
        trailingWidth: trailingWidth,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Skeleton(
      child: ListView.builder(
        physics: const NeverScrollableScrollPhysics(),
        padding: padding,
        itemCount: count,
        itemBuilder: itemBuilder,
      ),
    );
  }
}

/// A stable width for row [index]: [base] plus one of three steps of
/// [spread], so neighbouring rows differ the way real names do.
double skeletonWidth(int index, double base, double spread) =>
    base + (index % 3) * spread / 2;
