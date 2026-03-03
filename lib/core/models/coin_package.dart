/// Coin package model for recharge feature
class CoinPackage {
  final String id;
  final int coins;
  final int priceVnd;

  const CoinPackage({
    required this.id,
    required this.coins,
    required this.priceVnd,
  });

  /// Format price with Vietnamese Dong currency
  String get formattedPrice => '${priceVnd.toString().replaceAllMapped(
        RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
        (Match m) => '${m[1]}.',
      )}đ';

  /// Predefined packages for the app
  static const List<CoinPackage> defaultPackages = [
    CoinPackage(id: 'small', coins: 200, priceVnd: 20000),
    CoinPackage(id: 'medium', coins: 550, priceVnd: 50000),
    CoinPackage(id: 'large', coins: 1200, priceVnd: 100000),
  ];

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CoinPackage && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'CoinPackage(id: $id, coins: $coins, price: $priceVnd)';
}


