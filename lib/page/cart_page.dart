import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medifinder/models/cart_model.dart';

import 'package:medifinder/page/order_history_page.dart';
import 'package:medifinder/page/widgets/clinical_widgets.dart';
import 'package:medifinder/providers/cart_provider.dart';
import 'package:medifinder/services/payment_link.dart';
import 'package:medifinder/theme/app_ui.dart';

class CartPage extends ConsumerStatefulWidget {
  const CartPage({super.key});

  @override
  ConsumerState<CartPage> createState() => _CartPageState();
}

class _CartPageState extends ConsumerState<CartPage> {
  bool _isCheckingOut = false;
  String? _busyItemId;

  void _showErrorSnackBar(Object error) {
    if (!mounted) return;

    String message = error.toString().replaceAll('Exception:', '').trim();

    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map && data['error'] != null) {
        message = data['error'].toString();
      } else if (data is Map && data['message'] != null) {
        message = data['message'].toString();
      } else if (data != null && data.toString().trim().isNotEmpty) {
        message = data.toString().trim();
      } else if (error.message != null && error.message!.isNotEmpty) {
        message = error.message!;
      }
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: AppUi.text(color: Colors.white, fontSize: 13),
        ),
        backgroundColor: AppUi.colors(context).error,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _runItemMutation(
    String itemId,
    Future<void> Function() action,
  ) async {
    if (itemId.isEmpty) {
      _showErrorSnackBar('ID item keranjang tidak valid.');
      return;
    }
    if (_busyItemId != null) return;

    setState(() => _busyItemId = itemId);
    try {
      await action();
    } catch (e) {
      _showErrorSnackBar(e);
    } finally {
      if (mounted) setState(() => _busyItemId = null);
    }
  }

  Future<void> _handleCheckout() async {
    setState(() => _isCheckingOut = true);
    try {
      final result = await ref.read(cartProvider.notifier).checkout();

      if (!mounted) return;

      final openedPayment = await openPaymentLink(result.redirectUrl);

      if (!mounted) return;
      _showSuccessDialog(openedPayment: openedPayment);
    } catch (e) {
      _showErrorSnackBar(e);
    } finally {
      if (mounted) setState(() => _isCheckingOut = false);
    }
  }

  void _showSuccessDialog({required bool openedPayment}) {
    final palette = AppUi.colors(context);

    showModalBottomSheet(
      context: context,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: palette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: const Color(0xFF1B8A5A).withValues(alpha: .15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_circle_rounded,
                  color: Color(0xFF1B8A5A),
                  size: 38,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Pesanan Berhasil Dibuat!',
                style: AppUi.text(fontSize: 19, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text(
                openedPayment
                    ? 'Selesaikan pembayaran di browser untuk mengonfirmasi pesanan obat.'
                    : 'Halaman pembayaran tidak dapat dibuka. Pilih Lihat Pesanan untuk mencoba lagi.',
                textAlign: TextAlign.center,
                style: AppUi.text(fontSize: 13, color: palette.secondary),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        Navigator.pop(context);
                      },
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        side: BorderSide(color: Colors.grey.shade300),
                      ),
                      child: Text(
                        'Selesai',
                        style: AppUi.text(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const OrderHistoryPage(),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppUi.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Text(
                        'Lihat Pesanan',
                        style: AppUi.text(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final cartAsync = ref.watch(cartProvider);
    final palette = AppUi.colors(context);

    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(
        title: Text(
          'Keranjang Belanja',
          style: AppUi.text(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            tooltip: 'Riwayat Pesanan',
            icon: const Icon(Icons.receipt_long_outlined),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const OrderHistoryPage()),
              );
            },
          ),
          IconButton(
            tooltip: 'Muat ulang keranjang',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => ref.read(cartProvider.notifier).refresh(),
          ),
        ],
      ),
      body: cartAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    size: 48,
                    color: palette.error,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Gagal Memuat Keranjang',
                    style: AppUi.text(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Pastikan Anda sudah login dan server dapat dihubungi.',
                    textAlign: TextAlign.center,
                    style: AppUi.text(fontSize: 13, color: palette.secondary),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => ref.read(cartProvider.notifier).refresh(),
                    child: const Text('Coba Lagi'),
                  ),
                ],
              ),
            ),
          );
        },
        data: (cart) {
          if (cart.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: palette.softTeal,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.shopping_cart_outlined,
                        size: 64,
                        color: palette.primaryText,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Keranjang Masih Kosong',
                      style: AppUi.text(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Pilih obat yang kamu butuhkan dari apotek terdekat dan tambahkan ke sini.',
                      textAlign: TextAlign.center,
                      style: AppUi.text(fontSize: 13, color: palette.secondary),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.medication_outlined, size: 20),
                      label: const Text('Cari Obat Sekarang'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppUi.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 22,
                          vertical: 14,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: palette.softTeal,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.storefront_outlined,
                            size: 22,
                            color: palette.primaryText,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Apotek Penyedia',
                                  style: AppUi.text(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: palette.secondary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  cart.namaApotek.isNotEmpty
                                      ? cart.namaApotek
                                      : 'Nama apotek belum tersedia',
                                  style: AppUi.text(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: palette.primaryText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    ...cart.items.map(
                      (item) => _buildCartItemCard(item, cart.namaApotek),
                    ),
                    const SizedBox(height: 16),
                    ContentPanel(
                      padding: 16,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Ringkasan Pesanan',
                            style: AppUi.text(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Total Jumlah Item',
                                style: AppUi.text(
                                  fontSize: 13,
                                  color: palette.secondary,
                                ),
                              ),
                              Text(
                                '${cart.totalItemCount} item',
                                style: AppUi.text(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          const Divider(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Total Tagihan',
                                style: AppUi.text(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                rupiah(cart.total),
                                style: AppUi.text(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: AppUi.primary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                decoration: BoxDecoration(
                  color: palette.surface,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: .06),
                      blurRadius: 16,
                      offset: const Offset(0, -4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Total Pembayaran',
                            style: AppUi.text(
                              fontSize: 11,
                              color: palette.secondary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            rupiah(cart.total),
                            style: AppUi.text(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppUi.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    ElevatedButton.icon(
                      onPressed: _isCheckingOut ? null : _handleCheckout,
                      icon:
                          _isCheckingOut
                              ? const SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                              : const Icon(Icons.payment_rounded, size: 20),
                      label: Text(
                        _isCheckingOut ? 'Memproses...' : 'Checkout',
                        style: AppUi.text(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppUi.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 14,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildCartItemCard(CartItem item, String cartPharmacyName) {
    final palette = AppUi.colors(context);
    final isRowBusy = _busyItemId == item.id;
    final pharmacyName = item.namaApotek ?? cartPharmacyName;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: palette.softTeal,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.medication_outlined,
              color: palette.primaryText,
              size: 26,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        item.namaObat,
                        style: AppUi.text(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Hapus dari keranjang',
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        color: isRowBusy ? palette.secondary : palette.error,
                        size: 20,
                      ),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 32,
                        minHeight: 32,
                      ),
                      onPressed:
                          isRowBusy
                              ? null
                              : () => _runItemMutation(
                                item.id,
                                () => ref
                                    .read(cartProvider.notifier)
                                    .removeItem(item.id),
                              ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                if (pharmacyName.isNotEmpty) ...[
                  Text(
                    pharmacyName,
                    style: AppUi.text(fontSize: 12, color: palette.secondary),
                  ),
                  const SizedBox(height: 4),
                ],
                Text(
                  rupiah(item.harga),
                  style: AppUi.text(fontSize: 13, color: palette.secondary),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      rupiah(item.subtotal),
                      style: AppUi.text(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppUi.primary,
                      ),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        color: palette.background,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap:
                                isRowBusy
                                    ? null
                                    : () => _runItemMutation(
                                      item.id,
                                      () => ref
                                          .read(cartProvider.notifier)
                                          .updateQty(item.id, item.jumlah - 1),
                                    ),
                            child: const Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              child: Icon(Icons.remove, size: 16),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child:
                                isRowBusy
                                    ? const SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                    : Text(
                                      '${item.jumlah}',
                                      style: AppUi.text(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                          ),
                          InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap:
                                isRowBusy
                                    ? null
                                    : () => _runItemMutation(
                                      item.id,
                                      () => ref
                                          .read(cartProvider.notifier)
                                          .updateQty(item.id, item.jumlah + 1),
                                    ),
                            child: const Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              child: Icon(Icons.add, size: 16),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
