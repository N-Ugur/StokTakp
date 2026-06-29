import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../theme/app_theme.dart';
import '../../../controllers/bildirim_controller.dart';
import 'package:intl/intl.dart';

class BildirimlerTab extends StatelessWidget {
  BildirimlerTab({super.key});

  final BildirimController bildirimController = Get.find<BildirimController>();

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (bildirimController.isLoading.value) {
        return const Center(child: CircularProgressIndicator(color: AppColors.celikelGold));
      }

      final liste = bildirimController.acikBildirimler;
      if (liste.isEmpty) {
        return const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.notifications_none_rounded, size: 60, color: AppColors.textHint),
              SizedBox(height: 16),
              Text('Yeni bildirim yok', style: TextStyle(color: AppColors.textHint)),
            ],
          ),
        );
      }

      return ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: liste.length,
        itemBuilder: (context, index) {
          final bildirim = liste[index];
          final cihaz = bildirim['tbl_cihaz'] ?? {};
          final kullanici = bildirim['tbl_kullanici'] ?? {};

          final cihazKodu = cihaz['cihaz_kodu'] ?? 'Bilinmiyor';
          final perAd = kullanici['ad_soyad'] ?? 'Bilinmiyor';
          final arizaNedeni = bildirim['ariza_nedeni'] ?? 'Neden belirtilmemiş';
          final aciklama = bildirim['aciklama'] ?? 'Açıklama yok';

          String tarihStr = '';
          if (bildirim['talep_tarihi'] != null) {
            try {
              final dt = DateTime.parse(bildirim['talep_tarihi']).toLocal();
              tarihStr = DateFormat('dd.MM.yyyy HH:mm').format(dt);
            } catch (_) {}
          }

          return Card(
            color: AppColors.bgCard,
            margin: const EdgeInsets.only(bottom: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: AppColors.warning.withValues(alpha: 0.3)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.warning.withValues(alpha: 0.2),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.warning_amber_rounded, color: AppColors.warning, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Arıza Talebi: $cihazKodu',
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                            ),
                            Text(
                              perAd,
                              style: const TextStyle(color: AppColors.textHint, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        tarihStr,
                        style: const TextStyle(color: AppColors.textHint, fontSize: 11),
                      ),
                    ],
                  ),
                  const Divider(color: AppColors.bgDark, height: 24),
                  Text(
                    'Neden: $arizaNedeni',
                    style: const TextStyle(color: AppColors.celikelGold, fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    aciklama,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                  ),
                ],
              ),
            ),
          );
        },
      );
    });
  }
}
