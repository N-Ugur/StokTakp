import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'theme/app_theme.dart';
import 'screens/login_screen.dart';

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

/// Çelikel Envanter ve Zimmet Yönetim Sistemi ana MaterialApp sınıfı.
class CelikelEnvanterApp extends StatelessWidget {
  const CelikelEnvanterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Çelikel IT Envanter Sistemi',
      debugShowCheckedModeBanner: false, // Sağ üstteki "Debug" bandını kaldırır
      theme: AppTheme.darkTheme, // Uygulama için tanımlanmış özel karanlık temayı uygular
      home: const LoginScreen(), // Uygulamanın açılış ekranı olarak Giriş Ekranını ayarlar
    );
  }
}
