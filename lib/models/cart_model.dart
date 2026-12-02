class CartItem {
  final String id;
  final String obatId;
  final String namaObat;
  final String? gambarUrl;
  final String? namaApotek;
  final double harga;
  final int jumlah;
  final double subtotal;

  const CartItem({
    required this.id,
    required this.obatId,
    required this.namaObat,
    this.gambarUrl,
    this.namaApotek,
    required this.harga,
    required this.jumlah,
    required this.subtotal,
  });

  static String _extractId(Map<String, dynamic> json) {
    final raw = json['id'] ?? json['item_id'] ?? json['cart_item_id'];
    final str = raw?.toString().trim();
    if (str == null || str.isEmpty || str == 'null') return '';
    return str;
  }

  static String? _extractImage(Map<String, dynamic> json) {
    final obatObj = json['obat'] is Map
        ? Map<String, dynamic>.from(json['obat'] as Map)
        : <String, dynamic>{};

    final raw = json['gambar_obat'] ??
        json['gambar_url'] ??
        json['gambar'] ??
        json['image_url'] ??
        json['image'] ??
        obatObj['gambar_url'] ??
        obatObj['gambar'] ??
        obatObj['image_url'] ??
        obatObj['image'];

    final str = raw?.toString().trim();
    if (str == null || str.isEmpty || str == 'null') return null;
    return str;
  }

  static String _extractNamaObat(Map<String, dynamic> json) {
    final obatObj = json['obat'] is Map
        ? Map<String, dynamic>.from(json['obat'] as Map)
        : <String, dynamic>{};

    final raw = json['nama_obat'] ??
        json['nama'] ??
        json['obat_nama'] ??
        obatObj['nama_obat'] ??
        obatObj['nama'];

    final str = raw?.toString().trim();
    if (str == null || str.isEmpty || str == 'null') return 'Obat';
    return str;
  }

  static String? _extractNamaApotek(Map<String, dynamic> json) {
    final apotekObj = json['apotek'] is Map
        ? Map<String, dynamic>.from(json['apotek'] as Map)
        : <String, dynamic>{};

    final raw = json['nama_apotek'] ??
        json['apotek_nama'] ??
        apotekObj['nama_apotek'] ??
        apotekObj['nama'];

    final str = raw?.toString().trim();
    if (str == null || str.isEmpty || str == 'null') return null;
    return str;
  }

  factory CartItem.fromJson(Map<String, dynamic> json) {
    return CartItem(
      id: _extractId(json),
      obatId: json['obat_id']?.toString() ?? '',
      namaObat: _extractNamaObat(json),
      gambarUrl: _extractImage(json),
      namaApotek: _extractNamaApotek(json),
      harga: (json['harga'] as num?)?.toDouble() ?? 0.0,
      jumlah: (json['jumlah'] as num?)?.toInt() ?? 1,
      subtotal: (json['subtotal'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class CartData {
  final String apotekId;
  final String namaApotek;
  final String? gambarApotek;
  final List<CartItem> items;
  final double total;

  const CartData({
    this.apotekId = '',
    this.namaApotek = '',
    this.gambarApotek,
    this.items = const [],
    this.total = 0.0,
  });

  bool get isEmpty => items.isEmpty;
  int get totalItemCount => items.fold(0, (sum, i) => sum + i.jumlah);

  static String _extractNamaApotek(
    Map<String, dynamic> json,
    List<CartItem> items,
  ) {
    final apotekObj = json['apotek'] is Map
        ? Map<String, dynamic>.from(json['apotek'] as Map)
        : <String, dynamic>{};

    final raw = json['nama_apotek'] ??
        json['apotek_nama'] ??
        apotekObj['nama_apotek'] ??
        apotekObj['nama'];

    final str = raw?.toString().trim();
    if (str != null && str.isNotEmpty && str != 'null') return str;

    for (final item in items) {
      if (item.namaApotek != null && item.namaApotek!.isNotEmpty) {
        return item.namaApotek!;
      }
    }
    return '';
  }

  static String? _extractGambarApotek(Map<String, dynamic> json) {
    final apotekObj = json['apotek'] is Map
        ? Map<String, dynamic>.from(json['apotek'] as Map)
        : <String, dynamic>{};

    final raw = json['gambar_apotek'] ??
        json['apotek_gambar'] ??
        apotekObj['gambar_url'] ??
        apotekObj['gambar'] ??
        apotekObj['foto'];

    final str = raw?.toString().trim();
    if (str == null || str.isEmpty || str == 'null') return null;
    return str;
  }

  factory CartData.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final itemsList = (rawItems is List)
        ? rawItems
            .map((e) => CartItem.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList()
        : <CartItem>[];

    return CartData(
      apotekId: json['apotek_id']?.toString() ?? '',
      namaApotek: _extractNamaApotek(json, itemsList),
      gambarApotek: _extractGambarApotek(json),
      items: itemsList,
      total: (json['total'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class CheckoutResult {
  final String message;
  final String transaksiId;
  final String snapToken;
  final String redirectUrl;

  const CheckoutResult({
    required this.message,
    required this.transaksiId,
    required this.snapToken,
    required this.redirectUrl,
  });

  factory CheckoutResult.fromJson(Map<String, dynamic> json) {
    return CheckoutResult(
      message: json['message']?.toString() ?? 'Checkout berhasil',
      transaksiId: json['transaksi_id']?.toString() ?? '',
      snapToken: json['snap_token']?.toString() ?? '',
      redirectUrl: json['redirect_url']?.toString() ?? '',
    );
  }
}