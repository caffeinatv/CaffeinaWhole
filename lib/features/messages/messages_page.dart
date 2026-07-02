import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:timeago/timeago.dart' as timeago;
import '../../core/services/auth_service.dart';
import '../../core/services/messaging_service.dart';
import '../../core/models/conversation_model.dart';
import '../../config/theme.dart';
import 'chat_screen.dart';
import 'new_dm_sheet.dart';

/// Messages page — shows conversations list for logged-in users.
class MessagesPage extends StatefulWidget {
  const MessagesPage({super.key});

  @override
  State<MessagesPage> createState() => _MessagesPageState();
}

class _MessagesPageState extends State<MessagesPage> {
  final MessagingService _messagingService = MessagingService();
  List<ConversationModel> _conversations = [];
  bool _isLoading = true;
  RealtimeChannel? _conversationsChannel;

  @override
  void initState() {
    super.initState();
    _loadConversations();
    _subscribeToConversations();
  }

  @override
  void dispose() {
    if (_conversationsChannel != null) {
      _messagingService.unsubscribe(_conversationsChannel!);
    }
    super.dispose();
  }

  Future<void> _loadConversations() async {
    final auth = context.read<AuthService>();
    if (!auth.isLoggedIn) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }

    final conversations = await _messagingService.getConversations();
    if (mounted) {
      setState(() {
        _conversations = conversations;
        _isLoading = false;
      });
    }
  }

  void _subscribeToConversations() {
    final auth = context.read<AuthService>();
    if (!auth.isLoggedIn) return;

    _conversationsChannel = _messagingService.subscribeToConversations(() {
      _loadConversations();
    });
  }

  void _openNewDm() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => NewDmSheet(
        messagingService: _messagingService,
        onConversationCreated: (conversationId, userName) {
          Navigator.pop(context);
          _openChat(conversationId, userName);
        },
      ),
    );
  }

  void _openChat(String conversationId, String userName) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatScreen(
          conversationId: conversationId,
          otherUserName: userName,
          messagingService: _messagingService,
        ),
      ),
    ).then((_) => _loadConversations());
  }

  String _getInitials(String name) {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.isNotEmpty ? name[0].toUpperCase() : '?';
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: const Text(
          'Messages',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 24),
        ),
        centerTitle: false,
      ),
      floatingActionButton: auth.isLoggedIn
          ? FloatingActionButton(
              backgroundColor: AppTheme.primaryColor,
              onPressed: _openNewDm,
              child: const Icon(Icons.edit, color: Colors.white),
            )
          : null,
      body: !auth.isLoggedIn
          ? _buildSignInPrompt()
          : _isLoading
              ? const Center(
                  child: CircularProgressIndicator(color: AppTheme.primaryColor),
                )
              : _conversations.isEmpty
                  ? _buildEmptyState()
                  : RefreshIndicator(
                      color: AppTheme.primaryColor,
                      onRefresh: _loadConversations,
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        itemCount: _conversations.length,
                        separatorBuilder: (_, __) => const Divider(
                          color: AppTheme.dividerColor,
                          height: 1,
                          indent: 76,
                        ),
                        itemBuilder: (context, index) {
                          final convo = _conversations[index];
                          return _buildConversationTile(convo);
                        },
                      ),
                    ),
    );
  }

  Widget _buildConversationTile(ConversationModel convo) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: CircleAvatar(
        radius: 26,
        backgroundColor: AppTheme.primaryColor.withOpacity(0.15),
        child: Text(
          _getInitials(convo.otherUserName),
          style: const TextStyle(
            color: AppTheme.primaryColor,
            fontWeight: FontWeight.w700,
            fontSize: 16,
          ),
        ),
      ),
      title: Text(
        convo.otherUserName,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
          fontSize: 16,
        ),
      ),
      subtitle: convo.lastMessageText != null
          ? Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                convo.lastMessageText!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.grey[400],
                  fontSize: 14,
                ),
              ),
            )
          : null,
      trailing: convo.lastMessageAt != null
          ? Text(
              timeago.format(convo.lastMessageAt!),
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 12,
              ),
            )
          : null,
      onTap: () => _openChat(convo.id, convo.otherUserName),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: AppTheme.surfaceColor,
              borderRadius: BorderRadius.circular(40),
            ),
            child: const Icon(
              Icons.chat_bubble_outline,
              color: AppTheme.textSecondary,
              size: 40,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'No conversations yet',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Tap + to start a new message',
            style: TextStyle(
              color: Colors.grey[500],
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSignInPrompt() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: AppTheme.surfaceColor,
              borderRadius: BorderRadius.circular(40),
            ),
            child: const Icon(
              Icons.lock_outline,
              color: AppTheme.textSecondary,
              size: 40,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Sign in to message',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Sign in from the Account tab to send messages',
            style: TextStyle(
              color: Colors.grey[500],
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}
