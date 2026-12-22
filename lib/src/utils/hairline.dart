import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

/// Snaps a logical border width to whole device pixels the way browsers do
/// (sub-pixel widths round up to one device pixel, larger ones round down), so
/// 0.5 / 0.75 hairlines render crisp and solid at DPR 1.
double snapHairline(BuildContext context, double width) {
  if (width <= 0) return 0;
  final dpr = View.maybeOf(context)?.devicePixelRatio ??
      ui.PlatformDispatcher.instance.views.firstOrNull?.devicePixelRatio ??
      1.0;
  final px = (width * dpr).floor();
  return (px < 1 ? 1 : px) / dpr;
}
