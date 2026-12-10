import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:musify/widgets/tuneify/tuneify_cover.dart';

void main() {
  for (final brightness in [Brightness.light, Brightness.dark]) {
    testWidgets('TuneifyCover renders ($brightness)', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(brightness: brightness, useMaterial3: true),
          home: const Scaffold(
            body: Center(child: TuneifyCover(size: 48, title: 'Hello')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(TuneifyCover), findsOneWidget);
    });
  }

  testWidgets('TuneifyCover RTL no overflow', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: const Directionality(
          textDirection: TextDirection.rtl,
          child: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(1.3)),
            child: Scaffold(
              body: Center(child: TuneifyCover(size: 48, title: 'Hello')),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
