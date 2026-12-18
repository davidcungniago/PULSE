import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/api_client.dart';
import '../data/catalog_repository.dart';

final catalogRepositoryProvider =
    Provider((ref) => CatalogRepository(ref.watch(apiClientProvider)));

final applicationCatalogProvider = FutureProvider.autoDispose(
  (ref) => ref.watch(catalogRepositoryProvider).load(),
);
