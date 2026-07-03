import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../theme/app_theme.dart';
import '../../../routes/app_routes.dart';
import '../../../controllers/auth_controller.dart';

class PersonelProfilTabController extends GetxController {
  final AuthController auth = Get.find<AuthController>();
  final formKey = GlobalKey<FormState>();
  
  final mevcutSifreCtrl = TextEditingController();
  final yeniSifreCtrl = TextEditingController();
  final yeniSifreTekrarCtrl = TextEditingController();
  
  final mevcutGizle = true.obs;
  final yeniGizle = true.obs;
  final tekrarGizle = true.obs;
  final yukleniyor = false.obs;

  @override
  void onClose() {
    mevcutSifreCtrl.dispose();
    yeniSifreCtrl.dispose();
    yeniSifreTekrarCtrl.dispose();
    super.onClose();
  }

  void toggleMevcutGizle() => mevcutGizle.value = !mevcutGizle.value;
  void toggleYeniGizle() => yeniGizle.value = !yeniGizle.value;
  void toggleTekrarGizle() => tekrarGizle.value = !tekrarGizle.value;

  Future<void> sifreDegistir() async {
    if (!formKey.currentState!.validate()) return;
    
    yukleniyor.value = true;
    
    try {
      final client = Supabase.instance.client;
      final kullaniciId = auth.kullanici.value!['kullanici_id'];
      
      final kontrol = await client
          .from('tbl_kullanici')
          .select('kullanici_id')
          .eq('kullanici_id', kullaniciId)
          .eq('sifre', mevcutSifreCtrl.text.trim())
          .maybeSingle();
          
      if (kontrol == null) {
        yukleniyor.value = false;
        Get.snackbar('Hata', 'Mevcut şifre hatalı!', backgroundColor: AppColors.error, colorText: Colors.white);
        return;
      }
      
      await client
          .from('tbl_kullanici')
          .update({'sifre': yeniSifreCtrl.text.trim()})
          .eq('kullanici_id', kullaniciId);
          
      yukleniyor.value = false;
      mevcutSifreCtrl.clear();
      yeniSifreCtrl.clear();
      yeniSifreTekrarCtrl.clear();
      
      Get.snackbar('Başarılı', 'Şifreniz başarıyla değiştirildi.', backgroundColor: AppColors.success, colorText: Colors.white);
      
    } catch (e) {
      yukleniyor.value = false;
      Get.snackbar('Hata', 'İşlem başarısız: $e', backgroundColor: AppColors.error, colorText: Colors.white);
    }
  }
}

class ProfilTab extends StatelessWidget {
  const ProfilTab({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(PersonelProfilTabController());

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Profil Ayarları',
            style: TextStyle(
              fontFamily: 'Inter',
              color: AppColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 24),
          
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.bgInput,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Obx(() {
              final k = controller.auth.kullanici.value ?? {};
              return Column(
                children: [
                  const CircleAvatar(
                    radius: 40,
                    backgroundColor: AppColors.bgDark,
                    child: Icon(Icons.person, size: 40, color: AppColors.celikelGold),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    k['ad_soyad'] ?? 'Personel',
                    style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Sicil No: ${k['sicil_no'] ?? '-'}',
                    style: const TextStyle(color: AppColors.textHint, fontSize: 14),
                  ),
                ],
              );
            }),
          ),
          
          const SizedBox(height: 32),
          const Text(
            'Şifre Değiştir',
            style: TextStyle(
              fontFamily: 'Inter',
              color: AppColors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          
          Form(
            key: controller.formKey,
            child: Column(
              children: [
                Obx(() => _buildSifreAlani(
                  controller: controller.mevcutSifreCtrl,
                  label: 'Mevcut Şifre',
                  gizle: controller.mevcutGizle.value,
                  onGizleToggle: controller.toggleMevcutGizle,
                  validator: (v) => (v == null || v.isEmpty) ? 'Mevcut şifreyi girin' : null,
                )),
                const SizedBox(height: 12),
                Obx(() => _buildSifreAlani(
                  controller: controller.yeniSifreCtrl,
                  label: 'Yeni Şifre',
                  gizle: controller.yeniGizle.value,
                  onGizleToggle: controller.toggleYeniGizle,
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Yeni şifreyi girin';
                    if (v.length < 4) return 'Şifre en az 4 karakter olmalı';
                    return null;
                  },
                )),
                const SizedBox(height: 12),
                Obx(() => _buildSifreAlani(
                  controller: controller.yeniSifreTekrarCtrl,
                  label: 'Yeni Şifre (Tekrar)',
                  gizle: controller.tekrarGizle.value,
                  onGizleToggle: controller.toggleTekrarGizle,
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Şifreyi tekrar girin';
                    if (v != controller.yeniSifreCtrl.text) return 'Şifreler eşleşmiyor';
                    return null;
                  },
                )),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: Obx(() => ElevatedButton(
                    onPressed: controller.yukleniyor.value ? null : controller.sifreDegistir,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.celikelGold,
                      foregroundColor: AppColors.celikelDarkest,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: controller.yukleniyor.value
                        ? const CircularProgressIndicator(color: AppColors.celikelDarkest)
                        : const Text('Şifreyi Güncelle', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  )),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          
          SizedBox(
            width: double.infinity,
            height: 50,
            child: OutlinedButton.icon(
              onPressed: () {
                final user = controller.auth.kullanici.value;
                if (user != null) {
                  Get.toNamed(Routes.islemGecmisi, arguments: {'personelId': user['kullanici_id']});
                }
              },
              icon: const Icon(Icons.history_rounded, color: Colors.white),
              label: const Text('İşlem Geçmişimi Görüntüle (Excel)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: BorderSide(color: AppColors.celikelGold.withValues(alpha: 0.5), width: 1.5),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSifreAlani({
    required TextEditingController controller,
    required String label,
    required bool gizle,
    required VoidCallback onGizleToggle,
    required String? Function(String?) validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: gizle,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: AppColors.textHint),
        filled: true,
        fillColor: AppColors.bgInput,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        suffixIcon: IconButton(
          icon: Icon(gizle ? Icons.visibility_off : Icons.visibility, color: AppColors.textHint),
          onPressed: onGizleToggle,
        ),
      ),
      validator: validator,
    );
  }
}
