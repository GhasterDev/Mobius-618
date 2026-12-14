import 'package:material_ui/material_ui.dart';

/// Interruptor de un actuador. Muestra lo que se pidió (switch) y lo que
/// el ESP32 confirmó (subtítulo), porque pueden diferir unos segundos o
/// por un corte de seguridad.
class ActuadorTile extends StatelessWidget {
  const ActuadorTile({
    super.key,
    required this.titulo,
    required this.icono,
    required this.pedido,
    required this.confirmado,
    required this.onCambio,
    this.habilitado = true,
  });

  final String titulo;
  final IconData icono;
  final bool pedido;
  final bool confirmado;
  final bool habilitado;
  final ValueChanged<bool> onCambio;

  @override
  Widget build(BuildContext context) {
    final String subtitulo;
    if (pedido == confirmado) {
      subtitulo = confirmado ? 'Encendido' : 'Apagado';
    } else {
      subtitulo = pedido ? 'Encendiendo…' : 'Apagando…';
    }
    return SwitchListTile(
      secondary: Icon(
        icono,
        color: confirmado ? Theme.of(context).colorScheme.primary : null,
      ),
      title: Text(titulo),
      subtitle: Text(subtitulo),
      value: pedido,
      onChanged: habilitado ? onCambio : null,
    );
  }
}
