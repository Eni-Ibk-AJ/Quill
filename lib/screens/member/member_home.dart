
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/app_colors.dart';
import 'browse_books.dart';
import 'my_requests.dart';
import 'notifications.dart';
import 'member_profile.dart';
import 'borrowed_books.dart';
import 'book_details.dart';

class MemberHome extends StatefulWidget {
  const MemberHome({super.key});

  @override
  State<MemberHome> createState() => _MemberHomeState();
}

class _MemberHomeState extends State<MemberHome> {
  int _selectedIndex = 0;

  final TextEditingController _searchController =
  TextEditingController();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String _selectedCategory = 'All';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;

    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  String _getMemberName(Map<String, dynamic>? data) {
    final fullName = data?['fullName']?.toString().trim();

    if (fullName != null && fullName.isNotEmpty) {
      return fullName.split(' ').first;
    }

    final displayName =
    FirebaseAuth.instance.currentUser?.displayName?.trim();

    if (displayName != null && displayName.isNotEmpty) {
      return displayName.split(' ').first;
    }

    return 'Reader';
  }

  Color _getBookColor(String category) {
    switch (category.toLowerCase()) {
      case 'fiction':
        return const Color(0xFFF0DFC2);
      case 'science':
        return const Color(0xFFDCE4EF);
      case 'technology':
        return const Color(0xFFEADFCF);
      case 'history':
        return const Color(0xFFE4DCD3);
      case 'business':
        return const Color(0xFFE9E3CF);
      case 'biography':
        return const Color(0xFFE6DDEB);
      case 'self development':
        return const Color(0xFFDCE8D5);
      default:
        return const Color(0xFFDCE8D5);
    }
  }

  IconData _getBookIcon(String category) {
    switch (category.toLowerCase()) {
      case 'fiction':
        return Icons.menu_book_rounded;
      case 'science':
        return Icons.public;
      case 'technology':
        return Icons.code_rounded;
      case 'history':
        return Icons.history_edu_rounded;
      case 'business':
        return Icons.account_balance_outlined;
      case 'biography':
        return Icons.school_outlined;
      case 'self development':
        return Icons.auto_awesome;
      default:
        return Icons.menu_book_rounded;
    }
  }

  List<Map<String, dynamic>> _convertBooks(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> documents,
      ) {
    final books = documents.map((document) {
      final data = document.data();

      final category =
          data['category']?.toString() ?? 'General';

      final availableCopies =
          (data['availableCopies'] as num?)?.toInt() ?? 0;

      return {
        'id': document.id,
        'title': data['title']?.toString() ?? 'Untitled Book',
        'author': data['author']?.toString() ?? 'Unknown Author',
        'category': category,
        'isbn': data['isbn']?.toString() ?? '',
        'publisher': data['publisher']?.toString() ?? '',
        'year': data['year']?.toString() ?? '',
        'language': data['language']?.toString() ?? '',
        'totalCopies':
        (data['totalCopies'] as num?)?.toInt() ?? 0,
        'availableCopies': availableCopies,
        'available': availableCopies > 0,
        'status': data['status']?.toString() ?? 'active',
        'description': data['description']?.toString() ??
            'No description is available for this book yet.',
        'color': _getBookColor(category),
        'icon': _getBookIcon(category),
        'createdAt': data['createdAt'],
      };
    }).where((book) {
      return book['status'] == 'active';
    }).toList();

    books.sort((a, b) {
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

    return books;
  }

  List<String> _getCategories(
      List<Map<String, dynamic>> books,
      ) {
    final categories = books
        .map((book) => book['category'].toString())
        .where((category) => category.isNotEmpty)
        .toSet()
        .toList();

    categories.sort();

    return ['All', ...categories];
  }

  List<Map<String, dynamic>> _getFilteredBooks(
      List<Map<String, dynamic>> books,
      ) {
    if (_selectedCategory == 'All') {
      return books;
    }

    return books.where((book) {
      return book['category'] == _selectedCategory;
    }).toList();
  }

  void _openBook(Map<String, dynamic> book) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => BookDetails(book: book),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: IndexedStack(
          index: _selectedIndex,
          children: [
            _buildHomeContent(),
            const BrowseBooks(),
            const MyRequests(),
            const MemberProfile(),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNavigation(),
    );
  }

  // HOME CONTENT

  Widget _buildHomeContent() {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Center(
        child: Text('Please log in to continue.'),
      );
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _firestore
          .collection('users')
          .doc(user.uid)
          .snapshots(),
      builder: (context, userSnapshot) {
        final userData = userSnapshot.data?.data();
        final memberName = _getMemberName(userData);

        return StreamBuilder<
            QuerySnapshot<Map<String, dynamic>>>(
          stream: _firestore.collection('books').snapshots(),
          builder: (context, bookSnapshot) {
            if (bookSnapshot.hasError) {
              return const Center(
                child: Text('Unable to load library books.'),
              );
            }

            final allBooks = bookSnapshot.hasData
                ? _convertBooks(bookSnapshot.data!.docs)
                : <Map<String, dynamic>>[];

            final categories = _getCategories(allBooks);

            if (!categories.contains(_selectedCategory)) {
              _selectedCategory = 'All';
            }

            final filteredBooks = _getFilteredBooks(allBooks);

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(),

                  const SizedBox(height: 28),

                  _buildGreeting(memberName),

                  const SizedBox(height: 22),

                  _buildSearchBar(),

                  const SizedBox(height: 28),

                  _buildSectionHeading(
                    'Explore Categories',
                    'Find your next read',
                  ),

                  const SizedBox(height: 15),

                  _buildCategories(categories),

                  const SizedBox(height: 30),

                  _buildSectionHeading(
                    'Featured Books',
                    'Explore books in our collection',
                    action: 'See all',
                    onAction: () {
                      setState(() => _selectedIndex = 1);
                    },
                  ),

                  const SizedBox(height: 15),

                  if (bookSnapshot.connectionState ==
                      ConnectionState.waiting &&
                      !bookSnapshot.hasData)
                    _buildBooksLoading()
                  else if (filteredBooks.isEmpty)
                    _buildNoBooks()
                  else
                    _buildFeaturedBooks(filteredBooks),

                  const SizedBox(height: 30),

                  _buildSectionHeading(
                    'Your Reading Activity',
                    'Keep track of your books',
                    action: 'View all',
                    onAction: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => BorrowedBooks(),
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 15),

                  _buildBorrowingActivity(),

                  const SizedBox(height: 25),

                  _buildQuoteCard(),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // HEADER

  Widget _buildHeader() {
    return Row(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'QUILL',
              style: GoogleFonts.playfairDisplay(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                letterSpacing: 2,
                color: AppColors.primary,
              ),
            ),
            Text(
              'YOUR LIBRARY SPACE',
              style: GoogleFonts.inter(
                fontSize: 8,
                letterSpacing: 2,
                color: AppColors.secondary,
              ),
            ),
          ],
        ),

        const Spacer(),

        IconButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const NotificationsScreen(),
            ),
          ),
          icon: Icon(
            Icons.notifications_none_rounded,
            color: AppColors.primary,
            size: 25,
          ),
        ),

        const SizedBox(width: 8),

        GestureDetector(
          onTap: () => setState(() => _selectedIndex = 3),
          child: CircleAvatar(
            radius: 21,
            backgroundColor:
            AppColors.secondary.withValues(alpha: 0.2),
            child: Icon(
              Icons.person_outline,
              color: AppColors.primary,
            ),
          ),
        ),
      ],
    );
  }

  // GREETING

  Widget _buildGreeting(String memberName) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${_getGreeting()}, $memberName!',
          style: GoogleFonts.playfairDisplay(
            fontSize: 25,
            fontWeight: FontWeight.bold,
            color: AppColors.primary,
          ),
        ),

        const SizedBox(height: 7),

        Text(
          'Ready to discover something new today?',
          style: GoogleFonts.inter(
            fontSize: 12,
            color: AppColors.text,
          ),
        ),
      ],
    );
  }

  // SEARCH BAR

  Widget _buildSearchBar() {
    return TextField(
      controller: _searchController,
      onSubmitted: (value) {
        setState(() => _selectedIndex = 1);
      },
      decoration: InputDecoration(
        hintText: 'Search books, authors...',
        prefixIcon: Icon(
          Icons.search_rounded,
          color: AppColors.secondary,
        ),
        suffixIcon: Icon(
          Icons.tune_rounded,
          color: AppColors.secondary,
        ),
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.75),
        contentPadding: const EdgeInsets.symmetric(vertical: 15),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(
            color: AppColors.secondary.withValues(alpha: 0.15),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(
            color: AppColors.secondary,
          ),
        ),
      ),
    );
  }

  // SECTION HEADING

  Widget _buildSectionHeading(
      String title,
      String subtitle, {
        String? action,
        VoidCallback? onAction,
      }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.playfairDisplay(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: GoogleFonts.inter(
                  fontSize: 11,
                  color: AppColors.text,
                ),
              ),
            ],
          ),
        ),

        if (action != null)
          TextButton(
            onPressed: onAction,
            child: Text(
              action,
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.secondary,
              ),
            ),
          ),
      ],
    );
  }

  // CATEGORIES

  Widget _buildCategories(List<String> categories) {
    return SizedBox(
      height: 39,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        separatorBuilder: (_, _) =>
        const SizedBox(width: 9),
        itemBuilder: (context, index) {
          final category = categories[index];
          final isSelected = _selectedCategory == category;

          return GestureDetector(
            onTap: () {
              setState(() {
                _selectedCategory = category;
              });
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(
                horizontal: 17,
                vertical: 9,
              ),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.primary
                    : Colors.white.withValues(alpha: 0.75),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected
                      ? AppColors.primary
                      : AppColors.secondary.withValues(alpha: 0.2),
                ),
              ),
              child: Text(
                category,
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: isSelected
                      ? Colors.white
                      : AppColors.primary,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // FEATURED BOOKS

  Widget _buildFeaturedBooks(
      List<Map<String, dynamic>> books,
      ) {
    return SizedBox(
      height: 230,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: books.length,
        separatorBuilder: (_, _) =>
        const SizedBox(width: 14),
        itemBuilder: (context, index) {
          final book = books[index];

          final availableCopies =
          book['availableCopies'] as int;

          return GestureDetector(
            onTap: () => _openBook(book),
            child: SizedBox(
              width: 145,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 165,
                    width: 145,
                    decoration: BoxDecoration(
                      color: book['color'] as Color,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Stack(
                      children: [
                        Center(
                          child: Icon(
                            book['icon'] as IconData,
                            size: 48,
                            color: AppColors.primary
                                .withValues(alpha: 0.65),
                          ),
                        ),

                        Positioned(
                          top: 10,
                          right: 10,
                          child: Icon(
                            Icons.bookmark_border_rounded,
                            color: AppColors.primary,
                          ),
                        ),

                        Positioned(
                          bottom: 12,
                          left: 10,
                          right: 10,
                          child: Text(
                            book['title']
                                .toString()
                                .toUpperCase(),
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.playfairDisplay(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    book['title'].toString(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),

                  const SizedBox(height: 3),

                  Text(
                    availableCopies > 0
                        ? '${book['author']} · Available'
                        : '${book['author']} · Unavailable',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      color: AppColors.text,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBooksLoading() {
    return SizedBox(
      height: 180,
      child: Center(
        child: CircularProgressIndicator(
          color: AppColors.primary,
        ),
      ),
    );
  }

  Widget _buildNoBooks() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 35),
      child: Column(
        children: [
          Icon(
            Icons.menu_book_outlined,
            size: 42,
            color: AppColors.secondary,
          ),
          const SizedBox(height: 10),
          Text(
            'No books in this category yet',
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Check back when new books are added.',
            style: GoogleFonts.inter(
              fontSize: 10,
              color: AppColors.text,
            ),
          ),
        ],
      ),
    );
  }

  // BORROWING ACTIVITY

  Widget _buildBorrowingActivity() {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => BorrowedBooks(),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.8),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppColors.secondary.withValues(alpha: 0.15),
          ),
        ),
        child: Row(
          children: [
            Container(
              height: 65,
              width: 55,
              decoration: BoxDecoration(
                color: const Color(0xFFDCE8D5),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(
                Icons.menu_book_rounded,
                size: 28,
                color: AppColors.primary,
              ),
            ),

            const SizedBox(width: 14),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'View your borrowed books',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'Keep track of your borrowing activity.',
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      color: AppColors.text,
                    ),
                  ),
                ],
              ),
            ),

            Icon(
              Icons.arrow_forward_ios_rounded,
              size: 14,
              color: AppColors.secondary,
            ),
          ],
        ),
      ),
    );
  }

  // QUOTE CARD

  Widget _buildQuoteCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(17),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.format_quote_rounded,
            color: Colors.white.withValues(alpha: 0.7),
            size: 28,
          ),

          const SizedBox(height: 7),

          Text(
            'A room without books is like a body without a soul.',
            style: GoogleFonts.playfairDisplay(
              fontSize: 16,
              fontStyle: FontStyle.italic,
              color: Colors.white,
            ),
          ),

          const SizedBox(height: 9),

          Text(
            '— Marcus Tullius Cicero',
            style: GoogleFonts.inter(
              fontSize: 10,
              color: Colors.white70,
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
        selectedLabelStyle: GoogleFonts.inter(
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelStyle: GoogleFonts.inter(
          fontSize: 10,
        ),
        elevation: 0,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.library_books_outlined),
            activeIcon: Icon(Icons.library_books_rounded),
            label: 'Browse',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bookmark_border_rounded),
            activeIcon: Icon(Icons.bookmark_rounded),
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
}
