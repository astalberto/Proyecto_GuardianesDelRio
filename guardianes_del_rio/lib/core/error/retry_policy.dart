import 'failure.dart';

/// Política de reintentos automáticos de Riverpod para toda la app
/// (`ProviderScope(retry: appRetryPolicy)` en `main.dart`).
///
/// Por defecto Riverpod reintenta hasta 10 veces con espera creciente y la
/// pantalla sigue en "Cargando…" mientras tanto: un niño sin señal esperaría
/// casi 40 segundos antes de ver el mensaje amable, y un contenido que no
/// existe se volvería a leer 10 veces (cuota de lecturas del plan Spark).
/// Por eso solo se reintentan los fallos pasajeros, 2 veces: a 1 s y a 2 s.
/// El resto muestra el error enseguida, con su botón "Intentar otra vez".
Duration? appRetryPolicy(int retryCount, Object error) {
  if (retryCount >= _maxRetries) return null;
  return switch (error) {
    NetworkFailure() || ServerFailure() => Duration(seconds: 1 << retryCount),
    _ => null,
  };
}

const _maxRetries = 2;
