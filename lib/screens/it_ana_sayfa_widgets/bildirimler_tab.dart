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
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _yeniBildirimGonder(context),
        backgroundColor: AppColors.celikelGold,
        icon: const Icon(Icons.send_rounded, color: AppColors.celikelDarkest),
        label: const Text('Yeni Bildirim', style: TextStyle(color: AppColors.celikelDarkest, fontWeight: FontWeight.bold)),
      ),
      body: Obx(() {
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
    }),
    );
  }

  void _yeniBildirimGonder(BuildContext context) {
    final baslikCtrl = TextEditingController();
    final icerikCtrl = TextEditingController();
    String seciliHedef = 'personel';
    bool isLoading = false;

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.bgCard,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom,
                left: 20, right: 20, top: 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Yeni Bildirim Gönder', style: TextStyle(color: AppColors.celikelGold, fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: seciliHedef,
                    dropdownColor: AppColors.bgCard,
                    style: const TextStyle(color: Colors.white, fontFamily: 'Inter'),
                    decoration: const InputDecoration(
                      labelText: 'Kime Gönderilecek?',
                      labelStyle: TextStyle(color: AppColors.textHint),
                      filled: true, fillColor: AppColors.bgInput,
                    ),
                    items: const [
                      DropdownMenuItem(value: 'personel', child: Text('Sadece Personellere (Normal)')),
                      DropdownMenuItem(value: 'it', child: Text('Sadece IT Yetkililerine')),
                      DropdownMenuItem(value: 'hepsi', child: Text('Herkese (Tüm Kullanıcılar)')),
                    ],
                    onChanged: (val) {
                      if (val != null) setState(() => seciliHedef = val);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: baslikCtrl,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      labelText: 'Bildirim Başlığı',
                      labelStyle: TextStyle(color: AppColors.textHint),
                      filled: true, fillColor: AppColors.bgInput,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: icerikCtrl,
                    maxLines: 3,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      labelText: 'Bildirim İçeriği',
                      labelStyle: TextStyle(color: AppColors.textHint),
                      filled: true, fillColor: AppColors.bgInput,
                    ),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: isLoading ? null : () async {
                      if (baslikCtrl.text.isEmpty || icerikCtrl.text.isEmpty) {
                        Get.snackbar('Hata', 'Lütfen başlık ve içerik giriniz', backgroundColor: AppColors.error, colorText: Colors.white);
                        return;
                      }
                      setState(() => isLoading = true);
                      
                      bool basarili = await bildirimController.bildirimGonder(
                        baslik: baslikCtrl.text.trim(),
                        icerik: icerikCtrl.text.trim(),
                        hedefKitle: seciliHedef,
                      );
                      
                      setState(() => isLoading = false);
                      
                      if (basarili) {
                        Navigator.pop(ctx);
                        String kimeStr = seciliHedef == 'personel' ? 'Personellere' : (seciliHedef == 'it' ? 'IT Yetkililerine' : 'Herkese');
                        Get.snackbar('Başarılı', 'Bildirim $kimeStr gönderildi', backgroundColor: AppColors.success, colorText: Colors.white);
                      }
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.celikelGold, padding: const EdgeInsets.symmetric(vertical: 16)),
                    child: isLoading 
                      ? const CircularProgressIndicator(color: AppColors.celikelDarkest)
                      : const Text('Gönder', style: TextStyle(color: AppColors.celikelDarkest, fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            );
          }
        );
      },
    );
  }
}
