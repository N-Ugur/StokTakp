import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CihazController extends GetxController {
  // ─── Reaktif Durum Değişkenleri ───────────────────────────────────────────
  final cihazlarListesi = <Map<String, dynamic>>[].obs;
  final filtrelenmisCihazlarListesi = <Map<String, dynamic>>[].obs;
  final isLoading = false.obs;
  final aramaMetni = ''.obs;

  // İstatistikler
  final totalDevices = '—'.obs;
  final assignedDevices = '—'.obs;
  final defectiveDevices = '—'.obs;
  final inStockDevices = '—'.obs;

  final _client = Supabase.instance.client;

  @override
  void onInit() {
    super.onInit();
    // Arama metni değiştiğinde otomatik filtrele (debounce ile optimizasyon yapılabilir)
    debounce(aramaMetni, (_) => filtrele(), time: const Duration(milliseconds: 300));
  }

  // ─── Cihaz İstatistiklerini Getir ─────────────────────────────────────────
  Future<void> fetchStats() async {
    try {
      final results = await Future.wait([
        _client.from('tbl_cihaz').select('cihaz_id'),
        _client.from('tbl_cihaz').select('cihaz_id').eq('durum', 'Zimmetli'),
        _client.from('tbl_cihaz').select('cihaz_id').eq('durum', 'Arızalı'),
        _client.from('tbl_cihaz').select('cihaz_id').eq('durum', 'Normal'),
      ]);

      totalDevices.value = (results[0] as List).length.toString();
      assignedDevices.value = (results[1] as List).length.toString();
      defectiveDevices.value = (results[2] as List).length.toString();
      inStockDevices.value = (results[3] as List).length.toString();
    } catch (e) {
      Get.snackbar('Hata', 'İstatistikler yüklenirken hata oluştu: $e');
    }
  }

  // ─── Tüm Cihazları Getir ──────────────────────────────────────────────────
  Future<void> fetchCihazlar() async {
    isLoading.value = true;
    try {
      final response = await _client
          .from('tbl_cihaz')
          .select('*, tbl_kategori(*), tbl_depo(*)')
          .order('cihaz_kodu');

      cihazlarListesi.assignAll(List<Map<String, dynamic>>.from(response));
      filtrele(); // İlk yüklemede tümünü göster
    } catch (e) {
      Get.snackbar('Hata', 'Cihazlar yüklenirken hata oluştu: $e');
    } finally {
      isLoading.value = false;
    }
  }

  // ─── Cihazları Filtrele ───────────────────────────────────────────────────
  void filtrele() {
    final query = aramaMetni.value.trim().toLowerCase();
    
    if (query.isEmpty) {
      filtrelenmisCihazlarListesi.assignAll(cihazlarListesi);
      return;
    }

    final filtered = cihazlarListesi.where((cihaz) {
      final kod = (cihaz['cihaz_kodu'] ?? '').toString().toLowerCase();
      final model = (cihaz['marka_model'] ?? '').toString().toLowerCase();
      final rawDurum = (cihaz['durum'] ?? '').toString().toLowerCase();
      final durum = rawDurum == 'normal' ? 'depoda normal' : rawDurum;
      final katAdi = cihaz['tbl_kategori'] != null
          ? (cihaz['tbl_kategori']['kategori_adi'] ?? '').toString().toLowerCase()
          : '';
      final rawDepo = cihaz['tbl_depo'] != null
          ? (cihaz['tbl_depo']['depo_adi'] ?? '').toString().toLowerCase()
          : '';
      final depoAdi = rawDepo == 'normal' ? 'depoda normal' : rawDepo;

      return kod.contains(query) ||
          model.contains(query) ||
          durum.contains(query) ||
          katAdi.contains(query) ||
          depoAdi.contains(query);
    }).toList();

    filtrelenmisCihazlarListesi.assignAll(filtered);
  }
}
