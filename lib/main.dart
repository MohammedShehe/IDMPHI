// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'providers/auth_provider.dart';
import 'providers/meeting_provider.dart';
import 'providers/language_provider.dart';
import 'services/local_chat_database.dart';
import 'screens/splash_screen.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'screens/meeting_room_screen.dart';
import 'screens/schedule_meeting_screen.dart';
import 'screens/accessibility_settings_screen.dart';
import 'screens/interpreter_portal_screen.dart';
import 'screens/tsl_translation_screen.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(await _bootstrap());
}

Future<Widget> _bootstrap() async {
  LocalChatDatabase? chatDatabase;
  AuthProvider? authProvider;
  LanguageProvider? languageProvider;
  MeetingProvider? meetingProvider;
  String? startupError;
  try {
    chatDatabase = await LocalChatDatabase.open();
    authProvider = AuthProvider(database: chatDatabase);
    await authProvider.initialize();
    languageProvider = LanguageProvider(database: chatDatabase);
    await languageProvider.initialize();
    meetingProvider = MeetingProvider(chatDatabase: chatDatabase);
    await meetingProvider.initialize();
  } catch (error) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        library: 'IDMPHI startup local storage',
      ),
    );
    startupError = 'storage_unavailable';
  }
  return IDMPHIApp(
    chatDatabase: chatDatabase,
    authProvider: authProvider,
    languageProvider: languageProvider,
    meetingProvider: meetingProvider,
    startupError: startupError,
    onRetry: () async => runApp(await _bootstrap()),
  );
}

class IDMPHIApp extends StatelessWidget {
  final LocalChatDatabase? chatDatabase;
  final AuthProvider? authProvider;
  final LanguageProvider? languageProvider;
  final MeetingProvider? meetingProvider;
  final String? startupError;
  final Future<void> Function()? onRetry;

  const IDMPHIApp({
    super.key,
    this.chatDatabase,
    this.authProvider,
    this.languageProvider,
    this.meetingProvider,
    this.startupError,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    if (startupError != null) {
      return MaterialApp(
        title: 'IDMPHI - hifadhi ya kifaa',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: _LocalStorageErrorScreen(onRetry: onRetry),
      );
    }

    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(
          value: authProvider ?? AuthProvider(database: chatDatabase),
        ),
        ChangeNotifierProvider(
          create: (_) =>
              meetingProvider ?? MeetingProvider(chatDatabase: chatDatabase),
        ),
        ChangeNotifierProvider.value(
          value: languageProvider ?? LanguageProvider(database: chatDatabase),
        ),
      ],
      child: Consumer<LanguageProvider>(
        builder: (context, language, _) => MaterialApp(
          title: 'IDMPHI - Inclusive Meeting Platform',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          locale: Locale(language.isSwahili ? 'sw' : 'en'),
          supportedLocales: const [Locale('sw'), Locale('en')],
          // ignore: deprecated_member_use
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          initialRoute: '/',
          routes: {
            '/': (context) => const SplashScreen(),
            '/login': (context) => const LoginScreen(),
            '/home': (context) => const HomeScreen(),
            '/meeting_room': (context) => const MeetingRoomScreen(),
            '/schedule': (context) => const ScheduleMeetingScreen(),
            '/settings': (context) => const AccessibilitySettingsScreen(),
            '/interpreter_portal': (context) => const InterpreterPortalScreen(),
            '/tsl': (context) => const TslTranslationScreen(),
          },
        ),
      ),
    );
  }
}

class _LocalStorageErrorScreen extends StatelessWidget {
  final Future<void> Function()? onRetry;

  const _LocalStorageErrorScreen({this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: ListView(
                shrinkWrap: true,
                children: [
                  const Icon(
                    Icons.storage_outlined,
                    color: AppColors.teal,
                    size: 56,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Imeshindikana kufungua hifadhi ya kifaa\n'
                    'Could not open local storage',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: AppColors.navy,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Taarifa za ndani hazikupatikana. Funga na ufungue tena app. '
                    'Ikiwa tatizo litaendelea, wasiliana na msimamizi.\n\n'
                    'Local data is unavailable. Restart the app. If the problem '
                    'continues, contact your administrator.',
                    style: TextStyle(color: AppColors.muted, height: 1.5),
                  ),
                  if (onRetry != null) ...[
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      key: const ValueKey('startup-retry'),
                      onPressed: () => onRetry!(),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Jaribu tena / Try again'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
