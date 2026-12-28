# Testçi kartı · 0.1.0-alpha

Önce ekran görüntüsü ve kayıt alacağınız sahnede oyunun kendi ayarlarını sabitleyin. SDR, çözünürlük, RT, ölçekleyici, kare üretimi ve oyun keskinleştirmesini kaydedin. Önce oyun, sonra yalnızca ReShade, sonra ARCANA açıkken aynı kamerayı deneyin. Yükleme bittikten sonra aynı yürüyüşü üç kez 30 saniye tekrarlayın. Mümkünse GPU kare süresi, ortalama FPS ve VRAM kaydedin. Ölçülmeyen değerleri boş bırakın.

1. Balanced ile başlayın. Eski preset'e dönüşü ve genel efekt tuşunu kontrol edin. Renk, bloom ve detay tekniklerini tek tek açın. ArcanaAdapt varsayılan olarak kapalıdır. Denerseniz kapı geçişlerinde parlaklığın dalgalanmasını izleyin.
2. INSTALLATION.md içindeki kalibrasyonu uygulayın. ArcanaDebug'ı ölçüm sırasında kapatın. Debug, sıralamada kendisinden önceki görüntüyü okur. Saf girdi teşhisi için diğer teknikleri kapatın.
3. Rainy Night açın. DepthReady kontrolünden sonra yağmuru Dry, Wet, Heavy Rain ve After Rain arasında değiştirin. Önce Pools sıfırda kalsın. Sonra 0,5 ile kayma testi yapıp tekrar kapatın. Gerçek yağmur başlamaz.
4. Camera Portrait veya Camera Anamorphic ile ArcanaADOF ve F7'yi doğrulayın. Menü ve altyazıda kapatın. Sorun olursa önce tüm efektleri kapatın, oyunu kapatıp eski profile dönün.

| Sahne | Aranacak sorun |
|---|---|
| Hogwarts Great Hall | pencere kırpılması ve sis |
| Hogwarts koridorları | AO haleleri, geçişte pozlama |
| Mumlu odalar | parlamanın taşması ve ezilen siyahlar |
| Hogsmeade gündüz | taş ayrıntısı, duvar maskesi |
| Hogsmeade gece | ışığın kenarda kesilmesi |
| Hogsmeade yağmur | SSR isabeti, kayan birikinti, karakter yansıması |
| Yasak Orman | yaprak kenarları, sis bandı |
| Göl kenarı | çift yansıma ve gökyüzü |
| Gün batımı | turuncu baskı ve RGB kırpılması |
| Kar yağışı | beyaz ayrımı ve parçacıklar |
| Süpürge uçuşu | derinlik gecikmesi, titreşim |
| Büyü savaşları | parıltı, süre sıçraması |
| Karakter yüzü | ten rengi, saç kenarı |
| Diyalog | odak geçişi ve altyazı |
| Menü ve harita | yazı keskinliği, F7 ve genel aç/kapat |

**Geri bildirim** · Oyun sürümü, mağaza, GPU/sürücü, ReShade sürümü, çözünürlük, profil, etkin teknikler, derinlik ayarları, sahne ve tekrar adımlarını yazın. Eş kamerada önce/sonra PNG ve sorun varsa Debug 1/2/3/7 görüntüsü ekleyin. Derleme sorunu için yalnızca ilgili ReShade.log satırlarını, kişisel yolları gizleyerek paylaşın. Oyun dosyası gerekmez.