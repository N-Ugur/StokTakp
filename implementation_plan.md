# GetX Mimarisine Geçiş Yol Haritası

## 📋 Mevcut Durum Analizi

### Proje: Çelikel IT Envanter ve Zimmet Yönetim Sistemi

**Mevcut Mimari Sorunları:**
- Her ekran kendi verisini `setState()` ile yönetiyor
- `kullanici` Map nesnesi her ekrana `constructor` (yapıcı) parametresi olarak geçiliyor
- Aynı Supabase sorguları birden fazla ekranda tekrarlanıyor (örn: `_fetchNotifications` hem IT hem Personel ekranında)
- `Navigator.of(context).push(MaterialPageRoute(...))` ile manuel ekran geçişleri
- Bellek yönetimi manuel (`dispose()` ile controller'lar temizleniyor)
- Filtre ve arama işlemleri doğrudan `State` sınıfı içinde

**Mevcut Dosya Yapısı:**
```
lib/
├── main.dart                          (48 satır)
├── theme/app_theme.dart
├── widgets/common_widgets.dart
├── data/                              (BOŞ — henüz kullanılmıyor)
└── screens/
    ├── login_screen.dart              (674 satır)
    ├── it_ana_sayfa_screen.dart       (3132 satır — ÇOK BÜYÜK!)
    ├── personel_ana_sayfa_screen.dart (1956 satır — BÜYÜK)
    ├── ariza_takip_yonetim_screen.dart (739 satır)
    ├── zimmet_ver_screen.dart         (409 satır)
    ├── iade_ariza_al_screen.dart      (602 satır)
    ├── kullanici_yonetim_screen.dart  (1090 satır)
    ├── depo_kategori_yonetim_screen.dart (...)
    ├── islem_gecmisi_screen.dart      (...)
    ├── urun_ekle_screen.dart          (...)
    ├── urun_duzenle_screen.dart       (...)
    └── zimmetlerim_screen.dart        (...)
```

---

## 🎯 Hedef: GetX Mimarisine Geçiş

### GetX'in Sunacağı Avantajlar:
1. **`Get.find<AuthController>().kullanici`** — kullanıcı bilgisi her yerden erişilebilir, constructor'a gerek yok
2. **`Get.toNamed('/it-anasayfa')`** — route yönetimi merkezi, temiz
3. **`Obx(() => ...)`** — sadece değişen widget rebuild olur, performans artar
4. **`GetxController`** — iş mantığı ekrandan ayrılır, test edilebilir olur
5. **Dependency Injection (bağımlılık enjeksiyonu)** — `Get.put()` ve `Get.lazyPut()` ile controller'lar yönetilir

---

## 🗺️ Yol Haritası — 4 Aşama

### AŞAMA 1: Temel Kurulum (Değişiklik: pubspec.yaml, main.dart)
- `get` paketi ekle → `pubspec.yaml`
- `MaterialApp` → `GetMaterialApp` olarak değiştir
- Route tablosu oluştur (`AppRoutes`)
- **Tahmini süre:** 30 dakika

### AŞAMA 2: AuthController (Giriş & Kullanıcı Verisi)
- `AuthController` oluştur → Giriş işlemi, kullanıcı bilgisi, çıkış yapma, şifre değiştirme
- `LoginScreen` → GetX'e taşı
- **Tahmini süre:** 1 saat

### AŞAMA 3: Feature Controller'lar (İş Mantığı)
- `CihazController` → Cihaz listesi, filtreleme, istatistikler
- `ZimmetController` → Zimmet listesi ve filtre
- `ArizaController` → Arıza takip listesi ve filtre
- `BildirimController` → Bildirimler (IT + Personel)
- `KullaniciController` → Kullanıcı yönetimi
- **Tahmini süre:** 2-3 saat

### AŞAMA 4: Ekranları GetX'e Bağla
- Her ekran widget'ı sadeleşir (sadece UI kodu kalır)
- `setState()` → `Obx(() => ...)` veya `GetBuilder` ile değiştirilir
- `Navigator.push()` → `Get.toNamed()` ile değiştirilir
- **Tahmini süre:** 2-3 saat

---

## 📁 Yeni Dosya Yapısı (Hedef)

```
lib/
├── main.dart                              ← GetMaterialApp + route tanımları
├── theme/app_theme.dart                   ← Değişmez
├── widgets/common_widgets.dart            ← Değişmez
├── routes/
│   └── app_routes.dart                    ← [YENİ] Route sabitleri
├── controllers/
│   ├── auth_controller.dart               ← [YENİ] Giriş/çıkış/kullanıcı
│   ├── cihaz_controller.dart              ← [YENİ] Cihaz listesi + filtre + istatistikler
│   ├── zimmet_controller.dart             ← [YENİ] Zimmet listesi + filtre
│   ├── ariza_controller.dart              ← [YENİ] Arıza takip listesi + filtre
│   ├── bildirim_controller.dart           ← [YENİ] Bildirim listesi + okundu işlemi
│   └── kullanici_controller.dart          ← [YENİ] Kullanıcı yönetimi
└── screens/
    ├── login_screen.dart                  ← Sadeleşir (~200 satır)
    ├── it_ana_sayfa_screen.dart           ← Sadeleşir (3132 → ~600 satır)
    ├── personel_ana_sayfa_screen.dart     ← Sadeleşir (1956 → ~500 satır)
    ├── ariza_takip_yonetim_screen.dart    ← Sadeleşir
    ├── zimmet_ver_screen.dart             ← Sadeleşir
    ├── iade_ariza_al_screen.dart          ← Sadeleşir
    └── ...diğerleri
```

---

## 🔧 Detaylı Uygulama Planı

### 1. pubspec.yaml — `get` paketi eklenir
```yaml
dependencies:
  get: ^4.6.6
```

### 2. AppRoutes — Route Sabitleri
```dart
// lib/routes/app_routes.dart
abstract class Routes {
  static const login = '/login';
  static const itAnasayfa = '/it-anasayfa';
  static const personelAnasayfa = '/personel-anasayfa';
  static const zimmetVer = '/zimmet-ver';
  static const iadeArizaAl = '/iade-ariza-al';
  static const arizaTakip = '/ariza-takip';
  static const kullaniciYonetim = '/kullanici-yonetim';
  static const depokategoriYonetim = '/depo-kategori';
  static const islemGecmisi = '/islem-gecmisi';
  static const urunEkle = '/urun-ekle';
  static const urunDuzenle = '/urun-duzenle';
}
```

### 3. AuthController
```dart
// lib/controllers/auth_controller.dart
class AuthController extends GetxController {
  // Reaktif değişkenler — değişince UI otomatik güncellenir
  final kullanici = Rxn<Map<String, dynamic>>();   // null olabilir
  final isLoading = false.obs;
  final errorMessage = RxnString();

  // Giriş yap
  Future<void> girisYap(String sicil, String sifre) async { ... }
  // Çıkış yap
  void cikisYap() { kullanici.value = null; Get.offAllNamed(Routes.login); }
  // Şifre değiştir
  Future<void> sifreDegistir(String mevcutSifre, String yeniSifre) async { ... }
}
```

### 4. CihazController (en büyük kazanım)
```dart
// lib/controllers/cihaz_controller.dart
class CihazController extends GetxController {
  final cihazlar = <Map<String, dynamic>>[].obs;
  final filtrelenmis = <Map<String, dynamic>>[].obs;
  final isLoading = false.obs;
  final aramaMetni = ''.obs;
  final istatistikler = <String, String>{}.obs;

  Future<void> cihazlariGetir() async { ... }
  void filtrele(String query) { ... }
}
```

---

## ⚠️ Dikkat Edilecek Noktalar

> [!IMPORTANT]
> **Animasyonlar korunacak.** Mevcut `AnimationController` + `TickerProviderStateMixin` yapısı GetX ile uyumludur ve değiştirilmeyecek. Sadece veri yönetimi GetX'e taşınacak.

> [!IMPORTANT]
> **Aşamalı geçiş.** Her aşama tamamlandıktan sonra uygulama test edilecek. Tek seferde her şey değiştirilmeyecek.

> [!WARNING]
> **`it_ana_sayfa_screen.dart` (3132 satır) en karmaşık dosya.** Bu ekran birçok alt widget içeriyor. Controller'a taşınacak mantık dikkatli seçilmeli.

---

## ✅ Onay Bekleniyor

Aşağıdaki konularda kararınızı beklemekteyim:

1. **Hangi aşamadan başlayalım?** (Önerilen: Aşama 1 → Kurulum, hemen ardından Aşama 2 → Auth)
2. **Tüm aşamaları tek seferinde mi yapalım, yoksa aşama aşama mı?**
3. **Var olan animasyonlar ve görsel tasarım korunacak mı?** (Evet/Hayır)
