import 'package:flutter/material.dart';

import '../../models/dynamic_ui_config.dart';
import '../../services/dynamic_ui_service.dart';
import '../../services/transaction_service.dart';
import '../../services/deposit_service.dart';
import '../../widgets/dynamic_component_renderer.dart';
import '../../widgets/hyell_loader.dart';

import '../wallet/paystack_checkout_screen.dart';
import '../transaction/transaction_receipt_screen.dart';

class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key});

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  String selectedFilter = 'All';
  String searchQuery = '';

  final TextEditingController _searchController = TextEditingController();
  final Set<String> processingReferences = {};

  late Future<List<WalletTransactionItem>> transactionsFuture;

  DynamicUIConfig? _dynamicUIConfig;
  bool _isLoadingDynamicUI = true;

  static const Color _backgroundColor = Color(0xFF0D0F12);
  static const Color _cardColor = Color(0xFF171A1F);
  static const Color _accentColor = Color(0xFF20B875);

  @override
  void initState() {
    super.initState();
    _loadTransactions();
    _loadDynamicUI();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadDynamicUI() async {
    try {
      final config = await DynamicUIService.loadConfig();

      if (!mounted) return;

      setState(() {
        _dynamicUIConfig = config;
        _isLoadingDynamicUI = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() => _isLoadingDynamicUI = false);
    }
  }

  void _loadTransactions() {
    transactionsFuture = TransactionService.getTransactions();
  }

  Future<void> _refresh() async {
    setState(_loadTransactions);

    try {
      await transactionsFuture;
    } catch (_) {}
  }

  List<WalletTransactionItem> _filter(
    List<WalletTransactionItem> transactions,
  ) {
    return transactions.where((item) {
      final text = '${item.type} ${item.description}'.toLowerCase();

      if (selectedFilter == 'Data' &&
          !text.contains('data') &&
          !text.contains('bundle')) {
        return false;
      }

      if (selectedFilter == 'Airtime' && !text.contains('airtime')) {
        return false;
      }

      if (selectedFilter == 'Wallet' &&
          !item.isDeposit &&
          !text.contains('wallet') &&
          !text.contains('withdraw')) {
        return false;
      }

      if (searchQuery.trim().isNotEmpty) {
        final query = searchQuery.trim().toLowerCase();

        final searchable = [
          item.displayTitle,
          item.subtitle,
          item.description,
          item.type,
          item.status,
          item.reference,
          item.formattedAmount,
        ].join(' ').toLowerCase();

        if (!searchable.contains(query)) return false;
      }

      return true;
    }).toList();
  }

  Future<void> _verifyDeposit(WalletTransactionItem item) async {
    if (processingReferences.contains(item.reference)) return;

    setState(() => processingReferences.add(item.reference));

    try {
      final result = await DepositService.verify(reference: item.reference);

      if (!mounted) return;

      final status = result['status']?.toString().toLowerCase() ?? '';

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            status == 'completed'
                ? 'Deposit confirmed. Your wallet has been updated.'
                : status == 'pending'
                ? 'Payment is still pending. Try again shortly.'
                : result['message']?.toString() ??
                      'Payment verification completed.',
          ),
        ),
      );

      await _refresh();
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => processingReferences.remove(item.reference));
      }
    }
  }

  Future<void> _resumeDeposit(WalletTransactionItem item) async {
    final url = item.paymentUrl;

    if (url == null || !item.canResumePayment) {
      await _verifyDeposit(item);
      return;
    }

    final uri = Uri.tryParse(url);
    if (uri == null) return;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PaystackCheckoutScreen(checkoutUri: uri),
      ),
    );

    if (!mounted) return;

    await _verifyDeposit(item);
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
      case 'success':
        return Colors.green;
      case 'pending':
        return Colors.orange;
      case 'failed':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  IconData _transactionIcon(WalletTransactionItem item) {
    final text = '${item.type} ${item.description}'.toLowerCase();

    if (text.contains('data')) return Icons.wifi_rounded;
    if (text.contains('airtime')) return Icons.phone_android_rounded;
    if (item.isDeposit) return Icons.account_balance_wallet_rounded;
    if (item.isCredit) return Icons.south_west_rounded;

    return Icons.north_east_rounded;
  }

  Color _parseColor(dynamic value, Color fallback) {
    if (value == null) return fallback;

    final raw = value.toString().replaceAll('#', '').trim();

    if (raw.length != 6) return fallback;

    final parsed = int.tryParse(raw, radix: 16);
    if (parsed == null) return fallback;

    return Color(0xFF000000 | parsed);
  }

  FontWeight _fontWeight(dynamic value) {
    switch (value?.toString()) {
      case '300':
        return FontWeight.w300;
      case '500':
        return FontWeight.w500;
      case '600':
        return FontWeight.w600;
      case '700':
        return FontWeight.w700;
      case '800':
        return FontWeight.w800;
      default:
        return FontWeight.w400;
    }
  }

  TextAlign _textAlign(dynamic value) {
    switch (value?.toString()) {
      case 'center':
        return TextAlign.center;
      case 'end':
        return TextAlign.end;
      default:
        return TextAlign.start;
    }
  }

  Alignment _alignment(dynamic value) {
    switch (value?.toString()) {
      case 'center':
        return Alignment.center;
      case 'end':
        return Alignment.centerRight;
      case 'start':
        return Alignment.centerLeft;
      default:
        return Alignment.centerLeft;
    }
  }

  Widget _applyLayout(
    DynamicComponentNode component,
    Widget child, {
    bool applyBackground = true,
  }) {
    final layout = component.layout;

    final width = (layout['width'] as num?)?.toDouble() ?? 100;
    final height = (layout['height'] as num?)?.toDouble();
    final padding = (layout['padding'] as num?)?.toDouble() ?? 12;
    final margin = (layout['margin'] as num?)?.toDouble() ?? 0;
    final radius = (layout['border_radius'] as num?)?.toDouble() ?? 16;
    final borderWidth = (layout['border_width'] as num?)?.toDouble() ?? 0;
    final opacity = (layout['opacity'] as num?)?.toDouble() ?? 1;
    final xOffset = (layout['x_offset'] as num?)?.toDouble() ?? 0;
    final yOffset = (layout['y_offset'] as num?)?.toDouble() ?? 0;
    final elevation = (layout['elevation'] as num?)?.toDouble() ?? 0;

    final background = _parseColor(
      layout['background_color'],
      Colors.transparent,
    );

    final borderColor = _parseColor(layout['border_color'], Colors.transparent);

    final shadow = layout['shadow'] == true;

    Widget result = Container(
      width: width.clamp(10, 100) == 100
          ? double.infinity
          : MediaQuery.sizeOf(context).width * width.clamp(10, 100) / 100,
      height: height,
      margin: EdgeInsets.all(margin),
      padding: EdgeInsets.all(padding),
      alignment: _alignment(layout['alignment']),
      decoration: BoxDecoration(
        color: applyBackground && background != Colors.transparent
            ? background
            : null,
        borderRadius: BorderRadius.circular(radius),
        border: borderWidth > 0
            ? Border.all(color: borderColor, width: borderWidth)
            : null,
        boxShadow: shadow || elevation > 0
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.22),
                  blurRadius: elevation > 0 ? elevation * 2 : 12,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: child,
    );

    result = Opacity(
      opacity: opacity.clamp(0.1, 1),
      child: Transform.translate(
        offset: Offset(xOffset, yOffset),
        child: result,
      ),
    );

    return result;
  }

  TextStyle _componentTextStyle(
    DynamicComponentNode component, {
    Color? fallbackColor,
    double? defaultSize,
    FontWeight? defaultWeight,
  }) {
    final layout = component.layout;

    final size = (layout['font_size'] as num?)?.toDouble() ?? defaultSize ?? 14;

    final lineHeight = (layout['line_height'] as num?)?.toDouble() ?? 1.2;

    final letterSpacing = (layout['letter_spacing'] as num?)?.toDouble() ?? 0;

    return TextStyle(
      color: _parseColor(layout['text_color'], fallbackColor ?? Colors.white),
      fontSize: size,
      fontWeight: _fontWeight(layout['font_weight'] ?? defaultWeight?.value),
      letterSpacing: letterSpacing,
      height: lineHeight,
    );
  }

  Widget _buildActivityHeader(DynamicComponentNode component) {
    final properties = component.properties;

    final title = properties['title']?.toString().isNotEmpty == true
        ? properties['title'].toString()
        : component.label.isNotEmpty
        ? component.label
        : 'Your Transactions';

    return _applyLayout(
      component,
      Align(
        alignment: _alignment(component.layout['alignment']),
        child: Text(
          title,
          style: _componentTextStyle(
            component,
            defaultSize: 19,
            defaultWeight: FontWeight.w700,
          ),
        ),
      ),
      applyBackground: true,
    );
  }

  Widget _buildSearch(DynamicComponentNode component) {
    final properties = component.properties;

    return _applyLayout(
      component,
      TextField(
        controller: _searchController,
        onChanged: (value) {
          setState(() => searchQuery = value);
        },
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          hintText:
              properties['placeholder']?.toString() ?? 'Search transactions...',
          hintStyle: const TextStyle(color: Colors.white38),
          prefixIcon: const Icon(Icons.search_rounded, color: Colors.white54),
          suffixIcon: searchQuery.isNotEmpty
              ? IconButton(
                  onPressed: () {
                    _searchController.clear();
                    setState(() => searchQuery = '');
                  },
                  icon: const Icon(Icons.close_rounded, color: Colors.white54),
                )
              : null,
          filled: true,
          fillColor: _parseColor(
            component.layout['background_color'],
            const Color(0xFF20242A),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 12,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(
              (component.layout['border_radius'] as num?)?.toDouble() ?? 14,
            ),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  Widget _buildFilters(DynamicComponentNode component) {
    const filters = ['All', 'Data', 'Airtime', 'Wallet'];

    return _applyLayout(
      component,
      SizedBox(
        height: 48,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: filters.length,
          separatorBuilder: (_, _) => const SizedBox(width: 9),
          itemBuilder: (context, index) {
            final filter = filters[index];
            final selected = selectedFilter == filter;

            return ChoiceChip(
              label: Text(filter),
              selected: selected,
              onSelected: (_) {
                setState(() => selectedFilter = filter);
              },
              selectedColor: _accentColor,
              backgroundColor: const Color(0xFF20242A),
              labelStyle: TextStyle(
                color: selected ? Colors.black : Colors.white70,
                fontWeight: FontWeight.w600,
              ),
              side: BorderSide.none,
            );
          },
        ),
      ),
    );
  }

  Widget _buildSummary(
    DynamicComponentNode component,
    List<WalletTransactionItem> transactions,
  ) {
    final credits = transactions.where((item) => item.isCredit).length;

    final debits = transactions.where((item) => !item.isCredit).length;

    return _applyLayout(
      component,
      Row(
        children: [
          Expanded(
            child: _summaryTile(
              'Transactions',
              transactions.length.toString(),
              Icons.receipt_long_rounded,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _summaryTile(
              'Credits',
              credits.toString(),
              Icons.south_west_rounded,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _summaryTile(
              'Debits',
              debits.toString(),
              Icons.north_east_rounded,
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryTile(String title, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 13),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Column(
        children: [
          Icon(icon, color: _accentColor, size: 19),
          const SizedBox(height: 7),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 17,
            ),
          ),
          Text(
            title,
            style: const TextStyle(color: Colors.white54, fontSize: 10),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(DynamicComponentNode component) {
    final properties = component.properties;

    return _applyLayout(
      component,
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.receipt_long_rounded,
            color: _parseColor(component.layout['text_color'], Colors.white30),
            size: 48,
          ),
          const SizedBox(height: 14),
          Text(
            properties['title']?.toString() ?? 'No transactions found',
            textAlign: TextAlign.center,
            style: _componentTextStyle(
              component,
              defaultSize: 15,
              defaultWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            properties['description']?.toString() ??
                'Your wallet activity will appear here.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white38, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _transactionCard(
    WalletTransactionItem item, {
    DynamicComponentNode? component,
  }) {
    final statusColor = _statusColor(item.status);
    final isProcessing = processingReferences.contains(item.reference);

    final radius = component == null
        ? 16.0
        : (component.layout['border_radius'] as num?)?.toDouble() ?? 16;

    final padding = component == null
        ? 15.0
        : (component.layout['padding'] as num?)?.toDouble() ?? 15;

    final background = component == null
        ? _cardColor
        : _parseColor(component.layout['background_color'], _cardColor);

    final textColor = component == null
        ? Colors.white
        : _parseColor(component.layout['text_color'], Colors.white);

    return InkWell(
      borderRadius: BorderRadius.circular(radius),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => TransactionReceiptScreen(transaction: item),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: EdgeInsets.all(padding),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: _accentColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    _transactionIcon(item),
                    color: _accentColor,
                    size: 19,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.displayTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: textColor,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        item.subtitle,
                        style: const TextStyle(
                          color: Colors.white54,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  item.formattedAmount,
                  style: TextStyle(
                    color: item.isCredit ? const Color(0xFF35D07F) : textColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    item.status.toUpperCase(),
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const Spacer(),
                if (item.isPending && item.isDeposit) ...[
                  if (item.canResumePayment)
                    TextButton(
                      onPressed: isProcessing
                          ? null
                          : () => _resumeDeposit(item),
                      child: const Text('Resume payment'),
                    ),
                  TextButton(
                    onPressed: isProcessing ? null : () => _verifyDeposit(item),
                    child: isProcessing
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Verify payment'),
                  ),
                ],
              ],
            ),
            if (item.reference.isNotEmpty)
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Ref: ${item.reference}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white38, fontSize: 10),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTransactionList({
    required List<WalletTransactionItem> transactions,
    required DynamicComponentNode component,
  }) {
    final filtered = _filter(transactions);

    if (filtered.isEmpty) {
      return _buildEmptyState(
        DynamicComponentNode(
          id: '${component.id}_empty',
          type: 'activity_empty_state',
          label: 'Empty state',
          visible: true,
          order: 0,
          layout: component.layout,
          properties: const {},
        ),
      );
    }

    final groups = <String, List<WalletTransactionItem>>{};

    for (final item in filtered) {
      groups.putIfAbsent(item.formattedDate, () => []).add(item);
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
      children: [
        for (final entry in groups.entries) ...[
          _buildDateGroup(entry.key),
          for (final item in entry.value) _transactionCard(item),
        ],
      ],
    );
  }

  Widget _buildDateGroup(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 12),
      child: Text(
        title,
        style: const TextStyle(
          color: Colors.white70,
          fontWeight: FontWeight.bold,
          fontSize: 13,
        ),
      ),
    );
  }

  Widget _buildDynamicComponent(
    DynamicComponentNode component,
    Widget children,
    List<WalletTransactionItem> transactions,
  ) {
    switch (component.type) {
      case 'activity_header':
        return _buildActivityHeader(component);

      case 'activity_search':
        return _buildSearch(component);

      case 'activity_filter_tabs':
        return _buildFilters(component);

      case 'activity_summary':
        return _buildSummary(component, transactions);

      case 'activity_date_group':
        return children;

      case 'activity_transaction_list':
        return Expanded(
          child: RefreshIndicator(
            onRefresh: _refresh,
            child: _buildTransactionList(
              transactions: transactions,
              component: component,
            ),
          ),
        );

      case 'activity_transaction_item':
        return children;

      case 'activity_empty_state':
        return _buildEmptyState(component);

      default:
        return children;
    }
  }

  Widget _buildLegacyContent() {
    return Column(
      children: [
        _buildFilters(
          DynamicComponentNode(
            id: 'legacy_filters',
            type: 'activity_filter_tabs',
            label: 'Filters',
            visible: true,
            order: 0,
            layout: const {},
            properties: const {},
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _refresh,
            child: _buildTransactions(),
          ),
        ),
      ],
    );
  }

  Widget _buildDynamicContent(List<WalletTransactionItem> transactions) {
    final components = _dynamicUIConfig?.activity.components ?? [];

    if (components.isEmpty) return _buildLegacyContent();

    final hasTransactionComponent = components.any(
      (component) =>
          component.visible && component.type == 'activity_transaction_list',
    );

    if (!hasTransactionComponent) return _buildLegacyContent();

    final sorted = components.where((component) => component.visible).toList()
      ..sort((a, b) => a.order.compareTo(b.order));

    final hasSearch = sorted.any(
      (component) => component.type == 'activity_search',
    );

    final hasFilters = sorted.any(
      (component) => component.type == 'activity_filter_tabs',
    );

    return Column(
      children: [
        for (final component in sorted.where(
          (component) => component.parentId == null,
        ))
          if (component.type != 'activity_transaction_list')
            _buildDynamicComponent(
              component,
              const SizedBox.shrink(),
              transactions,
            ),

        if (!hasSearch && !hasFilters) const SizedBox.shrink(),

        Expanded(
          child: Builder(
            builder: (context) {
              final listComponent = sorted.firstWhere(
                (component) => component.type == 'activity_transaction_list',
              );

              return RefreshIndicator(
                onRefresh: _refresh,
                child: _buildTransactionList(
                  transactions: transactions,
                  component: listComponent,
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildTransactions() {
    return FutureBuilder<List<WalletTransactionItem>>(
      future: transactionsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: HyellLoader(size: 100, color: Colors.white),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.cloud_off_rounded,
                    color: Colors.white54,
                    size: 42,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    snapshot.error.toString().replaceFirst('Exception: ', ''),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton(
                    onPressed: _refresh,
                    child: const Text('Try again'),
                  ),
                ],
              ),
            ),
          );
        }

        final transactions = snapshot.data ?? [];

        return _buildDynamicContent(transactions);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        backgroundColor: _backgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Activity History',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: _isLoadingDynamicUI
          ? const Center(child: HyellLoader(size: 80, color: Colors.white))
          : _buildTransactions(),
    );
  }
}
