
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/constants/app_colors.dart';

class OverdueBooks extends StatefulWidget {
  const OverdueBooks({super.key});

  @override
  State<OverdueBooks> createState() => _OverdueBooksState();
}

class _OverdueBooksState extends State<OverdueBooks> {
  String selectedFilter = 'All';

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  DateTime? _toDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  int _daysLate(DateTime? dueDate) {
    if (dueDate == null) return 0;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(dueDate.year, dueDate.month, dueDate.day);

    return today.difference(due).inDays;
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Not available';

    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  List<Map<String, dynamic>> _getOverdueBooks(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> documents,
      ) {
    final books = documents.map((doc) {
      final data = doc.data();
      final dueDate = _toDate(data['dueDate']);

      return {
        ...data,
        'id': doc.id,
        'member': data['memberName'] ?? 'Unknown Member',
        'memberId': data['memberId'] ??
            'QUI-${(data['memberUid'] ?? '').toString().length >= 8 ? data['memberUid'].toString().substring(0, 8).toUpperCase() : 'UNKNOWN'}',
        'email': data['memberEmail'] ?? '',
        'book': data['bookTitle'] ?? 'Untitled Book',
        'borrowedDate': _formatDate(_toDate(data['borrowedAt'])),
        'dueDate': _formatDate(dueDate),
        'daysLate': _daysLate(dueDate),
        'status': data['followUpStatus'] ?? 'Overdue',
      };
    }).where((book) {
      final dueDate = _toDate(book['dueDate'] is String
          ? null
          : book['dueDate']);
      final originalDueDate = _toDate(
        documents
            .firstWhere((doc) => doc.id == book['id'])
            .data()['dueDate'],
      );

      return originalDueDate != null &&
          _daysLate(originalDueDate) > 0 &&
          (book['status'] == 'Overdue' ||
              book['status'] == 'Contacted');
    }).toList();

    books.sort((a, b) {
      return (b['daysLate'] as int).compareTo(a['daysLate'] as int);
    });

    return books;
  }

  List<Map<String, dynamic>> _filterBooks(
      List<Map<String, dynamic>> books,
      ) {
    if (selectedFilter == 'All') return books;

    return books
        .where((book) => book['status'] == selectedFilter)
        .toList();
  }

  int _countStatus(
      List<Map<String, dynamic>> books,
      String status,
      ) {
    return books.where((book) => book['status'] == status).length;
  }

  int _totalDaysLate(List<Map<String, dynamic>> books) {
    return books.fold<int>(
      0,
          (total, book) => total + (book['daysLate'] as int),
    );
  }

  Future<void> _markContacted(
      Map<String, dynamic> book,
      ) async {
    try {
      final admin = _auth.currentUser;

      await _firestore
          .collection('borrowedBooks')
          .doc(book['id'])
          .update({
        'followUpStatus': 'Contacted',
        'followUpAt': FieldValue.serverTimestamp(),
        'followUpBy': admin?.uid,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${book['member']} marked as Contacted.'),
          backgroundColor: AppColors.primary,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Unable to update follow-up status. Please try again.',
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _confirmContacted(
      Map<String, dynamic> book,
      ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.background,
        title: Text(
          'Update Follow-up',
          style: TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          'Have you contacted ${book['member']} about the overdue book?',
          style: TextStyle(color: AppColors.text),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Mark Contacted'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _markContacted(book);
    }
  }

  void showBookDetails(Map<String, dynamic> book) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.background,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(25),
        ),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade400,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Overdue Book Details',
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 20),
                _detail('Book Title', book['book'] ?? 'Unknown'),
                _detail('Author', book['author'] ?? 'Unknown'),
                _detail('Member', book['member'] ?? 'Unknown'),
                _detail('Member ID', book['memberId'] ?? 'Not available'),
                _detail('Email', book['email'] ?? 'Not available'),
                _detail('Borrowed On', book['borrowedDate']),
                _detail('Due Date', book['dueDate']),
                _detail('Days Overdue', '${book['daysLate']} days'),
                _detail('Status', book['status']),
                const SizedBox(height: 24),
                if (book['status'] == 'Overdue')
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        Navigator.pop(sheetContext);
                        await _confirmContacted(book);
                      },
                      icon: const Icon(
                        Icons.notifications_active_outlined,
                      ),
                      label: const Text('Mark as Contacted'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.all(15),
                      ),
                    ),
                  )
                else
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(sheetContext),
                      child: const Text('Close'),
                    ),
                  ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _detail(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 115,
            child: Text(
              label,
              style: TextStyle(
                color: AppColors.text.withValues(alpha: 0.6),
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: AppColors.text,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statCard(String title, String value, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AppColors.primary, size: 22),
            const SizedBox(height: 10),
            Text(
              value,
              style: TextStyle(
                color: AppColors.text,
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: TextStyle(
                color: AppColors.text.withValues(alpha: 0.6),
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverdueCard(Map<String, dynamic> book) {
    final contacted = book['status'] == 'Contacted';

    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 13),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => showBookDetails(book),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      book['book'],
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: contacted
                          ? Colors.blue.withValues(alpha: 0.1)
                          : Colors.red.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      book['status'],
                      style: TextStyle(
                        color: contacted
                            ? Colors.blue.shade700
                            : Colors.red.shade700,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 7),
              Text(
                'by ${book['author']}',
                style: TextStyle(
                  color: AppColors.text.withValues(alpha: 0.6),
                  fontSize: 13,
                ),
              ),
              const Divider(height: 24),
              Row(
                children: [
                  Icon(
                    Icons.person_outline,
                    color: AppColors.primary,
                    size: 17,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      book['member'],
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(
                    Icons.calendar_today_outlined,
                    color: AppColors.primary,
                    size: 16,
                  ),
                  const SizedBox(width: 7),
                  Text(
                    'Due: ${book['dueDate']}',
                    style: TextStyle(
                      color: AppColors.text.withValues(alpha: 0.7),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(
                    Icons.access_time,
                    color: Colors.red,
                    size: 17,
                  ),
                  const SizedBox(width: 7),
                  Text(
                    '${book['daysLate']} days overdue',
                    style: const TextStyle(
                      color: Colors.red,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              if (!contacted) ...[
                const SizedBox(height: 15),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => _confirmContacted(book),
                    icon: const Icon(
                      Icons.notifications_active_outlined,
                    ),
                    label: const Text('Mark as Contacted'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContent(
      List<Map<String, dynamic>> overdueBooks,
      ) {
    final displayedBooks = _filterBooks(overdueBooks);
    final totalOverdue = overdueBooks.length;
    final totalDaysLate = _totalDaysLate(overdueBooks);
    final contactedCount = _countStatus(overdueBooks, 'Contacted');

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Track books that have passed their return dates.',
            style: TextStyle(
              color: AppColors.text.withValues(alpha: 0.65),
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              _statCard(
                'Overdue Books',
                '$totalOverdue',
                Icons.menu_book_outlined,
              ),
              const SizedBox(width: 10),
              _statCard(
                'Contacted',
                '$contactedCount',
                Icons.notifications_active_outlined,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.orange.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  color: Colors.orange,
                  size: 28,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Outstanding overdue days',
                        style: TextStyle(
                          color: AppColors.text.withValues(alpha: 0.7),
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$totalDaysLate days',
                        style: TextStyle(
                          color: AppColors.text,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 25),
          Text(
            'Filter Books',
            style: TextStyle(
              color: AppColors.text,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 9,
            children: ['All', 'Overdue', 'Contacted'].map((filter) {
              final selected = selectedFilter == filter;

              return ChoiceChip(
                label: Text(filter),
                selected: selected,
                onSelected: (_) {
                  setState(() {
                    selectedFilter = filter;
                  });
                },
                selectedColor: AppColors.primary,
                backgroundColor: Colors.white,
                side: BorderSide.none,
                labelStyle: TextStyle(
                  color: selected ? Colors.white : AppColors.text,
                  fontWeight: FontWeight.w600,
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Overdue Records',
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '${displayedBooks.length} records',
                style: TextStyle(
                  color: AppColors.text.withValues(alpha: 0.6),
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (displayedBooks.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(30),
                child: Text('No overdue records found.'),
              ),
            )
          else
            ...displayedBooks.map(_buildOverdueCard),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: Text(
          'Overdue Books',
          style: TextStyle(
            color: AppColors.text,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: IconThemeData(color: AppColors.text),
      ),
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _firestore
              .collection('borrowedBooks')
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(25),
                  child: Text(
                    'Unable to load overdue books. Please check your connection and Firestore permissions.',
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }

            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            final overdueBooks = _getOverdueBooks(
              snapshot.data?.docs ?? [],
            );

            return _buildContent(overdueBooks);
          },
        ),
      ),
    );
  }
}
