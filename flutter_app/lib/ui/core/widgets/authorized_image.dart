import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../../data/repositories/analysis_repository.dart';

class AuthorizedImage extends StatefulWidget {
  const AuthorizedImage({
    super.key,
    required this.analysisId,
    required this.analysisRepository,
    this.variant = 'thumb',
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.borderRadius,
  });

  final String analysisId;
  final AnalysisRepository analysisRepository;
  final String variant; // 'thumb' | 'full'
  final BoxFit fit;
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;

  @override
  State<AuthorizedImage> createState() => _AuthorizedImageState();
}

class _AuthorizedImageState extends State<AuthorizedImage> {
  late Future<Uint8List> _bytesFuture;

  @override
  void initState() {
    super.initState();
    _bytesFuture = widget.analysisRepository.getImageBytes(
      widget.analysisId,
      variant: widget.variant,
    );
  }

  @override
  void didUpdateWidget(covariant AuthorizedImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.analysisId != widget.analysisId ||
        oldWidget.variant != widget.variant) {
      _bytesFuture = widget.analysisRepository.getImageBytes(
        widget.analysisId,
        variant: widget.variant,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final content = FutureBuilder<Uint8List>(
      future: _bytesFuture,
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          return Image.memory(
            snapshot.data!,
            width: widget.width,
            height: widget.height,
            fit: widget.fit,
            gaplessPlayback: true,
          );
        }
        if (snapshot.hasError) {
          return Container(
            width: widget.width,
            height: widget.height,
            color: scheme.surfaceContainerHighest,
            alignment: Alignment.center,
            child: Icon(
              Icons.broken_image_outlined,
              color: scheme.onSurfaceVariant,
            ),
          );
        }
        return Container(
          width: widget.width,
          height: widget.height,
          color: scheme.surfaceContainerHighest,
          alignment: Alignment.center,
          child: const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        );
      },
    );

    if (widget.borderRadius != null) {
      return ClipRRect(borderRadius: widget.borderRadius!, child: content);
    }
    return content;
  }
}
