import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'auth_controller.dart';

class BildirimController extends GetxController {
  final acikBildirimler = <Map<String, dynamic>>[].obs;
  final isLoading = false.obs;

  final _client = Supabase.instance.client;
  final _auth = Get.find<AuthController>();

  // IT Personeli tüm açık bildirimleri görür
  Future<void> fetchITBildirimler() async {
    isLoading.value = true;
    try {
      final response = await _client
          .from('tbl_ariza_takip')
          .select('*, tbl_cihaz(*), tbl_kullanici(*)')
          .eq('talep_durumu', 'Açık')
          .order('talep_id', ascending: false);

      acikBildirimler.assignAll(List<Map<String, dynamic>>.from(response));
    } catch (e) {
      Get.snackbar('Hata', 'Bildirimler yüklenirken hata: $e');
    } finally {
      isLoading.value = false;
    }
  }

  // Normal personel sadece kendisine gönderilmiş özel bildirimleri görür
  Future<void> fetchPersonelBildirimler() async {
    if (_auth.kullanici.value == null) return;
    
    isLoading.value = true;
    try {
      final kullaniciId = _auth.kullanici.value!['kullanici_id'];
      final response = await _client
          .from('tbl_bildirim')
          .select('*')
          .eq('kullanici_id', kullaniciId)
          .order('tarih', ascending: false);
          
      acikBildirimler.assignAll(List<Map<String, dynamic>>.from(response));
    } catch (e) {
      // Tablo yoksa sessizce geç
      if (e.toString().contains('does not exist')) {
        acikBildirimler.clear();
      } else {
        Get.snackbar('Hata', 'Kişisel bildirimler yüklenemedi: $e');
      }
    } finally {
      isLoading.value = false;
    }
  }
  
  int get okunmamisSayisi => acikBildirimler.length;
}
