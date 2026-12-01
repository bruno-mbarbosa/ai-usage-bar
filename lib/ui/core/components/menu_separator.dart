import 'package:ai_usage_bar/ui/core/theme/usage_colors.dart';
import 'package:flutter/widgets.dart';

class MenuSeparator extends LeafRenderObjectWidget {
  const MenuSeparator({super.key, required this.height});

  final double height;

  @override
  RenderMenuSeparator createRenderObject(BuildContext context) {
    return RenderMenuSeparator(
      height: height,
      color: UsageColors.of(context).separator,
      devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
    );
  }

  @override
  void updateRenderObject(
    BuildContext context,
    RenderMenuSeparator renderObject,
  ) {
    renderObject
      ..height = height
      ..color = UsageColors.of(context).separator
      ..devicePixelRatio = MediaQuery.devicePixelRatioOf(context);
  }
}

class RenderMenuSeparator extends RenderBox {
  RenderMenuSeparator({
    required double height,
    required Color color,
    required double devicePixelRatio,
  }) : _height = height,
       _color = color,
       _devicePixelRatio = devicePixelRatio;

  double _height;
  set height(double value) {
    if (value == _height) return;
    _height = value;
    markNeedsLayout();
  }

  Color _color;
  set color(Color value) {
    if (value == _color) return;
    _color = value;
    markNeedsPaint();
  }

  double _devicePixelRatio;
  set devicePixelRatio(double value) {
    if (value == _devicePixelRatio) return;
    _devicePixelRatio = value;
    markNeedsPaint();
  }

  @override
  double computeMinIntrinsicHeight(double width) => _height;

  @override
  double computeMaxIntrinsicHeight(double width) => _height;

  @override
  Size computeDryLayout(covariant BoxConstraints constraints) {
    return constraints.constrain(Size(constraints.maxWidth, _height));
  }

  @override
  void performLayout() {
    size = computeDryLayout(constraints);
  }

  // Draws one physical pixel snapped to a whole pixel row. A logical-pixel
  // line at a fractional position gets anti-aliased across two rows, which
  // looks thicker and fainter than a native macOS menu separator.
  @override
  void paint(PaintingContext context, Offset offset) {
    final pixel = 1 / _devicePixelRatio;
    final globalTop = localToGlobal(Offset.zero).dy;
    final globalCenter = globalTop + size.height / 2;
    final lineTop = (globalCenter * _devicePixelRatio).floorToDouble() * pixel;
    context.canvas.drawRect(
      Rect.fromLTWH(
        offset.dx,
        offset.dy + lineTop - globalTop,
        size.width,
        pixel,
      ),
      Paint()..color = _color,
    );
  }
}
