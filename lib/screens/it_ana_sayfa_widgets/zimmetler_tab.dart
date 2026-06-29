import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../theme/app_theme.dart';
import '../../../controllers/zimmet_controller.dart';
import 'package:intl/intl.dart';

class ZimmetlerTab extends StatelessWidget {
  ZimmetlerTab({super.key});

  final ZimmetController zimmetController = Get.find<ZimmetController>();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Arama Alanı
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            onChanged: (val) => zimmetController.aramaMetni.value = val,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: 'Personel adı, sicil, cihaz kodu...',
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

        // Zimmet Listesi
        Expanded(
          child: Obx(() {
            if (zimmetController.isLoading.value) {
              return const Center(child: CircularProgressIndicator(color: AppColors.celikelGold));
            }
            
            final liste = zimmetController.filtrelenmisZimmetlerListesi;
            if (liste.isEmpty) {
              return const Center(
                child: Text('Zimmet kaydı bulunamadı.', style: TextStyle(color: AppColors.textHint)),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: liste.length,
              itemBuilder: (context, index) {
                final zimmet = liste[index];
                final personel = zimmet['tbl_kullanici'] ?? {};
                final cihaz = zimmet['tbl_cihaz'] ?? {};
                
                final perAd = personel['ad_soyad'] ?? 'Bilinmiyor';
                final sicil = personel['sicil_no'] ?? '-';
                final cihazKod = cihaz['cihaz_kodu'] ?? '-';
                final marka = cihaz['marka_model'] ?? '-';
                final durumRaw = zimmet['durum'] ?? 'Belirsiz';
                final durumMetni = durumRaw == 'Pasif' ? 'İade Alındı' : durumRaw;

                String tarihStr = 'Tarih Yok';
                if (zimmet['verilis_tarihi'] != null) {
                  try {
                    final dt = DateTime.parse(zimmet['verilis_tarihi']).toLocal();
                    tarihStr = DateFormat('dd.MM.yyyy HH:mm').format(dt);
                  } catch (_) {}
                }

                Color durumRengi = durumRaw == 'Aktif' ? Colors.blue : AppColors.textHint;

                return Card(
                  color: AppColors.bgCard,
                  margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(16),
                    leading: CircleAvatar(
                      backgroundColor: durumRengi.withValues(alpha: 0.2),
                      child: Icon(durumRaw == 'Aktif' ? Icons.assignment_ind_rounded : Icons.assignment_return_rounded, color: durumRengi),
                    ),
                    title: Text(
                      '$perAd ($sicil)',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Cihaz: $cihazKod - $marka', style: const TextStyle(color: AppColors.textHint, fontSize: 12)),
                          const SizedBox(height: 4),
                          Text('Tarih: $tarihStr | Durum: $durumMetni', style: TextStyle(color: durumRengi, fontSize: 12, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          }),
        ),
      ],
    );
  }
}
