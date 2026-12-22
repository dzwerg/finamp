import 'package:finamp/l10n/app_localizations.dart';
import 'package:finamp/services/eink_policy.dart';
import 'package:flutter/material.dart';

/// Leave the original indicator unmounted when motion is reduced. Muting its
/// ticker alone would leave an arbitrary frame with no useful status.
class FinampLoading extends StatelessWidget {
  const FinampLoading({super.key, this.indicator = const CircularProgressIndicator(), this.fullPage = false});

  final CircularProgressIndicator indicator;
  final bool fullPage;

  @override
  Widget build(BuildContext context) {
    if (!EinkPolicy.reduceMotion(context)) return indicator;
    final label = AppLocalizations.of(context)!.loading;
    final text = Text(label, textAlign: TextAlign.center, style: TextTheme.of(context).bodyMedium);
    // SliverFillRemaining measures its child before layout. A page has space
    // for the label, so it must not consult a LayoutBuilder for its size.
    if (fullPage) return Semantics(liveRegion: true, child: text);
    return Semantics(
      label: label,
      liveRegion: true,
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: indicator.constraints ?? const BoxConstraints(),
        child: LayoutBuilder(
          builder: (context, bounds) {
            if (bounds.maxWidth < 120 || bounds.maxHeight < 48) {
              return FittedBox(
                fit: BoxFit.scaleDown,
                child: Icon(Icons.hourglass_empty, color: indicator.color),
              );
            }
            return text;
          },
        ),
      ),
    );
  }
}

class FinampHero extends StatelessWidget {
  const FinampHero(this.hero, {super.key});
  final Hero hero;
  @override
  Widget build(BuildContext context) => HeroMode(enabled: !EinkPolicy.reduceMotion(context), child: hero);
}

/// Retain pull-to-refresh, including the framework's gesture handling.
class FinampRefresh extends StatefulWidget {
  const FinampRefresh({super.key, required this.child, required this.onRefresh});
  final Widget child;
  final RefreshCallback onRefresh;

  @override
  State<FinampRefresh> createState() => _FinampRefreshState();
}

class _FinampRefreshState extends State<FinampRefresh> {
  bool loading = false;

  Future<void> refresh() async {
    setState(() => loading = true);
    try {
      await widget.onRefresh();
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!EinkPolicy.reduceMotion(context)) return RefreshIndicator(onRefresh: widget.onRefresh, child: widget.child);
    return RefreshIndicator.noSpinner(
      onRefresh: refresh,
      child: Stack(
        children: [
          widget.child,
          if (loading)
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: IgnorePointer(child: Material(child: FinampLoading())),
            ),
        ],
      ),
    );
  }
}
