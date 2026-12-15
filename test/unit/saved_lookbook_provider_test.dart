import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shotti_app/features/explore/presentation/saved_lookbook_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SavedLookbookNotifier & HiddenExploreNotifier Persistence', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test(
      'Persists saved reference IDs across ProviderContainer restarts',
      () async {
        final firstContainer = ProviderContainer();
        firstContainer
            .read(savedLookbookProvider.notifier)
            .toggle('demo_floral_portrait');
        expect(
          firstContainer.read(savedLookbookProvider),
          contains('demo_floral_portrait'),
        );

        // Allow async SharedPreferences write to flush
        await Future<void>.delayed(const Duration(milliseconds: 20));
        firstContainer.dispose();

        final secondContainer = ProviderContainer();
        addTearDown(secondContainer.dispose);
        secondContainer.read(savedLookbookProvider);
        await Future<void>.delayed(const Duration(milliseconds: 20));

        expect(
          secondContainer.read(savedLookbookProvider),
          contains('demo_floral_portrait'),
        );
      },
    );

    test(
      'Persists hidden explore IDs across ProviderContainer restarts',
      () async {
        final firstContainer = ProviderContainer();
        firstContainer
            .read(hiddenExploreProvider.notifier)
            .hide('demo_neon_street');
        await Future<void>.delayed(const Duration(milliseconds: 20));
        firstContainer.dispose();

        final secondContainer = ProviderContainer();
        addTearDown(secondContainer.dispose);
        secondContainer.read(hiddenExploreProvider);
        await Future<void>.delayed(const Duration(milliseconds: 20));

        expect(
          secondContainer.read(hiddenExploreProvider),
          contains('demo_neon_street'),
        );
      },
    );
  });
}
