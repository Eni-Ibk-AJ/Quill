import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/constants/app_colors.dart';
import 'login_screen.dart';
import 'register_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Botanical decorations
          Positioned(
            top: 0,
            left: 0,
            child: CustomPaint(
              size: const Size(150, 210),
              painter: BotanicalPainter(),
            ),
          ),

          Positioned(
            bottom: 0,
            right: 0,
            child: Transform.rotate(
              angle: 3.14,
              child: CustomPaint(
                size: const Size(150, 210),
                painter: BotanicalPainter(),
              ),
            ),
          ),

          // Main content
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: 25,
                vertical: 20,
              ),
              child: Column(
                children: [
                  const SizedBox(height: 35),

                  // Logo
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      Icon(
                        Icons.menu_book_rounded,
                        size: 75,
                        color: AppColors.primary,
                      ),
                      Positioned(
                        top: 0,
                        right: 2,
                        child: Icon(
                          Icons.spa_rounded,
                          size: 27,
                          color: AppColors.secondary,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 8),

                  Text(
                    'QUILL',
                    style: GoogleFonts.playfairDisplay(
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                      letterSpacing: 3,
                    ),
                  ),

                  const SizedBox(height: 5),

                  Text(
                    'Read. Learn. Grow.',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: AppColors.text,
                    ),
                  ),

                  const SizedBox(height: 40),

                  // Welcome heading
                  Text(
                    'Welcome to Quill Library!',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.playfairDisplay(
                      fontSize: 27,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                      height: 1.3,
                    ),
                  ),

                  const SizedBox(height: 12),

                  Text(
                    'Discover, borrow and explore thousands of books.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: AppColors.text,
                      height: 1.6,
                    ),
                  ),

                  const SizedBox(height: 30),

                  // Featured books
                  SizedBox(
                    height: 165,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: const [
                        BookCover(
                          title: 'ATOMIC HABITS',
                          author: 'James Clear',
                          color: Color(0xFFE8D9B8),
                          textColor: Color(0xFF735D3D),
                        ),
                        BookCover(
                          title: 'DUNE',
                          author: 'Frank Herbert',
                          color: Color(0xFF242D28),
                          textColor: Color(0xFFD5A35D),
                        ),
                        BookCover(
                          title: '1984',
                          author: 'George Orwell',
                          color: Color(0xFF7D342D),
                          textColor: Colors.white,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  // Page indicators
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _indicator(true),
                      _indicator(false),
                      _indicator(false),
                    ],
                  ),

                  const SizedBox(height: 35),

                  // Login button
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const LoginScreen(),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                      ),
                      child: Text(
                        'Login',
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Register button
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const RegisterScreen(),
                          ),
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: const BorderSide(
                          color: AppColors.primary,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                      ),
                      child: Text(
                        'Register',
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 18),

                  // About section
                  ExpansionTile(
                    title: Text(
                      'About Our Library',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: AppColors.primary,
                      ),
                    ),
                    iconColor: AppColors.primary,
                    collapsedIconColor: AppColors.primary,
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          'Quill Library makes discovering, '
                              'borrowing and enjoying books easier. '
                              'A space where knowledge grows.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            height: 1.6,
                            color: AppColors.text,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 15),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  static Widget _indicator(bool active) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 3),
      height: 7,
      width: active ? 18 : 7,
      decoration: BoxDecoration(
        color: active
            ? AppColors.primary
            : AppColors.secondary.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(10),
      ),
    );
  }
}


// Featured book cover widget
class BookCover extends StatelessWidget {
  final String title;
  final String author;
  final Color color;
  final Color textColor;

  const BookCover({
    super.key,
    required this.title,
    required this.author,
    required this.color,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 92,
      height: 150,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 7,
            offset: const Offset(2, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(
            Icons.auto_stories_rounded,
            color: textColor.withValues(alpha: 0.8),
            size: 28,
          ),
          Text(
            title,
            textAlign: TextAlign.center,
            style: GoogleFonts.playfairDisplay(
              color: textColor,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            author,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              color: textColor,
              fontSize: 8,
            ),
          ),
        ],
      ),
    );
  }
}


// Botanical decoration painter
class BotanicalPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final leafPaint = Paint()
      ..color = AppColors.secondary.withValues(alpha: 0.35)
      ..style = PaintingStyle.fill;

    final stemPaint = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.5)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final stem = Path()
      ..moveTo(10, size.height)
      ..quadraticBezierTo(
        35,
        size.height * 0.45,
        size.width * 0.8,
        10,
      );

    canvas.drawPath(stem, stemPaint);

    void drawLeaf(double x, double y, double angle) {
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(angle);

      final leaf = Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(15, -25, 38, -8)
        ..quadraticBezierTo(22, 15, 0, 0);

      canvas.drawPath(leaf, leafPaint);

      canvas.restore();
    }

    drawLeaf(25, size.height * 0.75, -0.5);
    drawLeaf(40, size.height * 0.58, 0.5);
    drawLeaf(60, size.height * 0.42, -0.6);
    drawLeaf(80, size.height * 0.27, 0.5);
    drawLeaf(100, size.height * 0.12, -0.5);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return false;
  }
}
