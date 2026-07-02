import "package:flutter/material.dart";
import "package:get/get.dart";
import "../../../theme/app_theme.dart";
import "../../../controllers/auth_controller.dart";
import "../../../routes/app_routes.dart";

class ProfilTab extends StatelessWidget {
  ProfilTab({super.key});

  final AuthController authController = Get.find<AuthController>();

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final kullanici = authController.kullanici.value;
      final adSoyad = kullanici?["ad_soyad"] ?? "Bilinmiyor";
      final sicilNo = kullanici?["sicil_no"]?.toString() ?? "-";
      final email = kullanici?["email"] ?? "-";
      final rol = kullanici?["rol_id"] == 1 ? "IT Yetkilisi" : "Personel";

      return SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        physics: const BouncingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 16),
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: AppColors.buttonGradient,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.celikelGold.withValues(alpha: 0.35),
                    blurRadius: 20,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  adSoyad.isNotEmpty ? adSoyad[0].toUpperCase() : "?",
                  style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold, color: AppColors.celikelDarkest, fontFamily: "Inter"),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(adSoyad, style: const TextStyle(fontFamily: "Inter", fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.celikelGold.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.celikelGold.withValues(alpha: 0.4)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.shield_rounded, color: AppColors.celikelGold, size: 14),
                  const SizedBox(width: 6),
                  Text(rol, style: const TextStyle(fontFamily: "Inter", fontSize: 13, color: AppColors.celikelGold, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            const SizedBox(height: 32),
            _bilgiKarti(icon: Icons.badge_outlined, baslik: "Sicil Numarasi", deger: sicilNo),
            const SizedBox(height: 12),
            _bilgiKarti(icon: Icons.email_outlined, baslik: "E-posta", deger: email),
            const SizedBox(height: 12),
            _bilgiKarti(icon: Icons.manage_accounts_rounded, baslik: "Yetki Seviyesi", deger: rol),
            
            // Yönetim ve Sistem Seçenekleri (Sadece IT Yetkilisi ise gösterilir)
            if (kullanici?["rol_id"] == 1) ...[
              const SizedBox(height: 32),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  "YONETIM & SISTEM",
                  style: TextStyle(
                    fontFamily: "Inter",
                    color: AppColors.textHint,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _buildIslemKarti(
                icon: Icons.people_alt_rounded,
                title: "Kullanici Yonetimi",
                desc: "Personel ekle, duzenle ve sil",
                color: Colors.purple,
                onTap: () => Get.toNamed(Routes.kullaniciYonetim),
              ),
              const SizedBox(height: 12),
              _buildIslemKarti(
                icon: Icons.category_rounded,
                title: "Depo & Kategori Yonetimi",
                desc: "Depo alanlari ve kategoriler",
                color: Colors.teal,
                onTap: () => Get.toNamed(Routes.depoKategoriYonetim),
              ),
              const SizedBox(height: 12),
              _buildIslemKarti(
                icon: Icons.handyman_rounded,
                title: "Ariza Takip Yonetimi",
                desc: "Acik ariza ve onarim taleplerini gor",
                color: Colors.redAccent,
                onTap: () => Get.toNamed(Routes.arizaTakip),
              ),
              const SizedBox(height: 12),
              _buildIslemKarti(
                icon: Icons.history_edu_rounded,
                title: "Islem Gecmisi (Excel Raporu)",
                desc: "Tum log kayitlari ve detayli dokum",
                color: Colors.indigoAccent,
                onTap: () => Get.toNamed(Routes.islemGecmisi),
              ),
            ],

            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: AppColors.error.withValues(alpha: 0.6), width: 1.5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  backgroundColor: AppColors.error.withValues(alpha: 0.08),
                ),
                onPressed: () => _cikisOnayDiyalogu(context),
                icon: const Icon(Icons.logout_rounded, color: AppColors.error, size: 20),
                label: const Text("Cikis Yap", style: TextStyle(fontFamily: "Inter", fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.error)),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      );
    });
  }

  Widget _bilgiKarti({required IconData icon, required String baslik, required String deger}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.celikelGold.withValues(alpha: 0.12)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: AppColors.celikelGold.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: AppColors.celikelGold, size: 20),
          ),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(baslik, style: const TextStyle(fontFamily: "Inter", fontSize: 11, color: AppColors.textHint, fontWeight: FontWeight.w500)),
              const SizedBox(height: 2),
              Text(deger, style: const TextStyle(fontFamily: "Inter", fontSize: 15, color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildIslemKarti({
    required IconData icon,
    required String title,
    required String desc,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.bgInput,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontFamily: "Inter",
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    desc,
                    style: const TextStyle(
                      fontFamily: "Inter",
                      color: AppColors.textHint,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.textHint),
          ],
        ),
      ),
    );
  }


  void _cikisOnayDiyalogu(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.bgCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: AppColors.celikelGold.withValues(alpha: 0.2))),
        title: const Text("Cikis Yap", style: TextStyle(fontFamily: "Inter", color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
        content: const Text("Sistemden cikis yapmak istediginize emin misiniz?", style: TextStyle(fontFamily: "Inter", color: AppColors.textSecondary)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Iptal", style: TextStyle(fontFamily: "Inter", color: AppColors.textSecondary))),
          TextButton(
            onPressed: () { Navigator.pop(ctx); Get.find<AuthController>().cikisYap(); },
            child: const Text("Cikis Yap", style: TextStyle(fontFamily: "Inter", color: AppColors.error, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}
