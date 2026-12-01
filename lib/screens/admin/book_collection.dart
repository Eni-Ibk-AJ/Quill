
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/constants/app_colors.dart';

class BookCollection extends StatefulWidget {
  const BookCollection({super.key});

  @override
  State<BookCollection> createState() => _BookCollectionState();
}

class _BookCollectionState extends State<BookCollection> {
  final TextEditingController searchController = TextEditingController();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String selectedCategory = 'All';

  bool isDeleting = false;

  final List<String> categories = [
    'All',
    'Fiction',
    'Science',
    'Technology',
    'Biography',
    'Business',
    'History',
    'Self Development',
  ];

  final List<Color> bookColors = const [
    Color(0xFFD9E8D7),
    Color(0xFFF1DFC0),
    Color(0xFFE8D8D3),
    Color(0xFFD9E3F0),
    Color(0xFFE2E1D3),
    Color(0xFFF0DFC9),
    Color(0xFFE6DDF0),
  ];

  final List<IconData> bookIcons = const [
    Icons.auto_stories,
    Icons.menu_book,
    Icons.book,
    Icons.science_outlined,
    Icons.code,
    Icons.account_balance,
    Icons.public,
  ];

  int _number(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  List<Map<String, dynamic>> _filterBooks(
      List<Map<String, dynamic>> books,
      ) {
    final query = searchController.text.trim().toLowerCase();

    return books.where((book) {
      final title = (book['title'] ?? '').toString().toLowerCase();
      final author = (book['author'] ?? '').toString().toLowerCase();
      final category = (book['category'] ?? '').toString();

      final matchesSearch =
          title.contains(query) || author.contains(query);

      final matchesCategory = selectedCategory == 'All' ||
          category == selectedCategory;

      return matchesSearch && matchesCategory;
    }).toList();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _firestore
              .collection('books')
              .orderBy('createdAt', descending: true)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return _buildErrorState(snapshot.error.toString());
            }

            if (snapshot.connectionState == ConnectionState.waiting) {
              return Center(
                child: CircularProgressIndicator(
                  color: AppColors.primary,
                ),
              );
            }

            final books = snapshot.data!.docs.map((document) {
              final data = document.data();

              return {
                ...data,
                'id': document.id,
              };
            }).toList();

            final filteredBooks = _filterBooks(books);

            final totalCopies = books.fold<int>(
              0,
                  (total, book) => total +
                  _number(book['totalCopies'] ?? book['copies']),
            );

            final availableCopies = books.fold<int>(
              0,
                  (total, book) => total +
                  _number(book['availableCopies'] ?? book['available']),
            );

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(),
                _buildStatistics(
                  books.length,
                  totalCopies,
                  availableCopies,
                ),
                _buildSearchField(),
                _buildCategoryFilters(),
                Expanded(
                  child: filteredBooks.isEmpty
                      ? _buildEmptyState()
                      : GridView.builder(
                    padding: const EdgeInsets.fromLTRB(
                        20, 10, 20, 25),
                    gridDelegate:
                    const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 13,
                      mainAxisSpacing: 14,
                      childAspectRatio: 0.67,
                    ),
                    itemCount: filteredBooks.length,
                    itemBuilder: (context, index) {
                      return _buildBookCard(
                        filteredBooks[index],
                        index,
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
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 17),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Book Collection',
                  style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Manage your library collection.',
                  style: TextStyle(
                    fontSize: 12,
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
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.library_books_outlined,
              color: Colors.white,
              size: 23,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatistics(
      int titleCount,
      int totalCopies,
      int availableCopies,
      ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          _statItem(
            'Book Titles',
            '$titleCount',
            Icons.menu_book,
          ),
          const SizedBox(width: 10),
          _statItem(
            'Total Copies',
            '$totalCopies',
            Icons.inventory_2_outlined,
          ),
          const SizedBox(width: 10),
          _statItem(
            'Available',
            '$availableCopies',
            Icons.check_circle_outline,
          ),
        ],
      ),
    );
  }

  Widget _statItem(String title, String value, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(
          vertical: 13,
          horizontal: 7,
        ),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFCF6),
          borderRadius: BorderRadius.circular(13),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: AppColors.secondary,
              size: 19,
            ),
            const SizedBox(height: 7),
            Text(
              value,
              style: TextStyle(
                color: AppColors.primary,
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.text.withValues(alpha: 0.6),
                fontSize: 9,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchField() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
      child: TextField(
        controller: searchController,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          hintText: 'Search by title or author...',
          prefixIcon: const Icon(Icons.search),
          filled: true,
          fillColor: const Color(0xFFFFFCF6),
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryFilters() {
    return SizedBox(
      height: 43,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        itemBuilder: (context, index) {
          final category = categories[index];
          final isSelected = selectedCategory == category;

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(category),
              selected: isSelected,
              onSelected: (_) {
                setState(() {
                  selectedCategory = category;
                });
              },
              selectedColor: AppColors.primary,
              backgroundColor: const Color(0xFFFFFCF6),
              showCheckmark: false,
              labelStyle: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: isSelected
                    ? Colors.white
                    : AppColors.primary,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              side: BorderSide(
                color: AppColors.primary.withValues(alpha: 0.1),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBookCard(
      Map<String, dynamic> book,
      int index,
      ) {
    final available = _number(
      book['availableCopies'] ?? book['available'],
    );

    final copies = _number(
      book['totalCopies'] ?? book['copies'],
    );

    final isAvailable = available > 0;

    final color = bookColors[index % bookColors.length];
    final icon = bookIcons[index % bookIcons.length];

    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFCF6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.07),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(
                icon,
                size: 43,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            (book['title'] ?? 'Untitled Book').toString(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: AppColors.primary,
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            (book['author'] ?? 'Unknown Author').toString(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: AppColors.text.withValues(alpha: 0.6),
              fontSize: 10,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  '$available / $copies available',
                  style: TextStyle(
                    color: AppColors.secondary,
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: isAvailable
                      ? const Color(0xFF347A50)
                      : const Color(0xFFC45151),
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Row(
            children: [
              Expanded(
                child: Text(
                  (book['category'] ?? 'Uncategorized').toString(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 9,
                    color: AppColors.text.withValues(alpha: 0.55),
                  ),
                ),
              ),
              InkWell(
                onTap: () => _showBookOptions(book),
                child: Icon(
                  Icons.more_horiz,
                  color: AppColors.primary,
                  size: 22,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showBookOptions(Map<String, dynamic> book) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(22),
        ),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  (book['title'] ?? 'Untitled Book').toString(),
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 15),
                ListTile(
                  leading: Icon(
                    Icons.edit_outlined,
                    color: AppColors.secondary,
                  ),
                  title: const Text('Edit Book'),
                  onTap: () {
                    Navigator.pop(context);
                    _showMessage(
                      'Book editing will be connected later.',
                    );
                  },
                ),
                ListTile(
                  leading: const Icon(
                    Icons.delete_outline,
                    color: Color(0xFFC45151),
                  ),
                  title: const Text('Remove Book'),
                  onTap: () {
                    Navigator.pop(context);
                    _confirmDelete(book);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _confirmDelete(Map<String, dynamic> book) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.background,
          title: const Text('Remove Book?'),
          content: Text(
            'Are you sure you want to remove '
                '"${book['title']}"?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(
                'Cancel',
                style: TextStyle(color: AppColors.secondary),
              ),
            ),
            TextButton(
              onPressed: () async {
                Navigator.pop(dialogContext);
                await _deleteBook(book);
              },
              child: const Text(
                'Remove',
                style: TextStyle(
                  color: Color(0xFFC45151),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _deleteBook(Map<String, dynamic> book) async {
    final bookId = book['id'];

    if (bookId == null) {
      _showMessage('Unable to identify this book.');
      return;
    }

    try {
      await _firestore
          .collection('books')
          .doc(bookId.toString())
          .delete();

      if (!mounted) return;

      _showMessage('Book removed successfully.');
    } catch (e) {
      if (!mounted) return;

      _showMessage('Could not remove book: $e');
    }
  }

  Widget _buildEmptyState() {
    final hasSearch = searchController.text.trim().isNotEmpty;
    final hasCategory = selectedCategory != 'All';

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.search_off,
            size: 55,
            color: AppColors.secondary.withValues(alpha: 0.6),
          ),
          const SizedBox(height: 12),
          Text(
            'No Books Found',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            hasSearch || hasCategory
                ? 'Try another title, author or category.'
                : 'Your book collection is currently empty.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: AppColors.text.withValues(alpha: 0.6),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 45,
              color: Colors.red.shade400,
            ),
            const SizedBox(height: 12),
            const Text(
              'Unable to Load Books',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              error,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11),
            ),
            const SizedBox(height: 15),
            ElevatedButton(
              onPressed: () {
                setState(() {});
              },
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}
