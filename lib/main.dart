import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'core/theme/app_theme.dart';
import 'core/services/storage_service.dart';
import 'core/services/api_client.dart';
import 'core/services/auth_services.dart';
import 'core/services/app_state.dart';
import 'core/router/app_router.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(statusBarColor: Colors.transparent),
  );

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint('Firebase.initializeApp failed: $e');
    try {
      await Firebase.initializeApp();
    } catch (e2) {
      debugPrint('Firebase fallback failed: $e2');
    }
  }

  final storage = StorageService();
  await storage.init();
  final api = ApiClient();
  final auth = AuthService(api: api, storage: storage);
  final appState = AppState(storage: storage, auth: auth, api: api);
  await appState.bootstrap();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: appState),
        Provider.value(value: storage),
        Provider.value(value: api),
        Provider.value(value: auth),
      ],
      child: QueueLessApp(appState: appState, storage: storage),
    ),
  );
}

class QueueLessApp extends StatelessWidget {
  final AppState appState;
  final StorageService storage;

  const QueueLessApp({
    super.key,
    required this.appState,
    required this.storage,
  });

  @override
  Widget build(BuildContext context) {
    final router = createRouter(appState, storage);
    return Consumer<AppState>(
      builder: (context, state, child) {
        return MaterialApp.router(
          title: 'QueueLess',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: state.themeMode,
          routerConfig: router,
        );
      },
    );
  }
}
