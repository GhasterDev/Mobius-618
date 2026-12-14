import 'package:material_ui/material_ui.dart';

/// Tarjeta grande que muestra una medición y su rango ideal.
class MedidorCard extends StatelessWidget {
  const MedidorCard({
    super.key,
    required this.titulo,
    required this.icono,
    required this.valor,
    required this.unidad,
    this.min,
    this.max,
  });

  final String titulo;
  final IconData icono;
  final double? valor;
  final String unidad;
  final double? min;
  final double? max;

  bool get _fueraDeRango =>
      valor != null &&
      ((min != null && valor! < min!) || (max != null && valor! > max!));

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final color = _fueraDeRango ? esquema.error : esquema.primary;
    final texto = (valor == null || valor!.isNaN)
        ? '--'
        : valor!.toStringAsFixed(1);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icono, color: color),
                const SizedBox(width: 6),
                Text(titulo, style: Theme.of(context).textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '$texto $unidad',
              style: Theme.of(context).textTheme.displaySmall
                  ?.copyWith(color: color, fontWeight: FontWeight.bold),
            ),
            if (min != null && max != null)
              Text(
                'Ideal: ${min!.toStringAsFixed(0)}–${max!.toStringAsFixed(0)} $unidad',
                style: Theme.of(context).textTheme.bodySmall,
              ),
          ],
        ),
      ),
    );
  }
}
