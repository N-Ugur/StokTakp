import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../theme/app_theme.dart';
import '../controllers/auth_controller.dart';
import '../controllers/personel_controller.dart';
import '../controllers/bildirim_controller.dart';
import 'personel_ana_sayfa_widgets/dashboard_tab.dart';
import 'personel_ana_sayfa_widgets/cihazlarim_tab.dart';
import 'personel_ana_sayfa_widgets/ariza_bildir_tab.dart';
import 'personel_ana_sayfa_widgets/profil_tab.dart';

class PersonelAnaSayfaScreenController extends GetxController {
  final selectedIndex = 0.obs;

  final AuthController authController = Get.find<AuthController>();
  late PersonelController personelController;
  late BildirimController bildirimController;

  @override
  void onInit() {
    super.onInit();
    if (!Get.isRegistered<PersonelController>()) {
      personelController = Get.put(PersonelController());
    } else {
      personelController = Get.find<PersonelController>();
    }
    
    if (!Get.isRegistered<BildirimController>()) {
      bildirimController = Get.put(BildirimController());
    } else {
      bildirimController = Get.find<BildirimController>();
    }

    Future.microtask(() {
      personelController.fetchCihazlarim();
      bildirimController.fetchPersonelBildirimler();
    });
  }

  void changeTab(int index) {
    selectedIndex.value = index;
    if (index == 1 || index == 2) personelController.fetchCihazlarim();
  }

  void cikisYap() {
    Get.dialog(
      AlertDialog(
        backgroundColor: AppColors.bgCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: AppColors.celikelGold.withValues(alpha: 0.2), width: 1),
        ),
        title: const Text('Çıkış Yap',
            style: TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
        content: const Text('Sistemden çıkış yapmak istediğinize emin misiniz?',
            style: TextStyle(fontFamily: 'Inter', color: AppColors.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('İptal', style: TextStyle(fontFamily: 'Inter', color: AppColors.textSecondary)),
          ),
          TextButton(
            onPressed: () {
              Get.back();
              authController.cikisYap();
            },
            child: const Text('Çıkış Yap',
                style: TextStyle(fontFamily: 'Inter', color: AppColors.error, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}

class PersonelAnaSayfaScreen extends StatelessWidget {
  const PersonelAnaSayfaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(PersonelAnaSayfaScreenController());

    return Scaffold(
      backgroundColor: AppColors.bgDark,
      appBar: AppBar(
        backgroundColor: AppColors.bgCard,
        elevation: 0,
        title: const Row(
          children: [
            Icon(Icons.person, color: AppColors.celikelGold, size: 24),
            SizedBox(width: 10),
            Text(
              'Personel Paneli',
              style: TextStyle(fontFamily: 'Inter', color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: AppColors.textHint),
            onPressed: controller.cikisYap,
            tooltip: 'Çıkış Yap',
          ),
        ],
      ),
      body: Obx(() => IndexedStack(
            index: controller.selectedIndex.value,
            children: [
              DashboardTab(
                onTabChange: controller.changeTab,
              ),
              CihazlarimTab(),
              const ArizaBildirTab(),
              const ProfilTab(),
            ],
          )),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.celikelGold.withValues(alpha: 0.1), width: 1)),
        ),
        child: Obx(() => BottomNavigationBar(
              currentIndex: controller.selectedIndex.value,
              onTap: controller.changeTab,
              backgroundColor: AppColors.bgCard,
              type: BottomNavigationBarType.fixed,
              selectedItemColor: AppColors.celikelGold,
              unselectedItemColor: AppColors.textHint,
              selectedLabelStyle: const TextStyle(fontFamily: 'Inter', fontSize: 12, fontWeight: FontWeight.w600),
              unselectedLabelStyle: const TextStyle(fontFamily: 'Inter', fontSize: 11),
              items: const [
                BottomNavigationBarItem(icon: Icon(Icons.home_rounded), label: 'Ana Sayfa'),
                BottomNavigationBarItem(icon: Icon(Icons.devices_other_rounded), label: 'Cihazlarım'),
                BottomNavigationBarItem(icon: Icon(Icons.build_circle_rounded), label: 'Arıza Bildir'),
                BottomNavigationBarItem(icon: Icon(Icons.person_rounded), label: 'Profil'),
              ],
            )),
      ),
    );
  }
}
