import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/api_client.dart';
import '../data/follow_up_repository.dart';

final followUpRepositoryProvider =
    Provider((ref) => FollowUpRepository(ref.watch(apiClientProvider)));

final followUpsProvider = FutureProvider.autoDispose(
  (ref) => ref.watch(followUpRepositoryProvider).list(),
);
