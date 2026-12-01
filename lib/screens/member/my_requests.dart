
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/constants/app_colors.dart';

class MyRequests extends StatefulWidget {
  const MyRequests({super.key});

  @override
  State<MyRequests> createState() => _MyRequestsState();
}

class _MyRequestsState extends State<MyRequests> {
  String selectedFilter = 'All';

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Color statusColor(String status) {
    switch (status) {
      case 'Approved':
        return const Color(0xFF347A50);
      case 'Declined':
        return const Color(0xFFC45151);
      default:
        return const Color(0xFFB17A27);
    }
  }

  Color statusBackground(String status) {
    switch (status) {
      case 'Approved':
        return const Color(0xFFE2F0E4);
      case 'Declined':
        return const Color(0xFFF8E5E2);
      default:
        return const Color(0xFFFFF0D5);
    }
  }

  String _formatDate(dynamic timestamp) {
    if (timestamp == null) return 'Just now';

    DateTime? date;

    if (timestamp is Timestamp) {
      date = timestamp.toDate();
    } else if (timestamp is DateTime) {
      date = timestamp;
    }

    if (date == null) return 'Recently';

    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  Color _getBookColor(String category) {
    switch (category.toLowerCase()) {
      case 'fiction':
        return const Color(0xFFF1DFC0);
      case 'science':
        return const Color(0xFFDCE4EF);
      case 'technology':
        return const Color(0xFFEADFCF);
      case 'history':
        return const Color(0xFFE4DCD3);
      case 'business':
        return const Color(0xFFE9E3CF);
      case 'biography':
        return const Color(0xFFE8D8D3);
      case 'self development':
        return const Color(0xFFD9E8D7);
      default:
        return const Color(0xFFDCE8D5);
    }
  }

  IconData _getBookIcon(String category) {
    switch (category.toLowerCase()) {
      case 'fiction':
        return Icons.menu_book;
      case 'science':
        return Icons.public;
      case 'technology':
        return Icons.code_rounded;
      case 'history':
        return Icons.history_edu_rounded;
      case 'business':
        return Icons.account_balance_outlined;
      case 'biography':
        return Icons.book;
      case 'self development':
        return Icons.auto_stories;
      default:
        return Icons.menu_book_rounded;
    }
  }

  List<Map<String, dynamic>> _convertRequests(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> documents,
      ) {
    final converted = documents.map((document) {
      final data = document.data();

      final rawStatus =
      (data['status'] ?? 'pending').toString().toLowerCase();

      String status;

      switch (rawStatus) {
        case 'approved':
          status = 'Approved';
          break;
        case 'declined':
          status = 'Declined';
          break;
        default:
          status = 'Pending';
      }

      final category = data['category']?.toString() ?? 'Library Book';

      return {
        'id': document.id,
        'title': data['bookTitle']?.toString() ?? 'Untitled Book',
        'author': data['author']?.toString() ?? 'Unknown Author',
        'category': category,
        'date': _formatDate(data['createdAt']),
        'status': status,
        'icon': _getBookIcon(category),
        'color': _getBookColor(category),
        'createdAt': data['createdAt'],
      };
    }).toList();

    // Newest requests first.
    converted.sort((a, b) {
      final aDate = a['createdAt'];
      final bDate = b['createdAt'];

      final aTime = aDate is Timestamp
          ? aDate.millisecondsSinceEpoch
          : 0;

      final bTime = bDate is Timestamp
          ? bDate.millisecondsSinceEpoch
          : 0;

      return bTime.compareTo(aTime);
    });

    return converted;
  }

  List<Map<String, dynamic>> _filterRequests(
      List<Map<String, dynamic>> requests,
      ) {
    if (selectedFilter == 'All') return requests;

    return requests
        .where((request) => request['status'] == selectedFilter)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: const Center(
          child: Text('Please log in to view your requests.'),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _firestore
              .collection('borrowRequests')
              .where('memberUid', isEqualTo: user.uid)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(25),
                  child: Text(
                    'Unable to load your requests.\nPlease try again.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.text,
                      fontSize: 13,
                    ),
                  ),
                ),
              );
            }

            if (snapshot.connectionState == ConnectionState.waiting) {
              return Center(
                child: CircularProgressIndicator(
                  color: AppColors.primary,
                ),
              );
            }

            final requests = _convertRequests(snapshot.data!.docs);
            final filteredRequests = _filterRequests(requests);

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(),
                _buildSummary(requests),
                _buildFilters(),

                Expanded(
                  child: filteredRequests.isEmpty
                      ? _buildEmptyState()
                      : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(
                      20, 8, 20, 24,
                    ),
                    itemCount: filteredRequests.length,
                    itemBuilder: (context, index) {
                      return _buildRequestCard(
                        filteredRequests[index],
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'My Requests',
                  style: TextStyle(
                    fontSize: 27,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Keep track of your borrowing requests.',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.text.withValues(alpha: 0.65),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Icon(
              Icons.bookmark_outline,
              color: Colors.white,
              size: 24,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummary(List<Map<String, dynamic>> requests) {
    final pending =
        requests.where((r) => r['status'] == 'Pending').length;

    final approved =
        requests.where((r) => r['status'] == 'Approved').length;

    final declined =
        requests.where((r) => r['status'] == 'Declined').length;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          _summaryCard('Total', requests.length, AppColors.primary),
          const SizedBox(width: 9),
          _summaryCard('Pending', pending, const Color(0xFFB17A27)),
          const SizedBox(width: 9),
          _summaryCard('Approved', approved, const Color(0xFF347A50)),
          const SizedBox(width: 9),
          _summaryCard('Declined', declined, const Color(0xFFC45151)),
        ],
      ),
    );
  }

  Widget _summaryCard(String label, int count, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(
          vertical: 14,
          horizontal: 5,
        ),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFCF6),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: color.withValues(alpha: 0.18),
          ),
        ),
        child: Column(
          children: [
            Text(
              '$count',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            FittedBox(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  color: AppColors.text.withValues(alpha: 0.7),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilters() {
    final filters = ['All', 'Pending', 'Approved', 'Declined'];

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: filters.map((filter) {
            final isSelected = selectedFilter == filter;

            return Padding(
              padding: const EdgeInsets.only(right: 9),
              child: ChoiceChip(
                label: Text(filter),
                selected: isSelected,
                onSelected: (_) {
                  setState(() {
                    selectedFilter = filter;
                  });
                },
                selectedColor: AppColors.primary,
                backgroundColor: const Color(0xFFFFFCF6),
                labelStyle: TextStyle(
                  color: isSelected
                      ? Colors.white
                      : AppColors.primary,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
                side: BorderSide(
                  color: isSelected
                      ? AppColors.primary
                      : AppColors.primary.withValues(alpha: 0.15),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22),
                ),
                showCheckmark: false,
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildRequestCard(Map<String, dynamic> request) {
    final status = request['status'] as String;
    final color = request['color'] as Color;
    final icon = request['icon'] as IconData;

    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFCF6),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.08),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 68,
            height: 91,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(
              icon,
              size: 34,
              color: AppColors.primary,
            ),
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  request['title'],
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  request['author'],
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.text.withValues(alpha: 0.65),
                  ),
                ),

                const SizedBox(height: 8),

                Text(
                  request['category'],
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.secondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),

                const SizedBox(height: 10),

                Row(
                  children: [
                    Icon(
                      Icons.calendar_today_outlined,
                      size: 12,
                      color: AppColors.text.withValues(alpha: 0.55),
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        'Requested: ${request['date']}',
                        style: TextStyle(
                          fontSize: 10,
                          color: AppColors.text.withValues(alpha: 0.65),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 9,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color: statusBackground(status),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              status,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: statusColor(status),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.bookmark_border_rounded,
              size: 65,
              color: AppColors.secondary.withValues(alpha: 0.6),
            ),
            const SizedBox(height: 16),
            Text(
              selectedFilter == 'All'
                  ? 'No Requests Yet'
                  : 'No $selectedFilter Requests',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Your borrowing requests will appear here when you submit them.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: AppColors.text.withValues(alpha: 0.65),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
