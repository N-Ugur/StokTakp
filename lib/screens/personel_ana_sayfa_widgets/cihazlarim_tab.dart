import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../theme/app_theme.dart';
import '../../../controllers/personel_controller.dart';
import 'package:intl/intl.dart';

class CihazlarimTab extends StatelessWidget {
  CihazlarimTab({super.key});

  final PersonelController personelController = Get.find<PersonelController>();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Arama Alanı
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            onChanged: (val) => personelController.aramaMetni.value = val,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: 'Cihaz adı veya koduna göre ara...',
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
            if (personelController.isLoading.value) {
              return const Center(child: CircularProgressIndicator(color: AppColors.celikelGold));
            }
            
            final liste = personelController.cihazlarimFiltered;
            if (liste.isEmpty) {
              return const Center(
                child: Text('Üzerinizde aktif cihaz bulunamadı.', style: TextStyle(color: AppColors.textHint)),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: liste.length,
              itemBuilder: (context, index) {
                final zimmet = liste[index];
                final cihaz = zimmet['tbl_cihaz'] ?? {};
                
                final markaModel = cihaz['marka_model'] ?? 'Bilinmiyor';
                final kod = cihaz['cihaz_kodu'] ?? '-';
                final aciklama = zimmet['aciklama'] ?? '';

                String tarihStr = 'Tarih Yok';
                if (zimmet['verilis_tarihi'] != null) {
                  try {
                    final dt = DateTime.parse(zimmet['verilis_tarihi']).toLocal();
                    tarihStr = DateFormat('dd.MM.yyyy HH:mm').format(dt);
                  } catch (_) {}
                }

                return Card(
                  color: AppColors.bgCard,
                  margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: AppColors.celikelGold.withValues(alpha: 0.2)),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(16),
                    leading: CircleAvatar(
                      backgroundColor: Colors.blue.withValues(alpha: 0.2),
                      child: const Icon(Icons.computer_rounded, color: Colors.blue),
                    ),
                    title: Text(
                      markaModel,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Kod: $kod', style: const TextStyle(color: AppColors.textHint, fontSize: 13)),
                          const SizedBox(height: 4),
                          Text('Veriliş: $tarihStr', style: const TextStyle(color: AppColors.textHint, fontSize: 12)),
                          if (aciklama.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text('Not: $aciklama', style: const TextStyle(color: AppColors.celikelGold, fontSize: 12)),
                          ]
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
