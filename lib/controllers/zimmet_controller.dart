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

  /// Cihaz zimmetleme kaydı oluşturur
  Future<bool> zimmetVer({
    required int cihazId,
    required int personelId,
    required int adet,
    required bool isSarfMalzeme,
    required int mevcutAdet,
    required int itId,
  }) async {
    isLoading.value = true;
    try {
      // 1. Zimmet kaydı ekle
      await _client.from('tbl_zimmet').insert({
        'cihaz_id': cihazId,
        'kullanici_id': personelId,
        'durum': 'Aktif'
      });

      // 2. Stok/Durum güncelle
      if (isSarfMalzeme) {
        final yeniAdet = mevcutAdet - adet;
        await _client.from('tbl_cihaz').update({'adet': yeniAdet}).eq('cihaz_id', cihazId);
        if (yeniAdet <= 0) {
          await _client.from('tbl_cihaz').update({'durum': 'Tükendi'}).eq('cihaz_id', cihazId);
        }
      } else {
        await _client.from('tbl_cihaz').update({'durum': 'Zimmetli'}).eq('cihaz_id', cihazId);
      }

      // 3. İşlem geçmişi ekle
      await _client.from('tbl_islem_gecmisi').insert({
        'islem_tipi': 'ZIMMET',
        'kullanici_id': personelId,
        'cihaz_id': cihazId,
        'islem_yapan_id': itId,
      });

      await fetchZimmetler();
      return true;
    } catch (e) {
      Get.snackbar('Hata', 'Zimmet kaydı oluşturulurken hata: $e');
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  /// Cihaz iade veya arıza alma işlemini gerçekleştirir
  Future<bool> iadeAl({
    required int zimmetId,
    required int cihazId,
    required int kullaniciId,
    required String islemTuru,
    required String aciklama,
    required int itId,
  }) async {
    isLoading.value = true;
    try {
      final islemTuruDb = islemTuru == 'saglam_iade' ? 'IADE' : 'ARIZA';
      final cihazYeniDurum = islemTuru == 'saglam_iade' ? 'Normal' : 'Arızalı';

      // 1. Zimmeti kapat
      await _client.from('tbl_zimmet').update({
        'durum': 'Pasif',
        'iade_tarihi': DateTime.now().toIso8601String(),
      }).eq('zimmet_id', zimmetId);

      // Depoları çekip uygun depo ID'lerini bulalım
      final depolar = await _client.from('tbl_depo').select('*');
      int? hedefDepoId;
      for (var d in depolar) {
        final depoAdi = d['depo_adi'].toString().toLowerCase();
        if (cihazYeniDurum == 'Normal' && (
            depoAdi == 'normal' ||
            depoAdi == 'normal depo' ||
            depoAdi == 'ana depo'
        )) {
          hedefDepoId = d['depo_id'] as int;
          break;
        } else if (cihazYeniDurum == 'Arızalı' && (
            depoAdi.contains('arıza') ||
            depoAdi.contains('ariza')
        )) {
          hedefDepoId = d['depo_id'] as int;
          break;
        }
      }

      // 2. Cihaz durumunu ve deposunu güncelle
      final Map<String, dynamic> cihazGuncelleme = {
        'durum': cihazYeniDurum
      };
      if (hedefDepoId != null) {
        cihazGuncelleme['bulundugu_depo_id'] = hedefDepoId;
      }
      await _client.from('tbl_cihaz').update(cihazGuncelleme).eq('cihaz_id', cihazId);

      // 3. İşlem geçmişi tablosuna işlem kaydını yaz
      await _client.from('tbl_islem_gecmisi').insert({
        'islem_tipi': islemTuruDb,
        'kullanici_id': kullaniciId,
        'cihaz_id': cihazId,
        'islem_yapan_id': itId,
      });

      // 4. Arıza takip kaydı oluştur (arızalı ise)
      if (islemTuru == 'arizali_iade') {
        await _client.from('tbl_ariza_takip').insert({
          'ariza_aciklamasi': aciklama.isNotEmpty ? aciklama : 'Arıza bildirimi yapıldı',
          'kullanici_id': kullaniciId,
          'cihaz_id': cihazId,
          'talep_durumu': 'Açık'
        });
      }

      await fetchZimmetler();
      return true;
    } catch (e) {
      Get.snackbar('Hata', 'İade alınırken hata oluştu: $e');
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  /// Belirtilen sicil numarasına sahip personelin üzerindeki aktif zimmetleri getirir
  Future<List<Map<String, dynamic>>> getPersonelAktifZimmetler(String sicil) async {
    // 1. Sicil numarasından personeli bul
    final personel = await _client
        .from('tbl_kullanici')
        .select('kullanici_id')
        .eq('sicil_no', sicil)
        .maybeSingle();

    if (personel == null) {
      throw Exception('$sicil numaralı personel bulunamadı.');
    }

    // 2. Aktif zimmetleri getir
    final response = await _client
        .from('tbl_zimmet')
        .select('*, tbl_cihaz(*, tbl_kategori(*))')
        .eq('kullanici_id', personel['kullanici_id'])
        .eq('durum', 'Aktif');

    return List<Map<String, dynamic>>.from(response);
  }
}
