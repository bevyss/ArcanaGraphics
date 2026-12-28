# ARCANA geliştirici devri

Türkçe iletişim, İngilizce kod isimleri. Kullanıcının ilk hedefi başka bir PC'de denenebilen özgün alpha. Yerel oyun yok. Gerçek oyun testi olmadan doğrulanmış etiketi ekleme. Başka modların kaynaklarını, runtime DLL, korunan dosya veya oyun verisi dağıtma. Belgesiz CVar yazma. Mevcut mod ve ayarları koru.

## Kaynaklar ve tekrar üretim

- src/shaders/Arcana.fx tek giriş noktasıdır. .fxh modülleri aynı global derleme birimini paylaşır. Sampler sırası WARP testindeki slotlarla eşleşmelidir. Teknik sırası Surface → Bloom → ADOF → Adapt → Color → Detail → Debug. Dağıtımda kaynak yollarını koru.
- scripts/generate.py kontrol şeması, LUT, preset ve bağımsız HTML'yi üretir. Controls.fxh, presets, atlas ve kök HTML çıktıdır. Lab kaynakları src/configurator altındadır. Şema veya teknik değişince INI içe/dışa aktarımını, WARP bağlamalarını ve sayım testlerini de güncelle.
- src/installer/Setup.cs Windows Forms ve .NET Framework csc kullanır. Yalnız kayıtlı yolları yönet. tests/installer/Mock.cs hata enjekte ederek geri almayı sınar.
- Windows x64, Python 3.11+ ve Pillow, Chrome, Visual Studio C++ Build Tools ve Windows SDK gerekir. CHROME ve RESHADE_FXC ortam değişkenleriyle araç yolları değiştirilebilir.
- Bu makinede build/ReShade altında [resmî depo](https://github.com/crosire/reshade) 5d48777a8a48c2b331177a3f2578a0b01778bdf5 bulunur. Başka makinede aynı commit'i checkout et. Depoda `git submodule update --init deps/spirv deps/utfcpp` ve VS Developer Prompt içinde `msbuild ReShadeFXC.vcxproj /p:Configuration=Release /p:Platform=x64 /m` çalıştır. Derleyici bin/x64/Release/fxc.exe adresinde olmalı. Windows SDK fxc.exe aynı araç değildir.
- `python scripts/test.py` önce geçici build/ARCANA dağıtımını yeniden oluşturur. Sonra mock, Lab, ReShade FXC ve D3D11 WARP testlerini çalıştırır. build/ARCANA içine elle hiçbir şey koyma. `python scripts/release.py` aynı testleri tekrar çalıştırır ve releases klasörünü günceller. RAR aracı yoksa yalnız ZIP beklenir.
- Lab ve kurucu kaynakları, derleyici ve testler geliştirici deposunda kalır. Sürüm numarasını kurucu, Lab, FX, belgeler ve release.py içinde eşleştir. Dağıtımdan önce ROADMAP ve FEATURES güncelle.

## Açık doğrulama

İlk öncelik TESTING.md saha kayıtlarıdır. DirectX 12 sunum sırası, kaynak derinlik, performans, HUD, HDR kapalıyken gamma, mağaza tespiti ve kullanıcı kurulum akışı bekliyor. WARP yazılım işleyicisi tam oyun yerine geçmez. ReShade FXC araç sürümü yerel derlemede 0.0.0 UNOFFICIAL raporladığından kaynak commit'i kaydet.