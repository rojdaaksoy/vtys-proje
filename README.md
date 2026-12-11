# MüzikDB - Dijital Müzik ve Çalma Listesi Yönetim Sistemi

Veritabanı Yönetim Sistemleri dersi proje ödevi.

Dinleyicilerin şarkı arayıp dinleyebildiği, beğenebildiği, çalma listesi oluşturabildiği, sanatçıları takip edebildiği ve abonelik paketi seçebildiği bir dijital müzik platformudur.

## Kullanılan Teknolojiler

- PostgreSQL 18
- Python 3.14 ve Flask
- psycopg2
- HTML, CSS (Jinja2 şablonları)

## Proje Yapısı

| Dosya / Klasör | Açıklama |
|---|---|
| `MuzikDB.sql` | Veritabanını tabloları, verileri, fonksiyonları ve tetikleyicileriyle birlikte oluşturan SQL dosyası |
| `app.py` | Flask uygulaması (sayfalar ve veritabanı işlemleri) |
| `templates/` | Sayfaların HTML şablonları |
| `static/style.css` | Sitenin tasarımı |

## Veritabanı

- 17 tablo
- Kalıtım: Kullanici (üst tip) → Dinleyici ve Sanatci (alt tipler)
- 4 fonksiyon: `sanatciToplamDinlenme`, `sarkiAra`, `dinleyiciEkle`, `listeyeSarkiEkle`
- 4 tetikleyici: `dinlemeEklendiginde`, `takipDegistiginde`, `abonelikEklenmedenOnce`, `kullaniciKayitKontrol`

## Çalıştırma

1. PostgreSQL'de `MuzikDB.sql` dosyasının ilk satırındaki `CREATE DATABASE` komutunu çalıştırın.
2. Oluşan **MuzikDB** veritabanına bağlanıp dosyanın geri kalanını çalıştırın.
3. Gerekli Python paketlerini yükleyin:
