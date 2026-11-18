import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core_providers.dart';
import 'domain/map_content.dart';

final getMapContentUseCaseProvider = Provider<GetMapContentUseCase>(
  (ref) => GetMapContentUseCase(ref.watch(riverRepositoryProvider)),
);
