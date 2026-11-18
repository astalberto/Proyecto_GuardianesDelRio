# ADR-0012: Raíces de composición (providers por feature y router en core)

- **Estado:** Propuesta (2026-11-17), pendiente de aprobación de los tres porque fija cómo se revisan los imports de todos los módulos.
- **Contexto:** ARCHITECTURE.md §2.3 dice que cada contrato tiene un provider que en los tests se sobreescribe, pero no dice dónde vive. Las reglas de dependencia dicen que `presentation` solo importa `domain` y `core`, y que ningún ViewModel importa `data`. Aun así, algún archivo tiene que crear el `Fake…Repository` (o el `RepositoryImpl`) y los use cases. Además, el router de `core/navigation/` (F0.5) tiene que construir las pantallas de cada feature.
- **Decisión:**
  1. Cada feature tiene un `<feature>_providers.dart` en su raíz, fuera de `domain/`, `data/` y `presentation/`. Declara los providers de repositorio (fake o real) y de use case. Es el único archivo de la feature fuera de `data/` que importa `data/`, y es donde van los chequeos de plataforma (`kIsWeb`) que no estén en un DataSource (plan §2.5).
  2. Los ViewModels importan ese archivo y usan **solo providers de use case**, nunca los de repositorio.
  3. `core/navigation/app_router.dart` es la raíz de composición de pantallas: es el único archivo de `core/` que importa features, y solo importa sus `presentation/screens/`.
  4. Los tests sobreescriben los providers de **repositorio** (`overrideWithValue`) con fakes o mocks, nunca los de use case, para probar también el use case.
- **Justificación:** pasar de fake a implementación real (Sprint 3 en adelante) cambia una línea por repositorio sin tocar ViewModels ni pantallas. La revisión por imports sigue siendo mecánica: las únicas excepciones a las reglas son estos dos tipos de archivo.
- **Consecuencias:** regla de revisión: un ViewModel importa `domain/` y `<feature>_providers.dart`, nunca `data/`; `features/X/**` sigue sin importar `features/Y/**`. Al agregar una feature con repositorio se crea su `<feature>_providers.dart` y se suma su parámetro a `test/helpers/pump_app.dart`, que monta la app con fakes sin retardo. Si algún día hiciera falta un contenedor de DI más formal, la migración queda acotada a estos archivos.
