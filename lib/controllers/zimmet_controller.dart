import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ZimmetController extends GetxController {
  final zimmetlerListesi = <Map<String, dynamic>>[].obs;
  final filtrelenmisZimmetlerListesi = <Map<String, dynamic>>[].obs;
  final isLoading = false.obs;
  final aramaMetni = ''.obs;

  final _client = Supabase.instance.client;

  @override
  void onInit() {
    super.onInit();
    debounce(aramaMetni, (_) => filtrele(), time: const Duration(milliseconds: 300));
  }

  Future<void> fetchZimmetler() async {
    isLoading.value = true;
    try {
      final response = await _client
          .from('tbl_zimmet')
          .select('*, tbl_cihaz(*, tbl_kategori(*)), tbl_kullanici(*)')
          .order('verilis_tarihi', ascending: false);

      zimmetlerListesi.assignAll(List<Map<String, dynamic>>.from(response));
      filtrele();
    } catch (e) {
      Get.snackbar('Hata', 'Zimmetler yüklenirken hata oluştu: $e');
    } finally {
      isLoading.value = false;
    }
  }

  void filtrele() {
    final query = aramaMetni.value.trim().toLowerCase();
    
    if (query.isEmpty) {
      filtrelenmisZimmetlerListesi.assignAll(zimmetlerListesi);
      return;
    }

    final filtered = zimmetlerListesi.where((zimmet) {
      final cihaz = zimmet['tbl_cihaz'] ?? {};
      final kullanici = zimmet['tbl_kullanici'] ?? {};
      
      final personelAd = (kullanici['ad_soyad'] ?? '').toString().toLowerCase();
      final sicil = (kullanici['sicil_no'] ?? '').toString().toLowerCase();
      final model = (cihaz['marka_model'] ?? '').toString().toLowerCase();
      final kod = (cihaz['cihaz_kodu'] ?? '').toString().toLowerCase();
      final rawDurum = (zimmet['durum'] ?? '').toString().toLowerCase();
      final durum = rawDurum == 'pasif' ? 'iade alındı' : rawDurum;

      return personelAd.contains(query) ||
          sicil.contains(query) ||
          model.contains(query) ||
          kod.contains(query) ||
          durum.contains(query);
    }).toList();

    filtrelenmisZimmetlerListesi.assignAll(filtered);
  }
}
