import 'package:flutter/material.dart';

/// Lewy Explorador, la mascota guía (estándar §7.2).
///
/// PROVISIONAL: una gota dentro de un círculo hasta que exista la ilustración
/// (la animación llega con la decisión D8 y F3.5). Es decorativa: la
/// información nunca depende de ella (estándar §12), así que el lector de
/// pantalla la omite.
class Mascot extends StatelessWidget {
  const Mascot({super.key, this.size = 96});

  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: colors.primaryContainer,
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.water_drop_outlined,
          size: size / 2,
          color: colors.primary,
        ),
      ),
    );
  }
}
