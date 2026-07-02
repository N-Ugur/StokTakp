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

  // IT Personelinin yeni bildirim göndermesini sağlayan fonksiyon
  Future<bool> bildirimGonder({
    required String baslik,
    required String icerik,
    required String hedefKitle, // 'personel', 'it', 'hepsi'
  }) async {
    try {
      var query = _client.from('tbl_kullanici').select('kullanici_id');
      
      if (hedefKitle == 'personel') {
        query = query.eq('rol_id', 2);
      } else if (hedefKitle == 'it') {
        query = query.eq('rol_id', 1);
      }
      // 'hepsi' ise filtreleme yapma, herkesi getir

      final kullanicilar = await query;
      
      List<Map<String, dynamic>> topluInsert = [];
      for (var k in kullanicilar) {
        topluInsert.add({
          'kullanici_id': k['kullanici_id'],
          'baslik': baslik,
          'icerik': icerik,
          'tarih': DateTime.now().toIso8601String(),
          'okundu': false,
        });
      }

      if (topluInsert.isNotEmpty) {
        await _client.from('tbl_bildirim').insert(topluInsert);
      }
      return true;
    } catch (e) {
      Get.snackbar('Hata', 'Bildirim gönderilemedi: $e', snackPosition: SnackPosition.BOTTOM);
      return false;
    }
  }
  
  int get okunmamisSayisi => acikBildirimler.length;
}
