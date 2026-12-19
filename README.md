# Sadece Discord için GoodbyeDPI

**Hizmeti bir kez kurmanız yeterli.** Windows her açıldığında hizmet otomatik başlar. Uygulamayı tekrar açmanız gerekmez.

EXE ve CMD aynı Discord listesini kullanır. DPI işlemleri yalnızca listedeki Discord alan adlarına ve alt alanlarına uygulanır. Yalnızca bu adreslerin DNS sorguları Google DNS’e yönlendirilir. Diğer sitelerin trafiği yönlendirilmez, ağ kartınızın DNS ayarları değişmez.

**[Portable 1.0 indir](https://github.com/emreceleke/Sadece-Discord-icin-GoodbyeDPI/releases/latest)** · [Kullanım kılavuzu](readme.txt)

![Sadece Discord için GoodbyeDPI 1.0 arayüzü](portable/preview.png)

## Kullanım

1. Sürüm sayfasından tek EXE’yi indirin veya ZIP’i açıp **Sadece Discord için GoodbyeDPI.exe** dosyasını çalıştırın. Bağlantı kontrolü otomatik başlar.
2. Kurulum için sol alttaki **Yönetici olarak başlatın** düğmesine tıklayın.
3. **Profilleri dene ve hizmeti kur** düğmesiyle kurulumu başlatın. Klasör oluşturma ve profil seçimini onaylayın.

Kurulum varsa mevcut GoodbyeDPI hizmetini kaldırır ve bağlantıyı geçici olarak kesebilir. İptal ederseniz önceki hizmeti geri yüklemeyi dener. Test sırasında pencereyi kapatmayın.

Hizmet dosyaları `C:\Program Files\Discord-Servis` içine kopyalanır. ZIP ve çıkardığınız klasörü silebilirsiniz. Arayüzü tekrar kullanmak için EXE’yi saklayın.

Kaldırma düğmesi, onayınızla kayıtlı GoodbyeDPI hizmetini ve bu aracın DNS kurallarını kaldırır. Program dosyaları yerinde kalır.

Uygulamanın sağ alt köşesindeki **v1.0** bağlantısı [geliştiricinin GitHub profilini](https://github.com/emreceleke) açar.

## Bağlantı kontrolü

Durum satırı Discord API, ağ geçidi, avatar CDN’i ve güncelleme sunucusunu kontrol eder. Her adresin sonucunu görmek için satırın üzerine gelin. Yeniden denemek için tıklayın. Bu testler kullanıcı oturumunu ve sesli görüşmeyi sınamaz.

[Discord listesi](discord-only.txt) için Windows DNS kuralları Google DNS (8.8.8.8) kullanır. Ağ kartının DNS ayarları değişmez. Kendi DNS çözümleyicisini kullanan uygulamalar bu kuralları atlayabilir.

## Gereksinimler ve derleme

Windows x64, .NET Framework 4.8, Windows PowerShell ve curl gerekir. EXE gerekli GoodbyeDPI bileşenlerini içerir. ZIP içindeki `Discord.cmd` ayrı bir komut satırı arayüzü sunar.

Kaynak koddan derlemek için Windows üzerinde .NET SDK ile depo kökünde PowerShell üzerinden `.\portable\build.ps1` çalıştırın. Çıktılar `dist` klasörüne yazılır.

## Kaynaklar

[GoodbyeDPI Turkey](https://github.com/cagritaskn/GoodbyeDPI-Turkey) · [GoodbyeDPI 0.2.3rc3](https://github.com/ValdikSS/GoodbyeDPI/tree/0.2.3rc3) · [WinDivert](https://github.com/basil00/WinDivert) · [Bileşen lisansları](licenses/)
