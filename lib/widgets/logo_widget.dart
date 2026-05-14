import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:async';

/// LogoWidget: selects the best available logo asset from a prioritized
/// list and renders it responsively. Useful for splash/login/etc.
class LogoWidget extends StatefulWidget {
  final double size;
  final double? width;
  final double? height;
  final bool circle;
  final BorderRadius? borderRadius;
  final Color? backgroundColor;
  final EdgeInsetsGeometry padding;
  final List<String>? assetPriority;
  final BoxFit fit;

  /// Zoom factor applied to the rendered image. Values > 1.0 will scale the
  /// image up and let the container clip the edges (useful to remove whitespace
  /// margins inside logo assets).
  final double zoom;

  const LogoWidget({
    super.key,
    this.size = 100,
    this.width,
    this.height,
    this.circle = true,
    this.borderRadius,
    this.backgroundColor,
    this.padding = const EdgeInsets.all(8.0),
    this.assetPriority,
    this.fit = BoxFit.contain,
    this.zoom = 1.0,
  });

  @override
  State<LogoWidget> createState() => _LogoWidgetState();
}

class _LogoWidgetState extends State<LogoWidget> {
  late Future<String> _assetFuture;

  @override
  void initState() {
    super.initState();
    _assetFuture = _findFirstAvailableAsset();
  }

  Future<String> _findFirstAvailableAsset() async {
    final candidates =
        widget.assetPriority ??
        [
          'assets/images/Gemini_Generated_Image_pck2o7pck2o7pck2-removebg-preview.png',
          'assets/images/Gemini_Generated_Image_iphfl4iphfl4iphf.png',
          'assets/images/cocuscrub_LOGO.png',
        ];

    for (final path in candidates) {
      try {
        await rootBundle.load(path);
        return path;
      } catch (_) {
        // try next
      }
    }

    // Fallback to the last candidate (may still throw when used, but this
    // ensures a non-null string is returned).
    return candidates.last;
  }

  @override
  Widget build(BuildContext context) {
    final width = widget.width ?? widget.size;
    final height = widget.height ?? widget.size;

    return FutureBuilder<String>(
      future: _assetFuture,
      builder: (context, snapshot) {
        final asset = snapshot.data;
        Widget imageChild;

        if (asset == null && snapshot.connectionState != ConnectionState.done) {
          imageChild = const Center(
            child: SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        } else {
          // Use Transform.scale to zoom without breaking layout constraints.
          // This allows us to crop whitespace from logos without layout errors.
          final imageAsset = asset ?? 'assets/images/cocuscrub_LOGO.png';
          imageChild = Center(
            child: Transform.scale(
              scale: widget.zoom,
              child: Image.asset(
                imageAsset,
                fit: widget.fit,
                errorBuilder: (ctx, err, stack) =>
                    const Center(child: Icon(Icons.image_not_supported)),
              ),
            ),
          );
        }

        final borderRadius = widget.circle
            ? BorderRadius.circular(width / 2)
            : (widget.borderRadius ?? BorderRadius.circular(16));

        final container = Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: widget.backgroundColor ?? Colors.white,
            shape: widget.circle ? BoxShape.circle : BoxShape.rectangle,
            borderRadius: widget.circle
                ? null
                : (widget.borderRadius ?? BorderRadius.circular(16)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.12),
                blurRadius: 10,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Padding(
            padding: widget.padding,
            child: ClipRRect(
              borderRadius: borderRadius,
              child: SizedBox(
                width: double.infinity,
                height: double.infinity,
                child: imageChild,
              ),
            ),
          ),
        );

        if (widget.circle) {
          // Wrap in ClipOval to guarantee circular clipping on different platforms
          return ClipOval(child: container);
        }

        return container;
      },
    );
  }
}
