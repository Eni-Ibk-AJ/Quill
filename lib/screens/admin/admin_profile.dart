
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/app_colors.dart';
import '../auth/login_screen.dart';

class AdminProfile extends StatefulWidget {
  const AdminProfile({super.key});

  @override
  State<AdminProfile> createState() => _AdminProfileState();
}

class _AdminProfileState extends State<AdminProfile> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Stream<DocumentSnapshot<Map<String, dynamic>>>? _profileStream;

  bool isSaving = false;

  @override
  void initState() {
    super.initState();

    final user = _auth.currentUser;

    if (user != null) {
      _profileStream = _firestore
          .collection('users')
          .doc(user.uid)
          .snapshots();
    }
  }

  DocumentReference<Map<String, dynamic>> get _userDocument {
    return _firestore
        .collection('users')
        .doc(_auth.currentUser!.uid);
  }

  void _showMessage(String message, {bool error = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? Colors.red.shade700 : AppColors.primary,
      ),
    );
  }

  // EDIT PROFILE

  Future<void> _showEditProfile(String currentName) async {
    final nameController = TextEditingController(text: currentName);

    final formKey = GlobalKey<FormState>();

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: AppColors.background,
              title: Text(
                'Edit Profile',
                style: TextStyle(color: AppColors.primary),
              ),
              content: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: 'Full Name',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter your name';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 15),
                    TextFormField(
                      initialValue: _auth.currentUser?.email ?? '',
                      readOnly: true,
                      decoration: const InputDecoration(
                        labelText: 'Email Address',
                        prefixIcon: Icon(Icons.email_outlined),
                        helperText: 'Managed by Firebase Authentication',
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: isSaving
                      ? null
                      : () async {
                    if (!formKey.currentState!.validate()) return;

                    final newName = nameController.text.trim();

                    setDialogState(() => isSaving = true);

                    try {
                      await _userDocument.update({
                        'fullName': newName,
                        'updatedAt': FieldValue.serverTimestamp(),
                      });

                      await _auth.currentUser!
                          .updateDisplayName(newName);

                      if (!mounted) return;

                      Navigator.pop(dialogContext);
                      _showMessage('Profile updated successfully.');
                    } on FirebaseException catch (e) {
                      setDialogState(() => isSaving = false);

                      _showMessage(
                        e.code == 'permission-denied'
                            ? 'You do not have permission to update this profile.'
                            : 'Unable to update profile.',
                        error: true,
                      );
                    } catch (e) {
                      setDialogState(() => isSaving = false);

                      _showMessage(
                        'Something went wrong. Please try again.',
                        error: true,
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                  ),
                  child: isSaving
                      ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                      : const Text('Save Changes'),
                ),
              ],
            );
          },
        );
      },
    );

    nameController.dispose();
    if (mounted) setState(() => isSaving = false);
  }

  // CHANGE PASSWORD

  Future<void> _showChangePassword() async {
    final oldPasswordController = TextEditingController();
    final newPasswordController = TextEditingController();
    final confirmPasswordController = TextEditingController();

    final formKey = GlobalKey<FormState>();

    bool obscureOld = true;
    bool obscureNew = true;
    bool obscureConfirm = true;
    bool changingPassword = false;

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: AppColors.background,
              title: const Text('Change Password'),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: oldPasswordController,
                        obscureText: obscureOld,
                        decoration: InputDecoration(
                          labelText: 'Current Password',
                          suffixIcon: IconButton(
                            icon: Icon(
                              obscureOld
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                            ),
                            onPressed: () {
                              setDialogState(
                                    () => obscureOld = !obscureOld,
                              );
                            },
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Enter your current password';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: newPasswordController,
                        obscureText: obscureNew,
                        decoration: InputDecoration(
                          labelText: 'New Password',
                          suffixIcon: IconButton(
                            icon: Icon(
                              obscureNew
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                            ),
                            onPressed: () {
                              setDialogState(
                                    () => obscureNew = !obscureNew,
                              );
                            },
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.length < 8) {
                            return 'Password must be at least 8 characters';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: confirmPasswordController,
                        obscureText: obscureConfirm,
                        decoration: InputDecoration(
                          labelText: 'Confirm New Password',
                          suffixIcon: IconButton(
                            icon: Icon(
                              obscureConfirm
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                            ),
                            onPressed: () {
                              setDialogState(
                                    () => obscureConfirm = !obscureConfirm,
                              );
                            },
                          ),
                        ),
                        validator: (value) {
                          if (value != newPasswordController.text) {
                            return 'Passwords do not match';
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: changingPassword
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: changingPassword
                      ? null
                      : () async {
                    if (!formKey.currentState!.validate()) return;

                    final user = _auth.currentUser;
                    final email = user?.email;

                    if (user == null || email == null) {
                      _showMessage(
                        'Please log in again.',
                        error: true,
                      );
                      return;
                    }

                    setDialogState(() => changingPassword = true);

                    try {
                      final credential =
                      EmailAuthProvider.credential(
                        email: email,
                        password: oldPasswordController.text,
                      );

                      await user.reauthenticateWithCredential(
                        credential,
                      );

                      await user.updatePassword(
                        newPasswordController.text,
                      );

                      if (!mounted) return;

                      Navigator.pop(dialogContext);

                      _showMessage(
                        'Your password has been changed successfully.',
                      );
                    } on FirebaseAuthException catch (e) {
                      setDialogState(
                            () => changingPassword = false,
                      );

                      String message;

                      switch (e.code) {
                        case 'wrong-password':
                        case 'invalid-credential':
                          message = 'Your current password is incorrect.';
                          break;
                        case 'weak-password':
                          message = 'Please choose a stronger password.';
                          break;
                        case 'requires-recent-login':
                          message = 'Please log in again before changing your password.';
                          break;
                        default:
                          message = e.message ??
                              'Unable to change password.';
                      }

                      _showMessage(message, error: true);
                    } catch (e) {
                      setDialogState(
                            () => changingPassword = false,
                      );

                      _showMessage(
                        'Something went wrong. Please try again.',
                        error: true,
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                  ),
                  child: changingPassword
                      ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                      : const Text('Update Password'),
                ),
              ],
            );
          },
        );
      },
    );

    oldPasswordController.dispose();
    newPasswordController.dispose();
    confirmPasswordController.dispose();
  }

  // NOTIFICATION PREFERENCES

  Future<void> _updatePreference(
      String preference,
      bool value,
      ) async {
    try {
      await _userDocument.update({
        'preferences.$preference': value,
      });

      _showMessage('Notification preferences updated.');
    } on FirebaseException catch (e) {
      _showMessage(
        e.code == 'permission-denied'
            ? 'Permission denied. Check your Firestore rules.'
            : 'Unable to save notification preference.',
        error: true,
      );
    } catch (e) {
      _showMessage(
        'Something went wrong while saving your settings.',
        error: true,
      );
    }
  }

  // LOGOUT

  void _showLogoutConfirmation() {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.background,
          title: const Text('Log Out'),
          content: const Text(
            'Are you sure you want to log out of your admin account?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(dialogContext);

                try {
                  await _auth.signOut();

                  if (!mounted) return;

                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const LoginScreen(),
                    ),
                        (route) => false,
                  );
                } catch (e) {
                  _showMessage(
                    'Unable to log out. Please try again.',
                    error: true,
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red.shade700,
                foregroundColor: Colors.white,
              ),
              child: const Text('Log Out'),
            ),
          ],
        );
      },
    );
  }

  // REUSABLE WIDGETS

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, top: 25),
      child: Text(
        title,
        style: TextStyle(
          color: AppColors.text,
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _settingsTile({
    required IconData icon,
    required String title,
    String? subtitle,
    VoidCallback? onTap,
    Widget? trailing,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 15,
          vertical: 5,
        ),
        leading: Container(
          height: 40,
          width: 40,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            icon,
            color: AppColors.primary,
            size: 21,
          ),
        ),
        title: Text(
          title,
          style: TextStyle(
            color: AppColors.text,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: subtitle == null
            ? null
            : Text(
          subtitle,
          style: TextStyle(
            color: AppColors.text.withValues(alpha: 0.55),
            fontSize: 11,
          ),
        ),
        trailing: trailing ??
            Icon(
              Icons.chevron_right,
              color: AppColors.text.withValues(alpha: 0.5),
            ),
        onTap: onTap,
      ),
    );
  }

  // MAIN SCREEN

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;

    if (user == null || _profileStream == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: const Center(
          child: Text('Please log in to view your profile.'),
        ),
      );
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

        if (snapshot.hasError || !snapshot.hasData ||
            !snapshot.data!.exists) {
          return Scaffold(
            backgroundColor: AppColors.background,
            body: const Center(
              child: Text('Unable to load admin profile.'),
            ),
          );
        }

        final data = snapshot.data!.data() ?? {};

        final adminName =
        (data['fullName'] ?? user.displayName ?? 'Administrator')
            .toString();

        final adminEmail = user.email ?? '';

        final preferences =
        Map<String, dynamic>.from(data['preferences'] ?? {});

        final notificationsEnabled =
            preferences['pushNotifications'] ?? true;

        final emailNotifications =
            preferences['emailNotifications'] ?? true;

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            backgroundColor: AppColors.background,
            elevation: 0,
            title: Text(
              'Admin Profile',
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
                  // PROFILE HEADER

                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      children: [
                        CircleAvatar(
                          radius: 43,
                          backgroundColor:
                          Colors.white.withValues(alpha: 0.2),
                          child: const Icon(
                            Icons.admin_panel_settings_outlined,
                            color: Colors.white,
                            size: 42,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          adminName,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          adminEmail,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.8),
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            'LIBRARY ADMINISTRATOR',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1,
                            ),
                          ),
                        ),
                        const SizedBox(height: 17),
                        OutlinedButton.icon(
                          onPressed: () => _showEditProfile(adminName),
                          icon: const Icon(
                            Icons.edit_outlined,
                            size: 17,
                          ),
                          label: const Text('Edit Profile'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // ACCOUNT SETTINGS

                  _sectionTitle('Account Settings'),

                  _settingsTile(
                    icon: Icons.person_outline,
                    title: 'Personal Information',
                    subtitle: 'Manage your admin details',
                    onTap: () => _showEditProfile(adminName),
                  ),

                  _settingsTile(
                    icon: Icons.lock_outline,
                    title: 'Change Password',
                    subtitle: 'Update your account password',
                    onTap: _showChangePassword,
                  ),

                  // NOTIFICATIONS

                  _sectionTitle('Notifications'),

                  _settingsTile(
                    icon: Icons.notifications_outlined,
                    title: 'Push Notifications',
                    subtitle: 'Receive library activity notifications',
                    trailing: Switch(
                      value: notificationsEnabled,
                      activeThumbColor: AppColors.primary,
                      onChanged: (value) {
                        _updatePreference('pushNotifications', value);
                      },
                    ),
                  ),

                  _settingsTile(
                    icon: Icons.email_outlined,
                    title: 'Email Notifications',
                    subtitle: 'Receive updates through email',
                    trailing: Switch(
                      value: emailNotifications,
                      activeThumbColor: AppColors.primary,
                      onChanged: (value) {
                        _updatePreference('emailNotifications', value);
                      },
                    ),
                  ),

                  // LIBRARY SETTINGS

                  _sectionTitle('Library Settings'),

                  _settingsTile(
                    icon: Icons.info_outline,
                    title: 'About Quill',
                    subtitle: 'Library management system',
                    onTap: () {
                      showAboutDialog(
                        context: context,
                        applicationName: 'QUILL',
                        applicationVersion: '1.0.0',
                        applicationLegalese:
                        'Library Management System',
                      );
                    },
                  ),

                  _settingsTile(
                    icon: Icons.help_outline,
                    title: 'Help & Support',
                    subtitle: 'Get assistance with your account',
                    onTap: () {
                      _showMessage(
                        'Help and support will be available soon.',
                      );
                    },
                  ),

                  const SizedBox(height: 25),

                  // LOGOUT

                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _showLogoutConfirmation,
                      icon: const Icon(Icons.logout),
                      label: const Text('Log Out'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red.shade700,
                        side: BorderSide(
                          color: Colors.red.shade300,
                        ),
                        padding: const EdgeInsets.all(15),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  Center(
                    child: Text(
                      'QUILL LIBRARY MANAGEMENT SYSTEM',
                      style: TextStyle(
                        color: AppColors.text.withValues(alpha: 0.4),
                        fontSize: 10,
                        letterSpacing: 1,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),

                  const SizedBox(height: 15),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
