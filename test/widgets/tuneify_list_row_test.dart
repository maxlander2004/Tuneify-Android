import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:musify/theme/tuneify_tokens.dart';
import 'package:musify/widgets/tuneify/tuneify_list_row.dart';

void main() {
  for (final brightness in [Brightness.light, Brightness.dark]) {
    testWidgets('TuneifyListRow renders ($brightness)', (tester) async {
      await tester.pumpWidget(
        TuneifyDensityScope(
          notifier: ValueNotifier(TuneifyDensity.compact),
          child: MaterialApp(
            theme: ThemeData(brightness: brightness, useMaterial3: true),
            home: const Scaffold(
              body: TuneifyListRow(
                title: 'Song title',
                subtitle: 'Artist',
                isPlaying: false,
                leadingNumber: 1,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('TuneifyListRow RTL text scale 1.3', (tester) async {
    await tester.pumpWidget(
      TuneifyDensityScope(
        notifier: ValueNotifier(TuneifyDensity.compact),
        child: MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
            child: const Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(
                body: TuneifyListRow(title: 'Song title', subtitle: 'Artist'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
  });
}
