import 'package:flutter/material.dart';

import 'language.dart';

class HomeNavigationScope extends InheritedWidget {
  const HomeNavigationScope({
    super.key,
    required this.onHome,
    required super.child,
  });
  final VoidCallback onHome;

  static VoidCallback? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<HomeNavigationScope>()?.onHome;

  @override
  bool updateShouldNotify(HomeNavigationScope oldWidget) =>
      onHome != oldWidget.onHome;
}

/// Keep the supplied brand's spelling and colours in both interface languages.
class AppBrand extends StatelessWidget {
  const AppBrand({super.key, this.large = false, this.onHome});
  final bool large;
  final VoidCallback? onHome;
  @override
  Widget build(BuildContext context) {
    final home = onHome ?? HomeNavigationScope.of(context);
    void goHome() {
      home?.call();
      Navigator.of(context).popUntil((route) => route.isFirst);
    }

    final brand = Semantics(
      label: home == null
          ? 'SochaaNaa!'
          : '${tr(context, 'Go to Home')} SochaaNaa!',
      button: home != null,
      onTap: home == null ? null : goHome,
      excludeSemantics: true,
      child: large
          ? Column(
              children: [
                Image.asset(
                  'assets/logo.png',
                  width: 100,
                  height: 100,
                  cacheWidth: (100 * MediaQuery.devicePixelRatioOf(context))
                      .ceil(),
                  filterQuality: FilterQuality.medium,
                ),
                const SizedBox(height: 12),
                Image.asset(
                  'assets/wordmark.png',
                  filterQuality: FilterQuality.medium,
                  width: 280,
                  fit: BoxFit.contain,
                ),
                const Text(
                  'सोच न!',
                  style: TextStyle(
                    fontSize: 22,
                    color: Color(0xFFEB444E),
                    fontFamily: 'NotoSansDevanagari',
                  ),
                ),
              ],
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(
                  'assets/logo.png',
                  width: 38,
                  height: 38,
                  cacheWidth: (38 * MediaQuery.devicePixelRatioOf(context))
                      .ceil(),
                  filterQuality: FilterQuality.medium,
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 195),
                    child: Image.asset(
                      'assets/wordmark.png',
                      filterQuality: FilterQuality.medium,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ],
            ),
    );
    if (home == null) return brand;
    return Tooltip(
      message: tr(context, 'Go to Home'),
      excludeFromSemantics: true,
      child: InkWell(
        excludeFromSemantics: true,
        borderRadius: BorderRadius.circular(8),
        onTap: goHome,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: brand,
        ),
      ),
    );
  }
}
