# GoodbyeDPI ama Sadece Discord

Windows x64 için Discord bağlantı profillerini dener. Seçtiğiniz profili Windows açılışında çalışan bir servis olarak kurar.

**[Windows x64 için ZIP indir](https://github.com/emreceleke/GoodbyeDPI-ama-Sadece-Discord/releases/latest)** · [Kullanım kılavuzu](readme.txt)

## Kurulum

1. Sürüm sayfasındaki hazır ZIP paketini kalıcı bir klasöre çıkarın.
2. `Discord.cmd` dosyasına sağ tıklayıp **Yönetici olarak çalıştır** seçeneğini kullanın.
3. **1** ile profilleri deneyin. Öneriyi kabul etmek için **E**, sonraki profil için **S**, vazgeçmek için **H** yazın.

Kurulum varsa mevcut GoodbyeDPI servisini kaldırır. İptal ederseniz önceki servisi geri yüklemeyi dener. Test sırasında pencereyi kapatmayın. Kurulumdan sonra klasörü taşımayın.

## Menü

| Seçim | İşlem |
| --- | --- |
| 1 | Profilleri dene ve seçilen profili kur |
| 2 | Servisi, DNS kurallarını ve Discord erişimini kontrol et |
| 3 | Onayla birlikte kayıtlı GoodbyeDPI servisini ve aracın Discord DNS kurallarını kaldır |
| 0 | Çık |

## Bağlantı ve DNS

[Alan adı listesi](discord-only.txt) Discord için kullanılan 12 alan adını içerir. Windows DNS kuralları bu adlar ve alt alanları için Google DNS (8.8.8.8) kullanır. Ağ kartının DNS ayarları değişmez. Kendi DNS çözümleyicisini kullanan uygulamalar bu kuralları atlayabilir.

Kontrol sırasında Discord API ve avatar erişimi, ağ geçidi ve medya sunucusuyla TLS bağlantısı sınanır. Karşılaştırma için X üzerinden örnek bir görsel indirilir. Bu testler sesli görüşmeyi veya oturum açmayı doğrulamaz.

## Kaynaklar

Bu bağımsız kurulum aracı [GoodbyeDPI Turkey](https://github.com/cagritaskn/GoodbyeDPI-Turkey), [GoodbyeDPI 0.2.3rc3](https://github.com/ValdikSS/GoodbyeDPI/tree/0.2.3rc3) ve [WinDivert](https://github.com/basil00/WinDivert) bileşenlerini kullanır. [Bileşen lisansları](licenses/)
