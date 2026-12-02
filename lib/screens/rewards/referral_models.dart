class ReferralSummary {
  final String? referralCode;
  final int totalReferrals;
  final int depositedReferrals;
  final int qualifiedReferrals;
  final Map<String, int> dealCounts;
  final List<ReferralUser> referrals;

  const ReferralSummary({
    this.referralCode,
    required this.totalReferrals,
    required this.depositedReferrals,
    required this.qualifiedReferrals,
    required this.dealCounts,
    required this.referrals,
  });

  factory ReferralSummary.fromJson(Map<String, dynamic> json) {
    final rawDeals = json['deals'];
    final rawReferrals = json['referrals'];

    final deals = rawDeals is Map
        ? rawDeals.map(
            (key, value) =>
                MapEntry(key.toString(), int.tryParse(value.toString()) ?? 0),
          )
        : <String, int>{};

    return ReferralSummary(
      referralCode: json['referral_code']?.toString(),
      totalReferrals: _toInt(json['total_referrals']),
      depositedReferrals: _toInt(json['deposited_referrals']),
      qualifiedReferrals: _toInt(json['qualified_referrals']),
      dealCounts: deals,
      referrals: rawReferrals is List
          ? rawReferrals
                .whereType<Map>()
                .map(
                  (item) =>
                      ReferralUser.fromJson(Map<String, dynamic>.from(item)),
                )
                .toList()
          : [],
    );
  }

  static int _toInt(dynamic value) =>
      int.tryParse(value?.toString() ?? '') ?? 0;
}

class ReferralUser {
  final String userId;
  final String username;
  final String? displayName;
  final DateTime? joinedAt;
  final bool registered;
  final bool deposited;
  final bool purchasedData;
  final bool qualified;

  const ReferralUser({
    required this.userId,
    required this.username,
    this.displayName,
    this.joinedAt,
    required this.registered,
    required this.deposited,
    required this.purchasedData,
    required this.qualified,
  });

  factory ReferralUser.fromJson(Map<String, dynamic> json) {
    final stages = json['stages'] is Map
        ? Map<String, dynamic>.from(json['stages'] as Map)
        : <String, dynamic>{};

    return ReferralUser(
      userId: json['user_id']?.toString() ?? '',
      username: json['username']?.toString() ?? 'User',
      displayName: json['display_name']?.toString(),
      joinedAt: DateTime.tryParse(json['joined_at']?.toString() ?? ''),
      registered: stages['registered'] == true,
      deposited: stages['deposited'] == true,
      purchasedData: stages['purchased_data'] == true,
      qualified: stages['qualified'] == true,
    );
  }
}

class ReferralDeal {
  final String id;
  final String referredUserId;
  final String status;
  final String? redeemedTransactionId;
  final String? redeemedNetwork;
  final String? redeemedPlanName;
  final double? redeemedAmount;
  final DateTime? createdAt;
  final DateTime? redeemedAt;

  const ReferralDeal({
    required this.id,
    required this.referredUserId,
    required this.status,
    this.redeemedTransactionId,
    this.redeemedNetwork,
    this.redeemedPlanName,
    this.redeemedAmount,
    this.createdAt,
    this.redeemedAt,
  });

  factory ReferralDeal.fromJson(Map<String, dynamic> json) {
    return ReferralDeal(
      id: json['id']?.toString() ?? '',
      referredUserId: json['referred_user_id']?.toString() ?? '',
      status: json['status']?.toString() ?? 'unknown',
      redeemedTransactionId: json['redeemed_transaction_id']?.toString(),
      redeemedNetwork: json['redeemed_network']?.toString(),
      redeemedPlanName: json['redeemed_plan_name']?.toString(),
      redeemedAmount: double.tryParse(
        json['redeemed_amount']?.toString() ?? '',
      ),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      redeemedAt: DateTime.tryParse(json['redeemed_at']?.toString() ?? ''),
    );
  }
}
