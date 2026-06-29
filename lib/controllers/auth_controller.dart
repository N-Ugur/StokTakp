import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../routes/app_routes.dart';

/// Uygulama boyunca tek bir oturum yöneten kimlik doğrulama controller'ı.
/// GetX ile `permanent: true` ayarlandığından uygulama boyunca bellekte kalır.
///
/// Kullanım:
///   final auth = Get.find<AuthController>();
///   auth.kullanici.value  → giriş yapan kullanıcı Map
///   auth.isLoading.value  → yükleniyor durumu
class AuthController extends GetxController {
  // ─── Reaktif Değişkenler ────────────────────────────────────────────────────
  // Rxn<T>: null olabilen reaktif tip. Değişince Obx widget'ları yeniden çizilir.
  final kullanici = Rxn<Map<String, dynamic>>();

  // RxBool: true/false tutan reaktif bool
  final isLoading = false.obs;

  // RxnString: null olabilen reaktif String (hata mesajı için)
  final errorMessage = RxnString();

  // ─── Supabase Client ────────────────────────────────────────────────────────
  final _client = Supabase.instance.client;

  // ─── Giriş Yap ──────────────────────────────────────────────────────────────
  /// Sicil numarası ve şifre ile sisteme giriş yapar.
  /// Başarılıysa kullanıcının rolüne göre ilgili ana sayfaya yönlendirir.
  Future<void> girisYap(String sicil, String sifre) async {
    isLoading.value = true;
    errorMessage.value = null;

    try {
      final response = await _client
          .from('tbl_kullanici')
          .select('*, tbl_rol(*)')
          .eq('sicil_no', sicil.trim())
          .eq('sifre', sifre.trim())
          .maybeSingle();

      if (response == null) {
        errorMessage.value = 'Sicil numarası veya şifre hatalı.';
        return;
      }

      // Kullanıcıyı kaydet
      kullanici.value = Map<String, dynamic>.from(response);

      // Role göre yönlendir
      final rolAdi = (response['tbl_rol']?['rol_adi'] ?? '').toString();
      if (rolAdi == 'IT Yetkilisi') {
        Get.offAllNamed(Routes.itAnasayfa, arguments: kullanici.value);
      } else {
        Get.offAllNamed(Routes.personelAnasayfa, arguments: kullanici.value);
      }
    } catch (e) {
      errorMessage.value = 'Bir hata oluştu: $e';
    } finally {
      isLoading.value = false;
    }
  }

  // ─── Çıkış Yap ──────────────────────────────────────────────────────────────
  /// Kullanıcı oturumunu temizler ve giriş ekranına yönlendirir.
  void cikisYap() {
    kullanici.value = null;
    errorMessage.value = null;
    Get.offAllNamed(Routes.login);
  }

  // ─── Şifre Değiştir ─────────────────────────────────────────────────────────
  /// Mevcut şifreyi doğrulayarak yeni şifre kaydeder.
  /// Döndürdüğü String null ise işlem başarılı, değilse hata mesajıdır.
  Future<String?> sifreDegistir(String mevcutSifre, String yeniSifre) async {
    if (kullanici.value == null) return 'Oturum bulunamadı.';

    final kullaniciId = kullanici.value!['kullanici_id'];

    try {
      // 1. ADIM: Mevcut şifreyi doğrula
      final kontrol = await _client
          .from('tbl_kullanici')
          .select('kullanici_id')
          .eq('kullanici_id', kullaniciId)
          .eq('sifre', mevcutSifre.trim())
          .maybeSingle();

      if (kontrol == null) {
        return 'Mevcut şifre yanlış.';
      }

      // 2. ADIM: Yeni şifreyi kaydet
      await _client
          .from('tbl_kullanici')
          .update({'sifre': yeniSifre.trim()})
          .eq('kullanici_id', kullaniciId);

      return null; // null = başarılı
    } catch (e) {
      return 'Şifre değiştirilemedi: $e';
    }
  }
}
