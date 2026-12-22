import 'dart:io';
import 'dart:typed_data';

import 'package:finamp/services/download_storage.dart';
import 'package:finamp/components/album_image.dart';
import 'package:finamp/hive_registrar.g.dart';
import 'package:finamp/l10n/app_localizations.dart';
import 'package:finamp/models/finamp_models.dart';
import 'package:finamp/models/locale_adapter.dart';
import 'package:finamp/models/theme_mode_adapter.dart';
import 'package:finamp/screens/layout_settings_screen.dart';
import 'package:finamp/services/eink_policy.dart';
import 'package:finamp/services/finamp_settings_helper.dart';
import 'package:finamp/services/theme_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce_flutter/adapters.dart';

void main() {
  late Directory dir;
  const name = 'FinampSettings';
  setUp(() async {
    dir = await Directory.systemTemp.createTemp('finamp-display-');
    Hive.init(dir.path);
    if (!Hive.isAdapterRegistered(28)) {
      Hive.registerAdapters();
      Hive.registerAdapter(ThemeModeAdapter());
      Hive.registerAdapter(ColorAdapter());
      Hive.registerAdapter(LocaleAdapter());
    }
    final box = await Hive.openBox<FinampSettings>(name);
    await box.put(
      name,
      FinampSettings(
        downloadLocations: [],
        downloadLocationsMap: {},
        tabSortBy: {},
        tabSortOrder: {},
        homeScreenConfiguration: const FinampHomeScreenConfiguration(actions: [], sections: []),
        gridImageSize: 160,
        homeScreenImageSize: 160,
        deviceId: 'test',
        themeMode: ThemeMode.dark,
        amoledTheme: true,
        accentColor: const Color(0xffaa0077),
      ),
    );
  });
  tearDown(() async {
    await Hive.close();
    await dir.delete(recursive: true);
  });

  test('download limits and cover prefetch are independent and persisted', () async {
    final initial = FinampSettingsHelper.finampSettings;
    expect(initial.prefetchCovers, isTrue);
    expect(initial.lowConcurrencyDownloads, isFalse);
    expect(transferLimit(initial), initial.maxConcurrentDownloads);
    FinampSetters.setLowConcurrencyDownloads(true);
    expect(transferLimit(FinampSettingsHelper.finampSettings), 1);
    FinampSetters.setLowDownloadLimit(2);
    FinampSetters.setPrefetchCovers(false);
    await Hive.close();
    await Hive.openBox<FinampSettings>(name);
    final settings = FinampSettingsHelper.finampSettings;
    expect(transferLimit(settings), 2);
    expect(settings.prefetchCovers, isFalse);
    expect(settings.einkMode, isFalse);
  });

  test('Hive reopens with E-Ink on and the original settings intact', () async {
    expect(FinampSettingsHelper.finampSettings.einkMode, isFalse);
    FinampSetters.setEinkMode(true);
    await Hive.close();
    await Hive.openBox<FinampSettings>(name);
    final settings = FinampSettingsHelper.finampSettings;
    expect(settings.einkMode, isTrue);
    expect(settings.amoledTheme, isTrue);
    expect(settings.accentColor, const Color(0xffaa0077));
    expect(settings.themeMode, ThemeMode.dark);
    expect(settings.useCoverAsBackground, isTrue);
  });

  testWidgets('toggle switches the effective theme and leaves artwork in color', (tester) async {
    // Keep file I/O out of the widget test's simulated clock.
    await tester.runAsync(() async {
      final settings = FinampSettingsHelper.finampSettings;
      await Hive.close();
      final box = await Hive.openBox<FinampSettings>(name, bytes: Uint8List(0));
      await box.put(name, settings);
    });
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await container.read(finampSettingsProvider.future);
    final art = Provider((ref) => const FinampImage(AssetImage('images/finamp.png')));
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: Consumer(
          builder: (context, ref, _) {
            final enabled = ref.watch(finampSettingsProvider.einkMode);
            return MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              themeAnimationDuration: Duration.zero,
              theme: enabled ? EinkPolicy.theme(null) : ThemeData.light(),
              themeMode: ref.watch(effectiveThemeModeProvider),
              darkTheme: ThemeData.dark(),
              home: EinkPolicy(
                enabled: enabled,
                child: Scaffold(
                  body: Column(
                    children: [
                      const EinkToggle(),
                      SizedBox.square(dimension: 64, child: AlbumImage(imageListenable: art)),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
    final toggle = find.byType(EinkToggle);
    ThemeData current() => Theme.of(tester.element(toggle));
    expect(current().brightness, Brightness.dark);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(current().colorScheme.surface, Colors.white);
    expect(current().colorScheme.onSurface, Colors.black);
    expect(current().colorScheme.primary.b, greaterThan(current().colorScheme.primary.r));
    expect(find.descendant(of: find.byType(AlbumImage), matching: find.byType(ColorFiltered)), findsNothing);
    expect(find.byType(Image), findsOneWidget);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(current().brightness, Brightness.dark);
  });
}
