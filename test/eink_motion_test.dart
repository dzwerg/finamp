import 'package:finamp/components/display_motion.dart';
import 'package:finamp/l10n/app_localizations.dart';
import 'package:finamp/main.dart' show NoTransitionPageTransitionsBuilder;
import 'package:finamp/services/eink_policy.dart';
import 'package:finamp/services/scrolling_text_helper.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:marquee/marquee.dart';

void main() {
  Widget app({bool eink = false, bool system = false}) => MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: EinkPolicy(
      enabled: eink,
      child: MediaQuery(
        data: MediaQueryData(disableAnimations: system),
        child: const Scaffold(
          body: Column(
            children: [
              FinampLoading(),
              SizedBox.square(dimension: 20, child: FinampLoading()),
              ScrollingTextHelper(id: ValueKey('title'), text: 'Long track title'),
              FinampHero(Hero(tag: 'cover', child: Icon(Icons.album))),
            ],
          ),
        ),
      ),
    ),
  );

  for (final eink in [true, false]) {
    testWidgets('static loading, title and cover with E-Ink=$eink and system reduction=${!eink}', (tester) async {
      await tester.pumpWidget(app(eink: eink, system: !eink));
      await tester.pump(const Duration(seconds: 30));
      expect(find.text('Loading…'), findsOneWidget);
      expect(find.byIcon(Icons.hourglass_empty), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(Marquee), findsNothing);
      expect(find.text('Long track title'), findsOneWidget);
      expect(tester.widget<HeroMode>(find.byType(HeroMode)).enabled, isFalse);
      expect(tester.binding.transientCallbackCount, 0);
      expect(EinkPolicy.sheetAnimation(tester.element(find.byType(FinampHero)))?.duration, Duration.zero);
    });
  }
  testWidgets('normal mode retains the spinner and marquee', (tester) async {
    await tester.pumpWidget(app());
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(CircularProgressIndicator), findsNWidgets(2));
    expect(find.byType(Marquee), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 2));
  });
  test('instant transitions have zero duration both ways', () {
    const builder = NoTransitionPageTransitionsBuilder();
    expect(builder.transitionDuration, Duration.zero);
    expect(builder.reverseTransitionDuration, Duration.zero);
  });
}
