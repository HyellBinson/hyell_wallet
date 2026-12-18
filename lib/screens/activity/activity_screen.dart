import 'package:flutter/material.dart';

import '../../models/dynamic_ui_config.dart';
import '../../services/dynamic_ui_service.dart';
import '../../services/transaction_service.dart';
import '../../services/deposit_service.dart';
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

  late Future<List<WalletTransactionItem>> transactionsFuture;

  final Set<String> processingReferences = {};
  final TextEditingController searchController = TextEditingController();

  DynamicUIConfig? _dynamicUIConfig;
  bool _isLoadingDynamicUI = true;

  // ---------------------------------------------------------
  // THEME COLORS
  // ---------------------------------------------------------

  bool get _isDark => Theme.of(context).brightness == Brightness.dark;

  Color get _backgroundColor =>
      _isDark ? const Color(0xFF0D0F12) : const Color(0xFFF8FAF9);

  Color get _cardColor => _isDark ? const Color(0xFF171A1F) : Colors.white;

  Color get _primaryTextColor =>
      _isDark ? Colors.white : const Color(0xFF202522);

  Color get _secondaryTextColor =>
      _isDark ? Colors.white70 : const Color(0xFF66716B);

  Color get _mutedTextColor =>
      _isDark ? Colors.white38 : const Color(0xFF929B95);

  Color get _borderColor =>
      _isDark ? Colors.white.withValues(alpha: 0.06) : const Color(0xFFE8EEEA);

  Color get _chipBackground =>
      _isDark ? const Color(0xFF20242A) : const Color(0xFFEDF2EF);

  static const Color _accentColor = Color(0xFF20B875);

  List<DynamicComponentNode> get _components {
    return _dynamicUIConfig?.activity.components ?? [];
  }

  @override
  void initState() {
    super.initState();
    _loadTransactions();
    _loadDynamicUI();
  }

  @override
  void dispose() {
    searchController.dispose();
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

      setState(() {
        _isLoadingDynamicUI = false;
      });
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

  // ---------------------------------------------------------
  // DYNAMIC UI HELPERS
  // ---------------------------------------------------------

  DynamicComponentNode? _findComponent(String type) {
    final matches =
        _components.where((component) => component.type == type).toList()
          ..sort((a, b) => a.order.compareTo(b.order));

    if (matches.isEmpty) return null;

    return matches.first;
  }

  bool _hasComponent(String type) {
    return _components.any((component) => component.type == type);
  }

  bool _isVisible(String type) {
    return _components.any(
      (component) => component.type == type && component.visible,
    );
  }

  List<DynamicComponentNode> get _rootComponents {
    final result =
        _components
            .where(
              (component) => component.parentId == null && component.visible,
            )
            .toList()
          ..sort((a, b) => a.order.compareTo(b.order));

    return result;
  }

  String _property(
    DynamicComponentNode? component,
    String key,
    String fallback,
  ) {
    final value = component?.properties[key];

    if (value == null || value.toString().trim().isEmpty) {
      return fallback;
    }

    return value.toString();
  }

  double _number(DynamicComponentNode? component, String key, double fallback) {
    final value = component?.layout[key];

    if (value is num) return value.toDouble();

    return double.tryParse(value?.toString() ?? '') ?? fallback;
  }

  Color _parseColor(dynamic value, Color fallback) {
    if (value == null) return fallback;

    var hex = value.toString().replaceAll('#', '').trim();

    if (hex.isEmpty) return fallback;

    try {
      if (hex.length == 6) hex = 'FF$hex';

      return Color(int.parse(hex, radix: 16));
    } catch (_) {
      return fallback;
    }
  }

  Color _layoutColor(
    DynamicComponentNode? component,
    String key,
    Color fallback,
  ) {
    return _parseColor(component?.layout[key], fallback);
  }

  Widget _applyLayout(
    DynamicComponentNode? component,
    Widget child, {
    Color? defaultBackground,
  }) {
    if (component == null) return child;

    final padding = _number(component, 'padding', 12);
    final margin = _number(component, 'margin', 0);
    final radius = _number(component, 'border_radius', 16);
    final borderWidth = _number(component, 'border_width', 0);

    final background = _layoutColor(
      component,
      'background_color',
      defaultBackground ?? Colors.transparent,
    );

    final borderColor = _layoutColor(component, 'border_color', _borderColor);

    final width = _number(component, 'width', 100);

    return Container(
      width: width >= 100 ? double.infinity : null,
      margin: EdgeInsets.all(margin),
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(radius),
        border: borderWidth > 0
            ? Border.all(color: borderColor, width: borderWidth)
            : null,
      ),
      child: child,
    );
  }

  // ---------------------------------------------------------
  // TRANSACTION FILTERING
  // ---------------------------------------------------------

  List<WalletTransactionItem> _filter(
    List<WalletTransactionItem> transactions,
  ) {
    return transactions.where((item) {
      final text =
          '${item.type} ${item.description} ${item.displayTitle} '
                  '${item.subtitle} ${item.status} ${item.reference}'
              .toLowerCase();

      if (searchQuery.isNotEmpty && !text.contains(searchQuery.toLowerCase())) {
        return false;
      }

      if (selectedFilter == 'All') return true;

      switch (selectedFilter) {
        case 'Data':
          return text.contains('data') || text.contains('bundle');

        case 'Airtime':
          return text.contains('airtime');

        case 'Wallet':
          return item.isDeposit ||
              text.contains('wallet') ||
              text.contains('withdraw');

        default:
          return true;
      }
    }).toList();
  }

  // ---------------------------------------------------------
  // DEPOSITS
  // ---------------------------------------------------------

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

  // ---------------------------------------------------------
  // TRANSACTION APPEARANCE
  // ---------------------------------------------------------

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

    if (text.contains('airtime')) {
      return Icons.phone_android_rounded;
    }

    if (item.isDeposit) {
      return Icons.account_balance_wallet_rounded;
    }

    if (item.isCredit) return Icons.south_west_rounded;

    return Icons.north_east_rounded;
  }

  Widget _transactionCard(
    WalletTransactionItem item,
    DynamicComponentNode? component,
  ) {
    final statusColor = _statusColor(item.status);

    final isProcessing = processingReferences.contains(item.reference);

    final padding = _number(component, 'padding', 15);
    final radius = _number(component, 'border_radius', 16);

    final cardBackground = _layoutColor(
      component,
      'background_color',
      _cardColor,
    );

    final borderColor = _layoutColor(component, 'border_color', _borderColor);

    final borderWidth = _number(component, 'border_width', 1);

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
          color: cardBackground,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: borderColor, width: borderWidth),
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
                          color: _primaryTextColor,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        item.subtitle,
                        style: TextStyle(
                          color: _secondaryTextColor,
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
                    color: item.isCredit
                        ? const Color(0xFF35D07F)
                        : _primaryTextColor,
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
                  style: TextStyle(color: _mutedTextColor, fontSize: 10),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------
  // COMPONENT 1: ACTIVITY HEADER
  // ---------------------------------------------------------

  Widget _buildHeader(DynamicComponentNode component) {
    return _applyLayout(
      component,
      Align(
        alignment: Alignment.centerLeft,
        child: Text(
          _property(
            component,
            'title',
            component.label.isNotEmpty ? component.label : 'Your Transactions',
          ),
          style: TextStyle(
            color: _layoutColor(component, 'text_color', _primaryTextColor),
            fontSize: _number(component, 'font_size', 17),
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------
  // COMPONENT 2: ACTIVITY SEARCH
  // ---------------------------------------------------------

  Widget _buildSearch(DynamicComponentNode component) {
    return _applyLayout(
      component,
      TextField(
        controller: searchController,
        onChanged: (value) {
          setState(() => searchQuery = value);
        },
        style: TextStyle(color: _primaryTextColor),
        decoration: InputDecoration(
          hintText: _property(
            component,
            'placeholder',
            'Search transactions...',
          ),
          hintStyle: TextStyle(color: _mutedTextColor),
          prefixIcon: Icon(Icons.search_rounded, color: _secondaryTextColor),
          suffixIcon: searchQuery.isNotEmpty
              ? IconButton(
                  onPressed: () {
                    searchController.clear();
                    setState(() => searchQuery = '');
                  },
                  icon: Icon(Icons.close, color: _secondaryTextColor),
                )
              : null,
          filled: true,
          fillColor: _layoutColor(component, 'background_color', _cardColor),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(
              _number(component, 'border_radius', 14),
            ),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 14,
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------
  // COMPONENT 3: FILTER TABS
  // ---------------------------------------------------------

  List<String> _filterOptions(DynamicComponentNode component) {
    final configured = component.properties['filters'];

    if (configured is List) {
      final values = configured
          .map((value) => value.toString())
          .where((value) => value.trim().isNotEmpty)
          .toList();

      if (values.isNotEmpty) return values;
    }

    if (configured is String && configured.trim().isNotEmpty) {
      return configured
          .split(',')
          .map((value) => value.trim())
          .where((value) => value.isNotEmpty)
          .toList();
    }

    return ['All', 'Data', 'Airtime', 'Wallet'];
  }

  Widget _buildFilters(DynamicComponentNode component) {
    final filters = _filterOptions(component);

    if (!filters.contains(selectedFilter)) {
      selectedFilter = filters.isNotEmpty ? filters.first : 'All';
    }

    return _applyLayout(
      component,
      SizedBox(
        height: 43,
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
              selectedColor: _layoutColor(
                component,
                'background_color',
                _accentColor,
              ),
              backgroundColor: _chipBackground,
              labelStyle: TextStyle(
                color: selected ? Colors.black : _primaryTextColor,
                fontWeight: FontWeight.w600,
              ),
              side: BorderSide.none,
            );
          },
        ),
      ),
    );
  }

  // ---------------------------------------------------------
  // COMPONENT 4: ACTIVITY SUMMARY
  // ---------------------------------------------------------

  Widget _buildSummary(
    DynamicComponentNode component,
    List<WalletTransactionItem> transactions,
  ) {
    final pending = transactions.where((item) => item.isPending).length;

    return _applyLayout(
      component,
      Row(
        children: [
          Expanded(
            child: _summaryValue(
              _property(component, 'total_label', 'Transactions'),
              transactions.length.toString(),
            ),
          ),
          Expanded(
            child: _summaryValue(
              _property(component, 'pending_label', 'Pending'),
              pending.toString(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryValue(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: TextStyle(
            color: _primaryTextColor,
            fontSize: 19,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(label, style: TextStyle(color: _secondaryTextColor, fontSize: 12)),
      ],
    );
  }

  // ---------------------------------------------------------
  // COMPONENT 5: DATE GROUP
  // ---------------------------------------------------------

  Widget _buildDateGroup(DynamicComponentNode? component, String date) {
    return _applyLayout(
      component,
      Align(
        alignment: Alignment.centerLeft,
        child: Text(
          date,
          style: TextStyle(
            color: _layoutColor(component, 'text_color', _secondaryTextColor),
            fontSize: _number(component, 'font_size', 13),
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------
  // COMPONENT 8: EMPTY STATE
  // ---------------------------------------------------------

  Widget _buildEmptyState(DynamicComponentNode? component) {
    return _applyLayout(
      component,
      Column(
        children: [
          Icon(Icons.receipt_long_rounded, color: _mutedTextColor, size: 48),
          const SizedBox(height: 14),
          Text(
            _property(component, 'title', 'No transactions found'),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _primaryTextColor,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _property(
              component,
              'description',
              'Your wallet activity will appear here.',
            ),
            textAlign: TextAlign.center,
            style: TextStyle(color: _secondaryTextColor, fontSize: 12),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------
  // COMPONENT 6: TRANSACTION LIST
  // COMPONENT 7: TRANSACTION ITEM
  // ---------------------------------------------------------

  Widget _buildTransactionList(List<WalletTransactionItem> transactions) {
    final filtered = _filter(transactions);

    final emptyComponent = _findComponent('activity_empty_state');

    if (filtered.isEmpty) {
      return RefreshIndicator(
        color: _accentColor,
        backgroundColor: _cardColor,
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          children: [
            const SizedBox(height: 100),
            _buildEmptyState(
              _isVisible('activity_empty_state') ? emptyComponent : null,
            ),
          ],
        ),
      );
    }

    final groups = <String, List<WalletTransactionItem>>{};

    for (final item in filtered) {
      groups.putIfAbsent(item.formattedDate, () => []).add(item);
    }

    final dateComponent = _findComponent('activity_date_group');
    final itemComponent = _findComponent('activity_transaction_item');

    return RefreshIndicator(
      color: _accentColor,
      backgroundColor: _cardColor,
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 160),
        children: [
          for (final entry in groups.entries) ...[
            _buildDateGroup(
              _isVisible('activity_date_group') ? dateComponent : null,
              entry.key,
            ),
            for (final item in entry.value)
              _transactionCard(
                item,
                _isVisible('activity_transaction_item') ? itemComponent : null,
              ),
          ],
        ],
      ),
    );
  }

  // ---------------------------------------------------------
  // DYNAMIC COMPONENT ASSEMBLY
  // ---------------------------------------------------------

  Widget _buildActivityContent(List<WalletTransactionItem> transactions) {
    final components = _rootComponents;

    final hasTransactionList = components.any(
      (component) => component.type == 'activity_transaction_list',
    );

    final renderedRepeatableTypes = <String>{};

    final children = <Widget>[];

    for (final component in components) {
      switch (component.type) {
        case 'activity_header':
          children.add(_buildHeader(component));
          break;

        case 'activity_search':
          children.add(_buildSearch(component));
          break;

        case 'activity_filter_tabs':
          children.add(_buildFilters(component));
          break;

        case 'activity_summary':
          children.add(_buildSummary(component, transactions));
          break;

        case 'activity_date_group':
        case 'activity_transaction_item':
        case 'activity_empty_state':
          // These are templates rendered by the transaction list.
          // Do not render them again as standalone components.
          break;

        case 'activity_transaction_list':
          if (renderedRepeatableTypes.add(component.type)) {
            children.add(Expanded(child: _buildTransactionList(transactions)));
          }
          break;
      }
    }

    // Partial configurations must still preserve transaction history.
    // If the Admin configuration has not added a list component yet,
    // the normal transaction list remains available.
    if (!hasTransactionList) {
      children.add(Expanded(child: _buildTransactionList(transactions)));
    }

    // If the configuration is empty, retain the default Activity UI.
    if (children.isEmpty) {
      children.add(_buildHeaderFallback());
      children.add(Expanded(child: _buildTransactionList(transactions)));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }

  Widget _buildHeaderFallback() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          'Your Transactions',
          style: TextStyle(
            color: _primaryTextColor,
            fontSize: 17,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------
  // BODY
  // ---------------------------------------------------------

  Widget _buildBody() {
    return FutureBuilder<List<WalletTransactionItem>>(
      future: transactionsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: HyellLoader(size: 100, color: _accentColor));
        }

        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.cloud_off_rounded,
                    color: _secondaryTextColor,
                    size: 42,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    snapshot.error.toString().replaceFirst('Exception: ', ''),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: _primaryTextColor),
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

        return _buildActivityContent(snapshot.data ?? []);
      },
    );
  }

  // ---------------------------------------------------------
  // BUILD
  // ---------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        backgroundColor: _backgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: _primaryTextColor),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Activity History',
          style: TextStyle(
            color: _primaryTextColor,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: _isLoadingDynamicUI
          ? Center(child: HyellLoader(size: 80, color: _accentColor))
          : _buildBody(),
    );
  }
}
