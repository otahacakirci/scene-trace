# Seed data

Fresh installs seed the film catalog (starting with the 20 core films below and expanded by `catalog_films.dart`) and the 15 built-in emotions, and start with an empty **Journal** and **Collections** — no sample scenes or sample collections are inserted on new installs. Existing installs created by earlier versions keep any previously seeded demo scenes and demo collections intact across upgrades. No API or network request is made at runtime. Film metadata below was checked against the linked IMDb title and technical pages on 4 December 2026. `runtime` is in minutes. `format` stores a verified theatrical aspect ratio; it is null when one ratio was not established for this seed.

| Film | Director | Year | Minutes | Format | Source |
| --- | --- | ---: | ---: | --- | --- |
| Interstellar | Christopher Nolan | 2014 | 169 | — | [IMDb](https://www.imdb.com/title/tt0816692/) |
| Inception | Christopher Nolan | 2010 | 148 | 2.39:1 | [IMDb](https://www.imdb.com/title/tt1375666/technical/) |
| Fight Club | David Fincher | 1999 | 139 | 2.39:1 | [IMDb](https://www.imdb.com/title/tt0137523/technical/) |
| Blade Runner 2049 | Denis Villeneuve | 2017 | 164 | 2.39:1 | [IMDb](https://www.imdb.com/title/tt1856101/) |
| The Truman Show | Peter Weir | 1998 | 103 | 1.66:1 | [IMDb](https://www.imdb.com/title/tt0120382/) |
| The Shawshank Redemption | Frank Darabont | 1994 | 142 | 1.85:1 | [IMDb](https://www.imdb.com/title/tt0111161/) |
| The Grand Budapest Hotel | Wes Anderson | 2014 | 99 | — | [IMDb](https://www.imdb.com/title/tt2278388/) |
| The Pianist | Roman Polanski | 2002 | 150 | — | [IMDb](https://www.imdb.com/title/tt0253474/) |
| The Dark Knight | Christopher Nolan | 2008 | 152 | — | [IMDb](https://www.imdb.com/title/tt0468569/) |
| Whiplash | Damien Chazelle | 2014 | 106 | 2.39:1 | [IMDb](https://www.imdb.com/title/tt2582802/technical/) |
| Se7en | David Fincher | 1995 | 127 | 2.39:1 | [IMDb](https://www.imdb.com/title/tt0114369/technical/) |
| Pulp Fiction | Quentin Tarantino | 1994 | 154 | 2.39:1 | [IMDb](https://www.imdb.com/title/tt0110912/technical/) |
| The Prestige | Christopher Nolan | 2006 | 130 | 2.39:1 | [IMDb](https://www.imdb.com/title/tt0482571/technical/) |
| Parasite | Bong Joon Ho | 2019 | 132 | — | [IMDb](https://www.imdb.com/title/tt6751668/) |
| Lilya 4-ever | Lukas Moodysson | 2002 | 109 | 1.85:1 | [IMDb](https://www.imdb.com/title/tt0300140/technical/) |
| Eternal Sunshine of the Spotless Mind | Michel Gondry | 2004 | 108 | 1.85:1 | [IMDb](https://www.imdb.com/title/tt0338013/) |
| The Matrix | Lana Wachowski & Lilly Wachowski | 1999 | 136 | 2.39:1 | [IMDb](https://www.imdb.com/title/tt0133093/technical/), [credits](https://www.imdb.com/title/tt0133093/fullcredits/) |
| Good Will Hunting | Gus Van Sant | 1997 | 126 | 1.85:1 | [IMDb](https://www.imdb.com/title/tt0119217/technical/) |
| The Green Mile | Frank Darabont | 1999 | 189 | 1.85:1 | [IMDb](https://www.imdb.com/title/tt0120689/technical/) |
| Taxi Driver | Martin Scorsese | 1976 | 114 | 1.85:1 | [IMDb](https://www.imdb.com/title/tt0075314/technical/) |

## Images and legacy demo records

The three PNG placeholders in `assets/images/` are original geometric graphics created for this project with local drawing code. The poster is 600 × 900 (2:3), the scene still is 1280 × 720 (16:9), and the square fallback is 512 × 512. These paths are Flutter asset paths, not internet URLs or database BLOBs.

New installs no longer seed demo scenes or demo collections (`seedDatabase` inserts only films and default emotion tags). Earlier versions seeded illustrative demo scenes and three demo collections (`seedDemoData`, kept for migration tests); upgrading an existing install preserves those sample records without deleting or overwriting them.

Demo timecodes on legacy records are **illustrative**, not verified against a particular release or cut. Each legacy demo scene has `is_demo = 1` and a stable `seed_key`, and demo collections are marked the same way. User-created rows use `is_demo = 0` and have no `seed_key`. Seed inserts ignore existing keys, so rerunning the seed does not duplicate or overwrite user rows. Sample rows on existing installs can be removed through `SceneRepository.removeDemoData()`; user records and the film catalog remain.
