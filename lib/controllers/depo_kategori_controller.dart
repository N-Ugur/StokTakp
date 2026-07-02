import "package:get/get.dart";
import "package:supabase_flutter/supabase_flutter.dart";

class DepoKategoriController extends GetxController {
  final depolar = <Map<String, dynamic>>[].obs;
  final kategoriler = <Map<String, dynamic>>[].obs;
  
  final depoCihazSayilari = <int, int>{}.obs;
  final kategoriCihazSayilari = <int, int>{}.obs;
  
  final isLoading = false.obs;
  final _client = Supabase.instance.client;

  @override
  void onInit() {
    super.onInit();
    verileriYukle();
  }

  Future<void> verileriYukle() async {
    isLoading.value = true;
    try {
      final results = await Future.wait([
        _client.from("tbl_depo").select("*").order("depo_adi"),
        _client.from("tbl_kategori").select("*").order("kategori_adi"),
        _client.from("tbl_cihaz").select("bulundugu_depo_id, kategori_id"),
      ]);

      depolar.assignAll(List<Map<String, dynamic>>.from(results[0]));
      kategoriler.assignAll(List<Map<String, dynamic>>.from(results[1]));

      final cihazlarList = List<Map<String, dynamic>>.from(results[2]);

      final Map<int, int> depoSays = {};
      final Map<int, int> katSays = {};

      for (var cihaz in cihazlarList) {
        final depoId = cihaz["bulundugu_depo_id"];
        final katId = cihaz["kategori_id"];
        if (depoId != null) {
          depoSays[depoId] = (depoSays[depoId] ?? 0) + 1;
        }
        if (katId != null) {
          katSays[katId] = (katSays[katId] ?? 0) + 1;
        }
      }

      depoCihazSayilari.assignAll(depoSays);
      kategoriCihazSayilari.assignAll(katSays);
    } catch (e) {
      Get.snackbar("Hata", "Veriler yuklenirken hata: $e");
    } finally {
      isLoading.value = false;
    }
  }

  Future<bool> depoEkle(String ad) async {
    try {
      await _client.from("tbl_depo").insert({"depo_adi": ad});
      await verileriYukle();
      return true;
    } catch (e) {
      Get.snackbar("Hata", "Depo eklenirken hata: $e");
      return false;
    }
  }

  Future<bool> kategoriEkle(String ad, String tur) async {
    try {
      await _client.from("tbl_kategori").insert({"kategori_adi": ad, "tur": tur});
      await verileriYukle();
      return true;
    } catch (e) {
      Get.snackbar("Hata", "Kategori eklenirken hata: $e");
      return false;
    }
  }

  Future<bool> depoSil(int depoId) async {
    try {
      await _client.from("tbl_depo").delete().eq("depo_id", depoId);
      await verileriYukle();
      return true;
    } catch (e) {
      Get.snackbar("Hata", "Depo silinirken hata: $e");
      return false;
    }
  }

  Future<bool> kategoriSil(int katId) async {
    try {
      await _client.from("tbl_kategori").delete().eq("kategori_id", katId);
      await verileriYukle();
      return true;
    } catch (e) {
      Get.snackbar("Hata", "Kategori silinirken hata: $e");
      return false;
    }
  }
}
