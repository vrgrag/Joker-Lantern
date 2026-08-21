import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/audio/sound_service.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/lantern_theme.dart';
import '../../../core/widgets/gilded_panel.dart';
import '../../../core/widgets/stage_background.dart';
import '../application/catalog_providers.dart';
import '../domain/festival.dart';

/// A pocket for the phrases you actually need in the crowd.
///
/// One phrase per page, big enough to read at arm's length, and a tap on the
/// native text copies it to the clipboard so the phone can be handed to a
/// stall keeper who reads their script rather than yours.
///
/// The screen is deliberately spare: no article, no history, no etiquette —
/// those live one screen away on the festival page. Everything on this screen
/// is what a phrasebook page would show and nothing more.
class PhrasesScreen extends ConsumerStatefulWidget {
  const PhrasesScreen({super.key, required this.festivalId});

  final String festivalId;

  static String pathFor(String id) => '/catalog/festival/$id/phrases';

  @override
  ConsumerState<PhrasesScreen> createState() => _PhrasesScreenState();
}

class _PhrasesScreenState extends ConsumerState<PhrasesScreen> {
  final _controller = PageController();
  int _index = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _copy(Phrase phrase) async {
    await Clipboard.setData(ClipboardData(text: phrase.text));
    if (!mounted) return;
    ref.read(soundServiceProvider).click();
    HapticFeedback.selectionClick();
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text('Copied "${phrase.text}"'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;
    final festival = ref.watch(festivalByIdProvider(widget.festivalId));

    if (festival == null || festival.phrases.isEmpty) {
      return _MissingPhrases(festivalId: widget.festivalId);
    }

    final phrases = festival.phrases;

    return Scaffold(
      backgroundColor: t.canvas,
      body: StageBackground(
        lightSource: const Alignment(0, -0.7),
        child: SafeArea(
          child: Column(
            children: [
              _Header(
                festival: festival,
                position: _index + 1,
                total: phrases.length,
              ),
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: phrases.length,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemBuilder: (context, i) => _PhraseCard(
                    phrase: phrases[i],
                    language: festival.language,
                    onCopy: () => _copy(phrases[i]),
                  ),
                ),
              ),
              _Footer(
                phrases: phrases,
                index: _index,
                onJump: (i) {
                  _controller.animateToPage(
                    i,
                    duration: Motion.normal,
                    curve: Motion.emphasized,
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.festival,
    required this.position,
    required this.total,
  });

  final Festival festival;
  final int position;
  final int total;

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;

    return Padding(
      padding: Insets.page.copyWith(top: Gap.sm, bottom: Gap.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          IconButton(
            onPressed: () => context.pop(),
            icon: const Icon(Icons.arrow_back_rounded),
            tooltip: 'Back',
            style: IconButton.styleFrom(foregroundColor: t.textSecondary),
          ),
          Gap.hSm,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  festival.language.toUpperCase(),
                  style: context.texts.labelSmall!.eyebrow.copyWith(
                    color: t.accent,
                  ),
                ),
                Gap.vXs,
                Text(
                  festival.name,
                  style: context.texts.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Gap.hSm,
          Text(
            '$position / $total',
            style: context.texts.labelMedium!.tabular.copyWith(
              color: t.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _PhraseCard extends StatelessWidget {
  const _PhraseCard({
    required this.phrase,
    required this.language,
    required this.onCopy,
  });

  final Phrase phrase;
  final String language;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;

    return Padding(
      padding: Insets.page.copyWith(top: Gap.lg, bottom: Gap.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'YOU MEAN',
            style: context.texts.labelSmall!.eyebrow.copyWith(
              color: t.textFaint,
            ),
          ),
          Gap.vSm,
          Text(
            phrase.meaning,
            style: context.texts.headlineSmall!.copyWith(
              color: t.textPrimary,
            ),
          ),
          Gap.vXl,
          Expanded(
            child: GildedPanel(
              onTap: onCopy,
              padding: Insets.panelWide.add(
                const EdgeInsets.symmetric(vertical: Gap.lg),
              ),
              glow: 0.5,
              semanticLabel:
                  '${phrase.text}, said ${phrase.pronunciation}. '
                  'Tap to copy.',
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'SAY IT · $language',
                    style: context.texts.labelSmall!.eyebrow.copyWith(
                      color: t.accent,
                    ),
                  ),
                  Gap.vLg,
                  Text(
                    phrase.text,
                    style: context.texts.displaySmall!.copyWith(
                      color: t.textPrimary,
                      height: 1.15,
                    ),
                  ),
                  Gap.vLg,
                  Text(
                    phrase.pronunciation,
                    style: context.texts.titleMedium!.copyWith(
                      color: t.accent,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      Icon(
                        Icons.content_copy_rounded,
                        size: 16,
                        color: t.textFaint,
                      ),
                      Gap.hSm,
                      Text(
                        'Tap the card to copy',
                        style: context.texts.bodySmall!.copyWith(
                          color: t.textFaint,
                        ),
                      ),
                    ],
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

class _Footer extends StatelessWidget {
  const _Footer({
    required this.phrases,
    required this.index,
    required this.onJump,
  });

  final List<Phrase> phrases;
  final int index;
  final ValueChanged<int> onJump;

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;

    return Padding(
      padding: EdgeInsets.fromLTRB(Gap.xl, Gap.sm, Gap.xl, Gap.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < phrases.length; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: GestureDetector(
                    onTap: () => onJump(i),
                    behavior: HitTestBehavior.opaque,
                    child: AnimatedContainer(
                      duration: Motion.quick,
                      curve: Motion.emphasized,
                      width: i == index ? 22 : 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: i == index ? t.accent : t.outline,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          Gap.vSm,
          Text(
            'Swipe to move on',
            style: context.texts.bodySmall!.copyWith(color: t.textFaint),
          ),
        ],
      ),
    );
  }
}

class _MissingPhrases extends StatelessWidget {
  const _MissingPhrases({required this.festivalId});

  final String festivalId;

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;
    return Scaffold(
      backgroundColor: t.canvas,
      body: StageBackground(
        child: SafeArea(
          child: Padding(
            padding: Insets.page,
            child: Center(
              child: GildedPanel(
                padding: Insets.panelWide,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'No phrases for this festival',
                      style: context.texts.titleMedium,
                    ),
                    Gap.vSm,
                    Text(
                      'The catalogue entry "$festivalId" does not ship '
                      'phrases, or the festival is not in this version.',
                      style: context.texts.bodySmall,
                    ),
                    Gap.vLg,
                    Align(
                      alignment: Alignment.centerRight,
                      child: FilledButton(
                        onPressed: () => context.pop(),
                        child: const Text('Back'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
