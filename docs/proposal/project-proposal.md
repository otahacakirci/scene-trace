# SceneTrace: A Film Scene Journal

> *Log the scenes that stay with you, not just the score you gave the film.*

**Course:** Mobile Application Programming – Project Proposal  
**Instructor:** Onur Kardeş  
**Submission Date:** November 15, 2026  

**Group Members:**
- Çağın Turan (`2203021020`)
- Ferhat Sevdalı (`2203021010`)
- Enes Sezen (`2203021062`)
- Osman Taha Çakırcı (`2203021011`)

---

## 1. Purpose

Most film apps reduce a movie to a star rating or a short review. Yet what people actually remember about a film is usually a single moment: a line of dialogue, a shot, a piece of music, and the feeling it left behind. Those moments fade quickly and are hard to find again later.

**SceneTrace** is a mobile journal for these moments. Instead of rating films, users record the specific scenes that stayed with them: a short description of the scene, its exact timestamp in the film, one or more emotion tags (e.g. *Melancholic*, *Goosebumps*, *Heartbreaking*) and personal notes about cinematography, music or meaning. All entries are stored in a local database on the device, so the journal works offline and stays private. Over time, the emotion tags let users filter their journal by feeling and compare films by the emotional responses they produced.

The project goals are:

- Provide a fast, distraction-free way to capture a scene while or right after watching a film.
- Make emotional reactions searchable and comparable through a consistent tagging system.
- Keep all user data on the device using a local database, with no account or internet connection required.

---

## 2. Target Users

- **Film enthusiasts** who watch many films and want a personal record of what moved them, rather than another public rating profile.
- **Film and media students** who analyse scenes for coursework and need exact timecodes alongside notes on framing, aspect ratio, lighting and sound.
- **Aspiring filmmakers and writers** who collect reference scenes for mood, tone and visual style.
- **Casual viewers** who simply want to remember why a film mattered to them and revisit it later, for example by finding “every scene that gave me goosebumps”.

---

## 3. Overall Design and Major Functionalities

The application is organised around four main tabs in a bottom navigation bar – **Journal**, **Explore**, **Collections** and **Profile** – plus a floating “+” button that opens the scene logging screen from anywhere in the journal.

| Functionality | Description |
| :--- | :--- |
| **Scene logging** | Create an entry for a film scene: select the film, set an exact `HH:MM:SS` timestamp (with ±1s / ±10s fine adjustment), write a synopsis (max. 200 characters), choose emotion tags and add cinematography or personal notes. Unfinished entries are kept as drafts. |
| **Emotion tagging** | A predefined set of moods (Goosebumps, Melancholic, Heartbreaking, Shocking, Nostalgic, Tense, Mind-blowing, Bittersweet, Inspiring, etc.) plus user-defined custom tags. Multiple tags can be selected; one can be marked as the primary emotion. |
| **Journal feed** | Scrollable list of scene cards showing film still, title, director, year, timecode, aspect ratio / format, tags and the user’s journal note. |
| **Filter, search and sort** | Filter the journal by one or more emotion tags (with entry counts per tag), full-text search over scenes, directors, quotes and notes, and sort by date, film or timecode. |
| **Film comparison** | Compare two or more films by the distribution of emotion tags across their logged scenes, showing which feelings each film evoked most. |
| **Collections** | Group scenes into user-defined collections (e.g. “Best rain scenes”, “Hans Zimmer moments”) for later review. |
| **Edit / delete / favourite** | Full CRUD on entries, plus marking favourite scenes. |
| **Local persistence** | All films, scenes, tags and collections are stored in a local SQLite database on the device; the app works fully offline. |

### Data Model (Local Database)

The core tables are planned as follows:

- **Film** (`id`, `title`, `director`, `year`, `runtime`, `format`, `poster`)
- **Scene** (`id`, `film_id`, `timecode`, `synopsis`, `notes`, `primary_tag_id`, `is_favourite`, `is_draft`, `created_at`)
- **Tag** (`id`, `name`, `is_custom`) and **SceneTag** (`scene_id`, `tag_id`) for the many-to-many relation
- **Collection** (`id`, `name`) and **CollectionScene** (`collection_id`, `scene_id`)

Tag-based filtering and film comparison are implemented as database queries over the `SceneTag` relation (e.g. counting tags per film), so they remain fast even with a large journal.

---

## 4. Mockup Screen Designs

The interface uses a dark, cinema-inspired theme with amber accents. The two main screens designed so far are shown below.

### Figure 1 – Journal (Home) Screen

- **Mockup Reference:** [`docs/design/mockups/scenetrace_home_emotion_filter/screen.png`](../design/mockups/scenetrace_home_emotion_filter/screen.png)

> **Figure 1 – Journal (home) screen.** Scene cards filtered by the *Melancholic* tag (14 entries), with search bar, mood filter chips, sort option, timecode and format badges, journal note, and the floating “+” button.

### Figure 2 – Log Scene Screen

- **Mockup Reference:** [`docs/design/mockups/log_new_scene/screen.png`](../design/mockups/log_new_scene/screen.png)

> **Figure 2 – Log Scene screen.** Film selection, exact SMPTE-style timecode picker with fine adjustment, scene synopsis with character counter, multi-select emotion tags with custom “+ Tag”, and a cinematography & notes field. Entries are saved as drafts.

The remaining screens (Explore, Collections, Film Comparison and Profile) will follow the same visual language and will be designed during development.
