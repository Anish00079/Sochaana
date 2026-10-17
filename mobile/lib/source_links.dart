import 'language.dart';

import 'package:flutter/material.dart';

/// Keep internal import references out of the game. Public reading links remain.
class ReadingSources extends StatelessWidget {
  const ReadingSources({super.key, required this.source});
  final dynamic source;
  @override
  Widget build(BuildContext context) {
    final links = RegExp(r'https?://[^\s|]+')
        .allMatches(source?.toString() ?? '')
        .map((m) => m.group(0)!)
        .toSet();
    if (links.isEmpty) return const SizedBox.shrink();
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: const AppText('Further reading', style: TextStyle(fontSize: 12)),
      children: [
        for (final link in links)
          SelectableText(link, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}
