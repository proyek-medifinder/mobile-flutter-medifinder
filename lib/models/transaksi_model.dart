class TransaksiModel {
  final String id;
  final String userId;
  final String apotekId;
  final String namaApotek;
  final double totalHarga;
  final String status;
  final String? snapToken;
  final String? paymentUrl;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const TransaksiModel({
    required this.id,
    required this.userId,
    required this.apotekId,
    this.namaApotek = '',
    required this.totalHarga,
    required this.status,
    this.snapToken,
    this.paymentUrl,
    this.createdAt,
    this.updatedAt,
  });

  bool get isPending => status.toLowerCase() == 'pending';
  bool get isPaid =>
      status.toLowerCase() == 'paid' ||
      status.toLowerCase() == 'settlement' ||
      status.toLowerCase() == 'ready' ||
      status.toLowerCase() == 'completed';
  bool get isCanceled =>
      status.toLowerCase() == 'cancelled' ||
      status.toLowerCase() == 'canceled' ||
      status.toLowerCase() == 'expire' ||
      status.toLowerCase() == 'expired';

  factory TransaksiModel.fromJson(Map<String, dynamic> json) {
    return TransaksiModel(
      id: json['id']?.toString() ?? '',
      userId: json['user_id']?.toString() ?? '',
      apotekId: json['apotek_id']?.toString() ?? '',
      namaApotek: json['nama_apotek']?.toString().trim() ?? '',
      totalHarga: (json['total_harga'] as num?)?.toDouble() ?? 0.0,
      status: json['status']?.toString() ?? 'pending',
      snapToken: json['snap_token']?.toString(),
      paymentUrl: json['payment_url']?.toString(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString())
          : null,
    );
  }
}

class TransaksiDetailItem {
  final String id;
  final String transaksiId;
  final String obatId;
  final String namaObat;
  final int jumlah;
  final double harga;
  final double subtotal;

  const TransaksiDetailItem({
    required this.id,
    required this.transaksiId,
    required this.obatId,
    this.namaObat = 'Obat',
    required this.jumlah,
    required this.harga,
    this.subtotal = 0.0,
  });

  factory TransaksiDetailItem.fromJson(Map<String, dynamic> json) {
    final qty = (json['jumlah'] as num?)?.toInt() ?? 1;
    final price = (json['harga'] as num?)?.toDouble() ?? 0.0;
    return TransaksiDetailItem(
      id: json['id']?.toString() ?? '',
      transaksiId: json['transaksi_id']?.toString() ?? '',
      obatId: json['obat_id']?.toString() ?? '',
      namaObat: json['nama_obat']?.toString() ?? 'Obat',
      jumlah: qty,
      harga: price,
      subtotal: (json['subtotal'] as num?)?.toDouble() ?? (price * qty),
    );
  }
}
