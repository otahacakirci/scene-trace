# İş Paketi: 100 Film + Referans Duygu Profilleri

**Proje:** SceneTrace (Flutter + sqflite, çevrimdışı film sahnesi günlüğü)
**İsteyen / onaylayan:** Ferhat Sevdalı
**Klasör:** `docs/tasks/reference-profiles/`
**Yapacak kişi:** Osman Taha Çakırcı (dal: `dev/osman`)
**Durum:** Ferhat tarafından onaylandı (2026-12-10).

> Bu belgeyi bir yapay zekâ ile birlikte kullanıyorsan, belgenin **tamamını** ona ver. Kurallar ölçülebilir yazıldı; "bence uygun" diye yorumlanacak bir yer yok. Bir kural belirsiz geliyorsa tahmin etme, Ferhat'a sor.

---

## 0. Özet (30 saniyede)

1. Kataloğu **20 → 100 filme** çıkar: 80 yeni film ekle (`films.csv` + afiş).
2. **100 filmin hepsine** (eski 20 dahil) bir "referans duygu profili" yaz (`reference_profiles.csv`).
3. **İlk 5 yeni filmi** önce gönder → **DUR** → Ferhat hemen bakar ve onaylar → kalan 75'e geç.
4. Her filmi §7'deki **uçtan uca örneğin formatıyla birebir** ekle.
5. `validate.py` hatasız geçmeden teslim etme. **Bitirdiğin an** PR linkini Ferhat'a WhatsApp'tan at.
6. Kod dosyalarına (`lib/`) dokunma. Birleştirmeyi Ferhat yapacak.

| Teslim | Tarih |
| --- | --- |
| Başlangıç | **Bugün, 2026-12-10**, zip eline geçer geçmez |
| 5 filmlik erken örnek (PR) | 5 film hazır olur olmaz (başladıktan sonra yaklaşık 20–30 dakika). Ferhat hemen bakar. |
| Durum bildirimi (§4.1) | Başladıktan **1,5 saat** sonra |
| 100 filmin tamamı (aynı PR'a ek commit) | **Bugün, başladıktan sonra en geç 2 saat içinde.** Yarına kalmaz. Bitirdiğin an Ferhat'a gönder. |
| Demo | 2026-12-12 / 13 |

---

## 1. Amaç ve bağlam

SceneTrace'te kullanıcı izlediği filmlerden sahne kaydeder ve her sahneye **1 birincil + 0–4 ek duygu etiketi** verir. Ferhat "Film Comparison" özelliğini yazıyor: filmler, kullanıcının sahnelerinden çıkan **duygu dağılımına** göre karşılaştırılıyor (Jensen–Shannon benzerliği).

Sorun: Kullanıcı bir filmden 1–2 sahne kaydettiğinde profil yanıltıcı olur ("%100 Heartbreaking"). Çözüm: her film için uygulamaya gömülü, sabit bir **referans duygu profili**. Bu profil iki iş görecek:

1. **Yumuşatmada öncül (prior):** Az sahneli filmlerde kullanıcının verisi bu profile doğru çekilir.
2. **"Duygusal olarak benzer filmler" önerisi:** Kullanıcının sevdiği filmin profiline en yakın filmler önerilir. Bu yüzden 100 film gerekiyor: 20 filmde öneri listesi çok kısa kalıyor.

**Dürüstlük kuralı:** Bu veriler uygulamada **"Reference profile (sample data)"** diye etiketlenecek. Hiçbir yerde "diğer kullanıcıların verisi", "topluluk ortalaması", "X kişi böyle hissetti" gibi sunulmayacak. Uygulama çevrimdışı ve hesapsız; gerçek kullanıcı verisi yok. Senin yazdığın gerekçe (`rationale`) de bu dili kullanmalı (bkz. §6.5).

---

## 2. Teslim edilecekler

Bu klasör sana zip olarak geldi. Kendi dalında repoya **`docs/tasks/reference-profiles/`** olarak koy (adım 1). Klasördeki `ROADMAP.md`, `validate.py`, `MESSAGE.md` dosyalarını **değiştirme**, ama klasörle birlikte commit et.

Hepsi bu klasörde veya mevcut afiş klasöründe:

| # | Dosya | Ne yapacaksın |
| --- | --- | --- |
| 1 | `docs/tasks/reference-profiles/films.csv` | 20 satır hazır. **80 satır ekle.** İlk 20 satıra dokunma. |
| 2 | `docs/tasks/reference-profiles/reference_profiles.csv` | 20 satır var (3'ü örnek olarak dolu). **17 eski satırı doldur, 80 yeni satır ekle.** 3 örnek satıra dokunma. |
| 3 | `assets/images/posters/<seed_key>.webp` | 80 yeni afiş. |
| 4 | `docs/tasks/reference-profiles/poster-sources.md` | 80 yeni afişin kaynak tablosu (yeni dosya, §9.4). |
| 5 | PR açıklaması | Benzer/zıt çift listesi + doğrulama çıktısı (§10). |

**Dokunmayacağın:** `docs/data/image-sources.md` (Ferhat birleştirirken taşıyacak), `lib/` altındaki her şey (§11).

### 2.1 `films.csv` formatı

- Kodlama **UTF-8**, ayırıcı virgül, ilk satır başlık. Excel kullanıyorsan "CSV UTF-8" olarak kaydet.
- İçinde virgül olan alanı çift tırnağa al: `"Crouching Tiger, Hidden Dragon"`.

| Sütun | Kural | Örnek |
| --- | --- | --- |
| `seed_key` | §8'deki kural | `zodiac` |
| `title` | İngilizce Wikipedia makalesindeki başlık, parantezsiz | `Zodiac` |
| `director` | Wikipedia'daki yazım. İki yönetmen: `A & B` | `David Fincher` |
| `year` | İlk gösterim yılı (Wikipedia bilgi kutusu, "Release date"in en erkeni) | `2007` |
| `runtime` | Dakika, tam sayı (Wikipedia bilgi kutusu "Running time") | `157` |
| `format` | En-boy oranı `X.XX:1` biçiminde. **Doğrulayamadıysan boş bırak.** Uydurma. | `2.39:1` veya boş |
| `poster_file` | `assets/images/posters/<seed_key>.webp` | `assets/images/posters/zodiac.webp` |
| `source_url` | Yıl, süre ve yönetmeni doğruladığın sayfa (tercihen İngilizce Wikipedia) | `https://en.wikipedia.org/wiki/Zodiac_(film)` |

### 2.2 `reference_profiles.csv` formatı

Başlık satırı (birebir, bu sırayla):

```
seed_key,Goosebumps,Melancholic,Heartbreaking,Shocking,Nostalgic,Tense,Mind-blowing,Bittersweet,Inspiring,Joyful,Romantic,Unsettling,Peaceful,Awe,Fear,rationale
```

- 15 duygu hücresinin **her biri** tam sayı. Kullanılmayan duygu için **`0` yaz**, boş bırakma.
- `rationale`: tek satır, İngilizce, 40–200 karakter (§6.5).

Örnek satır:

```
se7en,0,5,0,20,0,30,0,0,0,0,0,35,0,0,10,"Dread builds through grim, rain-soaked investigation; the ending lands as a shock rather than a release."
```

---

## 3. İş sırası (adım adım)

| Adım | Yapılacak | Bitti sayılır |
| --- | --- | --- |
| 1 | Repoyu güncelle: `git checkout main` → `git pull` → `git checkout -b dev/osman`. Zip'i aç; içindeki `reference-profiles` klasörünü `docs/tasks/reference-profiles/` olarak koy (`docs/tasks/` yoksa oluştur). | `docs/tasks/reference-profiles/ROADMAP.md` var. `python docs/tasks/reference-profiles/validate.py --stage sample` çalışıyor (bu aşamada hata vermesi normal). |
| 2 | Bu belgeyi baştan sona oku. Kalibrasyon örneklerini (§6.6) ve **uçtan uca örneği (§7)** incele. | — |
| 3 | **80 filmlik aday listesini** çıkar (§5 kriterleri). Sadece başlık + yönetmen + yıl. | Liste §5.2 kotalarını tutuyor. |
| 4 | Listeden **5 film** seç: en az 3 farklı yönetmen, en az 1'i ABD dışı. | — |
| 5 | Bu 5 film için §7'deki A–E adımlarını uygula: bilgi (§9) + profil (§6) + afiş (§9.4) + kaynak satırı + `--show` kontrolü. Ayrıca **eski 20 filmin 17 boş profilini** doldur. | — |
| 6 | `python docs/tasks/reference-profiles/validate.py --stage sample` → **0 hata**. | Çıktı "HATA YOK" diyor. |
| 7 | Commit + push + PR aç (§10). PR başlığı: `data: reference profiles — sample (5 films)`. | PR linkini Ferhat'a WhatsApp'tan hemen attın. |
| **8** | **🛑 DUR. Ferhat'ın onayını bekle** (hızlı kontrol; Ferhat örnek gelir gelmez bakacak). Beklerken kalan 75 filmin **bilgisini (`films.csv`) ve afişlerini** hazırlayabilirsin ama **profillerini yazma.** Ferhat'ın düzeltmesi tüm profilleri etkileyebilir. | Ferhat PR'a "örnek onaylandı" yazdı. |
| 9 | Ferhat'ın düzeltmelerini 25 satıra uygula. Kalan 75 filmi aynı şekilde ekle. 10'arlı gruplar halinde çalış; her grup sonunda `validate.py --stage sample --expected <o anki sayı>` çalıştır. | — |
| 10 | `python docs/tasks/reference-profiles/validate.py --stage final` → **0 hata**. | Çıktı "HATA YOK" diyor. |
| 11 | §12 kontrol listesini tek tek işaretle. Aynı PR'a commit + push. PR başlığını `data: reference profiles — 100 films` yap. **Bitirdiğin an** PR linkini Ferhat'a WhatsApp'tan at; bekletme. | — |

---

## 4. 🛑 DUR NOKTASI — Erken örnek teslimi

**İlk 5 yeni film (bilgi + profil + afiş) ve eski 17 profil, diğer 75 filmden ÖNCE gönderilir. Ferhat "onaylandı" demeden adım 9'a geçilmez.**

Neden: Profil yazma tarzındaki bir hata (ör. tür adına göre puanlama, çok dağınık profiller) 100 filmde tekrar ederse hepsini yeniden yazmak gerekir. 5 filmde düzeltmek 10 dakika sürer.

Örnek aşamasında beklenen sayı: **20 eski + 5 yeni = 25 film**, 25 dolu profil, 25 afiş.

### 4.1 Yedek plan (60 film)

Başladıktan **1,5 saat sonra** kaç filmin bittiğini Ferhat'a yaz. 2 saatte 100'e ulaşamayacaksan **yedek plana geçme kararını Ferhat verir** (sen kendiliğinden geçme). Yedek planda:

- Toplam **en az 60 film** (20 eski + en az 40 yeni). 60 ile 100 arasındaki her sayı kabul.
- §5.2 kotalarının her biri **yarıya** iner, yukarı yuvarlanır (ör. 15 → 8, 5 → 3).
- §5.3'te Fincher ve Villeneuve kuralı aynı kalır; "en az 3 yönetmen daha" kuralı **en az 1 yönetmen** olur.
- §5.4 (duygu kapsamı) ve §6 (profil kuralları) **aynen** geçerli.
- Kontrol: `python docs/tasks/reference-profiles/validate.py --stage final --expected <film sayısı>`.
- Filmler yarım kalmaz: bir film ya bilgi + profil + afiş + kaynak satırıyla tam eklenir ya da hiç eklenmez.

---

## 5. Film seçme kriterleri

### 5.1 Genel kurallar

1. **Tanınmış film:** IMDb'de 100.000'den fazla oy **veya** büyük bir ödül (Oscar, Cannes Altın Palmiye, Venedik Altın Aslan, Berlin Altın Ayı) almış/aday olmuş. Türk filmleri için 20.000 oy yeterli. Hocanın ve sınıfın tanıyacağı filmler.
2. **Uzun metraj:** süre 60 dakika ve üstü. Dizi, mini dizi, kısa film yok.
3. **Tekrar yok:** Mevcut 20 filmden hiçbiri, aynı filmin farklı versiyonu (ör. "director's cut") da yok. Aynı serinin en fazla 2 filmi.
4. **Afişi bulunabilir** olmalı (§9.4). Bulunamazsa o filmi seçme, başkasını seç.

### 5.2 Kotalar (80 yeni film için, ölçülebilir)

| Kota | En az |
| --- | --- |
| 1980 öncesi yayınlanmış | 10 film |
| 2015 ve sonrası yayınlanmış | 15 film |
| Ana dili İngilizce olmayan film (ör. Türkçe, Japonca, Korece, Fransızca, İspanyolca) | 15 film |
| Türk filmi | 3 film (ör. Nuri Bilge Ceylan, Çağan Irmak, Yılmaz Erdoğan) |
| Animasyon | 5 film |
| Komedi ağırlıklı (izleyicinin baskın hissi Joyful) | 6 film |
| Korku ağırlıklı (baskın his Fear veya Unsettling) | 6 film |
| Romantik ağırlıklı (baskın his Romantic) | 5 film |

### 5.3 Yönetmen grupları

Benzer filmleri "aynı yönetmen" üzerinden test edebilmek için, **100 filmin toplamında**:

- **David Fincher** en az 3 film (şu an 2: Fight Club, Se7en) → en az 1 ekle (ör. Zodiac, Gone Girl, The Social Network).
- **Denis Villeneuve** en az 3 film (şu an 1: Blade Runner 2049) → en az 2 ekle (ör. Arrival, Prisoners, Sicario, Dune).
- Fincher, Villeneuve ve Nolan dışında **en az 3 yönetmen daha**, her biri **en az 3 filmle** (toplam 100 içinde; eski 20'deki filmleri de sayılır) (ör. Hayao Miyazaki, Stanley Kubrick, Quentin Tarantino, Martin Scorsese, Nuri Bilge Ceylan, Wes Anderson).
- Christopher Nolan'ın zaten 4 filmi var; en fazla 2 tane daha ekle.
- Tek bir yönetmenin toplamda en fazla 6 filmi olabilir.

### 5.4 Duygu kapsamı (`validate.py --stage final` bunu kontrol eder)

- 15 duygunun **her biri en az 2 filmde baskın duygu** (en yüksek puan) olmalı.
- 15 duygunun **her biri en az 5 filmde sıfırdan büyük** olmalı.

Zor duygular için fikir: Peaceful (Miyazaki, *Paterson*, *Perfect Days*), Romantic (*Before Sunrise*, *In the Mood for Love*), Fear (*The Shining*, *Hereditary*), Nostalgic (*Cinema Paradiso*, *Stand by Me*), Awe (*2001: A Space Odyssey*, *Arrival*).

### 5.5 Bilinçli benzer ve zıt çiftler (demo için)

Demoda "benzer filmler" önerisinin anlamlı görünmesi gerekiyor. PR açıklamasına yaz:

- **En az 5 benzer çift:** duygu profili bilerek birbirine yakın yazılmış iki film (ör. *Zodiac* ↔ *Se7en*, *Arrival* ↔ *Interstellar*).
- **En az 5 zıt çift:** profili bilerek uzak yazılmış iki film (ör. *Paddington 2* ↔ *Hereditary*).

`validate.py` sonunda en benzer ve en farklı 10 çifti yazdırır; listen bu çıktıyla tutarlı olmalı. Tutarlı değilse profilleri gözden geçir.

---

## 6. Profil kuralları

### 6.1 Duygular (15 tane, birebir bu yazımla)

Kaynak: `lib/src/data/seed_data.dart` içindeki `_tags`. **Çevirme, yeniden adlandırma, yeni duygu ekleme yok.** Büyük/küçük harf ve tire dahil aynı: `Mind-blowing` (doğru), `Mind-Blowing` / `Mindblowing` / `mind-blowing` (yanlış).

| Duygu | Bu profilde ne demek | Ayırt et |
| --- | --- | --- |
| Goosebumps | Tüylerin diken diken olduğu doruk anlar (müzik + görüntü + an) | Awe sürekli hayranlık; Goosebumps anlık doruk |
| Melancholic | Sessiz, uzun süren hüzün; yalnızlık, kayıp duygusu | Heartbreaking'den daha yumuşak ve yayvan |
| Heartbreaking | Yüreği burkan, ağlatan somut kayıp ya da acı | — |
| Shocking | Beklenmedik, sarsan olay veya sürpriz (twist dahil) | Fear korku; Shocking ani sarsıntı |
| Nostalgic | Geçmişe, çocukluğa, kaybolmuş bir döneme özlem | — |
| Tense | Gerilim, heyecan, "ne olacak" baskısı | Fear'dan farkı: tehdit korkutucu olmak zorunda değil |
| Mind-blowing | Zihni zorlayan fikir, kurgu oyunu, "vay be" dedirten kavram | Shocking duygusal; Mind-blowing düşünsel |
| Bittersweet | Mutluluk ve hüznün aynı anda olduğu, buruk son ya da ilişki | — |
| Inspiring | İlham veren, azim ve umut aşılayan | — |
| Joyful | Neşe, eğlence, kahkaha (komedi filmlerinin ana duygusu) | — |
| Romantic | Aşk, çekim, ilişkinin sıcaklığı | — |
| Unsettling | Rahatsız eden, tedirgin eden, "bir şeyler yanlış" hissi | Fear'dan daha sinsi, sürekli |
| Peaceful | Sakinlik, huzur, dinginlik | — |
| Awe | Ölçek, güzellik veya ihtişam karşısında hayranlık | — |
| Fear | Doğrudan korku, dehşet (korku filmlerinin ana duygusu) | — |

### 6.2 Sayısal kurallar (`validate.py` hepsini kontrol eder)

1. Her satırın 15 duygu toplamı **tam 100**.
2. Her değer **0 veya 5'in katı** (5, 10, 15, …, 100). Negatif yok, ondalık yok.
3. Her filmde **en az 1, en fazla 5** duygu sıfırdan büyük.
4. Öneri (zorunlu değil): baskın duygu genelde 30–50 arası. Tek duygulu (`100`) profil sadece film gerçekten tek bir histen ibaretse.

### 6.3 Sorulacak tek soru

> **"Ortalama bir izleyici bu filmi izlerken ne hisseder?"**

- **Tür (genre) yazılmaz, tür duyguya çevrilir.** Komedi → Joyful, korku → Fear/Unsettling, gerilim → Tense, romantik → Romantic, dram → hangi dram olduğuna göre Heartbreaking/Melancholic/Bittersweet.
- Filmin **konusunu** değil **etkisini** puanla. Savaş filmi otomatik olarak Tense değildir; izleyiciye yaşattığı şey Heartbreaking olabilir.
- Tek bir sahne için değil, **filmin bütünü** için düşün. Akılda kalan 1 şok sahnesi Shocking'e 10–20 verir, 50 vermez.
- Kendi kişisel tepkin değil, **ortalama izleyici**. Emin değilsen IMDb/Letterboxd yorumlarında en sık geçen hislere bak.

### 6.4 Puan dağıtma yöntemi

1. Filmi düşün, akla gelen duyguları 15'lik listeden seç (en fazla 5).
2. En güçlüyü baskın yap; diğerlerini güce göre sırala.
3. 100 puanı dağıt: önce kabaca (ör. 40/25/20/15), sonra 5'e yuvarla, toplamı 100'e tamamla.
4. Kontrol: "Baskın duyguyu bir arkadaşa söylesem 'evet, o film öyle' der mi?" Demezse baştan.

### 6.5 Gerekçe (`rationale`) kuralları

- Tek satır, **İngilizce**, 40–200 karakter, satır sonu yok.
- Filmin **izleyiciye ne hissettirdiğini** anlatır; tür adı veya konu özeti değil.
- Spoiler verme: son sahneyi, katili, twist'i açıkça yazma.
- **Yasak ifadeler:** "users", "viewers rated", "community", "people felt", "%X of", "on average viewers" gibi gerçek kullanıcı verisi ima eden her şey. Bu bir **örnek veridir**, editör yorumudur.
- Doğru: `Quiet loneliness and longing, with a final image that feels both hopeful and sad.`
- Yanlış: `Drama, sci-fi.` (tür) · `80% of viewers felt sad.` (sahte veri) · `Cobb's totem keeps spinning at the end.` (spoiler)

### 6.6 Kalibrasyon örnekleri (Ferhat tarafından dolduruldu, dokunma)

Bu 3 satır `reference_profiles.csv`'de hazır. Tarzını bunlara göre ayarla.

| Film | Profil | Gerekçe |
| --- | --- | --- |
| **Interstellar** | Awe 30 · Heartbreaking 25 · Goosebumps 20 · Tense 15 · Mind-blowing 10 | Cosmic scale and a father–daughter separation across time; the docking and message scenes give real chills. |
| **The Grand Budapest Hotel** | Joyful 40 · Nostalgic 30 · Bittersweet 20 · Tense 10 | Playful, fast comedy wrapped in longing for a vanished era, with a quietly sad frame story. |
| **Se7en** | Unsettling 35 · Tense 30 · Shocking 20 · Fear 10 · Melancholic 5 | Dread builds through grim, rain-soaked investigation; the ending lands as a shock rather than a release. |

Neden böyle:
- **Interstellar** bir bilimkurgu ama "Mind-blowing" baskın değil: izleyicinin akılda tuttuğu şey ölçek (Awe) ve baba-kız ayrılığı (Heartbreaking). Kavramsal kısım 10 ile yeterli.
- **Grand Budapest** bir komedi → Joyful baskın. Ama filmi diğer komedilerden ayıran şey Nostalgic + Bittersweet; bunlar olmasa profil her komediyle aynı çıkardı.
- **Se7en** "polisiye" diye Tense'e yığılmadı: filmin asıl hissi rahatsızlık (Unsettling). Fear 10 — korku filmi değil ama yer yer korkutuyor.

Kötü örnek (yapma):

```
inception,0,0,0,0,0,0,100,0,0,0,0,0,0,0,0,"Mind-bending sci-fi."
```
Neden kötü: Tür adından tek duygu çıkarılmış. Filmin gerilimi (Tense), görsel ihtişamı (Awe) ve finaldeki duygusal yükü yok. Bu profil öneri motorunda Inception'ı hiçbir filme benzetmez.

---

## 7. Uçtan uca örnek: bir filmi baştan sona ekleme (Zodiac)

> **Bu formatı birebir kopyala.** Dosyalar otomatik olarak okunup uygulamaya aktarılacak. Sütun adı, sütun sırası, virgül, tırnak ve dosya yolu bu örnekten farklı olursa aktarım bozulur. Her yeni film için aşağıdaki 5 adımın hepsi yapılır; adımlardan biri eksik kalan film eklenmemiş sayılır.

Bu örnek gerçek verilerle hazırlandı (Wikipedia, 2026-12-10). İstersen Zodiac'ı 80 filmden biri olarak aynen kullanabilirsin (§5.3 Fincher kuralını da karşılar).

### 7.1 Adım A — Film bilgisi → `films.csv`

Düşünce adımları:
1. `https://en.wikipedia.org/wiki/Zodiac_(film)` sayfasını aç, sağdaki bilgi kutusuna bak.
2. Başlık: bilgi kutusunun başlığı **Zodiac** (makale adındaki "(film)" yazılmaz).
3. Yönetmen: "Directed by" → **David Fincher**.
4. Yıl: "Release dates" içinde en erken tarih 28 Şubat 2007 (New York) → **2007**.
5. Süre: "Running time" → **157 minutes** → `157`.
6. Format: Wikipedia'da en-boy oranı yazmıyor; IMDb teknik sayfası açılamadı → **boş bırakılır**. (Tahmin edilmez. Bildiğini düşünsen bile kaynağında görmediysen boş.)
7. `seed_key`: başlık küçük harf → `zodiac` (§8).

Eklenecek satır (dosyanın sonuna, tek satır):

```
zodiac,Zodiac,David Fincher,2007,157,,assets/images/posters/zodiac.webp,https://en.wikipedia.org/wiki/Zodiac_(film)
```

Dikkat: `format` boş olduğu için `157` ile `assets/...` arasında **iki virgül yan yana** (`157,,assets`). Bu boş hücre demektir; silme.

### 7.2 Adım B — Duygu profili → `reference_profiles.csv`

Düşünce adımları (§6.3 sorusu: "Ortalama bir izleyici bu filmde ne hisseder?"):
1. Akla gelen hisler: uzun süren gerilim, karanlık ve rahatsız edici atmosfer, takıntının karakterleri yıpratması, birkaç gerçekten korkutucu sahne, birkaç ani sarsıntı.
2. 15'lik listeye çevir: **Tense**, **Unsettling**, **Melancholic** (takıntı ve yıpranma), **Fear**, **Shocking**. 5 duygu; sınırın içinde.
3. Baskın: film boyunca en sürekli his gerilim → **Tense 30**. Hemen ardından rahatsızlık → **Unsettling 25**.
4. Kalanlar: yıpranma hissi filmin ikinci yarısını taşıyor → **Melancholic 20**; korku birkaç sahneyle sınırlı → **Fear 15**; şok anları daha az → **Shocking 10**.
5. Kontrol: 30 + 25 + 20 + 15 + 10 = **100**, hepsi 5'in katı, 5 duygu. "Tür = polisiye → Tense 100" **yapılmadı** (§6.3).
6. Karşılaştırma: Se7en'e (Unsettling 35, Tense 30, Shocking 20, Fear 10, Melancholic 5) yakın ama daha yavaş ve daha hüzünlü. Bu bilinçli bir **benzer çift** (§5.5).
7. Gerekçe: İngilizce, tek satır, 40–200 karakter, spoiler yok, "users / % / community" yok (§6.5).

Eklenecek satır (sütun sırası başlıktaki gibi: Goosebumps, Melancholic, Heartbreaking, Shocking, Nostalgic, Tense, Mind-blowing, Bittersweet, Inspiring, Joyful, Romantic, Unsettling, Peaceful, Awe, Fear, rationale):

```
zodiac,0,20,0,10,0,30,0,0,0,0,0,25,0,0,15,Slow-burn obsession and dread; a few chilling encounters and a case that consumes the people chasing it leave a lingering unease.
```

Sütun sütun okuma:

| seed_key | Goosebumps | Melancholic | Heartbreaking | Shocking | Nostalgic | Tense | Mind-blowing | Bittersweet | Inspiring | Joyful | Romantic | Unsettling | Peaceful | Awe | Fear |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| zodiac | 0 | **20** | 0 | **10** | 0 | **30** | 0 | 0 | 0 | 0 | 0 | **25** | 0 | 0 | **15** |

Gerekçede virgül varsa gerekçenin tamamını çift tırnağa al: `...,15,"Tense, slow and grim."` Bu örnekte virgül olmadığı için tırnak gerekmedi.

### 7.3 Adım C — Afiş → `assets/images/posters/zodiac.webp`

1. Wikipedia sayfasındaki afişe tıkla → "File:Zodiac2007Poster.jpg" sayfası → "Original file" bağlantısı:
   `https://upload.wikimedia.org/wikipedia/en/3/3a/Zodiac2007Poster.jpg` (260 × 382 px).
2. İndir: `poster_in/zodiac.jpg`.
3. Dönüştür (§9.4'teki betik): `python poster_convert.py poster_in/zodiac.jpg zodiac`
4. Sonuç: `assets/images/posters/zodiac.webp`, 480 × 720, 150 KB'tan küçük.

### 7.4 Adım D — Kaynak satırı → `docs/tasks/reference-profiles/poster-sources.md`

`docs/data/image-sources.md` içindeki "Film posters" tablosuyla **aynı biçim**. Bu satırları Ferhat birleştirirken `image-sources.md`'ye taşıyacak; sen `image-sources.md`'ye dokunma. Dosya yoksa önce başlık satırlarını yaz:

```markdown
| Film | Local asset | Source page | Source image |
| --- | --- | --- | --- |
| Zodiac | `assets/images/posters/zodiac.webp` | [page](<https://en.wikipedia.org/wiki/Zodiac_(film)>) | [image](<https://upload.wikimedia.org/wikipedia/en/3/3a/Zodiac2007Poster.jpg>) |
```

Bağlantıların `(<...>)` içinde yazıldığına dikkat: URL'deki parantezler (`Zodiac_(film)`) tabloyu bozmaz.

### 7.5 Adım E — Kontrol → `validate.py --show`

```
python docs/tasks/reference-profiles/validate.py --stage sample --show zodiac
```

Doğru eklenmişse çıktının ilgili kısmı (satır numarası ve "en yakın" filmler o anki verine göre değişir):

```
FİLM [zodiac]
  films.csv:22  Zodiac (2007), David Fincher, 157 dk, format: (boş)
  Afiş: assets/images/posters/zodiac.webp  480x720, 50 KB
  reference_profiles.csv:22
  Profil: Tense 30 · Unsettling 25 · Melancholic 20 · Fear 15 · Shocking 10  (toplam 100, 5 duygu)
  En yakın 3 film: Se7en 0.238, ...
  Bu filmin hataları: 0 (OK)
```

Örneğin Melancholic'i yanlışlıkla 15 yazsaydın:

```
FİLM [zodiac]
  ...
  Bu filmin hataları: 1
    HATA reference_profiles.csv:22 [zodiac] Duygu toplamı 95, 100 olmalı.
```

"Bu filmin hataları: 0 (OK)" görmeden sonraki filme geçme.

---

## 8. `seed_key` kuralı

- Sadece **küçük harf İngilizce harf, rakam ve alt çizgi**: `^[a-z0-9]+(_[a-z0-9]+)*$`. En fazla 40 karakter.
- Türkçe karakter yok: *Kış Uykusu* → `kis_uykusu`. Baştaki "the" atılır: *The Shining* → `shining`. Aynı adlı iki film varsa yıl eklenir: `dune_2021`.
- **Benzersiz**, iki CSV'de ve afiş dosya adında **birebir aynı**.
- **Mevcut 20 filmin anahtarı değişmez** (ör. `se7en`, `the_pianist`, `matrix` olduğu gibi kalır; "tutarlı olsun" diye düzeltme).

---

## 9. Film bilgisi ve afiş doğrulama

### 9.1 Kaynak kuralı

- Başlık, yönetmen, yıl, süre ve `format` **gerçek bir kaynaktan** kontrol edilir. Sıra: 1) İngilizce Wikipedia bilgi kutusu, 2) Wikipedia'da yoksa IMDb "Technical specs" sayfası.
- `source_url` sütununa **açıp baktığın** sayfanın bağlantısını yaz. Bağlantı tarayıcıda açılmalı.
- **Yapay zekânın verdiği bilgi kaynak değildir.** Yapay zekâ ile aday liste çıkarabilirsin; ama her filmin yılını, süresini ve yönetmenini sayfada **kendin** doğrula. Yapay zekâ özellikle süre ve en-boy oranını sıkça uydurur.

### 9.2 `format` (en-boy oranı)

- Wikipedia veya IMDb "Technical specs"te **tek bir** sinema oranı yazıyorsa onu `X.XX:1` biçiminde yaz (`2.39:1`, `1.85:1`, `1.37:1`, `1.66:1`, `2.20:1`).
- Birden fazla oran varsa (ör. IMAX sahneleri) veya hiç bulamadıysan **boş bırak**. Mevcut verideki `Interstellar` ve `The Dark Knight` bu yüzden boş.

### 9.3 Süre

- Wikipedia'daki süre. Birden fazla süre varsa (sinema / uzatılmış) **sinema gösterimi** süresini al.

### 9.4 Afişler

Kural kaynağı: `docs/data/image-sources.md`. Mevcut 20 afiş incelendi; standart:

| Özellik | Değer |
| --- | --- |
| Biçim | **WebP** (lossy) |
| Boyut | **tam 480 × 720 px** tuval |
| Yerleşim | Afiş en-boy oranı korunarak tuvale sığdırılır (kırpma/germe yok); boş kalan kenarlar **`#111219`** koyu renkle doldurulur |
| Kalite | WebP kalite **80** |
| Dosya boyutu | **150 KB'tan küçük** (mevcutlar 21–98 KB) |
| Yol | `assets/images/posters/<seed_key>.webp` |
| İçerik | Resmi sinema afişi (teaser/fan yapımı/DVD kapağı değil), yazısı okunur, filigransız |

Kaynak sırası: 1) İngilizce Wikipedia'daki afiş (upload.wikimedia.org), 2) impawards.com. Wikipedia afişleri genelde 250–300 px genişliğindedir; bu kabul edilir (mevcut afişlerin çoğu da böyle). impawards.com'da aynı afişin daha büyüğü varsa onu tercih et. **250 px'den dar** kaynak kullanma.

Dönüştürme (Pillow gerekir: `pip install pillow`). Kaynak görseli `poster_in/<seed_key>.jpg` olarak indir, repo kökünde çalıştır:

```python
# poster_convert.py — repoya EKLEME, kendi bilgisayarında kullan
import sys
from PIL import Image

src, key = sys.argv[1], sys.argv[2]
im = Image.open(src).convert("RGB")
im.thumbnail((480, 720), Image.LANCZOS)          # oranı koru, sığdır
canvas = Image.new("RGB", (480, 720), (0x11, 0x12, 0x19))
canvas.paste(im, ((480 - im.width) // 2, (720 - im.height) // 2))
canvas.save(f"assets/images/posters/{key}.webp", "WEBP", quality=80, method=6)
```

```
python poster_convert.py poster_in/zodiac.jpg zodiac
```

`poster_in/` klasörünü ve bu betiği **commit etme**.

**Kaynak tablosu:** Her yeni afiş için `docs/tasks/reference-profiles/poster-sources.md` dosyasına `image-sources.md` ile aynı biçimde bir satır ekle:

```markdown
| Film | Local asset | Source page | Source image |
| --- | --- | --- | --- |
| Zodiac | `assets/images/posters/zodiac.webp` | [page](<https://en.wikipedia.org/wiki/Zodiac_(film)>) | [image](<https://upload.wikimedia.org/...jpg>) |
```

**Telif uyarısı:** Afişlerin telif ve yeniden kullanım hakları **doğrulanmamıştır**. Sadece yerel üniversite demosu içindir. Uygulama mağazaya veya internete yayınlanmayacak.

---

## 10. Teslim (git)

1. Dal: `dev/osman`, **`main`'den** açılır. Başka birinin dalına commit atma.
2. Commit edilecek dosyalar **sadece**: `docs/tasks/reference-profiles/` klasörü (zip'ten gelen dosyalar + doldurduğun CSV'ler + `poster-sources.md`) ve `assets/images/posters/` altındaki **yeni** `.webp` dosyaları. İlk commit'te zip'ten gelen dosyaları değiştirmeden ekle: `docs: add reference profile task package`.
3. Commit mesajı örnekleri: `data: add 5 sample films with reference profiles`, `data: add films 26-50`.
4. PR: hedef `main`. Açıklamaya şunları yapıştır:
   - `validate.py` çıktısının son 15 satırı,
   - §5.5 benzer ve zıt çift listesi,
   - Emin olamadığın filmler (varsa) ve nedeni.
5. 5'lik örnek ve tamamı **aynı PR**'da olur; örnekten sonra yeni commit'ler aynı dala push edilir.
6. PR'ı **sen birleştirme.** Ferhat inceler; verileri kendi dalında `seed_data.dart` ve veritabanı göçüne o taşır.

---

## 11. YAPMA listesi

1. `lib/` altındaki **hiçbir** Dart dosyasını açıp değiştirme. Özellikle `lib/src/data/seed_data.dart` ve veritabanı kodu. (Birleştirmeyi Ferhat yapacak; Çağın'ın çalıştığı dosyalarla çakışma olmasın.)
2. `pubspec.yaml`, `docs/data/image-sources.md`, mevcut 20 afiş dosyası: değiştirme.
3. `films.csv`'nin **ilk 20 satırını** değiştirme (yanlış gördüğün bir bilgi varsa PR açıklamasına yaz, düzeltme).
4. Mevcut 20 filmin `seed_key`'ini değiştirme.
5. Duygu adlarını çevirme, yeniden adlandırma, büyük/küçük harfini değiştirme; 16. duygu ekleme; sütun sırasını değiştirme.
6. **Uydurma kaynak yazma.** Açmadığın bir bağlantıyı `source_url`'ye koyma. Bilmediğin `format`'ı tahmin etme (boş bırak).
7. Profili **tür adına göre** doldurma (§6.3).
8. Gerekçede gerçek kullanıcı/topluluk verisi ima etme (§6.5).
9. Ferhat onay vermeden 5'lik örnekten sonrasına geçme (§4).
10. `validate.py`'yi "geçsin diye" değiştirme. Bir kural yanlış görünüyorsa Ferhat'a sor.
11. `main` dalına doğrudan push etme, PR'ı kendin birleştirme, `git push --force` kullanma.

---

## 12. Teslim öncesi kontrol listesi

Her biri için evet demeden teslim etme:

- [ ] `python docs/tasks/reference-profiles/validate.py --stage final` (yedek planda `--expected <sayı>` ile) → **HATA YOK**.
- [ ] `films.csv`'de 100 satır, `reference_profiles.csv`'de 100 satır, `assets/images/posters/`'da 100 `.webp` (+ `placeholder_poster.png`). Yedek planda 100 yerine Ferhat'ın onayladığı sayı.
- [ ] §5.2 kotalarının her biri tutuyor (PR açıklamasında sayıları yaz).
- [ ] §5.3 yönetmen grupları tutuyor.
- [ ] Rastgele seçtiğin 5 filmin `source_url`'sini açtım; yıl, süre, yönetmen sayfayla aynı.
- [ ] Rastgele seçtiğin 5 afişi açtım; doğru film, okunur, 480×720.
- [ ] `poster-sources.md`'de 80 satır var.
- [ ] Hiçbir gerekçede "users / viewers rated / community / %" yok.
- [ ] `git diff --stat main` çıktısında `lib/` altında dosya **yok**.
- [ ] PR açıklamasında benzer/zıt çiftler ve doğrulama çıktısı var.

---

## 13. Doğrulama betiği: `validate.py`

Sadece Python standart kütüphanesi kullanır (Python 3.9+). **Repo kökünden** çalıştır:

```
python docs/tasks/reference-profiles/validate.py --stage sample     # 5'lik örnek: 25 film bekler
python docs/tasks/reference-profiles/validate.py --stage final      # tamamı: 100 film bekler
python docs/tasks/reference-profiles/validate.py --stage sample --expected 45   # ara kontrol
```

Kontrol ettikleri:

| Kontrol | Aşama |
| --- | --- |
| CSV başlıkları birebir (duygu adları dahil) | hepsi |
| `seed_key` biçimi, benzersizliği, iki dosyada eşleşmesi | hepsi |
| Film sayısı (`sample` = 25, `final` = 100, ya da `--expected N`) | hepsi |
| Zorunlu alanlar dolu (`format` hariç) | hepsi |
| Yıl 1900–2026, süre 60–240 dakika, `format` biçimi, `source_url` `https://` ile başlıyor | hepsi |
| İlk 20 film `seed_data.dart` ile aynı | hepsi |
| Profil: toplam 100, 5'in katı, 1–5 duygu, gerekçe 40–200 karakter, yasak ifadeler | hepsi |
| Afiş dosyası var, WebP, 480×720, < 150 KB | hepsi |
| Duygu kapsamı (§5.4), yönetmen grupları (§5.3) | sadece `final` |

Tek bir filmi kontrol etmek için `--show <seed_key>` ekle (örnek: §7.5).

Hatalar Türkçe ve **dosya:satır** ile yazılır:

```
HATA reference_profiles.csv:24 [zodiac] Duygu toplamı 95, 100 olmalı.
```

Son satır `HATA YOK` değilse teslim etme. Betik ayrıca en benzer ve en farklı 10 film çiftini (Jensen–Shannon) bilgi olarak yazar.

---

## 14. Soru ve iletişim

- Kuralda belirsizlik, kaynakta çelişki, afiş bulunamaması → **Ferhat'a WhatsApp'tan sor**, tahminle ilerleme.
- 5'lik örnek gönderildiğinde ve tamamı gönderildiğinde PR linkini Ferhat'a at.
