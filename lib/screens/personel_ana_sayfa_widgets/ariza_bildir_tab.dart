import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../theme/app_theme.dart';
import '../../../controllers/personel_controller.dart';

class ArizaBildirTabController extends GetxController {
  final PersonelController personelController = Get.find<PersonelController>();
  final formKey = GlobalKey<FormState>();
  final aciklamaController = TextEditingController();
  
  final secilenZimmet = Rxn<Map<String, dynamic>>();

  @override
  void onClose() {
    aciklamaController.dispose();
    super.onClose();
  }

  void gonderAriza() async {
    if (secilenZimmet.value == null) {
      Get.snackbar('Uyarı', 'Lütfen arızalı cihazı seçin.', backgroundColor: AppColors.warning, colorText: Colors.black);
      return;
    }

    if (formKey.currentState!.validate()) {
      final cihazId = secilenZimmet.value!['cihaz_id'];
      final basarili = await personelController.arizaBildir(cihazId, aciklamaController.text.trim());
      
      if (basarili) {
        aciklamaController.clear();
        secilenZimmet.value = null;
        Get.snackbar('Başarılı', 'Arıza bildirimi gönderildi.', backgroundColor: AppColors.success, colorText: Colors.white);
      }
    }
  }
}

class ArizaBildirTab extends StatelessWidget {
  const ArizaBildirTab({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(ArizaBildirTabController());

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: controller.formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Arıza Bildirimi Oluştur',
              style: TextStyle(
                fontFamily: 'Inter',
                color: AppColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Zimmetinizdeki cihazlarla ilgili teknik sorunları buradan IT birimine iletebilirsiniz.',
              style: TextStyle(color: AppColors.textHint, fontSize: 13),
            ),
            const SizedBox(height: 24),
            
            const Text('Arızalı Cihaz', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Obx(() {
              if (controller.personelController.isLoading.value) {
                return const CircularProgressIndicator(color: AppColors.celikelGold);
              }
              final liste = controller.personelController.cihazlarim;
              if (liste.isEmpty) {
                return const Text('Üzerinize zimmetli cihaz bulunmuyor.', style: TextStyle(color: AppColors.error));
              }

              return DropdownButtonFormField<Map<String, dynamic>>(
                value: controller.secilenZimmet.value,
                dropdownColor: AppColors.bgDark,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: AppColors.bgInput,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
                hint: const Text('Cihaz Seçin', style: TextStyle(color: AppColors.textHint)),
                items: liste.map((zimmet) {
                  final cihaz = zimmet['tbl_cihaz'] ?? {};
                  final ad = '${cihaz['marka_model']} (${cihaz['cihaz_kodu']})';
                  return DropdownMenuItem(value: zimmet, child: Text(ad));
                }).toList(),
                onChanged: (val) => controller.secilenZimmet.value = val,
              );
            }),

            const SizedBox(height: 24),
            
            const Text('Sorun Açıklaması', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            TextFormField(
              controller: controller.aciklamaController,
              maxLines: 4,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Karşılaştığınız sorunu detaylıca açıklayın...',
                hintStyle: const TextStyle(color: AppColors.textHint),
                filled: true,
                fillColor: AppColors.bgInput,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
              validator: (v) => (v == null || v.isEmpty) ? 'Lütfen bir açıklama girin' : null,
            ),
            
            const SizedBox(height: 32),
            
            SizedBox(
              width: double.infinity,
              height: 50,
              child: Obx(() {
                final yukleniyor = controller.personelController.arizaSubmitting.value;
                return ElevatedButton(
                  onPressed: yukleniyor ? null : controller.gonderAriza,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.celikelGold,
                    foregroundColor: AppColors.celikelDarkest,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: yukleniyor 
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.celikelDarkest))
                    : const Text('Talebi Gönder', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}
