import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final List<Map<String, dynamic>> notifications = [
    {
      'title': 'Request Approved',
      'message':
      'Your request for The Alchemist has been approved. You can now collect your book.',
      'time': '2 hours ago',
      'date': 'Today',
      'icon': Icons.check_circle_outline,
      'color': Color(0xFF347A50),
      'unread': true,
    },
    {
      'title': 'Return Reminder',
      'message':
      'Clean Code is due for return soon. Please check your borrowing details.',
      'time': 'Yesterday',
      'date': 'Yesterday',
      'icon': Icons.access_time,
      'color': Color(0xFFB17A27),
      'unread': true,
    },
    {
      'title': 'Request Declined',
      'message':
      'Your request for Educated could not be approved at this time.',
      'time': '2 days ago',
      'date': 'Earlier',
      'icon': Icons.info_outline,
      'color': Color(0xFFC45151),
      'unread': false,
    },
    {
      'title': 'Welcome to Quill!',
      'message':
      'Welcome to Quill Library. Explore our collection and discover your next great read.',
      'time': '3 days ago',
      'date': 'Earlier',
      'icon': Icons.auto_stories_outlined,
      'color': Color(0xFF4F8F6F),
      'unread': false,
    },
  ];

  int get unreadCount =>
      notifications.where((notification) => notification['unread']).length;

  void markAllAsRead() {
    setState(() {
      for (final notification in notifications) {
        notification['unread'] = false;
      }
    });
  }

  void markAsRead(int index) {
    setState(() {
      notifications[index]['unread'] = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final groupedNotifications = <String, List<int>>{};

    for (int i = 0; i < notifications.length; i++) {
      final date = notifications[i]['date'] as String;
      groupedNotifications.putIfAbsent(date, () => []).add(i);
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            _buildNotificationSummary(),
            Expanded(
              child: notifications.isEmpty
                  ? _buildEmptyState()
                  : ListView(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 25),
                children: groupedNotifications.entries.map((entry) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(
                          top: 15,
                          bottom: 10,
                        ),
                        child: Text(
                          entry.key,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      ...entry.value.map((index) {
                        return _buildNotificationCard(index);
                      }),
                    ],
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 18),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Notifications',
                  style: TextStyle(
                    fontSize: 27,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Stay updated with your library activity.',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.text.withValues(alpha: 0.65),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Mark all as read',
            onPressed: unreadCount == 0 ? null : markAllAsRead,
            icon: Icon(
              Icons.done_all,
              color: unreadCount == 0
                  ? AppColors.text.withValues(alpha: 0.3)
                  : AppColors.primary,
              size: 25,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationSummary() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.notifications_active_outlined,
            color: Color(0xFFE8D6A8),
            size: 27,
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Your updates',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  unreadCount == 0
                      ? 'You are all caught up!'
                      : 'You have $unreadCount unread notifications.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.75),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '$unreadCount',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationCard(int index) {
    final notification = notifications[index];
    final isUnread = notification['unread'] as bool;
    final color = notification['color'] as Color;

    return GestureDetector(
      onTap: () => markAsRead(index),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: isUnread
              ? const Color(0xFFFFFCF6)
              : const Color(0xFFF8EEDB),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: isUnread
                ? AppColors.secondary.withValues(alpha: 0.2)
                : AppColors.primary.withValues(alpha: 0.06),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 43,
              height: 43,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(
                notification['icon'] as IconData,
                color: color,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          notification['title'] as String,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      if (isUnread)
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: Color(0xFF4F8F6F),
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    notification['message'] as String,
                    style: TextStyle(
                      fontSize: 11,
                      height: 1.5,
                      color: AppColors.text.withValues(alpha: 0.75),
                    ),
                  ),
                  const SizedBox(height: 9),
                  Text(
                    notification['time'] as String,
                    style: TextStyle(
                      fontSize: 10,
                      color: AppColors.text.withValues(alpha: 0.5),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.notifications_none,
            size: 65,
            color: AppColors.secondary.withValues(alpha: 0.6),
          ),
          const SizedBox(height: 16),
          Text(
            'No Notifications Yet',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Library updates will appear here.',
            style: TextStyle(
              fontSize: 13,
              color: AppColors.text.withValues(alpha: 0.65),
            ),
          ),
        ],
      ),
    );
  }
}
