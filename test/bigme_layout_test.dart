import 'package:finamp/components/Buttons/simple_button.dart';
import 'package:finamp/components/DownloadsScreen/downloaded_items_list.dart';
import 'package:finamp/components/MusicScreen/first_page_progress_indicator.dart';
import 'package:finamp/l10n/app_localizations.dart';
import 'package:finamp/services/eink_policy.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';

Widget phone(bool eink, Widget child, {double scale = 1}) => MaterialApp(
  locale: const Locale('de'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  theme: eink ? EinkPolicy.theme(null) : ThemeData.light(),
  home: EinkPolicy(
    enabled: eink,
    child: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
        child: Scaffold(body: child),
      ),
    ),
  ),
);

Widget artists({required bool grid, required bool loading}) {
  const page = ['Künstlerin'];
  final state = loading
      ? PagingState<int, String>(isLoading: true)
      : PagingState<int, String>(pages: const [page], keys: const [0], hasNextPage: false);
  final delegate = PagedChildBuilderDelegate<String>(
    firstPageProgressIndicatorBuilder: (_) => const FirstPageProgressIndicator(),
    itemBuilder: (_, artist, _) => Text(artist),
  );
  if (grid) {
    return PagedGridView<int, String>(
      state: state,
      fetchNextPage: () {},
      builderDelegate: delegate,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2),
    );
  }
  return PagedListView<int, String>(state: state, fetchNextPage: () {}, builderDelegate: delegate);
}

void main() {
  for (final eink in [true, false]) {
    for (final grid in [true, false]) {
      testWidgets('German artist page loads at 320 dp, grid=$grid, E-Ink=$eink', (tester) async {
        await tester.binding.setSurfaceSize(const Size(320, 640));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(phone(eink, artists(grid: grid, loading: true)));
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(find.byType(FirstPageProgressIndicator), findsOneWidget);
        if (eink) {
          expect(find.text('Lade…'), findsOneWidget);
        } else {
          expect(find.byType(CircularProgressIndicator), findsOneWidget);
        }

        await tester.pumpWidget(phone(eink, artists(grid: grid, loading: false)));
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(find.byType(FirstPageProgressIndicator), findsNothing);
        expect(find.text('Künstlerin').hitTestable(), findsOneWidget);
      });
    }

    for (final scale in [1.0, 1.5]) {
      final width = scale == 1 ? 320.0 : 360.0;
      testWidgets('German download action at $width dp, scale=$scale, E-Ink=$eink', (tester) async {
        await tester.binding.setSurfaceSize(Size(width, 640));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        var taps = 0;
        final downloads = Builder(
          builder: (context) {
            final strings = AppLocalizations.of(context)!;
            return CustomScrollView(
              slivers: [
                DownloadedItemsTitle(
                  title: strings.specialDownloads,
                  action: SimpleButton(
                    text: strings.addSpecialDownloads,
                    icon: TablerIcons.plus,
                    onPressed: () => taps++,
                  ),
                ),
              ],
            );
          },
        );
        await tester.pumpWidget(phone(eink, downloads, scale: scale));
        await tester.pump();
        expect(tester.takeException(), isNull);
        final label = find.text('Speziellen Download hinzufügen');
        final button = tester.getRect(find.byType(SimpleButton));
        expect(button.left, greaterThanOrEqualTo(16));
        expect(button.right, lessThanOrEqualTo(width - 16));
        expect(button.top, greaterThanOrEqualTo(tester.getBottomLeft(find.text('Spezielle Downloads')).dy));
        await tester.tap(label);
        await tester.pump();
        expect(taps, 1);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
