import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:medifinder/models/cart_model.dart';
import 'package:medifinder/providers.dart';

class CartNotifier extends AsyncNotifier<CartData> {
  @override
  Future<CartData> build() async {
    final api = ref.watch(cartApiServiceProvider);
    return api.getCart();
  }

  Future<void> refresh({bool showLoading = true}) async {
    if (showLoading || !state.hasValue) {
      state = const AsyncValue.loading();
    }
    state = await AsyncValue.guard(() async {
      final api = ref.read(cartApiServiceProvider);
      return api.getCart();
    });
  }

  Future<void> addItem(String obatId, {int jumlah = 1}) async {
    final api = ref.read(cartApiServiceProvider);
    await api.addToCart(obatId: obatId, jumlah: jumlah);
    await refresh(showLoading: false);
  }

  Future<void> updateQty(String itemId, int jumlah) async {
    final api = ref.read(cartApiServiceProvider);
    if (jumlah <= 0) {
      await api.deleteItem(itemId);
    } else {
      await api.updateItem(itemId: itemId, jumlah: jumlah);
    }
    await refresh(showLoading: false);
  }

  Future<void> removeItem(String itemId) async {
    final api = ref.read(cartApiServiceProvider);
    await api.deleteItem(itemId);
    await refresh(showLoading: false);
  }

  Future<CheckoutResult> checkout() async {
    final api = ref.read(cartApiServiceProvider);
    final result = await api.checkout();
    await refresh(showLoading: false);
    return result;
  }
}

final cartProvider = AsyncNotifierProvider.autoDispose<CartNotifier, CartData>(
  CartNotifier.new,
);

final cartItemCountProvider = Provider.autoDispose<int>((ref) {
  final cartAsync = ref.watch(cartProvider);
  return cartAsync.asData?.value.totalItemCount ?? 0;
});
