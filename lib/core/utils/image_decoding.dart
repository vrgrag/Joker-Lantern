import 'dart:async';

import 'package:flutter/widgets.dart';

/// Decodes an image into the image cache without needing a [BuildContext].
///
/// `precacheImage` requires a context, which ties warm-up to the widget tree
/// and makes it untestable outside it. Resolving the provider directly does
/// the same work and can run from a controller.
Future<void> decodeImage(ImageProvider provider) {
  final completer = Completer<void>();
  final stream = provider.resolve(ImageConfiguration.empty);

  late final ImageStreamListener listener;
  listener = ImageStreamListener(
    (info, _) {
      if (!completer.isCompleted) completer.complete();
      stream.removeListener(listener);
    },
    onError: (error, stack) {
      if (!completer.isCompleted) completer.completeError(error, stack);
      stream.removeListener(listener);
    },
  );

  stream.addListener(listener);
  return completer.future;
}
