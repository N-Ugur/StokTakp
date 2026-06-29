# T.C. STAJ GÜNLÜK RAPORU
**Tarih:** 24.06.2026  
**Konu:** Çelikel IT Envanter ve Zimmet Yönetim Sistemi Geliştirmeleri (Gün 2 - Gün 5 Kapsamlı Raporu)  

---

## 📝 Giriş ve Genel Özet
Bu raporda, Flutter (Dart) ve Supabase (PostgreSQL tabanlı bulut veritabanı) teknolojileri kullanılarak geliştirilen **Çelikel IT Envanter ve Zimmet Yönetim Sistemi** masaüstü (Windows) uygulamasında gerçekleştirilen kapsamlı mimari geliştirmeler, hata çözümleri ve yeni özelliklerin kod düzeyindeki mantıkları yer almaktadır. 

Bu rapor kapsamında normal şartlarda 4 güne yayılan (Gün 2, Gün 3, Gün 4 ve Gün 5) geliştirme adımları, yoğun bir çalışma temposuyla **1 gün içerisinde** başarıyla tamamlanmış, test edilmiş ve canlı veritabanı entegrasyonuyla birlikte kararlı hale getirilmiştir.

---

## 🏛️ 1. Bölüm: Veritabanı Mimarisi ve Tablo Yapılandırması

Veritabanı olarak PostgreSQL tabanlı **Supabase** servisleri kullanılmıştır. Sistemdeki tüm işlemler ilişkisel veritabanı kurallarına (Foreign Key constraints) göre tasarlanmıştır.

### A. Yeni Bildirim Tablosunun Oluşturulması (`tbl_bildirim`)
Sistemde adminlerin duyuru yayınlayabilmesi ve personellerin kendi bildirimlerini görebilmesi için yeni bir tablo tanımlanmıştır.

```sql
CREATE TABLE IF NOT EXISTS tbl_bildirim (
    bildirim_id SERIAL PRIMARY KEY,
    baslik VARCHAR(255) NOT NULL,
    icerik TEXT NOT NULL,
    tarih TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    kullanici_id INT REFERENCES tbl_kullanici(kullanici_id) ON DELETE CASCADE,
    okundu BOOLEAN DEFAULT FALSE,
    gonderen_id INT REFERENCES tbl_kullanici(kullanici_id) ON DELETE SET NULL
);
ALTER TABLE tbl_bildirim DISABLE ROW LEVEL SECURITY;
```

#### 🔍 Yeni Başlayanlar İçin Kolay Anlatım (Mantık):
*   **SERIAL PRIMARY KEY:** Veritabanına eklenen her yeni bildirime otomatik olarak 1, 2, 3... gibi benzersiz bir numara verir.
*   **REFERENCES tbl_kullanici... ON DELETE CASCADE:** Bu alan bir dış anahtardır (Foreign Key). Bildirimin hangi personele gönderildiğini belirtir. Eğer o personel sistemden silinirse, ona ait tüm bildirimler de veritabanından otomatik olarak silinir (`CASCADE` bu anlama gelir).
*   **gonderen_id... ON DELETE SET NULL:** Bildirimi gönderen admin işten ayrılır veya hesabı silinirse, bildirim silinmez; sadece gönderen kısmı boş (`NULL`) kalır.
*   **DISABLE ROW LEVEL SECURITY (RLS):** Supabase'in varsayılan güvenlik kurallarını devre dışı bırakarak uygulamamızın bu tabloya doğrudan okuma/yazma yapabilmesini sağlar.

---

## 📱 2. Bölüm: Arayüz ve Kodlama Mantığı (Adım Adım Geliştirmeler)

### 📅 GÜN 2: Cihaz Detay, Düzenleme ve Güvenli Silme Yönetimi
**Amaç:** Sistemdeki cihazların bilgilerini güncellemek ve bir cihazı silerken veritabanındaki zimmet ilişkilerini bozmamak.

#### 1. Cihaz Düzenleme Sayfası (`UrunDuzenleScreen`)
*   **Dosya Konumu:** `lib/screens/urun_duzenle_screen.dart`
*   **Kod Mantığı:**
    Eğer bir cihaz bir personele zimmetlenmişse, durumunun (arızalı, depoda vb.) veya bulunduğu deponun değiştirilmesi mantıksal bir hataya yol açar. Bu yüzden arayüzde şu kontrolü uyguladık:
    ```dart
    // Cihaz zimmetli ise dropdown seçim elemanlarını devre dışı bırakıyoruz
    bool zimmetliMi = widget.cihaz['durum'] == 'ZİMMETLİ';
    
    // UI Kodlarında:
    DropdownButtonFormField<String>(
      value: secilenDurum,
      items: zimmetliMi ? null : durumListesi, // Zimmetliyse seçimi kilitler
      onChanged: zimmetliMi ? null : (yeniDurum) => setState(() => secilenDurum = yeniDurum),
    )
    ```
    *   **Neden Yaptık?** Kullanıcı, personelin elindeki aktif bilgisayarı yanlışlıkla "Depoda" olarak değiştiremesin diye bu kısıtlama eklenmiştir.

#### 2. Güvenli Silme Kontrolü
*   **Dosya Konumu:** `lib/screens/it_ana_sayfa_screen.dart` -> Cihaz Detay Kartı
*   **Kod Mantığı:**
    Bir cihazı silmeden önce veritabanına soruyoruz: *"Bu cihaza ait aktif (teslim alınmamış) bir zimmet var mı?"*
    ```dart
    final aktifZimmet = await Supabase.instance.client
        .from('tbl_zimmet')
        .select()
        .eq('cihaz_id', cihazId)
        .eq('aktif', true)
        .maybeSingle();
    ```
    Eğer sonuç boş değilse (`aktifZimmet != null`), silme butonunu gizliyoruz ve yöneticiye *"Bu cihaz Necati Uğur isimli personele zimmetlidir. Önce iade almalısınız."* uyarısı gösteriyoruz.

---

### 📅 GÜN 3: Depo & Kategori Yönetimi ve IT Canlı Arıza Takibi
**Amaç:** Depo ve kategorileri ekleme/silme panelini oluşturmak ve IT ekibine arızaları anlık bildirmek.

#### 1. Depo & Kategori Yönetimi (`DepoKategoriYonetimScreen`)
*   **Dosya Konumu:** `lib/screens/depo_kategori_yonetim_screen.dart`
*   **Kod Mantığı (Güvenli Silme):**
    Bir depoyu (örneğin "Ana Depo") silersek ve o depoda kayıtlı bilgisayarlar varsa veritabanı hata verir. Bunu önlemek için depoyu silmeden önce bağlı cihaz sayısını sorguluyoruz:
    ```dart
    final bagliCihazSayisi = await Supabase.instance.client
        .from('tbl_cihaz')
        .select('cihaz_id')
        .eq('bulundugu_depo_id', secilenDepoId);
        
    if (bagliCihazSayisi.isNotEmpty) {
      // Silmeyi engelle ve kullanıcıya uyarı göster!
    }
    ```

#### 2. IT Canlı Arıza Takip Zili (Badge Entegrasyonu)
*   **Dosya Konumu:** `lib/screens/it_ana_sayfa_screen.dart`
*   **Kod Mantığı:**
    Yöneticinin arayüzünde sağ üst köşeye bir zil ekledik. Bu zil veritabanından `durum = 'Açık'` olan arıza biletlerinin sayısını çekiyor:
    ```dart
    final acikBiletler = await Supabase.instance.client
        .from('tbl_ariza_takip')
        .select()
        .eq('durum', 'Açık');
    int biletSayisi = acikBiletler.length;
    ```
    Zile tıklandığında açılan listedeki arızalardan birine tıklandığında, yönetici otomatik olarak `ArizaTakipYonetimScreen` (Arıza Yönetim Sayfası) ekranına yönlendiriliyor.

---

### 📅 GÜN 4: İşlem Geçmişi (Audit Logs) ve Excel Dışa Aktarma
**Amaç:** Sistemde yapılan her hareketin günlüğünü tutmak ve listeleri Excel dosyası olarak bilgisayara indirmek.

#### 1. İşlem Geçmişi Ekranı (`IslemGecmisiScreen`)
*   **Dosya Konumu:** `lib/screens/islem_gecmisi_screen.dart`
*   **Kod Mantığı:**
    Sistemde zimmet verilen, iade alınan veya stoğa eklenen her cihazın kaydı `tbl_islem_gecmisi` tablosuna yazılır. Bu ekranda PostgreSQL'in `join` (ilişkili tabloları birleştirme) özelliğini kullanarak verileri çekiyoruz:
    ```dart
    final veriler = await Supabase.instance.client
        .from('tbl_islem_gecmisi')
        .select('*, tbl_cihaz(*), tbl_kullanici(*)');
    ```
    Bu sayede işlem kaydının yanında cihazın modelini ve işlemi yapan personelin adını tek bir sorguda ekrana yazdırabiliyoruz.

#### 2. Excel Rapor Oluşturma ve Farklı Kaydet Entegrasyonu
*   **Kod Mantığı:**
    `excel` paketini kullanarak sanal bir Excel dosyası üretiyoruz:
    ```dart
    var excel = Excel.createExcel();
    Sheet sheetObject = excel['Envanter Raporu'];
    sheetObject.appendRow(["Cihaz Kodu", "Model", "Durum"]); // Başlıklar
    
    // Verileri satır satır ekliyoruz
    for (var cihaz in cihazListesi) {
      sheetObject.appendRow([cihaz['cihaz_kodu'], cihaz['model'], cihaz['durum']]);
    }
    ```
    Oluşturulan bu sanal dosyayı Windows'un standart kaydetme penceresiyle diske yazıyoruz:
    ```dart
    String? path = await FilePicker.platform.saveFile(
      fileName: 'rapor.xlsx',
      allowedExtensions: ['xlsx'],
      type: FileType.custom,
    );
    if (path != null) {
      File(path).writeAsBytesSync(excel.encode()!);
    }
    ```

---

### 📅 GÜN 5: Personel Bildirim Alma ve Yönetici Bildirim Gönderme Paneli
**Amaç:** Personelin kendine ait duyuruları görebilmesi ve yöneticinin duyuru yayınlayabilmesi.

#### 1. Personel Bildirim Çekme Filtresi
*   **Dosya Konumu:** `lib/screens/personel_ana_sayfa_screen.dart`
*   **Kod Mantığı:**
    Personel sadece **genel duyuruları** (herkese açık olan, yani `kullanici_id` değeri boş olanları) ve **doğrudan kendine gönderilen** bildirimleri görmelidir:
    ```dart
    final response = await Supabase.instance.client
        .from('tbl_bildirim')
        .select()
        .or('kullanici_id.is.null,kullanici_id.eq.$aktifKullaniciId');
    ```

#### 2. Güvenli Veritabanı Hata Kontrolü (Safe-Fail)
*   Veritabanında `tbl_bildirim` tablosu silinirse veya henüz kurulmamışsa uygulamanın kilitlenmesini veya çökmesini önlemek için hata bloğunu (catch) güncelledik:
    ```dart
    } catch (e) {
      final errStr = e.toString().toLowerCase();
      if (errStr.contains('tbl_bildirim') && (errStr.contains('not exist') || errStr.contains('42p01'))) {
        // Uygulamayı çökertmek yerine ekrana "Veritabanı Kurulumu Gerekli" diyalogu aç!
        _showKurulumGerekliDialog();
      }
    }
    ```
    Bu sayede sistem hata durumlarında bile çalışmaya devam ederek kullanıcıya rehberlik etmektedir.
---

### 📅 GÜN 6: Arıza Çözümlemede Aynı Kişiye Re-Zimmetleme ve Mobil Excel Desteği
**Amaç:** Arızalanan cihaz tamir edildiğinde depoya alınmak yerine doğrudan sahibine geri verilmesi akışını sağlamak ve Excel indirme modülünün mobil cihazlarda (Android & iOS) çökmesini engellemek.

#### 1. Aynı Kişiye Tekrar Zimmetleme Seçeneği
*   **Dosya Konumu:** `lib/screens/ariza_takip_yonetim_screen.dart`
*   **Kod Mantığı:**
    Yönetici arızalı cihazı tamir edip kullanıcıya geri verdiğinde tek tıkla süreci tamamlar. Bilet kapatılırken arızalı cihazın durumu `Zimmetli` yapılır, eski zimmet `Pasif` edilerek aynı kullanıcıya yeni bir `Aktif` zimmet kaydı açılır:
    ```dart
    // Yeni aktif zimmet kaydı oluşturuluyor
    await client.from('tbl_zimmet').insert({
      'cihaz_id': cihazId,
      'kullanici_id': kullaniciId,
      'durum': 'Aktif'
    });
    ```
    Bu işlem sonucunda `tbl_islem_gecmisi` tablosuna `ZIMMET` log kaydı otomatik işlenir.

#### 2. Mobil Cihazlarda Excel Kaydetme Uyumsuzluğu Çözümü
*   **Dosya Konumları:** `lib/screens/it_ana_sayfa_screen.dart` ve `lib/screens/islem_gecmisi_screen.dart`
*   **Hatanın Sebebi:** Mobil cihazlarda dosya sisteminin güvenlik duvarı (Scoped Storage/Sandbox) nedeniyle doğrudan dosya yoluna yazma (`File.writeAsBytes`) yapılamaz. `FilePicker` kütüphanesi mobile özel olarak doğrudan `bytes` verisine ihtiyaç duyar.
*   **Kod Mantığı (Çözüm):**
    Dosyayı kaydederken `bytes` parametresine Excel dosyasının binary çıktısını doğrudan geçirdik ve `File` nesnesiyle dosya yazma işlemini sadece Masaüstü sistemlerle (Windows/Mac/Linux) sınırladık:
    ```dart
    final bytes = Uint8List.fromList(excel.encode()!);
    String? secilenYol = await FilePicker.platform.saveFile(
      fileName: 'rapor.xlsx',
      bytes: bytes, // Mobil için zorunlu alan
    );
    
    if (secilenYol != null && (Platform.isWindows || Platform.isMacOS || Platform.isLinux)) {
      // Sadece masaüstünde manuel yazıyoruz, mobilde picker kendisi yazar
      final dosya = File(secilenYol);
      await dosya.writeAsBytes(bytes);
    }
    ```

---

## 💻 3. Bölüm: Masaüstü (Windows) Entegrasyonu

*   **Dosya Konumu:** `windows/runner/win32_window.cpp`
*   **Yapılan Değişiklik:**
    Uygulama Windows işletim sisteminde çalıştırıldığında yarım ekran (küçük pencere) olarak başlıyordu. Bunun önüne geçmek için uygulamanın C++ düzeyindeki başlatma kodunu güncelledik.
    *   **Eski Hali:** `ShowWindow(Window(), SW_SHOWNORMAL);` (Pencereyi varsayılan boyutta açar)
    *   **Yeni Hali:** `ShowWindow(Window(), SW_SHOWMAXIMIZED);` (Pencereyi doğrudan ekranı kaplayacak/tam ekran şekilde açar)

---

## 📸 4. Bölüm: Ekran Görüntüleri ve Görsel Kanıtlar (Staj Dosyası İçin Şablon)

*Staj raporunu Word dosyasına aktarırken aşağıdaki başlıklara ilgili ekran görüntülerini eklemeniz önerilir:*

1.  **Görsel 1: Admin Bildirim Gönderme Paneli**  
    *(Profil sekmesindeki Duyuru & Bildirim Gönder butonuna tıklandığında açılan alıcı seçimli ve şık tasarımlı pop-up penceresinin ekran görüntüsü)*
2.  **Görsel 2: Personel Arayüzü Bildirim Zili ve Kırmızı Badge**  
    *(Personel ekranının sağ üst köşesindeki okunmamış bildirim sayısını gösteren rozet tasarımı)*
3.  **Görsel 3: İşlem Geçmişi (Audit Logs) ve Excel İndirme Butonu**  
    *(Sistem hareketlerinin listelendiği tablo yapısı ve sağ üstteki Excel indirme simgesi)*
4.  **Görsel 4: Depo & Kategori Yönetimi Güvenli Silme Engeli**  
    *(İçerisinde cihaz olan bir depoyu silmeye çalışırken sistemin verdiği "Silme Engellendi, Cihaz Mevcut" uyarı kutusu)*

---

**Raporu Hazırlayan Stajyer:** [Adınız Soyadınız]  
**İmza:** ___________________
