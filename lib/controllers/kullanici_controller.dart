import "dart:io";
import "package:flutter/foundation.dart";
import "package:get/get.dart";
import "package:supabase_flutter/supabase_flutter.dart";
import "package:file_picker/file_picker.dart";
import "package:excel/excel.dart" hide Border;
import "package:flutter/material.dart";
import "package:printing/printing.dart";
import "auth_controller.dart";

class KullaniciController extends GetxController {
  final kullanicilarListesi = <Map<String, dynamic>>[].obs;
  final rollerListesi = <Map<String, dynamic>>[].obs;
  final isLoading = false.obs;
  final isExcelProcessing = false.obs;

  final _client = Supabase.instance.client;

  @override
  void onInit() {
    super.onInit();
    fetchKullanicilar();
    fetchRoller();
  }

  Future<void> fetchKullanicilar() async {
    isLoading.value = true;
    try {
      final response = await _client
          .from("tbl_kullanici")
          .select("*, tbl_rol(*)")
          .order("ad_soyad");
      
      kullanicilarListesi.assignAll(List<Map<String, dynamic>>.from(response));
    } catch (e) {
      Get.snackbar("Hata", "Kullanıcılar yüklenirken hata: $e");
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> fetchRoller() async {
    try {
      final response = await _client.from("tbl_rol").select("*").order("rol_id");
      rollerListesi.assignAll(List<Map<String, dynamic>>.from(response));
      
      if (rollerListesi.isEmpty) {
        rollerListesi.assignAll([
          {"rol_id": 1, "rol_adi": "IT Yetkilisi"},
          {"rol_id": 2, "rol_adi": "Normal Personel"}
        ]);
      }
    } catch (e) {
      Get.snackbar("Hata", "Roller yüklenirken hata: $e");
    }
  }

  Future<List<Map<String, dynamic>>> aktifZimmetleriSorgula(int kullaniciId) async {
    try {
      final response = await _client
          .from("tbl_zimmet")
          .select("*, tbl_cihaz(*)")
          .eq("kullanici_id", kullaniciId)
          .eq("durum", "Aktif");
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      Get.snackbar("Hata", "Zimmet kontrolü hatası: $e");
      return [];
    }
  }

  Future<bool> kullaniciEkle(String adSoyad, String sicilNo, String password, int rolId) async {
    try {
      await _client.from("tbl_kullanici").insert({
        "ad_soyad": adSoyad,
        "sicil_no": sicilNo,
        "sifre": password,
        "rol_id": rolId,
      });
      await fetchKullanicilar();
      return true;
    } catch (e) {
      Get.snackbar("Hata", "Kullanıcı eklenirken hata: $e");
      return false;
    }
  }

  Future<bool> kullaniciGuncelle(int kullaniciId, String adSoyad, String sicilNo, String? password, int rolId) async {
    try {
      final data = {
        "ad_soyad": adSoyad,
        "sicil_no": sicilNo,
        "rol_id": rolId,
      };
      if (password != null && password.isNotEmpty) {
        data["sifre"] = password;
      }
      await _client.from("tbl_kullanici").update(data).eq("kullanici_id", kullaniciId);
      
      // Eğer güncellenen kullanıcı şu an oturum açmış kişi ise, auth state'ini de güncelle
      final authController = Get.find<AuthController>();
      if (authController.kullanici.value?["kullanici_id"] == kullaniciId) {
        final updatedUser = await _client
            .from("tbl_kullanici")
            .select("*, tbl_rol(*)")
            .eq("kullanici_id", kullaniciId)
            .maybeSingle();
        if (updatedUser != null) {
          authController.kullanici.value = Map<String, dynamic>.from(updatedUser);
        }
      }

      await fetchKullanicilar();
      return true;
    } catch (e) {
      Get.snackbar("Hata", "Kullanıcı güncellenirken hata: $e");
      return false;
    }
  }

  Future<bool> kullaniciSil(int kullaniciId, {bool fetchAfter = true}) async {
    try {
      // İlişkili tüm geçmiş kayıtları sırayla temizle (Yabancı anahtar kısıtlamalarını aşmak için)
      try {
        await _client.from("tbl_ariza_takip").delete().eq("kullanici_id", kullaniciId);
      } catch (_) {}
      try {
        await _client.from("tbl_islem_gecmisi").delete().eq("kullanici_id", kullaniciId);
      } catch (_) {}
      try {
        await _client.from("tbl_islem_gecmisi").delete().eq("islem_yapan_id", kullaniciId);
      } catch (_) {}
      try {
        await _client.from("tbl_zimmet").delete().eq("kullanici_id", kullaniciId);
      } catch (_) {}
      try {
        await _client.from("tbl_bildirim").delete().eq("kullanici_id", kullaniciId);
      } catch (_) {}
      try {
        await _client.from("tbl_bildirim").delete().eq("gonderen_id", kullaniciId);
      } catch (_) {}

      await _client.from("tbl_kullanici").delete().eq("kullanici_id", kullaniciId);
      
      if (fetchAfter) {
        await fetchKullanicilar();
      }
      return true;
    } catch (e) {
      rethrow;
    }
  }

  Future<bool> topluKullaniciSil(List<int> kullaniciIdList) async {
    try {
      for (final id in kullaniciIdList) {
        await kullaniciSil(id, fetchAfter: false);
      }
      await fetchKullanicilar();
      return true;
    } catch (e) {
      Get.snackbar("Hata", "Toplu silme işleminde hata: $e", backgroundColor: ThemeColors.error, colorText: Colors.white);
      return false;
    }
  }

  Future<void> topluKullaniciEkleExcel() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ["xlsx", "xls"],
      );

      if (result == null || result.files.isEmpty) return;

      isExcelProcessing.value = true;
      Get.dialog(
        const Center(child: CircularProgressIndicator(color: ThemeColors.celikelGold)),
        barrierDismissible: false,
      );

      final fileBytes = result.files.single.bytes;
      Excel? excel;
      if (fileBytes != null) {
        excel = Excel.decodeBytes(fileBytes);
      } else {
        final filePath = result.files.single.path;
        if (filePath != null) {
          final file = File(filePath);
          excel = Excel.decodeBytes(file.readAsBytesSync());
        }
      }

      if (excel == null) throw Exception("Excel dosyası okunamadı.");

      int totalRows = 0;
      int successCount = 0;
      int existCount = 0;
      int errorCount = 0;

      final existingSicils = kullanicilarListesi
          .map((u) => u["sicil_no"].toString().trim().toLowerCase())
          .toSet();

      for (var table in excel.tables.keys) {
        var sheet = excel.tables[table];
        if (sheet == null || sheet.rows.isEmpty) continue;

        // 1. Sütun başlıklarını ve indekslerini dinamik olarak tespit et
        final firstRow = sheet.rows.first;
        int sicilIndex = -1;
        int adIndex = -1;
        int rolIndex = -1;
        int sifreIndex = -1;
        final List<String> okunanBasliklar = [];

        for (int col = 0; col < firstRow.length; col++) {
          final rawVal = firstRow[col]?.value;
          String val = "";
          if (rawVal != null) {
            val = rawVal.toString().trim();
            // CellValue'nun string ifadesi 'TextCellValue(değer)' formatındaysa temizle
            if (val.startsWith("TextCellValue(") && val.endsWith(")")) {
              val = val.substring(14, val.length - 1);
            } else if (val.startsWith("IntCellValue(") && val.endsWith(")")) {
              val = val.substring(13, val.length - 1);
            } else if (val.startsWith("DoubleCellValue(") && val.endsWith(")")) {
              val = val.substring(16, val.length - 1);
            }
          }
          
          val = val.toLowerCase().trim();
          okunanBasliklar.add(val.isEmpty ? "[Boş]" : val);

          if (val == "sicil no" || val == "sicil_no" || val == "sicil" || val == "sicilno" || val == "sicil numarası") {
            sicilIndex = col;
          } else if (val == "ad soyad" || val == "ad_soyad" || val == "ad" || val == "isim" || val == "name") {
            adIndex = col;
          } else if (val == "rol" || val == "rolü" || val == "rolu" || val == "yetki" || val == "role") {
            rolIndex = col;
          } else if (val == "sifre" || val == "şifre" || val == "sifresi" || val == "şifresi" || val == "password") {
            sifreIndex = col;
          }
        }

        // Eğer ID sütunu ilk sütunsa ve sicil bulunamadıysa ama ad 2. sütundaysa
        // Eski şablon uyumluluğu için basit eşleştirme yap
        if (sicilIndex == -1 || adIndex == -1) {
          if (firstRow.length >= 2) {
            String h0 = firstRow[0]?.value?.toString().trim() ?? "";
            String h1 = firstRow[1]?.value?.toString().trim() ?? "";
            
            if (h0.startsWith("TextCellValue(")) h0 = h0.substring(14, h0.length - 1);
            if (h1.startsWith("TextCellValue(")) h1 = h1.substring(14, h1.length - 1);
            
            h0 = h0.toLowerCase().trim();
            h1 = h1.toLowerCase().trim();
            
            if (h0 == "id" && (h1 == "sicil" || h1 == "sicil no" || h1 == "sicil_no")) {
              sicilIndex = 1;
              if (firstRow.length > 2) adIndex = 2;
              if (firstRow.length > 3) rolIndex = 3;
              if (firstRow.length > 4) sifreIndex = 4;
            }
          }
        }

        bool isDeviceExcel = false;
        for (final header in okunanBasliklar) {
           if (header.contains("marka") || header.contains("model") || header.contains("kategori") || header.contains("cihaz")) {
              isDeviceExcel = true;
           }
        }

        // Hâlâ bulunamadıysa veya cihaz exceli olduğu anlaşıldıysa dosyayı reddet!
        if (isDeviceExcel || sicilIndex == -1 || adIndex == -1) {
          Get.back(); // Loader kapat
          isExcelProcessing.value = false;
          Get.snackbar(
            "Hata",
            "Seçtiğiniz dosya geçerli bir kullanıcı listesi değil (Cihaz/Envanter listesi olabilir).\n"
            "Okunan Sütunlar: ${okunanBasliklar.join(', ')}\n"
            "Dosyada en az 'Sicil No' ve 'Ad Soyad' sütunları bulunmalıdır.",
            backgroundColor: const Color(0xFFF44336),
            colorText: const Color(0xFFFFFFFF),
            duration: const Duration(seconds: 8),
          );
          return;
        }

        // i=1 diyerek başlık satırını atlıyoruz (böylece başlık isimleri kullanıcı olarak eklenmez)
        for (int i = 1; i < sheet.rows.length; i++) {
          final row = sheet.rows[i];
          if (row.isEmpty || row.length <= sicilIndex || row.length <= adIndex) continue;

          String cleanExcelVal(String val) {
            val = val.trim();
            if (val.endsWith(".0")) {
              final beforeDot = val.substring(0, val.length - 2);
              if (RegExp(r"^\d+$").hasMatch(beforeDot)) {
                return beforeDot;
              }
            }
            return val;
          }

          final rawSicil = row[sicilIndex]?.value?.toString() ?? "";
          final rawAd = row[adIndex]?.value?.toString() ?? "";
          final rawRol = rolIndex != -1 && row.length > rolIndex ? (row[rolIndex]?.value?.toString() ?? "") : "";
          final rawSifre = sifreIndex != -1 && row.length > sifreIndex ? (row[sifreIndex]?.value?.toString() ?? "") : "";

          final sicilNo = cleanExcelVal(rawSicil);
          final adSoyad = rawAd.trim();
          final rolText = cleanExcelVal(rawRol).toLowerCase();
          final sifre = cleanExcelVal(rawSifre);

          if (adSoyad.isEmpty || sicilNo.isEmpty) {
            errorCount++;
            continue;
          }

          totalRows++;

          if (existingSicils.contains(sicilNo.toLowerCase())) {
            existCount++;
            continue;
          }

          int rolId = 2;
          if (rolText == "1" || rolText.contains("it") || rolText.contains("admin") || rolText.contains("yetkili")) {
            rolId = 1;
          }

          try {
            await _client.from("tbl_kullanici").insert({
              "ad_soyad": adSoyad,
              "sicil_no": sicilNo,
              "sifre": sifre.isNotEmpty ? sifre : "12345",
              "rol_id": rolId,
            });
            successCount++;
            existingSicils.add(sicilNo.toLowerCase());
          } catch (e) {
            errorCount++;
          }
        }
      }

      Get.back(); // Loader kapat
      await fetchKullanicilar();

      Get.dialog(
        AlertDialog(
          backgroundColor: ThemeColors.bgCard,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text("Excel Toplu Kullanıcı Ekleme", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Toplam Okunan Satır: $totalRows", style: const TextStyle(color: Colors.white70)),
              Text("Başarıyla Eklenen: $successCount", style: const TextStyle(color: ThemeColors.success)),
              Text("Mevcut Olan (Atlanan): $existCount", style: const TextStyle(color: ThemeColors.celikelGold)),
              Text("Hatalı/Eksik Satırlar: $errorCount", style: const TextStyle(color: ThemeColors.error)),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Get.back(),
              child: const Text("Tamam", style: TextStyle(color: ThemeColors.celikelGold)),
            ),
          ],
        ),
      );
    } catch (e) {
      if (Get.isDialogOpen ?? false) Get.back();
      Get.snackbar("Hata", "Dosya işlenirken hata: $e");
    } finally {
      isExcelProcessing.value = false;
    }
  }

  Future<void> kullanicilariExcelIndir() async {
    if (kullanicilarListesi.isEmpty) {
      Get.snackbar("Bilgi", "Dışa aktarılacak kullanıcı bulunamadı.");
      return;
    }

    try {
      // Önce excel dosyasını oluştur
      final excel = Excel.createExcel();
      excel.rename("Sheet1", "Kullanici_Listesi");
      final sheet = excel["Kullanici_Listesi"];

      sheet.appendRow([
        TextCellValue("ID"),
        TextCellValue("SİCİL NO"),
        TextCellValue("AD SOYAD"),
        TextCellValue("ROLÜ"),
      ]);

      for (var u in kullanicilarListesi) {
        final rolAdi = u["tbl_rol"] != null
            ? u["tbl_rol"]["rol_adi"]
            : (u["rol_id"] == 1 ? "IT Yetkilisi" : "Normal Personel");
        sheet.appendRow([
          IntCellValue(u["kullanici_id"]),
          TextCellValue(u["sicil_no"]?.toString() ?? ""),
          TextCellValue(u["ad_soyad"] ?? ""),
          TextCellValue(rolAdi.toString()),
        ]);
      }

      final fileBytes = excel.save();
      if (fileBytes == null) return;

      final bytes = Uint8List.fromList(fileBytes);

      if (kIsWeb) {
        // Web: bytes ile saveFile çağrısı
        await FilePicker.platform.saveFile(
          dialogTitle: "Kullanıcıları Excel Olarak Kaydet",
          fileName: "kullanicilar_disa_aktarim.xlsx",
          type: FileType.custom,
          allowedExtensions: ["xlsx"],
          bytes: bytes,
        );
        Get.snackbar("Başarılı", "Kullanıcı listesi Excel olarak aktarıldı.");
      } else if (Platform.isAndroid || Platform.isIOS) {
        // Mobil: Paylaş ve Kaydet menüsünü aç (doğru .xlsx dosyası üretir)
        await Printing.sharePdf(
          bytes: bytes,
          filename: "kullanicilar_disa_aktarim.xlsx",
        );
      } else {
        // Desktop: klasik saveFile
        final path = await FilePicker.platform.saveFile(
          dialogTitle: "Kullanıcıları Excel Olarak Kaydet",
          fileName: "kullanicilar_disa_aktarim.xlsx",
          type: FileType.custom,
          allowedExtensions: ["xlsx"],
        );
        if (path == null) return;
        final filePath = path.endsWith(".xlsx") ? path : "$path.xlsx";
        await File(filePath).writeAsBytes(bytes);
        Get.snackbar("Başarılı", "Kullanıcı listesi Excel olarak aktarıldı: $filePath");
      }
    } catch (e) {
      if (Get.isDialogOpen ?? false) Get.back();
      Get.snackbar("Hata", "Excel kaydedilirken hata: $e");
    }
  }
}

class ThemeColors {
  static const Color celikelGold = Color(0xFFFFC107);
  static const Color bgCard = Color(0xFF152A38);
  static const Color success = Color(0xFF4CAF50);
  static const Color error = Color(0xFFF44336);
}
