import "package:flutter/material.dart";
import "package:get/get.dart";
import "../controllers/depo_kategori_controller.dart";
import "../theme/app_theme.dart";
import "../widgets/common_widgets.dart";

class DepoKategoriYonetimScreenController extends GetxController with GetSingleTickerProviderStateMixin {
  late TabController tabController;
  final DepoKategoriController dataController = Get.find<DepoKategoriController>();

  @override
  void onInit() {
    super.onInit();
    tabController = TabController(length: 2, vsync: this);
  }

  @override
  void onClose() {
    tabController.dispose();
    super.onClose();
  }

  void yeniDepoEkleDialog() {
    final nameController = TextEditingController();
    final isSaving = false.obs;

    Get.dialog(
      Obx(() => AlertDialog(
        backgroundColor: AppColors.bgCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: AppColors.celikelGold.withValues(alpha: 0.2)),
        ),
        title: const Text(
          "Yeni Depo Ekle",
          style: TextStyle(fontFamily: "Inter", color: AppColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 17),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Eklemek istediginiz deponun adini girin:",
              style: TextStyle(fontFamily: "Inter", color: AppColors.textSecondary, fontSize: 13, height: 1.4),
            ),
            const SizedBox(height: 16),
            CustomTextField(
              controller: nameController,
              label: "Depo Adi",
              hint: "Orn: Santiye Deposu, Merkez 3. Kat",
              prefixIcon: Icons.warehouse_outlined,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: isSaving.value ? null : () => Get.back(),
            child: const Text("Iptal", style: TextStyle(fontFamily: "Inter", color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            onPressed: isSaving.value
                ? null
                : () async {
                    final name = nameController.text.trim();
                    if (name.isEmpty) {
                      Get.snackbar("Hata", "Lutfen gecerli bir depo adi girin.");
                      return;
                    }

                    isSaving.value = true;
                    final success = await dataController.depoEkle(name);
                    isSaving.value = false;
                    if (success) {
                      Get.back();
                    }
                  },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.celikelGold,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: isSaving.value
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: AppColors.celikelDarkest, strokeWidth: 2))
                : const Text("Ekle", style: TextStyle(fontFamily: "Inter", color: AppColors.celikelDarkest, fontWeight: FontWeight.bold)),
          ),
        ],
      )),
    );
  }

  void yeniKategoriEkleDialog() {
    final nameController = TextEditingController();
    final selectedType = "Donanım".obs;
    final isSaving = false.obs;

    Get.dialog(
      Obx(() => AlertDialog(
        backgroundColor: AppColors.bgCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: AppColors.celikelGold.withValues(alpha: 0.2)),
        ),
        title: const Text(
          "Yeni Kategori Ekle",
          style: TextStyle(fontFamily: "Inter", color: AppColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 17),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Eklemek istediginiz kategori adini ve turunu secin:",
              style: TextStyle(fontFamily: "Inter", color: AppColors.textSecondary, fontSize: 13, height: 1.4),
            ),
            const SizedBox(height: 16),
            CustomTextField(
              controller: nameController,
              label: "Kategori Adi",
              hint: "Orn: Tablet, Yazici, Network",
              prefixIcon: Icons.category_outlined,
            ),
            const SizedBox(height: 20),
            const Text(
              "Kategori Turu",
              style: TextStyle(fontFamily: "Inter", color: AppColors.textSecondary, fontSize: 12, fontWeight: FontWeight.w600),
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
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: selectedType.value,
                  dropdownColor: AppColors.bgCard,
                  isExpanded: true,
                  icon: const Padding(
                    padding: EdgeInsets.only(right: 16),
                    child: Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.textHint),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: "Donanım",
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16),
                        child: Text("Donanim (PC, Mobil, Cevre vb.)", style: TextStyle(fontFamily: "Inter", color: AppColors.textPrimary, fontSize: 14)),
                      ),
                    ),
                    DropdownMenuItem(
                      value: "Sarf Malzeme",
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16),
                        child: Text("Sarf Malzeme (Ofis, Kagit vb.)", style: TextStyle(fontFamily: "Inter", color: AppColors.textPrimary, fontSize: 14)),
                      ),
                    ),
                    DropdownMenuItem(
                      value: "Yazılım",
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16),
                        child: Text("Yazilim (Lisans, OS, SaaS vb.)", style: TextStyle(fontFamily: "Inter", color: AppColors.textPrimary, fontSize: 14)),
                      ),
                    ),
                    DropdownMenuItem(
                      value: "Diğer",
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16),
                        child: Text("Diger Malzemeler", style: TextStyle(fontFamily: "Inter", color: AppColors.textPrimary, fontSize: 14)),
                      ),
                    ),
                  ],
                  onChanged: (val) {
                    if (val != null) {
                      selectedType.value = val;
                    }
                  },
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: isSaving.value ? null : () => Get.back(),
            child: const Text("Iptal", style: TextStyle(fontFamily: "Inter", color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            onPressed: isSaving.value
                ? null
                : () async {
                    final name = nameController.text.trim();
                    if (name.isEmpty) {
                      Get.snackbar("Hata", "Lutfen gecerli bir kategori adi girin.");
                      return;
                    }

                    isSaving.value = true;
                    final success = await dataController.kategoriEkle(name, selectedType.value);
                    isSaving.value = false;
                    if (success) {
                      Get.back();
                    }
                  },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.celikelGold,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: isSaving.value
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: AppColors.celikelDarkest, strokeWidth: 2))
                : const Text("Ekle", style: TextStyle(fontFamily: "Inter", color: AppColors.celikelDarkest, fontWeight: FontWeight.bold)),
          ),
        ],
      )),
    );
  }

  void depoSilmeKontrol(Map<String, dynamic> depo) async {
    final int depoId = depo["depo_id"];
    final int cihazSayisi = dataController.depoCihazSayilari[depoId] ?? 0;

    if (cihazSayisi > 0) {
      Get.dialog(
        AlertDialog(
          backgroundColor: AppColors.bgCard,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: AppColors.error.withValues(alpha: 0.3))),
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: AppColors.error),
              SizedBox(width: 10),
              Text("Depo Silinemez!", style: TextStyle(fontFamily: "Inter", color: AppColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 17)),
            ],
          ),
          content: Text(
            "\"${depo["depo_adi"]}\" deposu silinemez. Bu depoda aktif olarak kayitli $cihazSayisi adet cihaz bulunmaktadir. Lutfen depoyu silmeden once bu cihazlarin konumlarini/depolarini guncelleyin.",
            style: const TextStyle(fontFamily: "Inter", color: AppColors.textSecondary, fontSize: 13, height: 1.4),
          ),
          actions: [
            TextButton(
              onPressed: () => Get.back(),
              child: const Text("Tamam", style: TextStyle(fontFamily: "Inter", color: AppColors.celikelGold, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );
      return;
    }

    Get.dialog(
      AlertDialog(
        backgroundColor: AppColors.bgCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: AppColors.celikelGold.withValues(alpha: 0.2))),
        title: const Text("Depoyu Sil", style: TextStyle(fontFamily: "Inter", color: AppColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 17)),
        content: Text("\"${depo["depo_adi"]}\" deposunu kalici olarak silmek istediginize emin misiniz?", style: const TextStyle(fontFamily: "Inter", color: AppColors.textSecondary, fontSize: 13)),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text("Iptal", style: TextStyle(fontFamily: "Inter", color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () async {
              Get.back();
              loaderGoster();
              final success = await dataController.depoSil(depoId);
              Get.back(); // Loader kapat
              if (success) {
                Get.snackbar("Basarili", "Depo silindi");
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text("Sil", style: TextStyle(fontFamily: "Inter", color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void kategoriSilmeKontrol(Map<String, dynamic> kat) async {
    final int katId = kat["kategori_id"];
    final int cihazSayisi = dataController.kategoriCihazSayilari[katId] ?? 0;

    if (cihazSayisi > 0) {
      Get.dialog(
        AlertDialog(
          backgroundColor: AppColors.bgCard,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: AppColors.error.withValues(alpha: 0.3))),
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: AppColors.error),
              SizedBox(width: 10),
              Text("Kategori Silinemez!", style: TextStyle(fontFamily: "Inter", color: AppColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 17)),
            ],
          ),
          content: Text(
            "\"${kat["kategori_adi"]}\" kategorisi silinemez. Bu kategoriye ait $cihazSayisi adet cihaz bulunmaktadir. Lutfen kategoriyi silmeden once bu cihazlarin kategorilerini guncelleyin.",
            style: const TextStyle(fontFamily: "Inter", color: AppColors.textSecondary, fontSize: 13, height: 1.4),
          ),
          actions: [
            TextButton(
              onPressed: () => Get.back(),
              child: const Text("Tamam", style: TextStyle(fontFamily: "Inter", color: AppColors.celikelGold, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );
      return;
    }

    Get.dialog(
      AlertDialog(
        backgroundColor: AppColors.bgCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: AppColors.celikelGold.withValues(alpha: 0.2))),
        title: const Text("Kategoriyi Sil", style: TextStyle(fontFamily: "Inter", color: AppColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 17)),
        content: Text("\"${kat["kategori_adi"]}\" kategorisini kalici olarak silmek istediginize emin misiniz?", style: const TextStyle(fontFamily: "Inter", color: AppColors.textSecondary, fontSize: 13)),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text("Iptal", style: TextStyle(fontFamily: "Inter", color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () async {
              Get.back();
              loaderGoster();
              final success = await dataController.kategoriSil(katId);
              Get.back(); // Loader kapat
              if (success) {
                Get.snackbar("Basarili", "Kategori silindi");
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text("Sil", style: TextStyle(fontFamily: "Inter", color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void loaderGoster() {
    Get.dialog(
      const Center(child: CircularProgressIndicator(color: AppColors.celikelGold)),
      barrierDismissible: false,
    );
  }
}

class DepoKategoriYonetimScreen extends StatelessWidget {
  const DepoKategoriYonetimScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(DepoKategoriYonetimScreenController());

    return Scaffold(
      backgroundColor: AppColors.bgDark,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          "Depo & Kategori Yonetimi",
          style: TextStyle(fontFamily: "Inter", color: AppColors.textPrimary, fontSize: 18, fontWeight: FontWeight.w600),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.celikelGold, size: 20),
          onPressed: () => Get.back(),
        ),
        bottom: TabBar(
          controller: controller.tabController,
          indicatorColor: AppColors.celikelGold,
          labelColor: AppColors.celikelGold,
          unselectedLabelColor: AppColors.textSecondary,
          labelStyle: const TextStyle(fontFamily: "Inter", fontWeight: FontWeight.bold, fontSize: 13),
          tabs: const [
            Tab(text: "DEPOLAR", icon: Icon(Icons.warehouse_rounded, size: 20)),
            Tab(text: "KATEGORILER", icon: Icon(Icons.category_rounded, size: 20)),
          ],
        ),
      ),
      body: Stack(
        children: [
          const Positioned.fill(child: AnimatedParticleBackground()),
          Obx(() {
            if (controller.dataController.isLoading.value) {
              return const Center(child: CircularProgressIndicator(color: AppColors.celikelGold));
            }
            return TabBarView(
              controller: controller.tabController,
              children: [
                _buildDepolarTab(controller),
                _buildKategorilerTab(controller),
              ],
            );
          }),
        ],
      ),
    );
  }

  Widget _buildDepolarTab(DepoKategoriYonetimScreenController controller) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "Kayitli Depo Listesi",
                style: TextStyle(fontFamily: "Inter", color: AppColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 15),
              ),
              ElevatedButton.icon(
                onPressed: controller.yeniDepoEkleDialog,
                icon: const Icon(Icons.add_rounded, color: AppColors.celikelDarkest, size: 18),
                label: const Text("Depo Ekle", style: TextStyle(fontFamily: "Inter", color: AppColors.celikelDarkest, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.celikelGold,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Obx(() => ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                physics: const BouncingScrollPhysics(),
                itemCount: controller.dataController.depolar.length,
                itemBuilder: (context, index) {
                  final depo = controller.dataController.depolar[index];
                  final int depoId = depo["depo_id"];
                  final int count = controller.dataController.depoCihazSayilari[depoId] ?? 0;
                  final isDefault = depo["depo_adi"] == "Normal" || depo["depo_adi"] == "Ariza Deposu" || depo["depo_adi"] == "Arıza Deposu";

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: AppColors.bgCard,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.celikelGold.withValues(alpha: 0.1)),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      leading: const CircleAvatar(
                        backgroundColor: Color(0xFF1E3A4A),
                        child: Icon(Icons.warehouse_rounded, color: AppColors.celikelGold, size: 20),
                      ),
                      title: Text(
                        depo["depo_adi"] == "Normal" ? "Depoda (Merkez Depo)" : depo["depo_adi"],
                        style: const TextStyle(fontFamily: "Inter", color: AppColors.textPrimary, fontWeight: FontWeight.w600, fontSize: 14),
                      ),
                      subtitle: Text(
                        "$count cihaz konumlandirildi",
                        style: const TextStyle(fontFamily: "Inter", color: AppColors.textSecondary, fontSize: 12),
                      ),
                      trailing: isDefault
                          ? const Icon(Icons.lock_outline_rounded, color: AppColors.textHint, size: 18)
                          : IconButton(
                              icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error, size: 20),
                              onPressed: () => controller.depoSilmeKontrol(depo),
                            ),
                    ),
                  );
                },
              )),
        ),
      ],
    );
  }

  Widget _buildKategorilerTab(DepoKategoriYonetimScreenController controller) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "Kayitli Kategori Listesi",
                style: TextStyle(fontFamily: "Inter", color: AppColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 15),
              ),
              ElevatedButton.icon(
                onPressed: controller.yeniKategoriEkleDialog,
                icon: const Icon(Icons.add_rounded, color: AppColors.celikelDarkest, size: 18),
                label: const Text("Kategori Ekle", style: TextStyle(fontFamily: "Inter", color: AppColors.celikelDarkest, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.celikelGold,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Obx(() => ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                physics: const BouncingScrollPhysics(),
                itemCount: controller.dataController.kategoriler.length,
                itemBuilder: (context, index) {
                  final kat = controller.dataController.kategoriler[index];
                  final int katId = kat["kategori_id"];
                  final int count = controller.dataController.kategoriCihazSayilari[katId] ?? 0;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: AppColors.bgCard,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.celikelGold.withValues(alpha: 0.1)),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      leading: const CircleAvatar(
                        backgroundColor: Color(0xFF1E3A4A),
                        child: Icon(Icons.category_rounded, color: AppColors.celikelGold, size: 20),
                      ),
                      title: Text(
                        kat["kategori_adi"],
                        style: const TextStyle(fontFamily: "Inter", color: AppColors.textPrimary, fontWeight: FontWeight.w600, fontSize: 14),
                      ),
                      subtitle: Text(
                        "Tur: ${kat["tur"]} • $count cihaz var",
                        style: const TextStyle(fontFamily: "Inter", color: AppColors.textSecondary, fontSize: 12),
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error, size: 20),
                        onPressed: () => controller.kategoriSilmeKontrol(kat),
                      ),
                    ),
                  );
                },
              )),
        ),
      ],
    );
  }
}
