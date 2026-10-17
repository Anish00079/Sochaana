import 'package:flutter/material.dart';

import 'design.dart';
import 'language.dart';
import 'online_availability.dart';
import 'photos.dart';

class QuestHero extends StatelessWidget {
  const QuestHero({super.key, required this.photos});
  final List<Map<String, dynamic>> photos;
  @override
  Widget build(BuildContext context) {
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: AppText(
            'Explore Nepal',
            style: TextStyle(
              fontSize: 28,
              height: 1.2,
              fontWeight: FontWeight.w600,
              color: AppPalette.ink,
            ),
          ),
        ),
        SizedBox(height: 8),
        AppText(
          'History, culture, geography and everyday life.',
          style: TextStyle(fontSize: 15, height: 1.5, color: AppPalette.muted),
        ),
      ],
    );
    final picture = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: AspectRatio(
            aspectRatio: 3,
            child: Image.asset(
              photoAsset('/media/photos/atlas-lo.jpg'),
              fit: BoxFit.cover,
              excludeFromSemantics: true,
            ),
          ),
        ),
        TextButton.icon(
          style: TextButton.styleFrom(
            padding: EdgeInsets.zero,
            alignment: Alignment.centerLeft,
            foregroundColor: AppPalette.muted,
          ),
          icon: const Icon(Icons.photo_camera_outlined, size: 14),
          label: const AppText(
            'Across the landscapes of Mustang',
            style: TextStyle(fontSize: 11),
          ),
          onPressed: () {
            final photo = photos
                .where((p) => p['path'] == '/media/photos/atlas-lo.jpg')
                .firstOrNull;
            if (photo != null) showPhoto(context, photo);
          },
        ),
      ],
    );
    return LayoutBuilder(
      builder: (context, box) => box.maxWidth >= 760
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(flex: 3, child: words),
                const SizedBox(width: 32),
                Expanded(flex: 5, child: picture),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [words, const SizedBox(height: 20), picture],
            ),
    );
  }
}

class PlayModes extends StatelessWidget {
  const PlayModes({
    super.key,
    required this.busy,
    required this.onQuiz,
    required this.onTimed,
    required this.onFriends,
  });
  final bool busy;
  final VoidCallback onQuiz, onTimed, onFriends;
  @override
  Widget build(BuildContext context) {
    final primary = _ModeRow(
      title: busy ? 'Getting ready…' : 'Start a 10-question quiz',
      detail: 'Mixed topics · 60% to pass',
      icon: Icons.arrow_forward,
      primary: true,
      busy: busy,
      onTap: busy ? null : onQuiz,
    );
    final secondary = Column(
      children: [
        _ModeRow(
          title: 'Timed challenge · 30 sec to 5 min',
          detail: 'Choose a topic and a time limit',
          icon: Icons.timer_outlined,
          onTap: busy ? null : onTimed,
        ),
        const Divider(height: 1),
        _ModeRow(
          title: 'Play with friends',
          detail: onlineFeaturesEnabled
              ? 'Create or join a room'
              : 'Coming soon',
          icon: Icons.people_outline,
          onTap: busy ? null : onFriends,
        ),
      ],
    );
    return LayoutBuilder(
      builder: (context, box) => box.maxWidth >= 760
          ? IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: primary),
                  const SizedBox(width: 28),
                  Expanded(child: secondary),
                ],
              ),
            )
          : Column(children: [primary, const SizedBox(height: 8), secondary]),
    );
  }
}

class _ModeRow extends StatelessWidget {
  const _ModeRow({
    required this.title,
    required this.detail,
    required this.icon,
    required this.onTap,
    this.primary = false,
    this.busy = false,
  });
  final String title, detail;
  final IconData icon;
  final VoidCallback? onTap;
  final bool primary, busy;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: onTap != null,
    label: tr(context, title),
    onTap: onTap,
    child: ExcludeSemantics(
      child: Material(
        color: primary ? AppPalette.ink : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: primary ? 18 : 4,
              vertical: primary ? 18 : 14,
            ),
            child: Row(
              children: [
                if (!primary) ...[
                  Icon(icon, size: 21, color: AppPalette.muted),
                  const SizedBox(width: 14),
                ],
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        title,
                        style: TextStyle(
                          fontSize: primary ? 17 : 14,
                          fontWeight: FontWeight.w600,
                          color: primary ? Colors.white : AppPalette.ink,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 5),
                      AppText(
                        detail,
                        style: TextStyle(
                          fontSize: 12,
                          color: primary
                              ? const Color(0xFFCEDADB)
                              : AppPalette.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                if (busy)
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                else
                  Icon(
                    primary ? Icons.arrow_forward : Icons.chevron_right,
                    size: 20,
                    color: primary ? Colors.white : AppPalette.muted,
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class HistoryAtlasEntry extends StatelessWidget {
  const HistoryAtlasEntry({super.key, required this.onOpen});
  final VoidCallback onOpen;
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onOpen,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Image.asset(
                photoAsset('/media/photos/atlas-panauti.jpg'),
                width: 64,
                height: 72,
                fit: BoxFit.cover,
                excludeFromSemantics: true,
              ),
            ),
            const SizedBox(width: 16),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    'History Atlas',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                  ),
                  SizedBox(height: 5),
                  AppText(
                    'Eras, timelines & 64 new discoveries',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppPalette.muted,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.arrow_forward, size: 18),
          ],
        ),
      ),
    ),
  );
}
