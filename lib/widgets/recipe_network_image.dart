import 'package:material_ui/material_ui.dart';

/// Displays a network image with smooth fade-in, loading indicator, and
/// graceful fallback placeholder when offline or if the URL fails.
class RecipeNetworkImage extends StatelessWidget {
  const RecipeNetworkImage({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.fallbackIconSize = 36,
  });

  final String imageUrl;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;
  final double fallbackIconSize;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    Widget content;
    if (imageUrl.trim().isEmpty) {
      content = _buildFallback(colorScheme);
    } else {
      content = Image.network(
        imageUrl,
        width: width,
        height: height,
        fit: fit,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) {
            return child;
          }
          final expectedBytes = loadingProgress.expectedTotalBytes;
          final progress = expectedBytes != null && expectedBytes > 0
              ? loadingProgress.cumulativeBytesLoaded / expectedBytes
              : null;

          return Container(
            width: width,
            height: height,
            color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
            alignment: Alignment.center,
            child: SizedBox(
              width: 26,
              height: 26,
              child: CircularProgressIndicator(
                value: progress,
                strokeWidth: 2.5,
                color: colorScheme.primary,
              ),
            ),
          );
        },
        errorBuilder: (context, error, stackTrace) {
          return _buildFallback(colorScheme);
        },
      );
    }

    if (borderRadius != null) {
      return ClipRRect(
        borderRadius: borderRadius!,
        child: content,
      );
    }

    return content;
  }

  Widget _buildFallback(ColorScheme colorScheme) {
    return Container(
      width: width,
      height: height,
      color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
      alignment: Alignment.center,
      child: Icon(
        Icons.restaurant_rounded,
        size: fallbackIconSize,
        color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
      ),
    );
  }
}
