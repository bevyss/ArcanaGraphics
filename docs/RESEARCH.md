# Teknik araştırma · 28 Aralık 2026

## Platform ve kanıt düzeyi

[Steam PC gereksinimleri](https://store.steampowered.com/app/990080/Hogwarts_Legacy/) DirectX 12 belirtir. [Eden Industries](https://edenindustries.ca/hogwarts-legacy/) çalıştığı Switch sürümünde Unreal 4.27 bildiriyor. [Topluluk geliştirme rehberi](https://modding.wiki/en/hogwartslegacy/developers/PhoenixUProjGuide) özel proje ve motor bağlamı sunuyor. UE4.27'yi araştırma tabanı kabul ediyoruz. Bu kaynaklar güncel Windows yürütülebilir dosyasının tam revizyonunu ispatlamaz. Test bilgisayarında sürüm bilgisi veya mevcut oyun logundaki motor satırıyla doğrulayın.

[Resmî Creator Kit](https://store.epicgames.com/p/hogwarts-legacy--creator-kit) ve [CurseForge içerik yayınlama akışı](https://support.curseforge.com/support/solutions/articles/9000258594-hogwarts-legacy-creators-uploading-a-new-mod-via-the-hogwarts-legacy-creator-kit) desteklenen varlık üretimi için ilk araştırma yoludur. [Oyun içi mod yönetimi](https://support.curseforge.com/support/solutions/articles/9000270776-how-to-install-hogwarts-legacy-mods-in-game) ayrı bir dağıtım kanalıdır. Bu alpha harici ReShade efekt paketidir. Creator Kit içinde global render grafiğine veya hava olaylarına erişim doğrulanmadı. Özel pak değişimi, kod enjeksiyonu geliştirme ve koruma atlatma kapsam dışı.

[ReShade](https://reshade.me/) Direct3D 12 ve ReShade FX desteği sunuyor. [FX başvurusu](https://github.com/crosire/reshade/blob/5d48777a8a48c2b331177a3f2578a0b01778bdf5/REFERENCE.md) ve [çalışma zamanı](https://github.com/crosire/reshade/blob/5d48777a8a48c2b331177a3f2578a0b01778bdf5/source/runtime.cpp) üzerinden geçişler, özel uniform kaynakları ve preset anahtarları incelendi. [Topluluk kurulum örneği](https://www.nexusmods.com/hogwartslegacy/mods/2138?tab=description) dizin araştırması için kullanıldı. Başka paketlerden efekt veya preset aktarılmadı.

## Erişim sınırı ve tasarım kararı

| Veri | Şimdi uygulanabilen | Gerekli ek kanıt veya erişim |
|---|---|---|
| Son SDR renk | ton eğrisi, renk, bloom, keskinlik, tahmini parlaklık | kırpılmış parlak alan geri getirilemez. HDR için aktarım işlevi ve referans beyaz ölçümü |
| Uyumlu Z | görünür yüzey AO, renk sıçraması, SSR, odak ve sis | projeksiyon, jitter ve ölçekleyici hizası oyun içinde ölçülmeli |
| Önceki kare | yalnızca skaler pozlama ve odak | SSR zaman biriktirme için hareket/yeniden izdüşüm ve görünürlük reddi |
| Malzeme ve dünya konumu | manuel zemin kestirimi | Creator Kit'te yetkili materyal örneğinde pürüzlülük, normal ve dünya koordinatı denenmeli |
| Işık, gölge, hacim | görüntü parlaklığı ve sis | gerçek temas gölgesi, hacimsel ışık ve ışık kaynakları motor gerektirir |
| Hava, iç mekân, UI | elle seçilen renk ve sis, F7 | güvenilir olay, maske veya HUD öncesi geçiş doğrulanmalı |
| Doku ve rekonstrüksiyon | yalnızca mevcut ekran ayrıntısı | kaynak doku, hareket vektörü ve motor ölçekleyici yolu ayrı katman |

Aynı etkide oyunun RT/SSR ve AO sistemlerini karşılaştırma sırasında tek tek devre dışı bırakın. Hi-Z piramidi, yarım boy SSR ve ikili derinlik filtresi önce kenar hatası ve bant genişliği ölçümü gerektirir. Kararlı kamera dönüşümü olmadan ekran geçmişini biriktirmek hayalet görüntü üretebilir. Bu nedenle bu sürümde SSR yalnızca mevcut kareyi kullanır.