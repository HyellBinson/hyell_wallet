import 'package:flutter/material.dart';

import '../models/dynamic_ui_config.dart';

typedef HomeSectionBuilder = Widget Function(HomeSection section);

class DynamicUIRenderer extends StatelessWidget {
  final List<HomeSection> sections;
  final HomeSectionBuilder sectionBuilder;
  final Widget fallback;

  const DynamicUIRenderer({
    super.key,
    required this.sections,
    required this.sectionBuilder,
    required this.fallback,
  });

  @override
  Widget build(BuildContext context) {
    final visibleSections =
        sections.where((section) => section.visible).toList()
          ..sort((a, b) => a.order.compareTo(b.order));

    // No published legacy sections? Keep the original Home UI.
    if (visibleSections.isEmpty) {
      return fallback;
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: visibleSections.map((section) {
        return _buildSection(context, section);
      }).toList(),
    );
  }

  Widget _buildSection(BuildContext context, HomeSection section) {
    final layout = section.layout;

    double number(String key, double fallbackValue) {
      final value = layout[key];

      if (value is num) {
        return value.toDouble();
      }

      return fallbackValue;
    }

    Color? color(String key) {
      final value = layout[key]?.toString();

      if (value == null || !RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(value)) {
        return null;
      }

      return Color(int.parse(value.substring(1), radix: 16) + 0xFF000000);
    }

    final double width = number('width', 100).clamp(10.0, 100.0).toDouble();

    final double? height = layout['height'] is num ? number('height', 0) : null;

    final double padding = number('padding', 0);
    final double margin = number('margin', 0);
    final double radius = number('border_radius', 16);
    final double borderWidth = number('border_width', 0);
    final double xOffset = number('x_offset', 0);
    final double yOffset = number('y_offset', 0);

    final double opacity = number('opacity', 1).clamp(0.1, 1.0).toDouble();

    final Alignment alignment = switch (layout['alignment']) {
      'center' => Alignment.center,
      'end' => Alignment.centerRight,
      _ => Alignment.centerLeft,
    };

    final Color? backgroundColor = color('background_color');
    final Color? borderColor = color('border_color');

    Widget child = sectionBuilder(section);

    child = Container(
      width: double.infinity,
      height: height,
      margin: EdgeInsets.all(margin),
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(radius),
        border: borderWidth > 0
            ? Border.all(
                color: borderColor ?? Colors.transparent,
                width: borderWidth,
              )
            : null,
        boxShadow: layout['shadow'] == true
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: number('elevation', 8),
                  offset: const Offset(0, 3),
                ),
              ]
            : null,
      ),
      child: child,
    );

    child = FractionallySizedBox(
      widthFactor: width / 100,
      alignment: alignment,
      child: child,
    );

    child = Transform.translate(offset: Offset(xOffset, yOffset), child: child);

    return Opacity(opacity: opacity, child: child);
  }
}
