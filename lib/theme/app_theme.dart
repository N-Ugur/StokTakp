import 'package:flutter/material.dart';

/// Çelikel Marka Renk Paleti ve Tasarım Bileşenleri.
/// Kaynak: https://www.celikel.eu/ (Kurumsal Web Sitesi Tasarımı)
/// Tasarım Dili: Altın sarısı (#FDB913) ile koyu petrol tonlarının kontrastı.
class AppColors {
  // ── Çelikel Marka Renkleri ──────────────────────────────────────────────
  /// Altın sarısı — Çelikel logosundan ve kurumsal kimliğinden alınan ana renk
  static const Color celikelGold = Color(0xFFFDB913);
  /// Koyu altın — Vurgular ve butonların gölgeli kenarları için
  static const Color celikelGoldDark = Color(0xFFE09A00);
  /// Açık altın — Buton parlamaları ve aktif durumlar için
  static const Color celikelGoldLight = Color(0xFFFFCF4D);

  /// Koyu petrol — Web sitesinin koyu zemin ve başlıklarından alınan ton
  static const Color celikelDark = Color(0xFF173B4A);
  /// Daha koyu petrol — Ara zeminler ve kart çerçeveleri için
  static const Color celikelDarker = Color(0xFF0F2733);
  /// En koyu petrol — Uygulama ana zemin arka plan rengi
  static const Color celikelDarkest = Color(0xFF0A1C25);

  // ── Arka Plan Renkleri (Sıralı Koyu Tonlar) ──────────────────────────────
  /// Ana arka plan rengi (Scaffold zemin)
  static const Color bgDark = Color(0xFF0A1C25);
  /// Orta koyuluktaki arka plan (Yarı saydam paneller için)
  static const Color bgMid = Color(0xFF0F2733);
  /// Kart zemin rengi (İçeriklerin yer aldığı paneller)
  static const Color bgCard = Color(0xFF132D3A);
  /// Giriş alanlarının (TextField) zemin rengi
  static const Color bgInput = Color(0xFF1A3A4A);

  // ── Metin Renkleri ────────────────────────────────────────────────────────
  /// Birincil metin rengi (Kirli beyaz, göz yormayan ton)
  static const Color textPrimary = Color(0xFFF5F0E8);
  /// İkincil metin rengi (Gri-mavi, açıklamalar için)
  static const Color textSecondary = Color(0xFFB0BEC5);
  /// İpucu/Placeholder metin rengi
  static const Color textHint = Color(0xFF607D8B);

  // ── Durum Bildirim Renkleri ───────────────────────────────────────────────
  /// Başarılı işlemler (Zimmet verildi, iade alındı vb.)
  static const Color success = Color(0xFF00C853);
  /// Uyarı durumları (Beklemede, arıza kontrolü vb.)
  static const Color warning = Color(0xFFFDB913);
  /// Hatalı/Kritik durumlar (Arızalı, hurda cihazlar, giriş hataları)
  static const Color error = Color(0xFFD32F2F);
  /// Bilgi mesajları
  static const Color info = Color(0xFF0288D1);

  // ── Renk Gradyanları (Görsel Premium Etki İçin) ──────────────────────────

  /// Sayfa zemin gradyanı: Koyu petrolden hafifçe daha açık petrole geçiş
  static const LinearGradient backgroundGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF0A1C25),
      Color(0xFF0F2733),
      Color(0xFF132D3A),
    ],
    stops: [0.0, 0.5, 1.0],
  );

  /// Buton gradyanı: Soldan sağa altın sarısı tonları geçişi
  static const LinearGradient buttonGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [
      Color(0xFFE09A00),
      Color(0xFFFDB913),
      Color(0xFFFFCF4D),
    ],
  );

  /// Kart gradyanı: Kart içi derinlik hissi için
  static const LinearGradient cardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF132D3A),
      Color(0xFF1A3A4A),
    ],
  );

  /// Logo ve parlayan halka gradyanı (Altın tonları)
  static const LinearGradient goldRingGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFFFCF4D),
      Color(0xFFFDB913),
      Color(0xFFE09A00),
    ],
  );
}

/// Uygulamanın genel tema ayarlarının tanımlandığı sınıf.
/// Tüm widget'lar bu temadaki renk ve tipografi kurallarına göre otomatik şekillenir.
class AppTheme {
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true, // Material 3 tasarım standardını etkinleştirir
      brightness: Brightness.dark, // Karanlık mod modu
      fontFamily: 'Inter', // Varsayılan yazı tipi ailesi
      scaffoldBackgroundColor: AppColors.bgDark, // Varsayılan sayfa zemin rengi
      
      // Genel renk şeması haritası
      colorScheme: const ColorScheme.dark(
        primary: AppColors.celikelGold,
        secondary: AppColors.celikelGoldLight,
        surface: AppColors.bgCard,
        error: AppColors.error,
        onPrimary: Color(0xFF0A1C25),
        onSecondary: Color(0xFF0A1C25),
      ),
      
      // Tipografi ve yazı boyutu/kalınlık şeması
      textTheme: const TextTheme(
        displayLarge: TextStyle(
          fontFamily: 'Inter',
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w700,
          fontSize: 32,
        ),
        headlineLarge: TextStyle(
          fontFamily: 'Inter',
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w600,
          fontSize: 24,
        ),
        titleLarge: TextStyle(
          fontFamily: 'Inter',
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w600,
          fontSize: 18,
        ),
        bodyLarge: TextStyle(
          fontFamily: 'Inter',
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w400,
          fontSize: 16,
        ),
        bodyMedium: TextStyle(
          fontFamily: 'Inter',
          color: AppColors.textSecondary,
          fontWeight: FontWeight.w400,
          fontSize: 14,
        ),
      ),
      
      // Metin giriş alanlarının (TextField) varsayılan görünüm şeması
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.bgInput,
        // Standart kenarlık yapısı
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
              color: Color(0xFF1E4A5E), width: 1),
        ),
        // Aktif olmayan durum kenarlığı
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
              color: Color(0xFF1E4A5E), width: 1),
        ),
        // Odaklanılmış (Focus) durum kenarlığı (Altın sarısı kalın kenarlık)
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
              color: AppColors.celikelGold, width: 2),
        ),
        // Hata durum kenarlığı (Kırmızı ince kenarlık)
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
              const BorderSide(color: AppColors.error, width: 1),
        ),
        hintStyle: const TextStyle(
          fontFamily: 'Inter',
          color: AppColors.textHint,
          fontSize: 14,
        ),
        labelStyle: const TextStyle(
          fontFamily: 'Inter',
          color: AppColors.textSecondary,
          fontSize: 14,
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      ),
    );
  }
}
