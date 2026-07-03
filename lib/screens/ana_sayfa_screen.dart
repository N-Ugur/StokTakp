import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../theme/app_theme.dart';

class AnaSayfaScreenController extends GetxController with GetSingleTickerProviderStateMixin {
  late AnimationController animController;
  late Animation<double> fadeIn;

  @override
  void onInit() {
    super.onInit();
    animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    fadeIn = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: animController, curve: Curves.easeOut),
    );
    animController.forward();
  }

  @override
  void onClose() {
    animController.dispose();
    super.onClose();
  }
}

class AnaSayfaScreen extends StatelessWidget {
  final String sicilNo;

  const AnaSayfaScreen({super.key, required this.sicilNo});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(AnaSayfaScreenController());

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: AppColors.backgroundGradient,
        ),
        child: SafeArea(
          child: FadeTransition(
            opacity: controller.fadeIn,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          gradient: AppColors.buttonGradient,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.celikelDark.withValues(alpha: 0.4),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Icon(Icons.business_center_outlined, color: Colors.white, size: 22),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Çelikel Envanter',
                              style: TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary, fontSize: 16, fontWeight: FontWeight.w700, letterSpacing: 0.3),
                            ),
                            Text(
                              'Sicil: $sicilNo',
                              style: const TextStyle(fontFamily: 'Inter', color: AppColors.textSecondary, fontSize: 12, fontWeight: FontWeight.w400),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          Get.dialog(
                            AlertDialog(
                              backgroundColor: AppColors.bgCard,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                                side: const BorderSide(color: Color(0xFF2A3A5C), width: 1),
                              ),
                              title: const Text('Çıkış Yap', style: TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
                              content: const Text('Sistemden çıkış yapmak istediğinize emin misiniz?', style: TextStyle(fontFamily: 'Inter', color: AppColors.textSecondary)),
                              actions: [
                                TextButton(
                                  onPressed: () => Get.back(),
                                  child: const Text('İptal', style: TextStyle(fontFamily: 'Inter', color: AppColors.textSecondary)),
                                ),
                                TextButton(
                                  onPressed: () {
                                    Get.back(); // close dialog
                                    Get.back(); // close screen (goes to login ideally)
                                  },
                                  child: const Text('Çıkış Yap', style: TextStyle(fontFamily: 'Inter', color: AppColors.error, fontWeight: FontWeight.w600)),
                                ),
                              ],
                            ),
                          );
                        },
                        icon: const Icon(Icons.logout_rounded, color: AppColors.textSecondary, size: 22),
                      ),
                    ],
                  ),
                ),
                Container(
                  height: 1,
                  margin: const EdgeInsets.symmetric(horizontal: 24),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.transparent,
                        AppColors.celikelDark.withValues(alpha: 0.5),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                Expanded(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 100,
                          height: 100,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: AppColors.buttonGradient,
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.celikelDark.withValues(alpha: 0.5),
                                blurRadius: 30,
                                spreadRadius: 5,
                              ),
                            ],
                          ),
                          child: const Icon(Icons.inventory_2_outlined, color: Colors.white, size: 48),
                        ),
                        const SizedBox(height: 28),
                        const Text(
                          'Ana Sayfa',
                          style: TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary, fontSize: 28, fontWeight: FontWeight.w700, letterSpacing: -0.5),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'IT Envanter Yönetim Sistemi',
                          style: TextStyle(fontFamily: 'Inter', color: AppColors.textSecondary, fontSize: 15, fontWeight: FontWeight.w400),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppColors.celikelGold.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppColors.celikelGold.withValues(alpha: 0.3), width: 1),
                          ),
                          child: const Text(
                            'Faz 1 — Arayüz Geliştirme',
                            style: TextStyle(fontFamily: 'Inter', color: AppColors.celikelGold, fontSize: 12, fontWeight: FontWeight.w500, letterSpacing: 0.5),
                          ),
                        ),
                        const SizedBox(height: 48),
                        const Text(
                          'Menü ekranları yakında eklenecek.',
                          style: TextStyle(fontFamily: 'Inter', color: AppColors.textHint, fontSize: 13, fontStyle: FontStyle.italic),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
