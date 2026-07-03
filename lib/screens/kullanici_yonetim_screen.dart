import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:get/get.dart";
import "../controllers/kullanici_controller.dart";
import "../controllers/auth_controller.dart";
import "../theme/app_theme.dart";
import "../widgets/common_widgets.dart";

class KullaniciYonetimScreenController extends GetxController with GetSingleTickerProviderStateMixin {
  final KullaniciController dataController = Get.put(KullaniciController());
  
  late AnimationController animController;
  late Animation<double> fadeAnim;
  
  final isSelectionMode = false.obs;
  final selectedUsers = <Map<String, dynamic>>{}.obs;

  @override
  void onInit() {
    super.onInit();
    animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    fadeAnim = Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(parent: animController, curve: Curves.easeOut));
    animController.forward();
  }

  @override
  void onClose() {
    animController.dispose();
    super.onClose();
  }

  void toggleSelectionMode() {
    isSelectionMode.value = !isSelectionMode.value;
    if (!isSelectionMode.value) {
      selectedUsers.clear();
    }
  }

  void selectAll() {
    final currentUserId = Get.find<AuthController>().kullanici.value?["kullanici_id"];
    final listWithoutMe = dataController.kullanicilarListesi.where((u) => u["kullanici_id"] != currentUserId).toList();
    if (selectedUsers.length == listWithoutMe.length) {
      selectedUsers.clear();
    } else {
      selectedUsers.clear();
      selectedUsers.addAll(listWithoutMe);
    }
  }

  void toggleUserSelection(Map<String, dynamic> user) {
    if (selectedUsers.any((u) => u["kullanici_id"] == user["kullanici_id"])) {
      selectedUsers.removeWhere((u) => u["kullanici_id"] == user["kullanici_id"]);
    } else {
      selectedUsers.add(user);
    }
  }

  Future<void> onSilmeTiklandi(Map<String, dynamic> hedefKullanici) async {
    Get.dialog(
      const Center(child: CircularProgressIndicator(color: AppColors.celikelGold)),
      barrierDismissible: false,
    );

    final aktifZimmetler = await dataController.aktifZimmetleriSorgula(hedefKullanici["kullanici_id"]);
    
    if (Get.isDialogOpen ?? false) {
      Get.back(); // Loader kapat
    }

    final hasZimmet = aktifZimmetler.isNotEmpty;

    Get.dialog(
      _TekliSilOnayDialog(
        hedefKullanici: hedefKullanici,
        hasZimmet: hasZimmet,
        aktifZimmetler: aktifZimmetler,
        controller: this,
      ),
      barrierDismissible: false,
    );
  }

  Future<void> topluSilOnayi() async {
    if (selectedUsers.isEmpty) return;

    Get.dialog(
      const Center(child: CircularProgressIndicator(color: AppColors.celikelGold)),
      barrierDismissible: false,
    );

    final list = selectedUsers.toList();
    final results = await Future.wait(list.map((u) => dataController.aktifZimmetleriSorgula(u["kullanici_id"])));

    if (Get.isDialogOpen ?? false) {
      Get.back(); // Loader kapat
    }

    final List<Map<String, dynamic>> usersWithZimmets = [];
    final List<Map<String, dynamic>> eligibleUsers = [];

    for (int i = 0; i < list.length; i++) {
      final user = list[i];
      final zimmets = results[i];
      if (zimmets.isNotEmpty) {
        usersWithZimmets.add({"user": user, "zimmets": zimmets});
      } else {
        eligibleUsers.add(user);
      }
    }

    Get.dialog(
      _TopluSilOnayDialog(
        usersWithZimmets: usersWithZimmets,
        eligibleUsers: eligibleUsers,
        controller: this,
      ),
      barrierDismissible: false,
    );
  }

  void yeniKullaniciEklePanel() {
    Get.bottomSheet(
      YeniKullaniciFormPanel(
        roller: dataController.rollerListesi,
        mevcutKullanicilar: dataController.kullanicilarListesi,
        onKullaniciEklendi: () {
          Get.back();
          dataController.fetchKullanicilar();
        },
      ),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    );
  }

  void kullaniciDuzenlePanel(Map<String, dynamic> user) {
    Get.bottomSheet(
      KullaniciDuzenleFormPanel(
        user: user,
        roller: dataController.rollerListesi,
        onKullaniciGuncellendi: () {
          Get.back();
          dataController.fetchKullanicilar();
        },
      ),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    );
  }
}

class _TekliSilOnayDialog extends StatelessWidget {
  final Map<String, dynamic> hedefKullanici;
  final bool hasZimmet;
  final List<dynamic> aktifZimmetler;
  final KullaniciYonetimScreenController controller;

  const _TekliSilOnayDialog({
    required this.hedefKullanici,
    required this.hasZimmet,
    required this.aktifZimmetler,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    final isDeleting = false.obs;

    return Obx(() => AlertDialog(
      backgroundColor: AppColors.bgCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: hasZimmet ? AppColors.error.withValues(alpha: 0.4) : AppColors.celikelGold.withValues(alpha: 0.2),
          width: 1.5,
        ),
      ),
      title: Row(
        children: [
          Icon(hasZimmet ? Icons.warning_amber_rounded : Icons.person_remove_outlined, color: hasZimmet ? AppColors.error : AppColors.celikelGold),
          const SizedBox(width: 10),
          Expanded(child: Text(hasZimmet ? "Kullanıcı Silinemez!" : "Kullanıcıyı Sil", style: const TextStyle(fontFamily: "Inter", color: AppColors.textPrimary, fontWeight: FontWeight.w600, fontSize: 17))),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("${hedefKullanici["ad_soyad"]} (Sicil: ${hedefKullanici["sicil_no"]}) isimli kullanıcıyı sistemden silmek istediğinize emin misiniz?", style: const TextStyle(fontFamily: "Inter", color: AppColors.textSecondary, fontSize: 14)),
          if (hasZimmet) ...[
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: AppColors.error.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.error.withValues(alpha: 0.25))),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Kullanıcının Üzerindeki Aktif Cihazlar:", style: TextStyle(fontFamily: "Inter", color: AppColors.error, fontWeight: FontWeight.w700, fontSize: 12)),
                  const SizedBox(height: 8),
                  ...aktifZimmetler.map((z) {
                    final cihaz = z["tbl_cihaz"] ?? {};
                    final markaModel = cihaz["marka_model"] ?? "Bilinmeyen Cihaz";
                    final kod = cihaz["cihaz_kodu"] ?? "—";
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: [
                          const Icon(Icons.qr_code_2_rounded, color: AppColors.textSecondary, size: 14),
                          const SizedBox(width: 6),
                          Expanded(child: Text("$markaModel ($kod)", style: const TextStyle(fontFamily: "Inter", color: AppColors.textPrimary, fontSize: 12, fontWeight: FontWeight.w500))),
                        ],
                      ),
                    );
                  }),
                  const SizedBox(height: 8),
                  const Text("Lütfen kullanıcıyı silmeden önce bu cihazları 'İade / Arıza Al' ekranından depoya iade alın.", style: TextStyle(fontFamily: "Inter", color: AppColors.textSecondary, fontSize: 11, height: 1.4)),
                ],
              ),
            ),
          ] else ...[
            const SizedBox(height: 12),
            const Text("Bu işlem geri alınamaz.", style: TextStyle(fontFamily: "Inter", color: AppColors.textHint, fontSize: 12)),
          ],
        ],
      ),
      actions: isDeleting.value
          ? [const Padding(padding: EdgeInsets.all(12), child: Center(child: CircularProgressIndicator(color: AppColors.celikelGold)))]
          : [
              TextButton(onPressed: () => Get.back(), child: Text(hasZimmet ? "Kapat" : "İptal", style: const TextStyle(fontFamily: "Inter", color: AppColors.textSecondary))),
              if (!hasZimmet)
                TextButton(
                  onPressed: () async {
                    isDeleting.value = true;
                    try {
                      final res = await controller.dataController.kullaniciSil(hedefKullanici["kullanici_id"]);
                      if (Get.isDialogOpen ?? true) Get.back(); // Close the dialog
                      if (res) Get.snackbar("Başarılı", "Kullanıcı başarıyla silindi.", backgroundColor: AppColors.success, colorText: Colors.white);
                    } catch (e) {
                      isDeleting.value = false;
                      Get.snackbar("Hata", "Kullanıcı silinirken hata oluştu: $e", backgroundColor: AppColors.error, colorText: Colors.white);
                      if (Get.isDialogOpen ?? true) Get.back();
                    }
                  },
                  child: const Text("Sil", style: TextStyle(fontFamily: "Inter", color: AppColors.error, fontWeight: FontWeight.w600)),
                ),
            ],
    ));
  }
}

class _TopluSilOnayDialog extends StatelessWidget {
  final List<Map<String, dynamic>> usersWithZimmets;
  final List<Map<String, dynamic>> eligibleUsers;
  final KullaniciYonetimScreenController controller;

  const _TopluSilOnayDialog({
    required this.usersWithZimmets,
    required this.eligibleUsers,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    final hasZimmets = usersWithZimmets.isNotEmpty;
    final hasEligible = eligibleUsers.isNotEmpty;
    final isDeleting = false.obs;

    return Obx(() => AlertDialog(
      backgroundColor: AppColors.bgCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: hasZimmets ? AppColors.error.withValues(alpha: 0.4) : AppColors.celikelGold.withValues(alpha: 0.2),
          width: 1.5,
        ),
      ),
      title: Row(
        children: [
          Icon(hasZimmets ? Icons.warning_amber_rounded : Icons.person_remove_outlined, color: hasZimmets ? AppColors.error : AppColors.celikelGold),
          const SizedBox(width: 10),
          Expanded(child: Text(hasEligible ? "Seçilenleri Sil" : "Kullanıcılar Silinemez!", style: const TextStyle(fontFamily: "Inter", color: AppColors.textPrimary, fontWeight: FontWeight.w600, fontSize: 17))),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (hasZimmets) ...[
              Text("Aşağıdaki ${usersWithZimmets.length} kullanıcının üzerinde aktif zimmet bulunmaktadır. Bu kullanıcılar silinemez. Lütfen önce üzerlerindeki cihazları depoya iade alın:", style: const TextStyle(fontFamily: "Inter", color: AppColors.error, fontSize: 13, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.error.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.error.withValues(alpha: 0.2))),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: usersWithZimmets.map((item) {
                    final user = item["user"];
                    final List<dynamic> zimmets = item["zimmets"];
                    final cihazlarStr = zimmets.map((z) {
                      final cihaz = z["tbl_cihaz"] ?? {};
                      return "${cihaz["marka_model"] ?? "Cihaz"} (${cihaz["cihaz_kodu"] ?? "—"})";
                    }).join(", ");
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text("• ${user["ad_soyad"]} (${user["sicil_no"]}):\n  [Zimmetler: $cihazlarStr]", style: const TextStyle(fontFamily: "Inter", color: AppColors.textPrimary, fontSize: 12)),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 16),
            ],
            if (hasEligible) ...[
              Text("Geriye kalan ${eligibleUsers.length} adet uygun kullanıcıyı sistemden silmek istediğinize emin misiniz?", style: const TextStyle(fontFamily: "Inter", color: AppColors.textPrimary, fontSize: 14)),
              const SizedBox(height: 8),
              Text(eligibleUsers.map((u) => u["ad_soyad"]).join(", "), style: const TextStyle(fontFamily: "Inter", color: AppColors.textHint, fontSize: 12, fontStyle: FontStyle.italic)),
              const SizedBox(height: 12),
              const Text("Bu işlem geri alınamaz.", style: TextStyle(fontFamily: "Inter", color: AppColors.textHint, fontSize: 12)),
            ] else ...[
              const Text("Seçilen tüm kullanıcıların üzerinde aktif cihaz bulunduğu için silinebilecek uygun kullanıcı kalmamıştır.", style: TextStyle(fontFamily: "Inter", color: AppColors.textSecondary, fontSize: 13)),
            ],
          ],
        ),
      ),
      actions: isDeleting.value
          ? [const Padding(padding: EdgeInsets.all(12), child: Center(child: CircularProgressIndicator(color: AppColors.celikelGold)))]
          : [
              TextButton(onPressed: () => Get.back(), child: Text(hasEligible ? "İptal" : "Kapat", style: const TextStyle(fontFamily: "Inter", color: AppColors.textSecondary))),
              if (hasEligible)
                TextButton(
                  onPressed: () async {
                    isDeleting.value = true;
                    try {
                      final usersToDel = eligibleUsers.map<int>((e) => e["kullanici_id"] as int).toList();
                      final success = await controller.dataController.topluKullaniciSil(usersToDel);
                      
                      if (Get.isDialogOpen ?? false) Get.back();
                      
                      if (success) {
                        final deletedCount = usersToDel.length;
                        controller.isSelectionMode.value = false;
                        controller.selectedUsers.clear();
                        Get.snackbar("Başarılı", "$deletedCount kullanıcı başarıyla silindi.", backgroundColor: AppColors.success, colorText: Colors.white);
                      }
                    } catch (e) {
                      isDeleting.value = false;
                      Get.snackbar("Hata", "Toplu silme işleminde hata: $e", backgroundColor: AppColors.error, colorText: Colors.white);
                    }
                  },
                  child: const Text("Sil", style: TextStyle(fontFamily: "Inter", color: AppColors.error, fontWeight: FontWeight.w600)),
                ),
            ],
    ));
  }
}

class YeniKullaniciController extends GetxController {
  final List<Map<String, dynamic>> roller;
  final List<Map<String, dynamic>> mevcutKullanicilar;
  final VoidCallback onKullaniciEklendi;

  YeniKullaniciController({required this.roller, required this.mevcutKullanicilar, required this.onKullaniciEklendi});

  final formKey = GlobalKey<FormState>();
  final adSoyadController = TextEditingController();
  final sicilController = TextEditingController();
  final sifreController = TextEditingController();

  final secilenRol = Rxn<Map<String, dynamic>>();
  final isSubmitting = false.obs;

  @override
  void onInit() {
    super.onInit();
    if (roller.isNotEmpty) {
      secilenRol.value = roller.firstWhere((rol) => rol["rol_id"] == 2, orElse: () => roller.first);
    }
  }

  @override
  void onClose() {
    adSoyadController.dispose();
    sicilController.dispose();
    sifreController.dispose();
    super.onClose();
  }

  void kaydet() async {
    if (formKey.currentState!.validate()) {
      if (secilenRol.value == null) {
        Get.snackbar("Hata", "Lütfen bir rol seçin.", backgroundColor: AppColors.error, colorText: Colors.white);
        return;
      }

      final sicil = sicilController.text.trim();
      final sicilVarMi = mevcutKullanicilar.any((u) => u["sicil_no"].toString().trim().toLowerCase() == sicil.toLowerCase());

      if (sicilVarMi) {
        Get.snackbar("Hata", "Bu sicil numarasına sahip bir kullanıcı zaten kayıtlı.", backgroundColor: AppColors.error, colorText: Colors.white);
        return;
      }

      isSubmitting.value = true;
      final adSoyad = adSoyadController.text.trim();
      final sifre = sifreController.text.trim();

      final success = await Get.find<KullaniciController>().kullaniciEkle(adSoyad, sicil, sifre, secilenRol.value!["rol_id"]);
      isSubmitting.value = false;
      
      if (success) onKullaniciEklendi();
    }
  }
}

class YeniKullaniciFormPanel extends StatelessWidget {
  final List<Map<String, dynamic>> roller;
  final List<Map<String, dynamic>> mevcutKullanicilar;
  final VoidCallback onKullaniciEklendi;

  const YeniKullaniciFormPanel({super.key, required this.roller, required this.mevcutKullanicilar, required this.onKullaniciEklendi});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(YeniKullaniciController(roller: roller, mevcutKullanicilar: mevcutKullanicilar, onKullaniciEklendi: onKullaniciEklendi));
    final bottomPadding = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.bgDark,
        borderRadius: BorderRadius.only(topLeft: Radius.circular(24), topRight: Radius.circular(24)),
        boxShadow: [BoxShadow(color: Colors.black54, blurRadius: 20, offset: Offset(0, -5))],
      ),
      padding: EdgeInsets.fromLTRB(24, 20, 24, 24 + bottomPadding),
      child: Form(
        key: controller.formKey,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(child: Container(width: 48, height: 4, decoration: BoxDecoration(color: AppColors.textHint.withValues(alpha: 0.3), borderRadius: BorderRadius.circular(2)))),
              const SizedBox(height: 20),
              const Text("Yeni Kullanıcı Hesabı Ekle", style: TextStyle(fontFamily: "Inter", color: AppColors.textPrimary, fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 24),
              CustomTextField(
                controller: controller.adSoyadController,
                label: "Ad Soyad",
                hint: "Örn: Ahmet Yılmaz",
                prefixIcon: Icons.person_outline_rounded,
                textInputAction: TextInputAction.next,
                validator: (value) => (value == null || value.trim().isEmpty) ? "Lütfen ad soyad bilgisini girin" : null,
              ),
              const SizedBox(height: 20),
              CustomTextField(
                controller: controller.sicilController,
                label: "Sicil Numarası",
                hint: "Örn: 10423",
                prefixIcon: Icons.badge_outlined,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                textInputAction: TextInputAction.next,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) return "Lütfen sicil numarasını girin";
                  if (value.trim().length < 4) return "Sicil numarası en az 4 haneli olmalıdır";
                  return null;
                },
              ),
              const SizedBox(height: 20),
              CustomTextField(
                controller: controller.sifreController,
                label: "Şifre",
                hint: "Hesap giriş şifresi",
                prefixIcon: Icons.lock_outline_rounded,
                isPassword: true,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => controller.kaydet(),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) return "Lütfen şifre girin";
                  if (value.trim().length < 4) return "Şifre en az 4 karakter olmalıdır";
                  return null;
                },
              ),
              const SizedBox(height: 20),
              const Text("Hesap Rolü Yetkilendirmesi", style: TextStyle(fontFamily: "Inter", color: AppColors.textSecondary, fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 1.0)),
              const SizedBox(height: 8),
              Container(
                height: 56,
                decoration: BoxDecoration(color: AppColors.bgInput, borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFF1E4A5E), width: 1)),
                alignment: Alignment.center,
                child: Obx(() => DropdownButtonHideUnderline(
                  child: DropdownButton<Map<String, dynamic>>(
                    value: controller.secilenRol.value,
                    isExpanded: true,
                    dropdownColor: AppColors.bgCard,
                    icon: const Padding(padding: EdgeInsets.only(right: 16), child: Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.textHint)),
                    items: controller.roller.map((rol) {
                      return DropdownMenuItem<Map<String, dynamic>>(value: rol, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Text(rol["rol_adi"], style: const TextStyle(fontFamily: "Inter", color: AppColors.textPrimary, fontSize: 14))));
                    }).toList(),
                    onChanged: (value) => controller.secilenRol.value = value,
                  ),
                )),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: Obx(() => ElevatedButton(
                  onPressed: controller.isSubmitting.value ? null : controller.kaydet,
                  style: ElevatedButton.styleFrom(padding: EdgeInsets.zero, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  child: Ink(
                    decoration: BoxDecoration(gradient: AppColors.buttonGradient, borderRadius: BorderRadius.circular(12)),
                    child: Container(
                      alignment: Alignment.center,
                      child: controller.isSubmitting.value
                          ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: AppColors.celikelDarkest, strokeWidth: 3))
                          : const Text("KULLANICIYI KAYDET", style: TextStyle(fontFamily: "Inter", fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.celikelDarkest, letterSpacing: 1.2)),
                    ),
                  ),
                )),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class KullaniciDuzenleController extends GetxController {
  final Map<String, dynamic> user;
  final List<Map<String, dynamic>> roller;
  final VoidCallback onKullaniciGuncellendi;

  KullaniciDuzenleController({required this.user, required this.roller, required this.onKullaniciGuncellendi});

  final formKey = GlobalKey<FormState>();
  late final TextEditingController adSoyadController;
  late final TextEditingController sicilController;
  final sifreController = TextEditingController();

  final secilenRol = Rxn<Map<String, dynamic>>();
  final isSubmitting = false.obs;
  late final bool isMe;

  @override
  void onInit() {
    super.onInit();
    adSoyadController = TextEditingController(text: user["ad_soyad"]);
    sicilController = TextEditingController(text: user["sicil_no"]?.toString());

    isMe = user["kullanici_id"] == Get.find<AuthController>().kullanici.value?["kullanici_id"];

    if (roller.isNotEmpty) {
      secilenRol.value = roller.firstWhere((rol) => rol["rol_id"] == user["rol_id"], orElse: () => roller.first);
    }
  }

  @override
  void onClose() {
    adSoyadController.dispose();
    sicilController.dispose();
    sifreController.dispose();
    super.onClose();
  }

  void kaydet() async {
    if (formKey.currentState!.validate()) {
      if (secilenRol.value == null) {
        Get.snackbar("Hata", "Lütfen bir rol seçin.", backgroundColor: AppColors.error, colorText: Colors.white);
        return;
      }

      isSubmitting.value = true;

      final adSoyad = adSoyadController.text.trim();
      final sicil = sicilController.text.trim();
      final sifre = sifreController.text.trim();

      final success = await Get.find<KullaniciController>().kullaniciGuncelle(
        user["kullanici_id"], adSoyad, sicil, sifre.isNotEmpty ? sifre : null, secilenRol.value!["rol_id"],
      );

      isSubmitting.value = false;
      if (success) onKullaniciGuncellendi();
    }
  }
}

class KullaniciDuzenleFormPanel extends StatelessWidget {
  final Map<String, dynamic> user;
  final List<Map<String, dynamic>> roller;
  final VoidCallback onKullaniciGuncellendi;

  const KullaniciDuzenleFormPanel({super.key, required this.user, required this.roller, required this.onKullaniciGuncellendi});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(KullaniciDuzenleController(user: user, roller: roller, onKullaniciGuncellendi: onKullaniciGuncellendi));
    final bottomPadding = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.bgDark,
        borderRadius: BorderRadius.only(topLeft: Radius.circular(24), topRight: Radius.circular(24)),
        boxShadow: [BoxShadow(color: Colors.black54, blurRadius: 20, offset: Offset(0, -5))],
      ),
      padding: EdgeInsets.fromLTRB(24, 20, 24, 24 + bottomPadding),
      child: Form(
        key: controller.formKey,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(child: Container(width: 48, height: 4, decoration: BoxDecoration(color: AppColors.textHint.withValues(alpha: 0.3), borderRadius: BorderRadius.circular(2)))),
              const SizedBox(height: 20),
              const Text("Kullanıcı Hesabını Düzenle", style: TextStyle(fontFamily: "Inter", color: AppColors.textPrimary, fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 24),
              CustomTextField(
                controller: controller.adSoyadController,
                label: "Ad Soyad",
                hint: "Örn: Ahmet Yılmaz",
                prefixIcon: Icons.person_outline_rounded,
                textInputAction: TextInputAction.next,
                validator: (value) => (value == null || value.trim().isEmpty) ? "Lütfen ad soyad bilgisini girin" : null,
              ),
              const SizedBox(height: 20),
              CustomTextField(
                controller: controller.sicilController,
                label: "Sicil Numarası",
                hint: "Örn: 10423",
                prefixIcon: Icons.badge_outlined,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                textInputAction: TextInputAction.next,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) return "Lütfen sicil numarasını girin";
                  if (value.trim().length < 4) return "Sicil numarası en az 4 haneli olmalıdır";
                  return null;
                },
              ),
              const SizedBox(height: 20),
              CustomTextField(
                controller: controller.sifreController,
                label: "Yeni Şifre (İsteğe Bağlı)",
                hint: "Boş bırakılırsa şifre değişmez",
                prefixIcon: Icons.lock_outline_rounded,
                isPassword: true,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => controller.kaydet(),
                validator: (value) => (value != null && value.isNotEmpty && value.trim().length < 4) ? "Şifre en az 4 karakter olmalıdır" : null,
              ),
              const SizedBox(height: 20),
              if (controller.isMe) ...[
                const Text("Kendi rolünüzü (IT Yetkilisi) değiştiremezsiniz.", style: TextStyle(fontFamily: "Inter", color: AppColors.textHint, fontSize: 12, fontStyle: FontStyle.italic)),
              ] else ...[
                const Text("Hesap Rolü Yetkilendirmesi", style: TextStyle(fontFamily: "Inter", color: AppColors.textSecondary, fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 1.0)),
                const SizedBox(height: 8),
                Container(
                  height: 56,
                  decoration: BoxDecoration(color: AppColors.bgInput, borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFF1E4A5E), width: 1)),
                  alignment: Alignment.center,
                  child: Obx(() => DropdownButtonHideUnderline(
                    child: DropdownButton<Map<String, dynamic>>(
                      value: controller.secilenRol.value,
                      isExpanded: true,
                      dropdownColor: AppColors.bgCard,
                      icon: const Padding(padding: EdgeInsets.only(right: 16), child: Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.textHint)),
                      items: controller.roller.map((rol) {
                        return DropdownMenuItem<Map<String, dynamic>>(value: rol, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Text(rol["rol_adi"], style: const TextStyle(fontFamily: "Inter", color: AppColors.textPrimary, fontSize: 14))));
                      }).toList(),
                      onChanged: (value) => controller.secilenRol.value = value,
                    ),
                  )),
                ),
              ],
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: Obx(() => ElevatedButton(
                  onPressed: controller.isSubmitting.value ? null : controller.kaydet,
                  style: ElevatedButton.styleFrom(padding: EdgeInsets.zero, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  child: Ink(
                    decoration: BoxDecoration(gradient: AppColors.buttonGradient, borderRadius: BorderRadius.circular(12)),
                    child: Container(
                      alignment: Alignment.center,
                      child: controller.isSubmitting.value
                          ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: AppColors.celikelDarkest, strokeWidth: 3))
                          : const Text("KULLANICIYI GÜNCELLE", style: TextStyle(fontFamily: "Inter", fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.celikelDarkest, letterSpacing: 1.2)),
                    ),
                  ),
                )),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class KullaniciYonetimScreen extends StatelessWidget {
  const KullaniciYonetimScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(KullaniciYonetimScreenController());

    return Scaffold(
      backgroundColor: AppColors.bgDark,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: Obx(() => Text(
          controller.isSelectionMode.value ? "${controller.selectedUsers.length} Seçildi" : "Kullanıcı Yönetimi",
          style: const TextStyle(fontFamily: "Inter", color: AppColors.textPrimary, fontSize: 18, fontWeight: FontWeight.w600),
        )),
        leading: Obx(() => controller.isSelectionMode.value
            ? IconButton(icon: const Icon(Icons.close_rounded, color: AppColors.error, size: 24), onPressed: controller.toggleSelectionMode)
            : IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.celikelGold, size: 20), onPressed: () => Get.back())),
        actions: [
          Obx(() => controller.isSelectionMode.value
              ? IconButton(tooltip: "Seçimleri Yönet", icon: const Icon(Icons.select_all_rounded, color: AppColors.celikelGold), onPressed: controller.selectAll)
              : IconButton(tooltip: "Çoklu Seçim", icon: const Icon(Icons.playlist_add_check_rounded, color: AppColors.celikelGold), onPressed: controller.toggleSelectionMode)),
          Obx(() => controller.isSelectionMode.value
              ? IconButton(tooltip: "Seçilenleri Sil", icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error), onPressed: controller.selectedUsers.isEmpty ? null : controller.topluSilOnayi)
              : Row(
                  children: [
                    IconButton(tooltip: "Excel Olarak İndir", icon: const Icon(Icons.file_download_rounded, color: Colors.blueAccent), onPressed: controller.dataController.kullanicilariExcelIndir),
                    IconButton(tooltip: "Excel'den Toplu Ekle", icon: const Icon(Icons.upload_file_rounded, color: AppColors.celikelGold), onPressed: controller.dataController.topluKullaniciEkleExcel),
                    IconButton(icon: const Icon(Icons.refresh_rounded, color: AppColors.celikelGold), onPressed: controller.dataController.fetchKullanicilar),
                  ],
                )),
        ],
      ),
      body: Stack(
        children: [
          const Positioned.fill(child: AnimatedParticleBackground()),
          Obx(() {
            if (controller.dataController.isLoading.value) return const Center(child: CircularProgressIndicator(color: AppColors.celikelGold));
            if (controller.dataController.kullanicilarListesi.isEmpty) return const Center(child: Text("Kayıtlı kullanıcı bulunamadı.", style: TextStyle(fontFamily: "Inter", color: AppColors.textSecondary)));

            return SafeArea(
              child: FadeTransition(
                opacity: controller.fadeAnim,
                child: ListView.builder(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 90),
                  itemCount: controller.dataController.kullanicilarListesi.length,
                  itemBuilder: (context, index) {
                    final user = controller.dataController.kullanicilarListesi[index];
                    final currentUserId = Get.find<AuthController>().kullanici.value?["kullanici_id"];
                    final isMe = user["kullanici_id"] == currentUserId;
                    final rolAdi = user["tbl_rol"] != null ? user["tbl_rol"]["rol_adi"] : (user["rol_id"] == 1 ? "IT Yetkilisi" : "Normal Personel");

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.bgCard,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: isMe ? AppColors.celikelGold.withValues(alpha: 0.35) : AppColors.celikelGold.withValues(alpha: 0.1), width: 1),
                        ),
                        child: Obx(() {
                          final isSelected = controller.selectedUsers.any((u) => u["kullanici_id"] == user["kullanici_id"]);
                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            onTap: () {
                              if (controller.isSelectionMode.value) {
                                if (isMe) return;
                                controller.toggleUserSelection(user);
                              }
                            },
                            onLongPress: () {
                              if (!controller.isSelectionMode.value && !isMe) {
                                controller.isSelectionMode.value = true;
                                controller.selectedUsers.add(user);
                              }
                            },
                            leading: controller.isSelectionMode.value
                                ? Checkbox(
                                    activeColor: AppColors.celikelGold, checkColor: AppColors.celikelDarkest,
                                    side: const BorderSide(color: AppColors.textHint),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                                    value: isSelected,
                                    onChanged: isMe ? null : (bool? val) { controller.toggleUserSelection(user); },
                                  )
                                : CircleAvatar(backgroundColor: isMe ? AppColors.celikelGold.withValues(alpha: 0.2) : AppColors.celikelDark, child: Icon(user["rol_id"] == 1 ? Icons.admin_panel_settings_outlined : Icons.person_outline_rounded, color: isMe ? AppColors.celikelGold : AppColors.textPrimary)),
                            title: Row(
                              children: [
                                Expanded(child: Text(user["ad_soyad"], style: const TextStyle(fontFamily: "Inter", color: AppColors.textPrimary, fontSize: 15, fontWeight: FontWeight.w600))),
                                if (isMe) Container(margin: const EdgeInsets.only(left: 8), padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2), decoration: BoxDecoration(color: AppColors.celikelGold.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(6), border: Border.all(color: AppColors.celikelGold.withValues(alpha: 0.3))), child: const Text("SİZ", style: TextStyle(fontFamily: "Inter", color: AppColors.celikelGold, fontSize: 9, fontWeight: FontWeight.bold))),
                              ],
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 4),
                                Text("Sicil No: ${user["sicil_no"]}", style: const TextStyle(fontFamily: "Inter", color: AppColors.textSecondary, fontSize: 12)),
                                const SizedBox(height: 2),
                                Text("Rol: $rolAdi", style: TextStyle(fontFamily: "Inter", color: user["rol_id"] == 1 ? AppColors.celikelGoldLight : AppColors.textHint, fontSize: 12, fontWeight: FontWeight.w500)),
                              ],
                            ),
                            trailing: controller.isSelectionMode.value
                                ? null
                                : Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(icon: const Icon(Icons.edit_outlined, color: AppColors.celikelGold), onPressed: () => controller.kullaniciDuzenlePanel(user), tooltip: "Kullanıcıyı Düzenle"),
                                      if (!isMe) IconButton(icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error), onPressed: () => controller.onSilmeTiklandi(user), tooltip: "Kullanıcıyı Sil"),
                                    ],
                                  ),
                          );
                        }),
                      ),
                    );
                  },
                ),
              ),
            );
          }),
        ],
      ),
      floatingActionButton: Obx(() => controller.isSelectionMode.value
          ? const SizedBox.shrink()
          : FloatingActionButton(
              backgroundColor: AppColors.celikelGold, foregroundColor: AppColors.celikelDarkest,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              elevation: 6,
              onPressed: controller.yeniKullaniciEklePanel,
              child: const Icon(Icons.add_rounded, size: 28),
            )),
    );
  }
}
