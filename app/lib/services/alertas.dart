import '../models/especie.dart';
import '../models/lectura.dart';

enum TipoAlerta { tempBaja, tempAlta, humBaja, humAlta, sensorFalla }

class Alerta {
  final TipoAlerta tipo;
  final String mensaje;
  const Alerta(this.tipo, this.mensaje);
}

/// Compara una lectura contra los rangos de la especie.
/// Es lógica pura (sin Firebase) para poder probarla con tests.
List<Alerta> evaluarLectura(Lectura l, Especie e) {
  if (!l.sensorOk) {
    return const [
      Alerta(TipoAlerta.sensorFalla, 'El sensor no está respondiendo'),
    ];
  }
  final alertas = <Alerta>[];
  String f(double v) => v.toStringAsFixed(1);
  if (l.temperatura < e.tempMin) {
    alertas.add(
      Alerta(
        TipoAlerta.tempBaja,
        'Temperatura baja: ${f(l.temperatura)} °C (mín. ${f(e.tempMin)} °C)',
      ),
    );
  } else if (l.temperatura > e.tempMax) {
    alertas.add(
      Alerta(
        TipoAlerta.tempAlta,
        'Temperatura alta: ${f(l.temperatura)} °C (máx. ${f(e.tempMax)} °C)',
      ),
    );
  }
  if (l.humedad < e.humMin) {
    alertas.add(
      Alerta(
        TipoAlerta.humBaja,
        'Humedad baja: ${f(l.humedad)} % (mín. ${f(e.humMin)} %)',
      ),
    );
  } else if (l.humedad > e.humMax) {
    alertas.add(
      Alerta(
        TipoAlerta.humAlta,
        'Humedad alta: ${f(l.humedad)} % (máx. ${f(e.humMax)} %)',
      ),
    );
  }
  return alertas;
}
