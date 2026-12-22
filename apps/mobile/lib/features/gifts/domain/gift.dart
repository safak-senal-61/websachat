class Gift {
  const Gift({
    required this.id,
    required this.name,
    required this.cost,
    required this.category,
    required this.asset,
    this.popular = false,
    this.variant = 'Klasik',
  });

  factory Gift.fromMap(Map<String, dynamic> json) {
    final id = json['id']?.toString() ?? '';
    final suppliedAsset = json['asset']?.toString().trim() ?? '';
    return Gift(
      id: id,
      name: json['name']?.toString().trim().isNotEmpty == true
          ? json['name'].toString().trim()
          : 'Hediye',
      cost: (json['cost'] as num?)?.toInt() ?? 0,
      category: json['category']?.toString().trim().isNotEmpty == true
          ? json['category'].toString().trim()
          : 'Diğer',
      asset: suppliedAsset.isNotEmpty
          ? suppliedAsset
          : 'assets/gifts/$id.webp',
      popular: json['popular'] == true,
      variant: json['variant']?.toString() ?? 'Klasik',
    );
  }

  final String id;
  final String name;
  final int cost;
  final String category;
  final String asset;
  final bool popular;
  final String variant;
}
