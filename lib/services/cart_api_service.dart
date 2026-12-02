import 'package:dio/dio.dart';
import 'package:medifinder/config/api_config.dart';
import 'package:medifinder/models/cart_model.dart';
import 'package:medifinder/models/transaksi_model.dart';
import 'package:medifinder/services/api_client.dart';

class CartApiService {
  final ApiClient client;

  CartApiService(this.client);

  Map<String, dynamic>? _extractMap(dynamic raw) {
    if (raw is! Map) return null;
    final map = Map<String, dynamic>.from(raw);
    if (map['data'] is Map) {
      return Map<String, dynamic>.from(map['data'] as Map);
    }
    return map;
  }

  Future<CartData> getCart() async {
    try {
      final res = await client.dio.get('${ApiConfig.apiBase}/cart');
      final payload = _extractMap(res.data);
      return payload == null ? const CartData() : CartData.fromJson(payload);
    } on DioException catch (error) {
      final data = error.response?.data;
      if (error.response?.statusCode == 400 &&
          data is Map &&
          data['error'] == 'cart kosong') {
        return const CartData();
      }
      rethrow;
    }
  }

  Future<void> addToCart({required String obatId, int jumlah = 1}) async {
    try {
      await client.dio.post(
        '${ApiConfig.apiBase}/cart/items',
        data: {'obat_id': obatId, 'jumlah': jumlah},
      );
    } on DioException catch (error) {
      final response = error.response;
      if (response?.statusCode == 401) {
        throw Exception('Sesi login berakhir. Silakan masuk kembali.');
      }
      if (response?.statusCode == 403) {
        throw Exception(
          'Akun ini tidak memiliki akses ke keranjang. Masuk dengan akun pelanggan.',
        );
      }
      if (response == null) {
        throw Exception(
          'Server belum dapat dihubungi. Periksa koneksi dan lihat isi keranjang sebelum mencoba lagi.',
        );
      }
      final data = response.data;
      final message = data is Map ? data['error'] : null;
      throw Exception(switch (message) {
        'tidak bisa campur apotek berbeda' =>
          'Keranjang hanya bisa berisi obat dari satu apotek.',
        'stok tidak cukup' => 'Stok obat tidak cukup untuk jumlah tersebut.',
        'apotek sedang tidak menerima pesanan' =>
          'Apotek ini sedang tidak menerima pesanan.',
        'obat not found' ||
        'obat id tidak valid' ||
        'obat tidak valid' ||
        'obat tidak ditemukan' ||
        'data obat berubah; muat ulang halaman' =>
          'Obat tidak tersedia. Muat ulang katalog dan coba lagi.',
        _ =>
          'Obat gagal ditambahkan (HTTP ${response.statusCode}). Silakan coba lagi.',
      });
    }
  }

  Future<void> updateItem({required String itemId, required int jumlah}) async {
    await client.dio.put(
      '${ApiConfig.apiBase}/cart/items/$itemId',
      data: {'jumlah': jumlah},
    );
  }

  Future<void> deleteItem(String itemId) async {
    await client.dio.delete('${ApiConfig.apiBase}/cart/items/$itemId');
  }

  Future<CheckoutResult> checkout() async {
    final res = await client.dio.post('${ApiConfig.apiBase}/cart/checkout');
    final payload = _extractMap(res.data);
    if (payload != null) {
      return CheckoutResult.fromJson(payload);
    }
    throw StateError('Format respons checkout tidak sesuai');
  }

  Future<void> syncPaymentStatus(String id) async {
    await client.dio.post(
      '${ApiConfig.apiBase}/transaksi/${Uri.encodeComponent(id)}/refresh',
    );
  }

  Future<List<TransaksiModel>> getUserTransactions({String? status}) async {
    final res = await client.dio.get(
      '${ApiConfig.apiBase}/transaksi',
      queryParameters:
          status != null && status.isNotEmpty ? {'status': status} : null,
    );
    final data = res.data;
    if (data is Map && data['data'] is List) {
      return (data['data'] as List)
          .map(
            (e) => TransaksiModel.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList();
    } else if (data is List) {
      return data
          .map(
            (e) => TransaksiModel.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList();
    }
    return [];
  }

  Future<List<TransaksiDetailItem>> getTransactionDetail(String id) async {
    final res = await client.dio.get('${ApiConfig.apiBase}/transaksi/$id');
    final data = res.data;
    if (data is List) {
      return data
          .map(
            (e) => TransaksiDetailItem.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList();
    } else if (data is Map && data['data'] is List) {
      return (data['data'] as List)
          .map(
            (e) => TransaksiDetailItem.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList();
    }
    return [];
  }
}
