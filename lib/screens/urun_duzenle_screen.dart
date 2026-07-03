import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/auth_controller.dart';
import '../controllers/cihaz_controller.dart';
import '../controllers/depo_kategori_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class UrunDuzenleController extends GetxController with GetSingleTickerProviderStateMixin {
  final Map<String, dynamic> cihaz;
  
  UrunDuzenleController({required this.cihaz});

  final formKey = GlobalKey<FormState>();
  final cihazKoduController = TextEditingController();
  final markaModelController = TextEditingController();
  final yeniKategoriAdiController = TextEditingController();

  final _cihazController = Get.find<CihazController>();
  late final DepoKategoriController _depoKategoriController;

  final kategoriler = <Map<String, dynamic>>[].obs;
  final depolar = <Map<String, dynamic>>[].obs;

  final secilenKategori = Rxn<Map<String, dynamic>>();
  final secilenDepo = Rxn<Map<String, dynamic>>();
  final secilenDurum = 'Normal'.obs;

  final isLoading = true.obs;
  final isSubmitting = false.obs;
  
  final isSavingKategori = false.obs;
  final seciliYeniKategoriTuru = 'Sarf Malzeme'.obs;

  late AnimationController animController;
  late Animation<double> fadeAnim;

  @override
  void onInit() {
    super.onInit();
    _depoKategoriController = Get.put(DepoKategoriController());

    String currentCode = cihaz['cihaz_kodu'] ?? '';
    if (!currentCode.toUpperCase().startsWith('CLK-')) {
      currentCode = 'CLK-${currentCode.toUpperCase().replaceAll('CLK-', '')}';
    }
    cihazKoduController.text = currentCode.toUpperCase();
    markaModelController.text = cihaz['marka_model'] ?? '';
    secilenDurum.value = cihaz['durum'] ?? 'Normal';

    animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    fadeAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: animController, curve: Curves.easeOut),
    );
    animController.forward();
    
    Future.microtask(() => formVerileriniGetir());
  }

  @override
  void onClose() {
    cihazKoduController.dispose();
    markaModelController.dispose();
    yeniKategoriAdiController.dispose();
    animController.dispose();
    super.onClose();
  }

  Future<void> formVerileriniGetir() async {
    try {
      await _depoKategoriController.verileriYukle();
      kategoriler.assignAll(_depoKategoriController.kategoriler);
      depolar.assignAll(_depoKategoriController.depolar);

      final currentKategoriId = cihaz['kategori_id'];
      if (currentKategoriId != null && kategoriler.isNotEmpty) {
        secilenKategori.value = kategoriler.firstWhere(
          (kat) => kat['kategori_id'] == currentKategoriId,
          orElse: () => kategoriler.first,
        );
      } else if (kategoriler.isNotEmpty) {
        secilenKategori.value = kategoriler.first;
      }

      final currentDepoId = cihaz['bulundugu_depo_id'] ?? cihaz['depo_id'];
      if (currentDepoId != null && depolar.isNotEmpty) {
        secilenDepo.value = depolar.firstWhere(
          (depo) => depo['depo_id'] == currentDepoId,
          orElse: () => depolar.first,
        );
      } else if (depolar.isNotEmpty) {
        secilenDepo.value = depolar.first;
      }

      isLoading.value = false;
    } catch (e) {
      isLoading.value = false;
      Get.snackbar(
        'Hata',
        'Form seçenekleri yüklenirken hata oluştu: $e',
        backgroundColor: AppColors.error,
        colorText: Colors.white,
      );
    }
  }

  void yeniKategoriEkleDialog() {
    yeniKategoriAdiController.clear();
    seciliYeniKategoriTuru.value = 'Sarf Malzeme';
    isSavingKategori.value = false;

    Get.dialog(
      AlertDialog(
        backgroundColor: AppColors.bgCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: AppColors.celikelGold.withValues(alpha: 0.2)),
        ),
        title: const Text(
          'Yeni Kategori Ekle',
          style: TextStyle(
            fontFamily: 'Inter',
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Eklemek istediğiniz kategori adını ve türünü girin:',
              style: TextStyle(
                fontFamily: 'Inter',
                color: AppColors.textSecondary,
                fontSize: 13,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            CustomTextField(
              controller: yeniKategoriAdiController,
              label: 'Kategori Adı',
              hint: 'Örn: Defter, Kırtasiye, Kitap',
              prefixIcon: Icons.category_outlined,
            ),
            const SizedBox(height: 20),
            const Text(
              'Kategori Türü',
              style: TextStyle(
                fontFamily: 'Inter',
                color: AppColors.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.bgInput,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.celikelGold.withValues(alpha: 0.3)),
              ),
              alignment: Alignment.center,
              child: Obx(() => DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: seciliYeniKategoriTuru.value,
                  dropdownColor: AppColors.bgCard,
                  isExpanded: true,
                  icon: const Padding(
                    padding: EdgeInsets.only(right: 16),
                    child: Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.textHint),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'Donanım', child: Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Text('Donanım (PC, Monitör vb.)', style: TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary, fontSize: 14)))),
                    DropdownMenuItem(value: 'Sarf Malzeme', child: Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Text('Sarf Malzeme (Defter, Kalem vb.)', style: TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary, fontSize: 14)))),
                    DropdownMenuItem(value: 'Yazılım', child: Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Text('Yazılım (Lisans vb.)', style: TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary, fontSize: 14)))),
                    DropdownMenuItem(value: 'Diğer', child: Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Text('Diğer Malzemeler', style: TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary, fontSize: 14)))),
                  ],
                  onChanged: (val) {
                    if (val != null) seciliYeniKategoriTuru.value = val;
                  },
                ),
              )),
            ),
          ],
        ),
        actions: [
          Obx(() => TextButton(
            onPressed: isSavingKategori.value ? null : () => Get.back(),
            child: const Text('İptal', style: TextStyle(fontFamily: 'Inter', color: AppColors.textSecondary)),
          )),
          Obx(() => ElevatedButton(
            onPressed: isSavingKategori.value ? null : () => _kategoriKaydet(yeniKategoriAdiController.text.trim()),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.celikelGold,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: isSavingKategori.value
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: AppColors.celikelDarkest, strokeWidth: 2))
                : const Text('Ekle', style: TextStyle(fontFamily: 'Inter', color: AppColors.celikelDarkest, fontWeight: FontWeight.bold)),
          )),
        ],
      ),
    );
  }

  Future<void> _kategoriKaydet(String ad) async {
    if (ad.isEmpty) {
      Get.snackbar('Hata', 'Lütfen geçerli bir kategori adı girin.', backgroundColor: AppColors.error, colorText: Colors.white);
      return;
    }
    
    isSavingKategori.value = true;
    try {
      final success = await _depoKategoriController.kategoriEkle(ad, seciliYeniKategoriTuru.value);
      if (success) {
        await formVerileriniGetir();
        final found = kategoriler.where((k) => k['kategori_adi'].toString().toLowerCase() == ad.toLowerCase());
        if (found.isNotEmpty) secilenKategori.value = found.first;
        
        Get.back();
      }
    } catch (e) {
      Get.snackbar('Hata', 'Kategori eklenirken hata: $e', backgroundColor: AppColors.error, colorText: Colors.white);
    } finally {
      isSavingKategori.value = false;
    }
  }

  void urunGuncelle() async {
    if (formKey.currentState!.validate()) {
      isSubmitting.value = true;

      final cihazKodu = cihazKoduController.text.trim();
      final markaModel = markaModelController.text.trim();

      try {
        final authController = Get.find<AuthController>();
        final itId = authController.kullanici.value!['kullanici_id'];

        await _cihazController.cihazGuncelle(
          cihazId: cihaz['cihaz_id'],
          cihazKodu: cihazKodu,
          markaModel: markaModel,
          durum: secilenDurum.value,
          kategoriId: secilenKategori.value!['kategori_id'],
          depoId: secilenDepo.value!['depo_id'],
          itId: itId,
        );

        isSubmitting.value = false;
        
        Get.snackbar(
          'Başarılı', 
          'Cihaz bilgileri başarıyla güncellendi!',
          backgroundColor: AppColors.success, 
          colorText: Colors.white,
          icon: const Icon(Icons.check_circle_outline, color: Colors.white),
        );
        Get.back(result: true);
      } catch (e) {
        isSubmitting.value = false;
        Get.snackbar('Hata', 'Kayıt güncellenirken hata: $e', backgroundColor: AppColors.error, colorText: Colors.white);
      }
    }
  }
}

class UrunDuzenleScreen extends StatelessWidget {
  final Map<String, dynamic> cihaz;

  const UrunDuzenleScreen({super.key, required this.cihaz});

  @override
  Widget build(BuildContext context) {
    // Controller unique for each edit, to avoid state bleed if pushed multiple times
    final controller = Get.put(UrunDuzenleController(cihaz: cihaz), tag: cihaz['cihaz_id']?.toString());

    return Scaffold(
      backgroundColor: AppColors.bgDark,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Cihaz Bilgilerini Düzenle',
          style: TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary, fontSize: 18, fontWeight: FontWeight.w600),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.celikelGold, size: 20),
          onPressed: () {
            Get.delete<UrunDuzenleController>(tag: cihaz['cihaz_id']?.toString());
            Get.back();
          },
        ),
      ),
      body: Stack(
        children: [
          const Positioned.fill(child: AnimatedParticleBackground()),
          Obx(() {
            final isZimmetli = controller.secilenDurum.value.toLowerCase() == 'zimmetli';

            return controller.isLoading.value
              ? const Center(child: CircularProgressIndicator(color: AppColors.celikelGold))
              : SafeArea(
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
                            if (isZimmetli)
                              Container(
                                margin: const EdgeInsets.only(bottom: 24),
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: AppColors.info.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: AppColors.info.withValues(alpha: 0.4)),
                                ),
                                child: const Row(
                                  children: [
                                    Icon(Icons.info_outline_rounded, color: AppColors.info),
                                    SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        'Bu cihaz bir personele zimmetlidir. Cihazın durumunu değiştirmek için lütfen önce zimmet iadesi alın.',
                                        style: TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary, fontSize: 13, height: 1.4),
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else
                              Container(
                                margin: const EdgeInsets.only(bottom: 24),
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: AppColors.bgCard,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: AppColors.celikelGold.withValues(alpha: 0.3)),
                                ),
                                child: const Row(
                                  children: [
                                    Icon(Icons.edit_note_rounded, color: AppColors.celikelGold),
                                    SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        'Envanterdeki bu cihazın seri numarasını, marka modelini, kategorisini, konumunu veya stok durumunu güncelleyin.',
                                        style: TextStyle(fontFamily: 'Inter', color: AppColors.textSecondary, fontSize: 13, height: 1.4),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                            const Text('Cihaz Seri/Barkod Kodu', style: TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary, fontSize: 15, fontWeight: FontWeight.w600)),
                            const SizedBox(height: 12),
                            CustomTextField(
                              controller: controller.cihazKoduController,
                              label: 'Cihaz Kodu',
                              hint: 'Örn: CLK-MON-001',
                              prefixIcon: Icons.qr_code_scanner_rounded,
                              textInputAction: TextInputAction.next,
                              inputFormatters: [CihazKoduFormatter()],
                              textCapitalization: TextCapitalization.characters,
                              validator: (value) {
                                if (value == null || value.trim().isEmpty || value.trim() == 'CLK-') {
                                  return 'Lütfen geçerli bir cihaz kodu girin';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 24),

                            const Text('Marka ve Model Bilgisi', style: TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary, fontSize: 15, fontWeight: FontWeight.w600)),
                            const SizedBox(height: 12),
                            CustomTextField(
                              controller: controller.markaModelController,
                              label: 'Marka / Model',
                              hint: 'Örn: Asus ROG Strix G16',
                              prefixIcon: Icons.devices_other_rounded,
                              textInputAction: TextInputAction.next,
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) return 'Lütfen marka ve model bilgisini yazın';
                                return null;
                              },
                            ),
                            const SizedBox(height: 24),

                            const Text('Kategori', style: TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary, fontSize: 15, fontWeight: FontWeight.w600)),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: _buildDropdownContainer(
                                    child: DropdownButtonHideUnderline(
                                      child: DropdownButton<Map<String, dynamic>>(
                                        value: controller.secilenKategori.value,
                                        isExpanded: true,
                                        dropdownColor: AppColors.bgCard,
                                        icon: const Padding(padding: EdgeInsets.only(right: 16), child: Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.textHint)),
                                        items: controller.kategoriler.map((kat) {
                                          return DropdownMenuItem<Map<String, dynamic>>(
                                            value: kat,
                                            child: Padding(
                                              padding: const EdgeInsets.symmetric(horizontal: 16),
                                              child: Text('${kat['kategori_adi']} (${kat['tur']})', style: const TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary, fontSize: 14)),
                                            ),
                                          );
                                        }).toList(),
                                        onChanged: (value) => controller.secilenKategori.value = value,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Container(
                                  height: 56, width: 56,
                                  decoration: BoxDecoration(
                                    color: AppColors.bgInput,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: AppColors.celikelGold.withValues(alpha: 0.3)),
                                  ),
                                  child: IconButton(
                                    icon: const Icon(Icons.add_rounded, color: AppColors.celikelGold, size: 28),
                                    tooltip: 'Yeni Kategori Ekle',
                                    onPressed: controller.yeniKategoriEkleDialog,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 24),

                            const Text('Konumlandırılacağı Depo', style: TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary, fontSize: 15, fontWeight: FontWeight.w600)),
                            const SizedBox(height: 12),
                            _buildDropdownContainer(
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<Map<String, dynamic>>(
                                  value: controller.secilenDepo.value,
                                  isExpanded: true,
                                  dropdownColor: AppColors.bgCard,
                                  icon: const Padding(padding: EdgeInsets.only(right: 16), child: Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.textHint)),
                                  items: controller.depolar.map((depo) {
                                    return DropdownMenuItem<Map<String, dynamic>>(
                                      value: depo,
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 16),
                                        child: Text(depo['depo_adi'] == 'Normal' ? 'Depoda (Merkez Depo)' : depo['depo_adi'], style: const TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary, fontSize: 14)),
                                      ),
                                    );
                                  }).toList(),
                                  onChanged: (value) => controller.secilenDepo.value = value,
                                ),
                              ),
                            ),
                            const SizedBox(height: 24),

                            const Text('Cihazın Durumu', style: TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary, fontSize: 15, fontWeight: FontWeight.w600)),
                            const SizedBox(height: 12),
                            _buildDropdownContainer(
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  value: isZimmetli ? 'Zimmetli' : controller.secilenDurum.value,
                                  isExpanded: true,
                                  dropdownColor: AppColors.bgCard,
                                  icon: const Padding(padding: EdgeInsets.only(right: 16), child: Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.textHint)),
                                  onChanged: isZimmetli
                                      ? null
                                      : (value) {
                                          if (value != null) controller.secilenDurum.value = value;
                                        },
                                  items: isZimmetli
                                      ? const [
                                          DropdownMenuItem(
                                            value: 'Zimmetli',
                                            child: Padding(
                                              padding: EdgeInsets.symmetric(horizontal: 16),
                                              child: Text('Zimmetli (Personel Üzerinde)', style: TextStyle(fontFamily: 'Inter', fontSize: 14, color: AppColors.textSecondary)),
                                            ),
                                          )
                                        ]
                                      : const [
                                          DropdownMenuItem(value: 'Normal', child: Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Text('Depoda (Kullanılabilir)', style: TextStyle(fontFamily: 'Inter', fontSize: 14)))),
                                          DropdownMenuItem(value: 'Arızalı', child: Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Text('Arızalı (Bakım Lazım)', style: TextStyle(fontFamily: 'Inter', fontSize: 14)))),
                                          DropdownMenuItem(value: 'Hurda', child: Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Text('Hurda (Kullanım Dışı)', style: TextStyle(fontFamily: 'Inter', fontSize: 14)))),
                                        ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 40),

                            SizedBox(
                              width: double.infinity,
                              height: 56,
                              child: ElevatedButton(
                                onPressed: controller.isSubmitting.value ? null : controller.urunGuncelle,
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
                                        : const Text('DEĞİŞİKLİKLERİ KAYDET', style: TextStyle(fontFamily: 'Inter', fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.celikelDarkest, letterSpacing: 1.2)),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
          }),
        ],
      ),
    );
  }

  Widget _buildDropdownContainer({required Widget child}) {
    return Container(
      height: 56,
      decoration: BoxDecoration(
        color: AppColors.bgInput,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.celikelGold.withValues(alpha: 0.3)),
      ),
      alignment: Alignment.center,
      child: child,
    );
  }
}
