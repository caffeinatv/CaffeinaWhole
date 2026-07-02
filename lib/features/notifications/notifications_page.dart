import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:timeago/timeago.dart' as timeago;
import '../../config/theme.dart';
import '../../core/models/notification_model.dart';
import '../../core/services/notification_service.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/guest_session_service.dart';
import '../../core/services/video_service.dart';
import '../../core/services/messaging_service.dart';
import '../feed/widgets/video_card.dart';
import '../messages/chat_screen.dart';

/// Notifications page — shows comment and DM notifications.
class NotificationsPage extends StatefulWidget {
  final GuestSessionService sessionService;

  const NotificationsPage({super.key, required this.sessionService});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  @override
  void initState() {
    super.initState();
    // Refresh notifications when page opens
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<NotificationService>().fetchNotifications();
    });
  }

  void _onNotificationTap(NotificationModel notification) {
    // Mark as read
    context.read<NotificationService>().markAsRead(notification.id);

    if (notification.type == 'comment' && notification.videoId != null) {
      _openVideoWithComments(notification.videoId!);
    } else if (notification.type == 'dm' && notification.conversationId != null) {
      _openConversation(notification);
    }
  }

  Future<void> _openVideoWithComments(String videoId) async {
    final videoService = VideoService();
    try {
      // Fetch the specific video
      final response = await videoService.getVideoById(videoId: videoId);
      if (response != null && mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => Scaffold(
              backgroundColor: Colors.black,
              extendBodyBehindAppBar: true,
              appBar: AppBar(
                backgroundColor: Colors.transparent,
                elevation: 0,
                leading: IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
                ),
              ),
              body: VideoCard(
                video: response,
                isActive: true,
                sessionService: widget.sessionService,
              ),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not load video')),
        );
      }
    }
  }

  void _openConversation(NotificationModel notification) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatScreen(
          conversationId: notification.conversationId!,
          otherUserName: notification.body.split(':').first,
          messagingService: MessagingService(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();

    if (!auth.isLoggedIn) {
      return Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          title: const Text('Notifications', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 24)),
          centerTitle: false,
        ),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.notifications_off_outlined, color: Colors.grey[600], size: 64),
              const SizedBox(height: 16),
              Text('Sign in to see notifications', style: TextStyle(color: Colors.grey[400], fontSize: 16)),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: const Text('Notifications', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 24)),
        centerTitle: false,
        actions: [
          Consumer<NotificationService>(
            builder: (context, service, _) {
              if (service.unreadCount > 0) {
                return TextButton(
                  onPressed: () => service.markAllAsRead(),
                  child: const Text('Mark all read', style: TextStyle(color: AppTheme.primaryColor, fontSize: 13)),
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ],
      ),
      body: Consumer<NotificationService>(
        builder: (context, service, _) {
          if (service.isLoading && service.notifications.isEmpty) {
            return const Center(
              child: CircularProgressIndicator(color: AppTheme.primaryColor),
            );
          }

          if (service.notifications.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.notifications_none, color: Colors.grey[600], size: 64),
                  const SizedBox(height: 16),
                  Text('No notifications yet', style: TextStyle(color: Colors.grey[400], fontSize: 16, fontWeight: FontWeight.w500)),
                  const SizedBox(height: 4),
                  Text('Activity will show up here', style: TextStyle(color: Colors.grey[600], fontSize: 13)),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () => service.fetchNotifications(),
            color: AppTheme.primaryColor,
            backgroundColor: AppTheme.surfaceColor,
            child: ListView.builder(
              itemCount: service.notifications.length,
              itemBuilder: (context, index) {
                return _buildNotificationTile(service.notifications[index]);
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildNotificationTile(NotificationModel notification) {
    final isComment = notification.type == 'comment';

    return GestureDetector(
      onTap: () => _onNotificationTap(notification),
      child: Container(
        color: notification.isRead ? Colors.transparent : AppTheme.surfaceColor.withOpacity(0.5),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Icon
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: isComment
                    ? const Color(0xFFCC2233).withOpacity(0.15)
                    : Colors.blue.withOpacity(0.15),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Icon(
                isComment ? Icons.chat_bubble : Icons.mail,
                color: isComment ? const Color(0xFFCC2233) : Colors.blue,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            // Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    notification.title,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: notification.isRead ? FontWeight.w400 : FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    notification.body,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.grey[400], fontSize: 13, height: 1.3),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    timeago.format(notification.createdAt),
                    style: TextStyle(color: Colors.grey[600], fontSize: 11),
                  ),
                ],
              ),
            ),
            // Unread dot
            if (!notification.isRead)
              Container(
                width: 8,
                height: 8,
                margin: const EdgeInsets.only(top: 6, left: 8),
                decoration: const BoxDecoration(
                  color: Color(0xFFCC2233),
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
