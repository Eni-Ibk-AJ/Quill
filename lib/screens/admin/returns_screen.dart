
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

class ReturnsScreen extends StatefulWidget {
  const ReturnsScreen({super.key});

  @override
  State<ReturnsScreen> createState() => _ReturnsScreenState();
}

class _ReturnsScreenState extends State<ReturnsScreen> {
  String selectedFilter = 'All';

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String formatDate(dynamic value) {
    if (value == null) return 'Not available';

    DateTime? date;

    if (value is Timestamp) {
      date = value.toDate();
    } else if (value is DateTime) {
      date = value;
    }

    if (date == null) return 'Not available';

    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];

    return '${date.day.toString().padLeft(2, '0')} '
        '${months[date.month - 1]} ${date.year}';
  }

  String getValue(Map<String, dynamic> data, List<String> keys,
      [String fallback = 'Not available']) {
    for (final key in keys) {
      final value = data[key];
      if (value != null && value.toString().trim().isNotEmpty) {
        return value.toString();
      }
    }
    return fallback;
  }

  String displayStatus(String status) {
    if (status.toLowerCase() == 'completed') return 'Completed';
    return 'Pending';
  }

  Color statusColor(String status) {
    return status.toLowerCase() == 'completed'
        ? Colors.green
        : Colors.orange;
  }

  Future<void> confirmReturn(
      String requestId,
      Map<String, dynamic> item,
      ) async {
    try {
      final admin = _auth.currentUser;

      if (admin == null) {
        throw Exception('Please log in again.');
      }

      final borrowedBookId = getValue(
        item,
        ['borrowedBookId', 'borrowedId'],
        '',
      );

      if (borrowedBookId.isEmpty) {
        throw Exception(
          'This return request is missing its borrowed book reference.',
        );
      }

      final requestRef =
      _firestore.collection('returnRequests').doc(requestId);

      final borrowedRef =
      _firestore.collection('borrowedBooks').doc(borrowedBookId);

      await _firestore.runTransaction((transaction) async {
        final requestSnapshot = await transaction.get(requestRef);
        final borrowedSnapshot = await transaction.get(borrowedRef);

        if (!requestSnapshot.exists) {
          throw Exception('Return request could not be found.');
        }

        if (!borrowedSnapshot.exists) {
          throw Exception('Borrowed book record could not be found.');
        }

        final requestData = requestSnapshot.data()!;
        final borrowedData = borrowedSnapshot.data()!;

        if (requestData['status']?.toString().toLowerCase() !=
            'pending') {
          throw Exception('This return request has already been processed.');
        }

        if (borrowedData['status']?.toString().toLowerCase() ==
            'returned') {
          throw Exception('This book has already been returned.');
        }

        final bookId = borrowedData['bookId']?.toString();

        if (bookId == null || bookId.isEmpty) {
          throw Exception('The borrowed book has no linked book record.');
        }

        final bookRef = _firestore.collection('books').doc(bookId);
        final bookSnapshot = await transaction.get(bookRef);

        if (!bookSnapshot.exists) {
          throw Exception('The book record could not be found.');
        }

        final currentCopies =
            (bookSnapshot.data()!['availableCopies'] as num?)?.toInt() ?? 0;

        transaction.update(borrowedRef, {
          'status': 'returned',
          'returnedAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });

        transaction.update(bookRef, {
          'availableCopies': currentCopies + 1,
          'updatedAt': FieldValue.serverTimestamp(),
        });

        transaction.update(requestRef, {
          'status': 'completed',
          'reviewedAt': FieldValue.serverTimestamp(),
          'reviewedBy': admin.uid,
          'completedAt': FieldValue.serverTimestamp(),
        });
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${getValue(item, ['bookTitle', 'book'], 'Book')} marked as returned.',
          ),
          backgroundColor: AppColors.primary,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  void showReturnDetails(
      String requestId,
      Map<String, dynamic> item,
      ) {
    final status = displayStatus(
      item['status']?.toString() ?? 'pending',
    );
    final isPending = status == 'Pending';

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
        return SafeArea(
          child: Padding(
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
                    'Return Details',
                    style: TextStyle(
                      color: AppColors.text,
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 20),
                  _detail('Book', getValue(item, ['bookTitle', 'book'])),
                  _detail('Author', getValue(item, ['author'])),
                  _detail('Member', getValue(item, ['memberName', 'member'])),
                  _detail('Member ID', getValue(item, ['memberId'])),
                  _detail(
                    'Borrowed On',
                    formatDate(item['borrowedAt'] ?? item['borrowedDate']),
                  ),
                  _detail(
                    'Return Requested',
                    formatDate(
                      item['createdAt'] ??
                          item['requestedAt'] ??
                          item['returnDate'],
                    ),
                  ),
                  _detail(
                    'Book Condition',
                    getValue(item, ['condition'], 'Not specified'),
                  ),
                  _detail('Status', status),
                  const SizedBox(height: 24),
                  if (isPending)
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pop(sheetContext);
                          _showConfirmation(requestId, item);
                        },
                        icon: const Icon(Icons.check_circle_outline),
                        label: const Text('Confirm Return'),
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
          ),
        );
      },
    );
  }

  void _showConfirmation(
      String requestId,
      Map<String, dynamic> item,
      ) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.background,
          title: const Text('Confirm Return'),
          content: Text(
            'Have you inspected "${getValue(item, ['bookTitle', 'book'], 'this book')}" '
                'and confirmed that it has been returned?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(dialogContext);
                await confirmReturn(requestId, item);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              child: const Text('Confirm'),
            ),
          ],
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
            width: 120,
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

  Widget _statCard(String title, int value, IconData icon) {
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
              '$value',
              style: TextStyle(
                color: AppColors.text,
                fontSize: 22,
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

  Widget _returnCard(
      String requestId,
      Map<String, dynamic> item,
      ) {
    final status = displayStatus(
      item['status']?.toString() ?? 'pending',
    );
    final isCompleted = status == 'Completed';
    final condition = getValue(
      item,
      ['condition'],
      'Not specified',
    );
    final needsInspection =
    condition.toLowerCase().contains('inspection');

    final color = statusColor(status);

    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 13),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => showReturnDetails(requestId, item),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      getValue(item, ['bookTitle', 'book']),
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
                      color: color.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      status,
                      style: TextStyle(
                        color: color,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 7),
              Text(
                'by ${getValue(item, ['author'])}',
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
                      getValue(item, ['memberName', 'member']),
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 9),
              Row(
                children: [
                  Icon(
                    Icons.calendar_today_outlined,
                    color: AppColors.primary,
                    size: 16,
                  ),
                  const SizedBox(width: 7),
                  Text(
                    'Requested: ${formatDate(item['createdAt'] ?? item['requestedAt'] ?? item['returnDate'])}',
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
                  Icon(
                    needsInspection
                        ? Icons.warning_amber_rounded
                        : Icons.check_circle_outline,
                    size: 16,
                    color: needsInspection ? Colors.orange : Colors.green,
                  ),
                  const SizedBox(width: 7),
                  Text(
                    condition,
                    style: TextStyle(
                      color: needsInspection
                          ? Colors.orange.shade800
                          : AppColors.text.withValues(alpha: 0.7),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              if (!isCompleted) ...[
                const SizedBox(height: 15),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => _showConfirmation(requestId, item),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.all(13),
                    ),
                    child: const Text('Confirm Return'),
                  ),
                ),
              ],
            ],
          ),
        ),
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
          'Returns Management',
          style: TextStyle(
            color: AppColors.text,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: IconThemeData(color: AppColors.text),
      ),
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _firestore.collection('returnRequests').snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'Unable to load return requests.\n${snapshot.error}',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.text),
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

            final returns = snapshot.data?.docs.map((doc) {
              return {
                ...doc.data(),
                'id': doc.id,
              };
            }).toList() ??
                [];

            returns.sort((a, b) {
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

            final pendingCount = returns.where((item) {
              return item['status']?.toString().toLowerCase() == 'pending';
            }).length;

            final completedCount = returns.where((item) {
              return item['status']?.toString().toLowerCase() == 'completed';
            }).length;

            final displayedReturns = selectedFilter == 'All'
                ? returns
                : returns.where((item) {
              return displayStatus(
                item['status']?.toString() ?? 'pending',
              ) ==
                  selectedFilter;
            }).toList();

            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Review and confirm returned library books.',
                    style: TextStyle(
                      color: AppColors.text.withValues(alpha: 0.65),
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      _statCard(
                        'Total Returns',
                        returns.length,
                        Icons.library_books_outlined,
                      ),
                      const SizedBox(width: 10),
                      _statCard(
                        'Pending',
                        pendingCount,
                        Icons.hourglass_empty,
                      ),
                      const SizedBox(width: 10),
                      _statCard(
                        'Completed',
                        completedCount,
                        Icons.check_circle_outline,
                      ),
                    ],
                  ),
                  const SizedBox(height: 25),
                  Text(
                    'Filter Returns',
                    style: TextStyle(
                      color: AppColors.text,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 9,
                    children: ['All', 'Pending', 'Completed'].map((filter) {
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
                        'Return Requests',
                        style: TextStyle(
                          color: AppColors.text,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${displayedReturns.length} returns',
                        style: TextStyle(
                          color: AppColors.text.withValues(alpha: 0.6),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (displayedReturns.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(30),
                        child: Text('No return requests found.'),
                      ),
                    )
                  else
                    ...displayedReturns.map((item) {
                      return _returnCard(item['id'], item);
                    }),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
