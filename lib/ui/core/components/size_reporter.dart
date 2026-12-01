import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

class SizeReporter extends SingleChildRenderObjectWidget {
  const SizeReporter({super.key, required this.onSizeChanged, super.child});

  final ValueChanged<Size> onSizeChanged;

  @override
  RenderSizeReporter createRenderObject(BuildContext context) {
    return RenderSizeReporter(onSizeChanged: onSizeChanged);
  }

  @override
  void updateRenderObject(
    BuildContext context,
    RenderSizeReporter renderObject,
  ) {
    renderObject.onSizeChanged = onSizeChanged;
  }
}

class RenderSizeReporter extends RenderProxyBox {
  RenderSizeReporter({required this.onSizeChanged});

  ValueChanged<Size> onSizeChanged;
  Size? _reportedSize;

  @override
  void performLayout() {
    super.performLayout();
    final laidOutSize = size;
    if (laidOutSize == _reportedSize) return;
    _reportedSize = laidOutSize;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (attached) onSizeChanged(laidOutSize);
    });
  }
}
