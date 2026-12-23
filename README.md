# Veri Tabanı ve Yönetim Sistemleri Dersi Projesi

**Konu:** Palmiye Konakları site yönetimi veri tabanı

Çok bloklu bir konut sitesinin aidat, gider, personel ve vardiya takibini yapan SQL Server (T-SQL) veri tabanı tasarımı.

## Dosyalar

| Dosya | İçerik |
|---|---|
| `NURMELEKSOKUR.sql` | Tablolar, fonksiyonlar, saklı yordamlar, tetikleyiciler ve örnek veriler |
| `NURMELEKSOKUR.drawio` | Varlık-ilişki (ER) diyagramı; [draw.io](https://app.diagrams.net) ile açılır |
| `NURMELEKSOKUR.docx` | Problem senaryosu ve proje raporu |

## Veri tabanı nesneleri

- **Tablolar:** `Bloklar`, `Daireler`, `Personel`, `BlokTemsilcileri`, `ApartmanGorevlileri`, `Aidatlar`, `Giderler`, `GuvenlikVardiyalar`, `AidatLoglari`
- **Fonksiyonlar:** `ToplamAidat`, `BlokBazindaAidat`
- **Saklı yordamlar:** `OdemeYapilmayanAidatlar`, `AidatOde`
- **Tetikleyiciler:** `AidatOdemeLog`, `YeniAidatDurumu`

## Kullanım

1. `NURMELEKSOKUR.sql` dosyasını SQL Server Management Studio'da açın.
2. Dosyanın tamamını çalıştırın (F5). `PalmiyeKonaklar` veri tabanı, tüm nesneler ve örnek veriler tek seferde oluşur.

Tablolar zaten varsa script uyarı verir ve hiçbir şeyi değiştirmez.

Her aidat, ait olduğu ayın ilk günüyle (`Donem`) kaydedilir. Bir daireye aynı ay için ikinci aidat girilemez.

```sql
USE PalmiyeKonaklar;
EXEC OdemeYapilmayanAidatlar 1;      -- B1 bloğunun ödenmemiş aidatları
EXEC AidatOde 1, '2025-02-01';       -- 1 numaralı aidatı öde
SELECT * FROM AidatLoglari;          -- ödeme durumu değişiklikleri
SELECT dbo.ToplamAidat();            -- toplanan aidat
```
