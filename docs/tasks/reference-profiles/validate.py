#!/usr/bin/env python3
"""SceneTrace referans profil iş paketi için doğrulama aracı.

Sadece Python standart kütüphanesini kullanır (Python 3.9+).
Repo kökünden çalıştır:

    python docs/tasks/reference-profiles/validate.py --stage sample
    python docs/tasks/reference-profiles/validate.py --stage final
    python docs/tasks/reference-profiles/validate.py --stage sample --expected 45

Bu dosyayı "geçsin diye" değiştirme. Bir kural yanlış görünüyorsa Ferhat'a sor.
"""

from __future__ import annotations

import argparse
import csv
import itertools
import math
import re
import sys
from collections import Counter
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO_ROOT = HERE.parents[2]  # docs/tasks/reference-profiles -> repo kökü

FILMS_CSV = "films.csv"
PROFILES_CSV = "reference_profiles.csv"
POSTER_SOURCES_MD = "poster-sources.md"

# lib/src/data/seed_data.dart içindeki _tags ile birebir aynı ve aynı sırada.
EMOTIONS = [
    "Goosebumps", "Melancholic", "Heartbreaking", "Shocking", "Nostalgic",
    "Tense", "Mind-blowing", "Bittersweet", "Inspiring", "Joyful",
    "Romantic", "Unsettling", "Peaceful", "Awe", "Fear",
]
FILM_COLUMNS = ["seed_key", "title", "director", "year", "runtime", "format",
                "poster_file", "source_url"]
PROFILE_COLUMNS = ["seed_key"] + EMOTIONS + ["rationale"]

# lib/src/data/seed_data.dart içindeki _films (değiştirilmemeli).
# (seed_key, title, director, year, runtime, format; "" = doğrulanmamış)
ORIGINAL_FILMS = [
    ("interstellar", "Interstellar", "Christopher Nolan", 2014, 169, ""),
    ("inception", "Inception", "Christopher Nolan", 2010, 148, "2.39:1"),
    ("fight_club", "Fight Club", "David Fincher", 1999, 139, "2.39:1"),
    ("blade_runner_2049", "Blade Runner 2049", "Denis Villeneuve", 2017, 164, "2.39:1"),
    ("truman_show", "The Truman Show", "Peter Weir", 1998, 103, "1.66:1"),
    ("shawshank", "The Shawshank Redemption", "Frank Darabont", 1994, 142, "1.85:1"),
    ("grand_budapest", "The Grand Budapest Hotel", "Wes Anderson", 2014, 99, ""),
    ("the_pianist", "The Pianist", "Roman Polanski", 2002, 150, ""),
    ("dark_knight", "The Dark Knight", "Christopher Nolan", 2008, 152, ""),
    ("whiplash", "Whiplash", "Damien Chazelle", 2014, 106, "2.39:1"),
    ("se7en", "Se7en", "David Fincher", 1995, 127, "2.39:1"),
    ("pulp_fiction", "Pulp Fiction", "Quentin Tarantino", 1994, 154, "2.39:1"),
    ("prestige", "The Prestige", "Christopher Nolan", 2006, 130, "2.39:1"),
    ("parasite", "Parasite", "Bong Joon Ho", 2019, 132, ""),
    ("lilya", "Lilya 4-ever", "Lukas Moodysson", 2002, 109, "1.85:1"),
    ("eternal_sunshine", "Eternal Sunshine of the Spotless Mind", "Michel Gondry", 2004, 108, "1.85:1"),
    ("matrix", "The Matrix", "Lana Wachowski & Lilly Wachowski", 1999, 136, "2.39:1"),
    ("good_will_hunting", "Good Will Hunting", "Gus Van Sant", 1997, 126, "1.85:1"),
    ("green_mile", "The Green Mile", "Frank Darabont", 1999, 189, "1.85:1"),
    ("taxi_driver", "Taxi Driver", "Martin Scorsese", 1976, 114, "1.85:1"),
]
ORIGINAL_KEYS = {f[0] for f in ORIGINAL_FILMS}

# Ferhat'ın kalibrasyon örnekleri (değiştirilmemeli).
CALIBRATION = {
    "interstellar": {"Awe": 30, "Heartbreaking": 25, "Goosebumps": 20, "Tense": 15, "Mind-blowing": 10},
    "grand_budapest": {"Joyful": 40, "Nostalgic": 30, "Bittersweet": 20, "Tense": 10},
    "se7en": {"Unsettling": 35, "Tense": 30, "Shocking": 20, "Fear": 10, "Melancholic": 5},
}

SEED_KEY_RE = re.compile(r"^[a-z0-9]+(_[a-z0-9]+)*$")
FORMAT_RE = re.compile(r"^\d\.\d{2}:1$")
FORBIDDEN_RATIONALE = [
    (re.compile(r"\busers?\b", re.I), "users"),
    (re.compile(r"\bcommunity\b", re.I), "community"),
    (re.compile(r"\brated\b", re.I), "rated"),
    (re.compile(r"\bpeople felt\b", re.I), "people felt"),
    (re.compile(r"\bon average\b", re.I), "on average"),
    (re.compile(r"\bsurvey", re.I), "survey"),
    (re.compile(r"\bpercent\b|%", re.I), "% / percent"),
]

YEAR_MIN, YEAR_MAX = 1900, 2026
RUNTIME_MIN, RUNTIME_MAX = 60, 240
RATIONALE_MIN, RATIONALE_MAX = 40, 200
POSTER_W, POSTER_H = 480, 720
POSTER_MAX_BYTES = 150 * 1024
MAX_PER_DIRECTOR = 6


class Report:
    def __init__(self) -> None:
        self.errors: list[str] = []

    def error(self, where: str, msg: str) -> None:
        self.errors.append(f"HATA {where} {msg}")


def read_csv(path: Path, expected_cols: list[str], rep: Report):
    """(satır_no, dict) listesi döndürür. Başlık hatalıysa None."""
    if not path.exists():
        rep.error(path.name, "Dosya bulunamadı.")
        return None
    with path.open(encoding="utf-8-sig", newline="") as f:
        reader = csv.reader(f)
        try:
            header = next(reader)
        except StopIteration:
            rep.error(path.name, "Dosya boş.")
            return None
        header = [h.strip() for h in header]
        if header != expected_cols:
            missing = [c for c in expected_cols if c not in header]
            extra = [c for c in header if c not in expected_cols]
            detail = []
            if missing:
                detail.append("eksik/yanlış yazılmış: " + ", ".join(missing))
            if extra:
                detail.append("fazla/tanınmayan: " + ", ".join(extra))
            if not detail:
                detail.append("sütun sırası yanlış")
            rep.error(f"{path.name}:1", "Başlık satırı birebir olmalı ("
                      + "; ".join(detail) + "). Beklenen: " + ",".join(expected_cols))
            return None
        rows = []
        for row in reader:
            line = reader.line_num
            if not any(c.strip() for c in row):
                rep.error(f"{path.name}:{line}", "Boş satır. Sil.")
                continue
            if len(row) != len(expected_cols):
                rep.error(f"{path.name}:{line}",
                          f"{len(row)} sütun var, {len(expected_cols)} olmalı "
                          "(içinde virgül olan alanı çift tırnağa al).")
                continue
            rows.append((line, {c: v.strip() for c, v in zip(expected_cols, row)}))
        return rows


def parse_int(s: str):
    return int(s) if re.fullmatch(r"-?\d+", s) else None


def webp_size(path: Path):
    """(genişlik, yükseklik) ya da None. Sadece başlığı okur."""
    with path.open("rb") as f:
        d = f.read(40)
    if len(d) < 30 or d[0:4] != b"RIFF" or d[8:12] != b"WEBP":
        return None
    chunk = d[12:16]
    if chunk == b"VP8 ":
        w = int.from_bytes(d[26:28], "little") & 0x3FFF
        h = int.from_bytes(d[28:30], "little") & 0x3FFF
        return w, h
    if chunk == b"VP8L":
        v = int.from_bytes(d[21:25], "little")
        return (v & 0x3FFF) + 1, ((v >> 14) & 0x3FFF) + 1
    if chunk == b"VP8X":
        return int.from_bytes(d[24:27], "little") + 1, int.from_bytes(d[27:30], "little") + 1
    return None


def check_films(rows, rep: Report, repo_root: Path, poster_sources: str | None):
    films = {}
    seen_title_year = {}
    for line, r in rows:
        where = f"{FILMS_CSV}:{line}"
        key = r["seed_key"]
        tag = f"[{key or '?'}]"
        if not key:
            rep.error(where, "seed_key boş.")
            continue
        if not SEED_KEY_RE.match(key) or len(key) > 40:
            rep.error(where, f"{tag} seed_key sadece küçük harf, rakam ve tek alt çizgi içermeli "
                      "(en fazla 40 karakter). Örnek: kis_uykusu")
        if key in films:
            rep.error(where, f"{tag} seed_key tekrar ediyor (ilk geçtiği satır {films[key][0]}).")
            continue
        films[key] = (line, r)

        for col in ("title", "director", "year", "runtime", "poster_file", "source_url"):
            if not r[col]:
                rep.error(where, f"{tag} '{col}' boş; doldurulması zorunlu.")

        year = parse_int(r["year"])
        if r["year"] and (year is None or not YEAR_MIN <= year <= YEAR_MAX):
            rep.error(where, f"{tag} Yıl '{r['year']}' geçersiz; {YEAR_MIN}-{YEAR_MAX} arası tam sayı olmalı.")
        runtime = parse_int(r["runtime"])
        if r["runtime"] and (runtime is None or not RUNTIME_MIN <= runtime <= RUNTIME_MAX):
            rep.error(where, f"{tag} Süre '{r['runtime']}' geçersiz; {RUNTIME_MIN}-{RUNTIME_MAX} "
                      "arası dakika (tam sayı) olmalı.")
        if r["format"] and not FORMAT_RE.match(r["format"]):
            rep.error(where, f"{tag} format '{r['format']}' geçersiz; '2.39:1' biçiminde olmalı "
                      "ya da doğrulanamadıysa boş bırakılmalı.")
        if r["source_url"] and not r["source_url"].startswith("https://"):
            rep.error(where, f"{tag} source_url 'https://' ile başlamalı.")

        if r["title"] and year is not None:
            ty = (r["title"].lower(), year)
            if ty in seen_title_year:
                rep.error(where, f"{tag} Aynı başlık ve yıl {seen_title_year[ty]}. satırda da var (tekrar eden film).")
            else:
                seen_title_year[ty] = line

        expected_poster = f"assets/images/posters/{key}.webp"
        if r["poster_file"] and r["poster_file"] != expected_poster:
            rep.error(where, f"{tag} poster_file '{expected_poster}' olmalı.")
        poster = repo_root / expected_poster
        if not poster.exists():
            rep.error(where, f"{tag} Afiş dosyası yok: {expected_poster}")
        else:
            size = webp_size(poster)
            nbytes = poster.stat().st_size
            if size is None:
                rep.error(where, f"{tag} Afiş geçerli bir WebP dosyası değil: {expected_poster}")
            elif size != (POSTER_W, POSTER_H):
                rep.error(where, f"{tag} Afiş {size[0]}x{size[1]}; tam {POSTER_W}x{POSTER_H} olmalı.")
            if nbytes >= POSTER_MAX_BYTES:
                rep.error(where, f"{tag} Afiş {nbytes // 1024} KB; 150 KB'tan küçük olmalı.")

        if key not in ORIGINAL_KEYS and poster_sources is not None:
            if f"assets/images/posters/{key}.webp" not in poster_sources:
                rep.error(where, f"{tag} {POSTER_SOURCES_MD} içinde bu afişin kaynak satırı yok.")

    # İlk 20 film değiştirilmemeli.
    for key, title, director, year, runtime, fmt in ORIGINAL_FILMS:
        if key not in films:
            rep.error(FILMS_CSV, f"[{key}] Mevcut 20 filmden biri silinmiş ya da anahtarı değişmiş. Geri koy.")
            continue
        line, r = films[key]
        expected = {"title": title, "director": director, "year": str(year),
                    "runtime": str(runtime), "format": fmt}
        for col, val in expected.items():
            if r[col] != val:
                rep.error(f"{FILMS_CSV}:{line}", f"[{key}] Mevcut filmin '{col}' alanı değiştirilmiş "
                          f"('{r[col]}', olması gereken '{val}'). Mevcut 20 filme dokunma.")
    return films


def check_profiles(rows, rep: Report):
    profiles = {}
    for line, r in rows:
        where = f"{PROFILES_CSV}:{line}"
        key = r["seed_key"]
        tag = f"[{key or '?'}]"
        if not key:
            rep.error(where, "seed_key boş.")
            continue
        if key in profiles:
            rep.error(where, f"{tag} seed_key tekrar ediyor (ilk geçtiği satır {profiles[key][0]}).")
            continue

        raw = [r[e] for e in EMOTIONS]
        if all(v == "" for v in raw):
            rep.error(where, f"{tag} Profil doldurulmamış (15 duygu hücresi boş).")
            profiles[key] = (line, None)
            continue

        values = {}
        ok = True
        for e in EMOTIONS:
            v = r[e]
            n = parse_int(v)
            if v == "":
                rep.error(where, f"{tag} '{e}' boş; kullanılmayan duygu için 0 yaz.")
                ok = False
            elif n is None or n < 0:
                rep.error(where, f"{tag} '{e}' = '{v}' geçersiz; 0 ya da pozitif tam sayı olmalı.")
                ok = False
            elif n % 5 != 0:
                rep.error(where, f"{tag} '{e}' = {n}; değerler 5'in katı olmalı.")
                ok = False
            values[e] = n if n is not None and n >= 0 else 0
        total = sum(values.values())
        if total != 100:
            rep.error(where, f"{tag} Duygu toplamı {total}, 100 olmalı.")
            ok = False
        nonzero = sum(1 for v in values.values() if v > 0)
        if not 1 <= nonzero <= 5:
            rep.error(where, f"{tag} {nonzero} duygu sıfırdan büyük; en az 1, en fazla 5 olmalı.")
            ok = False

        rat = r["rationale"]
        if not rat:
            rep.error(where, f"{tag} rationale (gerekçe) boş.")
        else:
            if not RATIONALE_MIN <= len(rat) <= RATIONALE_MAX:
                rep.error(where, f"{tag} Gerekçe {len(rat)} karakter; {RATIONALE_MIN}-{RATIONALE_MAX} arası olmalı.")
            if "\n" in rat or "\r" in rat:
                rep.error(where, f"{tag} Gerekçe tek satır olmalı.")
            for pat, label in FORBIDDEN_RATIONALE:
                if pat.search(rat):
                    rep.error(where, f"{tag} Gerekçede yasak ifade: '{label}'. Bu örnek veridir; "
                              "gerçek kullanıcı/topluluk verisi ima etme.")

        if key in CALIBRATION:
            exp = CALIBRATION[key]
            if any(values.get(e, 0) != exp.get(e, 0) for e in EMOTIONS):
                rep.error(where, f"{tag} Kalibrasyon örneği değiştirilmiş. Bu satıra dokunma.")

        profiles[key] = (line, values if ok else None)
    return profiles


def js_distance(p: dict, q: dict) -> float:
    pv = [p[e] / 100 for e in EMOTIONS]
    qv = [q[e] / 100 for e in EMOTIONS]
    m = [(a + b) / 2 for a, b in zip(pv, qv)]

    def kl(a, b):
        return sum(x * math.log2(x / y) for x, y in zip(a, b) if x > 0)

    return math.sqrt(max(0.0, (kl(pv, m) + kl(qv, m)) / 2))


def show_film(key, films, profiles, valid, rep: Report, repo_root: Path) -> None:
    print(f"\nFİLM [{key}]")
    if key not in films:
        print(f"  {FILMS_CSV}: bulunamadı")
    else:
        line, r = films[key]
        print(f"  {FILMS_CSV}:{line}  {r['title']} ({r['year']}), {r['director']}, "
              f"{r['runtime']} dk, format: {r['format'] or '(boş)'}")
        poster = repo_root / f"assets/images/posters/{key}.webp"
        if poster.exists():
            size = webp_size(poster)
            dims = f"{size[0]}x{size[1]}" if size else "WebP değil"
            print(f"  Afiş: assets/images/posters/{key}.webp  {dims}, {poster.stat().st_size // 1024} KB")
        else:
            print(f"  Afiş: assets/images/posters/{key}.webp  YOK")
    if key not in profiles:
        print(f"  {PROFILES_CSV}: bulunamadı")
    else:
        line, _ = profiles[key]
        print(f"  {PROFILES_CSV}:{line}")
    if key in valid:
        v = valid[key]
        parts = [f"{e} {v[e]}" for e in sorted(EMOTIONS, key=lambda e: -v[e]) if v[e] > 0]
        print(f"  Profil: {' · '.join(parts)}  (toplam {sum(v.values())}, {len(parts)} duygu)")
        others = sorted((js_distance(v, valid[k]), k) for k in valid if k != key)
        near = ", ".join(f"{films[k][1]['title']} {d:.3f}" for d, k in others[:3])
        print(f"  En yakın 3 film: {near}")
    mine = [e for e in rep.errors if f"[{key}]" in e]
    print(f"  Bu filmin hataları: {len(mine)}" + ("" if mine else " (OK)"))
    for e in mine:
        print("    " + e)


def main(argv=None) -> int:
    try:
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    except AttributeError:
        pass

    ap = argparse.ArgumentParser(description="SceneTrace referans profil doğrulayıcı")
    ap.add_argument("--stage", choices=["sample", "final"], required=True,
                    help="sample: 5'lik erken örnek (25 film). final: tam teslim (100 film).")
    ap.add_argument("--expected", type=int,
                    help="Beklenen toplam film sayısı (varsayılan: sample=25, final=100). "
                         "Yedek planda final için 60-100 arası.")
    ap.add_argument("--show", metavar="SEED_KEY",
                    help="Tek bir filmin kontrol özetini yazdır (ör. --show zodiac).")
    ap.add_argument("--dir", type=Path, default=HERE,
                    help="CSV dosyalarının klasörü (varsayılan: bu betiğin klasörü).")
    ap.add_argument("--repo-root", type=Path, default=REPO_ROOT,
                    help="Afiş yollarının çözüleceği repo kökü (varsayılan: otomatik).")
    args = ap.parse_args(argv)

    expected = args.expected or (25 if args.stage == "sample" else 100)
    rep = Report()
    if args.stage == "final" and not 60 <= expected <= 100:
        rep.error("--expected", f"final aşamasında film sayısı 60-100 arası olmalı (verilen {expected}).")
    fallback = args.stage == "final" and expected < 100

    sources_path = args.dir / POSTER_SOURCES_MD
    poster_sources = sources_path.read_text(encoding="utf-8-sig") if sources_path.exists() else None

    film_rows = read_csv(args.dir / FILMS_CSV, FILM_COLUMNS, rep)
    prof_rows = read_csv(args.dir / PROFILES_CSV, PROFILE_COLUMNS, rep)

    films = check_films(film_rows, rep, args.repo_root, poster_sources) if film_rows is not None else {}
    profiles = check_profiles(prof_rows, rep) if prof_rows is not None else {}

    new_keys = [k for k in films if k not in ORIGINAL_KEYS]
    if new_keys and poster_sources is None:
        rep.error(POSTER_SOURCES_MD, "Dosya yok. Yeni afişlerin kaynak tablosunu bu dosyaya yaz (ROADMAP §8.4).")

    if film_rows is not None and prof_rows is not None:
        for k in films:
            if k not in profiles:
                rep.error(f"{FILMS_CSV}:{films[k][0]}", f"[{k}] {PROFILES_CSV} içinde bu film yok.")
        for k in profiles:
            if k not in films:
                rep.error(f"{PROFILES_CSV}:{profiles[k][0]}", f"[{k}] {FILMS_CSV} içinde bu film yok.")
        if len(films) != expected:
            rep.error(FILMS_CSV, f"{len(films)} film var, bu aşamada {expected} olmalı.")
        if len(profiles) != expected:
            rep.error(PROFILES_CSV, f"{len(profiles)} profil var, bu aşamada {expected} olmalı.")

    valid = {k: v for k, (_, v) in profiles.items() if v is not None and k in films}

    if args.stage == "final":
        # Duygu kapsamı (ROADMAP §5.4)
        top_count, used_count = Counter(), Counter()
        for v in valid.values():
            mx = max(v.values())
            for e in EMOTIONS:
                if v[e] > 0:
                    used_count[e] += 1
                if v[e] == mx:
                    top_count[e] += 1
        for e in EMOTIONS:
            if top_count[e] < 2:
                rep.error("[kapsam]", f"'{e}' {top_count[e]} filmde baskın; en az 2 filmde baskın olmalı.")
            if used_count[e] < 5:
                rep.error("[kapsam]", f"'{e}' {used_count[e]} filmde kullanılmış; en az 5 filmde > 0 olmalı.")

        # Yönetmen grupları (ROADMAP §5.3)
        directors = Counter(r["director"] for _, r in films.values())
        for name in ("David Fincher", "Denis Villeneuve"):
            if directors[name] < 3:
                rep.error("[yönetmen]", f"{name}: {directors[name]} film; en az 3 olmalı.")
        need_groups = 1 if fallback else 3
        groups = [d for d, c in directors.items()
                  if c >= 3 and d not in ("David Fincher", "Denis Villeneuve", "Christopher Nolan")]
        if len(groups) < need_groups:
            rep.error("[yönetmen]", f"Fincher/Villeneuve/Nolan dışında 3+ filmli {len(groups)} yönetmen var; "
                      f"en az {need_groups} olmalı.")
        for d, c in directors.items():
            if c > MAX_PER_DIRECTOR:
                rep.error("[yönetmen]", f"{d}: {c} film; en fazla {MAX_PER_DIRECTOR} olabilir.")

        # Yıl kotaları (ROADMAP §5.2) — sadece yeni filmler
        new_years = [parse_int(films[k][1]["year"]) for k in new_keys]
        new_years = [y for y in new_years if y is not None]
        q_old = 5 if fallback else 10
        q_new = 8 if fallback else 15
        old_n = sum(1 for y in new_years if y < 1980)
        recent_n = sum(1 for y in new_years if y >= 2015)
        if old_n < q_old:
            rep.error("[kota]", f"Yeni filmlerden {old_n} tanesi 1980 öncesi; en az {q_old} olmalı.")
        if recent_n < q_new:
            rep.error("[kota]", f"Yeni filmlerden {recent_n} tanesi 2015 ve sonrası; en az {q_new} olmalı.")

    # Bilgi: en benzer / en farklı çiftler
    print(f"Aşama: {args.stage} · beklenen film: {expected}"
          + (" · YEDEK PLAN" if fallback else ""))
    print(f"Okunan: {len(films)} film, {len(profiles)} profil, {len(valid)} geçerli profil.")
    if len(valid) >= 2:
        titles = {k: films[k][1]["title"] for k in valid}
        pairs = sorted((js_distance(valid[a], valid[b]), a, b)
                       for a, b in itertools.combinations(sorted(valid), 2))
        n = min(10, len(pairs))
        print(f"\nBİLGİ En benzer {n} çift (Jensen–Shannon uzaklığı, 0 = aynı):")
        for d, a, b in pairs[:n]:
            print(f"  {d:.3f}  {titles[a]}  <->  {titles[b]}")
        print(f"BİLGİ En farklı {n} çift (1 = tamamen farklı):")
        for d, a, b in pairs[::-1][:n]:
            print(f"  {d:.3f}  {titles[a]}  <->  {titles[b]}")

    if args.show:
        show_film(args.show, films, profiles, valid, rep, args.repo_root)

    print()
    for e in rep.errors:
        print(e)
    if rep.errors:
        print(f"\n{len(rep.errors)} HATA. Teslim etmeden önce düzelt.")
        return 1
    print("HATA YOK")
    return 0


if __name__ == "__main__":
    sys.exit(main())
