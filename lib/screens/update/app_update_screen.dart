import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants/app_colors.dart';
import '../../services/app_update_service.dart';
import '../splash/splash_screen.dart';

class AppUpdateScreen extends StatelessWidget {
  final AppUpdateInfo update;
  final bool mandatory;

  const AppUpdateScreen({
    super.key,
    required this.update,
    required this.mandatory,
  });

  Future<void> _openDownload() async {
    final uri = Uri.tryParse(update.downloadUrl);

    if (uri == null || uri.scheme != 'https') return;

    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);

      if (!opened) {
        debugPrint('HYELL: Unable to open update download URL.');
      }
    } catch (error) {
      debugPrint('HYELL: Update download error: $error');
    }
  }

  Future<void> _checkAgain(BuildContext context) async {
    final result = await AppUpdateService.checkForUpdate();

    if (!context.mounted) return;

    if (result == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Unable to verify the update. Please check your internet connection.',
          ),
        ),
      );
      return;
    }

    if (!result.forceUpdate) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const SplashScreen()),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'You still need to install the latest HYELL Wallet update.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    final background = dark ? AppColors.backgroundDark : AppColors.background;

    final surface = dark ? AppColors.surfaceDark : AppColors.surface;

    final foreground = dark ? AppColors.textPrimaryDark : AppColors.textPrimary;

    return PopScope(
      canPop: !mandatory,
      child: Scaffold(
        backgroundColor: background,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: const Icon(
                        Icons.system_update_rounded,
                        size: 52,
                        color: AppColors.primary,
                      ),
                    ),

                    const SizedBox(height: 28),

                    Text(
                      update.title,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 25,
                        height: 1.25,
                        fontWeight: FontWeight.w900,
                        color: foreground,
                      ),
                    ),

                    const SizedBox(height: 12),

                    Text(
                      update.message,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.7,
                        color: foreground.withValues(alpha: 0.65),
                      ),
                    ),

                    const SizedBox(height: 25),

                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: foreground.withValues(alpha: 0.08),
                        ),
                      ),
                      child: Column(
                        children: [
                          _versionRow(
                            'Current version',
                            '${update.currentVersion} (${update.currentBuild})',
                            foreground,
                          ),
                          const SizedBox(height: 14),
                          _versionRow(
                            'Latest version',
                            '${update.latestVersion} (${update.latestBuildNumber})',
                            foreground,
                          ),

                          if (update.releaseNotes != null &&
                              update.releaseNotes!.trim().isNotEmpty) ...[
                            const SizedBox(height: 20),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                "What's new",
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: foreground,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                update.releaseNotes!,
                                style: TextStyle(
                                  fontSize: 13,
                                  height: 1.6,
                                  color: foreground.withValues(alpha: 0.7),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),

                    const SizedBox(height: 28),

                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton.icon(
                        onPressed: _openDownload,
                        icon: const Icon(Icons.download_rounded),
                        label: const Text('Update HYELL Wallet'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                        ),
                      ),
                    ),

                    if (mandatory) ...[
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: OutlinedButton(
                          onPressed: () => _checkAgain(context),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: foreground,
                            side: BorderSide(
                              color: foreground.withValues(alpha: 0.2),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15),
                            ),
                          ),
                          child: const Text('I have updated — Check again'),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'This update is required before you can continue using HYELL Wallet.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.5,
                          color: foreground.withValues(alpha: 0.55),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _versionRow(String label, String value, Color foreground) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            color: foreground.withValues(alpha: 0.55),
          ),
        ),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: foreground,
            ),
          ),
        ),
      ],
    );
  }
}
