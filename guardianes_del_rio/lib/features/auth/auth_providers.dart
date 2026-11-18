import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core_providers.dart';
import 'domain/usecases/complete_welcome_usecase.dart';

final completeWelcomeUseCaseProvider = Provider<CompleteWelcomeUseCase>(
  (ref) => CompleteWelcomeUseCase(ref.watch(sessionRepositoryProvider)),
);
