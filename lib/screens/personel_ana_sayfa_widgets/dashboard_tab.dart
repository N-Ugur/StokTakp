import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../theme/app_theme.dart';
import '../../../controllers/auth_controller.dart';
import '../../../controllers/personel_controller.dart';

class DashboardTab extends StatelessWidget {
  final Function(int) onTabChange;

  DashboardTab({super.key, required this.onTabChange});

  final AuthController authController = Get.find<AuthController>();
  final PersonelController personelController = Get.find<PersonelController>();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHosgeldinKarti(),
          const SizedBox(height: 24),
          const Text(
            'Hızlı Erişim',
            style: TextStyle(
              fontFamily: 'Inter',
              color: AppColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 14),
          Obx(() {
            final aktifCihazSayisi = personelController.cihazlarim.length;
            return _buildIslemKarti(
              icon: Icons.devices_other_rounded,
              title: 'Cihazlarım',
              desc: 'Üzerinizdeki $aktifCihazSayisi cihazı görüntüleyin',
              color: Colors.blue,
              onTap: () => onTabChange(1), // 1: Cihazlarım sekmesi
            );
          }),
          const SizedBox(height: 12),
          _buildIslemKarti(
            icon: Icons.report_problem_rounded,
            title: 'Arıza Bildir',
            desc: 'Donanım arıza talebi oluşturun',
            color: Colors.orange,
            onTap: () => onTabChange(2), // 2: Arıza Bildir sekmesi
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
            final adSoyad = authController.kullanici.value?['ad_soyad'] ?? 'Personel';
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
