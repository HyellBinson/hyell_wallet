class DataPlan {
  final String id;
  final String network;
  final String data;
  final String validity;
  final double price;
  final double? referralSellingPrice;
  final String category;
  final bool isActive;
  final bool isHot;
  final bool isRecommended;

  const DataPlan({
    required this.id,
    required this.network,
    required this.data,
    required this.validity,
    required this.price,
    this.referralSellingPrice,
    this.category = 'Regular',
    this.isActive = true,
    this.isHot = false,
    this.isRecommended = false,
  });

  bool get hasReferralPrice =>
      referralSellingPrice != null &&
      referralSellingPrice! > 0 &&
      referralSellingPrice! < price;

  double get referralSavings =>
      hasReferralPrice ? price - referralSellingPrice! : 0;

  factory DataPlan.fromJson(Map<String, dynamic> json) {
    final price = double.tryParse(json['selling_price']?.toString() ?? '');

    if (price == null || !price.isFinite || price <= 0) {
      throw const FormatException('Invalid data plan price.');
    }

    final referralPrice = double.tryParse(
      json['referral_selling_price']?.toString() ?? '',
    );

    final id = json['id']?.toString() ?? '';
    final network = json['network']?.toString() ?? '';
    final data = json['data_amount']?.toString() ?? '';
    final validity = json['validity']?.toString() ?? '';

    if (id.isEmpty || network.isEmpty || data.isEmpty) {
      throw const FormatException('Invalid data plan received.');
    }

    return DataPlan(
      id: id,
      network: _formatNetwork(network),
      data: data,
      validity: validity,
      price: price,
      referralSellingPrice:
          referralPrice != null &&
              referralPrice.isFinite &&
              referralPrice > 0 &&
              referralPrice < price
          ? referralPrice
          : null,
      category: json['category']?.toString() ?? 'Regular',
      isActive: json['is_active'] == true,
      isHot: json['is_hot'] == true,
      isRecommended: json['is_recommended'] == true,
    );
  }

  static String _formatNetwork(String value) {
    switch (value.toLowerCase()) {
      case 'mtn':
        return 'MTN';
      case 'airtel':
        return 'Airtel';
      case 'glo':
        return 'Glo';
      case 't2':
      case 't2mobile':
        return 'T2mobile';
      default:
        return value;
    }
  }
}
