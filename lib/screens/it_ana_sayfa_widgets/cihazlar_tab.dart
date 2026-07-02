import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../theme/app_theme.dart';
import '../../../routes/app_routes.dart';
import '../../../controllers/cihaz_controller.dart';
import '../../../controllers/auth_controller.dart';

class CihazlarTab extends StatelessWidget {
  CihazlarTab({super.key});

  final CihazController cihazController = Get.find<CihazController>();
  final AuthController authController = Get.find<AuthController>();

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Column(
          children: [
            // Arama Alanı
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                onChanged: (val) => cihazController.aramaMetni.value = val,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Cihaz kodu, marka, model, durum...',
                  hintStyle: const TextStyle(color: AppColors.textHint),
                  prefixIcon: const Icon(Icons.search, color: AppColors.textHint),
                  filled: true,
                  fillColor: AppColors.bgInput,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),

            // Cihaz Listesi
            Expanded(
              child: Obx(() {
                if (cihazController.isLoading.value) {
                  return const Center(child: CircularProgressIndicator(color: AppColors.celikelGold));
                }
                
                final liste = cihazController.filtrelenmisCihazlarListesi;
                if (liste.isEmpty) {
                  return const Center(
                    child: Text('Cihaz bulunamadı.', style: TextStyle(color: AppColors.textHint)),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.only(left: 16, right: 16, bottom: 88),
                  itemCount: liste.length,
                  itemBuilder: (context, index) {
                    final cihaz = liste[index];
                    final katAdi = cihaz['tbl_kategori']?['kategori_adi'] ?? 'Kategori Yok';
                    final depoAdi = cihaz['tbl_depo']?['depo_adi'] ?? 'Depo Yok';
                    final durum = cihaz['durum'] ?? 'Belirsiz';

                    Color durumRengi = AppColors.textHint;
                    if (durum == 'Normal') durumRengi = AppColors.success;
                    if (durum == 'Zimmetli') durumRengi = Colors.blue;
                    if (durum == 'Arızalı') durumRengi = AppColors.warning;
                    if (durum == 'Hurda') durumRengi = AppColors.error;

                    return Card(
                      color: AppColors.bgCard,
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(16),
                        leading: CircleAvatar(
                          backgroundColor: durumRengi.withValues(alpha: 0.2),
                          child: Icon(Icons.devices_rounded, color: durumRengi),
                        ),
                        title: Text(
                          '${cihaz['cihaz_kodu']} - ${cihaz['marka_model']}',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Kategori: $katAdi | Depo: $depoAdi', style: const TextStyle(color: AppColors.textHint, fontSize: 12)),
                              const SizedBox(height: 4),
                              Text('Durum: $durum', style: TextStyle(color: durumRengi, fontSize: 12, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.edit_rounded, color: AppColors.celikelGold),
                          onPressed: () {
                            Get.toNamed(Routes.urunDuzenle, arguments: {
                              'kullanici': authController.kullanici.value,
                              'cihaz': cihaz,
                            });
                          },
                        ),
                      ),
                    );
                  },
                );
              }),
            ),
          ],
        ),

        // Sağ-Alt Köşe FAB: Yeni Ürün Ekle
        Positioned(
          right: 20,
          bottom: 20,
          child: Tooltip(
            message: 'Yeni Ürün / Stok Ekle',
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => Get.toNamed(Routes.urunEkle),
                borderRadius: BorderRadius.circular(16),
                child: Ink(
                  decoration: BoxDecoration(
                    gradient: AppColors.buttonGradient,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.celikelGold.withValues(alpha: 0.4),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  width: 56,
                  height: 56,
                  child: const Icon(
                    Icons.add_rounded,
                    color: AppColors.celikelDarkest,
                    size: 28,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
