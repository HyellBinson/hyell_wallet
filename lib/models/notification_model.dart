class HyellNotification {
  final String id;
  final String title;
  final String message;
  final String category;
  final Map<String, dynamic>? data;
  final bool isRead;
  final DateTime createdAt;
  final DateTime? readAt;

  const HyellNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.category,
    this.data,
    required this.isRead,
    required this.createdAt,
    this.readAt,
  });

  factory HyellNotification.fromJson(Map<String, dynamic> json) {
    return HyellNotification(
      id: json['id'].toString(),
      title: json['title']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
      category: json['category']?.toString() ?? 'general',
      data: json['data'] is Map
          ? Map<String, dynamic>.from(json['data'])
          : null,
      isRead: json['is_read'] == true,
      createdAt:
          DateTime.tryParse(json['created_at']?.toString() ?? '')?.toLocal() ??
          DateTime.now(),
      readAt: json['read_at'] == null
          ? null
          : DateTime.tryParse(json['read_at'].toString())?.toLocal(),
    );
  }

  HyellNotification copyWith({bool? isRead, DateTime? readAt}) {
    return HyellNotification(
      id: id,
      title: title,
      message: message,
      category: category,
      data: data,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt,
      readAt: readAt ?? this.readAt,
    );
  }
}
