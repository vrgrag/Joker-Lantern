import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/lantern_theme.dart';

/// The bundled documents. Each is a file inside the app, not a URL.
enum LegalDocument {
  privacy('privacy', 'Privacy Policy', 'privacy.html'),
  terms('terms', 'Terms of Use', 'terms.html'),
  support('support', 'Support', 'support.html');

  const LegalDocument(this.slug, this.title, this.file);

  final String slug;
  final String title;
  final String file;

  String get assetPath => 'assets/legal/$file';

  static LegalDocument? bySlug(String? slug) {
    for (final doc in values) {
      if (doc.slug == slug) return doc;
    }
    return null;
  }
}

/// Shows a document that ships inside the app.
///
/// A WebView is used because these are long formatted documents that legal
/// review expects to be able to read as written, but it loads from the asset
/// bundle: there is no network involved, navigation away is blocked, and the
/// page renders in airplane mode exactly as it does online.
class LegalScreen extends StatefulWidget {
  const LegalScreen({super.key, required this.document});

  final LegalDocument document;

  static String pathFor(LegalDocument document) => '/legal/${document.slug}';

  @override
  State<LegalScreen> createState() => _LegalScreenState();
}

class _LegalScreenState extends State<LegalScreen> {
  late final WebViewController _controller;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.disabled)
      ..setBackgroundColor(const Color(0xFF150A1E))
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            if (mounted) setState(() => _loading = false);
          },
          // The documents contain no links, so any navigation request is
          // something unexpected and is refused rather than followed.
          onNavigationRequest: (request) => request.url.startsWith('file:')
              ? NavigationDecision.navigate
              : NavigationDecision.prevent,
        ),
      )
      ..loadFlutterAsset(widget.document.assetPath);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;

    return Scaffold(
      backgroundColor: t.canvas,
      appBar: AppBar(
        backgroundColor: t.canvas,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: 'Back',
        ),
        title: Text(widget.document.title, style: context.texts.titleSmall),
      ),
      body: SafeArea(
        top: false,
        child: Stack(
          children: [
            WebViewWidget(controller: _controller),
            if (_loading)
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: t.accent, strokeWidth: 2),
                    Gap.vLg,
                    Text(
                      'Opening the document',
                      style: context.texts.bodySmall!.copyWith(
                        color: t.textSecondary,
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
