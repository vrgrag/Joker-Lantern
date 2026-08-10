/// Every bundled asset path in one place, so a rename is a compile error
/// rather than a blank image at runtime.
abstract final class AppAssets {
  static const lantern = 'assets/brand/lantern.webp';
  static const emblem = 'assets/brand/logo_emblem.webp';

  static const stagePortrait = 'assets/backgrounds/stage_portrait.webp';
  static const stageLandscape = 'assets/backgrounds/stage_landscape.webp';

  /// One faint jester lantern per main section, sliced from the bundled
  /// artwork. Purely decorative — a different lantern per tab so the joker
  /// theme is always quietly present without ever repeating itself.
  static const lanternFestivals = 'assets/decor/lantern_festivals.png';
  static const lanternLearn = 'assets/decor/lantern_learn.png';
  static const lanternTrips = 'assets/decor/lantern_trips.png';
  static const lanternYou = 'assets/decor/lantern_you.png';

  /// The bundled catalogue, split by continent so an edit touches one file and
  /// so start-up can report progress as each one lands.
  static const festivalData = [
    'assets/data/festivals/africa.json',
    'assets/data/festivals/americas.json',
    'assets/data/festivals/asia.json',
    'assets/data/festivals/europe.json',
    'assets/data/festivals/oceania.json',
  ];
}
