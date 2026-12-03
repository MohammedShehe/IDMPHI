import 'dart:typed_data';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:idmphi_app/models/quick_sign.dart';
import 'package:idmphi_app/models/sign_language_type.dart';
import 'package:idmphi_app/providers/auth_provider.dart';
import 'package:idmphi_app/providers/language_provider.dart';
import 'package:idmphi_app/providers/meeting_provider.dart';
import 'package:idmphi_app/widgets/interpreter_window.dart';
import 'package:idmphi_app/widgets/meeting_control_bar.dart';
import 'package:idmphi_app/widgets/chat_drawer.dart';
import 'package:idmphi_app/widgets/meeting_info_dialog.dart';
import 'package:idmphi_app/widgets/meeting_transcript_dialog.dart';
import 'package:idmphi_app/widgets/participants_dialog.dart';
import 'package:idmphi_app/widgets/quick_sign_sheet.dart';
import 'package:idmphi_app/widgets/share_content_sheet.dart';
import 'package:idmphi_app/widgets/translate_speech_sheet.dart';
import 'package:idmphi_app/widgets/meeting_sign_panel.dart';

void main() {
  testWidgets('interpreter window switches to the TSL sign panel and back', (
    WidgetTester tester,
  ) async {
    final language = LanguageProvider();
    addTearDown(language.dispose);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: language,
        child: const MaterialApp(
          home: Scaffold(
            body: InterpreterWindow(
              interpreter: null,
              selectedSignLanguage: SignLanguageType.tsl,
            ),
          ),
        ),
      ),
    );

    expect(find.byType(MeetingSignPanel), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey('interpreter-window-view-toggle')),
    );
    await tester.pump();
    expect(find.byType(MeetingSignPanel), findsNothing);
    expect(find.text('Interpreter video is not connected'), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey('interpreter-window-view-toggle')),
    );
    await tester.pump();
    expect(find.byType(MeetingSignPanel), findsOneWidget);
  });

  testWidgets('interpreter picture-in-picture can move and resize', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(800, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final language = LanguageProvider();
    addTearDown(language.dispose);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: language,
        child: const MaterialApp(
          home: Scaffold(
            body: InterpreterWindow(
              interpreter: null,
              selectedSignLanguage: SignLanguageType.tsl,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final window = find.byKey(const ValueKey('interpreter-window'));
    final initialPosition = tester.getTopLeft(window);
    final initialSize = tester.getSize(window);

    await tester.drag(
      find.byKey(const ValueKey('interpreter-window-drag-handle')),
      const Offset(-40, 30),
    );
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(window).dx, closeTo(initialPosition.dx - 40, 2));
    expect(tester.getTopLeft(window).dy, closeTo(initialPosition.dy + 30, 2));

    await tester.drag(
      find.byKey(const ValueKey('interpreter-window-resize-handle')),
      const Offset(40, 35),
    );
    await tester.pumpAndSettle();
    expect(tester.getSize(window).width, greaterThan(initialSize.width));
    expect(tester.getSize(window).height, greaterThan(initialSize.height));
  });

  testWidgets('meeting panels fit a narrow phone viewport', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final auth = AuthProvider();
    final meeting = MeetingProvider();
    final language = LanguageProvider();
    addTearDown(auth.dispose);
    addTearDown(meeting.dispose);
    addTearDown(language.dispose);

    Future<void> checkPanel(Widget panel) async {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: auth),
            ChangeNotifierProvider.value(value: meeting),
            ChangeNotifierProvider.value(value: language),
          ],
          child: MaterialApp(home: Scaffold(body: panel)),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }

    await checkPanel(
      const InterpreterWindow(
        interpreter: null,
        selectedSignLanguage: SignLanguageType.tsl,
      ),
    );
    await checkPanel(const ParticipantsDialog());
    await checkPanel(const MeetingInfoDialog());
    await checkPanel(const MeetingTranscriptDialog());
    await checkPanel(const TranslateSpeechSheet());
    await checkPanel(const QuickSignSheet(onSignSelected: _ignoreSign));
    await checkPanel(const ShareContentSheet(onShareSelected: _ignoreShare));
    await checkPanel(
      const MeetingControlBar(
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
    );
    await checkPanel(const ChatDrawer());
  });
}

void _noop() {}
void _ignoreSign(QuickSign sign) {}
void _ignoreShare(
  String shareType,
  String title, {
  Uint8List? bytes,
  String? fileName,
}) {}
