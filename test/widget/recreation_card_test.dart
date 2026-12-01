import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/features/recreations/domain/recreation_pair.dart';
import 'package:shotti_app/features/recreations/presentation/widgets/recreation_card.dart';

void main() {
  group('RecreationCard Widget Tests', () {
    final pair = RecreationPair(
      id: 'rec_test_1',
      referenceId: 'ref_test_1',
      referenceImagePath: '/fake/ref.jpg',
      recreationImagePath: '/fake/rec.jpg',
      createdAt: DateTime.utc(2026, 11, 2, 14, 30),
      referenceTitle: 'Sunset Silhouette',
      overlayOpacity: 0.5,
      overlayScale: 1.0,
    );

    testWidgets(
      'Renders reference title, tags, date, and handles tap callback',
      (tester) async {
        bool tapped = false;

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: Scaffold(
                body: RecreationCard(pair: pair, onTap: () => tapped = true),
              ),
            ),
          ),
        );

        // Verify title is rendered
        expect(find.text('Sunset Silhouette'), findsOneWidget);

        // Verify "Reference" and "Recreation" tags
        expect(find.text('Reference'), findsOneWidget);
        expect(find.text('Recreation'), findsOneWidget);

        // Verify date formatting
        expect(find.textContaining('Nov 2, 2026'), findsOneWidget);

        // Tap card
        await tester.tap(find.byType(RecreationCard));
        await tester.pump();
        expect(tapped, isTrue);
      },
    );
  });
}
