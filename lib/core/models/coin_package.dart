/// Coin package model for recharge feature
class CoinPackage {
  final String id;
  final String code;
  final int coins;
  final int price;
  final String currency;
  final List<String> provider;
  final bool isActive;

  const CoinPackage({
    required this.id,
    required this.code,
    required this.coins,
    required this.price,
    required this.currency,
    required this.provider,
    this.isActive = true,
  });

  /// Create from JSON response
  factory CoinPackage.fromJson(Map<String, dynamic> json) {
    return CoinPackage(
      id: json['code'] as String? ?? json['id'] as String? ?? '',
      code: json['code'] as String? ?? '',
      coins: json['coins'] as int? ?? 0,
      price: json['price'] as int? ?? 0,
      currency: json['currency'] as String? ?? 'VND',
      provider: (json['provider'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      isActive: json['isActive'] as bool? ?? json['active'] as bool? ?? true,
    );
  }

  /// Format price with Vietnamese Dong currency
  String get formattedPrice {
    final priceStr = price.toString();
    return '${priceStr.replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    )}đ';
  }

  /// Get price in VND (for backward compatibility)
  int get priceVnd => price;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CoinPackage && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'CoinPackage(id: $id, code: $code, coins: $coins, price: $price)';
}


