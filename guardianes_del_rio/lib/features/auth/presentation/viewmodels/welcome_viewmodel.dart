import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth_providers.dart';

/// ViewModel de la bienvenida.
class WelcomeViewModel extends Notifier<void> {
  @override
  void build() {}

  Future<void> enter() => ref.read(completeWelcomeUseCaseProvider)();
}

final welcomeViewModelProvider = NotifierProvider<WelcomeViewModel, void>(
  WelcomeViewModel.new,
);
