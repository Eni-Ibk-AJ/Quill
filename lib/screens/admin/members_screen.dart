
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/constants/app_colors.dart';

class MembersScreen extends StatefulWidget {
  const MembersScreen({super.key});

  @override
  State<MembersScreen> createState() => _MembersScreenState();
}

class _MembersScreenState extends State<MembersScreen> {
  final TextEditingController _searchController =
  TextEditingController();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String selectedFilter = 'All';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _memberName(Map<String, dynamic> member) {
    return (member['fullName'] ?? 'Unnamed Member').toString();
  }

  String _memberEmail(Map<String, dynamic> member) {
    return (member['email'] ?? 'No email').toString();
  }

  String _memberPhone(Map<String, dynamic> member) {
    return (member['phone'] ?? 'Not provided').toString();
  }

  String _memberId(Map<String, dynamic> member) {
    final storedId = member['memberId']?.toString();

    if (storedId != null && storedId.isNotEmpty) {
      return storedId;
    }

    final uid = member['uid']?.toString() ?? '';

    if (uid.isEmpty) return 'No ID';

    return 'QUI-${uid.substring(0, uid.length >= 8 ? 8 : uid.length).toUpperCase()}';
  }

  String _memberStatus(Map<String, dynamic> member) {
    final status = (member['status'] ?? 'active')
        .toString()
        .toLowerCase();

    return status == 'suspended' ? 'Suspended' : 'Active';
  }

  String _joinedDate(Map<String, dynamic> member) {
    final createdAt = member['createdAt'];

    DateTime? date;

    if (createdAt is Timestamp) {
      date = createdAt.toDate();
    } else if (createdAt is DateTime) {
      date = createdAt;
    }

    if (date == null) return 'Not available';

    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];

    return '${date.day.toString().padLeft(2, '0')} '
        '${months[date.month - 1]} ${date.year}';
  }

  List<Map<String, dynamic>> _filterMembers(
      List<Map<String, dynamic>> members,
      ) {
    final query = _searchController.text.trim().toLowerCase();

    return members.where((member) {
      final name = _memberName(member).toLowerCase();
      final email = _memberEmail(member).toLowerCase();
      final id = _memberId(member).toLowerCase();

      final matchesSearch = name.contains(query) ||
          email.contains(query) ||
          id.contains(query);

      final matchesFilter = selectedFilter == 'All' ||
          _memberStatus(member) == selectedFilter;

      return matchesSearch && matchesFilter;
    }).toList();
  }

  Future<void> _changeStatus(
      Map<String, dynamic> member,
      bool isCurrentlyActive,
      ) async {
    final uid = member['uid']?.toString();

    if (uid == null || uid.isEmpty) {
      _showMessage('Member ID is missing.');
      return;
    }

    final newStatus = isCurrentlyActive ? 'suspended' : 'active';

    try {
      await _firestore.collection('users').doc(uid).update({
        'status': newStatus,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      _showMessage(
        '${_memberName(member)} is now ${newStatus == 'active' ? 'Active' : 'Suspended'}.',
      );
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        'Unable to update member status. Check your Firestore rules.',
      );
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

  void showMemberDetails(Map<String, dynamic> member) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(28),
        ),
      ),
      builder: (sheetContext) {
        final isActive = _memberStatus(member) == 'Active';
        final name = _memberName(member);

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
                const SizedBox(height: 25),

                Center(
                  child: CircleAvatar(
                    radius: 38,
                    backgroundColor:
                    AppColors.primary.withValues(alpha: 0.12),
                    child: Text(
                      _initials(name),
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                Center(
                  child: Text(
                    name,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.text,
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 5),

                Center(
                  child: Text(
                    _memberId(member),
                    style: TextStyle(
                      color: AppColors.text.withValues(alpha: 0.6),
                    ),
                  ),
                ),
                const SizedBox(height: 25),

                _detailRow(
                  Icons.email_outlined,
                  'Email',
                  _memberEmail(member),
                ),
                _detailRow(
                  Icons.phone_outlined,
                  'Phone',
                  _memberPhone(member),
                ),
                _detailRow(
                  Icons.calendar_today_outlined,
                  'Joined',
                  _joinedDate(member),
                ),
                _detailRow(
                  Icons.verified_user_outlined,
                  'Status',
                  _memberStatus(member),
                ),

                const SizedBox(height: 25),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      final confirmed = await showDialog<bool>(
                        context: context,
                        builder: (dialogContext) => AlertDialog(
                          backgroundColor: AppColors.background,
                          title: Text(
                            isActive
                                ? 'Suspend Member?'
                                : 'Reactivate Member?',
                          ),
                          content: Text(
                            isActive
                                ? 'This will suspend $name\'s membership.'
                                : 'This will reactivate $name\'s membership.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () {
                                Navigator.pop(dialogContext, false);
                              },
                              child: const Text('Cancel'),
                            ),
                            ElevatedButton(
                              onPressed: () {
                                Navigator.pop(dialogContext, true);
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: isActive
                                    ? Colors.red.shade700
                                    : AppColors.primary,
                                foregroundColor: Colors.white,
                              ),
                              child: Text(
                                isActive ? 'Suspend' : 'Reactivate',
                              ),
                            ),
                          ],
                        ),
                      );

                      if (confirmed != true) return;

                      if (sheetContext.mounted) {
                        Navigator.pop(sheetContext);
                      }

                      await _changeStatus(member, isActive);
                    },
                    icon: Icon(
                      isActive
                          ? Icons.block
                          : Icons.check_circle_outline,
                    ),
                    label: Text(
                      isActive
                          ? 'Suspend Member'
                          : 'Reactivate Member',
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isActive
                          ? Colors.red.shade700
                          : AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.all(15),
                    ),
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

  String _initials(String name) {
    final parts = name
        .trim()
        .split(' ')
        .where((part) => part.isNotEmpty)
        .toList();

    if (parts.isEmpty) return '?';

    return parts
        .take(2)
        .map((part) => part[0].toUpperCase())
        .join();
  }

  Widget _detailRow(
      IconData icon,
      String label,
      String value,
      ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary, size: 20),
          const SizedBox(width: 12),
          SizedBox(
            width: 75,
            child: Text(
              label,
              style: TextStyle(
                color: AppColors.text.withValues(alpha: 0.6),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: AppColors.text,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statCard(
      String title,
      String value,
      IconData icon,
      ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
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

  Widget _buildMemberList(
      List<Map<String, dynamic>> members,
      ) {
    final displayedMembers = _filterMembers(members);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Registered Members',
              style: TextStyle(
                color: AppColors.text,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              '${displayedMembers.length} members',
              style: TextStyle(
                color: AppColors.text.withValues(alpha: 0.6),
                fontSize: 12,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        if (displayedMembers.isEmpty)
          const Padding(
            padding: EdgeInsets.all(30),
            child: Center(
              child: Text('No members found.'),
            ),
          )
        else
          ...displayedMembers.map((member) {
            final isActive = _memberStatus(member) == 'Active';
            final name = _memberName(member);

            return Card(
              color: Colors.white,
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.all(12),
                onTap: () => showMemberDetails(member),
                leading: CircleAvatar(
                  radius: 25,
                  backgroundColor:
                  AppColors.primary.withValues(alpha: 0.12),
                  child: Text(
                    _initials(name),
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                title: Text(
                  name,
                  style: TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_memberEmail(member)),
                      const SizedBox(height: 5),
                      Text(
                        _memberId(member),
                        style: const TextStyle(fontSize: 11),
                      ),
                      const SizedBox(height: 7),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: isActive
                              ? Colors.green.withValues(alpha: 0.1)
                              : Colors.red.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          _memberStatus(member),
                          style: TextStyle(
                            color: isActive
                                ? Colors.green.shade700
                                : Colors.red.shade700,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                trailing: Icon(
                  Icons.chevron_right,
                  color: AppColors.text.withValues(alpha: 0.5),
                ),
              ),
            );
          }),
      ],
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
          'Members',
          style: TextStyle(
            color: AppColors.text,
            fontWeight: FontWeight.bold,
            fontSize: 23,
          ),
        ),
        iconTheme: IconThemeData(color: AppColors.text),
      ),
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _firestore.collection('users').snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(25),
                  child: Text(
                    'Unable to load members.\n'
                        'Please check your Firestore permissions.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.text),
                  ),
                ),
              );
            }

            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            final members = snapshot.data!.docs
                .where((doc) {
              final data = doc.data();
              return (data['role'] ?? 'member')
                  .toString()
                  .toLowerCase() !=
                  'admin';
            })
                .map((doc) {
              return {
                ...doc.data(),
                'uid': doc.id,
              };
            })
                .toList();

            final activeCount = members
                .where((m) => _memberStatus(m) == 'Active')
                .length;

            final suspendedCount = members
                .where((m) => _memberStatus(m) == 'Suspended')
                .length;

            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Manage registered library members.',
                    style: TextStyle(
                      color: AppColors.text.withValues(alpha: 0.65),
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 22),

                  Row(
                    children: [
                      _statCard(
                        'Total Members',
                        '${members.length}',
                        Icons.people_outline,
                      ),
                      const SizedBox(width: 10),
                      _statCard(
                        'Active',
                        '$activeCount',
                        Icons.check_circle_outline,
                      ),
                      const SizedBox(width: 10),
                      _statCard(
                        'Suspended',
                        '$suspendedCount',
                        Icons.block,
                      ),
                    ],
                  ),
                  const SizedBox(height: 25),

                  TextField(
                    controller: _searchController,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: 'Search members...',
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),

                  Wrap(
                    spacing: 10,
                    children: ['All', 'Active', 'Suspended'].map((filter) {
                      final isSelected = selectedFilter == filter;

                      return ChoiceChip(
                        label: Text(filter),
                        selected: isSelected,
                        onSelected: (_) {
                          setState(() {
                            selectedFilter = filter;
                          });
                        },
                        selectedColor: AppColors.primary,
                        backgroundColor: Colors.white,
                        labelStyle: TextStyle(
                          color: isSelected
                              ? Colors.white
                              : AppColors.text,
                          fontWeight: FontWeight.w600,
                        ),
                        side: BorderSide.none,
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 22),

                  _buildMemberList(members),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
