import 'package:flutter/material.dart';

class MoreScreen extends StatelessWidget {
  final ValueChanged<int> onNavigateTab;
  final VoidCallback onOpenAirtime;

  const MoreScreen({
    super.key,
    required this.onNavigateTab,
    required this.onOpenAirtime,
  });

  void _navigate(BuildContext context, int index) {
    Navigator.of(context).pop();
    onNavigateTab(index);
  }

  void _openAirtime(BuildContext context) {
    Navigator.of(context).pop();
    onOpenAirtime();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final services = [
      _Service(
        title: 'Home',
        subtitle: 'Your wallet dashboard',
        icon: Icons.home_rounded,
        color: const Color(0xFF219653),
        onTap: () => _navigate(context, 0),
      ),
      _Service(
        title: 'HYELL Rewards',
        subtitle: 'Explore your rewards',
        icon: Icons.diamond_rounded,
        color: const Color(0xFF9B51E0),
        onTap: () => _navigate(context, 1),
      ),
      _Service(
        title: 'Mobile Data',
        subtitle: 'Buy affordable data bundles',
        icon: Icons.wifi_rounded,
        color: const Color(0xFF2F80ED),
        onTap: () => _navigate(context, 2),
      ),
      _Service(
        title: 'Airtime',
        subtitle: 'Recharge any network',
        icon: Icons.phone_android_rounded,
        color: const Color(0xFFF2994A),
        onTap: () => _openAirtime(context),
      ),
      _Service(
        title: 'Transaction History',
        subtitle: 'View your wallet activity',
        icon: Icons.receipt_long_rounded,
        color: const Color(0xFF27AE60),
        onTap: () => _navigate(context, 3),
      ),
      _Service(
        title: 'My Profile',
        subtitle: 'Manage your account',
        icon: Icons.person_rounded,
        color: const Color(0xFF56CCF2),
        onTap: () => _navigate(context, 4),
      ),
    ];

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text(
          'More Services',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        centerTitle: false,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 125),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF087A45), Color(0xFF16A765)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(23),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.grid_view_rounded, color: Colors.white, size: 30),
                SizedBox(height: 15),
                Text(
                  'Everything HYELL',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Access your wallet services and manage your account in one place.',
                  style: TextStyle(
                    color: Colors.white70,
                    height: 1.5,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 26),

          const Text(
            'AVAILABLE SERVICES',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.1,
            ),
          ),

          const SizedBox(height: 13),

          ...services.map(
            (service) => Padding(
              padding: const EdgeInsets.only(bottom: 11),
              child: Material(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(17),
                child: InkWell(
                  borderRadius: BorderRadius.circular(17),
                  onTap: service.onTap,
                  child: Container(
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(17),
                      border: Border.all(
                        color: theme.dividerColor.withValues(alpha: 0.16),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          height: 47,
                          width: 47,
                          decoration: BoxDecoration(
                            color: service.color.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            service.icon,
                            color: service.color,
                            size: 23,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                service.title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                service.subtitle,
                                style: TextStyle(
                                  color: theme.colorScheme.onSurface.withValues(
                                    alpha: 0.58,
                                  ),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 15,
                          color: isDark ? Colors.white54 : Colors.black38,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: 15),

          Text(
            'More services are being prepared for future HYELL updates.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _Service {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _Service({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });
}
