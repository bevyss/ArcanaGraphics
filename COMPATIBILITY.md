# Sistem ve bilinen sınırlamalar

Hedef Windows 10/11 x64, Hogwarts Legacy PC DX12, SDR ve güncel standart ReShade 6.x. Kurucu .NET Framework 4.x ve yazılabilir hedef ister. Yönetici izni talep etmez. Lab modern masaüstü Chrome/Edge, yerel dosya ve Canvas 2D kullanır. 12 MP üzeri işleme için daha küçük genişlik seçin. Mac, Linux, konsol, HDR, VR ve çok oyunculu kullanım test edilmedi.

- Bilinen HDR renk uzayları derlemede reddedilir. Tanımsız renk uzayında SDR kontrolünü kullanıcı yapmalıdır.
- DLSS, FSR, XeSS, dinamik çözünürlük ve kare üretimi derinlik hizasını etkileyebilir. Önce doğal çözünürlükte deneyin. Oyun keskinleştirme uyguluyorsa Sharpen değerini sıfıra çekin.
- UI ve altyazı maskesi yoktur. ADOF ve bloom yazıları bozabilir. F7 ve genel efekt anahtarını ayarlayın.
- ReShade son kareyi okur. Görünmeyen nesneler, kapalı ışıklar ve materyal kimliği bilinmez. Yansıma kesilebilir. Eğik bakışta duvar, karakter veya su yanlış seçilebilir. Deneysel Pools kamera ile kayabilir. RainMode parçacık veya gerçek hava üretmez. Odak ve pozlama yeniden açıldığında kısa süre eski değerden ilerleyebilir.
- ArcanaDebug, ArcanaSurface ve ArcanaADOF ayrı tekniklerdir. DepthReady kapalıyken Debug hariç derinliğe bağlı görüntü geçişleri kaynak rengi geçirir. Tam maliyeti azaltmak için kullanılmayan teknikleri kapatın.
- Kurucu bilinen dosya adlarını bildirir. Her modun uyumluluğunu ve oyun sürümünü belirleyemez. Manuel kurulum ile yönetilen kurulumu aynı hedefte karıştırmayın. Yedekleri başka kişilere göndermeyin.

## İş yükü tahmini

N tam çözünürlük piksel sayısıdır. Tahminler shader düzeyinde doku okumasıdır. Donanım önbelleği, çoklu doğrusal örnekleme ve ReShade arka tampon kopyaları dahil değildir.

| Geçiş | Okuma tahmini | Özel ara hedef |
|---|---|---|
| Surface | 1 renk + 5 derinlik, AO için S derinlik, Bounce için en çok S renk | yok |
| SSR ve ıslaklık | adayda en çok RaySteps + RefineSteps + 1 Z ve 5 renk, erken çıkış | yok |
| Sis | mevcut Z kullanılır | yok |
| Bloom | 4N/4 + 9N/16 + 19N | RGBA16F yarım ve çeyrek boyut, toplam 2,5N bayt |
| ADOF | odak için en çok 4 okuma, pikselde 3 + 2 × LensSamples üst sınır | iki R32F, 8 bayt |
| Adapt | kare başına 66 ve pikselde 2 | iki R32F, 8 bayt |
| Renk | pikselde 1 renk ve 2 LUT | 160 KiB atlas |
| Detay | pikselde 5 renk | yok |
| Debug | seçime bağlı, SSR görünümü Surface maliyetine yaklaşır | yok |

Bloom hedefleri 1080p, 1440p ve 2160p için yaklaşık 4,94 / 8,79 / 19,78 MiB. Hizalama ve sürücü gideri hariçtir. ReShade efekt dosyası yüklüyken teknikler kapalı olsa da bellek ayırabilir. 4K piksel işi 1080p'nin dört katıdır. Hedef Performance için temel kare süresine %5, Balanced için %15 altında ek yük. Bunlar ölçülmemiş tasarım hedefleridir. NVIDIA, AMD ve Intel saha ölçümleri bekleniyor.