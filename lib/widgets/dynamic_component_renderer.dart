import 'package:flutter/material.dart';

import '../models/dynamic_ui_config.dart';

typedef DynamicComponentBuilder =
    Widget Function(DynamicComponentNode component, Widget children);

class DynamicComponentRenderer extends StatelessWidget {
  final List<DynamicComponentNode> components;
  final DynamicComponentBuilder componentBuilder;
  final Widget fallback;

  const DynamicComponentRenderer({
    super.key,
    required this.components,
    required this.componentBuilder,
    required this.fallback,
  });

  @override
  Widget build(BuildContext context) {
    final visibleComponents =
        components.where((component) => component.visible).toList()
          ..sort((a, b) => a.order.compareTo(b.order));

    if (visibleComponents.isEmpty) {
      return fallback;
    }

    final rootComponents = visibleComponents
        .where((component) => component.parentId == null)
        .toList();

    if (rootComponents.isEmpty) {
      return fallback;
    }

    return Column(
      mainAxisSize: MainAxisSize.max,
      children: rootComponents
          .map((component) => _buildComponent(component, visibleComponents))
          .toList(),
    );
  }

  Widget _buildComponent(
    DynamicComponentNode component,
    List<DynamicComponentNode> allComponents,
  ) {
    final children =
        allComponents.where((item) => item.parentId == component.id).toList()
          ..sort((a, b) => a.order.compareTo(b.order));

    final childContent = children.isEmpty
        ? const SizedBox.shrink()
        : Column(
            mainAxisSize: MainAxisSize.min,
            children: children
                .map((child) => _buildComponent(child, allComponents))
                .toList(),
          );

    return componentBuilder(component, childContent);
  }
}
