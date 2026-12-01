
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/constants/app_colors.dart';
import 'book_details.dart';

class BrowseBooks extends StatefulWidget {
  const BrowseBooks({super.key});

  @override
  State<BrowseBooks> createState() => _BrowseBooksState();
}

class _BrowseBooksState extends State<BrowseBooks> {
  final TextEditingController _searchController = TextEditingController();

  String _selectedCategory = 'All';

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<Map<String, dynamic>> _convertBooks(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> documents,
      ) {
    return documents.map((document) {
      final data = document.data();

      final int availableCopies =
          (data['availableCopies'] as num?)?.toInt() ?? 0;

      final String category = data['category']?.toString() ?? 'General';

      final bool isActive = data['status'] == 'active';

      return {
        'id': document.id,
        'title': data['title']?.toString() ?? 'Untitled Book',
        'author': data['author']?.toString() ?? 'Unknown Author',
        'category': category,
        'isbn': data['isbn']?.toString() ?? '',
        'publisher': data['publisher']?.toString() ?? '',
        'year': data['year']?.toString() ?? '',
        'language': data['language']?.toString() ?? '',
        'totalCopies': (data['totalCopies'] as num?)?.toInt() ?? 0,
        'availableCopies': availableCopies,
        'available': availableCopies > 0 && isActive,
        'status': data['status']?.toString() ?? 'active',
        'description': data['description']?.toString() ??
            'No description is available for this book yet.',
        'color': _getBookColor(category),
        'icon': _getBookIcon(category),
      };
    }).where((book) => book['status'] == 'active').toList();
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

  List<String> _getCategories(List<Map<String, dynamic>> books) {
    final categories = books
        .map((book) => book['category'].toString())
        .where((category) => category.isNotEmpty)
        .toSet()
        .toList();

    categories.sort();

    return ['All', ...categories];
  }

  List<Map<String, dynamic>> _filterBooks(
      List<Map<String, dynamic>> books,
      ) {
    final query = _searchController.text.trim().toLowerCase();

    return books.where((book) {
      final matchesCategory = _selectedCategory == 'All' ||
          book['category'] == _selectedCategory;

      final matchesSearch =
          book['title'].toString().toLowerCase().contains(query) ||
              book['author'].toString().toLowerCase().contains(query) ||
              book['category'].toString().toLowerCase().contains(query);

      return matchesCategory && matchesSearch;
    }).toList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _firestore.collection('books').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(25),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.error_outline,
                    size: 45,
                    color: Colors.red.shade400,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Unable to load books',
                    style: GoogleFonts.playfairDisplay(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    'Please check your connection and try again.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: AppColors.text,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(50),
              child: CircularProgressIndicator(
                color: AppColors.primary,
              ),
            ),
          );
        }

        final allBooks = _convertBooks(snapshot.data!.docs);
        final categories = _getCategories(allBooks);
        final books = _filterBooks(allBooks);

        if (!categories.contains(_selectedCategory)) {
          _selectedCategory = 'All';
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'QUILL',
                          style: GoogleFonts.playfairDisplay(
                            fontSize: 21,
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
                  ),
                  CircleAvatar(
                    backgroundColor:
                    AppColors.secondary.withValues(alpha: 0.15),
                    child: Icon(
                      Icons.library_books_outlined,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 30),

              // Page heading
              Text(
                'Explore the Collection',
                style: GoogleFonts.playfairDisplay(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),

              const SizedBox(height: 7),

              Text(
                'Find a book that inspires your next chapter.',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: AppColors.text,
                ),
              ),

              const SizedBox(height: 24),

              // Search
              TextField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Search by title, author or category...',
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    color: AppColors.secondary,
                  ),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                    onPressed: () {
                      _searchController.clear();
                      setState(() {});
                    },
                    icon: const Icon(Icons.close),
                  )
                      : null,
                  filled: true,
                  fillColor: Colors.white.withValues(alpha: 0.8),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(
                      color: AppColors.secondary.withValues(alpha: 0.2),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 23),

              // Categories
              Text(
                'Categories',
                style: GoogleFonts.playfairDisplay(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),

              const SizedBox(height: 13),

              SizedBox(
                height: 39,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: categories.length,
                  separatorBuilder: (_, _) =>
                  const SizedBox(width: 9),
                  itemBuilder: (context, index) {
                    final category = categories[index];
                    final selected = _selectedCategory == category;

                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedCategory = category;
                        });
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.primary
                              : Colors.white.withValues(alpha: 0.8),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: selected
                                ? AppColors.primary
                                : AppColors.secondary
                                .withValues(alpha: 0.2),
                          ),
                        ),
                        child: Text(
                          category,
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: selected
                                ? Colors.white
                                : AppColors.primary,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 27),

              // Results heading
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'All Books',
                      style: GoogleFonts.playfairDisplay(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  Text(
                    '${books.length} books found',
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      color: AppColors.text,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 15),

              // Book grid
              if (books.isEmpty)
                _buildEmptyState()
              else
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: books.length,
                  gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 17,
                    childAspectRatio: 0.64,
                  ),
                  itemBuilder: (context, index) {
                    return _buildBookCard(books[index]);
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBookCard(Map<String, dynamic> book) {
    final bool available = book['available'] as bool;

    return GestureDetector(
      onTap: () => _openBook(book),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: AppColors.secondary.withValues(alpha: 0.13),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cover
            Expanded(
              flex: 5,
              child: Container(
                width: double.infinity,
                margin: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: book['color'] as Color,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Stack(
                  children: [
                    Center(
                      child: Icon(
                        book['icon'] as IconData,
                        size: 43,
                        color: AppColors.primary.withValues(alpha: 0.7),
                      ),
                    ),
                    Positioned(
                      bottom: 12,
                      left: 8,
                      right: 8,
                      child: Text(
                        book['title'].toString().toUpperCase(),
                        textAlign: TextAlign.center,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.playfairDisplay(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Book information
            Expanded(
              flex: 4,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(11, 1, 11, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      book['title'].toString(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      book['author'].toString(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        color: AppColors.text,
                      ),
                    ),

                    const Spacer(),

                    Row(
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: available
                                ? AppColors.secondary
                                : Colors.redAccent,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            available
                                ? '${book['availableCopies']} Available'
                                : 'Unavailable',
                            style: GoogleFonts.inter(
                              fontSize: 9,
                              fontWeight: FontWeight.w600,
                              color: available
                                  ? AppColors.secondary
                                  : Colors.redAccent,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 55),
      child: Center(
        child: Column(
          children: [
            Icon(
              Icons.menu_book_outlined,
              size: 48,
              color: AppColors.secondary,
            ),
            const SizedBox(height: 12),
            Text(
              'No books found',
              style: GoogleFonts.playfairDisplay(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Try another search or category.',
              style: GoogleFonts.inter(
                fontSize: 11,
                color: AppColors.text,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
