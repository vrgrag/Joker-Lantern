# Joker Lantern

An offline guide to the world's carnivals and festivals of light, with a
spaced-repetition deck built from the guide itself and a planner for the trips
you decide to take.

Everything works in airplane mode. There is no account, no server, and no
analytics; the app has no code for sending your data anywhere.

## What it does

**Festivals.** Around thirty festivals across five continents, each with its
history, what actually happens, what to wear, the etiquette rules that cause
offence, a realistic daily budget, and the phrases worth knowing. Search folds
accents, so `sao joao` finds *São João*.

**Learn.** Every festival page is turned into cards — when it happens, where,
what to wear, what you will see, what not to get wrong, and the language. Cards
are scheduled with SM-2: recall one easily and it comes back later each time;
forget it and it returns in ten minutes. Ten new cards a day are introduced,
starting with the festivals you saved.

**Trips.** Pin a festival to a date and get a checklist derived from that
festival's own page — when to book given the crowds, what to pack, the budget,
which phrases to learn. Countdown, notes, and a warning if your date falls
outside the months the festival is normally held.

**You.** A profile picture you crop yourself, your streak and totals, and
settings for theme, text size, motion, and a daily reminder.

## Running it

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter run
```

Requires Flutter 3.44 or newer (Dart 3.12).

Drift generates `lib/core/database/app_database.g.dart`; re-run `build_runner`
after changing anything in `lib/core/database/tables.dart`.

## How it is put together

```
lib/
  app/           routing, the shell, the top-level widget
  core/          theme, database, shared widgets, platform services
  features/
    boot/        the launch sequence and its honest progress bar
    catalog/     festival content, search, the festival page
    learn/       card generation, SM-2, the review session
    trips/       planning, checklists, countdowns
    profile/     identity and totals
    settings/    preferences, export, erase
    legal/       the bundled documents
```

Content lives in `assets/data/festivals/*.json` and is parsed into immutable
domain objects at start-up. User data lives in a Drift (SQLite) database.
Preferences live in SharedPreferences. State is wired with Riverpod.

Cards are **generated** from the festival text rather than stored, so
correcting a fact in the JSON corrects every card made from it. Only the review
schedule is persisted, keyed by a stable card key.

### The launch screen

The progress bar reports real work: reading settings, opening the database,
parsing the catalogue, decoding artwork. Steps carry weights, each reports its
own progress, and the bar is held below 100% until the app is genuinely ready —
it never sits at 97% waiting for something it already finished.

## Tests

```bash
flutter test
```

The pure logic — the scheduler, the catalogue's search and filters, the JSON
parsing, the boot controller — is covered directly. Widget tests use an
in-memory database and a fake saved-festivals repository.

## Release

Android release signing reads `android/key.properties` (untracked):

```properties
storeFile=upload-keystore.jks
storePassword=...
keyAlias=upload
keyPassword=...
```

Without that file the release build falls back to the debug key so
`flutter run --release` still works locally.

See `docs/store-review.md` for the submission checklist.
