import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/models/product_model.dart';
import '../../../data/repositories/product_repository.dart';

final productDetailsProvider = FutureProvider.family<ProductModel, String>((
  ref,
  productId,
) async {
  final repo = ref.watch(productRepositoryProvider);
  final result = await repo.getProduct(productId);
  if (result.isFailure) throw result.error!;
  return result.value!;
});
