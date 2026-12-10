import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:musify/widgets/tuneify/tuneify_play_button.dart';

void main() {
  for (final brightness in [Brightness.light, Brightness.dark]) {
    testWidgets('TuneifyPlayButton renders ($brightness)', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(brightness: brightness, useMaterial3: true),
          home: Scaffold(
            body: TuneifyPlayButton(isPlaying: false, onPressed: () {}),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('RTL text scale 1.3', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
          child: const Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: TuneifyPlayButton(isPlaying: true, onPressed: _noop),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}

void _noop() {}
