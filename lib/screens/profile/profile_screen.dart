import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';

import 'package:hyell_wallet/core/constants/app_colors.dart';
import 'package:hyell_wallet/services/auth_service.dart';
import 'package:hyell_wallet/services/profile_picture_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final ImagePicker _picker = ImagePicker();

  Map<String, dynamic>? _user;
  Uint8List? _picture;

  bool _loading = true;
  bool _uploading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final user = await AuthService.getMe();

      Uint8List? picture;

      try {
        picture = await ProfilePictureService.getPicture();
      } catch (_) {
        // Profile details can still load if the image fails.
      }

      if (!mounted) return;

      setState(() {
        _user = Map<String, dynamic>.from(user);
        _picture = picture;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  Future<void> _changePicture() async {
    if (_uploading) return;

    try {
      final picked = await _picker.pickImage(source: ImageSource.gallery);

      if (picked == null) return;

      final originalBytes = await picked.readAsBytes();

      final compressedBytes = await FlutterImageCompress.compressWithList(
        originalBytes,
        minWidth: 400,
        minHeight: 400,
        quality: 75,
        format: CompressFormat.jpeg,
      );

      if (compressedBytes.isEmpty) {
        throw Exception('Could not process image.');
      }

      if (!mounted) return;

      setState(() => _uploading = true);

      await ProfilePictureService.uploadPicture(
        imageBytes: compressedBytes,
        filename: 'profile.jpg',
      );

      if (!mounted) return;

      setState(() {
        _picture = compressedBytes;
        _uploading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile picture updated successfully.')),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() => _uploading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  Future<void> _deletePicture() async {
    if (_picture == null || _uploading) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove profile picture?'),
        content: const Text('Your profile picture will be removed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _uploading = true);

    try {
      await ProfilePictureService.deletePicture();

      if (!mounted) return;

      setState(() {
        _picture = null;
        _uploading = false;
      });

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Profile picture removed.')));
    } catch (e) {
      if (!mounted) return;

      setState(() => _uploading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  void _showPictureOptions() {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(
                    Icons.camera_alt_rounded,
                    color: AppColors.primary,
                  ),
                  title: const Text('Change profile picture'),
                  onTap: () {
                    Navigator.pop(context);
                    _changePicture();
                  },
                ),
                if (_picture != null)
                  ListTile(
                    leading: const Icon(
                      Icons.delete_outline_rounded,
                      color: Colors.red,
                    ),
                    title: const Text(
                      'Remove profile picture',
                      style: TextStyle(color: Colors.red),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      _deletePicture();
                    },
                  ),
                ListTile(
                  leading: Icon(
                    Icons.close_rounded,
                    color: isDark ? Colors.white70 : Colors.black54,
                  ),
                  title: const Text('Cancel'),
                  onTap: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _value(String key, {String fallback = 'Not added'}) {
    final value = _user?[key];

    if (value == null || value.toString().trim().isEmpty) {
      return fallback;
    }

    return value.toString();
  }

  String _memberSince() {
    final raw = _user?['created_at'] ?? _user?['createdAt'];

    if (raw == null) return 'Not available';

    try {
      final date = DateTime.parse(raw.toString());

      const months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ];

      return '${months[date.month - 1]} ${date.year}';
    } catch (_) {
      return raw.toString();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final textPrimary = isDark
        ? AppColors.textPrimaryDark
        : AppColors.textPrimary;

    final textSecondary = isDark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondary;

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,

      appBar: AppBar(
        backgroundColor: isDark
            ? AppColors.backgroundDark
            : AppColors.background,
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: textPrimary),
        title: Text(
          'Profile',
          style: TextStyle(
            color: textPrimary,
            fontSize: 19,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          IconButton(
            onPressed: _loading ? null : _loadProfile,
            icon: Icon(Icons.refresh_rounded, color: textPrimary),
            tooltip: 'Refresh profile',
          ),
        ],
      ),

      body: SafeArea(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              )
            : _error != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        color: Colors.red,
                        size: 45,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _error!,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: textPrimary),
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: _loadProfile,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const SizedBox(height: 10),

                    // PROFILE PHOTO
                    GestureDetector(
                      onTap: _showPictureOptions,
                      child: Stack(
                        children: [
                          CircleAvatar(
                            radius: 54,
                            backgroundColor: AppColors.primary,
                            backgroundImage: _picture != null
                                ? MemoryImage(_picture!)
                                : null,
                            child: _picture == null
                                ? Icon(
                                    Icons.person,
                                    size: 55,
                                    color: isDark ? Colors.black : Colors.white,
                                  )
                                : null,
                          ),

                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: Container(
                              padding: const EdgeInsets.all(9),
                              decoration: const BoxDecoration(
                                color: AppColors.primary,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.camera_alt_rounded,
                                size: 18,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    if (_uploading)
                      const Padding(
                        padding: EdgeInsets.only(top: 14),
                        child: SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.primary,
                          ),
                        ),
                      ),

                    const SizedBox(height: 16),

                    // USERNAME
                    Text(
                      _value('username', fallback: 'HYELL User'),
                      style: TextStyle(
                        color: textPrimary,
                        fontSize: 23,
                        fontWeight: FontWeight.w700,
                      ),
                    ),

                    const SizedBox(height: 5),

                    Text(
                      'HYELL Wallet',
                      style: TextStyle(color: textSecondary, fontSize: 14),
                    ),

                    const SizedBox(height: 30),

                    // DETAILS
                    _ProfileTile(
                      icon: Icons.person_outline_rounded,
                      title: 'Username',
                      value: _value('username'),
                      isDark: isDark,
                    ),

                    _ProfileTile(
                      icon: Icons.phone_outlined,
                      title: 'Phone Number',
                      value: _value('phone'),
                      isDark: isDark,
                    ),

                    _ProfileTile(
                      icon: Icons.email_outlined,
                      title: 'Email Address',
                      value: _value('email'),
                      isDark: isDark,
                    ),

                    _ProfileTile(
                      icon: Icons.calendar_today_outlined,
                      title: 'Member Since',
                      value: _memberSince(),
                      isDark: isDark,
                    ),

                    if (_user?['referral_code'] != null)
                      _ProfileTile(
                        icon: Icons.card_giftcard_rounded,
                        title: 'Referral Code',
                        value: _value('referral_code'),
                        isDark: isDark,
                      ),

                    if (_user?['email_verified'] != null)
                      _ProfileTile(
                        icon: Icons.verified_user_outlined,
                        title: 'Email Verification',
                        value: _user!['email_verified'] == true
                            ? 'Verified'
                            : 'Not verified',
                        isDark: isDark,
                      ),

                    const SizedBox(height: 20),
                  ],
                ),
              ),
      ),
    );
  }
}

class _ProfileTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final bool isDark;

  const _ProfileTile({
    required this.icon,
    required this.title,
    required this.value,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.dividerDark : AppColors.divider,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.primary.withOpacity(0.15)
                  : AppColors.primarySoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppColors.primary, size: 22),
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: isDark
                        ? AppColors.textSecondaryDark
                        : AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  value,
                  style: TextStyle(
                    color: isDark
                        ? AppColors.textPrimaryDark
                        : AppColors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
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
