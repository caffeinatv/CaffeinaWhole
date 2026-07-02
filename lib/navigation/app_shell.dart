import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../features/feed/feed_page.dart';
import '../features/explore/explore_page.dart';
import '../features/following/following_page.dart';
import '../features/messages/messages_page.dart';
import '../features/notifications/notifications_page.dart';
import '../features/account/account_page.dart';
import '../core/services/auth_service.dart';
import '../core/services/guest_session_service.dart';
import '../core/services/notification_service.dart';
import '../core/services/tag_service.dart';
import '../config/theme.dart';

/// Main app shell with bottom navigation and top tab bar for feed pages.
class AppShell extends StatefulWidget {
  final GuestSessionService sessionService;

  const AppShell({super.key, required this.sessionService});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with TickerProviderStateMixin {
  int _currentTab = 0; // 0=Home, 1=Messages, 2=Notifications, 3=Account
  late TabController _feedTabController;
  final TagService _tagService = TagService();
  bool _hasFollowedTags = false;

  @override
  void initState() {
    super.initState();
    _feedTabController = TabController(length: 3, vsync: this, initialIndex: 1);
    _checkFollowedTags();
    _initNotifications();
  }

  Future<void> _checkFollowedTags() async {
    final has = await _tagService.hasFollowedTags(
      sessionId: widget.sessionService.sessionId,
    );
    if (mounted) {
      setState(() => _hasFollowedTags = has);
    }
  }

  void _initNotifications() {
    final auth = context.read<AuthService>();
    if (auth.isLoggedIn) {
      context.read<NotificationService>().startListening();
    }
    auth.addListener(_onAuthChanged);
  }

  void _onAuthChanged() {
    final auth = context.read<AuthService>();
    final notifService = context.read<NotificationService>();
    if (auth.isLoggedIn) {
      notifService.startListening();
    } else {
      notifService.stopListening();
    }
  }

  @override
  void dispose() {
    context.read<AuthService>().removeListener(_onAuthChanged);
    _feedTabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: IndexedStack(
        index: _currentTab,
        children: [
          _buildHomePage(),
          const MessagesPage(),
          NotificationsPage(sessionService: widget.sessionService),
          AccountPage(
            sessionService: widget.sessionService,
            onSignedIn: () {
              // Migrate guest data to the new authenticated user
              final auth = context.read<AuthService>();
              auth.migrateGuestData(widget.sessionService.sessionId);
            },
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.black,
          border: Border(
            top: BorderSide(
              color: Colors.white.withOpacity(0.1),
              width: 0.5,
            ),
          ),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentTab,
          onTap: (index) {
            setState(() => _currentTab = index);
            if (index == 0) {
              _checkFollowedTags();
            }
          },
          backgroundColor: Colors.black,
          selectedItemColor: Colors.white,
          unselectedItemColor: AppTheme.textSecondary,
          type: BottomNavigationBarType.fixed,
          selectedFontSize: 11,
          unselectedFontSize: 11,
          elevation: 0,
          items: [
            const BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home),
              label: 'Home',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.mail_outline),
              activeIcon: Icon(Icons.mail),
              label: 'Messages',
            ),
            BottomNavigationBarItem(
              icon: Consumer<NotificationService>(
                builder: (context, service, child) {
                  return Badge(
                    isLabelVisible: service.unreadCount > 0,
                    label: Text('${service.unreadCount}'),
                    child: child,
                  );
                },
                child: const Icon(Icons.notifications_none),
              ),
              activeIcon: Consumer<NotificationService>(
                builder: (context, service, child) {
                  return Badge(
                    isLabelVisible: service.unreadCount > 0,
                    label: Text('${service.unreadCount}'),
                    child: child,
                  );
                },
                child: const Icon(Icons.notifications),
              ),
              label: 'Alerts',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              activeIcon: Icon(Icons.person),
              label: 'Account',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHomePage() {
    return Stack(
      children: [
        // Tab content
        TabBarView(
          controller: _feedTabController,
          physics: const BouncingScrollPhysics(),
          children: [
            // Following tab
            _hasFollowedTags
                ? FollowingPage(sessionService: widget.sessionService, isTabActive: _currentTab == 0)
                : const _EmptyFollowingPlaceholder(),
            // For You tab
            FeedPage(sessionService: widget.sessionService, isTabActive: _currentTab == 0),
            // Explore tab
            ExplorePage(sessionService: widget.sessionService),
          ],
        ),

        // Top tab bar overlay — pinned to top
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            bottom: false,
            child: Container(
              padding: const EdgeInsets.only(top: 8),
              child: TabBar(
                controller: _feedTabController,
                isScrollable: true,
                tabAlignment: TabAlignment.center,
                indicatorColor: Colors.white,
                indicatorWeight: 2.5,
                indicatorSize: TabBarIndicatorSize.label,
                labelColor: Colors.white,
                unselectedLabelColor: Colors.white60,
                labelStyle: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
                unselectedLabelStyle: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
                dividerColor: Colors.transparent,
                labelPadding: const EdgeInsets.symmetric(horizontal: 16),
                tabs: [
                  Tab(
                    child: Opacity(
                      opacity: _hasFollowedTags ? 1.0 : 0.5,
                      child: const Text('Following'),
                    ),
                  ),
                  const Tab(text: 'For You'),
                  const Tab(text: 'Explore'),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _EmptyFollowingPlaceholder extends StatelessWidget {
  const _EmptyFollowingPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 70,
              height: 70,
              decoration: BoxDecoration(
                color: AppTheme.surfaceColor,
                borderRadius: BorderRadius.circular(35),
              ),
              child: const Icon(
                Icons.tag,
                color: AppTheme.primaryColor,
                size: 35,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Follow topics you love',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Tap the + on any video to follow its topics',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.grey[500],
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
