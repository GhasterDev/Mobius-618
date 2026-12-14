import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'config.dart';
import 'firebase_options.dart';
import 'screens/login_screen.dart';
import 'screens/terrario_screen.dart';
import 'services/herpy_repository.dart';
import 'services/notificaciones.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await Notificaciones.instancia.iniciar();
  runApp(HerpyApp(repo: HerpyRepository()));
}

class HerpyApp extends StatelessWidget {
  const HerpyApp({super.key, required this.repo});

  final HerpyRepository repo;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Herpy',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2E7D32)),
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2E7D32),
          brightness: Brightness.dark,
        ),
      ),
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          final user = snap.data;
          if (user == null) return const LoginScreen();
          Notificaciones.instancia.registrarPush(repo, user.uid);
          return TerrarioScreen(terrarioId: kTerrarioId, repo: repo);
        },
      ),
    );
  }
}
