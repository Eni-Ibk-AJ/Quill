import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../core/constants/app_colors.dart';

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  final List<Map<String, dynamic>> monthlyBorrowing = const [
    {'month': 'Jun', 'value': 18},
    {'month': 'Jul', 'value': 25},
    {'month': 'Aug', 'value': 32},
    {'month': 'Sep', 'value': 22},
    {'month': 'Oct', 'value': 38},
    {'month': 'Nov', 'value': 45},
  ];

  final List<Map<String, dynamic>> categories = const [
    {'name': 'Programming', 'value': 35, 'color': Color(0xFF285C42)},
    {'name': 'Science', 'value': 25, 'color': Color(0xFF7D9B70)},
    {'name': 'Fiction', 'value': 20, 'color': Color(0xFFC5A46D)},
    {'name': 'Business', 'value': 20, 'color': Color(0xFFB5C9A8)},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: Text(
          'Reports & Analytics',
          style: TextStyle(
            color: AppColors.text,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: IconThemeData(color: AppColors.text),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Library Overview',
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'A summary of your library activities and performance.',
                style: TextStyle(
                  color: AppColors.text.withValues(alpha: 0.65),
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 22),

              // Summary statistics
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.55,
                children: [
                  _statCard(
                    'Total Books',
                    '1,248',
                    Icons.menu_book_outlined,
                    'Books in collection',
                  ),
                  _statCard(
                    'Members',
                    '356',
                    Icons.people_outline,
                    'Registered members',
                  ),
                  _statCard(
                    'Borrowed Books',
                    '184',
                    Icons.bookmark_added_outlined,
                    'Currently borrowed',
                  ),
                  _statCard(
                    'Overdue Books',
                    '12',
                    Icons.warning_amber_rounded,
                    'Awaiting return',
                  ),
                ],
              ),
              const SizedBox(height: 28),

              // Borrowing activity chart
              _sectionTitle('Borrowing Activity'),
              const SizedBox(height: 6),
              Text(
                'Monthly borrowing statistics',
                style: TextStyle(
                  color: AppColors.text.withValues(alpha: 0.6),
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 16),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(12, 20, 20, 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: SizedBox(
                  height: 230,
                  child: BarChart(
                    BarChartData(
                      maxY: 50,
                      minY: 0,
                      alignment: BarChartAlignment.spaceAround,
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        horizontalInterval: 10,
                        getDrawingHorizontalLine: (value) {
                          return FlLine(
                            color: Colors.grey.withValues(alpha: 0.15),
                            strokeWidth: 1,
                          );
                        },
                      ),
                      borderData: FlBorderData(show: false),
                      barTouchData: BarTouchData(
                        enabled: true,
                        touchTooltipData: BarTouchTooltipData(
                          getTooltipItem: (
                              group,
                              groupIndex,
                              rod,
                              rodIndex,
                              ) {
                            return BarTooltipItem(
                              '${rod.toY.toInt()} books',
                              const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            );
                          },
                        ),
                      ),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 32,
                            interval: 10,
                            getTitlesWidget: (value, meta) {
                              return Text(
                                value.toInt().toString(),
                                style: TextStyle(
                                  color: AppColors.text.withValues(
                                    alpha: 0.6,
                                  ),
                                  fontSize: 10,
                                ),
                              );
                            },
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 30,
                            getTitlesWidget: (value, meta) {
                              final index = value.toInt();

                              if (index < 0 ||
                                  index >= monthlyBorrowing.length) {
                                return const SizedBox.shrink();
                              }

                              return Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                  monthlyBorrowing[index]['month'],
                                  style: TextStyle(
                                    color: AppColors.text.withValues(
                                      alpha: 0.65,
                                    ),
                                    fontSize: 11,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      barGroups: List.generate(
                        monthlyBorrowing.length,
                            (index) {
                          return BarChartGroupData(
                            x: index,
                            barRods: [
                              BarChartRodData(
                                toY: monthlyBorrowing[index]['value']
                                    .toDouble(),
                                width: 19,
                                color: AppColors.primary,
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(6),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 28),

              // Category distribution
              _sectionTitle('Books by Category'),
              const SizedBox(height: 6),
              Text(
                'Distribution of books across categories',
                style: TextStyle(
                  color: AppColors.text.withValues(alpha: 0.6),
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 16),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  children: [
                    SizedBox(
                      height: 190,
                      child: PieChart(
                        PieChartData(
                          sectionsSpace: 3,
                          centerSpaceRadius: 35,
                          sections: categories.map((category) {
                            return PieChartSectionData(
                              value: category['value'].toDouble(),
                              color: category['color'],
                              radius: 48,
                              title: '${category['value']}%',
                              titleStyle: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),

                    ...categories.map((category) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        child: Row(
                          children: [
                            Container(
                              height: 12,
                              width: 12,
                              decoration: BoxDecoration(
                                color: category['color'],
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                category['name'],
                                style: TextStyle(
                                  color: AppColors.text,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            Text(
                              '${category['value']}%',
                              style: TextStyle(
                                color: AppColors.text,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 28),

              // Recent activity
              _sectionTitle('Recent Activity'),
              const SizedBox(height: 14),

              _activityItem(
                Icons.bookmark_added_outlined,
                'Book borrowed',
                'Sarah Johnson borrowed Atomic Habits.',
                'Today',
                Colors.green,
              ),
              _activityItem(
                Icons.person_add_alt_1_outlined,
                'New member registered',
                'A new member joined the library.',
                'Yesterday',
                Colors.blue,
              ),
              _activityItem(
                Icons.assignment_turned_in_outlined,
                'Return confirmed',
                'Clean Code was successfully returned.',
                '10 Nov 2026',
                Colors.orange,
              ),
              _activityItem(
                Icons.menu_book_outlined,
                'New book added',
                'A new title was added to the collection.',
                '09 Nov 2026',
                Colors.purple,
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: TextStyle(
        color: AppColors.text,
        fontSize: 17,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _statCard(
      String title,
      String value,
      IconData icon,
      String subtitle,
      ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            color: AppColors.primary,
            size: 23,
          ),
          const SizedBox(height: 9),
          Text(
            value,
            style: TextStyle(
              color: AppColors.text,
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            title,
            style: TextStyle(
              color: AppColors.text,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: AppColors.text.withValues(alpha: 0.55),
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  Widget _activityItem(
      IconData icon,
      String title,
      String description,
      String date,
      Color color,
      ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 40,
            width: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: color,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: TextStyle(
                    color: AppColors.text.withValues(alpha: 0.65),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  date,
                  style: TextStyle(
                    color: AppColors.text.withValues(alpha: 0.45),
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
