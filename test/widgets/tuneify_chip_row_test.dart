import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:musify/widgets/tuneify/tuneify_chip_row.dart';

void main() {
  for (final brightness in [Brightness.light, Brightness.dark]) {
    testWidgets('TuneifyChipRow renders ($brightness)', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(brightness: brightness, useMaterial3: true),
          home: Scaffold(
            body: TuneifyChipRow(
              labels: const ['A', 'B', 'C'],
              selected: const {0},
              onChanged: (_) {},
              multi: true,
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
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: TuneifyChipRow(
                labels: ['A', 'B'],
                selected: {},
                onChanged: (s) {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
