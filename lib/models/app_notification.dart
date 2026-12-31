class AppNotification {
  final String id;
  final String title;
  final String body;
  final String? orderId;
  final String recipientRole;
  final DateTime createdAt;
  final bool isRead;

  const AppNotification({
    required this.id, required this.title, required this.body,
    this.orderId, this.recipientRole = 'all', required this.createdAt, this.isRead = false,
  });

  AppNotification copyWith({bool? isRead}) => AppNotification(
    id: id, title: title, body: body, orderId: orderId,
    recipientRole: recipientRole, createdAt: createdAt, isRead: isRead ?? this.isRead,
  );

  Map<String, dynamic> toJson() => {
    'id': id, 'title': title, 'body': body, 'orderId': orderId,
    'recipientRole': recipientRole, 'createdAt': createdAt.toIso8601String(), 'isRead': isRead,
  };

  factory AppNotification.fromJson(Map<String, dynamic> j) => AppNotification(
    id: j['id'] as String? ?? '',
    title: j['title'] as String? ?? '',
    body: j['body'] as String? ?? '',
    orderId: j['orderId'] as String?,
    recipientRole: j['recipientRole'] as String? ?? 'all',
    createdAt: DateTime.tryParse(j['createdAt'] as String? ?? '') ?? DateTime.now(),
    isRead: j['isRead'] as bool? ?? false,
  );
}
