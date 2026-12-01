
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';

import '../../core/constants/app_colors.dart';
import 'members_screen.dart';
import 'book_collection.dart';
import 'add_book.dart';
import 'borrowing_requests.dart';
import 'returns_screen.dart';
import 'overdue_books.dart';
import 'admin_profile.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int _selectedIndex = 0;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final List<Color> _categoryColors = const [
    Color(0xFF285C42),
    Color(0xFF7D9B70),
    Color(0xFFC5A46D),
    Color(0xFFB5C9A8),
    Color(0xFF537B9D),
    Color(0xFF8A6A9E),
    Color(0xFFC47C62),
  ];

  DateTime _toDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return DateTime.now();
  }

  String _formatDate(dynamic value) {
    if (value == null) return 'Recently';

    final date = _toDate(value);
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));

    if (parts.isEmpty || parts.first.isEmpty) return 'M';

    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }

    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: IndexedStack(
          index: _selectedIndex,
          children: [
            _buildDashboardContent(context),
            const BookCollection(),
            const BorrowingRequests(),
            const AdminProfile(),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNavigation(),
    );
  }

  // DASHBOARD CONTENT

  Widget _buildDashboardContent(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(context),
          const SizedBox(height: 25),

          _buildWelcomeCard(),
          const SizedBox(height: 25),

          _buildSectionHeader(context, 'Library Overview', 'Overview'),
          const SizedBox(height: 14),

          _buildLiveStatistics(),
          const SizedBox(height: 25),

          _buildBorrowingChart(),
          const SizedBox(height: 28),

          _buildCategoryChart(),
          const SizedBox(height: 28),

          _buildSectionHeader(context, 'Recent Requests', 'View all'),
          const SizedBox(height: 12),

          _buildRecentRequests(),
          const SizedBox(height: 28),

          _buildRecentActivity(),
          const SizedBox(height: 28),

          _buildQuickActions(context),
          const SizedBox(height: 25),

          _buildActivityCard(),
        ],
      ),
    );
  }

  // HEADER

  Widget _buildHeader(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'QUILL',
                style: TextStyle(
                  fontSize: 13,
                  letterSpacing: 3,
                  fontWeight: FontWeight.bold,
                  color: AppColors.secondary,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'Admin Dashboard',
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            color: const Color(0xFFFFFCF6),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(
            Icons.notifications_none,
            color: AppColors.primary,
            size: 23,
          ),
        ),
        const SizedBox(width: 10),
        GestureDetector(
          onTap: () {
            setState(() {
              _selectedIndex = 3;
            });
          },
          child: Container(
            width: 43,
            height: 43,
            decoration: BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.admin_panel_settings_outlined,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }

  // WELCOME CARD

  Widget _buildWelcomeCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(21),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -8,
            bottom: -18,
            child: Icon(
              Icons.local_florist_outlined,
              size: 105,
              color: Colors.white.withValues(alpha: 0.07),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Good day, Administrator',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                'Here is what is happening in your library today.',
                style: TextStyle(
                  fontSize: 12,
                  height: 1.5,
                  color: Colors.white.withValues(alpha: 0.75),
                ),
              ),
              const SizedBox(height: 17),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'LIBRARY MANAGEMENT',
                  style: TextStyle(
                    color: Color(0xFFE8D6A8),
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // SECTION HEADER

  Widget _buildSectionHeader(
      BuildContext context,
      String title,
      String action,
      ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppColors.primary,
          ),
        ),
        if (title == 'Recent Requests')
          TextButton(
            onPressed: () {
              setState(() {
                _selectedIndex = 2;
              });
            },
            child: Text(
              action,
              style: TextStyle(
                color: AppColors.secondary,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }

  // LIVE STATISTICS

  Widget _buildLiveStatistics() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _firestore.collection('books').snapshots(),
      builder: (context, booksSnapshot) {
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _firestore.collection('users').snapshots(),
          builder: (context, usersSnapshot) {
            return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _firestore.collection('borrowRequests').snapshots(),
              builder: (context, requestsSnapshot) {
                if (booksSnapshot.hasError ||
                    usersSnapshot.hasError ||
                    requestsSnapshot.hasError) {
                  return _errorMessage('Unable to load library statistics.');
                }

                if (!booksSnapshot.hasData ||
                    !usersSnapshot.hasData ||
                    !requestsSnapshot.hasData) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: CircularProgressIndicator(),
                    ),
                  );
                }

                final books = booksSnapshot.data!.docs;
                final members = usersSnapshot.data!.docs.where(
                      (doc) => doc.data()['role'] != 'admin',
                ).toList();

                final pendingRequests =
                    requestsSnapshot.data!.docs.where(
                          (doc) =>
                      doc.data()['status']?.toString().toLowerCase() ==
                          'pending',
                    ).length;

                final totalCopies = books.fold<int>(
                  0,
                      (sum, doc) =>
                  sum + ((doc.data()['totalCopies'] as num?)?.toInt() ?? 0),
                );

                return GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.65,
                  children: [
                    _statCard(
                      'Book Titles',
                      books.length.toString(),
                      Icons.menu_book_outlined,
                      const Color(0xFF347A50),
                    ),
                    _statCard(
                      'Total Copies',
                      totalCopies.toString(),
                      Icons.library_books_outlined,
                      const Color(0xFF537B9D),
                    ),
                    _statCard(
                      'Members',
                      members.length.toString(),
                      Icons.people_outline,
                      const Color(0xFF8A6A9E),
                    ),
                    _statCard(
                      'Pending Requests',
                      pendingRequests.toString(),
                      Icons.assignment_outlined,
                      const Color(0xFFB17A27),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _statCard(
      String title,
      String value,
      IconData icon,
      Color color,
      ) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFCF6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: color.withValues(alpha: 0.15),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: color, size: 23),
          Text(
            value,
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
            ),
          ),
          Text(
            title,
            style: TextStyle(
              fontSize: 11,
              color: AppColors.text.withValues(alpha: 0.65),
            ),
          ),
        ],
      ),
    );
  }

  // BORROWING ANALYTICS

  Widget _buildBorrowingChart() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _firestore.collection('borrowedBooks').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _errorMessage('Unable to load borrowing activity.');
        }

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final now = DateTime.now();
        final months = List.generate(6, (index) {
          return DateTime(now.year, now.month - 5 + index, 1);
        });

        final values = List<int>.filled(6, 0);

        for (final doc in snapshot.data!.docs) {
          final data = doc.data();
          final borrowedAt = data['borrowedAt'];

          if (borrowedAt == null) continue;

          final date = _toDate(borrowedAt);

          for (int i = 0; i < months.length; i++) {
            if (date.year == months[i].year &&
                date.month == months[i].month) {
              values[i]++;
              break;
            }
          }
        }

        final maxValue = values.fold<int>(
          0,
              (previous, current) =>
          current > previous ? current : previous,
        );

        final chartMax = maxValue == 0
            ? 10.0
            : ((maxValue / 10).ceil() * 10).toDouble();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle('Borrowing Activity'),
            const SizedBox(height: 6),
            _subtitle('Monthly borrowing statistics'),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(12, 20, 20, 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: SizedBox(
                height: 230,
                child: BarChart(
                  BarChartData(
                    maxY: chartMax,
                    minY: 0,
                    alignment: BarChartAlignment.spaceAround,
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      horizontalInterval: chartMax / 5,
                      getDrawingHorizontalLine: (value) {
                        return FlLine(
                          color: Colors.grey.withValues(alpha: 0.15),
                          strokeWidth: 1,
                        );
                      },
                    ),
                    borderData: FlBorderData(show: false),
                    barTouchData: BarTouchData(
                      enabled: true,
                      touchTooltipData: BarTouchTooltipData(
                        getTooltipItem: (
                            group,
                            groupIndex,
                            rod,
                            rodIndex,
                            ) {
                          return BarTooltipItem(
                            '${rod.toY.toInt()} borrowings',
                            const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          );
                        },
                      ),
                    ),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 32,
                          interval: chartMax / 5,
                          getTitlesWidget: (value, meta) {
                            return Text(
                              value.toInt().toString(),
                              style: TextStyle(
                                color: AppColors.text.withValues(alpha: 0.6),
                                fontSize: 10,
                              ),
                            );
                          },
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 30,
                          getTitlesWidget: (value, meta) {
                            final index = value.toInt();

                            if (index < 0 || index >= months.length) {
                              return const SizedBox.shrink();
                            }

                            const monthNames = [
                              'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
                              'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
                            ];

                            return Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                monthNames[months[index].month - 1],
                                style: TextStyle(
                                  color: AppColors.text.withValues(alpha: 0.65),
                                  fontSize: 11,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    barGroups: List.generate(
                      values.length,
                          (index) {
                        return BarChartGroupData(
                          x: index,
                          barRods: [
                            BarChartRodData(
                              toY: values[index].toDouble(),
                              width: 19,
                              color: AppColors.primary,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(6),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  // CATEGORY DISTRIBUTION

  Widget _buildCategoryChart() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _firestore.collection('books').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _errorMessage('Unable to load book categories.');
        }

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final Map<String, int> categoryCounts = {};

        for (final doc in snapshot.data!.docs) {
          final data = doc.data();
          final category =
          data['category']?.toString().trim().isNotEmpty == true
              ? data['category'].toString().trim()
              : 'Uncategorized';

          categoryCounts[category] =
              (categoryCounts[category] ?? 0) + 1;
        }

        final total = categoryCounts.values.fold<int>(
          0,
              (sum, value) => sum + value,
        );

        final categories = categoryCounts.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle('Books by Category'),
            const SizedBox(height: 6),
            _subtitle('Distribution of books across categories'),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: total == 0
                  ? _emptyMessage('No books have been added yet.')
                  : Column(
                children: [
                  SizedBox(
                    height: 190,
                    child: PieChart(
                      PieChartData(
                        sectionsSpace: 3,
                        centerSpaceRadius: 35,
                        sections: List.generate(
                          categories.length,
                              (index) {
                            final category = categories[index];
                            final percentage =
                                category.value / total * 100;

                            return PieChartSectionData(
                              value: category.value.toDouble(),
                              color: _categoryColors[
                              index % _categoryColors.length],
                              radius: 48,
                              title: '${percentage.round()}%',
                              titleStyle: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  ...List.generate(categories.length, (index) {
                    final category = categories[index];
                    final percentage =
                        category.value / total * 100;
                    final color = _categoryColors[
                    index % _categoryColors.length];

                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      child: Row(
                        children: [
                          Container(
                            height: 12,
                            width: 12,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              category.key,
                              style: TextStyle(
                                color: AppColors.text,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          Text(
                            '${percentage.round()}%',
                            style: TextStyle(
                              color: AppColors.text,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  // RECENT REQUESTS

  Widget _buildRecentRequests() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _firestore.collection('borrowRequests').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _errorMessage('Unable to load recent requests.');
        }

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final requests = snapshot.data!.docs.toList()
          ..sort((a, b) {
            final aDate = a.data()['createdAt'];
            final bDate = b.data()['createdAt'];

            if (aDate == null) return 1;
            if (bDate == null) return -1;

            return _toDate(bDate).compareTo(_toDate(aDate));
          });

        final recent = requests.take(3).toList();

        if (recent.isEmpty) {
          return _emptyMessage('No borrowing requests yet.');
        }

        return Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: const Color(0xFFFFFCF6),
            borderRadius: BorderRadius.circular(17),
          ),
          child: Column(
            children: recent.map((doc) {
              final request = doc.data();
              final name =
                  request['memberName']?.toString() ?? 'Library Member';
              final book =
                  request['bookTitle']?.toString() ?? 'Unknown Book';
              final status =
                  request['status']?.toString() ?? 'Pending';
              final isPending = status.toLowerCase() == 'pending';

              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 9),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 21,
                      backgroundColor: AppColors.background,
                      child: Text(
                        _initials(name),
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: TextStyle(
                              color: AppColors.primary,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            book,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppColors.text.withValues(alpha: 0.6),
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: isPending
                                ? const Color(0xFFFFF0D5)
                                : const Color(0xFFE2F0E4),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            status,
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color: isPending
                                  ? const Color(0xFFB17A27)
                                  : const Color(0xFF347A50),
                            ),
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          _formatDate(request['createdAt']),
                          style: TextStyle(
                            fontSize: 9,
                            color: AppColors.text.withValues(alpha: 0.5),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        );
      },
    );
  }

  // RECENT ACTIVITY

  Widget _buildRecentActivity() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _firestore.collection('borrowedBooks').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _errorMessage('Unable to load recent activity.');
        }

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final records = snapshot.data!.docs.toList()
          ..sort((a, b) {
            final aDate = a.data()['borrowedAt'];
            final bDate = b.data()['borrowedAt'];

            if (aDate == null) return 1;
            if (bDate == null) return -1;

            return _toDate(bDate).compareTo(_toDate(aDate));
          });

        final recent = records.take(4).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle('Recent Borrowing Activity'),
            const SizedBox(height: 14),
            if (recent.isEmpty)
              _emptyMessage('No borrowing activity yet.')
            else
              ...recent.map((doc) {
                final data = doc.data();
                final isReturned =
                    data['status']?.toString().toLowerCase() == 'returned';

                final bookTitle =
                    data['bookTitle']?.toString() ?? 'A book';
                final memberName =
                    data['memberName']?.toString() ?? 'A member';

                return _activityItem(
                  isReturned
                      ? Icons.assignment_turned_in_outlined
                      : Icons.bookmark_added_outlined,
                  isReturned ? 'Book returned' : 'Book borrowed',
                  isReturned
                      ? '$memberName returned $bookTitle.'
                      : '$memberName borrowed $bookTitle.',
                  _formatDate(
                    isReturned
                        ? data['returnedAt']
                        : data['borrowedAt'],
                  ),
                  isReturned ? Colors.orange : Colors.green,
                );
              }),
          ],
        );
      },
    );
  }

  Widget _activityItem(
      IconData icon,
      String title,
      String description,
      String date,
      Color color,
      ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 40,
            width: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: TextStyle(
                    color: AppColors.text.withValues(alpha: 0.65),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  date,
                  style: TextStyle(
                    color: AppColors.text.withValues(alpha: 0.45),
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // QUICK ACTIONS

  Widget _buildQuickActions(BuildContext context) {
    final actions = [
      {
        'title': 'Add Book',
        'icon': Icons.add_box_outlined,
        'color': const Color(0xFF347A50),
        'screen': const AddBook(),
      },
      {
        'title': 'Manage Books',
        'icon': Icons.library_books_outlined,
        'color': const Color(0xFF537B9D),
        'screen': const BookCollection(),
      },
      {
        'title': 'Requests',
        'icon': Icons.assignment_outlined,
        'color': const Color(0xFFB17A27),
        'screen': const BorrowingRequests(),
      },
      {
        'title': 'Members',
        'icon': Icons.people_outline,
        'color': const Color(0xFF8A6A9E),
        'screen': const MembersScreen(),
      },
      {
        'title': 'Returns',
        'icon': Icons.assignment_return_outlined,
        'color': const Color(0xFF347A50),
        'screen': const ReturnsScreen(),
      },
      {
        'title': 'Overdue Books',
        'icon': Icons.event_busy_outlined,
        'color': const Color(0xFFC45151),
        'screen': const OverdueBooks(),
      },
      {
        'title': 'Admin Profile',
        'icon': Icons.admin_panel_settings_outlined,
        'color': const Color(0xFF8A6A9E),
        'screen': const AdminProfile(),
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Quick Actions'),
        const SizedBox(height: 13),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 2.7,
          children: actions.map((action) {
            return InkWell(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => action['screen'] as Widget,
                  ),
                );
              },
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFCF6),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Icon(
                      action['icon'] as IconData,
                      color: action['color'] as Color,
                      size: 25,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        action['title'] as String,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.arrow_forward_ios,
                      size: 12,
                      color: AppColors.text.withValues(alpha: 0.4),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  // BOTTOM INFORMATION CARD

  Widget _buildActivityCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: const Color(0xFFE8EEDC),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(
            Icons.insights_outlined,
            color: AppColors.primary,
            size: 28,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Library Activity',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Keep your collection organized and stay on top of borrowing requests.',
                  style: TextStyle(
                    color: AppColors.text.withValues(alpha: 0.7),
                    fontSize: 10,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // BOTTOM NAVIGATION

  Widget _buildBottomNavigation() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        selectedItemColor: AppColors.primary,
        unselectedItemColor:
        AppColors.secondary.withValues(alpha: 0.65),
        selectedLabelStyle: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelStyle: const TextStyle(fontSize: 10),
        elevation: 0,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_outlined),
            activeIcon: Icon(Icons.dashboard_rounded),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.menu_book_outlined),
            activeIcon: Icon(Icons.menu_book_rounded),
            label: 'Books',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.assignment_outlined),
            activeIcon: Icon(Icons.assignment_rounded),
            label: 'Requests',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline_rounded),
            activeIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  // REUSABLE HELPERS

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: TextStyle(
        color: AppColors.primary,
        fontSize: 17,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _subtitle(String text) {
    return Text(
      text,
      style: TextStyle(
        color: AppColors.text.withValues(alpha: 0.6),
        fontSize: 13,
      ),
    );
  }

  Widget _emptyMessage(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFCF6),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Center(
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.text.withValues(alpha: 0.6),
            fontSize: 12,
          ),
        ),
      ),
    );
  }

  Widget _errorMessage(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFCF6),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Text(
        message,
        style: const TextStyle(
          color: Colors.redAccent,
          fontSize: 12,
        ),
      ),
    );
  }
}
