
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/constants/app_colors.dart';

class AddBook extends StatefulWidget {
  const AddBook({super.key});

  @override
  State<AddBook> createState() => _AddBookState();
}

class _AddBookState extends State<AddBook> {
  final _formKey = GlobalKey<FormState>();

  final titleController = TextEditingController();
  final authorController = TextEditingController();
  final isbnController = TextEditingController();
  final publisherController = TextEditingController();
  final yearController = TextEditingController();
  final copiesController = TextEditingController();

  bool isLoading = false;

  String? selectedCategory;
  String? selectedLanguage = 'English';

  final categories = [
    'Fiction',
    'Science',
    'Technology',
    'Biography',
    'Business',
    'History',
    'Self Development',
    'Education',
    'Literature',
    'Other',
  ];

  final languages = [
    'English',
    'French',
    'Spanish',
    'Arabic',
    'Other',
  ];

  @override
  void dispose() {
    titleController.dispose();
    authorController.dispose();
    isbnController.dispose();
    publisherController.dispose();
    yearController.dispose();
    copiesController.dispose();
    super.dispose();
  }

  String? _validateRequired(String? value, String field) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter the $field';
    }
    return null;
  }

  Future<void> _submitBook() async {
    if (!_formKey.currentState!.validate()) return;

    if (selectedCategory == null || selectedLanguage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a category and language.'),
        ),
      );
      return;
    }

    final year = int.tryParse(yearController.text.trim());
    final copies = int.tryParse(copiesController.text.trim());

    if (year == null || year < 1000 || year > DateTime.now().year) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter a valid publication year.'),
        ),
      );
      return;
    }

    if (copies == null || copies < 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter at least one copy.'),
        ),
      );
      return;
    }

    setState(() => isLoading = true);

    try {
      final isbn = isbnController.text.trim();

      // Check whether this ISBN already exists.
      final existingBook = await FirebaseFirestore.instance
          .collection('books')
          .where('isbn', isEqualTo: isbn)
          .limit(1)
          .get();

      if (existingBook.docs.isNotEmpty) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('A book with this ISBN already exists.'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }

      // Save the book to Firestore.
      await FirebaseFirestore.instance.collection('books').add({
        'title': titleController.text.trim(),
        'author': authorController.text.trim(),
        'isbn': isbn,
        'category': selectedCategory,
        'publisher': publisherController.text.trim(),
        'year': year,
        'language': selectedLanguage,
        'totalCopies': copies,
        'availableCopies': copies,
        'status': 'active',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      _clearForm();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Book successfully added to your collection!'),
          backgroundColor: Colors.green,
        ),
      );
    } on FirebaseException catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.code == 'permission-denied'
                ? 'You do not have permission to add books.'
                : 'Unable to save book. Please try again.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Something went wrong while saving the book.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  void _clearForm() {
    _formKey.currentState!.reset();

    titleController.clear();
    authorController.clear();
    isbnController.clear();
    publisherController.clear();
    yearController.clear();
    copiesController.clear();

    setState(() {
      selectedCategory = null;
      selectedLanguage = 'English';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppColors.primary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Add New Book',
          style: TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.bold,
            fontSize: 19,
          ),
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildIntro(),
                const SizedBox(height: 24),
                _buildSectionTitle('Book Information'),
                const SizedBox(height: 14),

                _buildTextField(
                  controller: titleController,
                  label: 'Book Title',
                  hint: 'Enter the full book title',
                  icon: Icons.menu_book_outlined,
                  validator: (value) =>
                      _validateRequired(value, 'book title'),
                ),

                _buildTextField(
                  controller: authorController,
                  label: 'Author',
                  hint: 'Enter the authors name',
                  icon: Icons.person_outline,
                  validator: (value) =>
                      _validateRequired(value, 'author name'),
                ),

                _buildDropdown(
                  label: 'Category',
                  hint: 'Select a category',
                  value: selectedCategory,
                  items: categories,
                  onChanged: (value) {
                    setState(() => selectedCategory = value);
                  },
                ),

                _buildTextField(
                  controller: isbnController,
                  label: 'ISBN',
                  hint: 'Enter the ISBN number',
                  icon: Icons.qr_code,
                  validator: (value) =>
                      _validateRequired(value, 'ISBN'),
                ),

                const SizedBox(height: 12),
                _buildSectionTitle('Publication Details'),
                const SizedBox(height: 14),

                _buildTextField(
                  controller: publisherController,
                  label: 'Publisher',
                  hint: 'Enter publisher name',
                  icon: Icons.business_outlined,
                  validator: (value) =>
                      _validateRequired(value, 'publisher'),
                ),

                _buildTextField(
                  controller: yearController,
                  label: 'Publication Year',
                  hint: 'e.g. 2024',
                  icon: Icons.calendar_today_outlined,
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter the publication year';
                    }

                    final year = int.tryParse(value.trim());

                    if (year == null ||
                        year < 1000 ||
                        year > DateTime.now().year) {
                      return 'Enter a valid publication year';
                    }

                    return null;
                  },
                ),

                _buildDropdown(
                  label: 'Language',
                  hint: 'Select language',
                  value: selectedLanguage,
                  items: languages,
                  onChanged: (value) {
                    setState(() => selectedLanguage = value);
                  },
                ),

                const SizedBox(height: 12),
                _buildSectionTitle('Inventory'),
                const SizedBox(height: 14),

                _buildTextField(
                  controller: copiesController,
                  label: 'Number of Copies',
                  hint: 'How many copies are available?',
                  icon: Icons.inventory_2_outlined,
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter the number of copies';
                    }

                    final copies = int.tryParse(value.trim());

                    if (copies == null || copies < 1) {
                      return 'Enter at least one copy';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 25),
                _buildSubmitButton(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIntro() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.library_add_outlined,
            color: Color(0xFFE8D6A8),
            size: 32,
          ),
          const SizedBox(width: 13),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Expand Your Collection',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Enter the book details below to add it to your library.',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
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

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: AppColors.primary,
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    required String? Function(String?) validator,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: AppColors.primary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: controller,
            validator: validator,
            keyboardType: keyboardType,
            decoration: InputDecoration(
              hintText: hint,
              prefixIcon: Icon(
                icon,
                color: AppColors.secondary,
                size: 20,
              ),
              filled: true,
              fillColor: const Color(0xFFFFFCF6),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 15,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: BorderSide(
                  color: AppColors.primary.withValues(alpha: 0.08),
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: BorderSide(
                  color: AppColors.secondary,
                  width: 1.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDropdown({
    required String label,
    required String hint,
    required String? value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: AppColors.primary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: value,
            isExpanded: true,
            decoration: InputDecoration(
              filled: true,
              fillColor: const Color(0xFFFFFCF6),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 14,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: BorderSide(
                  color: AppColors.primary.withValues(alpha: 0.08),
                ),
              ),
            ),
            hint: Text(
              hint,
              style: TextStyle(
                color: AppColors.text.withValues(alpha: 0.45),
                fontSize: 12,
              ),
            ),
            items: items.map((item) {
              return DropdownMenuItem<String>(
                value: item,
                child: Text(
                  item,
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 12,
                  ),
                ),
              );
            }).toList(),
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      height: 53,
      child: ElevatedButton.icon(
        onPressed: isLoading ? null : _submitBook,
        icon: isLoading
            ? const SizedBox(
          width: 19,
          height: 19,
          child: CircularProgressIndicator(
            color: Colors.white,
            strokeWidth: 2,
          ),
        )
            : const Icon(Icons.add, color: Colors.white),
        label: Text(
          isLoading ? 'Saving Book...' : 'Add Book to Collection',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          disabledBackgroundColor:
          AppColors.primary.withValues(alpha: 0.6),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
        ),
      ),
    );
  }
}
