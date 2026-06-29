import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class KullaniciController extends GetxController {
  final kullanicilarListesi = <Map<String, dynamic>>[].obs;
  final rollerListesi = <Map<String, dynamic>>[].obs;
  final isLoading = false.obs;

  final _client = Supabase.instance.client;

  Future<void> fetchKullanicilar() async {
    isLoading.value = true;
    try {
      final response = await _client
          .from('tbl_kullanici')
          .select('*, tbl_rol(*)')
          .order('ad_soyad');
      
      kullanicilarListesi.assignAll(List<Map<String, dynamic>>.from(response));
    } catch (e) {
      Get.snackbar('Hata', 'Kullanıcılar yüklenirken hata: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> fetchRoller() async {
    try {
      final response = await _client.from('tbl_rol').select('*').order('rol_id');
      rollerListesi.assignAll(List<Map<String, dynamic>>.from(response));
    } catch (e) {
      Get.snackbar('Hata', 'Roller yüklenirken hata: $e');
    }
  }
}
