import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/conversation_model.dart';
import '../models/dm_model.dart';

class MessagingService {
  final _supabase = Supabase.instance.client;

  String get _currentUserId => _supabase.auth.currentUser!.id;

  /// Get all conversations for the current user, with the other user's profile
  Future<List<ConversationModel>> getConversations() async {
    try {
      final response = await _supabase
          .from('conversations')
          .select()
          .or('user_one.eq.$_currentUserId,user_two.eq.$_currentUserId')
          .order('last_message_at', ascending: false);

      final conversations = <ConversationModel>[];

      for (final json in response as List) {
        final isUserOne = json['user_one'] == _currentUserId;
        final otherUserId = isUserOne ? json['user_two'] : json['user_one'];

        // Fetch profile for the other user
        String otherName = 'User';
        try {
          final profile = await _supabase
              .from('profiles')
              .select('display_name')
              .eq('id', otherUserId)
              .maybeSingle();
          if (profile != null) {
            otherName = profile['display_name'] as String? ?? 'User';
          }
        } catch (_) {}

        conversations.add(ConversationModel(
          id: json['id'] as String,
          otherUserId: otherUserId as String,
          otherUserName: otherName,
          lastMessageText: json['last_message_text'] as String?,
          lastMessageAt: json['last_message_at'] != null
              ? DateTime.parse(json['last_message_at'] as String)
              : null,
          createdAt: DateTime.parse(json['created_at'] as String),
        ));
      }

      return conversations;
    } catch (e) {
      debugPrint('MessagingService: getConversations error: $e');
      return [];
    }
  }

  /// Get or create a conversation with another user
  Future<String?> getOrCreateConversation(String otherUserId) async {
    // Ensure user_one is the smaller UUID
    final userOne = _currentUserId.compareTo(otherUserId) < 0
        ? _currentUserId
        : otherUserId;
    final userTwo = _currentUserId.compareTo(otherUserId) < 0
        ? otherUserId
        : _currentUserId;

    try {
      // Try to find existing
      final existing = await _supabase
          .from('conversations')
          .select('id')
          .eq('user_one', userOne)
          .eq('user_two', userTwo)
          .maybeSingle();

      if (existing != null) return existing['id'] as String;

      // Create new
      final created = await _supabase
          .from('conversations')
          .insert({
            'user_one': userOne,
            'user_two': userTwo,
          })
          .select('id')
          .single();

      return created['id'] as String;
    } catch (e) {
      debugPrint('MessagingService: getOrCreateConversation error: $e');
      return null;
    }
  }

  /// Get messages for a conversation
  Future<List<DmModel>> getMessages(String conversationId) async {
    try {
      final response = await _supabase
          .from('direct_messages')
          .select()
          .eq('conversation_id', conversationId)
          .order('created_at', ascending: true)
          .limit(100);

      return (response as List)
          .map((json) => DmModel.fromJson(json, _currentUserId))
          .toList();
    } catch (e) {
      debugPrint('MessagingService: getMessages error: $e');
      return [];
    }
  }

  /// Send a message
  Future<DmModel?> sendMessage(String conversationId, String content) async {
    try {
      final response = await _supabase
          .from('direct_messages')
          .insert({
            'conversation_id': conversationId,
            'sender_id': _currentUserId,
            'content': content,
          })
          .select()
          .single();

      // Update conversation's last message
      await _supabase
          .from('conversations')
          .update({
            'last_message_text': content,
            'last_message_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', conversationId);

      return DmModel.fromJson(response, _currentUserId);
    } catch (e) {
      debugPrint('MessagingService: sendMessage error: $e');
      return null;
    }
  }

  /// Subscribe to new messages in a conversation via Realtime
  RealtimeChannel subscribeToMessages(
    String conversationId,
    void Function(DmModel message) onMessage,
  ) {
    final channel = _supabase
        .channel('dm:$conversationId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'direct_messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'conversation_id',
            value: conversationId,
          ),
          callback: (payload) {
            final newRecord = payload.newRecord;
            if (newRecord.isNotEmpty) {
              onMessage(DmModel.fromJson(newRecord, _currentUserId));
            }
          },
        )
        .subscribe();

    return channel;
  }

  /// Subscribe to updates on conversations list (e.g. when last message changes)
  RealtimeChannel subscribeToConversations(void Function() onUpdate) {
    final channel = _supabase
        .channel('conversations_list')
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'conversations',
          callback: (payload) {
            onUpdate();
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'conversations',
          callback: (payload) {
            onUpdate();
          },
        )
        .subscribe();

    return channel;
  }

  /// Search users by name for starting a new DM
  Future<List<Map<String, String>>> searchUsers(String query) async {
    if (query.trim().isEmpty) return [];

    try {
      final response = await _supabase
          .from('profiles')
          .select('id, display_name')
          .ilike('display_name', '%$query%')
          .neq('id', _currentUserId)
          .limit(20);

      return (response as List).map((row) {
        return {
          'id': row['id'] as String,
          'display_name': row['display_name'] as String? ?? 'User',
        };
      }).toList();
    } catch (e) {
      debugPrint('MessagingService: searchUsers error: $e');
      return [];
    }
  }

  /// Unsubscribe from a channel
  void unsubscribe(RealtimeChannel channel) {
    _supabase.removeChannel(channel);
  }
}
