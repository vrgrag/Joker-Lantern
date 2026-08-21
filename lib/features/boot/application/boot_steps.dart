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
  // Первым делом — сетевая проверка. Мгновенный ответ hasLink() решает
  // 99 % случаев (радио выключено → сразу no-wifi), не заставляя пользователя
  // смотреть на «загрузку» игры, которая на серой ветке всё равно
  // невозможна. У returning-white пользователя (LampRoute.house) шаг —
  // no-op: игра стартует без сети как обычно.
  BootStep(
    id: 'probe',
    label: 'Checking connection',
    weight: 1,
    run: (report) async {
      final conductor = ref.read(lampConductorProvider);
      if (!conductor.live) {
        report(1);
        return;
      }
      final cabinet = ref.read(glassCabinetProvider);
      await cabinet.open();
      // Возвращающийся organic-пользователь уже коммитнул белый путь —
      // ему сеть не нужна ни для чего, что делает эта загрузка.
      if (cabinet.route == LampRoute.house) {
        report(1);
        return;
      }
      final line = ref.read(lineSenseProvider);
      // hasLink — дешёвый вызов connectivity_plus, отвечает в пределах
      // сотен миллисекунд. Если радио выключено — сразу no-wifi.
      if (!await line.hasLink()) {
        _bailOffline(ref);
        return;
      }
      report(0.4);
      // canReach вызываем только когда радио включено. В худшем случае
      // (captive portal) он длится пару секунд — это единственный сценарий,
      // когда бар подвисает на probe перед no-wifi.
      if (!await line.canReach()) {
        _bailOffline(ref);
        return;
      }
      report(1);
    },
  ),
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

/// Freezes the visible progress at the offline cap and hands off to the
/// no-wifi screen. Kept out of the step body so the two failure branches read
/// identically instead of diverging over copy-paste.
///
/// Order matters: the controller must apply the cap BEFORE the handoff flips,
/// otherwise the router swaps the screen away while the last publish is still
/// in flight and the bar briefly overshoots the cap on the next mount.
void _bailOffline(Ref ref) {
  const offlineCap = 0.30;
  ref.read(bootControllerProvider.notifier).abort(cap: offlineCap);
  ref.read(bootResumeFloorProvider.notifier).state = offlineCap;
  ref.read(lampVerdictProvider.notifier).state = const DarkStop();
  ref.read(bootHandoffProvider.notifier).state = true;
}
