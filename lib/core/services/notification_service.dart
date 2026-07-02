import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/notification_model.dart';

/// Manages in-app notifications via Supabase.
/// Uses Realtime for live updates and provides unread count.
class NotificationService extends ChangeNotifier {
  final _supabase = Supabase.instance.client;
  RealtimeChannel? _channel;

  List<NotificationModel> _notifications = [];
  int _unreadCount = 0;
  bool _isLoading = false;

  List<NotificationModel> get notifications => _notifications;
  int get unreadCount => _unreadCount;
  bool get isLoading => _isLoading;

  String? get _currentUserId => _supabase.auth.currentUser?.id;

  /// Start listening for notifications (call after login)
  void startListening() {
    if (_currentUserId == null) return;

    // Fetch existing notifications
    fetchNotifications();

    // Subscribe to new notifications via Realtime
    _channel = _supabase
        .channel('notifications:${_currentUserId!}')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'notifications',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'recipient_id',
            value: _currentUserId!,
          ),
          callback: (payload) {
            final newRecord = payload.newRecord;
            if (newRecord.isNotEmpty) {
              final notification = NotificationModel.fromJson(newRecord);
              _notifications.insert(0, notification);
              _unreadCount++;
              notifyListeners();
            }
          },
        )
        .subscribe();
  }

  /// Fetch all notifications for the current user
  Future<void> fetchNotifications() async {
    if (_currentUserId == null) return;

    _isLoading = true;
    notifyListeners();

    try {
      final response = await _supabase
          .from('notifications')
          .select()
          .eq('recipient_id', _currentUserId!)
          .order('created_at', ascending: false)
          .limit(50);

      _notifications = (response as List)
          .map((json) => NotificationModel.fromJson(json))
          .toList();

      _unreadCount = _notifications.where((n) => !n.isRead).length;
    } catch (e) {
      debugPrint('NotificationService: fetch error: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Mark a single notification as read
  Future<void> markAsRead(String notificationId) async {
    try {
      await _supabase
          .from('notifications')
          .update({'is_read': true})
          .eq('id', notificationId);

      final index = _notifications.indexWhere((n) => n.id == notificationId);
      if (index != -1 && !_notifications[index].isRead) {
        _notifications[index] = NotificationModel.fromJson({
          ..._notificationToMap(_notifications[index]),
          'is_read': true,
        });
        _unreadCount = (_unreadCount - 1).clamp(0, _unreadCount);
        notifyListeners();
      }
    } catch (e) {
      debugPrint('NotificationService: markAsRead error: $e');
    }
  }

  /// Mark all notifications as read
  Future<void> markAllAsRead() async {
    if (_currentUserId == null) return;

    try {
      await _supabase
          .from('notifications')
          .update({'is_read': true})
          .eq('recipient_id', _currentUserId!)
          .eq('is_read', false);

      for (var i = 0; i < _notifications.length; i++) {
        if (!_notifications[i].isRead) {
          _notifications[i] = NotificationModel.fromJson({
            ..._notificationToMap(_notifications[i]),
            'is_read': true,
          });
        }
      }
      _unreadCount = 0;
      notifyListeners();
    } catch (e) {
      debugPrint('NotificationService: markAllAsRead error: $e');
    }
  }

  Map<String, dynamic> _notificationToMap(NotificationModel n) => {
        'id': n.id,
        'recipient_id': n.recipientId,
        'sender_id': n.senderId,
        'type': n.type,
        'title': n.title,
        'body': n.body,
        'data': n.data,
        'is_read': n.isRead,
        'created_at': n.createdAt.toIso8601String(),
      };

  /// Stop listening (call on logout)
  void stopListening() {
    if (_channel != null) {
      _supabase.removeChannel(_channel!);
      _channel = null;
    }
    _notifications = [];
    _unreadCount = 0;
    notifyListeners();
  }

  @override
  void dispose() {
    stopListening();
    super.dispose();
  }
}
