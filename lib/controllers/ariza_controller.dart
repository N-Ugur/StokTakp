import "package:get/get.dart";
import "package:supabase_flutter/supabase_flutter.dart";
import "auth_controller.dart";

class ArizaController extends GetxController {
  final taleplerListesi = <Map<String, dynamic>>[].obs;
  final filtrelenmisTalepler = <Map<String, dynamic>>[].obs;
  final isLoading = false.obs;
  final isActionLoading = false.obs;
  final aramaMetni = "".obs;
  
  // 0: Aktif (Açık/Serviste), 1: Geçmiş (Çözüldü/Hurda)
  final seciliSekmeIndex = 0.obs;

  final _client = Supabase.instance.client;

  @override
  void onInit() {
    super.onInit();
    debounce(aramaMetni, (_) => filtrele(), time: const Duration(milliseconds: 300));
    ever(seciliSekmeIndex, (_) => filtrele());
    fetchTalepler();
  }

  Future<void> fetchTalepler() async {
    isLoading.value = true;
    try {
      final response = await _client
          .from("tbl_ariza_takip")
          .select("*, tbl_cihaz(*, tbl_kategori(*)), tbl_kullanici(*)")
          .order("talep_id", ascending: false);

      taleplerListesi.assignAll(List<Map<String, dynamic>>.from(response));
      filtrele();
    } catch (e) {
      Get.snackbar("Hata", "Talepler yuklenirken hata: $e");
    } finally {
      isLoading.value = false;
    }
  }

  void filtrele() {
    final query = aramaMetni.value.trim().toLowerCase();
    
    final filtered = taleplerListesi.where((talep) {
      final durum = (talep["talep_durumu"] ?? "").toString();
      
      bool tabMatches = false;
      if (seciliSekmeIndex.value == 0) {
        tabMatches = (durum == "Açık" || durum == "Serviste");
      } else {
        tabMatches = (durum == "Çözüldü" || durum == "Hurda");
      }

      if (!tabMatches) return false;
      if (query.isEmpty) return true;

      final cihaz = talep["tbl_cihaz"] ?? {};
      final kullanici = talep["tbl_kullanici"] ?? {};
      
      final cihazKodu = (cihaz["cihaz_kodu"] ?? "").toString().toLowerCase();
      final model = (cihaz["marka_model"] ?? "").toString().toLowerCase();
      final perAd = (kullanici["ad_soyad"] ?? "").toString().toLowerCase();
      final aciklama = (talep["ariza_aciklamasi"] ?? "").toString().toLowerCase();

      return cihazKodu.contains(query) ||
          model.contains(query) ||
          perAd.contains(query) ||
          aciklama.contains(query);
    }).toList();

    filtrelenmisTalepler.assignAll(filtered);
  }

  Future<bool> updateTicketStatus(Map<String, dynamic> ticket, String yeniTalepDurumu) async {
    isActionLoading.value = true;
    final int talepId = ticket["talep_id"];
    final int cihazId = ticket["cihaz_id"];
    final int kullaniciId = ticket["kullanici_id"];

    try {
      String yeniCihazDurumu = "Arızalı";
      if (yeniTalepDurumu == "Çözüldü") {
        yeniCihazDurumu = "Normal";
      } else if (yeniTalepDurumu == "CozulduZimmetle") {
        yeniCihazDurumu = "Zimmetli";
      } else if (yeniTalepDurumu == "Hurda") {
        yeniCihazDurumu = "Hurda";
      }
      
      int? hedefDepoId;
      if (yeniTalepDurumu != "CozulduZimmetle") {
        final depolar = await _client.from("tbl_depo").select("*");
        for (var d in depolar) {
          final depoAdi = d["depo_adi"].toString().toLowerCase();
          if (yeniCihazDurumu == "Normal" && (depoAdi == "normal" || depoAdi == "normal depo" || depoAdi == "ana depo")) {
            hedefDepoId = d["depo_id"] as int;
            break;
          } else if (yeniCihazDurumu == "Arızalı" && (depoAdi.contains("arıza") || depoAdi.contains("ariza"))) {
            hedefDepoId = d["depo_id"] as int;
            break;
          } else if (yeniCihazDurumu == "Hurda" && depoAdi == "hurda") {
            hedefDepoId = d["depo_id"] as int;
            break;
          }
        }
      }

      await _client.from("tbl_ariza_takip").update({
        "talep_durumu": yeniTalepDurumu == "CozulduZimmetle" ? "Çözüldü" : yeniTalepDurumu,
      }).eq("talep_id", talepId);
      
      final Map<String, dynamic> cihazGuncelleme = {
        "durum": yeniCihazDurumu,
      };
      if (hedefDepoId != null) {
        cihazGuncelleme["bulundugu_depo_id"] = hedefDepoId;
      }
      await _client.from("tbl_cihaz").update(cihazGuncelleme).eq("cihaz_id", cihazId);
      
      await _client.from("tbl_zimmet").update({
        "durum": "Pasif",
        "iade_tarihi": DateTime.now().toIso8601String(),
      }).eq("cihaz_id", cihazId).eq("durum", "Aktif");

      if (yeniTalepDurumu == "CozulduZimmetle") {
        await _client.from("tbl_zimmet").insert({
          "cihaz_id": cihazId,
          "kullanici_id": kullaniciId,
          "durum": "Aktif"
        });
      }

      final int itId = Get.find<AuthController>().kullanici.value!["kullanici_id"];

      if (yeniTalepDurumu == "Çözüldü") {
        await _client.from("tbl_islem_gecmisi").insert({
          "islem_tipi": "IADE",
          "kullanici_id": kullaniciId,
          "cihaz_id": cihazId,
          "islem_yapan_id": itId,
        });
      } else if (yeniTalepDurumu == "CozulduZimmetle") {
        await _client.from("tbl_islem_gecmisi").insert({
          "islem_tipi": "ZIMMET",
          "kullanici_id": kullaniciId,
          "cihaz_id": cihazId,
          "islem_yapan_id": itId,
        });
      } else if (yeniTalepDurumu == "Hurda") {
        await _client.from("tbl_islem_gecmisi").insert({
          "islem_tipi": "ARIZA",
          "kullanici_id": kullaniciId,
          "cihaz_id": cihazId,
          "islem_yapan_id": itId,
        });
      }

      await fetchTalepler();
      return true;
    } catch (e) {
      Get.snackbar("Hata", "Guncelleme sirasinda hata: $e");
      return false;
    } finally {
      isActionLoading.value = false;
    }
  }
}
