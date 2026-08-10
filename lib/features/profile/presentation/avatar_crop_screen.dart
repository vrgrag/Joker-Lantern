import 'dart:typed_data';

import 'package:crop_your_image/crop_your_image.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/lantern_theme.dart';

/// Lets the user choose which part of their photo becomes the avatar.
///
/// Pushed as a plain route rather than through the router because it is a
/// modal step in a single flow and returns a value to its caller.
class AvatarCropScreen extends StatefulWidget {
  const AvatarCropScreen({super.key, required this.image});

  final Uint8List image;

  @override
  State<AvatarCropScreen> createState() => _AvatarCropScreenState();
}

class _AvatarCropScreenState extends State<AvatarCropScreen> {
  final _controller = CropController();
  bool _cropping = false;

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;

    return Scaffold(
      backgroundColor: t.canvas,
      appBar: AppBar(
        backgroundColor: t.canvas,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.close_rounded),
          tooltip: 'Cancel',
        ),
        title: Text('Position your picture', style: context.texts.titleSmall),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Crop(
                image: widget.image,
                controller: _controller,
                aspectRatio: 1,
                withCircleUi: true,
                baseColor: t.canvas,
                maskColor: t.canvas.withValues(alpha: 0.72),
                onCropped: (result) {
                  if (!mounted) return;
                  switch (result) {
                    case CropSuccess(:final croppedImage):
                      Navigator.of(context).pop(croppedImage);
                    case CropFailure():
                      setState(() => _cropping = false);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'That image could not be cropped. Try another one.',
                          ),
                        ),
                      );
                  }
                },
              ),
            ),
            Padding(
              padding: Insets.page.copyWith(top: Gap.lg, bottom: Gap.xl),
              child: Column(
                children: [
                  Text(
                    'Drag to move, pinch to zoom.',
                    style: context.texts.bodySmall!.copyWith(
                      color: t.textSecondary,
                    ),
                  ),
                  Gap.vLg,
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _cropping
                          ? null
                          : () {
                              setState(() => _cropping = true);
                              _controller.crop();
                            },
                      child: Text(_cropping ? 'Cropping…' : 'Use this'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
