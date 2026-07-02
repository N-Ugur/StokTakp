import "package:flutter/material.dart";
import "package:get/get.dart";
import "../theme/app_theme.dart";
import "../controllers/auth_controller.dart";
import "../controllers/cihaz_controller.dart";
import "../controllers/zimmet_controller.dart";
import "../controllers/bildirim_controller.dart";
import "../controllers/depo_kategori_controller.dart";
import "it_ana_sayfa_widgets/dashboard_tab.dart";
import "it_ana_sayfa_widgets/cihazlar_tab.dart";
import "it_ana_sayfa_widgets/zimmetler_tab.dart";
import "it_ana_sayfa_widgets/bildirimler_tab.dart";
import "it_ana_sayfa_widgets/profil_tab.dart";

class ItAnaSayfaScreen extends StatefulWidget {
  const ItAnaSayfaScreen({super.key});

  @override
  State<ItAnaSayfaScreen> createState() => _ItAnaSayfaScreenState();
}

class _ItAnaSayfaScreenState extends State<ItAnaSayfaScreen> {
  int _selectedIndex = 0;

  final CihazController _cihazController = Get.put(CihazController());
  final ZimmetController _zimmetController = Get.put(ZimmetController());
  final BildirimController _bildirimController = Get.put(BildirimController());
  final DepoKategoriController _depoKategoriController = Get.put(DepoKategoriController());

  @override
  void initState() {
    super.initState();
    // Build tamamlandıktan sonra fetch işlemlerini başlat
    // (Obx build sırasında setState/markNeedsBuild hatasını önler)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _cihazController.fetchStats();
      _cihazController.fetchCihazlar();
      _zimmetController.fetchZimmetler();
      _bildirimController.fetchITBildirimler();
      _depoKategoriController.verileriYukle();
    });
  }

  void _cikisYap() {
    Get.dialog(
      AlertDialog(
        backgroundColor: AppColors.bgCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: AppColors.celikelGold.withValues(alpha: 0.2), width: 1),
        ),
        title: const Text("Çıkış Yap",
            style: TextStyle(fontFamily: "Inter", color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
        content: const Text("Sistemden çıkış yapmak istediğinize emin misiniz?",
            style: TextStyle(fontFamily: "Inter", color: AppColors.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text("İptal", style: TextStyle(fontFamily: "Inter", color: AppColors.textSecondary)),
          ),
          TextButton(
            onPressed: () {
              Get.back();
              Get.find<AuthController>().cikisYap();
            },
            child: const Text("Çıkış Yap",
                style: TextStyle(fontFamily: "Inter", color: AppColors.error, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgDark,
      appBar: AppBar(
        backgroundColor: AppColors.bgCard,
        elevation: 0,
        title: Row(
          children: [
            const Icon(Icons.shield_rounded, color: AppColors.celikelGold, size: 24),
            const SizedBox(width: 10),
            const Text(
              "IT Yonetim Paneli",
              style: TextStyle(fontFamily: "Inter", color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const Spacer(),
            Obx(() {
              final sayi = _bildirimController.okunmamisSayisi;
              if (sayi == 0) return const SizedBox.shrink();
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: AppColors.error, borderRadius: BorderRadius.circular(10)),
                child: Text("$sayi Yeni", style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
              );
            }),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: AppColors.textHint),
            onPressed: _cikisYap,
            tooltip: "Çıkış Yap",
          ),
        ],
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          DashboardTab(),
          CihazlarTab(),
          ZimmetlerTab(),
          BildirimlerTab(),
          ProfilTab(),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.celikelGold.withValues(alpha: 0.1), width: 1)),
        ),
        child: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: (index) {
            setState(() => _selectedIndex = index);
            if (index == 1) _cihazController.fetchCihazlar();
            if (index == 2) _zimmetController.fetchZimmetler();
            if (index == 3) _bildirimController.fetchITBildirimler();
          },
          backgroundColor: AppColors.bgCard,
          type: BottomNavigationBarType.fixed,
          selectedItemColor: AppColors.celikelGold,
          unselectedItemColor: AppColors.textHint,
          selectedLabelStyle: const TextStyle(fontFamily: "Inter", fontSize: 12, fontWeight: FontWeight.w600),
          unselectedLabelStyle: const TextStyle(fontFamily: "Inter", fontSize: 11),
          items: [
            const BottomNavigationBarItem(icon: Icon(Icons.dashboard_rounded), label: "Panel"),
            const BottomNavigationBarItem(icon: Icon(Icons.devices_rounded), label: "Cihazlar"),
            const BottomNavigationBarItem(icon: Icon(Icons.assignment_ind_rounded), label: "Zimmetler"),
            BottomNavigationBarItem(
              icon: Obx(() {
                return Badge(
                  isLabelVisible: _bildirimController.okunmamisSayisi > 0,
                  label: Text(_bildirimController.okunmamisSayisi.toString()),
                  child: const Icon(Icons.notifications_rounded),
                );
              }),
              label: "Bildirimler",
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.person_rounded),
              label: "Profil",
            ),
          ],
        ),
      ),
    );
  }
}
