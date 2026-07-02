import "dart:io";
import "package:flutter/foundation.dart";
import "package:get/get.dart";
import "package:supabase_flutter/supabase_flutter.dart";
import "package:excel/excel.dart" hide Border;
import "package:file_picker/file_picker.dart";
import "package:printing/printing.dart";

class IslemGecmisiController extends GetxController {
  final loglar = <Map<String, dynamic>>[].obs;
  final filtrelenmisLoglar = <Map<String, dynamic>>[].obs;
  final isLoading = false.obs;
  final isExporting = false.obs;
  final seciliFiltre = "Tümü".obs;
  final aramaMetni = "".obs;
  
  final _client = Supabase.instance.client;

  @override
  void onInit() {
    super.onInit();
    debounce(aramaMetni, (_) => filtrele(), time: const Duration(milliseconds: 300));
    ever(seciliFiltre, (_) => filtrele());
    loglariYukle();
  }

  Future<void> loglariYukle() async {
    isLoading.value = true;
    try {
      var query = _client
          .from("tbl_islem_gecmisi")
          .select("*, tbl_cihaz(*), kullanici:tbl_kullanici!tbl_islem_gecmisi_kullanici_id_fkey(*), islem_yapan:tbl_kullanici!tbl_islem_gecmisi_islem_yapan_id_fkey(*)");

      final args = Get.arguments;
      if (args != null && args is Map<String, dynamic> && args["personelId"] != null) {
        query = query.eq("kullanici_id", args["personelId"]);
      }

      final response = await query.order("islem_tarihi", ascending: false);
      loglar.assignAll(List<Map<String, dynamic>>.from(response));
      filtrele();
    } catch (e) {
      Get.snackbar("Hata", "Islem gecmisi yuklenirken hata: $e");
    } finally {
      isLoading.value = false;
    }
  }

  void filtrele() {
    final query = aramaMetni.value.trim().toLowerCase();
    final filterType = seciliFiltre.value;

    final filtered = loglar.where((log) {
      // 1. İşlem Tipi Filtresi
      if (filterType != "Tümü") {
        if (log["islem_tipi"] != filterType) {
          return false;
        }
      }

      // 2. Arama Sorgusu Filtresi
      if (query.isEmpty) return true;

      final cihaz = log["tbl_cihaz"] ?? {};
      final personel = log["kullanici"] ?? {};
      final islemYapan = log["islem_yapan"] ?? {};

      final cihazKod = (cihaz["cihaz_kodu"] ?? "").toString().toLowerCase();
      final cihazModel = (cihaz["marka_model"] ?? "").toString().toLowerCase();
      final personelAd = (personel["ad_soyad"] ?? "").toString().toLowerCase();
      final personelSicil = (personel["sicil_no"] ?? "").toString().toLowerCase();
      final yapanAd = (islemYapan["ad_soyad"] ?? "").toString().toLowerCase();
      final islemTipiTr = getIslemTipiAdi(log["islem_tipi"]).toLowerCase();

      return cihazKod.contains(query) ||
          cihazModel.contains(query) ||
          personelAd.contains(query) ||
          personelSicil.contains(query) ||
          yapanAd.contains(query) ||
          islemTipiTr.contains(query);
    }).toList();

    filtrelenmisLoglar.assignAll(filtered);
  }

  String getIslemTipiAdi(String? tip) {
    switch (tip) {
      case "STOK_EKLE":
        return "Stok Eklendi";
      case "ZIMMET":
        return "Zimmet Verildi";
      case "IADE":
        return "İade Alındı";
      case "ARIZA":
        return "Arıza/Hurdaya Ayrıldı";
      default:
        return tip ?? "Bilinmeyen İşlem";
    }
  }

  String formatTarih(String? tarihStr) {
    if (tarihStr == null || tarihStr.isEmpty) return "—";
    try {
      final dt = DateTime.parse(tarihStr).toLocal();
      final gun = dt.day.toString().padLeft(2, "0");
      final ay = dt.month.toString().padLeft(2, "0");
      final yil = dt.year;
      final saat = dt.hour.toString().padLeft(2, "0");
      final dakika = dt.minute.toString().padLeft(2, "0");
      return "$gun.$ay.$yil $saat:$dakika";
    } catch (e) {
      return tarihStr;
    }
  }

  Future<void> excelDisaAktar() async {
    if (filtrelenmisLoglar.isEmpty) {
      Get.snackbar("Hata", "Aktarilacak veri bulunamadi.");
      return;
    }

    isExporting.value = true;
    try {
      var excel = Excel.createExcel();
      Sheet sheetObject = excel["Sheet1"];

      sheetObject.appendRow([
        TextCellValue("İşlem ID"),
        TextCellValue("İşlem Tipi"),
        TextCellValue("İşlem Tarihi"),
        TextCellValue("Cihaz Kodu"),
        TextCellValue("Marka / Model"),
        TextCellValue("Zimmet Alan Personel"),
        TextCellValue("Zimmet Alan Sicil No"),
        TextCellValue("İşlemi Yapan Yetkili"),
      ]);

      for (var log in filtrelenmisLoglar) {
        final cihaz = log["tbl_cihaz"] ?? {};
        final personel = log["kullanici"] ?? {};
        final islemYapan = log["islem_yapan"] ?? {};

        sheetObject.appendRow([
          TextCellValue((log["islem_id"] ?? "").toString()),
          TextCellValue(getIslemTipiAdi(log["islem_tipi"])),
          TextCellValue(formatTarih(log["islem_tarihi"])),
          TextCellValue((cihaz["cihaz_kodu"] ?? "").toString()),
          TextCellValue((cihaz["marka_model"] ?? "").toString()),
          TextCellValue((personel["ad_soyad"] ?? "—").toString()),
          TextCellValue((personel["sicil_no"] ?? "—").toString()),
          TextCellValue((islemYapan["ad_soyad"] ?? "—").toString()),
        ]);
      }

      final bytes = Uint8List.fromList(excel.encode()!);

      if (kIsWeb) {
        // Web: bytes ile saveFile
        await FilePicker.platform.saveFile(
          dialogTitle: "İşlem Geçmişi Raporunu Kaydet",
          fileName: "islem_gecmisi_raporu.xlsx",
          type: FileType.custom,
          allowedExtensions: ["xlsx"],
          bytes: bytes,
        );
        Get.snackbar("Basarili", "Rapor başarıyla kaydedildi.");
      } else if (Platform.isAndroid || Platform.isIOS) {
        // Mobil: Paylaş ve Kaydet menüsünü aç
        await Printing.sharePdf(
          bytes: bytes,
          filename: "islem_gecmisi_raporu.xlsx",
        );
      } else {
        // Desktop: klasik dosya seçimi
        String? secilenYol = await FilePicker.platform.saveFile(
          dialogTitle: "İşlem Geçmişi Raporunu Kaydet",
          fileName: "islem_gecmisi_raporu.xlsx",
          type: FileType.custom,
          allowedExtensions: ["xlsx"],
          bytes: bytes,
        );

        if (secilenYol != null) {
          if (!secilenYol.endsWith(".xlsx")) {
            secilenYol += ".xlsx";
          }
          final dosya = File(secilenYol);
          await dosya.create(recursive: true);
          await dosya.writeAsBytes(bytes);
          Get.snackbar("Basarili", "Rapor başarıyla kaydedildi: $secilenYol");
        }
      }
    } catch (e) {
      Get.snackbar("Hata", "Excel disa aktarilirken hata: $e");
    } finally {
      isExporting.value = false;
    }
  }
}
