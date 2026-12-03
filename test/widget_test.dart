// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:idmphi_app/main.dart';
import 'package:idmphi_app/providers/auth_provider.dart';
import 'package:idmphi_app/providers/language_provider.dart';
import 'package:idmphi_app/providers/meeting_provider.dart';
import 'package:idmphi_app/models/sign_language_type.dart';
import 'package:idmphi_app/screens/home_screen.dart';
import 'package:idmphi_app/screens/login_screen.dart';
import 'package:idmphi_app/screens/meeting_room_screen.dart';
import 'package:idmphi_app/widgets/meeting_control_bar.dart';
import 'package:idmphi_app/widgets/participants_dialog.dart';
import 'package:idmphi_app/widgets/reactions_bar.dart';

void main() {
  testWidgets('IDMPHIApp does not expose local storage error details', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const IDMPHIApp(startupError: 'Local database unavailable'),
    );

    expect(find.textContaining('Could not open local storage'), findsOneWidget);
    expect(find.textContaining('Local database unavailable'), findsNothing);
  });

  testWidgets('login screen fits a narrow mobile viewport', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final authProvider = AuthProvider();
    final meetingProvider = MeetingProvider();
    final languageProvider = LanguageProvider();
    addTearDown(authProvider.dispose);
    addTearDown(meetingProvider.dispose);
    addTearDown(languageProvider.dispose);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: authProvider),
          ChangeNotifierProvider.value(value: meetingProvider),
          ChangeNotifierProvider.value(value: languageProvider),
        ],
        child: const MaterialApp(home: LoginScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('IDMPHI'), findsOneWidget);
    await languageProvider.setLanguage(AppLanguage.english);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Welcome'), findsOneWidget);
  });

  testWidgets('home dashboard fits a narrow mobile viewport', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final authProvider = AuthProvider();
    await authProvider.setLocalProfile(
      name: 'Amina Example',
      role: UserRole.deafUser,
      signLanguage: SignLanguageType.tsl,
    );
    final meetingProvider = MeetingProvider();
    final languageProvider = LanguageProvider();
    addTearDown(authProvider.dispose);
    addTearDown(meetingProvider.dispose);
    addTearDown(languageProvider.dispose);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: authProvider),
          ChangeNotifierProvider.value(value: meetingProvider),
          ChangeNotifierProvider.value(value: languageProvider),
        ],
        child: const MaterialApp(home: HomeScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Kikao kipya'), findsOneWidget);
    await languageProvider.setLanguage(AppLanguage.english);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('New meeting'), findsOneWidget);
  });

  testWidgets('meeting join screen scrolls on short viewports', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 420);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final authProvider = AuthProvider();
    final meetingProvider = MeetingProvider()
      ..startInstantMeeting('Mkutano wa majaribio', 'Amina');
    addTearDown(authProvider.dispose);
    addTearDown(meetingProvider.dispose);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: authProvider),
          ChangeNotifierProvider.value(value: meetingProvider),
          ChangeNotifierProvider(create: (_) => LanguageProvider()),
        ],
        child: const MaterialApp(home: MeetingRoomScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    await tester.ensureVisible(
      find.text('Jiunge kwenye mkutano wa sauti/video'),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(
      find.text('Fungua chat ya ndani (bila mkutano hai)'),
    );
    await tester.tap(find.text('Fungua chat ya ndani (bila mkutano hai)'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('reaction picker wraps on narrow screens', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 420);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final meetingProvider = MeetingProvider();
    addTearDown(meetingProvider.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: meetingProvider,
        child: const MaterialApp(home: Scaffold(body: ReactionsBar())),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('👍'), findsOneWidget);
    expect(find.text('🤟'), findsOneWidget);
  });

  testWidgets('meeting toolbar remains scrollable on a narrow screen', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 420);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final languageProvider = LanguageProvider();
    addTearDown(languageProvider.dispose);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: languageProvider,
        child: const MaterialApp(
          home: Scaffold(
            body: MeetingControlBar(
              isMicOn: false,
              isVideoOn: true,
              isHandRaised: false,
              isCaptionEnabled: false,
              selectedSignLanguage: SignLanguageType.tsl,
              onMicToggle: _noop,
              onVideoToggle: _noop,
              onHandRaiseToggle: _noop,
              onCaptionToggle: _noop,
              onSignLanguageClick: _noop,
              onQuickSignClick: _noop,
              onChatClick: _noop,
              onParticipantsClick: _noop,
              onReactionsClick: _noop,
              onScreenShareClick: _noop,
              onLeaveClick: _noop,
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Nyosha mkono'), findsOneWidget);
  });

  testWidgets('participant controls disclose unavailable server actions', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final meetingProvider = MeetingProvider();
    final languageProvider = LanguageProvider();
    addTearDown(meetingProvider.dispose);
    addTearDown(languageProvider.dispose);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: meetingProvider),
          ChangeNotifierProvider.value(value: languageProvider),
        ],
        child: const MaterialApp(home: Scaffold(body: ParticipantsDialog())),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.textContaining('haujaunganishwa kwenye seva'), findsOneWidget);
    final muteAllButton = tester.widget<OutlinedButton>(
      find.widgetWithText(OutlinedButton, 'Nyamazisha wote'),
    );
    expect(muteAllButton.onPressed, isNull);
    expect(tester.takeException(), isNull);
  });
}

void _noop() {}
