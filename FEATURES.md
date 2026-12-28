# İşlev ve kanıt tablosu

**Compiled** ReShade FX üzerinden DXBC üretildiğini, **Offline Tested** sentetik testin çalıştığını belirtir. Tüm oyun efektleri ayrıca **In-Game Test Required** durumundadır. In-Game Verified veya Stable etiketi taşıyan özellik yoktur.

| Modül | Uygulanan yol | Durum |
|---|---|---|
| ArcanaSurface | ters/düz Z, perspektif konum, iki taraftan düşük farkla normal seçimi | Compiled · Offline Tested |
| AO / Bounce | spiral yarıküre görünürlük tahmini, mesafeyle azalan renk katkısı | Compiled · Offline Tested |
| SSR | yansıyan görüş ışını, artan adım, ikili arama, kalınlık, kenar ve mesafe güveni, Fresnel ve beş renk örneği | Compiled · Offline Tested |
| Islaklık | kamera ekseninde eğim ve yükseklik, koyulaşma, manuel 7 mod, isteğe bağlı gürültü ve halka normali | Compiled · Offline Tested |
| Atmosfer | derinlikle artan üstel sis, 16 manuel görünüm | Compiled · Offline Tested |
| ArcanaBloom | doğrusal yumuşak eşik, yarım ve çeyrek boyutta filtreleme | Compiled · Offline Tested |
| ArcanaADOF | manuel, merkez, seçili nokta ve fare hedefi, üç örneğin ortancası, zamansal odak, CoC ve diyafram diski | Compiled · Offline Tested |
| ArcanaAdapt | 64 nokta geometrik ortalama, EV sınırı, kare süresiyle yumuşatma, varsayılan kapalı | Compiled · Offline Tested |
| ArcanaColor | sRGB dönüşümü, EV, beyaz dengesi, gölge kaldırma, yumuşak omuz, kontrast, doygunluk, ten sezgisi, LUT | Compiled · Offline Tested |
| ArcanaDetail | yerel aralıkla sınırlı uyarlamalı keskinlik, vinyet ve dithering | Compiled · Offline Tested |
| Lab | PNG/JPG, test kartı, ayırıcı, renk ve LUT, yaklaşık bloom, keskinlik, sis, histogram, RGB parade, Y, PNG/INI | Offline Tested · Chrome |
| Kurucu | x64 PE başlığı, klasör ve bilinen dosyalar, SHA-256, önizleme, onarım, güncelleme, dönüş | Mock Offline Tested · gerçek mağaza algılama bekliyor |
| ReShade UI | 10 ana başlıkta gruplar, teknik anahtarları, iki dilli bölüm adları, F7 | Implemented · In-Game Test Required |

### ArcanaDebug

| Kod | Görünüm | Kod | Görünüm |
|---|---|---|---|
|1|doğrusal Z / DepthRange|8|bloom eşiği|
|2|görüş normali|9|manuel pozlama sonrası Y|
|3|yansımaya uygun tahmini zemin|10|anlık odak hedefi / DepthRange|
|4|ıslaklık|11|anlık CoC / MaxBlur|
|5|birikinti|12|doğrusal Y|
|6|AO görünürlüğü|13|kırmızı üst sınır, mavi siyaha yakın|
|7|SSR isabet güveni|14|yeşil netlik bölgesi|

### Kullanım ayrıntıları

AO, Bounce, SSR, FogDensity ve Pools için sıfır ilgili katkıyı kaldırır. RainMode Dry ıslaklığı sıfırlar. Kuru yüzeyde hafif SSR kalabilir. Kamera ayarları 36 mm sanal sensör ve metre varsayar. Altı bıçak ve Curvature 0 altıgen, 1 dairesel örnekler verir. Squeeze yatay ölçeği değiştirir.

ArcanaLooks.png içinde 10 adet 16³ LUT bulunur. Her satır 16 piksel yüksekliğinde, R sağa, G aşağıya, B dilimleri soldan sağa artar. Özel tablo için atlasın kopyasında bir satırı bu düzende değiştirin. ReShade'i yeniden yükleyin. Lab gömülü atlası kullanır. True Colors satırı özdeşlik tablosudur. Diğer renk kontrolleri ayrıca etkindir.

Lab genişlik seçimi kaynak boyutuyla sınırlıdır. Kaynak ve derinlik aynı boyutta olmalıdır. Sis için 8 bit gri, 0–180 m doğrusal Z kullanılır. Lab bloom filtresi ve ara yuvarlamalar farklıdır. Dither, adaptasyon, AO, SSR, ıslaklık ve ADOF önizlemesi yoktur. INI içe aktarımı ARCANA parametrelerini okur. Dışa aktarım kendi teknik sırasını kurar ve derinliği kilitler. Üçüncü taraf bölümlerini taşımaz.