import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../controllers/auth_controller.dart';
import '../controllers/cihaz_controller.dart';
import '../controllers/depo_kategori_controller.dart';

class UrunEkleController extends GetxController with GetSingleTickerProviderStateMixin {
  final formKey = GlobalKey<FormState>();
  final cihazKoduController = TextEditingController(text: 'CLK-');
  final markaModelController = TextEditingController();
  final adetController = TextEditingController(text: '1');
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

  bool get isSarfMalzeme => secilenKategori.value != null && secilenKategori.value!['tur'] == 'Sarf Malzeme';

  late AnimationController animController;
  late Animation<double> fadeAnim;

  @override
  void onInit() {
    super.onInit();
    _depoKategoriController = Get.put(DepoKategoriController());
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
    adetController.dispose();
    yeniKategoriAdiController.dispose();
    animController.dispose();
    super.onClose();
  }

  Future<void> formVerileriniGetir() async {
    try {
      await _depoKategoriController.verileriYukle();
      kategoriler.assignAll(_depoKategoriController.kategoriler);
      depolar.assignAll(_depoKategoriController.depolar);

      if (kategoriler.isNotEmpty && secilenKategori.value == null) {
        secilenKategori.value = kategoriler.first;
      }
      if (depolar.isNotEmpty && secilenDepo.value == null) {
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
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF1E4A5E), width: 1),
              ),
              alignment: Alignment.center,
              child: Obx(() => DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: seciliYeniKategoriTuru.value,
                  isExpanded: true,
                  dropdownColor: AppColors.bgCard,
                  icon: const Padding(
                    padding: EdgeInsets.only(right: 16),
                    child: Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.textHint),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'Donanım', child: Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Text('Donanım (PC, Monitör vb.)', style: TextStyle(color: AppColors.textPrimary)))),
                    DropdownMenuItem(value: 'Sarf Malzeme', child: Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Text('Sarf Malzeme (Defter, Kalem vb.)', style: TextStyle(color: AppColors.textPrimary)))),
                    DropdownMenuItem(value: 'Yazılım', child: Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Text('Yazılım (Lisans vb.)', style: TextStyle(color: AppColors.textPrimary)))),
                    DropdownMenuItem(value: 'Diğer', child: Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Text('Diğer', style: TextStyle(color: AppColors.textPrimary)))),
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
          Obx(() => TextButton(
            onPressed: isSavingKategori.value ? null : () => _kategoriKaydet(yeniKategoriAdiController.text.trim()),
            child: isSavingKategori.value
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(color: AppColors.celikelGold, strokeWidth: 2),
                  )
                : const Text(
                    'Ekle',
                    style: TextStyle(fontFamily: 'Inter', color: AppColors.celikelGold, fontWeight: FontWeight.bold),
                  ),
          )),
        ],
      ),
    );
  }

  Future<void> _kategoriKaydet(String ad) async {
    if (ad.isEmpty) {
      Get.snackbar('Hata', 'Lütfen kategori adı girin.', backgroundColor: AppColors.error, colorText: Colors.white);
      return;
    }
    
    isSavingKategori.value = true;
    try {
      final success = await _depoKategoriController.kategoriEkle(ad, seciliYeniKategoriTuru.value);
      if (success) {
        await formVerileriniGetir();
        Map<String, dynamic>? foundKategori;
        for (var k in kategoriler) {
          if (k['kategori_adi'].toString().toLowerCase() == ad.toLowerCase()) {
            foundKategori = k;
            break;
          }
        }
        if (foundKategori != null) secilenKategori.value = foundKategori;
        
        Get.back();
        Get.snackbar('Başarılı', '"$ad" kategorisi başarıyla eklendi!', backgroundColor: AppColors.success, colorText: Colors.white);
      }
    } catch (e) {
      Get.snackbar('Hata', 'Kategori eklenirken hata: ${e.toString().replaceAll("Exception: ", "")}', backgroundColor: AppColors.error, colorText: Colors.white);
    } finally {
      isSavingKategori.value = false;
    }
  }

  void urunKaydet() async {
    if (formKey.currentState!.validate()) {
      if (secilenKategori.value == null || secilenDepo.value == null) {
        Get.snackbar('Hata', 'Lütfen kategori ve depo seçimlerini tamamlayın.', backgroundColor: AppColors.error, colorText: Colors.white);
        return;
      }

      isSubmitting.value = true;
      try {
        final authController = Get.find<AuthController>();
        final itId = authController.kullanici.value!['kullanici_id'];
        final adet = isSarfMalzeme ? (int.tryParse(adetController.text.trim()) ?? 1) : 1;

        final res = await _cihazController.cihazEkle(
          isSarfMalzeme: isSarfMalzeme,
          kategoriId: secilenKategori.value!['kategori_id'],
          depoId: secilenDepo.value!['depo_id'],
          markaModel: markaModelController.text.trim(),
          adet: adet,
          cihazKodu: cihazKoduController.text.trim(),
          durum: secilenDurum.value,
          itId: itId,
        );

        String msg = '';
        if (res['action'] == 'updated') {
          msg = '${markaModelController.text.trim()} için $adet adet mevcut stoğa eklendi! (Toplam: ${res['yeni_adet']})';
        } else if (res['action'] == 'inserted_sarf') {
          msg = '${markaModelController.text.trim()} → $adet adet stoğa eklendi!';
        } else {
          msg = '${res['cihaz_kodu']} kodlu demirbaş envantere eklendi!';
        }

        Get.back();
        Get.snackbar(
          'Başarılı', 
          msg, 
          backgroundColor: AppColors.success, 
          colorText: Colors.white,
          icon: const Icon(Icons.check_circle_outline, color: Colors.white),
        );
      } catch (e) {
        Get.snackbar('Hata', 'Kayıt oluşturulurken hata: $e', backgroundColor: AppColors.error, colorText: Colors.white);
      } finally {
        isSubmitting.value = false;
      }
    }
  }
}

class UrunEkleScreen extends StatelessWidget {
  const UrunEkleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(UrunEkleController());

    return Scaffold(
      backgroundColor: AppColors.bgDark,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Yeni Ürün / Stok Ekle',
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
          Obx(() => controller.isLoading.value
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
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: AppColors.bgCard,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: AppColors.celikelGold.withValues(alpha: 0.3)),
                              ),
                              child: const Row(
                                children: [
                                  Icon(Icons.inventory_2_outlined, color: AppColors.celikelGold),
                                  SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      'Envantere yeni bir demirbaş veya donanım eklemek için aşağıdaki bilgileri eksiksiz doldurun.',
                                      style: TextStyle(fontFamily: 'Inter', color: AppColors.textSecondary, fontSize: 13, height: 1.4),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 28),

                            if (controller.secilenKategori.value != null)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                decoration: BoxDecoration(
                                  color: controller.isSarfMalzeme ? AppColors.warning.withValues(alpha: 0.1) : AppColors.celikelGold.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: controller.isSarfMalzeme ? AppColors.warning.withValues(alpha: 0.4) : AppColors.celikelGold.withValues(alpha: 0.4)),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      controller.isSarfMalzeme ? Icons.layers_outlined : Icons.devices_rounded,
                                      color: controller.isSarfMalzeme ? AppColors.warning : AppColors.celikelGold,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 10),
                                    Text(
                                      controller.isSarfMalzeme
                                          ? 'Sarf Malzeme: Adet bazlı stok takibi yapılacak'
                                          : 'Demirbaş: Tekil barkod ile kayıt edilecek',
                                      style: TextStyle(fontFamily: 'Inter', color: controller.isSarfMalzeme ? AppColors.warning : AppColors.celikelGold, fontSize: 13, fontWeight: FontWeight.w500),
                                    ),
                                  ],
                                ),
                              ),
                            if (controller.secilenKategori.value != null) const SizedBox(height: 16),

                            if (!controller.isSarfMalzeme) ...[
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
                                  if (!controller.isSarfMalzeme && (value == null || value.trim().isEmpty || value.trim() == 'CLK-')) {
                                    return 'Lütfen geçerli bir cihaz kodu girin';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 24),
                            ],

                            const Text('Ürün Adı / Marka-Model', style: TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary, fontSize: 15, fontWeight: FontWeight.w600)),
                            const SizedBox(height: 12),
                            CustomTextField(
                              controller: controller.markaModelController,
                              label: controller.isSarfMalzeme ? 'Ürün Adı' : 'Marka / Model',
                              hint: controller.isSarfMalzeme ? 'Örn: Kalem, Defter A4' : 'Örn: Asus ROG Strix G16',
                              prefixIcon: controller.isSarfMalzeme ? Icons.inventory_outlined : Icons.devices_other_rounded,
                              textInputAction: TextInputAction.next,
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) return 'Lütfen ürün adını yazın';
                                return null;
                              },
                            ),
                            const SizedBox(height: 24),

                            if (controller.isSarfMalzeme) ...[
                              const Text('Eklenecek Adet', style: TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary, fontSize: 15, fontWeight: FontWeight.w600)),
                              const SizedBox(height: 12),
                              CustomTextField(
                                controller: controller.adetController,
                                label: 'Adet',
                                hint: 'Örn: 10',
                                prefixIcon: Icons.format_list_numbered_rounded,
                                keyboardType: TextInputType.number,
                                validator: (value) {
                                  final adet = int.tryParse(value ?? '');
                                  if (adet == null || adet <= 0) return 'Lütfen geçerli bir adet girin (en az 1)';
                                  return null;
                                },
                              ),
                              const SizedBox(height: 24),
                            ],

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
                                        child: Text(depo['depo_adi'], style: const TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary, fontSize: 14)),
                                      ),
                                    );
                                  }).toList(),
                                  onChanged: (value) => controller.secilenDepo.value = value,
                                ),
                              ),
                            ),
                            const SizedBox(height: 24),

                            if (!controller.isSarfMalzeme) ...[
                              const Text('Cihazın Durumu', style: TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary, fontSize: 15, fontWeight: FontWeight.w600)),
                              const SizedBox(height: 12),
                              _buildDropdownContainer(
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    value: controller.secilenDurum.value,
                                    isExpanded: true,
                                    dropdownColor: AppColors.bgCard,
                                    icon: const Padding(padding: EdgeInsets.only(right: 16), child: Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.textHint)),
                                    items: const [
                                      DropdownMenuItem(value: 'Normal', child: Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Text('Depoda (Kullanılabilir)', style: TextStyle(fontFamily: 'Inter', fontSize: 14)))),
                                      DropdownMenuItem(value: 'Arızalı', child: Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Text('Arızalı (Bakım Lazım)', style: TextStyle(fontFamily: 'Inter', fontSize: 14)))),
                                      DropdownMenuItem(value: 'Hurda', child: Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Text('Hurda (Kullanım Dışı)', style: TextStyle(fontFamily: 'Inter', fontSize: 14)))),
                                    ],
                                    onChanged: (value) {
                                      if (value != null) controller.secilenDurum.value = value;
                                    },
                                  ),
                                ),
                              ),
                              const SizedBox(height: 24),
                            ],
                            const SizedBox(height: 16),

                            SizedBox(
                              width: double.infinity,
                              height: 56,
                              child: ElevatedButton(
                                onPressed: controller.isSubmitting.value ? null : controller.urunKaydet,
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
                                        : Text(
                                            controller.isSarfMalzeme ? 'STOKA EKLE' : 'DEMİRBAŞ OLARAK EKLE',
                                            style: const TextStyle(fontFamily: 'Inter', fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.celikelDarkest, letterSpacing: 1.2),
                                          ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                )),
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
