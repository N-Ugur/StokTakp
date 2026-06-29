import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../theme/app_theme.dart';
import '../../../controllers/personel_controller.dart';

class ArizaBildirTab extends StatefulWidget {
  const ArizaBildirTab({super.key});

  @override
  State<ArizaBildirTab> createState() => _ArizaBildirTabState();
}

class _ArizaBildirTabState extends State<ArizaBildirTab> {
  final PersonelController personelController = Get.find<PersonelController>();
  final _formKey = GlobalKey<FormState>();
  final _aciklamaController = TextEditingController();
  
  Map<String, dynamic>? _secilenZimmet;

  @override
  void dispose() {
    _aciklamaController.dispose();
    super.dispose();
  }

  void _gonderAriza() async {
    if (_secilenZimmet == null) {
      Get.snackbar('Uyarı', 'Lütfen arızalı cihazı seçin.', backgroundColor: AppColors.warning, colorText: Colors.black);
      return;
    }

    if (_formKey.currentState!.validate()) {
      final cihazId = _secilenZimmet!['cihaz_id'];
      final basarili = await personelController.arizaBildir(cihazId, _aciklamaController.text.trim());
      
      if (basarili) {
        _aciklamaController.clear();
        setState(() => _secilenZimmet = null);
        Get.snackbar('Başarılı', 'Arıza bildirimi gönderildi.', backgroundColor: AppColors.success, colorText: Colors.white);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKey,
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
            
            // Cihaz Seçimi
            const Text('Arızalı Cihaz', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Obx(() {
              if (personelController.isLoading.value) {
                return const CircularProgressIndicator(color: AppColors.celikelGold);
              }
              final liste = personelController.cihazlarim;
              if (liste.isEmpty) {
                return const Text('Üzerinize zimmetli cihaz bulunmuyor.', style: TextStyle(color: AppColors.error));
              }

              return DropdownButtonFormField<Map<String, dynamic>>(
                value: _secilenZimmet,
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
                onChanged: (val) => setState(() => _secilenZimmet = val),
              );
            }),

            const SizedBox(height: 24),
            
            // Açıklama
            const Text('Sorun Açıklaması', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            TextFormField(
              controller: _aciklamaController,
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
            
            // Gönder Butonu
            SizedBox(
              width: double.infinity,
              height: 50,
              child: Obx(() {
                final yukleniyor = personelController.arizaSubmitting.value;
                return ElevatedButton(
                  onPressed: yukleniyor ? null : _gonderAriza,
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
