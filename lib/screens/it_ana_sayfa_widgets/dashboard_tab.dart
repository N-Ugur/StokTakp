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
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 700;
        final crossAxisCount = isWide ? 4 : 2;
        final childAspectRatio = isWide ? 2.2 : 1.5;

        return Obx(() => GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: crossAxisCount,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: childAspectRatio,
              children: [
                _buildIstatistikKutusu(
                  'Toplam Cihaz',
                  cihazController.totalDevices.value,
                  Icons.devices_rounded,
                  Colors.grey,
                  isWide,
                ),
                _buildIstatistikKutusu(
                  'Zimmetli',
                  cihazController.assignedDevices.value,
                  Icons.person_pin_rounded,
                  Colors.blue,
                  isWide,
                ),
                _buildIstatistikKutusu(
                  'Depoda Hazır',
                  cihazController.inStockDevices.value,
                  Icons.inventory_2_rounded,
                  Colors.green,
                  isWide,
                ),
                _buildIstatistikKutusu(
                  'Arızalı',
                  cihazController.defectiveDevices.value,
                  Icons.build_circle_rounded,
                  Colors.orange,
                  isWide,
                ),
              ],
            ));
      },
    );
  }

  Widget _buildIstatistikKutusu(String title, String value, IconData icon, Color color, bool isWide) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.bgInput,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: isWide
          ? Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: color, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        value,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        title,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          color: AppColors.textHint,
                          fontSize: 11,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            )
          : Column(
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
