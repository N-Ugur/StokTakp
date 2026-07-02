import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:file_picker/file_picker.dart';
import 'package:get/get.dart';
import '../theme/app_theme.dart';

/// Platform bağımsız PDF tutanak üretici servis.
/// Python gerektirmez — mobile, desktop ve web'de çalışır.
class TutanakService {
  // ─── Renk paleti (PDF'te kullanılır) ─────────────────────────────────────
  static final _altin = PdfColor.fromHex('#FFC107');
  static final _koyu = PdfColor.fromHex('#0B1A24');
  static final _ortaKoyu = PdfColor.fromHex('#152A38');
  static final _beyaz = PdfColors.white;
  static final _gri = PdfColor.fromHex('#8E9EAC');

  /// Zimmet tutanağı oluşturur ve kaydeder/paylaşır.
  static Future<void> zimmetTutanagiOlustur({
    required String personelAd,
    required String sicilNo,
    required String itAd,
    required String cihazKodu,
    required String markaModel,
    required String kategoriAdi,
    required int adet,
    required String not,
  }) async {
    final tarihStr = _bugunTarih();
    final doc = await _olustur(
      baslik: 'ZİMMET TUTANAĞI',
      personelAd: personelAd,
      sicilNo: sicilNo,
      itAd: itAd,
      cihazKodu: cihazKodu,
      markaModel: markaModel,
      kategoriAdi: kategoriAdi,
      adet: adet,
      not: not,
      tarih: tarihStr,
      islemTuru: 'Zimmet Teslim',
    );

    final dosyaAdi = 'Zimmet_${sicilNo}_${cihazKodu.isNotEmpty ? '${cihazKodu}_' : ''}$tarihStr.pdf';
    await _kaydetVeyaPaylasEt(doc, dosyaAdi);
  }

  /// İade tutanağı oluşturur ve kaydeder/paylaşır.
  static Future<void> iadeTutanagiOlustur({
    required String personelAd,
    required String sicilNo,
    required String itAd,
    required String cihazKodu,
    required String markaModel,
    required String kategoriAdi,
    required String islemTuru, // 'iade' veya 'ariza'
    required String not,
  }) async {
    final tarihStr = _bugunTarih();
    final baslik = islemTuru == 'ariza' ? 'ARIZA TESLİM TUTANAĞI' : 'İADE TUTANAĞI';
    final doc = await _olustur(
      baslik: baslik,
      personelAd: personelAd,
      sicilNo: sicilNo,
      itAd: itAd,
      cihazKodu: cihazKodu,
      markaModel: markaModel,
      kategoriAdi: kategoriAdi,
      adet: 1,
      not: not,
      tarih: tarihStr,
      islemTuru: islemTuru == 'ariza' ? 'Arıza Teslim' : 'İade',
    );

    final dosyaAdi = 'Iade_${sicilNo}_${cihazKodu.isNotEmpty ? '${cihazKodu}_' : ''}$tarihStr.pdf';
    await _kaydetVeyaPaylasEt(doc, dosyaAdi);
  }

  // ─── PDF Belgesi Oluşturma ────────────────────────────────────────────────
  static Future<Uint8List> _olustur({
    required String baslik,
    required String personelAd,
    required String sicilNo,
    required String itAd,
    required String cihazKodu,
    required String markaModel,
    required String kategoriAdi,
    required int adet,
    required String not,
    required String tarih,
    required String islemTuru,
  }) async {
    final pdf = pw.Document();

    // Logo yükle
    pw.MemoryImage? logo;
    try {
      final logoBytes = await rootBundle.load('assets/images/celikel_logo.jpg');
      logo = pw.MemoryImage(logoBytes.buffer.asUint8List());
    } catch (_) {
      logo = null;
    }

    // Font yükle
    final fontData = await rootBundle.load('assets/fonts/Inter-Regular.ttf');
    final boldData = await rootBundle.load('assets/fonts/Inter-Bold.ttf');
    final font = pw.Font.ttf(fontData);
    final boldFont = pw.Font.ttf(boldData);

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(0),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              // ── Üst Başlık Bandı ──────────────────────────────────────────
              pw.Container(
                color: _koyu,
                padding: const pw.EdgeInsets.symmetric(horizontal: 32, vertical: 20),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'ÇELİKEL HOLDİNG A.Ş.',
                          style: pw.TextStyle(
                            font: boldFont,
                            color: _altin,
                            fontSize: 16,
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'IT Departmanı Envanter Yönetim Sistemi',
                          style: pw.TextStyle(font: font, color: _gri, fontSize: 10),
                        ),
                      ],
                    ),
                    if (logo != null)
                      pw.Image(logo, height: 48)
                    else
                      pw.Text('ÇELİKEL', style: pw.TextStyle(font: boldFont, color: _altin, fontSize: 18)),
                  ],
                ),
              ),

              // ── Altın Şerit ───────────────────────────────────────────────
              pw.Container(height: 4, color: _altin),

              // ── Belge Başlığı ─────────────────────────────────────────────
              pw.Container(
                color: _ortaKoyu,
                padding: const pw.EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                child: pw.Center(
                  child: pw.Text(
                    baslik,
                    style: pw.TextStyle(font: boldFont, color: _altin, fontSize: 20, letterSpacing: 2),
                  ),
                ),
              ),

              // ── İçerik Alanı ──────────────────────────────────────────────
              pw.Expanded(
                child: pw.Container(
                  color: _beyaz,
                  padding: const pw.EdgeInsets.all(32),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                    children: [
                      // Tarih + İşlem No
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          _bilgiSatiri(font, boldFont, 'Tarih:', tarih),
                          _bilgiSatiri(font, boldFont, 'İşlem Türü:', islemTuru),
                        ],
                      ),
                      pw.SizedBox(height: 20),

                      // Personel Bilgileri
                      _bolumBasligi(boldFont, font, 'PERSONEL BİLGİLERİ'),
                      pw.SizedBox(height: 8),
                      _tablo(font, boldFont, [
                        ['Ad Soyad', personelAd],
                        ['Sicil No', sicilNo],
                      ]),
                      pw.SizedBox(height: 20),

                      // Cihaz Bilgileri
                      _bolumBasligi(boldFont, font, 'CİHAZ BİLGİLERİ'),
                      pw.SizedBox(height: 8),
                      _tablo(font, boldFont, [
                        ['Cihaz Kodu', cihazKodu.isNotEmpty ? cihazKodu : '—'],
                        ['Marka / Model', markaModel],
                        ['Kategori', kategoriAdi],
                        ['Adet', '$adet'],
                      ]),
                      pw.SizedBox(height: 20),

                      // Açıklama / Not
                      if (not.isNotEmpty) ...[
                        _bolumBasligi(boldFont, font, 'AÇIKLAMA / NOT'),
                        pw.SizedBox(height: 8),
                        pw.Container(
                          padding: const pw.EdgeInsets.all(12),
                          decoration: pw.BoxDecoration(
                            border: pw.Border.all(color: _altin, width: 0.5),
                            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
                          ),
                          child: pw.Text(not, style: pw.TextStyle(font: font, fontSize: 11)),
                        ),
                        pw.SizedBox(height: 20),
                      ],

                      pw.Spacer(),

                      // İmza Alanları
                      pw.Row(
                        children: [
                          pw.Expanded(
                            child: _imzaAlani(font, boldFont, 'Teslim Eden (IT Yetkilisi)', itAd),
                          ),
                          pw.SizedBox(width: 40),
                          pw.Expanded(
                            child: _imzaAlani(font, boldFont, 'Teslim Alan (Personel)', personelAd),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // ── Alt Footer ───────────────────────────────────────────────
              pw.Container(
                color: _koyu,
                padding: const pw.EdgeInsets.symmetric(horizontal: 32, vertical: 10),
                child: pw.Center(
                  child: pw.Text(
                    'Bu belge Çelikel Holding IT Envanter Yönetim Sistemi tarafından otomatik oluşturulmuştur.',
                    style: pw.TextStyle(font: font, color: _gri, fontSize: 8),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );

    return pdf.save();
  }

  // ─── Yardımcı Widget'lar ──────────────────────────────────────────────────
  static pw.Widget _bolumBasligi(pw.Font bold, pw.Font regular, String baslik) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 10),
      decoration: pw.BoxDecoration(
        color: PdfColor.fromHex('#0B1A24'),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
      ),
      child: pw.Text(baslik, style: pw.TextStyle(font: bold, color: PdfColor.fromHex('#FFC107'), fontSize: 10, letterSpacing: 1)),
    );
  }

  static pw.Widget _tablo(pw.Font font, pw.Font bold, List<List<String>> satirlar) {
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColor.fromHex('#E0E0E0'), width: 0.5),
      columnWidths: {0: const pw.FlexColumnWidth(1), 1: const pw.FlexColumnWidth(2)},
      children: satirlar.map((satir) {
        return pw.TableRow(
          children: [
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              child: pw.Text(satir[0], style: pw.TextStyle(font: bold, fontSize: 10, color: PdfColor.fromHex('#333333'))),
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              child: pw.Text(satir[1], style: pw.TextStyle(font: font, fontSize: 10)),
            ),
          ],
        );
      }).toList(),
    );
  }

  static pw.Widget _bilgiSatiri(pw.Font font, pw.Font bold, String etiket, String deger) {
    return pw.Row(
      children: [
        pw.Text(etiket, style: pw.TextStyle(font: bold, fontSize: 10, color: PdfColor.fromHex('#555555'))),
        pw.SizedBox(width: 6),
        pw.Text(deger, style: pw.TextStyle(font: font, fontSize: 10)),
      ],
    );
  }

  static pw.Widget _imzaAlani(pw.Font font, pw.Font bold, String unvan, String isim) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        pw.Container(height: 40),
        pw.Container(height: 0.5, color: PdfColor.fromHex('#333333')),
        pw.SizedBox(height: 6),
        pw.Text(unvan, style: pw.TextStyle(font: bold, fontSize: 9, color: PdfColor.fromHex('#555555'))),
        pw.SizedBox(height: 2),
        pw.Text(isim, style: pw.TextStyle(font: font, fontSize: 10)),
      ],
    );
  }

  // ─── Platform'a Göre Kaydet / Paylaş ──────────────────────────────────────
  static Future<void> _kaydetVeyaPaylasEt(Uint8List bytes, String dosyaAdi) async {
    if (kIsWeb) {
      // Web: tarayıcıdan indir
      await Printing.sharePdf(bytes: bytes, filename: dosyaAdi);
    } else if (Platform.isAndroid || Platform.isIOS) {
      // Mobile: yazdır/paylaş sayfasını aç (PDF görüntüleyici + paylaş + yazdır)
      await Printing.layoutPdf(
        onLayout: (_) async => bytes,
        name: dosyaAdi,
      );
    } else {
      // Desktop (Windows/macOS/Linux): dosya kaydet dialog
      final path = await FilePicker.platform.saveFile(
        dialogTitle: 'Tutanağı Kaydet',
        fileName: dosyaAdi,
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );
      if (path != null) {
        final filePath = path.endsWith('.pdf') ? path : '$path.pdf';
        await File(filePath).writeAsBytes(bytes);
        Get.snackbar('Başarılı', 'Tutanak kaydedildi:\n$filePath',
            backgroundColor: AppColors.success, colorText: const Color(0xFFFFFFFF));
      }
    }
  }

  static String _bugunTarih() {
    final now = DateTime.now();
    return '${now.day.toString().padLeft(2, '0')}'
        '.${now.month.toString().padLeft(2, '0')}'
        '.${now.year}';
  }
}
