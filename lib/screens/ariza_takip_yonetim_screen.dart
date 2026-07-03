import "package:flutter/material.dart";
import "package:get/get.dart";
import "../controllers/ariza_controller.dart";
import "../theme/app_theme.dart";
import "../widgets/common_widgets.dart";

class ArizaTakipYonetimScreenController extends GetxController with GetSingleTickerProviderStateMixin {
  late TabController tabController;
  final TextEditingController aramaController = TextEditingController();
  final ArizaController dataController = Get.put(ArizaController());

  @override
  void onInit() {
    super.onInit();
    tabController = TabController(length: 2, vsync: this);
    tabController.addListener(() {
      if (!tabController.indexIsChanging) {
        dataController.seciliSekmeIndex.value = tabController.index;
      }
    });
    aramaController.addListener(() {
      dataController.aramaMetni.value = aramaController.text;
    });
  }

  @override
  void onClose() {
    tabController.dispose();
    aramaController.dispose();
    super.onClose();
  }

  IconData getCategoryIcon(String? kategoriAdi) {
    if (kategoriAdi == null) return Icons.devices_other_rounded;
    final name = kategoriAdi.toLowerCase();
    if (name.contains("bilgisayar") || name.contains("laptop") || name.contains("pc")) {
      return Icons.laptop_mac_rounded;
    } else if (name.contains("monitör") || name.contains("ekran") || name.contains("tv")) {
      return Icons.desktop_windows_rounded;
    } else if (name.contains("klavye") || name.contains("fare") || name.contains("mouse") || name.contains("aksesuar")) {
      return Icons.keyboard_rounded;
    }
    return Icons.devices_other_rounded;
  }

  Color getStatusColor(String? status) {
    switch (status) {
      case "Açık":
        return AppColors.celikelGold;
      case "Serviste":
        return Colors.orange;
      case "Çözüldü":
        return AppColors.success;
      case "Hurda":
        return AppColors.error;
      default:
        return AppColors.textHint;
    }
  }

  void showActionBottomSheet(Map<String, dynamic> talep) {
    final cihaz = talep["tbl_cihaz"] ?? {};
    final kullanici = talep["tbl_kullanici"] ?? {};
    final kat = cihaz["tbl_kategori"] ?? {};
    final durum = talep["talep_durumu"];
    final durumColor = getStatusColor(durum);

    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
        decoration: const BoxDecoration(
          color: AppColors.bgCard,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(24),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 48,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.textHint.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    cihaz["marka_model"] ?? "Bilinmeyen Cihaz",
                    style: const TextStyle(fontFamily: "Inter", color: AppColors.textPrimary, fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: durumColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: durumColor.withValues(alpha: 0.3)),
                  ),
                  child: Text(
                    durum.toString().toUpperCase(),
                    style: TextStyle(fontFamily: "Inter", color: durumColor, fontSize: 10, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              "Kod: ${cihaz["cihaz_kodu"]} • Kategori: ${kat["kategori_adi"] ?? "Genel"}",
              style: const TextStyle(fontFamily: "Inter", color: AppColors.textSecondary, fontSize: 12),
            ),
            const Divider(color: Color(0xFF1E4A5E), height: 32),
            const Text(
              "BİLDİREN PERSONEL",
              style: TextStyle(fontFamily: "Inter", color: AppColors.celikelGold, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.0),
            ),
            const SizedBox(height: 6),
            Text(
              "${kullanici["ad_soyad"]} (Sicil: ${kullanici["sicil_no"]})",
              style: const TextStyle(fontFamily: "Inter", color: AppColors.textPrimary, fontSize: 14),
            ),
            const SizedBox(height: 16),
            const Text(
              "ARIZA DETAYI",
              style: TextStyle(fontFamily: "Inter", color: AppColors.celikelGold, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.0),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: AppColors.bgDark, borderRadius: BorderRadius.circular(10)),
              child: Text(
                talep["ariza_aciklamasi"] ?? "Açıklama belirtilmedi.",
                style: const TextStyle(fontFamily: "Inter", color: AppColors.textPrimary, fontSize: 13, height: 1.4),
              ),
            ),
            const SizedBox(height: 28),
            if (durum == "Açık" || durum == "Serviste") 
              Obx(() => dataController.isActionLoading.value
                  ? const Center(child: CircularProgressIndicator(color: AppColors.celikelGold))
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            if (durum == "Açık") ...[
                              Expanded(
                                child: OutlinedButton.icon(
                                  icon: const Icon(Icons.local_shipping_outlined, size: 18),
                                  label: const Text("Servise Gönder"),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.orange,
                                    side: const BorderSide(color: Colors.orange),
                                    padding: const EdgeInsets.symmetric(vertical: 14),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  ),
                                  onPressed: () async {
                                    final res = await dataController.updateTicketStatus(talep, "Serviste");
                                    if (res) Get.back();
                                  },
                                ),
                              ),
                              const SizedBox(width: 12),
                            ],
                            Expanded(
                              child: ElevatedButton.icon(
                                icon: const Icon(Icons.check_circle_outline, size: 18, color: AppColors.celikelDarkest),
                                label: const Text("Çözüldü (Depoya Al)"),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.success,
                                  foregroundColor: AppColors.celikelDarkest,
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                                onPressed: () async {
                                  final res = await dataController.updateTicketStatus(talep, "Çözüldü");
                                  if (res) Get.back();
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton.icon(
                          icon: const Icon(Icons.assignment_turned_in_outlined, size: 18, color: AppColors.celikelDarkest),
                          label: const Text("Aynı Kişiye Tekrar Zimmetle"),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.celikelGold,
                            foregroundColor: AppColors.celikelDarkest,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: () async {
                            final res = await dataController.updateTicketStatus(talep, "CozulduZimmetle");
                            if (res) Get.back();
                          },
                        ),
                        const SizedBox(height: 12),
                        TextButton.icon(
                          icon: const Icon(Icons.delete_forever_rounded, size: 18, color: AppColors.error),
                          label: const Text("Cihazı Hurdaya Ayır"),
                          style: TextButton.styleFrom(foregroundColor: AppColors.error, padding: const EdgeInsets.symmetric(vertical: 12)),
                          onPressed: () {
                            Get.dialog(
                              AlertDialog(
                                backgroundColor: AppColors.bgCard,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: AppColors.error.withValues(alpha: 0.3))),
                                title: const Text("Cihazı Hurdaya Ayır", style: TextStyle(fontFamily: "Inter", color: AppColors.textPrimary)),
                                content: const Text("Bu cihaz kalıcı olarak envanter dışı bırakılacak (HURDA). Onaylıyor musunuz?", style: TextStyle(fontFamily: "Inter", color: AppColors.textSecondary)),
                                actions: [
                                  TextButton(onPressed: () => Get.back(), child: const Text("İptal", style: TextStyle(color: AppColors.textSecondary))),
                                  TextButton(
                                    onPressed: () async {
                                      Get.back(); // Dialog kapat
                                      final res = await dataController.updateTicketStatus(talep, "Hurda");
                                      if (res) Get.back(); // BottomSheet kapat
                                    },
                                    child: const Text("Evet, Hurda yap", style: TextStyle(color: AppColors.error, fontWeight: FontWeight.bold)),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ],
                    )
              ),
          ],
        ),
      ),
    );
  }
}

class ArizaTakipYonetimScreen extends StatelessWidget {
  const ArizaTakipYonetimScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(ArizaTakipYonetimScreenController());

    return Scaffold(
      backgroundColor: AppColors.bgDark,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          "Arıza & Servis Takibi",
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
          unselectedLabelColor: AppColors.textHint,
          tabs: const [
            Tab(text: "Aktif Talepler"),
            Tab(text: "Kapatılmış (Geçmiş)"),
          ],
        ),
      ),
      body: Stack(
        children: [
          const Positioned.fill(child: AnimatedParticleBackground()),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.bgCard,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.celikelGold.withValues(alpha: 0.15)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: TextField(
                      controller: controller.aramaController,
                      style: const TextStyle(fontFamily: "Inter", color: AppColors.textPrimary, fontSize: 14),
                      decoration: InputDecoration(
                        hintText: "Cihaz, personel adı, sicili veya arıza ara...",
                        prefixIcon: const Icon(Icons.search_rounded, color: AppColors.textHint, size: 20),
                        suffixIcon: Obx(() {
                          if (controller.dataController.aramaMetni.value.isNotEmpty) {
                            return IconButton(
                              icon: const Icon(Icons.clear_rounded, color: AppColors.textHint, size: 18),
                              onPressed: () {
                                controller.aramaController.clear();
                              },
                            );
                          }
                          return const SizedBox.shrink();
                        }),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Obx(() {
                    if (controller.dataController.isLoading.value) {
                      return const Center(child: CircularProgressIndicator(color: AppColors.celikelGold));
                    }
                    if (controller.dataController.filtrelenmisTalepler.isEmpty) {
                      return RefreshIndicator(
                        onRefresh: () => controller.dataController.fetchTalepler(),
                        color: AppColors.celikelGold,
                        backgroundColor: AppColors.bgCard,
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                          children: [
                            SizedBox(height: MediaQuery.of(context).size.height * 0.18),
                            Center(
                              child: Column(
                                children: [
                                  Icon(
                                    controller.dataController.seciliSekmeIndex.value == 0 ? Icons.build_circle_outlined : Icons.history_rounded,
                                    color: AppColors.textHint,
                                    size: 48,
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    controller.dataController.seciliSekmeIndex.value == 0 ? "Aktif arıza kaydı bulunmamaktadır." : "Kapatılmış arıza kaydı bulunmamaktadır.",
                                    style: const TextStyle(fontFamily: "Inter", color: AppColors.textSecondary, fontSize: 13),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }
                    return RefreshIndicator(
                      onRefresh: () => controller.dataController.fetchTalepler(),
                      color: AppColors.celikelGold,
                      backgroundColor: AppColors.bgCard,
                      child: ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                        padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
                        itemCount: controller.dataController.filtrelenmisTalepler.length,
                        itemBuilder: (context, index) {
                          final talep = controller.dataController.filtrelenmisTalepler[index];
                          final cihaz = talep["tbl_cihaz"] ?? {};
                          final kullanici = talep["tbl_kullanici"] ?? {};
                          final kat = cihaz["tbl_kategori"] ?? {};
                          final durum = talep["talep_durumu"];
                          final durumColor = controller.getStatusColor(durum);

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Container(
                              decoration: BoxDecoration(
                                color: AppColors.bgCard,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: AppColors.celikelGold.withValues(alpha: 0.1)),
                              ),
                              child: ListTile(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                leading: Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: AppColors.celikelDark,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(controller.getCategoryIcon(kat["kategori_adi"]), color: AppColors.celikelGold, size: 22),
                                ),
                                title: Text(
                                  cihaz["marka_model"] ?? "Bilinmeyen Cihaz",
                                  style: const TextStyle(fontFamily: "Inter", color: AppColors.textPrimary, fontSize: 14, fontWeight: FontWeight.w600),
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(height: 4),
                                    Text(
                                      "Bildiren: ${kullanici["ad_soyad"]} (Sicil: ${kullanici["sicil_no"]})",
                                      style: const TextStyle(fontFamily: "Inter", color: AppColors.textSecondary, fontSize: 12),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      "Detay: ${talep["ariza_aciklamasi"]}",
                                      style: const TextStyle(fontFamily: "Inter", color: AppColors.textHint, fontSize: 11),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                                trailing: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: durumColor.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: durumColor.withValues(alpha: 0.3)),
                                  ),
                                  child: Text(
                                    durum.toString().toUpperCase(),
                                    style: TextStyle(fontFamily: "Inter", color: durumColor, fontSize: 10, fontWeight: FontWeight.bold),
                                  ),
                                ),
                                onTap: () => controller.showActionBottomSheet(talep),
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
