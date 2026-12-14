import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../models/especie.dart';
import '../models/estado_actuadores.dart';
import '../models/lectura.dart';
import '../models/terrario.dart';
import '../services/alertas.dart';
import '../services/herpy_repository.dart';
import '../services/notificaciones.dart';
import '../widgets/actuador_tile.dart';
import '../widgets/medidor_card.dart';

/// Pantalla principal del MVP: lecturas en vivo, alertas y control manual
/// de un terrario.
class TerrarioScreen extends StatefulWidget {
  const TerrarioScreen({
    super.key,
    required this.terrarioId,
    required this.repo,
  });

  final String terrarioId;
  final HerpyRepository repo;

  @override
  State<TerrarioScreen> createState() => _TerrarioScreenState();
}

class _TerrarioScreenState extends State<TerrarioScreen> {
  final List<StreamSubscription<dynamic>> _subs = [];
  StreamSubscription<Especie?>? _subEspecie;
  Timer? _reloj;

  Terrario? _terrario;
  Especie? _especie;
  Lectura? _lectura;
  EstadoActuadores _estado = const EstadoActuadores();
  EstadoActuadores _comandos = const EstadoActuadores();

  String get _id => widget.terrarioId;

  @override
  void initState() {
    super.initState();
    final repo = widget.repo;
    _subs.add(
      repo.terrario(_id).listen((t) {
        setState(() => _terrario = t);
        _escucharEspecie(t?.especieId);
      }),
    );
    _subs.add(
      repo.lecturaActual(_id).listen((l) {
        setState(() => _lectura = l);
        _revisarAlertas();
      }),
    );
    _subs.add(repo.estado(_id).listen((e) => setState(() => _estado = e)));
    _subs.add(repo.comandos(_id).listen((c) => setState(() => _comandos = c)));
    // Refresca cada 10 s para actualizar el indicador "en línea".
    _reloj = Timer.periodic(
      const Duration(seconds: 10),
      (_) => setState(() {}),
    );
  }

  void _escucharEspecie(String? especieId) {
    if (especieId == _especie?.id && _subEspecie != null) return;
    _subEspecie?.cancel();
    if (especieId == null) {
      _subEspecie = null;
      return;
    }
    _subEspecie = widget.repo.especie(especieId).listen((e) {
      setState(() => _especie = e);
      _revisarAlertas();
    });
  }

  List<Alerta> get _alertas {
    final l = _lectura, e = _especie;
    if (l == null || e == null || !l.estaEnLinea()) return const [];
    return evaluarLectura(l, e);
  }

  void _revisarAlertas() => Notificaciones.instancia.avisar(_alertas);

  Future<void> _cambiar(String actuador, bool valor) async {
    try {
      await widget.repo.enviarComando(
        terrarioId: _id,
        actuador: actuador,
        encendido: valor,
        uid: FirebaseAuth.instance.currentUser!.uid,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo enviar el comando: $e')),
      );
    }
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _subEspecie?.cancel();
    _reloj?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final enLinea = _lectura?.estaEnLinea() ?? false;
    final alertas = _alertas;
    final esquema = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(_terrario?.nombre ?? 'Herpy'),
        actions: [
          IconButton(
            tooltip: 'Cerrar sesión',
            icon: const Icon(Icons.logout),
            onPressed: () => FirebaseAuth.instance.signOut(),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Conexión con el ESP32
          Row(
            children: [
              Icon(
                Icons.circle,
                size: 12,
                color: enLinea ? Colors.green : esquema.outline,
              ),
              const SizedBox(width: 6),
              Text(
                enLinea
                    ? 'Terrario en línea'
                    : _lectura == null
                    ? 'Esperando al terrario…'
                    : 'Terrario desconectado',
              ),
              const Spacer(),
              if (_especie != null)
                Text(
                  _especie!.nombre,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
            ],
          ),
          const SizedBox(height: 12),

          // Alertas
          for (final a in alertas)
            Card(
              color: esquema.errorContainer,
              child: ListTile(
                leading: Icon(
                  Icons.warning_amber,
                  color: esquema.onErrorContainer,
                ),
                title: Text(
                  a.mensaje,
                  style: TextStyle(color: esquema.onErrorContainer),
                ),
              ),
            ),

          // Lecturas
          Row(
            children: [
              Expanded(
                child: MedidorCard(
                  titulo: 'Temperatura',
                  icono: Icons.thermostat,
                  valor: _lectura?.temperatura,
                  unidad: '°C',
                  min: _especie?.tempMin,
                  max: _especie?.tempMax,
                ),
              ),
              Expanded(
                child: MedidorCard(
                  titulo: 'Humedad',
                  icono: Icons.water_drop,
                  valor: _lectura?.humedad,
                  unidad: '%',
                  min: _especie?.humMin,
                  max: _especie?.humMax,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Control manual
          Card(
            child: Column(
              children: [
                ListTile(
                  title: const Text('Control manual'),
                  subtitle: Text(
                    _terrario?.modo == 'automatico'
                        ? 'Modo automático (fase 2)'
                        : 'Modo manual',
                  ),
                ),
                ActuadorTile(
                  titulo: 'Calefactor',
                  icono: Icons.local_fire_department,
                  pedido: _comandos.calefactor,
                  confirmado: _estado.calefactor,
                  habilitado: enLinea,
                  onCambio: (v) => _cambiar('calefactor', v),
                ),
                ActuadorTile(
                  titulo: 'Nebulizador',
                  icono: Icons.cloud,
                  pedido: _comandos.nebulizador,
                  confirmado: _estado.nebulizador,
                  habilitado: enLinea,
                  onCambio: (v) => _cambiar('nebulizador', v),
                ),
                if (_estado.motivo != null && _estado.motivo!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Text(
                      'Aviso del terrario: ${_estado.motivo}',
                      style: TextStyle(color: esquema.error),
                    ),
                  ),
              ],
            ),
          ),
          if (_lectura?.fecha != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                'Última lectura: ${TimeOfDay.fromDateTime(_lectura!.fecha!).format(context)}',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
        ],
      ),
    );
  }
}
