import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:musify/widgets/tuneify/artwork_gradient.dart';

void main() {
  for (final brightness in [Brightness.light, Brightness.dark]) {
    testWidgets('ArtworkGradient renders ($brightness)', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(brightness: brightness, useMaterial3: true),
          home: const Scaffold(
            body: ArtworkGradient(
              songId: 's1',
              color: Colors.green,
              child: SizedBox(width: 10, height: 10),
            ),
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
              body: ArtworkGradient(child: SizedBox(width: 10, height: 10)),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
