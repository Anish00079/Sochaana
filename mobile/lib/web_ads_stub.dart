import 'package:flutter/widgets.dart';

class WebAdPanel extends StatelessWidget {
  const WebAdPanel({super.key, required this.active, this.placement = 'home'});
  final bool active;
  final String placement;

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
