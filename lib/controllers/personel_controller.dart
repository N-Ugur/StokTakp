import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'auth_controller.dart';

class PersonelController extends GetxController {
  final cihazlarim = <Map<String, dynamic>>[].obs;
  final cihazlarimFiltered = <Map<String, dynamic>>[].obs;
  final isLoading = false.obs;
  final aramaMetni = ''.obs;

  final arizaSubmitting = false.obs;

  final _client = Supabase.instance.client;
  final AuthController _auth = Get.find<AuthController>();

  @override
  void onInit() {
    super.onInit();
    debounce(aramaMetni, (_) => filtrele(), time: const Duration(milliseconds: 300));
  }

  Future<void> fetchCihazlarim() async {
    final kullaniciId = _auth.kullanici.value?['kullanici_id'];
    if (kullaniciId == null) return;

    isLoading.value = true;
    try {
      final response = await _client
          .from('tbl_zimmet')
          .select('*, tbl_cihaz(*)')
          .eq('kullanici_id', kullaniciId)
          .eq('durum', 'Aktif')
          .order('verilis_tarihi', ascending: false);

      cihazlarim.assignAll(List<Map<String, dynamic>>.from(response));
      filtrele();
    } catch (e) {
      Get.snackbar('Hata', 'Cihazlarınız yüklenirken hata oluştu: $e');
    } finally {
      isLoading.value = false;
    }
  }

  void filtrele() {
    final query = aramaMetni.value.trim().toLowerCase();
    if (query.isEmpty) {
      cihazlarimFiltered.assignAll(cihazlarim);
      return;
    }

    final filtered = cihazlarim.where((zimmet) {
      final cihaz = zimmet['tbl_cihaz'] ?? {};
      final markaModel = (cihaz['marka_model'] ?? '').toString().toLowerCase();
      final kod = (cihaz['cihaz_kodu'] ?? '').toString().toLowerCase();
      return markaModel.contains(query) || kod.contains(query);
    }).toList();

    cihazlarimFiltered.assignAll(filtered);
  }

  Future<bool> arizaBildir(int cihazId, String aciklama) async {
    final kullaniciId = _auth.kullanici.value?['kullanici_id'];
    if (kullaniciId == null) return false;

    arizaSubmitting.value = true;
    try {
      await _client.from('tbl_ariza_takip').insert({
        'ariza_aciklamasi': aciklama,
        'kullanici_id': kullaniciId,
        'cihaz_id': cihazId,
        'talep_durumu': 'Açık',
      });
      return true;
    } catch (e) {
      Get.snackbar('Hata', 'Arıza bildirimi gönderilemedi: $e');
      return false;
    } finally {
      arizaSubmitting.value = false;
    }
  }
}
