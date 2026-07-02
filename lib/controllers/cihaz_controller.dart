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

  /// Yeni cihaz veya sarf envanter kaydı ekler/günceller
  Future<Map<String, dynamic>> cihazEkle({
    required bool isSarfMalzeme,
    required int kategoriId,
    required int depoId,
    required String markaModel,
    required int adet,
    required String cihazKodu,
    required String durum,
    required int itId,
  }) async {
    isLoading.value = true;
    try {
      if (isSarfMalzeme) {
        // Aynı kategori + depoda bu sarf var mı kontrol et, varsa üstüne ekle
        final mevcut = await _client
            .from('tbl_cihaz')
            .select('cihaz_id, adet')
            .eq('kategori_id', kategoriId)
            .eq('bulundugu_depo_id', depoId)
            .eq('marka_model', markaModel)
            .maybeSingle();

        if (mevcut != null) {
          final yeniAdet = (mevcut['adet'] as int? ?? 0) + adet;
          await _client.from('tbl_cihaz').update({'adet': yeniAdet}).eq('cihaz_id', mevcut['cihaz_id']);
          await _client.from('tbl_islem_gecmisi').insert({
            'islem_tipi': 'STOK_EKLE',
            'cihaz_id': mevcut['cihaz_id'],
            'islem_yapan_id': itId,
          });
          
          await fetchCihazlar();
          await fetchStats();
          return {
            'action': 'updated',
            'yeni_adet': yeniAdet,
            'cihaz_id': mevcut['cihaz_id']
          };
        } else {
          final yeniCihaz = await _client.from('tbl_cihaz').insert({
            'cihaz_kodu': 'SARF-${DateTime.now().millisecondsSinceEpoch}',
            'marka_model': markaModel,
            'durum': 'Normal',
            'kategori_id': kategoriId,
            'bulundugu_depo_id': depoId,
            'adet': adet,
          }).select().single();
          
          await _client.from('tbl_islem_gecmisi').insert({
            'islem_tipi': 'STOK_EKLE',
            'cihaz_id': yeniCihaz['cihaz_id'],
            'islem_yapan_id': itId,
          });
          
          await fetchCihazlar();
          await fetchStats();
          return {
            'action': 'inserted_sarf',
            'cihaz_id': yeniCihaz['cihaz_id']
          };
        }
      } else {
        // Demirbaş
        final mevcutCihaz = await _client
            .from('tbl_cihaz')
            .select('cihaz_id')
            .eq('cihaz_kodu', cihazKodu)
            .maybeSingle();

        if (mevcutCihaz != null) {
          throw Exception('Bu cihaz koduyla kayıtlı başka bir ürün zaten var.');
        }

        final yeniCihaz = await _client.from('tbl_cihaz').insert({
          'cihaz_kodu': cihazKodu,
          'marka_model': markaModel,
          'durum': durum,
          'kategori_id': kategoriId,
          'bulundugu_depo_id': depoId,
          'adet': 1,
        }).select().single();

        await _client.from('tbl_islem_gecmisi').insert({
          'islem_tipi': 'STOK_EKLE',
          'cihaz_id': yeniCihaz['cihaz_id'],
          'islem_yapan_id': itId,
        });

        await fetchCihazlar();
        await fetchStats();
        return {
          'action': 'inserted_demirbas',
          'cihaz_kodu': yeniCihaz['cihaz_kodu'],
          'cihaz_id': yeniCihaz['cihaz_id']
        };
      }
    } finally {
      isLoading.value = false;
    }
  }

  /// Cihaz envanter kaydını günceller
  Future<void> cihazGuncelle({
    required int cihazId,
    required String cihazKodu,
    required String markaModel,
    required String durum,
    required int kategoriId,
    required int depoId,
    required int itId,
  }) async {
    isLoading.value = true;
    try {
      // Cihaz kodunun benzersiz (unique) olup olmadığını denetle (kendisi hariç)
      final mevcutCihaz = await _client
          .from('tbl_cihaz')
          .select('cihaz_id')
          .eq('cihaz_kodu', cihazKodu)
          .neq('cihaz_id', cihazId)
          .maybeSingle();

      if (mevcutCihaz != null) {
        throw Exception('Bu cihaz koduyla kayıtlı başka bir ürün zaten var.');
      }

      // Cihazı güncelle
      await _client.from('tbl_cihaz').update({
        'cihaz_kodu': cihazKodu,
        'marka_model': markaModel,
        'durum': durum,
        'kategori_id': kategoriId,
        'bulundugu_depo_id': depoId,
      }).eq('cihaz_id', cihazId);

      // İşlem geçmişi
      await _client.from('tbl_islem_gecmisi').insert({
        'islem_tipi': 'CIHAZ_GUNCELLE',
        'cihaz_id': cihazId,
        'islem_yapan_id': itId,
      });

      await fetchCihazlar();
      await fetchStats();
    } finally {
      isLoading.value = false;
    }
  }
}
