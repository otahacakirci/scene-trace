# SceneTrace — keşif testi ve kullanıcı deneyimi denetimi

**Tarih:** 7 Aralık 2026 · **Dal:** `dev/caginturan` · **Ortam:** Pixel 8 Android emülatörü, 1080×2400, yoğunluk 420; ayrı QA paketi `com.example.scene_trace.test` ve bu paketin `scene_trace.db` veritabanı.

## Kapsam ve kanıt düzeyi

Kaynak kodu değiştirilmedi; commit, push, pull, merge ve dal değişikliği yapılmadı. Üretim paketi `com.example.scene_trace` kaldırılmadı, veritabanı silinmedi. `flutter run --flavor qa`, Android build-tools 36.1.0'ın Türkçe karakterli depo yolundaki APK manifestini okuyamaması üzerine QA APK'sını derlediği hâlde üretim paketini açtı. Bu fark hemen fark edilip QA paketi açıkça `adb shell am start -n com.example.scene_trace.test/com.example.scene_trace.MainActivity` ile açıldı. Üretim arayüzünde işlem yapılmadı; açılışın üretim veritabanındaki `onOpen` işlemini tetiklemiş olabileceği dışlanamaz. Bundan sonraki tüm veri değiştiren denemeler ayrı QA paketinde yapıldı. Bu araç kusuru uygulama bug sayısına dahil edilmedi.

**Gerçek emülatör etkileşimi:** Journal, Log Scene, film seçici, Scene Details, Explore, Collections, Profile. **Otomatik:** `flutter analyze` temiz; `flutter test` 11/11 başarılı. `dart analyze` da temiz. **Çalıştırılmayan:** altı mevcut integration test dosyası; `flutter test` Android başlatıcısının QA yerine üretim paketini seçme riski nedeniyle çalıştırılmadı. Kaynak incelemesinden çıkan performans riski ayrıca belirtilmiştir; gerçek cihazda performans arızası olarak doğrulanmadı.

## Özet

| Ölçü | Sonuç |
| --- | ---: |
| Elle izlenen senaryo | 41 |
| Elle başarılı | 28 |
| Elle başarısız | 6 |
| Elle gerçekleştirilemeyen | 7 |
| Widget testleri | 11 başarılı |
| Toplam, widget testleri dahil | 52: 39 başarılı, 6 başarısız, 7 gerçekleştirilemeyen |
| Bulgu şiddeti | Critical 0 · High 0 · Medium 5 · Low 1 |

### Senaryo dökümü

| Alan | Başarılı | Başarısız | Gerçekleştirilemeyen | Emülatörde görülenler |
| --- | ---: | ---: | ---: | --- |
| Journal | 5 | 2 | 0 | Duygu filtresi, normal metin araması, sonuçsuz arama, sıralama seçimi ve favori çalıştı; `%` araması ve arama sırasında duygu sayaçları sorunlu. |
| Log Scene | 7 | 1 | 3 | Katalog ve manuel film seçimi, yayınlama, synopsis'li taslak, taslağı yayınlama, primary emotion ve Preview çalıştı. Boş synopsis'li taslak kaydedilemedi. Custom emotion, geçersiz timecode ve hızlı çift Save denenmedi. |
| Scene Details | 2 | 1 | 1 | Bilgiler ve silmeyi iptal etme çalıştı. Düzenlemeden kaydetmeden çıkış uyarısız veri kaybettirdi. Silmeyi onaylama denenmedi. |
| Explore | 5 | 0 | 1 | Film kataloğu ve sahne sayısı güncellendi; manuel film aramada ve detayda göründü, sonuçsuz arama açık mesaj verdi. Sıralama denenmedi. |
| Collections | 6 | 0 | 1 | Boş koleksiyon oluşturma, sahne ekleme/çıkarma ve Undo, yeniden adlandırma ve koleksiyon silme çalıştı. Koleksiyon silinince sahne Journal'da kaldı. Sahnenin kendisi silinince koleksiyon ilişkisi denenmedi. |
| Profile ve ilk kullanım | 1 | 1 | 0 | Kişisel istatistikler doğru güncellendi. Örnek içerik ayrımı ilk ekranda yetersiz. |
| Ortam/veri | 2 | 1 | 1 | QA kayıtları yeniden açılışta korundu; uçak modunda arama çalıştı. 1.5× yazıda taşma var. Küçük ekran tek başına ayrıştırılamadı. |

## Bug raporları

### ST-01 · Düzenleme sırasında geri çıkış değişiklikleri uyarısız kaybettiriyor

- **Ekran / Severity / Kanıt:** Log Scene (Edit) · **Medium** · Emülatörde yeniden üretildi.
- **Adımlar:** QA sahnesi oluştur; Scene Details > Edit; synopsis'e `_unsaved` ekle; Android geri tuşuyla klavyeyi kapatıp tekrar geri çık.
- **Beklenen:** Kaydedilmemiş değişiklik için kal/at/vazgeç seçimi veya taslak kaydı önerisi.
- **Gerçekleşen:** Detaya uyarısız dönüldü; synopsis eski `QA_test_scene` olarak kaldı.
- **Etki:** Kullanıcının yazdığı metin yanlışlıkla kaybolabilir.
- **Kod:** [log_scene_screen.dart](../../lib/src/log_scene_screen.dart#L273) yalnızca normal AppBar geri davranışını kullanıyor; çıkış koruması yok.
- **Öneri:** Formun ilk hâliyle mevcut hâlini karşılaştırıp geri navigasyonda açık bir onay gösterin; sistem geri hareketini de kapsayın.

### ST-02 · Boş synopsis'li bitmemiş sahne taslak olarak saklanamıyor

- **Ekran / Severity / Kanıt:** Log Scene · **Medium** · Emülatörde yeniden üretildi; ürün önerisiyle karşılaştırıldı.
- **Adımlar:** Film seç; synopsis ve duyguları boş bırak; aşağı inip **Save Draft** seç.
- **Beklenen:** [Proje önerisindeki](../proposal/project-proposal.md) “Unfinished entries are kept as drafts” hedefi uyarınca film seçilmiş bitmemiş giriş korunmalı veya taslak için gerekli asgari alanlar açıkça açıklanmalı.
- **Gerçekleşen:** “This field is required”; kayıt oluşmadı. Synopsis yazıldıktan sonra duygusuz taslak kaydedilebildi.
- **Etki:** Kullanıcı bir sahneyi henüz tarif edemiyorsa çalışmasını saklayamıyor.
- **Kod:** [log_scene_screen.dart](../../lib/src/log_scene_screen.dart#L110) ve [log_scene_screen.dart](../../lib/src/log_scene_screen.dart#L389); [scene_repository.dart](../../lib/src/data/scene_repository.dart#L350) ve DB şeması synopsis'i zorunlu tutuyor.
- **Öneri:** Taslak veri sözleşmesini netleştirip kısmi taslağı destekleyin veya düğme yakınında zorunlu alanları belirtin.

### ST-03 · Journal ve Collections örnek içerikleri kullanıcı kayıtlarından ilk bakışta ayrılamıyor

- **Ekran / Severity / Kanıt:** Journal, Collections, Profile · **Medium** · Emülatörde gözlendi.
- **Adımlar:** QA paketini ilk kez aç; Journal'daki 12 sahneyi ve Collections'daki 3 koleksiyonu incele; Profile'a geç.
- **Beklenen:** Liste/kart üzerinde örnek etiketi ve sayılarda örnek/kişisel ayrımı.
- **Gerçekleşen:** Journal kartlarında ve koleksiyon kartlarında örnek etiketi yok. Profile yalnızca kişisel kayıtları sayıyor; örnek sahne açıklaması sayfanın alt kısmında. Yeni kullanıcı 12 sahne/3 koleksiyon ile Profile'daki sıfır kişisel kayıt arasındaki ilişkiyi ilk bakışta anlayamaz.
- **Etki:** İlk kullanımda “bunlar benim kayıtlarım mı?” belirsizliği; örnekleri düzenleme/silme riski.
- **Kod:** [scene_card.dart](../../lib/src/scene_card.dart#L22), [collections_screen.dart](../../lib/src/collections_screen.dart#L129), [profile_screen.dart](../../lib/src/profile_screen.dart#L60). Scene Details örnek etiketini gösteriyor, fakat liste göstermiyor.
- **Öneri:** Örnek kartlarını görünür etiketle işaretleyin; liste sayılarında örnek ayrımını açıklayın.

### ST-04 · `%` karakteri Journal aramasında tüm sahneleri döndürüyor

- **Ekran / Severity / Kanıt:** Journal · **Medium** · Emülatörde yeniden üretildi ve kodda doğrulandı.
- **Adımlar:** Journal arama alanına yalnızca `%` yaz.
- **Beklenen:** Gerçekten `%` içeren sahneler veya sonuçsuz durum.
- **Gerçekleşen:** 13 sahnenin tamamı kaldı; `%` SQL `LIKE` jokeri olarak yorumlandı. `_` de aynı nedenle tek karakter jokeridir.
- **Etki:** Özel karakterlerle arama güvenilir değil; kullanıcı aramanın bozuk olduğunu düşünebilir.
- **Kod:** [scene_repository.dart](../../lib/src/data/scene_repository.dart#L185) terimi doğrudan `LIKE` kalıbına ekliyor.
- **Öneri:** `%`, `_` ve kaçış karakterini literal arama için escape edin; `LIKE ... ESCAPE` kullanın.

### ST-05 · Büyük sistem yazısında Explore film kartları taşıyor

- **Ekran / Severity / Kanıt:** Explore · **Medium** · Emülatörde 1.5× yazı ölçeğinde görüldü; küçük pencereyle birlikte de taşma görüldü.
- **Adımlar:** Android `font_scale=1.5`; QA uygulamasını aç; Explore sekmesine geç.
- **Beklenen:** Başlık, yönetmen/yıl ve sahne sayısı karta sığmalı veya kart büyümeli.
- **Gerçekleşen:** Kartların alt kısmında `BOTTOM OVERFLOWED BY 35 PIXELS` debug şeridi; alt bilgiler görünmüyor. Küçük ekran denemesinde yazı ölçeği etkisi ayrı olarak izole edilemedi.
- **Etki:** Büyük yazı kullanan kişi film meta bilgisini ve sayıları okuyamıyor.
- **Kod:** [explore_screen.dart](../../lib/src/explore_screen.dart#L209) sabit `childAspectRatio: 0.48`; [explore_screen.dart](../../lib/src/explore_screen.dart#L275) kart metinleri.
- **Öneri:** Kart yüksekliğini yazı ölçeği ve içerik için esnetin; poster alanı ile metin alanını bağımsız ölçün.

### ST-06 · Duygu sayaçları aktif Journal aramasının kapsamını yansıtmıyor

- **Ekran / Severity / Kanıt:** Journal · **Low** · Emülatörde gözlendi ve kodda doğrulandı.
- **Adımlar:** Journal'da `QA_draft` ara; üstteki duygu çiplerini incele.
- **Beklenen:** Sayaçların bütün günlük için olduğu açıkça belirtilmeli veya arama sonucuyla sınırlanmalı.
- **Gerçekleşen:** Liste `1 scene log` gösterirken çipte `Awe 4` kalıyor. Sayılar teknik olarak genel toplam, fakat bağlam etiketi yok.
- **Etki:** Filtrelerin nasıl birleştiği belirsizleşiyor.
- **Kod:** [journal_screen.dart](../../lib/src/journal_screen.dart#L71) sonuçlardan bağımsız [scene_repository.dart](../../lib/src/data/scene_repository.dart#L149) sayaçlarını kullanıyor.
- **Öneri:** “Tüm günlükte” açıklaması ekleyin veya sayaçları etkin arama/filtrelerle tutarlı hesaplayın.

## UI/UX iyileştirmeleri ve teknik riskler

- İlk açılışta **+** düğmesinin anlamı yalnızca tooltip'te. “İlk sahneni ekle” çağrısı, örnek veriler nedeniyle boş durum ekranı hiç görünmediği için görünmüyor. Kısa bir ilk kullanım ipucu yararlı olur.
- Log Scene çok uzun bir form; Preview, Save Draft ve Save Scene ilk ekranda görünmüyor. Kaydetme eylemine ulaşmak için çok kaydırma gerekiyor. Bölümlü akış veya sabit alt eylem alanı değerlendirilebilir.
- Scene Details, görseli olmayan manuel sahnede aynı film afişini büyük başlık ve küçük afiş olarak tekrar ediyor. Küçük afişi gizlemek yer açabilir.
- Scene silme onayı yalnızca “journal'dan kaldırılır” diyor; veri modelindeki `CollectionScene` bağı da siliniyor. Metin koleksiyon etkisini açıklamalı.
- [scene_repository.dart](../../lib/src/data/scene_repository.dart#L218) Journal sorgusu her sahne için ayrıca `tagsForScene` çağırıyor. Bu N+1 sorgu düzeni uzun listede maliyet yaratabilir. Emülatörde görünür yavaşlama ölçülmedi; performans bug'ı olarak sayılmadı.

## Veri bütünlüğü, loglar ve eksik özellikler

QA sahnesi ve koleksiyonu uygulama zorla durdurulup açıldığında kaldı. Koleksiyondan çıkarma sayıyı sıfıra indirdi; Undo sahneyi geri getirdi. Uçak modunda yerel arama çalıştı. `AndroidRuntime` fatal exception veya Flutter `E/flutter` satırı gözlenmedi. Büyük yazı taşması ekranda görüldü. Seed'in yeniden çalıştırılması, son örnek sahnenin silinmesi, `PRAGMA foreign_key_check`, uzun liste kaydırma ve diğer ayrıntılı veri denemeleri bu turda yapılmadı; başarılı sayılmadı.

Ek olumlu akışlar: sıralama seçimi, favori, taslak Preview ve yayınlama, manuel filmin Explore aramasında ve detayında görünmesi, Journal ile Explore sonuçsuz arama durumları, koleksiyon yeniden adlandırma ve silme. Koleksiyon silinince sahne Journal'da kaldı. Sıralama seçeneği değişti; tüm sonuçların sırası ayrıca doğrulanmadı. Bu 41 senaryo, istenen her sınır durumunun tamamını temsil etmiyor: yalnızca boşluk içeren metinler, çok uzun alanlar, Türkçe karakter/emoji, yinelenen adlar, hızlı sekme geçişleri ve klavye açıkken tüm akışlar da denenmedi.

Film Comparison, [proje önerisinde](../proposal/project-proposal.md) yer alıyor fakat mevcut `lib/` içinde ekran/akış yok. **Eksik özellik** olarak kaydedildi, bug sayısına dahil edilmedi.

## Teslim kararı ve sıralı düzeltme planı

**Teslime hazır değil.** En önemli beş konu: (1) kaydetmeden geri dönüşte metin kaybı, (2) büyük yazıda Explore taşması, (3) örnek verilerin belirsizliği, (4) bitmemiş taslağın korunamaması, (5) özel karakter aramasının yanlış sonuçları. İlk kullanım ve erişilebilirlik deneyimi iyi görünen koyu tasarımın gerisinde kalıyor.

Önce geri çıkış koruması ile taslak sözleşmesini netleştirin. Ardından büyük yazı kart yerleşimini ve örnek veri etiketlerini düzeltin. Sonra arama kaçışını ve duygu sayaçlarının kapsamını ele alın. QA paketinin Flutter test başlatıcısında doğru seçildiği doğrulandıktan sonra altı integration test dosyasını QA veritabanında çalıştırıp bu rapordaki gerçekleştirilemeyen senaryoları tamamlayın. Bu rapor yalnızca test ve tespit aşamasıdır; düzeltme yapılmadı.
