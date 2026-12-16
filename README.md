# SceneTrace

**A private, offline-first film scene journal for Android.**
Log the moments that stay with you — the exact timecode, the emotions they left behind, and your notes on framing, sound and light — instead of reducing a film to a star rating.

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-3.50-02569B?style=for-the-badge&logo=flutter&logoColor=white" alt="Flutter 3.50" />
  <img src="https://img.shields.io/badge/Dart-3.14-0175C2?style=for-the-badge&logo=dart&logoColor=white" alt="Dart 3.14" />
  <img src="https://img.shields.io/badge/SQLite-sqflite-003B57?style=for-the-badge&logo=sqlite&logoColor=white" alt="SQLite via sqflite" />
  <img src="https://img.shields.io/badge/Android-offline--first-3DDC84?style=for-the-badge&logo=android&logoColor=white" alt="Android, offline-first" />
</p>

<p align="center">
  <img src="docs/images/demo.gif" alt="SceneTrace demo: logging a scene, filtering by emotion and comparing two films" width="300" />
</p>

---

## Why SceneTrace

Most film apps ask one question: *how many stars?* But what people actually remember about a film is usually a single moment — a line, a shot, a piece of music — and the feeling it left. Those moments fade fast and are hard to find again.

SceneTrace is a journal for those moments. Every entry is a scene, not a film: what happens, where it is (`01:42:00`), which emotions it carried, and why it mattered. Over time the journal becomes searchable by feeling — *every scene that gave me goosebumps* — and films become comparable by what they made you feel.

Everything stays on the device. No account, no network, no tracking.

## Screenshots

| Journal | Log a scene | Film comparison | Profile |
| :---: | :---: | :---: | :---: |
| <img src="docs/images/journal.jpg" width="200" alt="Journal with emotion filters" /> | <img src="docs/images/log_scene.jpg" width="200" alt="Logging a scene with emotion tags and notes" /> | <img src="docs/images/compare.jpg" width="200" alt="Comparison card: Inception and The Matrix feel 58% alike" /> | <img src="docs/images/profile.jpg" width="200" alt="Profile with activity and most used emotions" /> |

| Explore | Film details | What sets it apart | Collections |
| :---: | :---: | :---: | :---: |
| <img src="docs/images/explore.jpg" width="200" alt="Explore the 100-film catalog" /> | <img src="docs/images/film_details.jpg" width="200" alt="Film details with logged scenes" /> | <img src="docs/images/compare_card.jpg" width="200" alt="Comparison card: Inception is mostly Mind-blowing" /> | <img src="docs/images/collections.jpg" width="200" alt="Collections of scenes" /> |

## Features

**Journal**
- Log a scene with an exact `HH:MM:SS` timecode, a short synopsis, one primary emotion plus any number of secondary ones, and free-form cinematography notes.
- 15 built-in emotions (*Goosebumps, Melancholic, Mind-blowing, Bittersweet …*) and your own custom ones.
- Filter the journal by emotion, search by film, director, synopsis or notes, and sort by recency, film or timecode.
- Unfinished entries are kept as **drafts**; a scene can be marked as a favourite.

**Explore & collections**
- A built-in catalog of **100 films** with posters, browsable and searchable by title or director.
- Film pages list every scene you logged for that film.
- Group scenes from any film into personal **collections** (e.g. *"Heartbreaking Scenes"*).

**Film comparison**
- Pick 2–5 films and get an Instagram-stories-style breakdown: how alike they are, the emotions they share, what sets each one apart, and which film is the outlier.
- Works for films you have never logged: each catalog film has a **reference emotion profile**. Once you log your own scenes, your reading replaces the reference — and the story tells you how your take differs from the general one.
- Long cards scroll and pause the story while you read; a "similar films" sheet suggests what to compare next.

**Profile**
- Activity at a glance — logged scenes, films, favourites, drafts, collections — and your most used emotions.

## How film comparison works

Every film is reduced to a 15-dimensional emotion vector, one weight per emotion.

```mermaid
flowchart LR
  A["Your scenes for the film"] -->|"has scenes"| V["Emotion vector<br/>(15 weights)"]
  B["Reference profile<br/>(editorial estimate)"] -->|"no scenes yet"| V
  V --> S["Similarity<br/>between every pair"]
  V --> M["Main emotions<br/>(top weights, ties kept)"]
  S --> C["Story cards"]
  M --> C
```

- **Source of truth per film.** If you have logged scenes for a film, its vector comes from your own tags (the primary emotion carries 60% of a scene's weight, the rest is shared by its secondary emotions). Otherwise it falls back to the film's reference profile. Fresh installs start with an empty Journal and Collections; on older installs that still have previously seeded sample scenes, your own scenes always take priority over them.
- **One measure everywhere.** The same vector drives every card — "how alike", "what sets it apart", the outlier, similar-film suggestions — so the cards never contradict each other.
- **Honest wording.** Text adapts to where the data came from: *your scenes*, *sample scenes*, or *reference profile*. With very few scenes the story says it is an early read.
- **Story cards:** intro → how alike → shared emotions → film by film → most different → you vs everyone → make it yours → summary.

The engine is pure Dart (`lib/src/compare/compare_engine.dart`) with no Flutter dependency, so it is unit-tested directly, including a randomized test over 20,000 selections from the full catalog.

## Architecture

```mermaid
flowchart TD
  UI["Flutter screens<br/>Journal · Explore · Collections · Profile · Compare"] --> Repo["SceneRepository<br/>queries, filters, stats"]
  UI --> Engine["Compare engine<br/>pure Dart"]
  Engine --> Repo
  Repo --> DB[("SQLite (sqflite)<br/>on-device")]
  Seed["Seed & migrations<br/>catalog · emotions"] --> DB
```

**Data model** — six tables with foreign keys and `CHECK` constraints enforced by SQLite:

| Table | Holds |
| --- | --- |
| `Film` | title, director, year, poster; catalog films carry a stable `seed_key` |
| `Scene` | timecode, synopsis, notes, primary emotion, favourite / draft flags |
| `Tag` | the 15 built-in emotions and user-created ones |
| `SceneTag` | many-to-many scene ↔ emotion |
| `Collection` | named scene collections |
| `CollectionScene` | many-to-many collection ↔ scene |

A non-draft scene must have a primary emotion, and that emotion must be one of its own tags — both rules live in the schema, not just in the UI. Schema upgrades run through versioned `onUpgrade` migrations, so existing installs keep their data — including any previously seeded sample scenes and collections — when the catalog or schema grows.

```text
lib/
├── main.dart
└── src/
    ├── data/          # database, schema & migrations, repository, models, seed data, film catalog
    ├── compare/       # comparison engine, reference profiles, selection & story screens
    └── *.dart         # Journal, Log scene, Explore, Film / Scene details, Collections, Profile
test/                  # unit and widget tests
integration_test/      # on-device tests against a real SQLite database
tool/                  # generator for the reference-profile table
docs/                  # proposal, design system, QA audit, data sources
```

## Testing

```bash
flutter analyze
flutter test                                   # unit + widget tests
flutter test integration_test -d <device-id>   # on-device tests (real SQLite)
```

- **Unit tests** cover the comparison engine: ties, mixed sources, sample vs own scenes, and a randomized sweep over the full catalog.
- **Widget tests** cover every screen, including a 2× text-size pass on a small screen to catch overflow.
- **Integration tests** run on a real device: database constraints, seeding, schema migrations from older versions, and full user flows (log → filter → collect → compare).

> Note: `flutter test integration_test` reinstalls the app, which wipes its data on the device.

## Getting started

Requirements: Flutter SDK (stable, Dart ≥ 3.14) and an Android device or emulator.

```bash
git clone https://github.com/otahacakirci/scene-trace.git
cd scene-trace
flutter pub get
flutter run
```

The first launch creates the local database and loads the film catalog and emotion set, starting with an empty **Journal** and **Collections** (no sample scenes or collections are added on new installs). Existing installs upgrading from earlier versions keep any previously seeded sample records intact. No configuration or API keys are needed.

## Team

Built by four Computer Engineering students at **Istanbul Beykent University** for the *Mobile Application Programming* course (instructor: Onur Kardeş).

| | Focus |
| --- | --- |
| **Çağın Turan** | App foundation, SQLite schema, Journal & scene logging, Explore, Collections, Profile, QA audit |
| **Osman Taha Çakırcı** | Project proposal & design system, reference profiles for the 100-film catalog, empty states |
| **Ferhat Sevdalı** | Film comparison engine & story UI, catalog integration, sample data & migrations |
| **Enes Sezen** | Manual testing and feature feedback during development, final presentation |

## Credits

Film posters and scene stills in `assets/images/` are the property of their respective rights holders and are included only for a non-commercial university demonstration. Their reuse rights have not been verified; see [`docs/data/image-sources.md`](docs/data/image-sources.md) for sources. Reference emotion profiles are the team's editorial estimates, not survey data.
