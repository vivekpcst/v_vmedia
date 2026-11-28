import 'package:flutter/material.dart';

class StableDraggableSheet extends StatefulWidget {
  final Widget Function(BuildContext, ScrollController) builder;
  final double initialSize;
  final double minSize;
  final double maxSize;
  final List<double> snapSizes;
  final double? Function(double)? onSizeChanged;

  const StableDraggableSheet({
    super.key,
    required this.builder,
    this.initialSize = 0.45,
    this.minSize = 0.20,
    this.maxSize = 1.0,
    this.snapSizes = const [0.45, 0.70, 1.0],
    this.onSizeChanged,
  });

  @override
  State<StableDraggableSheet> createState() => _StableDraggableSheetState();
}

class _StableDraggableSheetState extends State<StableDraggableSheet> {
  late DraggableScrollableController _controller;

  @override
  void initState() {
    super.initState();
    _controller = DraggableScrollableController();
    _controller.addListener(_onChanged);
  }

  void _onChanged() {
    if (!_controller.isAttached) return;
    widget.onSizeChanged?.call(_controller.size);
  }

  @override
  void dispose() {
    _controller.removeListener(_onChanged);
    // ⚠️ Don't call _controller.dispose() while attached;
    // dispose only after the sheet detaches.
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      controller: _controller,
      initialChildSize: widget.initialSize,
      minChildSize: widget.minSize,
      maxChildSize: widget.maxSize,
      snap: true,
      snapSizes: widget.snapSizes,
      builder: widget.builder,
    );
  }
}
