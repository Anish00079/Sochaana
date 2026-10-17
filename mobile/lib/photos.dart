import 'language.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

String photoAsset(String path) => 'assets/photos/${path.split('/').last}';

void showPhoto(BuildContext context, Map<String, dynamic> photo) {
  showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      insetPadding: const EdgeInsets.all(16),
      contentPadding: const EdgeInsets.all(18),
      content: SizedBox(
        width: 600,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                button: true,
                label: 'Zoom photo',
                child: InkWell(
                  onTap: () => showDialog<void>(
                    context: context,
                    builder: (context) => Dialog.fullscreen(
                      backgroundColor: const Color(0xFF101A16),
                      child: SafeArea(
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: InteractiveViewer(
                                minScale: 0.8,
                                maxScale: 6,
                                child: Center(
                                  child: Image.asset(
                                    photoAsset(photo['path']),
                                    fit: BoxFit.contain,
                                    semanticLabel: tr(
                                      context,
                                      photo['caption'],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              top: 12,
                              right: 12,
                              child: IconButton.filled(
                                tooltip: tr(context, 'Close zoom'),
                                onPressed: () => Navigator.pop(context),
                                icon: const Icon(Icons.close),
                              ),
                            ),
                            const Positioned(
                              left: 20,
                              right: 20,
                              bottom: 20,
                              child: IgnorePointer(
                                child: AppText(
                                  'Pinch or scroll to zoom · Drag to explore',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  child: Image.asset(
                    photoAsset(photo['path']),
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              const AppText(
                'Tap the image to zoom',
                style: TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 16),
              AppText(
                photo['caption'],
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              AppText('Image: ${photo['author']}'),
              const SizedBox(height: 8),
              AppText(
                photo['license'],
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              SelectableText(
                photo['licenseUrl'],
                style: const TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 12),
              SelectableText(
                photo['source'],
                style: const TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 12),
              AppText(photo['changes'], style: const TextStyle(fontSize: 12)),
              const SizedBox(height: 8),
              const AppText(
                'Captions identify photographs, historical artwork and geographic context. A painting or statue is a depiction, not a photograph of the historical person.',
                style: TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton.icon(
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: photo['source']));
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: AppText('Photo source link copied')),
              );
            }
          },
          icon: const Icon(Icons.copy, size: 16),
          label: const AppText('Copy source'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: const AppText('Close'),
        ),
      ],
    ),
  );
}

class HeritagePhoto extends StatelessWidget {
  const HeritagePhoto({
    super.key,
    required this.photos,
    required this.path,
    this.height = 170,
    this.showCaption = true,
    this.interactive = true,
  });
  final List<Map<String, dynamic>> photos;
  final String? path;
  final double height;
  final bool showCaption, interactive;

  @override
  Widget build(BuildContext context) {
    if (path == null) {
      return Container(
        height: height,
        width: double.infinity,
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: const Icon(Icons.account_balance_outlined, size: 48),
      );
    }
    final photo = photos.where((p) => p['path'] == path).firstOrNull;
    final VoidCallback? open = interactive && photo != null
        ? () => showPhoto(context, photo)
        : null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          container: true,
          excludeSemantics: true,
          label: open != null
              ? 'View photo: ${tr(context, photo!['caption'])}'
              : tr(context, photo?['caption'] ?? 'Nepal heritage photograph'),
          image: open == null,
          button: open != null,
          onTap: open,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              onTap: open,
              child: Image.asset(
                photoAsset(path!),
                width: double.infinity,
                height: height,
                cacheHeight: (height * MediaQuery.devicePixelRatioOf(context))
                    .ceil()
                    .clamp(1, 1200),
                fit: photo?['fit'] == 'contain' ? BoxFit.contain : BoxFit.cover,
                errorBuilder: (_, _, _) => SizedBox(
                  height: height,
                  child: const Center(child: Icon(Icons.photo_outlined)),
                ),
              ),
            ),
          ),
        ),
        if (showCaption && photo != null)
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 8),
            child: InkWell(
              onTap: () => showPhoto(context, photo),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    const Icon(
                      Icons.photo_camera_outlined,
                      size: 14,
                      color: Colors.black54,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: AppText(
                        '${tr(context, photo['caption'])} · ${photo['author']} · ${photo['license']}',
                        style: const TextStyle(
                          fontSize: 10,
                          color: Colors.black54,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.open_in_full,
                      size: 14,
                      color: Colors.black54,
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class PhotoCreditsPage extends StatelessWidget {
  const PhotoCreditsPage({super.key, required this.photos});
  final List<Map<String, dynamic>> photos;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppHeader(title: const AppText('Places & photo credits')),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView.builder(
          padding: const EdgeInsets.all(20),
          itemCount: photos.length + 1,
          itemBuilder: (context, index) {
            if (index == 0) {
              return const Padding(
                padding: EdgeInsets.only(bottom: 20),
                child: AppText(
                  'Explore real photographs, historical portraits, manuscripts and maps. Tap a picture to see its source and license. All pictures are available offline.',
                ),
              );
            }
            return Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: HeritagePhoto(
                photos: photos,
                path: photos[index - 1]['path'],
                height: 220,
              ),
            );
          },
        ),
      ),
    ),
  );
}
