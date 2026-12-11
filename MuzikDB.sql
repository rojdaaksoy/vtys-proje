-- =====================================================================
-- 0. VERİTABANI
-- =====================================================================
-- MuzikDB adlı veritabanı UTF8 karakter kodlamasıyla oluşturulur.
-- Aşağıdaki tablo, ilişki, veri, fonksiyon ve tetikleyici tanımları
-- bu veritabanı içinde çalıştırılır.
CREATE DATABASE "MuzikDB" ENCODING 'UTF8';


-- =====================================================================
-- 1. TABLOLAR
-- =====================================================================

CREATE TABLE "Kullanici" (
    "kullaniciId"    SERIAL,
    "eposta"         VARCHAR(100) NOT NULL,
    "ad"             VARCHAR(30)  NOT NULL,
    "soyad"          VARCHAR(30)  NOT NULL,
    "sifre"          VARCHAR(15)  NOT NULL,
    "kayitTarihi"    DATE NOT NULL DEFAULT CURRENT_DATE,
    "kullaniciTipi"  CHAR(1) NOT NULL,
    CONSTRAINT "kullaniciPK"       PRIMARY KEY ("kullaniciId"),
    CONSTRAINT "kullaniciEpostaUK" UNIQUE ("eposta"),
    CONSTRAINT "kullaniciTipiCK"   CHECK ("kullaniciTipi" IN ('D', 'S'))
);

CREATE TABLE "Dinleyici" (
    "kullaniciId"   INTEGER,
    "dogumTarihi"   DATE,
    "ulke"          VARCHAR(50),
    CONSTRAINT "dinleyiciPK" PRIMARY KEY ("kullaniciId")
);

CREATE TABLE "Sanatci" (
    "kullaniciId"    INTEGER,
    "sahneAdi"       VARCHAR(100) NOT NULL,
    "biyografi"      TEXT,
    "dogrulanmis"    BOOLEAN NOT NULL DEFAULT FALSE,
    "takipciSayisi"  INTEGER NOT NULL DEFAULT 0,
    CONSTRAINT "sanatciPK"         PRIMARY KEY ("kullaniciId"),
    CONSTRAINT "sanatciSahneAdiUK" UNIQUE ("sahneAdi")
);

CREATE TABLE "AlbumSirketi" (
    "sirketId"     SERIAL,
    "sirketAdi"    VARCHAR(50) NOT NULL,
    "ulke"         VARCHAR(15),
    "kurulusYili"  INTEGER,
    CONSTRAINT "albumSirketiPK"        PRIMARY KEY ("sirketId"),
    CONSTRAINT "albumSirketiKurulusCK" CHECK ("kurulusYili" > 1800)
);

CREATE TABLE "Tur" (
    "turId"   SERIAL,
    "turAdi"  VARCHAR(50) NOT NULL,
    CONSTRAINT "turPK"    PRIMARY KEY ("turId"),
    CONSTRAINT "turAdiUK" UNIQUE ("turAdi")
);

CREATE TABLE "Album" (
    "albumId"      SERIAL,
    "albumAdi"     VARCHAR(50) NOT NULL,
    "cikisTarihi"  DATE NOT NULL,
    "sanatciId"    INTEGER NOT NULL,
    "sirketId"     INTEGER,
    CONSTRAINT "albumPK" PRIMARY KEY ("albumId")
);

CREATE TABLE "Sarki" (
    "sarkiId"         SERIAL,
    "sarkiAdi"        VARCHAR(150) NOT NULL,
    "sureSaniye"      INTEGER NOT NULL,
    "dinlenmeSayisi"  INTEGER NOT NULL DEFAULT 0,
    "albumId"         INTEGER NOT NULL,
    CONSTRAINT "sarkiPK"     PRIMARY KEY ("sarkiId"),
    CONSTRAINT "sarkiSureCK" CHECK ("sureSaniye" > 0)
);

CREATE TABLE "SarkiTur" (
    "sarkiId"  INTEGER,
    "turId"    INTEGER,
    CONSTRAINT "sarkiTurPK" PRIMARY KEY ("sarkiId", "turId")
);

CREATE TABLE "SarkiSanatci" (
    "sarkiId"    INTEGER,
    "sanatciId"  INTEGER,
    "rol"        VARCHAR(20) NOT NULL DEFAULT 'Ana',
    CONSTRAINT "sarkiSanatciPK"    PRIMARY KEY ("sarkiId", "sanatciId"),
    CONSTRAINT "sarkiSanatciRolCK" CHECK ("rol" IN ('Ana', 'Konuk', 'Söz Yazarı', 'Besteci'))
);

CREATE TABLE "CalmaListesi" (
    "listeId"          SERIAL,
    "listeAdi"         VARCHAR(100) NOT NULL,
    "herkeseAcik"      BOOLEAN NOT NULL DEFAULT TRUE,
    "olusturmaTarihi"  TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "dinleyiciId"      INTEGER NOT NULL,
    CONSTRAINT "calmaListesiPK" PRIMARY KEY ("listeId")
);

CREATE TABLE "CalmaListesiSarki" (
    "listeId"        INTEGER,
    "sarkiId"        INTEGER,
    "siraNo"         INTEGER NOT NULL,
    "eklenmeTarihi"  TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "calmaListesiSarkiPK"     PRIMARY KEY ("listeId", "sarkiId"),
    CONSTRAINT "calmaListesiSarkiSiraCK" CHECK ("siraNo" > 0)
);

CREATE TABLE "AbonelikPaketi" (
    "paketId"            SERIAL,
    "paketAdi"           VARCHAR(50) NOT NULL,
    "aylikUcret"         NUMERIC(8,2) NOT NULL,
    "reklamsiz"          BOOLEAN NOT NULL DEFAULT FALSE,
    "cevrimdisiIndirme"  BOOLEAN NOT NULL DEFAULT FALSE,
    CONSTRAINT "abonelikPaketiPK"      PRIMARY KEY ("paketId"),
    CONSTRAINT "abonelikPaketiAdiUK"   UNIQUE ("paketAdi"),
    CONSTRAINT "abonelikPaketiUcretCK" CHECK ("aylikUcret" >= 0)
);

CREATE TABLE "Abonelik" (
    "abonelikId"       SERIAL,
    "dinleyiciId"      INTEGER NOT NULL,
    "paketId"          INTEGER NOT NULL,
    "baslangicTarihi"  DATE NOT NULL DEFAULT CURRENT_DATE,
    "bitisTarihi"      DATE,
    "aktif"            BOOLEAN NOT NULL DEFAULT TRUE,
    CONSTRAINT "abonelikPK"      PRIMARY KEY ("abonelikId"),
    CONSTRAINT "abonelikTarihCK" CHECK ("bitisTarihi" IS NULL OR "bitisTarihi" > "baslangicTarihi")
);

CREATE TABLE "Odeme" (
    "odemeId"       SERIAL,
    "abonelikId"    INTEGER NOT NULL,
    "tutar"         NUMERIC(8,2) NOT NULL,
    "odemeTarihi"   TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "odemeYontemi"  VARCHAR(25) NOT NULL,
    CONSTRAINT "odemePK"        PRIMARY KEY ("odemeId"),
    CONSTRAINT "odemeTutarCK"   CHECK ("tutar" > 0),
    CONSTRAINT "odemeYontemiCK" CHECK ("odemeYontemi" IN ('Kredi Kartı', 'Banka Kartı', 'Havale'))
);

CREATE TABLE "DinlemeGecmisi" (
    "dinlemeId"      SERIAL,
    "dinleyiciId"    INTEGER NOT NULL,
    "sarkiId"        INTEGER NOT NULL,
    "dinlemeZamani"  TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "dinlenenSure"   INTEGER,
    CONSTRAINT "dinlemeGecmisiPK"     PRIMARY KEY ("dinlemeId"),
    CONSTRAINT "dinlemeGecmisiSureCK" CHECK ("dinlenenSure" >= 0)
);

CREATE TABLE "Begeni" (
    "dinleyiciId"   INTEGER,
    "sarkiId"       INTEGER,
    "begeniTarihi"  TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "begeniPK" PRIMARY KEY ("dinleyiciId", "sarkiId")
);

CREATE TABLE "Takip" (
    "dinleyiciId"  INTEGER,
    "sanatciId"    INTEGER,
    "takipTarihi"  TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "takipPK" PRIMARY KEY ("dinleyiciId", "sanatciId")
);


-- =====================================================================
-- 2. YABANCI ANAHTARLAR (İLİŞKİLER)
-- =====================================================================

ALTER TABLE "Dinleyici" ADD CONSTRAINT "dinleyiciKullaniciFK"
    FOREIGN KEY ("kullaniciId") REFERENCES "Kullanici" ("kullaniciId")
    ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE "Sanatci" ADD CONSTRAINT "sanatciKullaniciFK"
    FOREIGN KEY ("kullaniciId") REFERENCES "Kullanici" ("kullaniciId")
    ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE "Album" ADD CONSTRAINT "albumSanatciFK"
    FOREIGN KEY ("sanatciId") REFERENCES "Sanatci" ("kullaniciId")
    ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE "Album" ADD CONSTRAINT "albumSirketFK"
    FOREIGN KEY ("sirketId") REFERENCES "AlbumSirketi" ("sirketId")
    ON DELETE SET NULL ON UPDATE CASCADE;

ALTER TABLE "Sarki" ADD CONSTRAINT "sarkiAlbumFK"
    FOREIGN KEY ("albumId") REFERENCES "Album" ("albumId")
    ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE "SarkiTur" ADD CONSTRAINT "sarkiTurSarkiFK"
    FOREIGN KEY ("sarkiId") REFERENCES "Sarki" ("sarkiId")
    ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE "SarkiTur" ADD CONSTRAINT "sarkiTurTurFK"
    FOREIGN KEY ("turId") REFERENCES "Tur" ("turId")
    ON DELETE RESTRICT ON UPDATE CASCADE;

ALTER TABLE "SarkiSanatci" ADD CONSTRAINT "sarkiSanatciSanatciFK"
    FOREIGN KEY ("sanatciId") REFERENCES "Sanatci" ("kullaniciId")
    ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE "SarkiSanatci" ADD CONSTRAINT "sarkiSanatciSarkiFK"
    FOREIGN KEY ("sarkiId") REFERENCES "Sarki" ("sarkiId")
    ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE "CalmaListesi" ADD CONSTRAINT "calmaListesiDinleyiciFK"
    FOREIGN KEY ("dinleyiciId") REFERENCES "Dinleyici" ("kullaniciId")
    ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE "CalmaListesiSarki" ADD CONSTRAINT "calmaListesiSarkiListeFK"
    FOREIGN KEY ("listeId") REFERENCES "CalmaListesi" ("listeId")
    ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE "CalmaListesiSarki" ADD CONSTRAINT "calmaListesiSarkiSarkiFK"
    FOREIGN KEY ("sarkiId") REFERENCES "Sarki" ("sarkiId")
    ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE "Abonelik" ADD CONSTRAINT "abonelikDinleyiciFK"
    FOREIGN KEY ("dinleyiciId") REFERENCES "Dinleyici" ("kullaniciId")
    ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE "Abonelik" ADD CONSTRAINT "abonelikPaketFK"
    FOREIGN KEY ("paketId") REFERENCES "AbonelikPaketi" ("paketId")
    ON DELETE RESTRICT ON UPDATE CASCADE;

ALTER TABLE "Odeme" ADD CONSTRAINT "odemeAbonelikFK"
    FOREIGN KEY ("abonelikId") REFERENCES "Abonelik" ("abonelikId")
    ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE "DinlemeGecmisi" ADD CONSTRAINT "dinlemeGecmisiDinleyiciFK"
    FOREIGN KEY ("dinleyiciId") REFERENCES "Dinleyici" ("kullaniciId")
    ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE "DinlemeGecmisi" ADD CONSTRAINT "dinlemeGecmisiSarkiFK"
    FOREIGN KEY ("sarkiId") REFERENCES "Sarki" ("sarkiId")
    ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE "Begeni" ADD CONSTRAINT "begeniDinleyiciFK"
    FOREIGN KEY ("dinleyiciId") REFERENCES "Dinleyici" ("kullaniciId")
    ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE "Begeni" ADD CONSTRAINT "begeniSarkiFK"
    FOREIGN KEY ("sarkiId") REFERENCES "Sarki" ("sarkiId")
    ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE "Takip" ADD CONSTRAINT "takipDinleyiciFK"
    FOREIGN KEY ("dinleyiciId") REFERENCES "Dinleyici" ("kullaniciId")
    ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE "Takip" ADD CONSTRAINT "takipSanatciFK"
    FOREIGN KEY ("sanatciId") REFERENCES "Sanatci" ("kullaniciId")
    ON DELETE CASCADE ON UPDATE CASCADE;


-- =====================================================================
-- 3. VERİLER
-- =====================================================================

-- Kullanici
INSERT INTO "Kullanici" ("kullaniciId", "eposta", "ad", "soyad", "sifre", "kayitTarihi", "kullaniciTipi") VALUES
    (2, 'sezen@mail.com', 'Sezen', 'Yıldız', '1234', '2026-12-06', 'S'),
    (3, 'rojda@mail.com', 'Rojda', 'Aksoy', '1234', '2026-12-08', 'D'),
    (4, 'sevval@mail.com', 'Şevval', 'Gökçen', '1234', '2026-12-08', 'D'),
    (5, 'tarkan@muzik.com', 'Tarkan', 'Tevetoğlu', '0000', '2026-12-08', 'S'),
    (6, 'teoman@muzik.com', 'Teoman', 'Yakupoğlu', '0001', '2026-12-08', 'S'),
    (7, 'hadİse@muzik.com', 'Hadise', 'Açıkgöz', '0025', '2026-12-08', 'S'),
    (9, 'seher@mail.com', 'seher', 'yıldız', '1234', '2026-12-09', 'D'),
    (11, 'ajda@mail.com', 'Ajda', 'Pekkan', '1204', '2026-12-09', 'S'),
    (12, 'ali@mail.com', 'Ali', 'Kaya', '2365', '2026-12-09', 'D'),
    (15, 'sertab@muzik.com', 'Sertab', 'Erener', '1234', '2026-12-09', 'S'),
    (16, 'sebnem@muzik.com', 'Şebnem', 'Ferah', '1234', '2026-12-09', 'S'),
    (17, 'ayten@muzik.com', 'Ayten', 'Alpman', '1234', '2026-12-09', 'S');

-- Dinleyici
INSERT INTO "Dinleyici" ("kullaniciId", "dogumTarihi", "ulke") VALUES
    (3, '2006-05-06', 'Türkiye'),
    (4, '2005-11-07', 'Türkiye'),
    (9, '2006-11-22', 'türkiye'),
    (12, '2006-05-22', 'türkiye');

-- Sanatci
INSERT INTO "Sanatci" ("kullaniciId", "sahneAdi", "biyografi", "dogrulanmis", "takipciSayisi") VALUES
    (2, 'Sezen Y', 'Pop sanatçısı', true, 2),
    (5, 'Tarkan', NULL, false, 1),
    (6, 'Teoman', 'Rock sanatçısı', false, 0),
    (7, 'Hadise', NULL, false, 0),
    (11, 'Ajda Pekkan', NULL, false, 0),
    (15, 'Sertab Erener', 'Pop sanatçısı', true, 0),
    (16, 'Şebnem Ferah', 'Rock sanatçısı', true, 0),
    (17, 'Ayten Alpman', 'Pop sanatçısı', true, 0);

-- AlbumSirketi
INSERT INTO "AlbumSirketi" ("sirketId", "sirketAdi", "ulke", "kurulusYili") VALUES
    (1, 'Gökçen Müzik', 'Türkiye', 1995);

-- Tur
INSERT INTO "Tur" ("turId", "turAdi") VALUES
    (1, 'Pop'),
    (2, 'Rock'),
    (3, 'Caz'),
    (4, 'Türk Halk Müziği');

-- Album
INSERT INTO "Album" ("albumId", "albumAdi", "cikisTarihi", "sanatciId", "sirketId") VALUES
    (1, 'Gece Yolcusu', '2024-03-15', 2, 1),
    (2, 'Tarkan Şarkıları', '2016-01-01', 5, 1),
    (3, 'Ajda Pekkan Şarkıları', '2010-01-01', 11, 1),
    (4, 'Sertab Erener Şarkıları', '2020-01-01', 15, 1),
    (5, 'Şebnem Ferah Şarkıları', '2018-01-01', 16, 1),
    (6, 'Ayten Alpman Şarkıları', '1975-01-01', 17, 1),
    (7, 'Teoman Şarkıları', '2010-01-01', 6, 1);

-- Sarki
INSERT INTO "Sarki" ("sarkiId", "sarkiAdi", "sureSaniye", "dinlenmeSayisi", "albumId") VALUES
    (1, 'Gece', 215, 1, 1),
    (2, 'Yağmur', 198, 1, 1),
    (3, 'Düşünme Hiç', 248, 1, 3),
    (4, 'Gitti Gideli', 282, 4, 2),
    (5, 'Kış Güneşi', 235, 0, 2),
    (6, 'Kuzu Kuzu', 232, 0, 2),
    (7, 'İstanbul', 245, 0, 4),
    (8, 'Koparılan Çiçekler', 232, 0, 4),
    (9, 'Yanarım', 254, 0, 4),
    (10, 'Çakıl Taşları', 268, 0, 5),
    (11, 'Bugün', 241, 0, 5),
    (12, 'Sil Baştan', 259, 0, 5),
    (13, 'Tek Başına', 218, 2, 6),
    (14, 'Ben Böyleyim', 226, 0, 6),
    (15, 'Paramparça', 251, 0, 7),
    (16, 'İstanbul''da Sonbahar', 284, 0, 7);

-- SarkiTur
INSERT INTO "SarkiTur" ("sarkiId", "turId") VALUES
    (1, 1),
    (1, 2),
    (2, 1),
    (3, 2),
    (4, 2),
    (5, 2),
    (6, 1),
    (7, 1),
    (8, 1),
    (9, 1),
    (10, 2),
    (11, 2),
    (12, 2),
    (13, 1),
    (14, 1),
    (15, 2),
    (16, 2);

-- SarkiSanatci
INSERT INTO "SarkiSanatci" ("sarkiId", "sanatciId", "rol") VALUES
    (1, 2, 'Ana'),
    (2, 2, 'Ana'),
    (3, 11, 'Ana'),
    (4, 5, 'Ana'),
    (5, 5, 'Ana'),
    (6, 5, 'Ana'),
    (7, 15, 'Ana'),
    (8, 15, 'Ana'),
    (9, 15, 'Ana'),
    (10, 16, 'Ana'),
    (11, 16, 'Ana'),
    (12, 16, 'Ana'),
    (13, 17, 'Ana'),
    (14, 17, 'Ana'),
    (15, 6, 'Ana'),
    (16, 6, 'Ana');

-- CalmaListesi
INSERT INTO "CalmaListesi" ("listeId", "listeAdi", "herkeseAcik", "olusturmaTarihi", "dinleyiciId") VALUES
    (2, 'Sevdiğim Şarkılar Listesi', true, '2026-12-08 15:20:42', 3),
    (3, 'Akşam Şarkıları', true, '2026-12-09 14:53:56', 12),
    (4, 'Arabada Dinlenecek Şarkılar', true, '2026-12-09 15:04:46', 4);

-- CalmaListesiSarki
INSERT INTO "CalmaListesiSarki" ("listeId", "sarkiId", "siraNo", "eklenmeTarihi") VALUES
    (2, 1, 1, '2026-12-08 15:21:10'),
    (2, 4, 2, '2026-12-09 15:00:31'),
    (3, 1, 2, '2026-12-09 14:54:12'),
    (3, 2, 1, '2026-12-09 14:54:12'),
    (3, 5, 3, '2026-12-09 15:00:46'),
    (4, 3, 1, '2026-12-09 15:04:55'),
    (4, 4, 2, '2026-12-09 15:04:59'),
    (4, 12, 5, '2026-12-09 22:41:29'),
    (4, 16, 4, '2026-12-09 22:39:35');

-- AbonelikPaketi
INSERT INTO "AbonelikPaketi" ("paketId", "paketAdi", "aylikUcret", "reklamsiz", "cevrimdisiIndirme") VALUES
    (1, 'Ücretsiz', 0.00, false, false),
    (2, 'Öğrenci', 29.99, true, false),
    (3, 'Bireysel', 59.99, true, true),
    (4, 'Aile', 99.99, true, true);

-- Abonelik
INSERT INTO "Abonelik" ("abonelikId", "dinleyiciId", "paketId", "baslangicTarihi", "bitisTarihi", "aktif") VALUES
    (3, 3, 2, '2026-12-08', NULL, true),
    (4, 12, 4, '2026-12-09', NULL, true),
    (5, 4, 1, '2026-12-09', NULL, false),
    (6, 4, 2, '2026-12-09', NULL, true);

-- Odeme
INSERT INTO "Odeme" ("odemeId", "abonelikId", "tutar", "odemeTarihi", "odemeYontemi") VALUES
    (3, 4, 99.99, '2026-12-09 14:54:37', 'Kredi Kartı'),
    (4, 6, 29.99, '2026-12-09 22:41:54', 'Kredi Kartı');

-- DinlemeGecmisi
INSERT INTO "DinlemeGecmisi" ("dinlemeId", "dinleyiciId", "sarkiId", "dinlemeZamani", "dinlenenSure") VALUES
    (6, 3, 4, '2026-12-08 15:29:16', 282),
    (7, 12, 1, '2026-12-09 14:54:54', 215),
    (8, 12, 2, '2026-12-09 14:54:54', 198),
    (10, 4, 4, '2026-12-09 22:42:53', 282),
    (11, 4, 4, '2026-12-09 22:43:27', 282),
    (12, 4, 4, '2026-12-09 22:43:29', 282),
    (13, 4, 13, '2026-12-09 22:52:51', 218),
    (14, 4, 13, '2026-12-09 22:58:08', 218);

-- Begeni
INSERT INTO "Begeni" ("dinleyiciId", "sarkiId", "begeniTarihi") VALUES
    (3, 4, '2026-12-09 22:37:53'),
    (12, 1, '2026-12-09 14:54:54');

-- Takip
INSERT INTO "Takip" ("dinleyiciId", "sanatciId", "takipTarihi") VALUES
    (4, 2, '2026-12-08 15:41:27'),
    (4, 5, '2026-12-09 22:40:59'),
    (12, 2, '2026-12-09 14:54:54');

-- SERIAL sayaçlarını son numaraya ayarla (yeni kayıtlar kaldığı yerden devam etsin)
SELECT setval(pg_get_serial_sequence('"AbonelikPaketi"', 'paketId'), 4);
SELECT setval(pg_get_serial_sequence('"Abonelik"', 'abonelikId'), 6);
SELECT setval(pg_get_serial_sequence('"AlbumSirketi"', 'sirketId'), 1);
SELECT setval(pg_get_serial_sequence('"Album"', 'albumId'), 7);
SELECT setval(pg_get_serial_sequence('"CalmaListesi"', 'listeId'), 5);
SELECT setval(pg_get_serial_sequence('"DinlemeGecmisi"', 'dinlemeId'), 14);
SELECT setval(pg_get_serial_sequence('"Kullanici"', 'kullaniciId'), 17);
SELECT setval(pg_get_serial_sequence('"Odeme"', 'odemeId'), 4);
SELECT setval(pg_get_serial_sequence('"Sarki"', 'sarkiId'), 16);
SELECT setval(pg_get_serial_sequence('"Tur"', 'turId'), 4);


-- =====================================================================
-- 4. FONKSİYONLAR (SAKLI YORDAMLAR)
-- =====================================================================

-- 1. Fonksiyon: Sanatçının şarkılarının toplam dinlenme sayısını bulur.
CREATE OR REPLACE FUNCTION "sanatciToplamDinlenme"(sanatciNo INTEGER)
RETURNS INTEGER
LANGUAGE plpgsql
AS $$
DECLARE
    toplam INTEGER;
BEGIN
    SELECT COUNT(*) INTO toplam
    FROM "DinlemeGecmisi"
    INNER JOIN "Sarki" ON "DinlemeGecmisi"."sarkiId" = "Sarki"."sarkiId"
    INNER JOIN "Album" ON "Sarki"."albumId" = "Album"."albumId"
    WHERE "Album"."sanatciId" = sanatciNo;

    RETURN toplam;
END;
$$;


-- 2. Fonksiyon: Şarkı adına göre arama yapar.
CREATE OR REPLACE FUNCTION "sarkiAra"(aranan VARCHAR)
RETURNS TABLE(numara INTEGER, sarki VARCHAR, album VARCHAR, sanatci VARCHAR, sure INTEGER)
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN QUERY
    SELECT "Sarki"."sarkiId", "Sarki"."sarkiAdi", "Album"."albumAdi",
           "Sanatci"."sahneAdi", "Sarki"."sureSaniye"
    FROM "Sarki"
    INNER JOIN "Album"   ON "Sarki"."albumId"   = "Album"."albumId"
    INNER JOIN "Sanatci" ON "Album"."sanatciId" = "Sanatci"."kullaniciId"
    WHERE "Sarki"."sarkiAdi" ILIKE '%' || aranan || '%';
END;
$$;


-- 3. Fonksiyon: Yeni dinleyici ekleme (Kullanici + Dinleyici) yapar.
CREATE OR REPLACE FUNCTION "dinleyiciEkle"(pEposta VARCHAR, pAd VARCHAR, pSoyad VARCHAR, pSifre VARCHAR, pDogumTarihi DATE, pUlke VARCHAR)
RETURNS INTEGER
LANGUAGE plpgsql
AS $$
DECLARE
    yeniNo INTEGER;
BEGIN
    INSERT INTO "Kullanici" ("eposta", "ad", "soyad", "sifre", "kullaniciTipi")
    VALUES (pEposta, pAd, pSoyad, pSifre, 'D')
    RETURNING "kullaniciId" INTO yeniNo;

    INSERT INTO "Dinleyici" ("kullaniciId", "dogumTarihi", "ulke")
    VALUES (yeniNo, pDogumTarihi, pUlke);

    RETURN yeniNo;
END;
$$;


-- 4. Fonksiyon: Çalma listesine şarkı ekleme işlemini yapar
CREATE OR REPLACE FUNCTION "listeyeSarkiEkle"(listeNo INTEGER, sarkiNo INTEGER)
RETURNS TEXT
LANGUAGE plpgsql
AS $$
DECLARE
    yeniSira INTEGER;
BEGIN
    IF EXISTS (SELECT 1 FROM "CalmaListesiSarki"
               WHERE "listeId" = listeNo AND "sarkiId" = sarkiNo) THEN
        RAISE EXCEPTION 'Bu şarkı zaten listede var!';
    END IF;

    SELECT COALESCE(MAX("siraNo"), 0) + 1 INTO yeniSira
    FROM "CalmaListesiSarki"
    WHERE "listeId" = listeNo;

    INSERT INTO "CalmaListesiSarki" ("listeId", "sarkiId", "siraNo")
    VALUES (listeNo, sarkiNo, yeniSira);

    RETURN 'Şarkı listeye ' || yeniSira || '. sıraya eklendi.';
END;
$$;


-- =====================================================================
-- 5. TETİKLEYİCİLER
-- =====================================================================
-- Veriler eklendikten sonra oluşturuluyor; böylece yukarıdaki INSERT'ler dinlenme ve takipçi sayılarını ikinci kez artırmaz.

-- 1. Tetikleyici: Dinleme eklenince şarkının dinlenme sayısını artırır.
CREATE OR REPLACE FUNCTION "dinlenmeSayisiArtirTR"()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    UPDATE "Sarki"
    SET "dinlenmeSayisi" = "dinlenmeSayisi" + 1
    WHERE "sarkiId" = NEW."sarkiId";

    RETURN NEW;
END;
$$;

CREATE TRIGGER "dinlemeEklendiginde"
AFTER INSERT ON "DinlemeGecmisi"
FOR EACH ROW
EXECUTE FUNCTION "dinlenmeSayisiArtirTR"();


-- 2. Tetikleyici: Takip eklenince / silinince takipçi sayısını günceller.
CREATE OR REPLACE FUNCTION "takipciSayisiGuncelleTR"()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        UPDATE "Sanatci"
        SET "takipciSayisi" = "takipciSayisi" + 1
        WHERE "kullaniciId" = NEW."sanatciId";
        RETURN NEW;

    ELSIF TG_OP = 'DELETE' THEN
        UPDATE "Sanatci"
        SET "takipciSayisi" = "takipciSayisi" - 1
        WHERE "kullaniciId" = OLD."sanatciId";
        RETURN OLD;
    END IF;
END;
$$;

CREATE TRIGGER "takipDegistiginde"
AFTER INSERT OR DELETE ON "Takip"
FOR EACH ROW
EXECUTE FUNCTION "takipciSayisiGuncelleTR"();


-- 3. Tetikleyici: Yeni abonelikten önce eski aktif aboneliği pasif yapar.
CREATE OR REPLACE FUNCTION "tekAktifAbonelikTR"()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW."aktif" = TRUE THEN
        UPDATE "Abonelik"
        SET "aktif" = FALSE
        WHERE "dinleyiciId" = NEW."dinleyiciId"
          AND "aktif" = TRUE;
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER "abonelikEklenmedenOnce"
BEFORE INSERT ON "Abonelik"
FOR EACH ROW
EXECUTE FUNCTION "tekAktifAbonelikTR"();


-- 4. Tetikleyici: Kullanıcı eklenirken / güncellenirken e-postayı düzenler ve kontrol eder.
CREATE OR REPLACE FUNCTION "kullaniciKontrolTR"()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    NEW."eposta" = LOWER(TRIM(NEW."eposta"));
    NEW."ad"     = TRIM(NEW."ad");
    NEW."soyad"  = TRIM(NEW."soyad");

    IF NEW."eposta" NOT LIKE '%@%.%' THEN
        RAISE EXCEPTION 'Geçersiz e-posta adresi: %', NEW."eposta";
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER "kullaniciKayitKontrol"
BEFORE INSERT OR UPDATE ON "Kullanici"
FOR EACH ROW
EXECUTE FUNCTION "kullaniciKontrolTR"();