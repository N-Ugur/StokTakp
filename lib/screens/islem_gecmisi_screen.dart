import "package:flutter/material.dart";
import "package:get/get.dart";
import "../controllers/islem_gecmisi_controller.dart";
import "../theme/app_theme.dart";
import "../widgets/common_widgets.dart";

class IslemGecmisiScreen extends StatelessWidget {
  IslemGecmisiScreen({super.key});

  final IslemGecmisiController controller = Get.put(IslemGecmisiController());
  final TextEditingController _aramaController = TextEditingController();

  Color _getIslemColor(String? tip) {
    switch (tip) {
      case "STOK_EKLE":
        return AppColors.success;
      case "ZIMMET":
        return const Color(0xFF0288D1);
      case "IADE":
        return const Color(0xFFEF6C00);
      case "ARIZA":
        return AppColors.error;
      default:
        return AppColors.textHint;
    }
  }

  IconData _getIslemIcon(String? tip) {
    switch (tip) {
      case "STOK_EKLE":
        return Icons.add_box_rounded;
      case "ZIMMET":
        return Icons.assignment_ind_rounded;
      case "IADE":
        return Icons.assignment_return_rounded;
      case "ARIZA":
        return Icons.delete_forever_rounded;
      default:
        return Icons.history_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    // Arama kutusu başlangıç metnini kontrolcüye bağlayalım
    _aramaController.addListener(() {
      controller.aramaMetni.value = _aramaController.text;
    });

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
        child: Stack(
          children: [
            const Positioned.fill(child: AnimatedParticleBackground()),
            SafeArea(
              child: Column(
                children: [
                  _buildHeader(),
                  _buildAramaVeFiltre(),
                  _buildFiltreChips(),
                  Expanded(
                    child: Obx(() {
                      if (controller.isLoading.value) {
                        return const Center(child: CircularProgressIndicator(color: AppColors.celikelGold));
                      }
                      return RefreshIndicator(
                        onRefresh: () => controller.loglariYukle(),
                        color: AppColors.celikelGold,
                        backgroundColor: AppColors.bgCard,
                        child: _buildLogListesi(context),
                      );
                    }),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 20, 10),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.textPrimary, size: 20),
            onPressed: () => Get.back(),
          ),
          const SizedBox(width: 8),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "İşlem Geçmişi",
                  style: TextStyle(fontFamily: "Inter", color: AppColors.textPrimary, fontSize: 18, fontWeight: FontWeight.bold),
                ),
                Text(
                  "Sistem envanter ve zimmet audit kayıtları",
                  style: TextStyle(fontFamily: "Inter", color: AppColors.textSecondary, fontSize: 12),
                ),
              ],
            ),
          ),
          Obx(() {
            if (controller.isExporting.value) {
              return const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(color: AppColors.celikelGold, strokeWidth: 2),
              );
            }
            return Container(
              decoration: BoxDecoration(
                color: AppColors.celikelGold.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.celikelGold.withValues(alpha: 0.25)),
              ),
              child: IconButton(
                icon: const Icon(Icons.download_rounded, color: AppColors.celikelGold, size: 20),
                tooltip: "Excel Raporu Al",
                onPressed: () => controller.excelDisaAktar(),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildAramaVeFiltre() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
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
          controller: _aramaController,
          style: const TextStyle(fontFamily: "Inter", color: AppColors.textPrimary, fontSize: 14),
          decoration: InputDecoration(
            hintText: "Cihaz kodu, personel adı veya yetkili ara...",
            prefixIcon: const Icon(Icons.search_rounded, color: AppColors.textHint, size: 20),
            suffixIcon: Obx(() {
              if (controller.aramaMetni.value.isNotEmpty) {
                return IconButton(
                  icon: const Icon(Icons.clear_rounded, color: AppColors.textHint, size: 18),
                  onPressed: () {
                    _aramaController.clear();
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
    );
  }

  Widget _buildFiltreChips() {
    final filtreler = [
      {"key": "Tümü", "label": "Tümü"},
      {"key": "STOK_EKLE", "label": "Stok Ekle"},
      {"key": "ZIMMET", "label": "Zimmet Ver"},
      {"key": "IADE", "label": "İade Al"},
      {"key": "ARIZA", "label": "Arıza/Hurda"},
    ];

    return SizedBox(
      height: 48,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: filtreler.length,
        itemBuilder: (context, index) {
          final f = filtreler[index];
          return Obx(() {
            final isSelected = controller.seciliFiltre.value == f["key"];
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilterChip(
                label: Text(
                  f["label"]!,
                  style: TextStyle(
                    fontFamily: "Inter",
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    color: isSelected ? AppColors.celikelDarkest : AppColors.textPrimary,
                  ),
                ),
                selected: isSelected,
                onSelected: (val) {
                  controller.seciliFiltre.value = f["key"]!;
                },
                selectedColor: AppColors.celikelGold,
                backgroundColor: AppColors.bgCard,
                checkmarkColor: AppColors.celikelDarkest,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: BorderSide(
                    color: isSelected ? AppColors.celikelGold : AppColors.celikelGold.withValues(alpha: 0.15),
                  ),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              ),
            );
          });
        },
      ),
    );
  }

  Widget _buildLogListesi(BuildContext context) {
    if (controller.filtrelenmisLoglar.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        children: [
          SizedBox(height: MediaQuery.of(context).size.height * 0.2),
          const Center(
            child: Column(
              children: [
                Icon(Icons.history_toggle_off_rounded, color: AppColors.textHint, size: 48),
                SizedBox(height: 16),
                Text(
                  "Herhangi bir işlem kaydı bulunamadı.",
                  style: TextStyle(fontFamily: "Inter", color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
      itemCount: controller.filtrelenmisLoglar.length,
      itemBuilder: (context, index) {
        final log = controller.filtrelenmisLoglar[index];
        final tip = log["islem_tipi"];
        final tipRenk = _getIslemColor(tip);
        final tipIcon = _getIslemIcon(tip);
        final tipAdi = controller.getIslemTipiAdi(tip);
        
        final cihaz = log["tbl_cihaz"] ?? {};
        final personel = log["kullanici"] ?? {};
        final islemYapan = log["islem_yapan"] ?? {};

        final cihazModel = cihaz["marka_model"] ?? "Bilinmeyen Cihaz";
        final cihazKod = cihaz["cihaz_kodu"] ?? "—";
        final personelAd = personel["ad_soyad"] ?? "—";
        final personelSicil = personel["sicil_no"] ?? "";
        final yetkiliAd = islemYapan["ad_soyad"] ?? "Bilinmeyen Yetkili";

        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.bgCard,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.celikelGold.withValues(alpha: 0.1)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: tipRenk.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: tipRenk.withValues(alpha: 0.25)),
                    ),
                    child: Icon(tipIcon, color: tipRenk, size: 22),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              tipAdi,
                              style: TextStyle(
                                fontFamily: "Inter",
                                color: tipRenk,
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              controller.formatTarih(log["islem_tarihi"]),
                              style: const TextStyle(
                                fontFamily: "Inter",
                                color: AppColors.textHint,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          "$cihazModel ($cihazKod)",
                          style: const TextStyle(
                            fontFamily: "Inter",
                            color: AppColors.textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        if (personelAd != "—") ...[
                          Text(
                            "İşlem Yapılan Personel: $personelAd ${personelSicil.isNotEmpty ? '($personelSicil)' : ''}",
                            style: const TextStyle(
                              fontFamily: "Inter",
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 2),
                        ],
                        Text(
                          "İşlemi Yapan: $yetkiliAd",
                          style: const TextStyle(
                            fontFamily: "Inter",
                            color: AppColors.textHint,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
