
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/constants/app_colors.dart';

class BorrowedBooks extends StatelessWidget {
  BorrowedBooks({super.key});

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  DateTime? _toDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Not available';

    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  int _daysRemaining(DateTime? dueDate) {
    if (dueDate == null) return 0;

    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    final due = DateTime(dueDate.year, dueDate.month, dueDate.day);

    return due.difference(todayDate).inDays;
  }

  IconData _getBookIcon(String category) {
    switch (category.toLowerCase()) {
      case 'programming':
      case 'technology':
      case 'computer science':
        return Icons.code;
      case 'science':
        return Icons.science_outlined;
      case 'business':
        return Icons.business_center_outlined;
      case 'history':
        return Icons.history_edu;
      case 'fiction':
      case 'literature':
        return Icons.auto_stories;
      case 'mathematics':
      case 'math':
        return Icons.calculate_outlined;
      default:
        return Icons.menu_book_outlined;
    }
  }

  Color _getBookColor(String category) {
    switch (category.toLowerCase()) {
      case 'programming':
      case 'technology':
      case 'computer science':
        return const Color(0xFFD9E8D7);
      case 'science':
        return const Color(0xFFDDE8EF);
      case 'business':
        return const Color(0xFFF1DFC0);
      case 'history':
        return const Color(0xFFEADFEF);
      case 'fiction':
      case 'literature':
        return const Color(0xFFF1DFC0);
      case 'mathematics':
      case 'math':
        return const Color(0xFFE8E3CF);
      default:
        return const Color(0xFFE5E8D8);
    }
  }

  Future<void> _requestReturn(
      BuildContext context,
      Map<String, dynamic> book,
      ) async {
    final user = _auth.currentUser;

    if (user == null) return;

    final borrowedBookId = book['id']?.toString();

    if (borrowedBookId == null || borrowedBookId.isEmpty) {
      _showMessage(context, 'Unable to identify this borrowed book.');
      return;
    }

    String condition = 'Good';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: const Color(0xFFFFFCF6),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              title: Text(
                'Request Book Return',
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Are you ready to return "${book['bookTitle'] ?? 'this book'}"?',
                    style: TextStyle(
                      color: AppColors.text,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Book condition',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: condition,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: AppColors.background,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'Good',
                        child: Text('Good'),
                      ),
                      DropdownMenuItem(
                        value: 'Needs Inspection',
                        child: Text('Needs Inspection'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() {
                          condition = value;
                        });
                      }
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext, false);
                  },
                  child: Text(
                    'Cancel',
                    style: TextStyle(color: AppColors.text),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () {
                    Navigator.pop(dialogContext, true);
                  },
                  child: const Text('Submit Request'),
                ),
              ],
            );
          },
        );
      },
    );

    if (confirmed != true) return;

    try {
      final existingRequests = await _firestore
          .collection('returnRequests')
          .where('memberUid', isEqualTo: user.uid)
          .where('borrowedBookId', isEqualTo: borrowedBookId)
          .get();

      final hasPendingRequest = existingRequests.docs.any(
            (doc) => (doc.data()['status'] ?? '')
            .toString()
            .toLowerCase() == 'pending',
      );

      if (hasPendingRequest) {
        if (context.mounted) {
          _showMessage(
            context,
            'You already have a pending return request for this book.',
          );
        }
        return;
      }

      final userProfile = await _firestore
          .collection('users')
          .doc(user.uid)
          .get();

      final memberData = userProfile.data() ?? {};

      await _firestore.collection('returnRequests').add({
        'borrowedBookId': borrowedBookId,
        'memberUid': user.uid,
        'memberName': memberData['fullName'] ??
            user.displayName ??
            'Library Member',
        'memberEmail': user.email ?? '',
        'memberId': 'QUI-${user.uid.substring(0, 8).toUpperCase()}',
        'bookId': book['bookId'] ?? '',
        'bookTitle': book['bookTitle'] ?? 'Untitled Book',
        'author': book['author'] ?? 'Unknown Author',
        'borrowedAt': book['borrowedAt'],
        'dueDate': book['dueDate'],
        'condition': condition,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (context.mounted) {
        _showMessage(
          context,
          'Your return request has been submitted successfully.',
        );
      }
    } catch (e) {
      if (context.mounted) {
        _showMessage(
          context,
          'Unable to submit your return request. Please try again.',
        );
      }
    }
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.primary,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Widget _buildReturnButton(
      BuildContext context,
      Map<String, dynamic> book,
      ) {
    final user = _auth.currentUser;
    final borrowedBookId = book['id']?.toString();

    if (user == null || borrowedBookId == null) {
      return const SizedBox.shrink();
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _firestore
          .collection('returnRequests')
          .where('memberUid', isEqualTo: user.uid)
          .where('borrowedBookId', isEqualTo: borrowedBookId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const SizedBox.shrink();
        }

        final hasPendingRequest = snapshot.data?.docs.any(
              (doc) => (doc.data()['status'] ?? '')
              .toString()
              .toLowerCase() == 'pending',
        ) ??
            false;

        if (hasPendingRequest) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 13),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF0D5),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.hourglass_top_rounded,
                  size: 17,
                  color: Color(0xFFB17A27),
                ),
                const SizedBox(width: 8),
                const Text(
                  'Return Request Pending',
                  style: TextStyle(
                    color: Color(0xFFB17A27),
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          );
        }

        return SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () => _requestReturn(context, book),
            icon: const Icon(
              Icons.assignment_return_outlined,
              size: 18,
            ),
            label: const Text(
              'Request Return',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;

    if (user == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: _buildMessage(
          'Please log in to view your borrowed books.',
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _firestore
              .collection('borrowedBooks')
              .where('memberUid', isEqualTo: user.uid)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return _buildMessage(
                'Unable to load your borrowed books. Please try again.',
              );
            }

            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            final books = snapshot.data?.docs
                .map((doc) {
              final data = doc.data();
              return {
                ...data,
                'id': doc.id,
              };
            })
                .where(
                  (book) =>
              (book['status'] ?? 'borrowed')
                  .toString()
                  .toLowerCase() !=
                  'returned',
            )
                .toList() ??
                [];

            books.sort((a, b) {
              final dateA = _toDate(a['dueDate']);
              final dateB = _toDate(b['dueDate']);

              if (dateA == null) return 1;
              if (dateB == null) return -1;

              return dateA.compareTo(dateB);
            });

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(),
                _buildOverview(books),
                Expanded(
                  child: books.isEmpty
                      ? _buildEmptyState()
                      : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(
                      20, 10, 20, 25,
                    ),
                    itemCount: books.length,
                    itemBuilder: (context, index) {
                      return _buildBookCard(
                        context,
                        books[index],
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
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Borrowed Books',
            style: TextStyle(
              fontSize: 27,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Your current library checkouts.',
            style: TextStyle(
              fontSize: 13,
              color: AppColors.text.withValues(alpha: 0.65),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOverview(List<Map<String, dynamic>> books) {
    final total = books.length;

    final dueSoon = books.where((book) {
      final daysLeft = _daysRemaining(_toDate(book['dueDate']));
      return daysLeft >= 0 && daysLeft <= 5;
    }).length;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            Expanded(
              child: _overviewItem(
                'Currently borrowed',
                '$total',
                Icons.menu_book_outlined,
              ),
            ),
            Container(
              width: 1,
              height: 48,
              color: Colors.white.withValues(alpha: 0.25),
            ),
            Expanded(
              child: _overviewItem(
                'Due soon',
                '$dueSoon',
                Icons.schedule_outlined,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _overviewItem(
      String label,
      String value,
      IconData icon,
      ) {
    return Column(
      children: [
        Icon(
          icon,
          color: const Color(0xFFE8D6A8),
          size: 22,
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 25,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.75),
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  Widget _buildBookCard(
      BuildContext context,
      Map<String, dynamic> book,
      ) {
    final borrowedDate = _toDate(book['borrowedAt']);
    final dueDate = _toDate(book['dueDate']);
    final daysLeft = _daysRemaining(dueDate);

    final bool isOverdue = daysLeft < 0;
    final bool dueSoon = daysLeft >= 0 && daysLeft <= 5;

    final category = (book['category'] ?? 'General').toString();

    final String status = isOverdue
        ? 'Overdue'
        : daysLeft == 0
        ? 'Due today'
        : dueSoon
        ? 'Due soon'
        : 'On time';

    final Color statusBackground = isOverdue
        ? const Color(0xFFFBE3E0)
        : dueSoon
        ? const Color(0xFFFFF0D5)
        : const Color(0xFFE2F0E4);

    final Color statusColor = isOverdue
        ? const Color(0xFFB84235)
        : dueSoon
        ? const Color(0xFFB17A27)
        : const Color(0xFF347A50);

    String remainingText;

    if (isOverdue) {
      remainingText = '${daysLeft.abs()} days overdue';
    } else if (daysLeft == 0) {
      remainingText = 'Due today';
    } else {
      remainingText = '$daysLeft days remaining';
    }

    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFCF6),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.08),
        ),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 75,
                height: 100,
                decoration: BoxDecoration(
                  color: _getBookColor(category),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _getBookIcon(category),
                  color: AppColors.primary,
                  size: 35,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      book['bookTitle'] ?? 'Untitled Book',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      book['author'] ?? 'Unknown Author',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.text.withValues(alpha: 0.65),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: statusBackground,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        status,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: statusColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Divider(
            color: AppColors.primary.withValues(alpha: 0.10),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _dateItem(
                  'Borrowed on',
                  _formatDate(borrowedDate),
                  Icons.calendar_today_outlined,
                ),
              ),
              Expanded(
                child: _dateItem(
                  'Due date',
                  _formatDate(dueDate),
                  Icons.event_available_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 11),
            decoration: BoxDecoration(
              color: isOverdue
                  ? const Color(0xFFFBE3E0)
                  : AppColors.background,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              remainingText,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: isOverdue ? statusColor : AppColors.primary,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(height: 12),
          _buildReturnButton(context, book),
        ],
      ),
    );
  }

  Widget _dateItem(
      String label,
      String date,
      IconData icon,
      ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 15,
          color: AppColors.secondary,
        ),
        const SizedBox(width: 7),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  color: AppColors.text.withValues(alpha: 0.55),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                date,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
      ],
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
              Icons.menu_book_outlined,
              size: 65,
              color: AppColors.secondary.withValues(alpha: 0.6),
            ),
            const SizedBox(height: 16),
            Text(
              'No Borrowed Books',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Books approved by the library will appear here.',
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

  Widget _buildMessage(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            color: AppColors.text.withValues(alpha: 0.7),
          ),
        ),
      ),
    );
  }
}
