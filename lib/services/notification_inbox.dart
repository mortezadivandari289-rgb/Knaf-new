import 'package:flutter/foundation.dart';
import '../models/app_notification.dart';
import 'local_storage.dart';

class NotificationInbox extends ChangeNotifier {
  NotificationInbox._();
  static final NotificationInbox instance = NotificationInbox._();
  static const _key = 'notifications_v1';
  final List<AppNotification> _items = [];
  List<AppNotification> get items => List.unmodifiable(_items);
  int get unreadCount => _items.where((e) => !e.isRead).length;
  List<AppNotification> itemsForRole(String role) => _items.where((e) => e.recipientRole == role || e.recipientRole == 'all').toList(growable: false);
  int unreadCountForRole(String role) => _items.where((e) => !e.isRead && (e.recipientRole == role || e.recipientRole == 'all')).length;
  int unreadCountForOrders(Iterable<String> orderIds, {required String role}) {
    final ids = orderIds.toSet();
    return _items.where((e) => !e.isRead && (e.recipientRole == role || e.recipientRole == 'all') && e.orderId != null && ids.contains(e.orderId)).length;
  }
  Future<void> markOrdersRead(Iterable<String> orderIds, {required String role}) async {
    final ids = orderIds.toSet();
    var changed = false;
    for (var i = 0; i < _items.length; i++) {
      final item = _items[i];
      if (!item.isRead && (item.recipientRole == role || item.recipientRole == 'all') && item.orderId != null && ids.contains(item.orderId)) {
        _items[i] = item.copyWith(isRead: true);
        changed = true;
      }
    }
    if (changed) { notifyListeners(); await _persist(); }
  }
  Future<void> load() async {
    final raw = LocalStorage.instance.getJson(_key);
    _items.clear();
    if (raw is List) {
      for (final e in raw) {
        _items.add(AppNotification.fromJson(Map<String, dynamic>.from(e as Map)));
      }
      _items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }
    notifyListeners();
  }
  Future<void> _persist() async => LocalStorage.instance.setJson(
    _key, _items.map((e) => e.toJson()).toList());
  Future<void> add({required String title, required String body, String? orderId, String recipientRole = 'all'}) async {
    _items.insert(0, AppNotification(
      id: 'n_${DateTime.now().millisecondsSinceEpoch}', title: title, body: body,
      orderId: orderId, recipientRole: recipientRole, createdAt: DateTime.now()));
    if (_items.length > 100) _items.removeRange(100, _items.length);
    notifyListeners(); await _persist();
  }
  Future<void> markRead(String id) async {
    final i = _items.indexWhere((e) => e.id == id);
    if (i < 0) return;
    _items[i] = _items[i].copyWith(isRead: true); notifyListeners(); await _persist();
  }
  Future<void> markAllRead({String? recipientRole}) async {
    for (var i = 0; i < _items.length; i++) {
      if (recipientRole == null || _items[i].recipientRole == recipientRole || _items[i].recipientRole == 'all') {
        _items[i] = _items[i].copyWith(isRead: true);
      }
    }
    notifyListeners(); await _persist();
  }
}
