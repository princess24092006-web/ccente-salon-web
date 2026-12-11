import 'package:flutter/material.dart';

enum DeviceBreakpoint { mobile, tablet, desktop }

class ResponsiveLayout {
  ResponsiveLayout._();

  static const double tabletWidth = 720;
  static const double desktopWidth = 1080;

  static DeviceBreakpoint of(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width >= desktopWidth) return DeviceBreakpoint.desktop;
    if (width >= tabletWidth) return DeviceBreakpoint.tablet;
    return DeviceBreakpoint.mobile;
  }

  static bool isMobile(BuildContext context) =>
      MediaQuery.sizeOf(context).width < tabletWidth;

  static bool isWide(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= tabletWidth;

  static int gridColumns(
    BuildContext context, {
    int mobile = 1,
    int tablet = 2,
    int desktop = 3,
  }) {
    switch (of(context)) {
      case DeviceBreakpoint.desktop:
        return desktop;
      case DeviceBreakpoint.tablet:
        return tablet;
      case DeviceBreakpoint.mobile:
        return mobile;
    }
  }
}

class ResponsiveContentFrame extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry padding;

  const ResponsiveContentFrame({
    super.key,
    required this.child,
    this.maxWidth = 1120,
    this.padding = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(
          padding: padding,
          child: child,
        ),
      ),
    );
  }
}
