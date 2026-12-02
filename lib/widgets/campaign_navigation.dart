import 'package:flutter/widgets.dart';

class CampaignNavigation extends InheritedWidget {
  final void Function(String destination) onNavigate;

  const CampaignNavigation({
    super.key,
    required this.onNavigate,
    required super.child,
  });

  static CampaignNavigation? of(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<CampaignNavigation>();
  }

  void navigate(String destination) {
    onNavigate(destination);
  }

  @override
  bool updateShouldNotify(CampaignNavigation oldWidget) {
    return onNavigate != oldWidget.onNavigate;
  }
}
