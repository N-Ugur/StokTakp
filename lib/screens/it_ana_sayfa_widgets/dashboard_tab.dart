import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../theme/app_theme.dart';
import '../../../routes/app_routes.dart';
import '../../../controllers/cihaz_controller.dart';
import '../../../controllers/auth_controller.dart';

class DashboardTab extends StatelessWidget {
  DashboardTab({super.key});

  final CihazController cihazController = Get.find<CihazController>();
  final AuthController authController = Get.find<AuthController>();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHosgeldinKarti(),
          const SizedBox(height: 24),
          _buildIstatistikGrid(),
          const SizedBox(height: 24),
          const Text(
            'HIZLI İŞLEMLER',
            style: TextStyle(
              fontFamily: 'Inter',
              color: AppColors.textHint,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 12),
          _buildIslemKarti(
            icon: Icons.person_add_alt_1_rounded,
            title: 'Zimmet Ver',
            desc: 'Personele cihaz tanımla',
            color: Colors.blue,
            onTap: () => Get.toNamed(Routes.zimmetVer),
          ),
          const SizedBox(height: 12),
          _buildIslemKarti(
            icon: Icons.assignment_return_rounded,
            title: 'İade / Arıza Al',
            desc: 'Cihaz iadesi veya arıza kaydı al',
            color: Colors.orange,
            onTap: () => Get.toNamed(Routes.iadeArizaAl),
          ),
          const SizedBox(height: 12),
          _buildIslemKarti(
            icon: Icons.add_box_rounded,
            title: 'Yeni Cihaz / Stok Ekle',
            desc: 'Envantere sıfırdan cihaz ekle',
            color: Colors.green,
            onTap: () => Get.toNamed(Routes.urunEkle),
          ),
          const SizedBox(height: 24),
          const Text(
            'YÖNETİM & SİSTEM',
            style: TextStyle(
              fontFamily: 'Inter',
              color: AppColors.textHint,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 12),
          _buildIslemKarti(
            icon: Icons.people_alt_rounded,
            title: 'Kullanıcı Yönetimi',
            desc: 'Personel ekle, düzenle ve sil',
            color: Colors.purple,
            onTap: () => Get.toNamed(Routes.kullaniciYonetim),
          ),
          const SizedBox(height: 12),
          _buildIslemKarti(
            icon: Icons.category_rounded,
            title: 'Depo & Kategori Yönetimi',
            desc: 'Depo alanları ve kategoriler',
            color: Colors.teal,
            onTap: () => Get.toNamed(Routes.depoKategoriYonetim),
          ),
          const SizedBox(height: 12),
          _buildIslemKarti(
            icon: Icons.handyman_rounded,
            title: 'Arıza Takip Yönetimi',
            desc: 'Açık arıza ve onarım taleplerini gör',
            color: Colors.redAccent,
            onTap: () => Get.toNamed(Routes.arizaTakip),
          ),
          const SizedBox(height: 12),
          _buildIslemKarti(
            icon: Icons.history_edu_rounded,
            title: 'İşlem Geçmişi (Excel Raporu)',
            desc: 'Tüm log kayıtları ve detaylı döküm',
            color: Colors.indigoAccent,
            onTap: () => Get.toNamed(Routes.islemGecmisi),
          ),
        ],
      ),
    );
  }

  Widget _buildHosgeldinKarti() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppColors.cardGradient,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.celikelGold.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Hoş Geldiniz,',
            style: TextStyle(
              fontFamily: 'Inter',
              color: AppColors.textHint,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 4),
          Obx(() {
            final adSoyad = authController.kullanici.value?['ad_soyad'] ?? 'IT Yetkilisi';
            return Text(
              adSoyad,
              style: const TextStyle(
                fontFamily: 'Inter',
                color: AppColors.celikelGold,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildIstatistikGrid() {
    return Obx(() => GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.5,
          children: [
            _buildIstatistikKutusu(
              'Toplam Cihaz',
              cihazController.totalDevices.value,
              Icons.devices_rounded,
              Colors.grey,
            ),
            _buildIstatistikKutusu(
              'Zimmetli',
              cihazController.assignedDevices.value,
              Icons.person_pin_rounded,
              Colors.blue,
            ),
            _buildIstatistikKutusu(
              'Depoda Hazır',
              cihazController.inStockDevices.value,
              Icons.inventory_2_rounded,
              Colors.green,
            ),
            _buildIstatistikKutusu(
              'Arızalı',
              cihazController.defectiveDevices.value,
              Icons.build_circle_rounded,
              Colors.orange,
            ),
          ],
        ));
  }

  Widget _buildIstatistikKutusu(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.bgInput,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontFamily: 'Inter',
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: const TextStyle(
              fontFamily: 'Inter',
              color: AppColors.textHint,
              fontSize: 12,
            ),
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
                      fontFamily: 'Inter',
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    desc,
                    style: const TextStyle(
                      fontFamily: 'Inter',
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
}
