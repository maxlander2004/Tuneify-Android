import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:musify/widgets/tuneify/tuneify_skeleton.dart';

void main() {
  for (final brightness in [Brightness.light, Brightness.dark]) {
    testWidgets('TuneifySkeleton renders ($brightness)', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(brightness: brightness, useMaterial3: true),
          home: const Scaffold(body: TuneifySkeleton(width: 100, height: 16)),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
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
            child: Scaffold(body: TuneifySkeleton(width: 100, height: 16)),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
