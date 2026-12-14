import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';

import '../../services/auth_service.dart';
import '../../services/profile_picture_service.dart';

class CompleteProfileScreen extends StatefulWidget {
  final void Function(bool verificationRequired, String email)
  onProfileSubmitted;

  const CompleteProfileScreen({super.key, required this.onProfileSubmitted});

  @override
  State<CompleteProfileScreen> createState() => _CompleteProfileScreenState();
}

class _CompleteProfileScreenState extends State<CompleteProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _picker = ImagePicker();

  Uint8List? _selectedImage;

  bool _isSubmitting = false;
  bool _isPickingImage = false;
  bool _photoRequiredError = false;

  String? _error;

  static const Color _green = Color(0xFF00C853);
  static const Color _darkGreen = Color(0xFF008F3C);

  Future<void> _pickImage() async {
    if (_isPickingImage || _isSubmitting) return;

    setState(() {
      _isPickingImage = true;
      _error = null;
    });

    try {
      final pickedFile = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 90,
      );

      if (pickedFile == null) return;

      final originalBytes = await pickedFile.readAsBytes();

      final compressedBytes = await FlutterImageCompress.compressWithList(
        originalBytes,
        minWidth: 400,
        minHeight: 400,
        quality: 75,
        format: CompressFormat.jpeg,
      );

      if (compressedBytes.isEmpty) {
        throw Exception('Could not process this image.');
      }

      if (!mounted) return;

      setState(() {
        _selectedImage = compressedBytes;
        _photoRequiredError = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = 'Could not select image. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() => _isPickingImage = false);
      }
    }
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    if (_selectedImage == null) {
      setState(() {
        _photoRequiredError = true;
        _error = null;
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _error = null;
      _photoRequiredError = false;
    });

    try {
      await ProfilePictureService.uploadPicture(
        imageBytes: _selectedImage!,
        filename: 'profile.jpg',
      );

      if (!mounted) return;

      final email = _emailController.text.trim().toLowerCase();

      final result = await AuthService.completeProfile(
        username: _usernameController.text.trim(),
        email: email,
      );

      if (!mounted) return;

      final requiresVerification =
          result['email_verification_required'] == true;

      widget.onProfileSubmitted(requiresVerification, email);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Widget _buildProfilePicture(ThemeData theme) {
    final isDark = theme.brightness == Brightness.dark;

    return Center(
      child: Column(
        children: [
          GestureDetector(
            onTap: _isSubmitting || _isPickingImage ? null : _pickImage,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 132,
              height: 132,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _photoRequiredError ? Colors.red : _green,
                boxShadow: [
                  BoxShadow(
                    color: _green.withValues(alpha: 0.18),
                    blurRadius: 22,
                    spreadRadius: 3,
                  ),
                ],
              ),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: ClipOval(
                      child: Container(
                        color: isDark
                            ? const Color(0xFF26352D)
                            : const Color(0xFFE8F8EF),
                        child: _selectedImage != null
                            ? Image.memory(
                                _selectedImage!,
                                fit: BoxFit.cover,
                                width: 124,
                                height: 124,
                              )
                            : const Icon(
                                Icons.person_rounded,
                                size: 76,
                                color: _darkGreen,
                              ),
                      ),
                    ),
                  ),

                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: _green,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: theme.scaffoldBackgroundColor,
                          width: 3,
                        ),
                      ),
                      child: _isPickingImage
                          ? const Padding(
                              padding: EdgeInsets.all(10),
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(
                              Icons.camera_alt_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          Text(
            _selectedImage != null
                ? 'Your profile picture'
                : 'Add your profile picture',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),

          const SizedBox(height: 5),

          Text(
            _selectedImage != null
                ? 'Tap to change your photo'
                : 'Tap the circle to choose a photo',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),

          const SizedBox(height: 10),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: _photoRequiredError
                  ? Colors.red.withValues(alpha: 0.1)
                  : _green.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(30),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _selectedImage != null
                      ? Icons.check_circle_rounded
                      : Icons.star_rounded,
                  size: 15,
                  color: _selectedImage != null ? _darkGreen : _green,
                ),
                const SizedBox(width: 5),
                Text(
                  _selectedImage != null
                      ? 'Photo selected'
                      : 'Profile picture required',
                  style: TextStyle(
                    color: _darkGreen,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),

          if (_photoRequiredError) ...[
            const SizedBox(height: 8),
            const Text(
              'Please add a profile picture to continue.',
              style: TextStyle(color: Colors.red, fontSize: 12),
            ),
          ],

          if (_selectedImage != null)
            TextButton(
              onPressed: _isSubmitting
                  ? null
                  : () {
                      setState(() {
                        _selectedImage = null;
                      });
                    },
              child: const Text(
                'Remove photo',
                style: TextStyle(color: Colors.red),
              ),
            ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 60,
                      width: 60,
                      decoration: BoxDecoration(
                        color: _green.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Icon(
                        Icons.person_add_alt_1_rounded,
                        color: _green,
                        size: 30,
                      ),
                    ),

                    const SizedBox(height: 26),

                    Text(
                      'Complete your profile',
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),

                    const SizedBox(height: 10),

                    Text(
                      'Let’s set up your HYELL identity. '
                      'Choose a username, add your email '
                      'and upload a profile photo to continue.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurface.withValues(alpha: 0.65),
                        height: 1.5,
                      ),
                    ),

                    const SizedBox(height: 32),

                    _buildProfilePicture(theme),

                    const SizedBox(height: 34),

                    const _FieldLabel('Username'),
                    const SizedBox(height: 8),

                    TextFormField(
                      controller: _usernameController,
                      textCapitalization: TextCapitalization.none,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r'[a-zA-Z0-9_]'),
                        ),
                        LengthLimitingTextInputFormatter(30),
                      ],
                      decoration: _decoration(
                        context,
                        hint: 'e.g. hyell_user',
                        prefix: Icons.alternate_email_rounded,
                      ),
                      validator: (value) {
                        final username = value?.trim() ?? '';

                        if (username.isEmpty) {
                          return 'Please choose a username.';
                        }

                        if (!RegExp(
                          r'^[a-zA-Z0-9_]{3,30}$',
                        ).hasMatch(username)) {
                          return 'Use 3–30 letters, numbers or underscores.';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 22),

                    const _FieldLabel('Email address'),
                    const SizedBox(height: 8),

                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      textCapitalization: TextCapitalization.none,
                      decoration: _decoration(
                        context,
                        hint: 'you@example.com',
                        prefix: Icons.email_outlined,
                      ),
                      validator: (value) {
                        final email = value?.trim() ?? '';

                        if (email.isEmpty) {
                          return 'Please enter your email address.';
                        }

                        if (!RegExp(
                          r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                        ).hasMatch(email)) {
                          return 'Enter a valid email address.';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 18),

                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.05)
                            : const Color(0xFFE8F8EF),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.info_outline_rounded, color: _green),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Your username becomes part of your HYELL '
                              'identity and referral code. You can use it '
                              'to invite friends.',
                              style: TextStyle(height: 1.45),
                            ),
                          ),
                        ],
                      ),
                    ),

                    if (_error != null) ...[
                      const SizedBox(height: 18),
                      Text(
                        _error!,
                        style: const TextStyle(
                          color: Colors.red,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],

                    const SizedBox(height: 28),

                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: FilledButton(
                        onPressed: _isSubmitting || _isPickingImage
                            ? null
                            : _submit,
                        style: FilledButton.styleFrom(
                          backgroundColor: _green,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                        ),
                        child: _isSubmitting
                            ? const SizedBox(
                                height: 22,
                                width: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                'Continue',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String label;

  const _FieldLabel(this.label);

  @override
  Widget build(BuildContext context) {
    return Text(label, style: const TextStyle(fontWeight: FontWeight.w700));
  }
}

InputDecoration _decoration(
  BuildContext context, {
  required String hint,
  required IconData prefix,
}) {
  return InputDecoration(
    hintText: hint,
    prefixIcon: Icon(prefix),
    filled: true,
    fillColor: Theme.of(
      context,
    ).colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide.none,
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(
        color: Theme.of(context).dividerColor.withValues(alpha: 0.4),
      ),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: Color(0xFF00C853), width: 1.5),
    ),
  );
}
