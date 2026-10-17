import 'package:flutter/material.dart';

import 'design.dart';
import 'history_categories.dart';
import 'language.dart';
import 'photos.dart';

/// A dedicated entry point using only the World History question collection.
class WorldHistoryHub extends StatelessWidget {
  const WorldHistoryHub({
    super.key,
    required this.questions,
    required this.topics,
    required this.photos,
    required this.busy,
    required this.onPlay,
    required this.onPractice,
    required this.onTimeline,
    required this.onMaps,
    this.onCuriosity,
    this.sponsored,
  });

  final List<Map<String, dynamic>> questions, topics, photos;
  final bool busy;
  final VoidCallback onPlay, onTimeline, onMaps;
  final VoidCallback? onCuriosity;
  final Widget? sponsored;
  final ValueChanged<List<Map<String, dynamic>>> onPractice;

  static const topicIcons = <String, IconData>{
    'ancient-history': Icons.account_balance_outlined,
    'medieval-history': Icons.castle_outlined,
    'kings-empires': Icons.castle_outlined,
    'historical-places': Icons.map_outlined,
    'important-events': Icons.flag_outlined,
    'historical-personalities': Icons.person_outline,
    'inventions-discoveries': Icons.lightbulb_outline,
    'wars-battles': Icons.shield_outlined,
    'art-culture': Icons.palette_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final world = questions
        .where((q) => q['category'] == 'world-history')
        .toList();
    final photo = photos.where((p) => p['id'] == 'world-apollo').firstOrNull;
    return HistoryDateScope(
      adOnly: true,
      child: ListView(
        key: const PageStorageKey('world-history'),
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AppText(
                    'Explore our world',
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  const AppText(
                    'Discover history, explore big ideas and build your knowledge.',
                  ),
                  const SizedBox(height: 18),
                  if (onCuriosity != null) ...[
                    Card(
                      child: ListTile(
                        leading: const Icon(
                          Icons.lightbulb_outline,
                          color: AppPalette.primary,
                        ),
                        title: const AppText('Questions about our world'),
                        subtitle: const AppText(
                          '505 reflections · 25 topics · 75 quiz questions',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: busy ? null : onCuriosity,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (photo != null) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Material(
                        color: const Color(0xFF10151E),
                        child: InkWell(
                          onTap: () => showPhoto(context, photo),
                          child: Image.asset(
                            photoAsset(photo['path']),
                            height: 130,
                            width: double.infinity,
                            fit: BoxFit.contain,
                            semanticLabel: photo['caption'],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: busy || world.isEmpty ? null : onPlay,
                      icon: const Icon(Icons.public),
                      label: const AppText('Play World History'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  const AppText(
                    'World History uses AD dates only.',
                    style: TextStyle(color: AppPalette.muted),
                  ),
                  ?sponsored,
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: onTimeline,
                        icon: const Icon(Icons.timeline),
                        label: const AppText('Interactive timeline'),
                      ),
                      OutlinedButton.icon(
                        onPressed: onMaps,
                        icon: const Icon(Icons.map_outlined),
                        label: const AppText('Historical maps'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  const AppText(
                    'Explore by topic',
                    style: TextStyle(fontSize: 21, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 12),
                  for (final topic in topics.where(
                    (t) =>
                        t['id'] != 'world-history' &&
                        t['id'] != 'nepal-history',
                  ))
                    if (historySelection(topic, world, const []).isNotEmpty)
                      Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: Icon(
                            topicIcons[topic['id']] ?? Icons.history,
                            color: AppPalette.primary,
                          ),
                          title: AppText(topic['name']),
                          trailing: const Icon(Icons.chevron_right),
                          enabled: !busy,
                          onTap: busy
                              ? null
                              : () => onPractice(
                                  historySelection(topic, world, const []),
                                ),
                        ),
                      ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
