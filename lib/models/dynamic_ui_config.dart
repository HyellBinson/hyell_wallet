class DynamicUIConfig {
  final int version;
  final DateTime? publishedAt;
  final Map<String, dynamic> rawConfig;

  final HomeUIConfig home;
  final ScreenUIConfig rewards;
  final ScreenUIConfig data;
  final ScreenUIConfig airtime;
  final ScreenUIConfig activity;
  final ScreenUIConfig me;

  DynamicUIConfig({
    required this.version,
    required this.publishedAt,
    required this.rawConfig,
    required this.home,
    required this.rewards,
    required this.data,
    required this.airtime,
    required this.activity,
    required this.me,
  });

  factory DynamicUIConfig.fromEnvelope(Map<String, dynamic> json) {
    final config = json['config'];

    if (config is! Map) {
      throw const FormatException('Invalid Dynamic UI configuration.');
    }

    final configMap = Map<String, dynamic>.from(config);

    if (configMap['schema_version'] != 1) {
      throw const FormatException('Unsupported Dynamic UI schema version.');
    }

    final homeJson = configMap['home'];

    if (homeJson is! Map) {
      throw const FormatException('Home configuration is missing.');
    }

    return DynamicUIConfig(
      version: (json['version'] as num?)?.toInt() ?? 0,
      publishedAt: DateTime.tryParse(json['published_at']?.toString() ?? ''),
      rawConfig: configMap,
      home: HomeUIConfig.fromJson(Map<String, dynamic>.from(homeJson)),
      rewards: _parseScreen(configMap['rewards']),
      data: _parseScreen(configMap['data']),
      airtime: _parseScreen(configMap['airtime']),
      activity: _parseScreen(configMap['activity']),
      me: _parseScreen(configMap['me']),
    );
  }

  static ScreenUIConfig _parseScreen(dynamic value) {
    if (value is! Map) {
      return ScreenUIConfig.empty();
    }

    return ScreenUIConfig.fromJson(Map<String, dynamic>.from(value));
  }
}

class HomeUIConfig {
  final List<HomeSection> sections;
  final List<DynamicComponentNode> components;

  HomeUIConfig({required this.sections, required this.components});

  factory HomeUIConfig.fromJson(Map<String, dynamic> json) {
    final rawSections = json['sections'];
    final rawComponents = json['components'];

    return HomeUIConfig(
      sections: rawSections is List
          ? rawSections
                .whereType<Map>()
                .map(
                  (item) =>
                      HomeSection.fromJson(Map<String, dynamic>.from(item)),
                )
                .toList()
          : [],
      components: rawComponents is List
          ? rawComponents
                .whereType<Map>()
                .map(
                  (item) => DynamicComponentNode.fromJson(
                    Map<String, dynamic>.from(item),
                  ),
                )
                .toList()
          : [],
    );
  }
}

class ScreenUIConfig {
  final List<DynamicComponentNode> components;

  ScreenUIConfig({required this.components});

  factory ScreenUIConfig.empty() {
    return ScreenUIConfig(components: []);
  }

  factory ScreenUIConfig.fromJson(Map<String, dynamic> json) {
    final rawComponents = json['components'];

    return ScreenUIConfig(
      components: rawComponents is List
          ? rawComponents
                .whereType<Map>()
                .map(
                  (item) => DynamicComponentNode.fromJson(
                    Map<String, dynamic>.from(item),
                  ),
                )
                .toList()
          : [],
    );
  }
}

class HomeSection {
  final String id;
  final String type;
  final String? title;
  final String? subtitle;
  final String? imageUrl;
  final bool visible;
  final int order;
  final Map<String, dynamic> layout;

  HomeSection({
    required this.id,
    required this.type,
    this.title,
    this.subtitle,
    this.imageUrl,
    required this.visible,
    required this.order,
    required this.layout,
  });

  factory HomeSection.fromJson(Map<String, dynamic> json) {
    return HomeSection(
      id: json['id']?.toString() ?? '',
      type: json['type']?.toString() ?? '',
      title: json['title']?.toString(),
      subtitle: json['subtitle']?.toString(),
      imageUrl: json['image_url']?.toString(),
      visible: json['visible'] != false,
      order: (json['order'] as num?)?.toInt() ?? 0,
      layout: json['layout'] is Map
          ? Map<String, dynamic>.from(json['layout'])
          : {},
    );
  }
}

class DynamicComponentNode {
  final String id;
  final String type;
  final String? parentId;
  final String label;
  final bool visible;
  final int order;
  final Map<String, dynamic> layout;
  final Map<String, dynamic> properties;

  DynamicComponentNode({
    required this.id,
    required this.type,
    this.parentId,
    required this.label,
    required this.visible,
    required this.order,
    required this.layout,
    required this.properties,
  });

  factory DynamicComponentNode.fromJson(Map<String, dynamic> json) {
    return DynamicComponentNode(
      id: json['id']?.toString() ?? '',
      type: json['type']?.toString() ?? '',
      parentId: json['parent_id']?.toString(),
      label: json['label']?.toString() ?? '',
      visible: json['visible'] != false,
      order: (json['order'] as num?)?.toInt() ?? 0,
      layout: json['layout'] is Map
          ? Map<String, dynamic>.from(json['layout'])
          : {},
      properties: json['properties'] is Map
          ? Map<String, dynamic>.from(json['properties'])
          : {},
    );
  }
}
