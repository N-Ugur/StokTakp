import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../controllers/auth_controller.dart';
import '../controllers/zimmet_controller.dart';
import '../controllers/cihaz_controller.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:io';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class IadeArizaAlController extends GetxController with GetSingleTickerProviderStateMixin {
  final formKey = GlobalKey<FormState>();
  final sicilController = TextEditingController();
  final aciklamaController = TextEditingController();
  
  final _zimmetController = Get.find<ZimmetController>();

  final kullaniciCihazlari = <Map<String, dynamic>>[].obs;
  final secilenCihaz = Rxn<Map<String, dynamic>>();
  final islemTuru = 'saglam_iade'.obs;
  final isSubmitting = false.obs;
  final isLoading = false.obs;

  late AnimationController animController;
  late Animation<double> fadeAnim;

  @override
  void onInit() {
    super.onInit();
    animController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    fadeAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: animController, curve: Curves.easeOut));
    animController.forward();
  }

  @override
  void onClose() {
    sicilController.dispose();
    aciklamaController.dispose();
    animController.dispose();
    super.onClose();
  }

  Future<void> sicilNoSorgula() async {
    final sicil = sicilController.text.trim();
    if (sicil.isEmpty) return;

    isLoading.value = true;
    kullaniciCihazlari.clear();
    secilenCihaz.value = null;

    try {
      final activeZimmets = await _zimmetController.getPersonelAktifZimmetler(sicil);
      
      kullaniciCihazlari.assignAll(activeZimmets);
      isLoading.value = false;

      if (kullaniciCihazlari.isEmpty) {
        Get.snackbar(
          'Bilgi', 
          '$sicil numaralı personele ait aktif zimmet bulunamadı.',
          backgroundColor: AppColors.error,
          colorText: Colors.white,
        );
      }
    } catch (e) {
      isLoading.value = false;
      Get.snackbar('Hata', 'Hata: $e', backgroundColor: AppColors.error, colorText: Colors.white);
    }
  }

  Future<void> iadeBelgesiOlustur({
    required Map<String, dynamic> cihaz,
    required int kullaniciId,
  }) async {
    try {
      final personel = await Supabase.instance.client
          .from('tbl_kullanici')
          .select('ad_soyad, sicil_no')
          .eq('kullanici_id', kullaniciId)
          .maybeSingle();

      final tarih = DateTime.now();
      final tarihStr = '${tarih.day.toString().padLeft(2,'0')}.${tarih.month.toString().padLeft(2,'0')}.${tarih.year}';
      
      final personelAd = personel?['ad_soyad'] ?? 'Bilinmiyor';
      final sicilNo = personel?['sicil_no'] ?? '-';
      
      final cihazKodu = cihaz['cihaz_kodu'] ?? '';
      final markaModel = cihaz['marka_model'] ?? '';
      final kategoriMap = cihaz['tbl_kategori'] as Map<String, dynamic>?;
      final kategoriAdi = kategoriMap?['kategori_adi'] ?? 'Cihaz';
      
      final itAd = Get.find<AuthController>().kullanici.value?['ad_soyad'] ?? '';

      if (kIsWeb || Platform.isAndroid || Platform.isIOS) {
        Get.snackbar(
          'Bilgi',
          'Tutanak oluşturma yalnızca masaüstü (PC) sürümünde desteklenir.',
          backgroundColor: AppColors.warning,
          colorText: Colors.white,
        );
        return;
      }

      final dosyaYolu = await FilePicker.platform.saveFile(
        dialogTitle: 'İade Tutanağını Kaydet',
        fileName: 'Iade_${sicilNo}${cihazKodu.isNotEmpty ? '_$cihazKodu' : ''}_$tarihStr.docx',
        allowedExtensions: ['docx'],
        type: FileType.custom,
      );

      if (dosyaYolu != null) {
        final pythonResult = await Process.run('python', [
          'c:\\StokTkp\\scripts\\generate_docx.py',
          '--output', dosyaYolu,
          '--mode', 'iade',
          '--personel-ad', personelAd,
          '--personel-sicil', sicilNo.toString(),
          '--it-ad', itAd,
          '--cihaz-kodu', cihazKodu,
          '--marka-model', markaModel,
          '--kategori-adi', kategoriAdi,
          '--adet', '1',
          '--not', aciklamaController.text.trim(),
          '--logo-path', 'c:\\StokTkp\\assets\\images\\celikel_logo.jpg',
          '--islem-turu', islemTuru.value,
        ]);

        if (pythonResult.exitCode != 0) {
          throw Exception(pythonResult.stderr);
        }

        Get.dialog(
          AlertDialog(
            backgroundColor: AppColors.bgCard,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Row(children: [
              Icon(Icons.check_circle_outline, color: AppColors.success),
              SizedBox(width: 10),
              Text('İade Tutanağı Hazır!', style: TextStyle(color: AppColors.textPrimary, fontFamily: 'Inter')),
            ]),
            content: Text('İade tutanağı Word formatında (.docx) kaydedildi:\n$dosyaYolu',
                style: const TextStyle(color: AppColors.textSecondary, fontFamily: 'Inter', fontSize: 13)),
            actions: [
              TextButton(
                onPressed: () => Get.back(),
                child: const Text('Tamam', style: TextStyle(color: AppColors.celikelGold)),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.celikelGold),
                icon: const Icon(Icons.print_rounded, color: AppColors.celikelDarkest, size: 18),
                label: const Text('Yazdır', style: TextStyle(color: AppColors.celikelDarkest, fontFamily: 'Inter')),
                onPressed: () async {
                  Get.back();
                  await Process.run('powershell', ['-Command', 'Start-Process', '-FilePath', '"$dosyaYolu"', '-Verb', 'Print']);
                },
              ),
            ],
          ),
        );
      }
    } catch (e) {
      Get.snackbar('Uyarı', 'Tutanak oluşturulamadı: $e', backgroundColor: AppColors.warning, colorText: Colors.white);
    }
  }

  void islemiTamamla() async {
    if (formKey.currentState!.validate() && secilenCihaz.value != null) {
      isSubmitting.value = true;

      try {
        final zimmetId = secilenCihaz.value!['zimmet_id'];
        final cihaz = secilenCihaz.value!['tbl_cihaz'];
        final cihazId = cihaz['cihaz_id'];
        final kullaniciId = secilenCihaz.value!['kullanici_id'];
        final aciklama = aciklamaController.text.trim();
        final itId = Get.find<AuthController>().kullanici.value!['kullanici_id'];

        final success = await _zimmetController.iadeAl(
          zimmetId: zimmetId,
          cihazId: cihazId,
          kullaniciId: kullaniciId,
          islemTuru: islemTuru.value,
          aciklama: aciklama,
          itId: itId,
        );

        isSubmitting.value = false;

        if (success) {
          Get.find<CihazController>().fetchCihazlar();
          Get.find<CihazController>().fetchStats();

          final cihazKodu = cihaz['cihaz_kodu'] ?? '';
          String islemMetni = islemTuru.value == 'saglam_iade'
              ? 'sağlam olarak depoya iade alındı'
              : 'arızalı olarak Arıza Deposu\'na gönderildi';

          Get.back();
          Get.snackbar(
            'Başarılı',
            '$cihazKodu kodlu cihaz $islemMetni.',
            backgroundColor: islemTuru.value == 'saglam_iade' ? AppColors.success : AppColors.warning,
            colorText: islemTuru.value == 'saglam_iade' ? Colors.white : AppColors.celikelDarkest,
            icon: Icon(
              islemTuru.value == 'saglam_iade' ? Icons.check_circle_outline : Icons.build_circle_outlined,
              color: islemTuru.value == 'saglam_iade' ? Colors.white : AppColors.celikelDarkest,
            ),
            mainButton: TextButton(
              onPressed: () => iadeBelgesiOlustur(cihaz: cihaz, kullaniciId: kullaniciId),
              child: Text('Tutanak Oluştur', style: TextStyle(color: islemTuru.value == 'saglam_iade' ? Colors.white : AppColors.celikelDarkest, fontWeight: FontWeight.bold)),
            ),
            duration: const Duration(seconds: 4),
          );
        }
      } catch (e) {
        isSubmitting.value = false;
        Get.snackbar('Hata', 'Hata: $e', backgroundColor: AppColors.error, colorText: Colors.white);
      }
    } else if (secilenCihaz.value == null) {
      Get.snackbar('Uyarı', 'Lütfen iade/arıza alınacak bir cihaz seçin.', backgroundColor: AppColors.error, colorText: Colors.white);
    }
  }
}

class IadeArizaAlScreen extends StatelessWidget {
  const IadeArizaAlScreen({super.key});

  Widget _buildRadioOption({
    required IadeArizaAlController controller,
    required String title,
    required String value,
    required IconData icon,
    required Color activeColor,
  }) {
    return Obx(() {
      final isSelected = controller.islemTuru.value == value;
      return GestureDetector(
        onTap: () => controller.islemTuru.value = value,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: isSelected ? activeColor.withValues(alpha: 0.15) : AppColors.bgCard,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected ? activeColor : AppColors.celikelGold.withValues(alpha: 0.2),
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: isSelected ? activeColor : AppColors.textSecondary, size: 28),
              const SizedBox(height: 8),
              Text(
                title,
                style: TextStyle(
                  fontFamily: 'Inter',
                  color: isSelected ? activeColor : AppColors.textSecondary,
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(IadeArizaAlController());

    return Scaffold(
      backgroundColor: AppColors.bgDark,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'İade / Arıza Kaydı',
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
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.all(24.0),
                child: Form(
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
                            Icon(Icons.assignment_return_outlined, color: AppColors.celikelGold),
                            SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Personelin üzerindeki cihazı sağlam iade alabilir veya arızalı olarak servise gönderebilirsiniz.',
                                style: TextStyle(fontFamily: 'Inter', color: AppColors.textSecondary, fontSize: 13, height: 1.4),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 28),

                      const Text('Personel Sorgulama', style: TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary, fontSize: 15, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: CustomTextField(
                              controller: controller.sicilController,
                              label: 'Sicil No',
                              hint: 'Personel Sicil No (Örn: 12345)',
                              prefixIcon: Icons.badge_outlined,
                              keyboardType: TextInputType.number,
                              textInputAction: TextInputAction.search,
                              onFieldSubmitted: (_) => controller.sicilNoSorgula(),
                              validator: (value) {
                                if (value == null || value.isEmpty) return 'Zorunlu alan';
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Container(
                            margin: const EdgeInsets.only(top: 24),
                            height: 52, width: 52,
                            decoration: BoxDecoration(gradient: AppColors.buttonGradient, borderRadius: BorderRadius.circular(12)),
                            child: Obx(() => controller.isLoading.value
                                ? const Padding(padding: EdgeInsets.all(14.0), child: CircularProgressIndicator(color: AppColors.celikelDarkest, strokeWidth: 2))
                                : IconButton(icon: const Icon(Icons.search_rounded, color: AppColors.celikelDarkest), onPressed: controller.sicilNoSorgula)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      Obx(() {
                        if (controller.kullaniciCihazlari.isNotEmpty) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('İade Alınacak Cihaz', style: TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary, fontSize: 15, fontWeight: FontWeight.w600)),
                              const SizedBox(height: 12),
                              Container(
                                decoration: BoxDecoration(
                                  color: AppColors.bgInput,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: AppColors.celikelGold.withValues(alpha: 0.3)),
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<Map<String, dynamic>>(
                                    value: controller.secilenCihaz.value,
                                    isExpanded: true,
                                    hint: const Padding(
                                      padding: EdgeInsets.symmetric(horizontal: 16),
                                      child: Text('Zimmetli Cihazlardan Seçin...', style: TextStyle(fontFamily: 'Inter', color: AppColors.textHint, fontSize: 15)),
                                    ),
                                    dropdownColor: AppColors.bgCard,
                                    icon: const Padding(padding: EdgeInsets.only(right: 16), child: Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.textHint)),
                                    items: controller.kullaniciCihazlari.map((zimmet) {
                                      final cihaz = zimmet['tbl_cihaz'];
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
                                    onChanged: (value) => controller.secilenCihaz.value = value,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 24),

                              const Text('İşlem Türü', style: TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary, fontSize: 15, fontWeight: FontWeight.w600)),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(child: _buildRadioOption(controller: controller, title: 'Sağlam İade', value: 'saglam_iade', icon: Icons.check_circle_outline, activeColor: AppColors.success)),
                                  const SizedBox(width: 12),
                                  Expanded(child: _buildRadioOption(controller: controller, title: 'Arızalı İade', value: 'arizali_iade', icon: Icons.build_circle_outlined, activeColor: AppColors.warning)),
                                ],
                              ),
                              const SizedBox(height: 24),

                              const Text('Açıklama / Arıza Sebebi', style: TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary, fontSize: 15, fontWeight: FontWeight.w600)),
                              const SizedBox(height: 12),
                              CustomTextField(
                                controller: controller.aciklamaController,
                                label: 'Açıklama',
                                hint: controller.islemTuru.value == 'saglam_iade' ? 'Cihazın durumu hakkında notlar...' : 'Arıza belirtilerini detaylıca yazın...',
                                prefixIcon: Icons.notes_rounded,
                              ),

                              const SizedBox(height: 40),

                              SizedBox(
                                width: double.infinity,
                                height: 56,
                                child: ElevatedButton(
                                  onPressed: controller.isSubmitting.value ? null : controller.islemiTamamla,
                                  style: ElevatedButton.styleFrom(
                                    padding: EdgeInsets.zero,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                  ),
                                  child: Ink(
                                    decoration: BoxDecoration(
                                      color: controller.islemTuru.value == 'saglam_iade' ? AppColors.success : AppColors.warning,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Container(
                                      alignment: Alignment.center,
                                      child: controller.isSubmitting.value
                                          ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: AppColors.celikelDarkest, strokeWidth: 3))
                                          : Text(
                                              controller.islemTuru.value == 'saglam_iade' ? 'SAĞLAM OLARAK İADE AL' : 'ARIZALI OLARAK İADE AL',
                                              style: const TextStyle(fontFamily: 'Inter', fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.celikelDarkest, letterSpacing: 1.0),
                                            ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          );
                        }
                        return const SizedBox.shrink();
                      }),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
