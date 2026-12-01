import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_theme.dart';
import '../../../core/state/providers.dart';

/// The shopfront photo filed with a visit, fetched from the server.
///
/// The file is on a private disk, so the URL on the visit is a
/// token-authenticated endpoint and not a public link: the bearer goes up
/// with the image request, exactly as it does on every other call. That is
/// why this is a widget and not a bare [Image.network] at the call site —
/// forgetting the header would give a silent 401 and a broken picture.
///
/// Note the one platform caveat: a browser's `<img>` ignores request headers,
/// so on a web build the photo will not load. The app ships to Android; the
/// web build exists only to verify compilation.
class VisitPhotoView extends ConsumerWidget {
  const VisitPhotoView({
    required this.url,
    this.height = 240,
    this.fit = BoxFit.cover,
    super.key,
  });

  final String url;
  final double? height;
  final BoxFit fit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final token = ref.watch(tokenStoreProvider).token;

    return Image.network(
      url,
      height: height,
      width: double.infinity,
      fit: fit,
      headers: {
        if ((token ?? '').isNotEmpty) 'Authorization': 'Bearer $token',
      },
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;

        return _Placeholder(
          height: height,
          // Determinate while the server says how big the file is; a bare
          // spinner otherwise, rather than a bar that never fills.
          child: CircularProgressIndicator(
            strokeWidth: 2,
            value: progress.expectedTotalBytes == null
                ? null
                : progress.cumulativeBytesLoaded /
                      progress.expectedTotalBytes!,
          ),
        );
      },
      // A photo that will not load is said plainly. It is evidence the
      // office may be asking about, so a blank box would be the wrong
      // answer — the rep should be able to report what they are seeing.
      errorBuilder: (context, error, stack) => _Placeholder(
        height: height,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(
              Icons.broken_image_outlined,
              color: AppTheme.textSecondary,
              size: 28,
            ),
            SizedBox(height: 6),
            Text(
              'Could not load the photo.',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

/// The grey box the photo loads into, so the card does not jump in height
/// when the bytes arrive.
class _Placeholder extends StatelessWidget {
  const _Placeholder({required this.child, this.height});

  final Widget child;
  final double? height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: double.infinity,
      alignment: Alignment.center,
      color: AppTheme.primaryLight,
      child: child,
    );
  }
}

/// The photo on its own, pinch-zoomable — what a tap on the card opens.
///
/// Full-bleed on black, because at this point the picture is the whole
/// subject and the brand wash would only compete with it.
class VisitPhotoScreen extends StatelessWidget {
  const VisitPhotoScreen({required this.url, this.takenAtLabel, super.key});

  final String url;

  /// When the shutter went, printed under the app bar title — the one fact
  /// that tells a photo apart from any other photo of the same shopfront.
  final String? takenAtLabel;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Shopfront photo', style: TextStyle(fontSize: 16)),
            if (takenAtLabel != null)
              Text(
                takenAtLabel!,
                style: const TextStyle(fontSize: 11.5, color: Colors.white70),
              ),
          ],
        ),
      ),
      body: Center(
        child: InteractiveViewer(
          minScale: 1,
          maxScale: 5,
          child: VisitPhotoView(url: url, height: null, fit: BoxFit.contain),
        ),
      ),
    );
  }
}
