import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:get/get.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class ArizaBildirController extends GetxController with GetSingleTickerProviderStateMixin {
  final Map<String, dynamic> kullanici;
  
  ArizaBildirController({required this.kullanici});

  final formKey = GlobalKey<FormState>();
  final aciklamaController = TextEditingController();

  final aktifZimmetler = <Map<String, dynamic>>[].obs;
  final secilenZimmet = Rxn<Map<String, dynamic>>();

  final isLoading = true.obs;
  final isSubmitting = false.obs;

  late AnimationController animController;
  late Animation<double> fadeAnim;

  @override
  void onInit() {
    super.onInit();
    animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    fadeAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: animController, curve: Curves.easeOut));
    animController.forward();
    
    Future.microtask(() => aktifZimmetleriGetir());
  }

  @override
  void onClose() {
    aciklamaController.dispose();
    animController.dispose();
    super.onClose();
  }

  Future<void> aktifZimmetleriGetir() async {
    try {
      final response = await Supabase.instance.client
          .from('tbl_zimmet')
          .select('*, tbl_cihaz(*)')
          .eq('kullanici_id', kullanici['kullanici_id'])
          .eq('durum', 'Aktif');

      aktifZimmetler.assignAll(List<Map<String, dynamic>>.from(response));
      if (aktifZimmetler.isNotEmpty) secilenZimmet.value = aktifZimmetler.first;
      
      isLoading.value = false;
    } catch (e) {
      isLoading.value = false;
      Get.snackbar('Hata', 'Zimmetler yüklenirken hata: $e', backgroundColor: AppColors.error, colorText: Colors.white);
    }
  }

  void arizaBildir() async {
    if (secilenZimmet.value == null) {
      Get.snackbar('Uyarı', 'Lütfen arızalı cihazı seçin.', backgroundColor: AppColors.error, colorText: Colors.white);
      return;
    }

    if (formKey.currentState!.validate()) {
      isSubmitting.value = true;
      
      final aciklama = aciklamaController.text.trim();
      final cihazId = secilenZimmet.value!['cihaz_id'];
      final kullaniciId = kullanici['kullanici_id'];

      try {
        await Supabase.instance.client.from('tbl_ariza_takip').insert({
          'ariza_aciklamasi': aciklama,
          'kullanici_id': kullaniciId,
          'cihaz_id': cihazId,
          'talep_durumu': 'Açık',
        });

        isSubmitting.value = false;
        
        Get.back(result: true);
        Get.snackbar(
          'Başarılı',
          'Arıza bildirimi başarıyla oluşturuldu.',
          backgroundColor: AppColors.success,
          colorText: Colors.white,
          icon: const Icon(Icons.check_circle_outline, color: Colors.white),
        );
      } catch (e) {
        isSubmitting.value = false;
        Get.snackbar('Hata', 'Hata oluştu: $e', backgroundColor: AppColors.error, colorText: Colors.white);
      }
    }
  }
}

class ArizaBildirScreen extends StatelessWidget {
  final Map<String, dynamic> kullanici;

  const ArizaBildirScreen({super.key, required this.kullanici});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(ArizaBildirController(kullanici: kullanici));

    return Scaffold(
      backgroundColor: AppColors.bgDark,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Arıza Bildir',
          style: TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary, fontSize: 18, fontWeight: FontWeight.w600),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.celikelGold, size: 20),
          onPressed: () => Get.back(),
        ),
      ),
      body: Stack(
        children: [
          const Positioned.fill(child: AnimatedParticleBackground()),
          SafeArea(
            child: FadeTransition(
              opacity: controller.fadeAnim,
              child: Obx(() => controller.isLoading.value
                  ? const Center(child: CircularProgressIndicator(color: AppColors.celikelGold))
                  : SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.all(24.0),
                      child: controller.aktifZimmetler.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  SizedBox(height: MediaQuery.of(context).size.height * 0.2),
                                  Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: AppColors.error.withValues(alpha: 0.1),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(Icons.info_outline_rounded, color: AppColors.error, size: 48),
                                  ),
                                  const SizedBox(height: 20),
                                  const Text(
                                    'Arıza Bildirilecek Cihaz Yok',
                                    style: TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary, fontSize: 18, fontWeight: FontWeight.w700),
                                  ),
                                  const SizedBox(height: 8),
                                  const Text(
                                    'Üzerinizde aktif zimmetli bir cihaz bulunmamaktadır.',
                                    style: TextStyle(fontFamily: 'Inter', color: AppColors.textSecondary, fontSize: 13),
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            )
                          : Form(
                              key: controller.formKey,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: AppColors.bgCard,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(color: AppColors.celikelGold.withValues(alpha: 0.3)),
                                    ),
                                    child: const Row(
                                      children: [
                                        Icon(Icons.report_gmailerrorred_outlined, color: AppColors.celikelGold),
                                        SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            'Üzerinizdeki zimmetli cihazlardan birinde oluşan teknik arızayı IT birimine bildirebilirsiniz.',
                                            style: TextStyle(fontFamily: 'Inter', color: AppColors.textSecondary, fontSize: 13, height: 1.4),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 28),

                                  const Text('Arızalı Cihaz', style: TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary, fontSize: 15, fontWeight: FontWeight.w600)),
                                  const SizedBox(height: 12),
                                  Container(
                                    decoration: BoxDecoration(
                                      color: AppColors.bgInput,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(color: AppColors.celikelGold.withValues(alpha: 0.3)),
                                    ),
                                    child: DropdownButtonHideUnderline(
                                      child: DropdownButton<Map<String, dynamic>>(
                                        value: controller.secilenZimmet.value,
                                        isExpanded: true,
                                        dropdownColor: AppColors.bgCard,
                                        icon: const Padding(padding: EdgeInsets.only(right: 16), child: Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.textHint)),
                                        items: controller.aktifZimmetler.map((zimmet) {
                                          final cihaz = zimmet['tbl_cihaz'] ?? {};
                                          return DropdownMenuItem<Map<String, dynamic>>(
                                            value: zimmet,
                                            child: Padding(
                                              padding: const EdgeInsets.symmetric(horizontal: 16),
                                              child: Row(
                                                children: [
                                                  const Icon(Icons.devices_outlined, size: 18, color: AppColors.celikelGold),
                                                  const SizedBox(width: 12),
                                                  Expanded(
                                                    child: Text(
                                                      '${cihaz['cihaz_kodu']} - ${cihaz['marka_model']}',
                                                      style: const TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary, fontSize: 14),
                                                      overflow: TextOverflow.ellipsis,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          );
                                        }).toList(),
                                        onChanged: (value) => controller.secilenZimmet.value = value,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 24),

                                  const Text('Arıza Açıklaması', style: TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary, fontSize: 15, fontWeight: FontWeight.w600)),
                                  const SizedBox(height: 12),
                                  CustomTextField(
                                    controller: controller.aciklamaController,
                                    label: 'Açıklama',
                                    hint: 'Arızanın belirtileri, ne zaman başladığı gibi detayları yazın...',
                                    prefixIcon: Icons.description_outlined,
                                    textInputAction: TextInputAction.done,
                                    onFieldSubmitted: (_) => controller.arizaBildir(),
                                    validator: (value) {
                                      if (value == null || value.trim().isEmpty) return 'Lütfen arıza açıklamasını yazın';
                                      if (value.trim().length < 10) return 'Lütfen daha detaylı bir açıklama yazın (en az 10 karakter)';
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 40),

                                  SizedBox(
                                    width: double.infinity,
                                    height: 56,
                                    child: ElevatedButton(
                                      onPressed: controller.isSubmitting.value ? null : controller.arizaBildir,
                                      style: ElevatedButton.styleFrom(
                                        padding: EdgeInsets.zero,
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                      ),
                                      child: Ink(
                                        decoration: BoxDecoration(gradient: AppColors.buttonGradient, borderRadius: BorderRadius.circular(14)),
                                        child: Container(
                                          alignment: Alignment.center,
                                          child: controller.isSubmitting.value
                                              ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: AppColors.celikelDarkest, strokeWidth: 3))
                                              : const Text('ARIZA BİLDİRİMİNİ GÖNDER', style: TextStyle(fontFamily: 'Inter', fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.celikelDarkest, letterSpacing: 1.2)),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                    )),
            ),
          ),
        ],
      ),
    );
  }
}
