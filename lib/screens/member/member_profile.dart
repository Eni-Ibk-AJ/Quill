
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/app_colors.dart';
import '../auth/login_screen.dart';
import '../../services/auth_service.dart';

class MemberProfile extends StatefulWidget {
  const MemberProfile({super.key});

  @override
  State<MemberProfile> createState() => _MemberProfileState();
}

class _MemberProfileState extends State<MemberProfile> {
  final AuthService _authService = AuthService();

  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _profileStream;

  @override
  void initState() {
    super.initState();

    final user = FirebaseAuth.instance.currentUser;

    if (user != null) {
      _profileStream = FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .snapshots();
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return _buildError('You are not logged in.');
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _profileStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            backgroundColor: AppColors.background,
            body: Center(
              child: CircularProgressIndicator(
                color: AppColors.primary,
              ),
            ),
          );
        }

        if (snapshot.hasError ||
            !snapshot.hasData ||
            !snapshot.data!.exists) {
          return _buildError('Unable to load your profile.');
        }

        final data = snapshot.data!.data()!;

        final memberName = data['fullName'] ?? 'Member';
        final memberEmail = data['email'] ?? user.email ?? '';
        final memberPhone = data['phone'] ?? 'Not provided';
        final memberId = 'QUI-${user.uid.substring(0, 8).toUpperCase()}';
        const membershipType = 'Standard Member';
        final accountStatus = data['status'] ?? 'active';

        return Scaffold(
          backgroundColor: AppColors.background,
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(),

                  const SizedBox(height: 25),

                  _buildProfileCard(
                    memberName,
                    memberEmail,
                    membershipType,
                  ),

                  const SizedBox(height: 25),

                  _buildSectionTitle('Account Information'),

                  const SizedBox(height: 12),

                  _buildInformationCard(
                    memberName,
                    memberEmail,
                    memberPhone,
                    memberId,
                    membershipType,
                    accountStatus,
                  ),

                  const SizedBox(height: 25),

                  _buildSectionTitle('Account Settings'),

                  const SizedBox(height: 12),

                  _buildSettingsCard(context),

                  const SizedBox(height: 25),

                  _buildLogoutButton(context),

                  const SizedBox(height: 20),

                  Center(
                    child: Text(
                      'QUILL LIBRARY • Version 1.0.0',
                      style: TextStyle(
                        fontSize: 10,
                        letterSpacing: 1,
                        color: AppColors.text.withValues(alpha: 0.45),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildError(String message) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Text(
          message,
          style: TextStyle(color: AppColors.primary),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Text(
      'My Profile',
      style: TextStyle(
        fontSize: 27,
        fontWeight: FontWeight.bold,
        color: AppColors.primary,
      ),
    );
  }

  Widget _buildProfileCard(
      String memberName,
      String memberEmail,
      String membershipType,
      ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Container(
            width: 85,
            height: 85,
            decoration: BoxDecoration(
              color: const Color(0xFFE8D6A8),
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.5),
                width: 3,
              ),
            ),
            child: Icon(
              Icons.person,
              size: 45,
              color: AppColors.primary,
            ),
          ),

          const SizedBox(height: 14),

          Text(
            memberName,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 5),

          Text(
            memberEmail,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.75),
              fontSize: 12,
            ),
          ),

          const SizedBox(height: 15),

          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 15,
              vertical: 7,
            ),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              membershipType,
              style: const TextStyle(
                color: Color(0xFFE8D6A8),
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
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

  Widget _buildInformationCard(
      String name,
      String email,
      String phone,
      String memberId,
      String membershipType,
      String status,
      ) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFCF6),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          _informationRow(
            Icons.person_outline,
            'Full Name',
            name,
          ),

          _informationDivider(),

          _informationRow(
            Icons.email_outlined,
            'Email Address',
            email,
          ),

          _informationDivider(),

          _informationRow(
            Icons.phone_outlined,
            'Phone Number',
            phone,
          ),

          _informationDivider(),

          _informationRow(
            Icons.badge_outlined,
            'Membership ID',
            memberId,
          ),

          _informationDivider(),

          _informationRow(
            Icons.card_membership_outlined,
            'Membership Type',
            membershipType,
          ),

          _informationDivider(),

          _informationRow(
            Icons.verified_user_outlined,
            'Account Status',
            status.toUpperCase(),
          ),
        ],
      ),
    );
  }

  Widget _informationRow(
      IconData icon,
      String label,
      String value,
      ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Row(
        children: [
          Icon(
            icon,
            color: AppColors.secondary,
            size: 21,
          ),

          const SizedBox(width: 13),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.text.withValues(alpha: 0.55),
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  value,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _informationDivider() {
    return Divider(
      height: 1,
      color: AppColors.primary.withValues(alpha: 0.08),
    );
  }

  Widget _buildSettingsCard(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFFFCF6),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          _settingsTile(
            icon: Icons.edit_outlined,
            title: 'Edit Profile',
            subtitle: 'Update your personal information',
            onTap: () => _showMessage(
              context,
              'Profile editing will be connected later.',
            ),
          ),

          _settingsDivider(),

          _settingsTile(
            icon: Icons.lock_outline,
            title: 'Change Password',
            subtitle: 'Update your account password',
            onTap: () => _showMessage(
              context,
              'Password management will be connected later.',
            ),
          ),

          _settingsDivider(),

          _settingsTile(
            icon: Icons.help_outline,
            title: 'Help & Support',
            subtitle: 'Get assistance with your account',
            onTap: () => _showMessage(
              context,
              'Support information will be added later.',
            ),
          ),

          _settingsDivider(),

          _settingsTile(
            icon: Icons.info_outline,
            title: 'About Quill',
            subtitle: 'Learn more about our library',
            onTap: () => _showMessage(
              context,
              'Quill Library Management System.',
            ),
          ),
        ],
      ),
    );
  }

  Widget _settingsTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 5,
      ),
      leading: Icon(
        icon,
        color: AppColors.secondary,
        size: 22,
      ),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.primary,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(
          fontSize: 10,
          color: AppColors.text.withValues(alpha: 0.55),
        ),
      ),
      trailing: Icon(
        Icons.chevron_right,
        color: AppColors.text.withValues(alpha: 0.4),
      ),
    );
  }

  Widget _settingsDivider() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Divider(
        height: 1,
        color: AppColors.primary.withValues(alpha: 0.08),
      ),
    );
  }

  Widget _buildLogoutButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton.icon(
        onPressed: () => _confirmLogout(context),
        icon: const Icon(
          Icons.logout,
          color: Color(0xFFC45151),
        ),
        label: const Text(
          'Log Out',
          style: TextStyle(
            color: Color(0xFFC45151),
            fontWeight: FontWeight.bold,
          ),
        ),
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: Color(0xFFE8B9B3)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
        ),
      ),
    );
  }

  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.background,
          title: Text(
            'Log Out?',
            style: TextStyle(color: AppColors.primary),
          ),
          content: const Text(
            'Are you sure you want to log out of your account?',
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

                try {
                  await _authService.logout();

                  if (!context.mounted) return;

                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const LoginScreen(),
                    ),
                        (route) => false,
                  );
                } catch (e) {
                  if (context.mounted) {
                    _showMessage(context, 'Unable to log out. Try again.');
                  }
                }
              },
              child: const Text(
                'Log Out',
                style: TextStyle(color: Color(0xFFC45151)),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}
