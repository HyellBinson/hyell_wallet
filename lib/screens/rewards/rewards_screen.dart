import 'package:flutter/material.dart';

import 'package:hyell_wallet/core/constants/app_colors.dart';
import 'package:hyell_wallet/widgets/hyell_loader.dart';

import '../data/data_service.dart';
import '../data/data_plan.dart';
import '../data/data_screen.dart';
import '../airtime/airtime_screen.dart';
import 'referral_screen.dart';
import '../../models/dynamic_ui_config.dart';
import '../../services/dynamic_ui_service.dart';
import '../../widgets/dynamic_component_renderer.dart';

import '../../services/referral_service.dart';

class RewardsScreen extends StatefulWidget {
  const RewardsScreen({super.key});

  @override
  State<RewardsScreen> createState() => _RewardsScreenState();
}

class _RewardsScreenState extends State<RewardsScreen> {
  bool _isLoading = true;
  bool _isLoadingReferralDeals = true;

  DynamicUIConfig? _dynamicUIConfig;
  bool _isLoadingDynamicUI = true;

  String _selectedNetwork = 'MTN';

  List<DataPlan> _hotPlans = [];
  List<DataPlan> _allPlans = [];

  List<Map<String, dynamic>> _referrals = [];
  List<Map<String, dynamic>> _allReferralDeals = [];
  List<Map<String, dynamic>> _availableReferralDeals = [];

  Map<String, dynamic> _referralSummary = {};

  String? _error;
  String? _referralError;

  static const List<String> _networks = ['MTN', 'Airtel', 'Glo', 'T2mobile'];

  int get _totalReferrals =>
      (_referralSummary['total_referrals'] as num?)?.toInt() ?? 0;

  int get _depositedReferrals =>
      (_referralSummary['deposited_referrals'] as num?)?.toInt() ?? 0;

  int get _qualifiedReferrals =>
      (_referralSummary['qualified_referrals'] as num?)?.toInt() ?? 0;

  @override
  void initState() {
    super.initState();

    _loadRewards();
    _loadDynamicUI();
  }

  // --------------------------------------------------
  // LOAD REWARDS
  // --------------------------------------------------

  Future<void> _loadRewards() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _isLoadingReferralDeals = true;
      _error = null;
      _referralError = null;
    });

    await Future.wait([_loadCatalogue(), _loadReferralInformation()]);
  }

  Future<void> _loadCatalogue() async {
    try {
      final plans = await DataService.getCatalogue();

      if (!mounted) return;

      final activePlans = plans.where((plan) => plan.isActive).toList();

      activePlans.sort((a, b) => a.price.compareTo(b.price));

      setState(() {
        _allPlans = activePlans;
        _hotPlans = activePlans.where((plan) => plan.isHot).toList();
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Future<void> _loadReferralInformation() async {
    try {
      final results = await Future.wait([
        ReferralService.getSummary(),
        ReferralService.getDeals(),
      ]);

      if (!mounted) return;

      final summary = Map<String, dynamic>.from(results[0] as Map);

      final deals = (results[1] as List<Map<String, dynamic>>);

      final referrals = (summary['referrals'] as List? ?? [])
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();

      final availableDeals = deals.where((deal) {
        final id = _getDealId(deal);
        final status = _dealStatus(deal);

        return id.isNotEmpty && status == 'available';
      }).toList();

      setState(() {
        _referralSummary = summary;
        _referrals = referrals;
        _allReferralDeals = deals;
        _availableReferralDeals = availableDeals;
        _isLoadingReferralDeals = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _referralError = e.toString().replaceFirst('Exception: ', '');
        _isLoadingReferralDeals = false;
      });
    }
  }

  Future<void> _loadDynamicUI() async {
    final config = await DynamicUIService.loadConfig();

    if (!mounted) return;

    setState(() {
      _dynamicUIConfig = config;
      _isLoadingDynamicUI = false;
    });
  }

  Future<void> _refreshRewards() async {
    await _loadRewards();
  }

  // --------------------------------------------------
  // REFERRAL HELPERS
  // --------------------------------------------------

  String _getDealId(Map<String, dynamic> deal) {
    return (deal['id'] ?? deal['deal_id'] ?? deal['referral_deal_id'] ?? '')
        .toString();
  }

  String _dealStatus(Map<String, dynamic> deal) {
    return (deal['status'] ?? 'unavailable').toString().toLowerCase();
  }

  String _referralStatus(Map<String, dynamic> referral) {
    return (referral['status'] ??
            referral['referral_status'] ??
            referral['qualification_status'] ??
            'pending')
        .toString()
        .toLowerCase();
  }

  String _referralName(Map<String, dynamic> referral) {
    final name =
        referral['username'] ??
        referral['full_name'] ??
        referral['name'] ??
        referral['phone_number'] ??
        referral['phone'] ??
        'HYELL User';

    return name.toString();
  }

  String _referralPhone(Map<String, dynamic> referral) {
    return (referral['phone_number'] ?? referral['phone'] ?? '').toString();
  }

  Map<String, dynamic>? _findDealForReferral(Map<String, dynamic> referral) {
    final referralId =
        (referral['id'] ?? referral['user_id'] ?? referral['referred_user_id'])
            .toString();

    if (referralId.isEmpty || referralId == 'null') {
      return null;
    }

    for (final deal in _allReferralDeals) {
      final dealReferralId = (deal['referred_user_id'] ?? deal['user_id'])
          .toString();

      if (dealReferralId == referralId) {
        return deal;
      }
    }

    return null;
  }

  String _formatStatus(String status) {
    if (status.isEmpty) return 'Pending';

    return status
        .replaceAll('_', ' ')
        .split(' ')
        .map((word) {
          if (word.isEmpty) return word;

          return '${word[0].toUpperCase()}${word.substring(1)}';
        })
        .join(' ');
  }

  // --------------------------------------------------
  // NAVIGATION
  // --------------------------------------------------

  void _openReferral() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ReferralScreen()),
    );
  }

  void _openData() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const DataScreen()),
    );
  }

  void _openAirtime() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AirtimeScreen()),
    );
  }

  void _openAllReferrals() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            ReferralListScreen(referrals: _referrals, deals: _allReferralDeals),
      ),
    );
  }

  void _openDataForReferral(Map<String, dynamic> referral) {
    final deal = _findDealForReferral(referral);

    if (deal == null || _dealStatus(deal) != 'available') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This referral does not have an available deal yet.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    _openData();
  }

  // --------------------------------------------------
  // HOT DEAL FILTER
  // --------------------------------------------------

  List<DataPlan> get _selectedNetworkPlans {
    return _hotPlans.where((plan) {
      final network = plan.network.toLowerCase();

      switch (_selectedNetwork) {
        case 'MTN':
          return network == 'mtn' || network.startsWith('mtn-');

        case 'Airtel':
          return network == 'airtel' || network.startsWith('airtel-');

        case 'Glo':
          return network == 'glo' || network.startsWith('glo-');

        case 'T2mobile':
          return network == 't2' ||
              network == 't2mobile' ||
              network.startsWith('t2-') ||
              network.startsWith('t2mobile-') ||
              network == '9mobile' ||
              network.startsWith('9mobile-');

        default:
          return false;
      }
    }).toList();
  }

  // --------------------------------------------------
  // HOT DEAL DETAILS
  // --------------------------------------------------

  void _showPlanDetails(DataPlan plan) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        final colors = Theme.of(context).colorScheme;

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'HYELL Hot Deal',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  '${plan.data} ${plan.network} Data',
                  style: TextStyle(
                    color: colors.onSurface,
                    fontWeight: FontWeight.w900,
                    fontSize: 21,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Validity: ${plan.validity.isEmpty ? 'As provided' : plan.validity}',
                  style: TextStyle(color: colors.onSurfaceVariant),
                ),
                const SizedBox(height: 8),
                Text(
                  '₦${plan.price.toStringAsFixed(0)}',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 25,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 17),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      _openData();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Continue to Data'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // --------------------------------------------------
  // REFERRAL DEAL PURCHASE
  // --------------------------------------------------

  Future<void> _redeemReferralPlan(
    DataPlan plan, {
    String? selectedDealId,
  }) async {
    if (!plan.hasReferralPrice) return;

    if (_availableReferralDeals.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You do not have an available referral deal.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final deal = selectedDealId == null
        ? _availableReferralDeals.first
        : _availableReferralDeals.firstWhere(
            (item) => _getDealId(item) == selectedDealId,
            orElse: () => <String, dynamic>{},
          );

    final dealId = _getDealId(deal);

    if (dealId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This referral deal is no longer available.'),
        ),
      );
      return;
    }

    final phoneController = TextEditingController();
    final pinController = TextEditingController();

    bool isSubmitting = false;

    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return StatefulBuilder(
            builder: (context, setDialogState) {
              return AlertDialog(
                title: const Text('Redeem Referral Deal'),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${plan.data} ${plan.network} Data',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '₦${plan.price.toStringAsFixed(0)} → '
                        '₦${plan.referralSellingPrice!.toStringAsFixed(0)}',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 18),
                      TextField(
                        controller: phoneController,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Recipient phone number',
                          hintText: '08012345678',
                          prefixIcon: Icon(Icons.phone_android_rounded),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: pinController,
                        keyboardType: TextInputType.number,
                        obscureText: true,
                        maxLength: 4,
                        decoration: const InputDecoration(
                          labelText: 'Transaction PIN',
                          prefixIcon: Icon(Icons.lock_outline_rounded),
                          counterText: '',
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Your wallet will be charged the referral price.',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: isSubmitting
                        ? null
                        : () => Navigator.pop(dialogContext),
                    child: const Text('Cancel'),
                  ),
                  ElevatedButton(
                    onPressed: isSubmitting
                        ? null
                        : () async {
                            final phone = phoneController.text.trim();
                            final pin = pinController.text.trim();

                            if (phone.isEmpty || pin.length != 4) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Enter a valid phone number and 4-digit PIN.',
                                  ),
                                ),
                              );
                              return;
                            }

                            setDialogState(() {
                              isSubmitting = true;
                            });

                            try {
                              final result = await DataService.purchase(
                                planId: plan.id,
                                phoneNumber: phone,
                                transactionPin: pin,
                                idempotencyKey: DataService.newIdempotencyKey(),
                                referralDealId: dealId,
                              );

                              if (!dialogContext.mounted) return;

                              Navigator.pop(dialogContext);

                              if (!mounted) return;

                              ScaffoldMessenger.of(this.context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    result.status.toLowerCase() == 'completed'
                                        ? 'Referral deal redeemed successfully!'
                                        : 'Purchase submitted. Status: ${result.status}',
                                  ),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );

                              await _loadRewards();
                            } catch (e) {
                              if (!dialogContext.mounted) return;

                              setDialogState(() {
                                isSubmitting = false;
                              });

                              ScaffoldMessenger.of(dialogContext).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    e.toString().replaceFirst(
                                      'Exception: ',
                                      '',
                                    ),
                                  ),
                                ),
                              );
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                    ),
                    child: isSubmitting
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Redeem Deal'),
                  ),
                ],
              );
            },
          );
        },
      );
    } finally {
      phoneController.dispose();
      pinController.dispose();
    }
  }

  // --------------------------------------------------
  // BUILD
  // --------------------------------------------------

  Color _dynamicColor(dynamic value, Color fallback) {
    if (value is! String || value.isEmpty) return fallback;

    try {
      final hex = value.replaceFirst('#', '');
      if (hex.length != 6) return fallback;
      return Color(int.parse('FF$hex', radix: 16));
    } catch (_) {
      return fallback;
    }
  }

  String _dynamicText(
    DynamicComponentNode component,
    String key,
    String fallback,
  ) {
    final value = component.properties[key];
    return value == null || value.toString().isEmpty
        ? fallback
        : value.toString();
  }

  int _dynamicPlanIndex(DynamicComponentNode component) {
    final components =
        _dynamicUIConfig?.rewards.components
            .where((item) => item.type == component.type)
            .toList() ??
        [];

    return components.indexWhere((item) => item.id == component.id);
  }

  Widget _buildDynamicRewardsComponent(
    DynamicComponentNode component,
    Widget children,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final layout = component.layout;
    final type = component.type;

    final title = _dynamicText(component, 'title', component.label);
    final subtitle = _dynamicText(component, 'subtitle', '');

    final buttonText = _dynamicText(component, 'button_text', 'Continue');

    final primary = _dynamicColor(
      layout['background_color'],
      AppColors.primary,
    );

    final textColor = _dynamicColor(layout['text_color'], colors.onSurface);

    final padding = (layout['padding'] as num?)?.toDouble() ?? 12;
    final margin = (layout['margin'] as num?)?.toDouble() ?? 0;
    final radius = (layout['border_radius'] as num?)?.toDouble() ?? 16;
    final height = (layout['height'] as num?)?.toDouble();
    final width = (layout['width'] as num?)?.toDouble() ?? 100;
    final opacity = ((layout['opacity'] as num?)?.toDouble() ?? 1).clamp(
      0.0,
      1.0,
    );

    final borderWidth = (layout['border_width'] as num?)?.toDouble() ?? 0;

    final borderColor = _dynamicColor(
      layout['border_color'],
      colors.onSurface.withValues(alpha: 0.08),
    );

    final hasChildren = _dynamicUIConfig!.rewards.components.any(
      (item) => item.visible && item.parentId == component.id,
    );

    final index = _dynamicPlanIndex(component);

    Widget content;

    switch (type) {
      case 'rewards_header':
        content = Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.primary, AppColors.primaryDark],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(radius),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _dynamicText(component, 'eyebrow', 'HYELL REWARDS'),
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 23,
                  fontWeight: FontWeight.w900,
                ),
              ),
              if (_dynamicText(component, 'description', '').isNotEmpty) ...[
                const SizedBox(height: 5),
                Text(
                  _dynamicText(component, 'description', ''),
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ],
          ),
        );
        break;

      case 'rewards_refresh_button':
        content = Align(
          alignment: Alignment.centerRight,
          child: IconButton(
            onPressed: _refreshRewards,
            tooltip: buttonText,
            icon: const Icon(Icons.refresh_rounded),
            color: AppColors.primary,
          ),
        );
        break;

      case 'referral_performance':
        content = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle(title, textColor),
            if (subtitle.isNotEmpty) ...[
              const SizedBox(height: 5),
              Text(
                subtitle,
                style: TextStyle(
                  color: colors.onSurfaceVariant,
                  fontSize: 11.5,
                ),
              ),
            ],
            const SizedBox(height: 14),
            if (hasChildren)
              children
            else if (_isLoadingReferralDeals)
              const Center(child: HyellLoader(size: 45))
            else
              Row(
                children: [
                  Expanded(
                    child: _ReferralStatCard(
                      title: 'Total',
                      value: _totalReferrals,
                      icon: Icons.people_alt_rounded,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _ReferralStatCard(
                      title: 'Deposited',
                      value: _depositedReferrals,
                      icon: Icons.account_balance_wallet_rounded,
                      color: Colors.blue,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _ReferralStatCard(
                      title: 'Qualified',
                      value: _qualifiedReferrals,
                      icon: Icons.verified_rounded,
                      color: Colors.orange,
                    ),
                  ),
                ],
              ),
          ],
        );
        break;

      case 'referral_stat_card':
        final key = title.toLowerCase();
        final value = key.contains('deposit')
            ? _depositedReferrals
            : key.contains('qualif') || key.contains('success')
            ? _qualifiedReferrals
            : _totalReferrals;

        content = _ReferralStatCard(
          title: title,
          value: value,
          icon: Icons.people_alt_rounded,
          color: primary,
        );
        break;

      case 'referral_stat_title':
      case 'referral_stat_value':
      case 'referral_list_header':
      case 'section_title':
      case 'text_label':
      case 'screen_header':
        content = Text(
          type == 'referral_stat_value'
              ? _dynamicText(component, 'value', '$_totalReferrals')
              : title,
          style: TextStyle(
            color: textColor,
            fontSize: (layout['font_size'] as num?)?.toDouble() ?? 15,
            fontWeight: FontWeight.w900,
          ),
        );
        break;

      case 'referral_list':
        content = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (hasChildren)
              children
            else ...[
              Row(
                children: [
                  Expanded(child: _sectionTitle(title, textColor)),
                  TextButton(
                    onPressed: _openAllReferrals,
                    child: const Text('See All'),
                  ),
                ],
              ),
              if (_referrals.isEmpty)
                _EmptyState(
                  icon: Icons.people_outline_rounded,
                  title: 'No referrals yet',
                  subtitle: 'Invite friends to HYELL and track their progress.',
                  buttonText: 'Refer Friends',
                  onPressed: _openReferral,
                )
              else
                ..._referrals.take(2).map((referral) {
                  final deal = _findDealForReferral(referral);

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _ReferralUserCard(
                      name: _referralName(referral),
                      phone: _referralPhone(referral),
                      referralStatus: _referralStatus(referral),
                      dealStatus: deal == null ? 'no deal' : _dealStatus(deal),
                      onBuyData:
                          deal != null && _dealStatus(deal) == 'available'
                          ? () => _openDataForReferral(referral)
                          : null,
                    ),
                  );
                }),
            ],
          ],
        );
        break;

      case 'referral_user_card':
        if (index >= 0 && index < _referrals.length) {
          final referral = _referrals[index];
          final deal = _findDealForReferral(referral);

          content = _ReferralUserCard(
            name: _referralName(referral),
            phone: _referralPhone(referral),
            referralStatus: _referralStatus(referral),
            dealStatus: deal == null ? 'no deal' : _dealStatus(deal),
            onBuyData: deal != null && _dealStatus(deal) == 'available'
                ? () => _openDataForReferral(referral)
                : null,
          );
        } else {
          content = const SizedBox.shrink();
        }
        break;

      case 'referral_list_see_all':
        content = TextButton(
          onPressed: _openAllReferrals,
          child: Text(buttonText),
        );
        break;

      case 'referral_data_deals':
        content = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle(title, textColor),
            if (subtitle.isNotEmpty) ...[
              const SizedBox(height: 5),
              Text(
                subtitle,
                style: TextStyle(color: colors.onSurfaceVariant, fontSize: 11),
              ),
            ],
            const SizedBox(height: 12),
            if (hasChildren)
              children
            else
              ..._allPlans
                  .where((plan) => plan.hasReferralPrice)
                  .take(2)
                  .map(
                    (plan) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _ReferralDealCard(
                        plan: plan,
                        onTap: () => _redeemReferralPlan(plan),
                      ),
                    ),
                  ),
          ],
        );
        break;

      case 'referral_deal_card':
        final plans = _allPlans.where((plan) => plan.hasReferralPrice).toList();

        content = index >= 0 && index < plans.length
            ? _ReferralDealCard(
                plan: plans[index],
                onTap: () => _redeemReferralPlan(plans[index]),
              )
            : const SizedBox.shrink();
        break;

      case 'referral_deal_redeem_button':
        content = ElevatedButton(
          onPressed: _availableReferralDeals.isEmpty
              ? null
              : () {
                  final plans = _allPlans
                      .where((plan) => plan.hasReferralPrice)
                      .toList();
                  if (plans.isNotEmpty) {
                    _redeemReferralPlan(plans.first);
                  }
                },
          child: Text(buttonText),
        );
        break;

      case 'hot_data_deals':
        content = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: _sectionTitle(title, textColor)),
                const Icon(
                  Icons.local_fire_department_rounded,
                  color: AppColors.primary,
                ),
              ],
            ),
            if (subtitle.isNotEmpty) ...[
              const SizedBox(height: 5),
              Text(
                subtitle,
                style: TextStyle(
                  color: colors.onSurfaceVariant,
                  fontSize: 11.5,
                ),
              ),
            ],
            const SizedBox(height: 12),
            if (hasChildren)
              children
            else
              ..._selectedNetworkPlans
                  .take(6)
                  .map(
                    (plan) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _HotDealCard(
                        plan: plan,
                        onTap: () => _showPlanDetails(plan),
                      ),
                    ),
                  ),
          ],
        );
        break;

      case 'hot_deal_network_selector':
        content = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (title.isNotEmpty) ...[
              Text(
                title,
                style: TextStyle(color: textColor, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 8),
            ],
            Wrap(
              spacing: 8,
              children: _networks.map((network) {
                return ChoiceChip(
                  label: Text(network),
                  selected: _selectedNetwork == network,
                  onSelected: (_) {
                    setState(() => _selectedNetwork = network);
                  },
                  selectedColor: AppColors.primary,
                  labelStyle: TextStyle(
                    color: _selectedNetwork == network
                        ? Colors.white
                        : textColor,
                  ),
                );
              }).toList(),
            ),
          ],
        );
        break;

      case 'hot_deal_card':
        content = index >= 0 && index < _selectedNetworkPlans.length
            ? _HotDealCard(
                plan: _selectedNetworkPlans[index],
                onTap: () => _showPlanDetails(_selectedNetworkPlans[index]),
              )
            : const SizedBox.shrink();
        break;

      case 'hot_deal_continue_button':
        content = ElevatedButton(
          onPressed: _selectedNetworkPlans.isEmpty
              ? null
              : () => _showPlanDetails(_selectedNetworkPlans.first),
          child: Text(buttonText),
        );
        break;

      case 'rewards_quick_actions':
        content = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle(title, textColor),
            if (subtitle.isNotEmpty) ...[
              const SizedBox(height: 5),
              Text(
                subtitle,
                style: TextStyle(
                  color: colors.onSurfaceVariant,
                  fontSize: 11.5,
                ),
              ),
            ],
            const SizedBox(height: 12),
            if (hasChildren)
              children
            else
              Row(
                children: [
                  Expanded(
                    child: _ShortcutCard(
                      icon: Icons.wifi_rounded,
                      title: 'Buy Data',
                      subtitle: 'Explore data plans',
                      onTap: _openData,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ShortcutCard(
                      icon: Icons.phone_android_rounded,
                      title: 'Buy Airtime',
                      subtitle: 'Top up your line',
                      onTap: _openAirtime,
                    ),
                  ),
                ],
              ),
          ],
        );
        break;

      case 'rewards_buy_data_button':
        content = ElevatedButton.icon(
          onPressed: _openData,
          icon: const Icon(Icons.wifi_rounded),
          label: Text(buttonText),
        );
        break;

      case 'rewards_buy_airtime_button':
        content = ElevatedButton.icon(
          onPressed: _openAirtime,
          icon: const Icon(Icons.phone_android_rounded),
          label: Text(buttonText),
        );
        break;

      case 'refer_and_earn_banner':
        content = InkWell(
          onTap: _openReferral,
          borderRadius: BorderRadius.circular(radius),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: primary,
              borderRadius: BorderRadius.circular(radius),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                if (subtitle.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(
                    subtitle,
                    style: const TextStyle(color: Colors.white70, fontSize: 11),
                  ),
                ],
              ],
            ),
          ),
        );
        break;

      case 'refer_and_earn_button':
        content = ElevatedButton(
          onPressed: _openReferral,
          child: Text(buttonText),
        );
        break;

      default:
        content = hasChildren
            ? children
            : title.isNotEmpty
            ? Text(title, style: TextStyle(color: textColor))
            : const SizedBox.shrink();
    }

    final alignment = switch (layout['alignment']?.toString()) {
      'center' => Alignment.center,
      'start' => Alignment.centerLeft,
      'end' => Alignment.centerRight,
      _ => Alignment.centerLeft,
    };

    final styled = Container(
      width: double.infinity,
      height: height != null && height > 0 ? height : null,
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: layout['background_color'] == null
            ? null
            : _dynamicColor(layout['background_color'], Colors.transparent),
        borderRadius: BorderRadius.circular(radius),
        border: borderWidth > 0
            ? Border.all(color: borderColor, width: borderWidth)
            : null,
        boxShadow: layout['shadow'] == true
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.07),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Align(alignment: alignment, child: content),
    );

    return Opacity(
      opacity: opacity,
      child: Transform.translate(
        offset: Offset(
          (layout['x_offset'] as num?)?.toDouble() ?? 0,
          (layout['y_offset'] as num?)?.toDouble() ?? 0,
        ),
        child: Container(
          margin: EdgeInsets.all(margin),
          child: width < 100
              ? FractionallySizedBox(
                  widthFactor: (width / 100).clamp(0.1, 1.0),
                  alignment: alignment,
                  child: styled,
                )
              : styled,
        ),
      ),
    );
  }

  Widget _buildLegacyRewards(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final textColor = colors.onSurface;
    final mutedColor = colors.onSurfaceVariant;
    final surface = colors.surface;
    final borderColor = textColor.withValues(alpha: 0.09);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _refreshRewards,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 125),
          child: SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // HEADER
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Rewards',
                        style: TextStyle(
                          color: textColor,
                          fontSize: 27,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.6,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _refreshRewards,
                      icon: Icon(Icons.refresh_rounded, color: mutedColor),
                    ),
                  ],
                ),

                const SizedBox(height: 5),

                Text(
                  'Get more value every time you use HYELL.',
                  style: TextStyle(color: mutedColor, fontSize: 12.5),
                ),

                const SizedBox(height: 23),

                // REFERRAL PERFORMANCE
                _sectionTitle('Referral Performance', textColor),

                const SizedBox(height: 5),

                Text(
                  'Track the friends you bring to HYELL.',
                  style: TextStyle(color: mutedColor, fontSize: 11.5),
                ),

                const SizedBox(height: 14),

                if (_isLoadingReferralDeals)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    ),
                  )
                else if (_referralError != null)
                  _EmptyState(
                    icon: Icons.error_outline_rounded,
                    title: 'Could not load referral information',
                    subtitle: _referralError!,
                    buttonText: 'Try Again',
                    onPressed: _loadReferralInformation,
                  )
                else
                  Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _ReferralStatCard(
                              title: 'Total',
                              value: _totalReferrals,
                              icon: Icons.people_alt_rounded,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: _ReferralStatCard(
                              title: 'Deposited',
                              value: _depositedReferrals,
                              icon: Icons.account_balance_wallet_rounded,
                              color: Colors.blue,
                            ),
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: _ReferralStatCard(
                              title: 'Qualified',
                              value: _qualifiedReferrals,
                              icon: Icons.verified_rounded,
                              color: Colors.orange,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 22),

                      // REFERRED USERS
                      Row(
                        children: [
                          Expanded(
                            child: _sectionTitle('Your Referrals', textColor),
                          ),
                          TextButton(
                            onPressed: _openAllReferrals,
                            child: Text(
                              'See All',
                              style: TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ],
                      ),

                      if (_referrals.isEmpty)
                        _EmptyState(
                          icon: Icons.people_outline_rounded,
                          title: 'No referrals yet',
                          subtitle:
                              'Invite friends to HYELL and track their progress here.',
                          buttonText: 'Refer Friends',
                          onPressed: _openReferral,
                        )
                      else
                        Column(
                          children: _referrals.take(2).map((referral) {
                            final deal = _findDealForReferral(referral);

                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _ReferralUserCard(
                                name: _referralName(referral),
                                phone: _referralPhone(referral),
                                referralStatus: _referralStatus(referral),
                                dealStatus: deal == null
                                    ? 'no deal'
                                    : _dealStatus(deal),
                                onBuyData:
                                    deal != null &&
                                        _dealStatus(deal) == 'available'
                                    ? () => _openDataForReferral(referral)
                                    : null,
                              ),
                            );
                          }).toList(),
                        ),
                    ],
                  ),

                const SizedBox(height: 24),

                // REFERRAL DEALS
                Row(
                  children: [
                    Expanded(
                      child: _sectionTitle('Referral Data Deals', textColor),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${_availableReferralDeals.length} available',
                        style: TextStyle(
                          color: AppColors.primaryDark,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 5),

                Text(
                  'Enjoy special data prices unlocked through referrals.',
                  style: TextStyle(color: mutedColor, fontSize: 11.5),
                ),

                const SizedBox(height: 14),

                if (_isLoadingReferralDeals)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(15),
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    ),
                  )
                else if (_availableReferralDeals.isEmpty)
                  _EmptyState(
                    icon: Icons.card_giftcard_rounded,
                    title: 'No available referral deals',
                    subtitle:
                        'Qualify your referrals to unlock special data prices.',
                  )
                else if (_allPlans.where((p) => p.hasReferralPrice).isEmpty)
                  _EmptyState(
                    icon: Icons.wifi_off_rounded,
                    title: 'No special plans available',
                    subtitle:
                        'Your referral deal is ready, but no plans currently have referral prices configured.',
                  )
                else
                  Column(
                    children: _allPlans
                        .where((plan) => plan.hasReferralPrice)
                        .take(2)
                        .map((plan) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _ReferralDealCard(
                              plan: plan,
                              onTap: () => _redeemReferralPlan(plan),
                            ),
                          );
                        })
                        .toList(),
                  ),

                const SizedBox(height: 27),

                // HOT DEALS
                Row(
                  children: [
                    Expanded(child: _sectionTitle('Hot Data Deals', textColor)),
                    const Icon(
                      Icons.local_fire_department_rounded,
                      color: AppColors.primary,
                      size: 22,
                    ),
                  ],
                ),

                const SizedBox(height: 5),

                Text(
                  'Discover specially selected data offers.',
                  style: TextStyle(color: mutedColor, fontSize: 11.5),
                ),

                const SizedBox(height: 15),

                // NETWORK SELECTOR
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _networks.map((network) {
                      final selected = _selectedNetwork == network;

                      return Padding(
                        padding: const EdgeInsets.only(right: 9),
                        child: ChoiceChip(
                          label: Text(network),
                          selected: selected,
                          onSelected: (_) {
                            setState(() {
                              _selectedNetwork = network;
                            });
                          },
                          selectedColor: AppColors.primary,
                          backgroundColor: surface,
                          labelStyle: TextStyle(
                            color: selected ? Colors.white : textColor,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                          side: BorderSide(
                            color: selected ? AppColors.primary : borderColor,
                          ),
                          showCheckmark: false,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(11),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),

                const SizedBox(height: 15),

                // HOT DEAL CONTENT
                if (_isLoading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 35),
                    child: Center(
                      child: HyellLoader(
                        size: 65,
                        showLabel: true,
                        label: 'Loading hot deals...',
                        color: AppColors.primary,
                      ),
                    ),
                  )
                else if (_error != null)
                  _EmptyState(
                    icon: Icons.wifi_off_rounded,
                    title: 'Could not load hot deals',
                    subtitle: _error!,
                    buttonText: 'Try Again',
                    onPressed: _loadCatalogue,
                  )
                else if (_selectedNetworkPlans.isEmpty)
                  _EmptyState(
                    icon: Icons.local_offer_outlined,
                    title: 'No hot deals available',
                    subtitle:
                        'There are currently no hot deals for $_selectedNetwork. Check back later.',
                  )
                else
                  Column(
                    children: _selectedNetworkPlans.take(6).map((plan) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _HotDealCard(
                          plan: plan,
                          onTap: () => _showPlanDetails(plan),
                        ),
                      );
                    }).toList(),
                  ),

                const SizedBox(height: 25),

                // BUY DATA AND AIRTIME SHORTCUTS
                _sectionTitle('Quick Actions', textColor),

                const SizedBox(height: 5),

                Text(
                  'Get connected in just a few taps.',
                  style: TextStyle(color: mutedColor, fontSize: 11.5),
                ),

                const SizedBox(height: 14),

                Row(
                  children: [
                    Expanded(
                      child: _ShortcutCard(
                        icon: Icons.wifi_rounded,
                        title: 'Buy Data',
                        subtitle: 'Explore data plans',
                        onTap: _openData,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _ShortcutCard(
                        icon: Icons.phone_android_rounded,
                        title: 'Buy Airtime',
                        subtitle: 'Top up your line',
                        onTap: _openAirtime,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 22),

                // REFER & EARN
                InkWell(
                  onTap: _openReferral,
                  borderRadius: BorderRadius.circular(17),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(17),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.15),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          height: 43,
                          width: 43,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: Icon(
                            Icons.people_alt_rounded,
                            color: AppColors.primaryDark,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Refer & Earn',
                                style: TextStyle(
                                  color: AppColors.primaryDark,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Invite friends and unlock more rewards.',
                                style: TextStyle(
                                  color: AppColors.primaryDark,
                                  fontSize: 10.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.arrow_forward_rounded,
                          color: AppColors.primaryDark,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final components = _dynamicUIConfig?.rewards.components ?? [];

    if (_isLoadingDynamicUI || components.isEmpty) {
      return _buildLegacyRewards(context);
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _refreshRewards,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 125),
          child: SafeArea(
            bottom: false,
            child: DynamicComponentRenderer(
              components: components,
              fallback: _buildLegacyRewards(context),
              componentBuilder: _buildDynamicRewardsComponent,
            ),
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String title, Color color) {
    return Text(
      title,
      style: TextStyle(color: color, fontSize: 17, fontWeight: FontWeight.w900),
    );
  }
}

// ==================================================
// REFERRAL STAT CARD
// ==================================================

class _ReferralStatCard extends StatelessWidget {
  final String title;
  final int value;
  final IconData icon;
  final Color color;

  const _ReferralStatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 13),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: colors.onSurface.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 12),
          Text(
            value.toString(),
            style: TextStyle(
              color: colors.onSurface,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: colors.onSurfaceVariant,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

// ==================================================
// REFERRAL USER CARD
// ==================================================

class _ReferralUserCard extends StatelessWidget {
  final String name;
  final String phone;
  final String referralStatus;
  final String dealStatus;
  final VoidCallback? onBuyData;

  const _ReferralUserCard({
    required this.name,
    required this.phone,
    required this.referralStatus,
    required this.dealStatus,
    this.onBuyData,
  });

  String _pretty(String value) {
    return value
        .replaceAll('_', ' ')
        .split(' ')
        .map(
          (word) => word.isEmpty
              ? word
              : '${word[0].toUpperCase()}${word.substring(1)}',
        )
        .join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    final available = dealStatus == 'available';

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: colors.onSurface.withValues(alpha: 0.08)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: AppColors.primarySoft,
            child: Icon(Icons.person_rounded, color: AppColors.primaryDark),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: colors.onSurface,
                    fontWeight: FontWeight.w900,
                    fontSize: 12.5,
                  ),
                ),
                if (phone.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    phone,
                    style: TextStyle(
                      color: colors.onSurfaceVariant,
                      fontSize: 10,
                    ),
                  ),
                ],
                const SizedBox(height: 7),
                Wrap(
                  spacing: 6,
                  runSpacing: 5,
                  children: [
                    _StatusPill(
                      label: _pretty(referralStatus),
                      color: AppColors.primary,
                    ),
                    _StatusPill(
                      label: _pretty(dealStatus),
                      color: available ? AppColors.primary : Colors.orange,
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (onBuyData != null) ...[
            const SizedBox(width: 8),
            TextButton(
              onPressed: onBuyData,
              child: Text(
                'Buy Data',
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w900,
                  fontSize: 10,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ==================================================
// STATUS PILL
// ==================================================

class _StatusPill extends StatelessWidget {
  final String label;
  final Color color;

  const _StatusPill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

// ==================================================
// FULL REFERRAL LIST SCREEN
// ==================================================

class ReferralListScreen extends StatelessWidget {
  final List<Map<String, dynamic>> referrals;
  final List<Map<String, dynamic>> deals;

  const ReferralListScreen({
    super.key,
    required this.referrals,
    required this.deals,
  });

  String _dealStatus(Map<String, dynamic>? deal) {
    if (deal == null) return 'no deal';

    return (deal['status'] ?? 'unavailable').toString().toLowerCase();
  }

  Map<String, dynamic>? _findDeal(Map<String, dynamic> referral) {
    final userId =
        (referral['id'] ?? referral['user_id'] ?? referral['referred_user_id'])
            .toString();

    if (userId.isEmpty || userId == 'null') return null;

    for (final deal in deals) {
      final referredUserId = (deal['referred_user_id'] ?? deal['user_id'])
          .toString();

      if (userId == referredUserId) {
        return deal;
      }
    }

    return null;
  }

  String _name(Map<String, dynamic> referral) {
    return (referral['username'] ??
            referral['full_name'] ??
            referral['name'] ??
            referral['phone_number'] ??
            referral['phone'] ??
            'HYELL User')
        .toString();
  }

  String _phone(Map<String, dynamic> referral) {
    return (referral['phone_number'] ?? referral['phone'] ?? '').toString();
  }

  String _referralStatus(Map<String, dynamic> referral) {
    return (referral['status'] ??
            referral['referral_status'] ??
            referral['qualification_status'] ??
            'pending')
        .toString()
        .toLowerCase();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Your Referrals',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      body: referrals.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(25),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.people_outline_rounded,
                      size: 48,
                      color: colors.onSurfaceVariant,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'No referrals yet',
                      style: TextStyle(
                        color: colors.onSurface,
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Your invited friends will appear here.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(18),
              itemCount: referrals.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final referral = referrals[index];
                final deal = _findDeal(referral);
                final dealStatus = _dealStatus(deal);

                return _ReferralUserCard(
                  name: _name(referral),
                  phone: _phone(referral),
                  referralStatus: _referralStatus(referral),
                  dealStatus: dealStatus,
                  onBuyData: dealStatus == 'available'
                      ? () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const DataScreen(),
                            ),
                          );
                        }
                      : null,
                );
              },
            ),
    );
  }
}

// ==================================================
// SHORTCUT CARD
// ==================================================

class _ShortcutCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ShortcutCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colors.onSurface.withValues(alpha: 0.08)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 42,
              width: 42,
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: AppColors.primaryDark, size: 23),
            ),
            const SizedBox(height: 11),
            Text(
              title,
              style: TextStyle(
                color: colors.onSurface,
                fontSize: 12.5,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              subtitle,
              style: TextStyle(color: colors.onSurfaceVariant, fontSize: 10.5),
            ),
          ],
        ),
      ),
    );
  }
}

// ==================================================
// HOT DEAL CARD
// ==================================================

class _HotDealCard extends StatelessWidget {
  final DataPlan plan;
  final VoidCallback onTap;

  const _HotDealCard({required this.plan, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: colors.onSurface.withValues(alpha: 0.09)),
        ),
        child: Row(
          children: [
            Container(
              height: 44,
              width: 44,
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.wifi_rounded,
                color: AppColors.primaryDark,
                size: 23,
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${plan.data} Data',
                    style: TextStyle(
                      color: colors.onSurface,
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${plan.network} • ${plan.validity.isEmpty ? 'Data plan' : plan.validity}',
                    style: TextStyle(
                      color: colors.onSurfaceVariant,
                      fontSize: 10.5,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'HOT DEAL',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.6,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '₦${plan.price.toStringAsFixed(0)}',
                  style: TextStyle(
                    color: AppColors.primaryDark,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 5),
                Icon(
                  Icons.chevron_right_rounded,
                  color: colors.onSurfaceVariant,
                  size: 20,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ==================================================
// REFERRAL DEAL CARD
// ==================================================

class _ReferralDealCard extends StatelessWidget {
  final DataPlan plan;
  final VoidCallback onTap;

  const _ReferralDealCard({required this.plan, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    final referralPrice = plan.referralSellingPrice!;
    final savings = plan.referralSavings;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.35)),
        ),
        child: Row(
          children: [
            Container(
              height: 46,
              width: 46,
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(
                Icons.card_giftcard_rounded,
                color: AppColors.primaryDark,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${plan.data} ${plan.network}',
                    style: TextStyle(
                      color: colors.onSurface,
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    plan.validity.isEmpty ? 'Data plan' : plan.validity,
                    style: TextStyle(
                      color: colors.onSurfaceVariant,
                      fontSize: 10.5,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    'SAVE ₦${savings.toStringAsFixed(0)}',
                    style: TextStyle(
                      color: AppColors.primaryDark,
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '₦${plan.price.toStringAsFixed(0)}',
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 10,
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '₦${referralPrice.toStringAsFixed(0)}',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Icon(
                  Icons.arrow_forward_rounded,
                  color: colors.onSurfaceVariant,
                  size: 17,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ==================================================
// EMPTY STATE
// ==================================================

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? buttonText;
  final VoidCallback? onPressed;

  const _EmptyState({
    this.icon = Icons.info_outline_rounded,
    required this.title,
    required this.subtitle,
    this.buttonText,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 23),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: colors.onSurface.withValues(alpha: 0.08)),
      ),
      child: Column(
        children: [
          Icon(icon, color: colors.onSurfaceVariant, size: 31),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: colors.onSurface,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: colors.onSurfaceVariant,
              fontSize: 11,
              height: 1.4,
            ),
          ),
          if (buttonText != null && onPressed != null) ...[
            const SizedBox(height: 12),
            TextButton(
              onPressed: onPressed,
              child: Text(
                buttonText!,
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
