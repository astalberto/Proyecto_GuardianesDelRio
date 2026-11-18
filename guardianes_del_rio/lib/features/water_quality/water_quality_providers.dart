import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core_providers.dart';
import 'domain/usecases/get_eco_data_usecase.dart';

// Composición de dependencias de water_quality (ADR-0012). Sin proveedor de
// calidad del agua (D5), los indicadores salen del contenido del periódico.

final getEcoDataUseCaseProvider = Provider<GetEcoDataUseCase>(
  (ref) => GetEcoDataUseCase(ref.watch(riverRepositoryProvider)),
);
