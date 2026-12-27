import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snapsense_ai/ui/core/theme.dart';
import 'package:snapsense_ai/ui/core/widgets/category_badge.dart';
import 'package:snapsense_ai/ui/core/widgets/status_banner.dart';

void main() {
  testWidgets('CategoryBadge renders readable label', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: SnapSenseTheme.light(),
        home: const Scaffold(body: CategoryBadge(category: 'MEDICINE_LABEL')),
      ),
    );

    expect(find.text('Labels'), findsOneWidget);
  });

  testWidgets('StatusBanner displays danger message and action', (
    tester,
  ) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: SnapSenseTheme.dark(),
        home: Scaffold(
          body: StatusBanner(
            tone: BannerTone.danger,
            message: 'Server unreachable',
            action: TextButton(
              onPressed: () => tapped = true,
              child: const Text('Retry'),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Server unreachable'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    expect(tapped, isTrue);
  });
}
