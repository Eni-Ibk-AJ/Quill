import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/constants/app_colors.dart';

class BorrowingRequests extends StatefulWidget {
  const BorrowingRequests({super.key});

  @override
  State<BorrowingRequests> createState() => _BorrowingRequestsState();
}

class _BorrowingRequestsState extends State<BorrowingRequests> {
  String selectedFilter = 'All';

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  bool isProcessing = false;

  int _countStatus(
      List<Map<String, dynamic>> requests,
      String status,
      ) {
    return requests.where((request) {
      return _status(request) == status.toLowerCase();
    }).length;
  }

  String _status(Map<String, dynamic> request) {
    return (request['status'] ?? 'pending')
        .toString()
        .toLowerCase();
  }

  String _displayStatus(String status) {
    if (status.isEmpty) return 'Pending';
    return status[0].toUpperCase() + status.substring(1).toLowerCase();
  }

  String _text(dynamic value, [String fallback = 'Not provided']) {
    if (value == null || value.toString().trim().isEmpty) {
      return fallback;
    }
    return value.toString();
  }

  String _requestDate(dynamic value) {
    if (value is Timestamp) {
      final date = value.toDate();
      return '${date.day.toString().padLeft(2, '0')} '
          '${_month(date.month)} ${date.year}';
    }

    if (value is DateTime) {
      return '${value.day.toString().padLeft(2, '0')} '
          '${_month(value.month)} ${value.year}';
    }

    return _text(value, 'Date unavailable');
  }

  String _month(int month) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return months[month - 1];
  }

  List<Map<String, dynamic>> _filteredRequests(
      List<Map<String, dynamic>> requests,
      ) {
    if (selectedFilter == 'All') return requests;

    return requests.where((request) {
      return _status(request) == selectedFilter.toLowerCase();
    }).toList();
  }


  Future<void> _updateStatus(
      Map<String, dynamic> request,
      String newStatus,
      ) async {
    final requestId = request['id']?.toString();

    if (requestId == null || requestId.isEmpty) {
      _showMessage('Request ID is missing.');
      return;
    }

    if (isProcessing) return;

    setState(() => isProcessing = true);

    try {
      final requestRef =
      _firestore.collection('borrowRequests').doc(requestId);

      // The borrowing period is 14 days.
      final borrowedDate = DateTime.now();
      final dueDate = borrowedDate.add(const Duration(days: 14));

      await _firestore.runTransaction((transaction) async {
        // Get the latest request.
        final requestSnapshot = await transaction.get(requestRef);

        if (!requestSnapshot.exists) {
          throw Exception('This request no longer exists.');
        }

        final requestData = requestSnapshot.data()!;

        final currentStatus =
        (requestData['status'] ?? 'pending')
            .toString()
            .toLowerCase();

        if (currentStatus != 'pending') {
          throw Exception('This request has already been reviewed.');
        }

        final updateData = <String, dynamic>{
          'status': newStatus.toLowerCase(),
          'reviewedAt': FieldValue.serverTimestamp(),
          'reviewedBy': FirebaseAuth.instance.currentUser?.uid,
        };

        if (newStatus.toLowerCase() == 'approved') {
          final bookId = requestData['bookId']?.toString();
          final memberUid = requestData['memberUid']?.toString();

          if (bookId == null || bookId.isEmpty) {
            throw Exception('This request has no book ID.');
          }

          if (memberUid == null || memberUid.isEmpty) {
            throw Exception('Member information is missing.');
          }

          final bookRef = _firestore.collection('books').doc(bookId);

          // Use the request ID to prevent duplicate borrowed records.
          final borrowedRef =
          _firestore.collection('borrowedBooks').doc(requestId);

          // Read the book.
          final bookSnapshot = await transaction.get(bookRef);

          if (!bookSnapshot.exists) {
            throw Exception('The requested book could not be found.');
          }

          final bookData = bookSnapshot.data()!;

          final availableCopies =
              (bookData['availableCopies'] as num?)?.toInt() ?? 0;

          if (availableCopies <= 0) {
            throw Exception(
              'No copies of this book are currently available.',
            );
          }

          // Check that a borrowed record does not already exist.
          final borrowedSnapshot =
          await transaction.get(borrowedRef);

          if (borrowedSnapshot.exists) {
            throw Exception(
              'A borrowing record already exists for this request.',
            );
          }

          // Reduce available book copies.
          transaction.update(bookRef, {
            'availableCopies': availableCopies - 1,
            'updatedAt': FieldValue.serverTimestamp(),
          });

          // Create the member's borrowing record.
          transaction.set(borrowedRef, {
            'requestId': requestId,
            'memberUid': memberUid,
            'memberName': requestData['memberName'] ?? '',
            'memberEmail': requestData['memberEmail'] ?? '',
            'memberId': requestData['memberId'] ?? '',
            'bookId': bookId,
            'bookTitle': bookData['title'] ?? '',
            'author': bookData['author'] ?? '',
            'category': bookData['category'] ?? 'General',
            'borrowedAt': FieldValue.serverTimestamp(),
            'dueDate': Timestamp.fromDate(dueDate),
            'status': 'borrowed',
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }

        // Update the original request.
        transaction.update(requestRef, updateData);
      });

      if (!mounted) return;

      _showMessage(
        newStatus.toLowerCase() == 'approved'
            ? 'Request approved! Borrowing record created.'
            : 'Request declined successfully.',
      );
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      if (mounted) {
        setState(() => isProcessing = false);
      }
    }
  }

  void _showRequestDetails(Map<String, dynamic> request) {
    final status = _status(request);
    final isPending = status == 'pending';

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
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    height: 5,
                    width: 42,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade400,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Request Details',
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 20),
                _detail('Book Title', _text(request['bookTitle'] ?? request['book'])),
                _detail('Author', _text(request['author'] ?? request['bookAuthor'])),
                _detail('Member', _text(request['memberName'] ?? request['member'])),
                _detail('Email', _text(request['memberEmail'] ?? request['email'])),
                _detail('Member ID', _text(request['memberId'])),
                _detail(
                  'Request Date',
                  _requestDate(request['createdAt'] ?? request['date']),
                ),
                _detail('Current Status', _displayStatus(status)),
                const SizedBox(height: 24),
                if (isPending)
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: isProcessing
                              ? null
                              : () {
                            Navigator.pop(sheetContext);
                            _updateStatus(request, 'Declined');
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.red.shade700,
                            side: BorderSide(
                              color: Colors.red.shade300,
                            ),
                            padding: const EdgeInsets.all(14),
                          ),
                          child: const Text('Decline'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: isProcessing
                              ? null
                              : () {
                            Navigator.pop(sheetContext);
                            _updateStatus(request, 'Approved');
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.all(14),
                          ),
                          child: const Text('Approve'),
                        ),
                      ),
                    ],
                  )
                else
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(sheetContext),
                      child: const Text('Close'),
                    ),
                  ),
                const SizedBox(height: 15),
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
                fontWeight: FontWeight.w600,
                fontSize: 13,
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

  Widget _buildRequestCard(Map<String, dynamic> request) {
    final status = _status(request);
    final displayStatus = _displayStatus(status);

    final statusColor = status == 'approved'
        ? Colors.green
        : status == 'declined'
        ? Colors.red
        : Colors.orange;

    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 13),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _showRequestDetails(request),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _text(request['bookTitle'] ?? request['book'], 'Untitled Book'),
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
                      color: statusColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      displayStatus,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 7),
              Text(
                'by ${_text(request['author'] ?? request['bookAuthor'], 'Unknown Author')}',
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
                    size: 17,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      _text(request['memberName'] ?? request['member'], 'Unknown Member'),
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
                    size: 16,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 7),
                  Text(
                    _requestDate(request['createdAt'] ?? request['date']),
                    style: TextStyle(
                      color: AppColors.text.withValues(alpha: 0.7),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              if (status == 'pending') ...[
                const SizedBox(height: 15),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: isProcessing
                            ? null
                            : () => _updateStatus(request, 'Declined'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red.shade700,
                        ),
                        child: const Text('Decline'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: isProcessing
                            ? null
                            : () => _updateStatus(request, 'Approved'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('Approve'),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildError(String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline,
              color: Colors.red,
              size: 45,
            ),
            const SizedBox(height: 12),
            const Text(
              'Unable to Load Requests',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              error,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.primary,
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
          'Borrowing Requests',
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
              .collection('borrowRequests')
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return _buildError(snapshot.error.toString());
            }

            if (snapshot.connectionState == ConnectionState.waiting) {
              return Center(
                child: CircularProgressIndicator(
                  color: AppColors.primary,
                ),
              );
            }

            final requests = snapshot.data!.docs.map((doc) {
              return {
                ...doc.data(),
                'id': doc.id,
              };
            }).toList();

            requests.sort((a, b) {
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

            final displayedRequests = _filteredRequests(requests);

            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Review and manage members\' book requests.',
                    style: TextStyle(
                      color: AppColors.text.withValues(alpha: 0.65),
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      _statCard(
                        'Total',
                        requests.length,
                        Icons.library_books_outlined,
                      ),
                      const SizedBox(width: 10),
                      _statCard(
                        'Pending',
                        _countStatus(requests, 'pending'),
                        Icons.hourglass_empty,
                      ),
                      const SizedBox(width: 10),
                      _statCard(
                        'Approved',
                        _countStatus(requests, 'approved'),
                        Icons.check_circle_outline,
                      ),
                    ],
                  ),
                  const SizedBox(height: 25),
                  Text(
                    'Filter Requests',
                    style: TextStyle(
                      color: AppColors.text,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 9,
                    children: [
                      'All',
                      'Pending',
                      'Approved',
                      'Declined',
                    ].map((filter) {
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
                          color: selected
                              ? Colors.white
                              : AppColors.text,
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
                        selectedFilter == 'All'
                            ? 'All Requests'
                            : '$selectedFilter Requests',
                        style: TextStyle(
                          color: AppColors.text,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${displayedRequests.length} requests',
                        style: TextStyle(
                          color: AppColors.text.withValues(alpha: 0.6),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (displayedRequests.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(30),
                        child: Text('No requests found.'),
                      ),
                    )
                  else
                    ...displayedRequests.map(_buildRequestCard),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
