from flask import Flask, render_template, request, redirect, session, flash
from datetime import date
import psycopg2

app = Flask(__name__)
app.secret_key = "muzikdb-gizli-anahtar"


# =====================================================================
# 1. VERİTABANI YARDIMCILARI
# =====================================================================
def baglan():
    return psycopg2.connect(
        host="localhost",
        dbname="MuzikDB",
        user="postgres",
        password="0000"
    )


def getir(sql, parametreler=()):
    """SELECT sorgusu çalıştırır, bütün satırları döndürür."""
    baglanti = baglan()
    imlec = baglanti.cursor()
    imlec.execute(sql, parametreler)
    sonuc = imlec.fetchall()
    baglanti.close()
    return sonuc


def calistir(sql, parametreler=()):
    """INSERT / UPDATE / DELETE çalıştırır ve kaydeder (commit).
    Sorgu bir değer döndürüyorsa (RETURNING ya da fonksiyon) onu verir."""
    baglanti = baglan()
    try:
        imlec = baglanti.cursor()
        imlec.execute(sql, parametreler)
        sonuc = imlec.fetchone() if imlec.description else None
        baglanti.commit()
        return sonuc
    finally:
        baglanti.close()


def giris_yapan():
    """Giriş yapmış dinleyicinin numarası (giriş yoksa None)."""
    return session.get("kullaniciId")


def geri():
    """İşlemden sonra kullanıcının geldiği sayfaya dön."""
    return redirect(request.referrer or "/")


# Bütün şarkı listelerinde kullanılan ortak sorgu
SARKI_SQL = '''
    SELECT "Sarki"."sarkiId", "Sarki"."sarkiAdi", "Album"."albumAdi",
           "Sanatci"."sahneAdi", "Sarki"."sureSaniye", "Sarki"."dinlenmeSayisi",
           "Sanatci"."kullaniciId"
    FROM "Sarki"
    INNER JOIN "Album"   ON "Sarki"."albumId"   = "Album"."albumId"
    INNER JOIN "Sanatci" ON "Album"."sanatciId" = "Sanatci"."kullaniciId"
'''


# =====================================================================
# 2. SAYFALARDA KULLANILAN KÜÇÜK ARAÇLAR
# =====================================================================
@app.template_filter("sure")
def sure_bicimi(saniye):
    # 215 -> "3:35"
    return str(saniye // 60) + ":" + str(saniye % 60).zfill(2)


@app.template_filter("nokta")
def nokta(sayi):
    # 3912 -> "3.912"
    return "{:,}".format(sayi).replace(",", ".")


@app.template_filter("para")
def para(tutar):
    # 59.99 -> "59,99"
    return "{:.2f}".format(tutar).replace(".", ",")


@app.context_processor
def ortak_bilgiler():
    """Her sayfaya otomatik gönderilen bilgiler (giriş yapan kullanıcıya göre)."""
    no = giris_yapan()
    if not no:
        return dict(begenilenler=set(), takip_edilenler=set(), benim_listelerim=[])

    begeni = getir('SELECT "sarkiId" FROM "Begeni" WHERE "dinleyiciId" = %s;', (no,))
    takip = getir('SELECT "sanatciId" FROM "Takip" WHERE "dinleyiciId" = %s;', (no,))
    listeler = getir('SELECT "listeId", "listeAdi" FROM "CalmaListesi" '
                     'WHERE "dinleyiciId" = %s ORDER BY "listeId";', (no,))

    return dict(begenilenler={b[0] for b in begeni},
                takip_edilenler={t[0] for t in takip},
                benim_listelerim=listeler)


# =====================================================================
# 3. GİRİŞ / KAYIT / ÇIKIŞ
# =====================================================================
@app.route("/giris", methods=["GET", "POST"])
def giris():
    if request.method == "POST":
        sonuc = getir('''
            SELECT "kullaniciId", "ad", "soyad", "kullaniciTipi"
            FROM "Kullanici"
            WHERE "eposta" = LOWER(TRIM(%s)) AND "sifre" = %s;
        ''', (request.form["eposta"], request.form["sifre"]))

        if not sonuc:
            flash("E-posta ya da şifre hatalı.", "hata")
        elif sonuc[0][3] != "D":
            flash("Sadece dinleyici hesapları giriş yapabilir.", "hata")
        else:
            session["kullaniciId"] = sonuc[0][0]
            session["ad"] = sonuc[0][1]
            session["basHarfler"] = sonuc[0][1][0] + sonuc[0][2][0]
            flash("Hoş geldin " + sonuc[0][1] + "!", "basari")
            return redirect("/")

    return render_template("giris.html")


@app.route("/kayit", methods=["GET", "POST"])
def kayit():
    if request.method == "POST":
        try:
            yeniNo = calistir('SELECT "dinleyiciEkle"(%s, %s, %s, %s, %s, %s);', (
                request.form["eposta"], request.form["ad"], request.form["soyad"],
                request.form["sifre"], request.form["dogumTarihi"], request.form["ulke"]))[0]

            session["kullaniciId"] = yeniNo
            session["ad"] = request.form["ad"].strip()
            session["basHarfler"] = request.form["ad"].strip()[0] + request.form["soyad"].strip()[0]
            flash("Hesabın oluşturuldu, hoş geldin!", "basari")
            return redirect("/")
        except psycopg2.Error as e:
            flash(e.diag.message_primary, "hata")

    return render_template("kayit.html")


@app.route("/cikis")
def cikis():
    session.clear()
    flash("Çıkış yapıldı.", "basari")
    return redirect("/")


# =====================================================================
# 4. KEŞFET (ANA SAYFA)
# =====================================================================
@app.route("/")
def kesfet():
    # 1) En çok dinlenen şarkı (plakta gösterilecek)
    populer = getir('''
        SELECT "Sarki"."sarkiAdi", "Album"."albumAdi", "Sanatci"."sahneAdi",
               EXTRACT(YEAR FROM "Album"."cikisTarihi")::INTEGER,
               "Sarki"."sureSaniye", "Sarki"."dinlenmeSayisi"
        FROM "Sarki"
        INNER JOIN "Album"   ON "Sarki"."albumId"   = "Album"."albumId"
        INNER JOIN "Sanatci" ON "Album"."sanatciId" = "Sanatci"."kullaniciId"
        ORDER BY "Sarki"."dinlenmeSayisi" DESC, "Sarki"."sarkiId"
        LIMIT 1;
    ''')

    # 2) En çok dinlenen 5 şarkı
    en_cok = getir(SARKI_SQL + ' ORDER BY "Sarki"."dinlenmeSayisi" DESC LIMIT 5;')

    # 3) Çalma listeleri (kasetler): şarkı sayısı ve toplam süre
    liste_sql = '''
        SELECT "CalmaListesi"."listeId", "CalmaListesi"."listeAdi",
               COUNT("CalmaListesiSarki"."sarkiId"), COALESCE(SUM("Sarki"."sureSaniye"), 0)
        FROM "CalmaListesi"
        LEFT JOIN "CalmaListesiSarki" ON "CalmaListesi"."listeId" = "CalmaListesiSarki"."listeId"
        LEFT JOIN "Sarki" ON "CalmaListesiSarki"."sarkiId" = "Sarki"."sarkiId"
    '''
    if giris_yapan():
        listeler = getir(liste_sql + '''
            WHERE "CalmaListesi"."dinleyiciId" = %s
            GROUP BY "CalmaListesi"."listeId"
            ORDER BY "CalmaListesi"."listeId" LIMIT 4;''', (giris_yapan(),))
    else:
        listeler = getir(liste_sql + '''
            WHERE "CalmaListesi"."herkeseAcik" = TRUE
            GROUP BY "CalmaListesi"."listeId"
            ORDER BY "CalmaListesi"."listeId" LIMIT 4;''')

    # 4) Kayan şerit için sayılar
    sayilar = getir('''
        SELECT (SELECT COUNT(*) FROM "Dinleyici"),
               (SELECT COUNT(*) FROM "Sanatci"),
               (SELECT COUNT(*) FROM "Sarki"),
               (SELECT COALESCE(SUM("dinlenmeSayisi"), 0) FROM "Sarki"),
               (SELECT COUNT(*) FROM "CalmaListesi"),
               (SELECT COUNT(*) FROM "AbonelikPaketi");
    ''')[0]

    # 5) Rozetteki "Aralık 2026" yazısı
    aylar = ["Ocak", "Şubat", "Mart", "Nisan", "Mayıs", "Haziran", "Temmuz",
             "Ağustos", "Eylül", "Ekim", "Kasım", "Aralık"]
    ay = aylar[date.today().month - 1] + " " + str(date.today().year)

    return render_template("kesfet.html",
                           populer=populer[0] if populer else None,
                           en_cok=en_cok, listeler=listeler, sayilar=sayilar, ay=ay)


# =====================================================================
# 5. ŞARKILAR
# =====================================================================
@app.route("/sarkilar")
def sarkilar():
    aranan = request.args.get("aranan", "")

    # 2. fonksiyonumuz sarkiAra(...) burada FROM içinde tablo gibi kullanılıyor
    liste = getir('''
        SELECT "sarkiAra".numara, "sarkiAra".sarki, "sarkiAra".album, "sarkiAra".sanatci,
               "sarkiAra".sure, "Sarki"."dinlenmeSayisi", "Album"."sanatciId"
        FROM "sarkiAra"(%s)
        INNER JOIN "Sarki" ON "Sarki"."sarkiId" = "sarkiAra".numara
        INNER JOIN "Album" ON "Album"."albumId" = "Sarki"."albumId"
        ORDER BY "Sarki"."dinlenmeSayisi" DESC;
    ''', (aranan,))

    return render_template("sarkilar.html", sarkilar=liste, aranan=aranan)


@app.route("/dinle/<int:sarkiNo>", methods=["POST"])
def dinle(sarkiNo):
    if not giris_yapan():
        flash("Şarkı dinlemek için giriş yapmalısın.", "hata")
        return redirect("/giris")

    sarki = getir(SARKI_SQL + ' WHERE "Sarki"."sarkiId" = %s;', (sarkiNo,))[0]

    # 1. tetikleyici: bu INSERT şarkının dinlenme sayısını otomatik artırır
    calistir('INSERT INTO "DinlemeGecmisi" ("dinleyiciId", "sarkiId", "dinlenenSure") '
             'VALUES (%s, %s, %s);', (giris_yapan(), sarkiNo, sarki[4]))

    session["calan"] = [sarki[1], sarki[3], sure_bicimi(sarki[4])]
    return geri()


@app.route("/kapat", methods=["POST"])
def kapat():
    session.pop("calan", None)   # çalan şarkı bilgisini oturumdan sil
    return geri()


@app.route("/begen/<int:sarkiNo>", methods=["POST"])
def begen(sarkiNo):
    if not giris_yapan():
        return redirect("/giris")

    var_mi = getir('SELECT 1 FROM "Begeni" WHERE "dinleyiciId" = %s AND "sarkiId" = %s;',
                   (giris_yapan(), sarkiNo))
    if var_mi:
        calistir('DELETE FROM "Begeni" WHERE "dinleyiciId" = %s AND "sarkiId" = %s;',
                 (giris_yapan(), sarkiNo))
    else:
        calistir('INSERT INTO "Begeni" ("dinleyiciId", "sarkiId") VALUES (%s, %s);',
                 (giris_yapan(), sarkiNo))
    return geri()


@app.route("/listeye-ekle", methods=["POST"])
def listeye_ekle():
    try:
        # 4. fonksiyonumuz: sıra numarasını kendisi verir, tekrar eklemeyi engeller
        mesaj = calistir('SELECT "listeyeSarkiEkle"(%s, %s);',
                         (request.form["listeId"], request.form["sarkiId"]))[0]
        flash(mesaj, "basari")
    except psycopg2.Error as e:
        flash(e.diag.message_primary, "hata")
    return geri()


# =====================================================================
# 6. SANATÇILAR
# =====================================================================
@app.route("/sanatcilar")
def sanatcilar():
    # 1. fonksiyonumuz sanatciToplamDinlenme(...) her sanatçı için çağrılıyor
    liste = getir('''
        SELECT "kullaniciId", "sahneAdi", "dogrulanmis", "takipciSayisi",
               "sanatciToplamDinlenme"("kullaniciId") AS "toplam"
        FROM "Sanatci"
        ORDER BY "toplam" DESC;
    ''')
    return render_template("sanatcilar.html", sanatcilar=liste)


@app.route("/sanatci/<int:no>")
def sanatci(no):
    bilgi = getir('''
        SELECT "kullaniciId", "sahneAdi", "biyografi", "dogrulanmis", "takipciSayisi",
               "sanatciToplamDinlenme"("kullaniciId")
        FROM "Sanatci" WHERE "kullaniciId" = %s;''', (no,))
    if not bilgi:
        return redirect("/sanatcilar")

    albumler = getir('''
        SELECT "albumAdi", EXTRACT(YEAR FROM "cikisTarihi")::INTEGER
        FROM "Album" WHERE "sanatciId" = %s ORDER BY "cikisTarihi" DESC;''', (no,))
    sarkilar = getir(SARKI_SQL + ' WHERE "Sanatci"."kullaniciId" = %s '
                     'ORDER BY "Sarki"."dinlenmeSayisi" DESC;', (no,))

    return render_template("sanatci.html", s=bilgi[0], albumler=albumler, sarkilar=sarkilar)


@app.route("/takip/<int:sanatciNo>", methods=["POST"])
def takip(sanatciNo):
    if not giris_yapan():
        flash("Takip etmek için giriş yapmalısın.", "hata")
        return redirect("/giris")

    # 2. tetikleyici: INSERT ve DELETE takipçi sayısını otomatik günceller
    var_mi = getir('SELECT 1 FROM "Takip" WHERE "dinleyiciId" = %s AND "sanatciId" = %s;',
                   (giris_yapan(), sanatciNo))
    if var_mi:
        calistir('DELETE FROM "Takip" WHERE "dinleyiciId" = %s AND "sanatciId" = %s;',
                 (giris_yapan(), sanatciNo))
    else:
        calistir('INSERT INTO "Takip" ("dinleyiciId", "sanatciId") VALUES (%s, %s);',
                 (giris_yapan(), sanatciNo))
    return geri()


# =====================================================================
# 7. ÇALMA LİSTELERİ
# =====================================================================
@app.route("/listelerim", methods=["GET", "POST"])
def listelerim():
    if not giris_yapan():
        flash("Listelerini görmek için giriş yapmalısın.", "hata")
        return redirect("/giris")

    if request.method == "POST":
        try:
            calistir('INSERT INTO "CalmaListesi" ("listeAdi", "herkeseAcik", "dinleyiciId") '
                     'VALUES (%s, %s, %s);',
                     (request.form["listeAdi"], "herkeseAcik" in request.form, giris_yapan()))
            flash("Yeni liste oluşturuldu.", "basari")
        except psycopg2.Error as e:
            flash(e.diag.message_primary, "hata")
        return redirect("/listelerim")

    listeler = getir('''
        SELECT "CalmaListesi"."listeId", "CalmaListesi"."listeAdi",
               COUNT("CalmaListesiSarki"."sarkiId"), COALESCE(SUM("Sarki"."sureSaniye"), 0),
               "CalmaListesi"."herkeseAcik"
        FROM "CalmaListesi"
        LEFT JOIN "CalmaListesiSarki" ON "CalmaListesi"."listeId" = "CalmaListesiSarki"."listeId"
        LEFT JOIN "Sarki" ON "CalmaListesiSarki"."sarkiId" = "Sarki"."sarkiId"
        WHERE "CalmaListesi"."dinleyiciId" = %s
        GROUP BY "CalmaListesi"."listeId"
        ORDER BY "CalmaListesi"."listeId";
    ''', (giris_yapan(),))

    return render_template("listelerim.html", listeler=listeler)


@app.route("/liste/<int:no>")
def liste(no):
    bilgi = getir('''
        SELECT "CalmaListesi"."listeId", "listeAdi", "herkeseAcik",
               "CalmaListesi"."dinleyiciId", "ad", "soyad"
        FROM "CalmaListesi"
        INNER JOIN "Kullanici" ON "CalmaListesi"."dinleyiciId" = "Kullanici"."kullaniciId"
        WHERE "listeId" = %s;''', (no,))
    if not bilgi:
        return redirect("/listelerim")

    sarkilar = getir(SARKI_SQL + '''
        INNER JOIN "CalmaListesiSarki" ON "Sarki"."sarkiId" = "CalmaListesiSarki"."sarkiId"
        WHERE "CalmaListesiSarki"."listeId" = %s
        ORDER BY "CalmaListesiSarki"."siraNo";''', (no,))

    tum_sarkilar = getir('SELECT "sarkiId", "sarkiAdi" FROM "Sarki" ORDER BY "sarkiAdi";')
    sahibi_mi = bilgi[0][3] == giris_yapan()
    toplam = sum(s[4] for s in sarkilar)

    return render_template("liste.html", l=bilgi[0], sarkilar=sarkilar, tum_sarkilar=tum_sarkilar,
                           sahibi_mi=sahibi_mi, toplam=toplam)


@app.route("/liste/<int:no>/cikar/<int:sarkiNo>", methods=["POST"])
def listeden_cikar(no, sarkiNo):
    calistir('''DELETE FROM "CalmaListesiSarki" WHERE "listeId" = %s AND "sarkiId" = %s
                AND "listeId" IN (SELECT "listeId" FROM "CalmaListesi" WHERE "dinleyiciId" = %s);''',
             (no, sarkiNo, giris_yapan()))
    flash("Şarkı listeden çıkarıldı.", "basari")
    return geri()


@app.route("/liste/<int:no>/sil", methods=["POST"])
def liste_sil(no):
    calistir('DELETE FROM "CalmaListesi" WHERE "listeId" = %s AND "dinleyiciId" = %s;',
             (no, giris_yapan()))
    flash("Liste silindi.", "basari")
    return redirect("/listelerim")


# =====================================================================
# 8. ABONELİK
# =====================================================================
@app.route("/abonelik", methods=["GET", "POST"])
def abonelik():
    if request.method == "POST":
        if not giris_yapan():
            flash("Abone olmak için giriş yapmalısın.", "hata")
            return redirect("/giris")

        paket = getir('SELECT "paketAdi", "aylikUcret" FROM "AbonelikPaketi" WHERE "paketId" = %s;',
                      (request.form["paketId"],))[0]

        baglanti = baglan()
        try:
            imlec = baglanti.cursor()
            # 3. tetikleyici: eski aktif aboneliği otomatik pasif yapar
            imlec.execute('INSERT INTO "Abonelik" ("dinleyiciId", "paketId") VALUES (%s, %s) '
                          'RETURNING "abonelikId";', (giris_yapan(), request.form["paketId"]))
            yeniAbonelik = imlec.fetchone()[0]

            if paket[1] > 0:
                imlec.execute('INSERT INTO "Odeme" ("abonelikId", "tutar", "odemeYontemi") '
                              'VALUES (%s, %s, %s);',
                              (yeniAbonelik, paket[1], request.form["odemeYontemi"]))
            baglanti.commit()
            flash(paket[0] + " paketine geçtin!", "basari")
        except psycopg2.Error as e:
            baglanti.rollback()
            flash(e.diag.message_primary, "hata")
        finally:
            baglanti.close()
        return redirect("/abonelik")

    paketler = getir('SELECT "paketId", "paketAdi", "aylikUcret", "reklamsiz", "cevrimdisiIndirme" '
                     'FROM "AbonelikPaketi" ORDER BY "aylikUcret";')

    aktif_paket = None
    gecmis = []
    if giris_yapan():
        aktif = getir('SELECT "paketId" FROM "Abonelik" WHERE "dinleyiciId" = %s AND "aktif" = TRUE;',
                      (giris_yapan(),))
        aktif_paket = aktif[0][0] if aktif else None

        gecmis = getir('''
            SELECT "AbonelikPaketi"."paketAdi", "Abonelik"."baslangicTarihi", "Abonelik"."aktif",
                   "Odeme"."tutar", "Odeme"."odemeYontemi"
            FROM "Abonelik"
            INNER JOIN "AbonelikPaketi" ON "Abonelik"."paketId" = "AbonelikPaketi"."paketId"
            LEFT JOIN "Odeme" ON "Abonelik"."abonelikId" = "Odeme"."abonelikId"
            WHERE "Abonelik"."dinleyiciId" = %s
            ORDER BY "Abonelik"."abonelikId" DESC;''', (giris_yapan(),))

    return render_template("abonelik.html", paketler=paketler, aktif_paket=aktif_paket, gecmis=gecmis)


# =====================================================================
# 9. PROFİL (güncelleme ve hesap silme)
# =====================================================================
@app.route("/profil", methods=["GET", "POST"])
def profil():
    if not giris_yapan():
        return redirect("/giris")

    if request.method == "POST":
        baglanti = baglan()
        try:
            imlec = baglanti.cursor()
            # 4. tetikleyici: UPDATE sırasında e-postayı düzenler ve kontrol eder
            imlec.execute('UPDATE "Kullanici" SET "eposta" = %s, "ad" = %s, "soyad" = %s '
                          'WHERE "kullaniciId" = %s;',
                          (request.form["eposta"], request.form["ad"], request.form["soyad"], giris_yapan()))
            imlec.execute('UPDATE "Dinleyici" SET "dogumTarihi" = %s, "ulke" = %s '
                          'WHERE "kullaniciId" = %s;',
                          (request.form["dogumTarihi"] or None, request.form["ulke"], giris_yapan()))
            baglanti.commit()
            session["ad"] = request.form["ad"].strip()
            session["basHarfler"] = request.form["ad"].strip()[0] + request.form["soyad"].strip()[0]
            flash("Bilgilerin güncellendi.", "basari")
        except psycopg2.Error as e:
            baglanti.rollback()
            flash(e.diag.message_primary, "hata")
        finally:
            baglanti.close()
        return redirect("/profil")

    bilgi = getir('''
        SELECT "eposta", "ad", "soyad", "dogumTarihi", "ulke", "kayitTarihi"
        FROM "Kullanici"
        INNER JOIN "Dinleyici" ON "Kullanici"."kullaniciId" = "Dinleyici"."kullaniciId"
        WHERE "Kullanici"."kullaniciId" = %s;''', (giris_yapan(),))
    if not bilgi:
        session.clear()
        flash("Hesap bilgilerin bulunamadı, lütfen tekrar giriş yap.", "hata")
        return redirect("/giris")
    bilgi = bilgi[0]

    istatistik = getir('''
        SELECT (SELECT COUNT(*) FROM "DinlemeGecmisi" WHERE "dinleyiciId" = %s),
               (SELECT COUNT(*) FROM "Begeni" WHERE "dinleyiciId" = %s),
               (SELECT COUNT(*) FROM "Takip" WHERE "dinleyiciId" = %s),
               (SELECT COUNT(*) FROM "CalmaListesi" WHERE "dinleyiciId" = %s);''',
        (giris_yapan(),) * 4)[0]

    son_dinlenen = getir(SARKI_SQL + '''
        INNER JOIN "DinlemeGecmisi" ON "Sarki"."sarkiId" = "DinlemeGecmisi"."sarkiId"
        WHERE "DinlemeGecmisi"."dinleyiciId" = %s
        ORDER BY "DinlemeGecmisi"."dinlemeZamani" DESC LIMIT 5;''', (giris_yapan(),))

    return render_template("profil.html", b=bilgi, ist=istatistik, son_dinlenen=son_dinlenen)


@app.route("/hesap-sil", methods=["POST"])
def hesap_sil():
    # CASCADE: dinleyici kaydı, listeler, abonelikler, dinlemeler... hepsi silinir
    calistir('DELETE FROM "Kullanici" WHERE "kullaniciId" = %s;', (giris_yapan(),))
    session.clear()
    flash("Hesabın silindi.", "basari")
    return redirect("/")


# =====================================================================
# 10. YÖNETİM PANELİ
# =====================================================================
@app.route("/yonetim", methods=["GET", "POST"])
def yonetim():
    if request.method == "POST":
        baglanti = baglan()
        try:
            imlec = baglanti.cursor()
            imlec.execute('INSERT INTO "Sarki" ("sarkiAdi", "sureSaniye", "albumId") '
                          'VALUES (%s, %s, %s) RETURNING "sarkiId";',
                          (request.form["sarkiAdi"], request.form["sure"], request.form["albumId"]))
            yeniNo = imlec.fetchone()[0]
            imlec.execute('INSERT INTO "SarkiSanatci" ("sarkiId", "sanatciId", "rol") '
                          'SELECT %s, "sanatciId", \'Ana\' FROM "Album" WHERE "albumId" = %s;',
                          (yeniNo, request.form["albumId"]))
            imlec.execute('INSERT INTO "SarkiTur" ("sarkiId", "turId") VALUES (%s, %s);',
                          (yeniNo, request.form["turId"]))
            baglanti.commit()
            flash("Şarkı eklendi.", "basari")
        except psycopg2.Error as e:
            baglanti.rollback()
            flash(e.diag.message_primary, "hata")
        finally:
            baglanti.close()
        return redirect("/yonetim")

    albumler = getir('''
        SELECT "Album"."albumId", "Album"."albumAdi", "Sanatci"."sahneAdi"
        FROM "Album" INNER JOIN "Sanatci" ON "Album"."sanatciId" = "Sanatci"."kullaniciId"
        ORDER BY "Sanatci"."sahneAdi";''')
    turler = getir('SELECT "turId", "turAdi" FROM "Tur" ORDER BY "turAdi";')
    dinleyiciler = getir('''
        SELECT "Kullanici"."kullaniciId", "eposta", "ad", "soyad", "ulke", "kayitTarihi"
        FROM "Kullanici"
        INNER JOIN "Dinleyici" ON "Kullanici"."kullaniciId" = "Dinleyici"."kullaniciId"
        ORDER BY "Kullanici"."kullaniciId";''')

    return render_template("yonetim.html", albumler=albumler, turler=turler, dinleyiciler=dinleyiciler)


@app.route("/yonetim/dinleyici/<int:no>", methods=["GET", "POST"])
def dinleyici_duzenle(no):
    if request.method == "POST":
        baglanti = baglan()
        try:
            imlec = baglanti.cursor()
            imlec.execute('UPDATE "Kullanici" SET "eposta" = %s, "ad" = %s, "soyad" = %s '
                          'WHERE "kullaniciId" = %s;',
                          (request.form["eposta"], request.form["ad"], request.form["soyad"], no))
            imlec.execute('UPDATE "Dinleyici" SET "dogumTarihi" = %s, "ulke" = %s WHERE "kullaniciId" = %s;',
                          (request.form["dogumTarihi"] or None, request.form["ulke"], no))
            baglanti.commit()
            flash("Dinleyici güncellendi.", "basari")
            return redirect("/yonetim")
        except psycopg2.Error as e:
            baglanti.rollback()
            flash(e.diag.message_primary, "hata")
        finally:
            baglanti.close()

    d = getir('''
        SELECT "Kullanici"."kullaniciId", "eposta", "ad", "soyad", "dogumTarihi", "ulke"
        FROM "Kullanici"
        INNER JOIN "Dinleyici" ON "Kullanici"."kullaniciId" = "Dinleyici"."kullaniciId"
        WHERE "Kullanici"."kullaniciId" = %s;''', (no,))[0]
    return render_template("dinleyici_duzenle.html", d=d)


@app.route("/yonetim/dinleyici/<int:no>/sil", methods=["POST"])
def dinleyici_sil(no):
    calistir('DELETE FROM "Kullanici" WHERE "kullaniciId" = %s;', (no,))
    flash("Dinleyici silindi.", "basari")
    return redirect("/yonetim")


app.run(debug=True)