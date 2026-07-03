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

class ZimmetVerController extends GetxController with GetSingleTickerProviderStateMixin {
  final formKey = GlobalKey<FormState>();
  final sicilController = TextEditingController();
  final notController = TextEditingController();
  final adetController = TextEditingController(text: '1');
  
  final _zimmetController = Get.find<ZimmetController>();
  final _cihazController = Get.find<CihazController>();
  
  final secilenCihaz = Rxn<Map<String, dynamic>>();
  final secilebilirCihazlar = <Map<String, dynamic>>[].obs;
  final bulunanPersonel = Rxn<Map<String, dynamic>>();
  
  final isSubmitting = false.obs;
  final isLoading = true.obs;

  late AnimationController animController;
  late Animation<double> fadeAnim;

  bool get isSarfMalzeme {
    if (secilenCihaz.value == null) return false;
    final tur = secilenCihaz.value!['tbl_kategori']?['tur'] as String? ?? '';
    return tur == 'Sarf Malzeme';
  }

  @override
  void onInit() {
    super.onInit();
    animController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    fadeAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: animController, curve: Curves.easeOut));
    animController.forward();
    
    Future.microtask(() => cihazlariGetir());
  }

  @override
  void onClose() {
    sicilController.dispose();
    notController.dispose();
    adetController.dispose();
    animController.dispose();
    super.onClose();
  }

  Future<void> cihazlariGetir() async {
    try {
      await _cihazController.fetchCihazlar();
      secilebilirCihazlar.assignAll(
        _cihazController.cihazlarListesi.where((c) => c['durum'] == 'Normal').toList()
      );
      isLoading.value = false;
    } catch (e) {
      isLoading.value = false;
      Get.snackbar('Hata', 'Cihazlar yüklenirken hata: $e', backgroundColor: AppColors.error, colorText: Colors.white);
    }
  }

  Future<void> personelSorgula() async {
    final sicil = sicilController.text.trim();
    if (sicil.isEmpty) return;
    try {
      final personel = await Supabase.instance.client
          .from('tbl_kullanici')
          .select('kullanici_id, ad_soyad, sicil_no')
          .eq('sicil_no', sicil)
          .maybeSingle();
      
      bulunanPersonel.value = personel;
      
      if (personel == null) {
        Get.snackbar('Uyarı', 'Bu sicil numarasına ait personel bulunamadı.',
            backgroundColor: AppColors.warning, colorText: Colors.white);
      }
    } catch (e) {
      Get.snackbar('Hata', 'Personel sorgulanırken hata: $e',
          backgroundColor: AppColors.error, colorText: Colors.white);
    }
  }

  Future<void> zimmetBelgesiOlustur({
    required Map<String, dynamic> cihaz,
    required Map<String, dynamic> personel,
    required int adet,
  }) async {
    try {
      final tarih = DateTime.now();
      final tarihStr = '${tarih.day.toString().padLeft(2,'0')}.${tarih.month.toString().padLeft(2,'0')}.${tarih.year}';
      
      final personelAd = personel['ad_soyad'] ?? '';
      final sicilNo = personel['sicil_no'] ?? '';
      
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
        dialogTitle: 'Zimmet Tutanağını Kaydet',
        fileName: 'Zimmet_${sicilNo}${cihazKodu.isNotEmpty ? '_$cihazKodu' : ''}_$tarihStr.docx',
        allowedExtensions: ['docx'],
        type: FileType.custom,
      );

      if (dosyaYolu != null) {
        final pythonResult = await Process.run('python', [
          'c:\\StokTkp\\scripts\\generate_docx.py',
          '--output', dosyaYolu,
          '--mode', 'zimmet',
          '--personel-ad', personelAd,
          '--personel-sicil', sicilNo.toString(),
          '--it-ad', itAd,
          '--cihaz-kodu', cihazKodu,
          '--marka-model', markaModel,
          '--kategori-adi', kategoriAdi,
          '--adet', adet.toString(),
          '--not', notController.text.trim(),
          '--logo-path', 'c:\\StokTkp\\assets\\images\\celikel_logo.jpg',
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
              Text('Tutanak Hazır!', style: TextStyle(color: AppColors.textPrimary, fontFamily: 'Inter')),
            ]),
            content: Text('Zimmet tutanağı Word formatında (.docx) kaydedildi:\n$dosyaYolu',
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
      Get.snackbar('Uyarı', 'Tutanak oluşturulamadı: $e',
          backgroundColor: AppColors.warning, colorText: Colors.white);
    }
  }

  void zimmetle() async {
    if (formKey.currentState!.validate() && secilenCihaz.value != null) {
      if (bulunanPersonel.value == null) {
        await personelSorgula();
        if (bulunanPersonel.value == null) return;
      }

      if (isSarfMalzeme) {
        final istenenAdet = int.tryParse(adetController.text.trim()) ?? 1;
        final mevcutAdet = secilenCihaz.value!['adet'] as int? ?? 0;
        if (istenenAdet > mevcutAdet) {
          Get.snackbar(
            'Yetersiz Stok!',
            'Depoda yeterli stok yok. Mevcut: $mevcutAdet, İstenen: $istenenAdet',
            backgroundColor: AppColors.error,
            colorText: Colors.white,
            snackPosition: SnackPosition.TOP,
          );
          return;
        }
      }

      isSubmitting.value = true;
      final sicil = sicilController.text.trim();

      try {
        final personelId = bulunanPersonel.value!['kullanici_id'];
        final cihazId = secilenCihaz.value!['cihaz_id'];
        final itId = Get.find<AuthController>().kullanici.value!['kullanici_id'];
        final adet = isSarfMalzeme ? (int.tryParse(adetController.text.trim()) ?? 1) : 1;
        final mevcutAdet = secilenCihaz.value!['adet'] as int? ?? 0;

        final success = await _zimmetController.zimmetVer(
          cihazId: cihazId,
          personelId: personelId,
          adet: adet,
          isSarfMalzeme: isSarfMalzeme,
          mevcutAdet: mevcutAdet,
          itId: itId,
        );

        isSubmitting.value = false;

        if (success) {
          Get.back();
          Get.snackbar(
            'Başarılı',
            '${secilenCihaz.value!['cihaz_kodu']} kodlu ürün, $sicil sicil numarasına zimmetlendi!',
            backgroundColor: AppColors.success,
            colorText: Colors.white,
            icon: const Icon(Icons.check_circle_outline, color: Colors.white),
            mainButton: TextButton(
              onPressed: () => zimmetBelgesiOlustur(
                cihaz: secilenCihaz.value!,
                personel: bulunanPersonel.value!,
                adet: adet,
              ),
              child: const Text('Tutanak Oluştur', style: TextStyle(color: AppColors.celikelDarkest, fontWeight: FontWeight.bold)),
            ),
          );
        }
      } catch (e) {
        isSubmitting.value = false;
        Get.snackbar('Hata', 'Hata: $e', backgroundColor: AppColors.error, colorText: Colors.white);
      }
    } else if (secilenCihaz.value == null) {
      Get.snackbar('Uyarı', 'Lütfen depodan bir cihaz seçin.', backgroundColor: AppColors.error, colorText: Colors.white);
    }
  }
}

class ZimmetVerScreen extends StatelessWidget {
  const ZimmetVerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(ZimmetVerController());

    return Scaffold(
      backgroundColor: AppColors.bgDark,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Yeni Zimmet Ver',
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
                      // Bilgi Kartı
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.bgCard,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.celikelGold.withValues(alpha: 0.3)),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.info_outline, color: AppColors.celikelGold),
                            SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Depodaki uygun bir cihazı seçerek personele zimmet kaydı oluşturabilirsiniz.',
                                style: TextStyle(fontFamily: 'Inter', color: AppColors.textSecondary, fontSize: 13, height: 1.4),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 28),

                      // Cihaz Seçimi
                      const Text(
                        'Cihaz Seçimi',
                        style: TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary, fontSize: 15, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        decoration: BoxDecoration(
                          color: AppColors.bgInput,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.celikelGold.withValues(alpha: 0.3)),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: Obx(() => controller.isLoading.value 
                            ? const Padding(
                                padding: EdgeInsets.all(16.0),
                                child: Text('Cihazlar yükleniyor...', style: TextStyle(color: AppColors.textHint)),
                              )
                            : DropdownButton<Map<String, dynamic>>(
                            value: controller.secilenCihaz.value,
                            isExpanded: true,
                            hint: const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 16),
                              child: Text('Depodan Cihaz Seçin...', style: TextStyle(fontFamily: 'Inter', color: AppColors.textHint, fontSize: 15)),
                            ),
                            dropdownColor: AppColors.bgCard,
                            icon: const Padding(
                              padding: EdgeInsets.only(right: 16),
                              child: Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.textHint),
                            ),
                            items: controller.secilebilirCihazlar.map((cihaz) {
                              return DropdownMenuItem<Map<String, dynamic>>(
                                value: cihaz,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 16),
                                  child: Row(
                                    children: [
                                      Icon(
                                        cihaz['tbl_kategori']?['tur'] == 'Sarf Malzeme' ? Icons.layers_outlined : Icons.devices_outlined,
                                        size: 18,
                                        color: cihaz['tbl_kategori']?['tur'] == 'Sarf Malzeme' ? AppColors.warning : AppColors.celikelGold,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          cihaz['tbl_kategori']?['tur'] == 'Sarf Malzeme'
                                              ? '${cihaz['marka_model']} (Stok: ${cihaz['adet'] ?? 0})'
                                              : '${cihaz['cihaz_kodu']} - ${cihaz['marka_model']}',
                                          style: const TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary, fontSize: 14),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
                            onChanged: (value) => controller.secilenCihaz.value = value,
                          )),
                        ),
                      ),
                      
                      // Seçilen cihaz bilgi kartı
                      Obx(() {
                        if (controller.secilenCihaz.value != null) {
                          return Container(
                            margin: const EdgeInsets.only(top: 16, bottom: 16),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: controller.isSarfMalzeme
                                  ? AppColors.warning.withValues(alpha: 0.1)
                                  : AppColors.celikelGold.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: controller.isSarfMalzeme
                                  ? AppColors.warning.withValues(alpha: 0.4)
                                  : AppColors.celikelGold.withValues(alpha: 0.3)),
                            ),
                            child: Row(children: [
                              Icon(controller.isSarfMalzeme ? Icons.layers_outlined : Icons.devices_rounded,
                                  color: controller.isSarfMalzeme ? AppColors.warning : AppColors.celikelGold, size: 20),
                              const SizedBox(width: 10),
                              Expanded(child: Text(
                                controller.isSarfMalzeme
                                    ? 'Sarf Malzeme • Depoda ${controller.secilenCihaz.value!['adet'] ?? 0} adet mevcut'
                                    : 'Demirbaş • Tekil cihaz zimmetleniyor',
                                style: TextStyle(fontFamily: 'Inter', color: controller.isSarfMalzeme ? AppColors.warning : AppColors.celikelGold, fontSize: 13, fontWeight: FontWeight.w500),
                              )),
                            ]),
                          );
                        }
                        return const SizedBox.shrink();
                      }),

                      // Adet Girişi (Sarf Malzeme için)
                      Obx(() {
                        if (controller.isSarfMalzeme) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Verilecek Adet',
                                style: TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary, fontSize: 15, fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 12),
                              CustomTextField(
                                controller: controller.adetController,
                                label: 'Adet',
                                hint: '1',
                                prefixIcon: Icons.format_list_numbered_rounded,
                                keyboardType: TextInputType.number,
                                validator: (value) {
                                  final a = int.tryParse(value ?? '');
                                  if (a == null || a <= 0) return 'Geçerli bir adet girin';
                                  return null;
                                },
                              ),
                              const SizedBox(height: 24),
                            ]
                          );
                        }
                        return const SizedBox.shrink();
                      }),

                      // Personel Sicil No
                      const Text(
                        'Zimmetlenecek Personel',
                        style: TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary, fontSize: 15, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 12),
                      Row(children: [
                        Expanded(
                          child: CustomTextField(
                            controller: controller.sicilController,
                            label: 'Sicil No',
                            hint: 'Personel Sicil No',
                            prefixIcon: Icons.badge_outlined,
                            keyboardType: TextInputType.number,
                            textInputAction: TextInputAction.search,
                            onFieldSubmitted: (_) => controller.personelSorgula(),
                            validator: (value) {
                              if (value == null || value.isEmpty) return 'Lütfen sicil numarası girin';
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          height: 56, width: 56,
                          decoration: BoxDecoration(
                            color: AppColors.bgInput,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.celikelGold.withValues(alpha: 0.4)),
                          ),
                          child: IconButton(
                            icon: const Icon(Icons.search_rounded, color: AppColors.celikelGold),
                            onPressed: controller.personelSorgula,
                            tooltip: 'Personeli Sorgula',
                          ),
                        ),
                      ]),
                      
                      // Personel bilgisi gösterimi
                      Obx(() {
                        if (controller.bulunanPersonel.value != null) {
                          return Container(
                            margin: const EdgeInsets.only(top: 10),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(
                              color: AppColors.success.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppColors.success.withValues(alpha: 0.4)),
                            ),
                            child: Row(children: [
                              const Icon(Icons.person_outline, color: AppColors.success, size: 18),
                              const SizedBox(width: 8),
                              Text(
                                '${controller.bulunanPersonel.value!['ad_soyad']} • Sicil: ${controller.bulunanPersonel.value!['sicil_no']}',
                                style: const TextStyle(fontFamily: 'Inter', color: AppColors.success, fontSize: 13),
                              ),
                            ]),
                          );
                        }
                        return const SizedBox.shrink();
                      }),

                      const SizedBox(height: 24),
                      // Not / Açıklama
                      const Text(
                        'Ek Açıklama (İsteğe Bağlı)',
                        style: TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary, fontSize: 15, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 12),
                      CustomTextField(
                        controller: controller.notController,
                        label: 'Not',
                        hint: 'Zimmet ile ilgili notunuz...',
                        prefixIcon: Icons.notes_rounded,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => controller.zimmetle(),
                      ),
                      
                      const SizedBox(height: 40),

                      // Kaydet Butonu
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: Obx(() => ElevatedButton(
                          onPressed: controller.isSubmitting.value ? null : controller.zimmetle,
                          style: ElevatedButton.styleFrom(
                            padding: EdgeInsets.zero,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          child: Ink(
                            decoration: BoxDecoration(
                              gradient: AppColors.buttonGradient,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Container(
                              alignment: Alignment.center,
                              child: controller.isSubmitting.value
                                  ? const SizedBox(
                                      width: 24, height: 24,
                                      child: CircularProgressIndicator(color: AppColors.celikelDarkest, strokeWidth: 3),
                                    )
                                  : const Text(
                                      'CİHAZI ZİMMETLE',
                                      style: TextStyle(fontFamily: 'Inter', fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.celikelDarkest, letterSpacing: 1.2),
                                    ),
                            ),
                          ),
                        )),
                      ),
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
