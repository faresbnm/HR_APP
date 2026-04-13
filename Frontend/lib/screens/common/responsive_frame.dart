import 'package:flutter/material.dart';

class ResponsiveFrame extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  final AlignmentGeometry alignment;
  final Color? backgroundColor;

  const ResponsiveFrame({
    super.key,
    required this.child,
    this.maxWidth = 420,
    this.alignment = Alignment.topCenter,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final shouldConstrain = constraints.maxWidth > maxWidth;

        if (!shouldConstrain) return child;

        return Container(
          color: backgroundColor ?? Theme.of(context).scaffoldBackgroundColor,
          alignment: alignment,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: child,
          ),
        );
      },
    );
  }
}
