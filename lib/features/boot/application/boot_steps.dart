import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_assets.dart';
import '../../../core/audio/sound_service.dart';
import '../../../core/database/app_database.dart';
import '../../../core/utils/image_decoding.dart';
import '../../../wickhouse/cloak/lamp_models.dart';
import '../../../wickhouse/lamp_gate.dart';
import '../../../wickhouse/lamp_providers.dart';
import '../../catalog/application/catalog_providers.dart';
import '../../settings/application/settings_providers.dart';
import 'boot_controller.dart';
import '../domain/boot_step.dart';

/// Этапы загрузки — каждый выполняет реальную работу и честно двигает бар.
///
/// Веса пропорциональны фактическому времени каждого этапа на медленном
/// устройстве; это гарантирует, что полоса движется равномерно, а не скачет.
List<BootStep> defaultBootSteps(Ref ref) => [
  BootStep(
    id: 'engine',
    label: 'Initializing Flutter engine',
    weight: 1,
    run: (report) async {
      // Flutter engine уже запущен к моменту выполнения Dart-кода.
      // Один кадр — это всё что нужно чтобы pipeline был полностью готов.
      report(0.5);
      await WidgetsBinding.instance.endOfFrame;
      report(1);
    },
  ),
  BootStep(
    id: 'settings',
    label: 'Loading settings',
    weight: 1,
    run: (report) async {
      await ref.read(settingsProvider.notifier).load();
      report(1);
    },
  ),
  BootStep(
    id: 'database',
    label: 'Opening database',
    weight: 2,
    run: (report) async {
      report(0.3);
      await ref.read(appDatabaseProvider).warmUp();
      report(1);
    },
  ),
  // Ранняя проверка сети — только для gray-пути. Если сеть недоступна, серый
  // сценарий не имеет смысла: пропускаем оставшиеся тяжёлые шаги, сразу
  // передаём управление в offline-экран. Для white-пользователя (не armed)
  // шаг — no-op и бар движется как обычно.
  BootStep(
    id: 'probe',
    label: 'Checking connection',
    weight: 2,
    run: (report) async {
      final conductor = ref.read(lampConductorProvider);
      if (!conductor.live) {
        report(1);
        return;
      }
      final line = ref.read(lineSenseProvider);
      report(0.4);
      final linked = await line.hasLink();
      final reach = linked ? await line.canReach() : false;
      if (linked && reach) {
        report(1);
        return;
      }
      // Нет сети: фиксируем вердикт, отдаём управление роутеру и просим
      // контроллер не запускать оставшиеся тяжёлые шаги. Иначе бар
      // докатился бы до 100 % через catalog/artwork/audio/lamp впустую,
      // а Retry на no-wifi-экране блокировался бы до конца боевого цикла.
      ref.read(lampVerdictProvider.notifier).state = const DarkStop();
      ref.read(bootHandoffProvider.notifier).state = true;
      ref.read(bootControllerProvider.notifier).abort();
      report(1);
    },
  ),
  // Каталог загружается пофайлово — каждый континент двигает бар отдельно.
  BootStep(
    id: 'catalog',
    label: 'Loading festival catalogue',
    weight: 4,
    run: (report) => ref.read(catalogProvider.notifier).load(onProgress: report),
  ),
  // Арт декодируется по одному файлу — самый тяжёлый этап, самый большой вес.
  BootStep(
    id: 'artwork',
    label: 'Loading assets',
    weight: 5,
    run: (report) async {
      const assets = [
        AppAssets.stagePortrait,
        AppAssets.stageLandscape,
        AppAssets.emblem,
        AppAssets.lantern,
      ];
      for (final (i, path) in assets.indexed) {
        // Для WebP используем rootBundle чтобы явно задействовать AssetBundle
        await rootBundle.load(path);
        await decodeImage(AssetImage(path));
        report((i + 1) / assets.length);
      }
    },
  ),
  // Настраивает аудио-сессию и прогревает короткие звуки интерфейса, чтобы
  // первый тап не платил за декодирование. Никогда не роняет запуск.
  BootStep(
    id: 'audio',
    label: 'Preparing sounds',
    weight: 1,
    run: (report) async {
      report(0.3);
      await ref.read(soundServiceProvider).warmUp();
      report(1);
    },
  ),
  // Finally: consult the remote-content path. Dormant unless the credentials
  // are baked in — see wickhouse/lamp_conductor.dart. Weight is generous
  // because the network work is what dominates a real cold start.
  BootStep(
    id: 'lamp',
    label: 'Reaching out',
    weight: 6,
    run: (report) => lampGateStep(ref, report),
  ),
];
