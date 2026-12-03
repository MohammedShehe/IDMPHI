// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:idmphi_app/screens/tsl_translation_screen.dart';

import 'sign_library_test.dart' as lib;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('typed phrase is translated into signs', (tester) async {
    tester.view.physicalSize = const Size(1200, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final library = lib.loadLibrary();
    await tester.pumpWidget(
      MaterialApp(
        home: TslTranslationScreen(
          libraryLoader: () async => library,
          autoListen: false,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    await tester.enterText(
      find.byKey(const ValueKey('tsl-manual-phrase')),
      'habari',
    );
    await tester.tap(find.byKey(const ValueKey('tsl-manual-submit')));
    await tester.pump();

    expect(find.byKey(const ValueKey('sign-player-caption')), findsOneWidget);
    expect(find.byKey(const ValueKey('tsl-history')), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 3));
  });
}
