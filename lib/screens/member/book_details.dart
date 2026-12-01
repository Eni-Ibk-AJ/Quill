
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/constants/app_colors.dart';

class BookDetails extends StatefulWidget {
  final Map<String, dynamic> book;

  const BookDetails({
    super.key,
    required this.book,
  });

  @override
  State<BookDetails> createState() => _BookDetailsState();
}

class _BookDetailsState extends State<BookDetails> {
  bool _requestSubmitted = false;
  bool _isSubmitting = false;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String _bookTitle() {
    return widget.book['title']?.toString() ?? 'Untitled Book';
  }

  String _bookAuthor() {
    return widget.book['author']?.toString() ?? 'Unknown Author';
  }

  int _availableCopies() {
    final copies = widget.book['availableCopies'];

    if (copies is num) return copies.toInt();

    // Fallback for older book maps.
    if (widget.book['available'] == true) return 1;

    return 0;
  }

  bool get _isAvailable {
    return _availableCopies() > 0 &&
        widget.book['status']?.toString().toLowerCase() != 'inactive';
  }

  Future<DocumentReference<Map<String, dynamic>>> _getBookReference() async {
    final bookId = widget.book['id']?.toString() ??
        widget.book['bookId']?.toString();

    // Prefer the actual Firestore document ID.
    if (bookId != null && bookId.isNotEmpty) {
      return _firestore.collection('books').doc(bookId);
    }

    // If the document ID was not passed, find the book using its ISBN.
    final isbn = widget.book['isbn']?.toString();

    if (isbn != null && isbn.isNotEmpty) {
      final result = await _firestore
          .collection('books')
          .where('isbn', isEqualTo: isbn)
          .limit(1)
          .get();

      if (result.docs.isNotEmpty) {
        return result.docs.first.reference;
      }
    }

    throw Exception(
      'Book ID could not be found. Please reopen the book from the Browse Books page.',
    );
  }

  Future<void> _requestBorrow() async {
    if (_isSubmitting || _requestSubmitted) return;

    final user = _auth.currentUser;

    if (user == null) {
      _showMessage('Please log in to request a book.');
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      // Get the actual Firestore book document.
      final bookRef = await _getBookReference();
      final bookSnapshot = await bookRef.get();

      if (!bookSnapshot.exists) {
        throw Exception('This book could not be found.');
      }

      final bookData = bookSnapshot.data()!;

      final availableCopies =
          (bookData['availableCopies'] as num?)?.toInt() ?? 0;

      if (availableCopies <= 0) {
        throw Exception('Sorry, this book is currently unavailable.');
      }

      // Get the member's Firestore profile.
      final userSnapshot =
      await _firestore.collection('users').doc(user.uid).get();

      if (!userSnapshot.exists) {
        throw Exception('Your member profile could not be found.');
      }

      final userData = userSnapshot.data()!;

      if ((userData['status'] ?? 'active').toString() != 'active') {
        throw Exception('Your membership is not currently active.');
      }

      final memberName =
          userData['fullName']?.toString() ??
              user.displayName ??
              'Member';

      final memberEmail =
          userData['email']?.toString() ?? user.email ?? '';

      final memberId = 'QUI-${user.uid.substring(0, 8).toUpperCase()}';

      // Check whether this member already has a pending request
      // for the same book.
      final existingRequests = await _firestore
          .collection('borrowRequests')
          .where('memberUid', isEqualTo: user.uid)
          .get();

      final hasPendingRequest = existingRequests.docs.any((doc) {
        final data = doc.data();

        return data['bookId'] == bookRef.id &&
            (data['status'] ?? 'pending').toString().toLowerCase() ==
                'pending';
      });

      if (hasPendingRequest) {
        throw Exception(
          'You already have a pending request for this book.',
        );
      }

      // Create the borrowing request.
      await _firestore.collection('borrowRequests').add({
        'memberUid': user.uid,
        'memberName': memberName,
        'memberEmail': memberEmail,
        'memberId': memberId,
        'bookId': bookRef.id,
        'bookTitle': bookData['title'] ?? _bookTitle(),
        'author': bookData['author'] ?? _bookAuthor(),
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      setState(() {
        _requestSubmitted = true;
      });

      _showMessage('Your borrowing request has been submitted.');
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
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
    final book = widget.book;
    final available = _isAvailable;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 15,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: Icon(
                        Icons.arrow_back_rounded,
                        color: AppColors.primary,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'BOOK DETAILS',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 2,
                        color: AppColors.primary,
                      ),
                    ),
                    const Spacer(),
                    const SizedBox(width: 45),
                  ],
                ),
              ),

              const SizedBox(height: 15),

              // Book cover
              Center(
                child: Container(
                  width: 205,
                  height: 265,
                  decoration: BoxDecoration(
                    color: book['color'] ?? const Color(0xFFDCE8D5),
                    borderRadius: BorderRadius.circular(15),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.12),
                        blurRadius: 18,
                        offset: const Offset(0, 9),
                      ),
                    ],
                  ),
                  child: Stack(
                    children: [
                      Center(
                        child: Icon(
                          book['icon'] ?? Icons.menu_book_rounded,
                          size: 75,
                          color: AppColors.primary.withValues(alpha: 0.7),
                        ),
                      ),
                      Positioned(
                        bottom: 25,
                        left: 15,
                        right: 15,
                        child: Text(
                          _bookTitle().toUpperCase(),
                          textAlign: TextAlign.center,
                          style: GoogleFonts.playfairDisplay(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 30),

              // Book information
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      book['category']?.toString() ?? 'General',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1,
                        color: AppColors.secondary,
                      ),
                    ),

                    const SizedBox(height: 9),

                    Text(
                      _bookTitle(),
                      style: GoogleFonts.playfairDisplay(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),

                    const SizedBox(height: 7),

                    Text(
                      'By ${_bookAuthor()}',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        color: AppColors.text,
                      ),
                    ),

                    const SizedBox(height: 22),

                    // Availability
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: available
                            ? AppColors.secondary.withValues(alpha: 0.12)
                            : Colors.redAccent.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            available
                                ? Icons.check_circle_outline
                                : Icons.info_outline,
                            size: 17,
                            color: available
                                ? AppColors.secondary
                                : Colors.redAccent,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            available
                                ? 'Available for borrowing'
                                : 'Currently unavailable',
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: available
                                  ? AppColors.secondary
                                  : Colors.redAccent,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 28),

                    // Description
                    Text(
                      'About this book',
                      style: GoogleFonts.playfairDisplay(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),

                    const SizedBox(height: 10),

                    Text(
                      book['description']?.toString() ??
                          'No description is available for this book yet.',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        height: 1.8,
                        color: AppColors.text,
                      ),
                    ),

                    const SizedBox(height: 28),

                    // Additional information
                    Text(
                      'Book Information',
                      style: GoogleFonts.playfairDisplay(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),

                    const SizedBox(height: 15),

                    _buildInfoRow(
                      Icons.menu_book_outlined,
                      'Category',
                      book['category']?.toString() ?? 'General',
                    ),

                    const SizedBox(height: 13),

                    _buildInfoRow(
                      Icons.person_outline,
                      'Author',
                      _bookAuthor(),
                    ),

                    const SizedBox(height: 13),

                    _buildInfoRow(
                      Icons.library_books_outlined,
                      'Available Copies',
                      '${_availableCopies()}',
                    ),

                    const SizedBox(height: 30),

                    // Borrow request button
                    SizedBox(
                      width: double.infinity,
                      height: 53,
                      child: ElevatedButton(
                        onPressed: available &&
                            !_requestSubmitted &&
                            !_isSubmitting
                            ? _requestBorrow
                            : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor:
                          AppColors.secondary.withValues(alpha: 0.25),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                        child: _isSubmitting
                            ? const SizedBox(
                          height: 21,
                          width: 21,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                            : Text(
                          _requestSubmitted
                              ? 'Request Submitted'
                              : available
                              ? 'Request to Borrow'
                              : 'Currently Unavailable',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 15),

                    Center(
                      child: Text(
                        'Borrowing requests are subject to admin approval.',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          color: AppColors.text,
                        ),
                      ),
                    ),

                    const SizedBox(height: 35),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(
      IconData icon,
      String label,
      String value,
      ) {
    return Row(
      children: [
        Icon(
          icon,
          size: 19,
          color: AppColors.secondary,
        ),
        const SizedBox(width: 12),
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 12,
            color: AppColors.text,
          ),
        ),
        const Spacer(),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),
        ),
      ],
    );
  }
}
