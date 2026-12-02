import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medifinder/models/transaksi_model.dart';
import 'package:medifinder/page/widgets/clinical_widgets.dart';
import 'package:medifinder/providers.dart';
import 'package:medifinder/theme/app_ui.dart';
import 'package:medifinder/services/payment_link.dart';

class OrderHistoryPage extends ConsumerStatefulWidget {
  const OrderHistoryPage({super.key});

  @override
  ConsumerState<OrderHistoryPage> createState() => _OrderHistoryPageState();
}

class _OrderHistoryPageState extends ConsumerState<OrderHistoryPage>
    with WidgetsBindingObserver {
  int _filterIndex = 0;
  static const _filters = ['Semua', 'Menunggu Bayar', 'Selesai', 'Batal'];

  List<TransaksiModel> _list = [];
  bool _loading = true;
  String? _error;
  int _fetchId = 0;
  String? _syncingOrderId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _fetch();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _fetch();
  }

  Future<void> _fetch() async {
    final fetchId = ++_fetchId;
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final api = ref.read(cartApiServiceProvider);
      String? statusQuery;
      if (_filterIndex == 1) statusQuery = 'pending';
      if (_filterIndex == 2) statusQuery = 'paid';
      if (_filterIndex == 3) statusQuery = 'cancelled';

      final result = await api.getUserTransactions(status: statusQuery);
      if (!mounted || fetchId != _fetchId) return;
      setState(() {
        _list = result;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || fetchId != _fetchId) return;
      setState(() {
        _error = e.toString().replaceAll('Exception:', '').trim();
        _loading = false;
      });
    }
  }

  Future<void> _syncPaymentStatus(String id) async {
    if (_syncingOrderId != null) return;
    setState(() => _syncingOrderId = id);
    try {
      await ref.read(cartApiServiceProvider).syncPaymentStatus(id);
      if (mounted) await _fetch();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Status pembayaran belum dapat diperiksa. Coba lagi.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _syncingOrderId = null);
    }
  }

  Future<void> _openPayment(String url, {BuildContext? detailContext}) async {
    final opened = await openPaymentLink(url);
    if (!mounted) return;
    if (opened) {
      if (detailContext != null &&
          detailContext.mounted &&
          ModalRoute.of(detailContext)?.isCurrent == true) {
        Navigator.pop(detailContext);
      }
      return;
    }

    await showDialog<void>(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            title: const Text('Pembayaran tidak dapat dibuka'),
            content: const Text(
              'Pastikan browser di perangkat Anda aktif, lalu coba lagi.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Tutup'),
              ),
            ],
          ),
    );
  }

  void _showDetail(TransaksiModel tx) async {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppUi.colors(context).surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) {
        return FutureBuilder<List<TransaksiDetailItem>>(
          future: ref.read(cartApiServiceProvider).getTransactionDetail(tx.id),
          builder: (context, snapshot) {
            return Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Rincian Pesanan',
                        style: AppUi.text(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Tutup',
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildStatusPill(tx.status),
                  const SizedBox(height: 16),
                  Text(
                    'Apotek Penyedia',
                    style: AppUi.text(
                      fontSize: 12,
                      color: AppUi.colors(context).secondary,
                    ),
                  ),
                  Text(
                    tx.namaApotek.isEmpty
                        ? 'Nama apotek belum tersedia'
                        : tx.namaApotek,
                    style: AppUi.text(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Order ID: ${tx.id}',
                    style: AppUi.text(
                      fontSize: 12,
                      color: AppUi.colors(context).secondary,
                    ),
                  ),
                  const Divider(height: 24),
                  if (snapshot.connectionState == ConnectionState.waiting)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: CircularProgressIndicator(),
                      ),
                    )
                  else if (snapshot.hasError || !snapshot.hasData)
                    Text(
                      'Gagal memuat detail item.',
                      style: AppUi.text(
                        fontSize: 13,
                        color: AppUi.colors(context).error,
                      ),
                    )
                  else ...[
                    ...snapshot.data!.map(
                      (item) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                '${item.namaObat} x${item.jumlah}',
                                style: AppUi.text(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Text(
                              rupiah(item.subtotal),
                              style: AppUi.text(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const Divider(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Total Pembayaran',
                        style: AppUi.text(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        rupiah(tx.totalHarga),
                        style: AppUi.text(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: AppUi.primary,
                        ),
                      ),
                    ],
                  ),
                  if (tx.isPending &&
                      tx.paymentUrl != null &&
                      tx.paymentUrl!.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed:
                            () => _openPayment(
                              tx.paymentUrl!,
                              detailContext: ctx,
                            ),
                        icon: const Icon(Icons.payment_rounded, size: 18),
                        label: const Text('Lanjutkan Pembayaran'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppUi.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildStatusPill(String status) {
    final s = status.toLowerCase();
    Color bg;
    Color fg;
    String label;

    if (s == 'pending') {
      bg = const Color(0xFFFEF3C7);
      fg = const Color(0xFFB45309);
      label = 'Menunggu Pembayaran';
    } else if (s == 'paid' ||
        s == 'settlement' ||
        s == 'ready' ||
        s == 'completed') {
      bg = const Color(0xFFD1FAE5);
      fg = const Color(0xFF047857);
      label = s == 'completed' ? 'Selesai' : 'Lunas';
    } else {
      bg = const Color(0xFFFFE4E6);
      fg = const Color(0xFFBE123C);
      label = 'Dibatalkan / Kadaluarsa';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: AppUi.text(fontSize: 11, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppUi.colors(context).background,
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: 'Perbarui Status Pembayaran',
            onPressed: _loading ? null : _fetch,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
        title: Text(
          'Riwayat Pesanan',
          style: AppUi.text(fontSize: 18, fontWeight: FontWeight.w700),
        ),
      ),
      body: Column(
        children: [
          // Filter Pills
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: FilterPills(
              labels: _filters,
              selected: _filterIndex,
              onSelected: (i) {
                setState(() => _filterIndex = i);
                _fetch();
              },
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _fetch,
              child:
                  _loading
                      ? const Center(child: CircularProgressIndicator())
                      : _error != null
                      ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _error!,
                                textAlign: TextAlign.center,
                                style: AppUi.text(
                                  fontSize: 13,
                                  color: AppUi.colors(context).error,
                                ),
                              ),
                              const SizedBox(height: 12),
                              ElevatedButton(
                                onPressed: _fetch,
                                child: const Text('Coba Lagi'),
                              ),
                            ],
                          ),
                        ),
                      )
                      : _list.isEmpty
                      ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.receipt_long_outlined,
                                size: 56,
                                color: AppUi.colors(context).secondary,
                              ),
                              const SizedBox(height: 14),
                              Text(
                                'Belum Ada Transaksi',
                                style: AppUi.text(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Pesanan obat yang kamu beli akan tercatat di sini.',
                                textAlign: TextAlign.center,
                                style: AppUi.text(
                                  fontSize: 13,
                                  color: AppUi.colors(context).secondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                      : ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(16),
                        itemCount: _list.length,
                        itemBuilder: (context, index) {
                          final tx = _list[index];
                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppUi.colors(context).surface,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: Colors.grey.shade300),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    _buildStatusPill(tx.status),
                                    Text(
                                      tx.createdAt != null
                                          ? '${tx.createdAt!.day}/${tx.createdAt!.month}/${tx.createdAt!.year}'
                                          : '',
                                      style: AppUi.text(
                                        fontSize: 12,
                                        color: AppUi.colors(context).secondary,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  'ID: ${tx.id.length > 18 ? '${tx.id.substring(0, 18)}...' : tx.id}',
                                  style: AppUi.text(
                                    fontSize: 12,
                                    color: AppUi.colors(context).secondary,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Total Tagihan:',
                                      style: AppUi.text(
                                        fontSize: 13,
                                        color: AppUi.colors(context).secondary,
                                      ),
                                    ),
                                    Text(
                                      rupiah(tx.totalHarga),
                                      style: AppUi.text(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        color: AppUi.primary,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton(
                                        onPressed: () => _showDetail(tx),
                                        style: OutlinedButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 10,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                          side: BorderSide(
                                            color: Colors.grey.shade300,
                                          ),
                                        ),
                                        child: Text(
                                          'Lihat Rincian',
                                          style: AppUi.text(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ),
                                    if (tx.isPending &&
                                        tx.paymentUrl != null &&
                                        tx.paymentUrl!.isNotEmpty) ...[
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: ElevatedButton(
                                          onPressed:
                                              () =>
                                                  _openPayment(tx.paymentUrl!),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: AppUi.primary,
                                            foregroundColor: Colors.white,
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 10,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                          ),
                                          child: Text(
                                            'Bayar',
                                            style: AppUi.text(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                if (tx.isPending && tx.id.isNotEmpty)
                                  TextButton(
                                    onPressed:
                                        _syncingOrderId == null
                                            ? () => _syncPaymentStatus(tx.id)
                                            : null,
                                    child: Text(
                                      _syncingOrderId == tx.id
                                          ? 'Memeriksa pembayaran…'
                                          : 'Cek Status Pembayaran',
                                    ),
                                  ),
                              ],
                            ),
                          );
                        },
                      ),
            ),
          ),
        ],
      ),
    );
  }
}
