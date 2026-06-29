import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ArizaController extends GetxController {
  final taleplerListesi = <Map<String, dynamic>>[].obs;
  final filtrelenmisTalepler = <Map<String, dynamic>>[].obs;
  final isLoading = false.obs;
  final aramaMetni = ''.obs;
  
  // 0: Aktif (Açık/Serviste), 1: Geçmiş (Çözüldü/Hurda)
  final seciliSekmeIndex = 0.obs;

  final _client = Supabase.instance.client;

  @override
  void onInit() {
    super.onInit();
    debounce(aramaMetni, (_) => filtrele(), time: const Duration(milliseconds: 300));
    ever(seciliSekmeIndex, (_) => filtrele());
  }

  Future<void> fetchTalepler() async {
    isLoading.value = true;
    try {
      final response = await _client
          .from('tbl_ariza_takip')
          .select('*, tbl_cihaz(*, tbl_kategori(*)), tbl_kullanici(*)')
          .order('talep_id', ascending: false);

      taleplerListesi.assignAll(List<Map<String, dynamic>>.from(response));
      filtrele();
    } catch (e) {
      Get.snackbar('Hata', 'Talepler yüklenirken hata: $e');
    } finally {
      isLoading.value = false;
    }
  }

  void filtrele() {
    final query = aramaMetni.value.trim().toLowerCase();
    
    final filtered = taleplerListesi.where((talep) {
      final durum = (talep['talep_durumu'] ?? '').toString();
      
      bool tabMatches = false;
      if (seciliSekmeIndex.value == 0) {
        tabMatches = (durum == 'Açık' || durum == 'Serviste');
      } else {
        tabMatches = (durum == 'Çözüldü' || durum == 'Hurda');
      }

      if (!tabMatches) return false;
      if (query.isEmpty) return true;

      final cihaz = talep['tbl_cihaz'] ?? {};
      final kullanici = talep['tbl_kullanici'] ?? {};
      
      final cihazKodu = (cihaz['cihaz_kodu'] ?? '').toString().toLowerCase();
      final model = (cihaz['marka_model'] ?? '').toString().toLowerCase();
      final perAd = (kullanici['ad_soyad'] ?? '').toString().toLowerCase();
      final aciklama = (talep['aciklama'] ?? '').toString().toLowerCase();

      return cihazKodu.contains(query) ||
          model.contains(query) ||
          perAd.contains(query) ||
          aciklama.contains(query);
    }).toList();

    filtrelenmisTalepler.assignAll(filtered);
  }
}
