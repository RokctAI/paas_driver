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

/// Which side of a [BubbleBorder] its pointer sticks out of.
enum BubbleSide { top, bottom, left, right }

/// A speech bubble drawn as ONE shape: a rounded box and its pointer share a
/// single path, so a fill, an outline and a shadow all follow both without a
/// seam (Ray 2026-12-07: "it's drawn as two pieces not as one").
///
/// The pointer sits on [side]; [at] is its centre along that side, measured
/// from the top (left/right) or the left (top/bottom). The widget's box
/// includes the pointer; [dimensions] pads the content clear of it.
class BubbleBorder extends ShapeBorder {
  final BubbleSide side;
  final double at;
  final double radius;
  final double pointHalf;
  final double pointLength;
  final BorderSide border;

  const BubbleBorder({
    required this.side,
    required this.at,
    this.radius = 12,
    this.pointHalf = 7,
    this.pointLength = 7,
    this.border = BorderSide.none,
  });

  @override
  EdgeInsetsGeometry get dimensions {
    final l = pointLength;
    return EdgeInsets.only(
      top: side == BubbleSide.top ? l : 0,
      bottom: side == BubbleSide.bottom ? l : 0,
      left: side == BubbleSide.left ? l : 0,
      right: side == BubbleSide.right ? l : 0,
    );
  }

  Rect _box(Rect r) => switch (side) {
        BubbleSide.top => Rect.fromLTRB(r.left, r.top + pointLength, r.right, r.bottom),
        BubbleSide.bottom => Rect.fromLTRB(r.left, r.top, r.right, r.bottom - pointLength),
        BubbleSide.left => Rect.fromLTRB(r.left + pointLength, r.top, r.right, r.bottom),
        BubbleSide.right => Rect.fromLTRB(r.left, r.top, r.right - pointLength, r.bottom),
      };

  Path _path(Rect rect) {
    final b = _box(rect);
    final across = side == BubbleSide.top || side == BubbleSide.bottom;
    final span = across ? b.width : b.height;
    final lo = radius + pointHalf;
    final c = span < 2 * lo ? span / 2 : at.clamp(lo, span - lo).toDouble();
    final h = pointHalf;
    // Corners clockwise from top-left; the pointer is inserted on its side.
    final p = Path()..moveTo(b.left + radius, b.top);
    if (side == BubbleSide.top) {
      p
        ..lineTo(b.left + c - h, b.top)
        ..lineTo(b.left + c, rect.top)
        ..lineTo(b.left + c + h, b.top);
    }
    p
      ..lineTo(b.right - radius, b.top)
      ..arcToPoint(Offset(b.right, b.top + radius), radius: Radius.circular(radius));
    if (side == BubbleSide.right) {
      p
        ..lineTo(b.right, b.top + c - h)
        ..lineTo(rect.right, b.top + c)
        ..lineTo(b.right, b.top + c + h);
    }
    p
      ..lineTo(b.right, b.bottom - radius)
      ..arcToPoint(Offset(b.right - radius, b.bottom), radius: Radius.circular(radius));
    if (side == BubbleSide.bottom) {
      p
        ..lineTo(b.left + c + h, b.bottom)
        ..lineTo(b.left + c, rect.bottom)
        ..lineTo(b.left + c - h, b.bottom);
    }
    p
      ..lineTo(b.left + radius, b.bottom)
      ..arcToPoint(Offset(b.left, b.bottom - radius), radius: Radius.circular(radius));
    if (side == BubbleSide.left) {
      p
        ..lineTo(b.left, b.top + c + h)
        ..lineTo(rect.left, b.top + c)
        ..lineTo(b.left, b.top + c - h);
    }
    p
      ..lineTo(b.left, b.top + radius)
      ..arcToPoint(Offset(b.left + radius, b.top), radius: Radius.circular(radius))
      ..close();
    return p;
  }

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => _path(rect);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) => _path(rect);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (border.style == BorderStyle.none || border.width == 0) return;
    // The outline runs inside the shape's edge, round at the pointer's tip.
    canvas.drawPath(
        _path(rect.deflate(border.width / 2)),
        Paint()
          ..color = border.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = border.width
          ..strokeJoin = StrokeJoin.round);
  }

  @override
  ShapeBorder scale(double t) => BubbleBorder(
      side: side, at: at * t, radius: radius * t, pointHalf: pointHalf * t, pointLength: pointLength * t, border: border.scale(t));

  @override
  bool operator ==(Object other) =>
      other is BubbleBorder &&
      other.side == side &&
      other.at == at &&
      other.radius == radius &&
      other.pointHalf == pointHalf &&
      other.pointLength == pointLength &&
      other.border == border;

  @override
  int get hashCode => Object.hash(side, at, radius, pointHalf, pointLength, border);
}
