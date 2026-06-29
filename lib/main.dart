import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'theme/app_theme.dart';
import 'screens/login_screen.dart';
import 'screens/it_ana_sayfa_screen.dart';
import 'screens/personel_ana_sayfa_screen.dart';
import 'screens/zimmet_ver_screen.dart';
import 'screens/iade_ariza_al_screen.dart';
import 'screens/urun_ekle_screen.dart';
import 'screens/urun_duzenle_screen.dart';
import 'screens/depo_kategori_yonetim_screen.dart';
import 'screens/kullanici_yonetim_screen.dart';
import 'screens/ariza_takip_yonetim_screen.dart';
import 'screens/islem_gecmisi_screen.dart';
import 'routes/app_routes.dart';
import 'controllers/auth_controller.dart';

/// Uygulamanın ana giriş noktası.
/// Burada asenkron başlatmalar, Supabase entegrasyonu ve sistem arayüz ayarları yapılır.
void main() async {
  // Flutter widget ağacının başlatıldığından emin oluyoruz (Asenkron çağrılar öncesi zorunludur)
  WidgetsFlutterBinding.ensureInitialized();

  // Supabase Veritabanı Bağlantısı Başlatma
  // Supabase.initialize metodu, uygulamanın Supabase servislerine erişimini sağlar.
  await Supabase.initialize(
    url: 'https://tvgbollfctcxxtwywzab.supabase.co',
    anonKey: 'sb_publishable_r6_Y9cwvPPiZ3v7OwAkObQ_LKX88NwK',
  );

  // Sistem durum çubuğu (Status Bar) ve gezinme çubuğu (Navigation Bar) renk ayarları
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent, // Üst durum çubuğunu şeffaf yapar
      statusBarIconBrightness: Brightness.light, // Durum çubuğu ikonlarını açık renk (beyaz) yapar
      systemNavigationBarColor: AppColors.bgDark, // Alt navigasyon çubuğu rengi
      systemNavigationBarIconBrightness: Brightness.light, // Alt gezinme çubuğu ikon rengi
    ),
  );

  // Uygulamayı başlat
  runApp(const CelikelEnvanterApp());
}

/// Çelikel Envanter ve Zimmet Yönetim Sistemi ana GetMaterialApp sınıfı.
/// GetX ile çalışabilmek için MaterialApp → GetMaterialApp olarak değiştirildi.
class CelikelEnvanterApp extends StatelessWidget {
  const CelikelEnvanterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Çelikel IT Envanter Sistemi',
      debugShowCheckedModeBanner: false, // Sağ üstteki "Debug" bandını kaldırır
      theme: AppTheme.darkTheme, // Uygulama için tanımlanmış özel karanlık temayı uygular

      // GetX: Global AuthController — uygulama boyunca tek bir kullanıcı oturumu yönetir
      initialBinding: BindingsBuilder(() {
        Get.put(AuthController(), permanent: true);
      }),

      // Başlangıç route'u: Giriş ekranı
      initialRoute: Routes.login,

      // Tüm uygulama route'larının merkezi tablosu
      // Her route bir ekrana karşılık gelir, parametreler Get.arguments ile taşınır
      getPages: [
        GetPage(name: Routes.login, page: () => const LoginScreen()),
        GetPage(
          name: Routes.itAnasayfa,
          page: () => const ItAnaSayfaScreen(),
        ),
        GetPage(
          name: Routes.personelAnasayfa,
          page: () => const PersonelAnaSayfaScreen(),
        ),
        GetPage(
          name: Routes.zimmetVer,
          page: () => const ZimmetVerScreen(),
        ),
        GetPage(
          name: Routes.iadeArizaAl,
          page: () => const IadeArizaAlScreen(),
        ),
        GetPage(
          name: Routes.urunEkle,
          page: () => const UrunEkleScreen(),
        ),
        GetPage(
          name: Routes.urunDuzenle,
          page: () {
            final args = Get.arguments as Map<String, dynamic>;
            return UrunDuzenleScreen(
              cihaz: args['cihaz'] as Map<String, dynamic>,
            );
          },
        ),
        GetPage(
          name: Routes.depoKategoriYonetim,
          page: () => const DepoKategoriYonetimScreen(),
        ),
        GetPage(
          name: Routes.kullaniciYonetim,
          page: () => const KullaniciYonetimScreen(),
        ),
        GetPage(
          name: Routes.arizaTakip,
          page: () => const ArizaTakipYonetimScreen(),
        ),
        GetPage(
          name: Routes.islemGecmisi,
          page: () => const IslemGecmisiScreen(),
        ),
      ],
    );
  }
}
