import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class ZimmetlerimScreen extends StatefulWidget {
  final Map<String, dynamic> kullanici;

  const ZimmetlerimScreen({super.key, required this.kullanici});

  @override
  State<ZimmetlerimScreen> createState() => _ZimmetlerimScreenState();
}

class _ZimmetlerimScreenState extends State<ZimmetlerimScreen> {
  List<Map<String, dynamic>> _benimCihazlarim = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    // Build tamamlandıktan sonra veri çek
    WidgetsBinding.instance.addPostFrameCallback((_) => _zimmetleriGetir());
  }

  /// Supabase üzerinden, giriş yapmış personele ait aktif zimmet kayıtlarını
  /// cihaz detayları (tbl_cihaz join) ile birlikte çeker.
  Future<void> _zimmetleriGetir() async {
    try {
      // Supabase Query: tbl_zimmet tablosundan, kullanici_id'si eşleşen
      // ve durumu 'Aktif' olan kayıtları cihaz bilgileriyle birlikte getir.
      final response = await Supabase.instance.client
          .from('tbl_zimmet')
          .select('*, tbl_cihaz(*)')
          .eq('kullanici_id', widget.kullanici['kullanici_id'])
          .eq('durum', 'Aktif')
          .order('verilis_tarihi', ascending: false); // En yeni zimmetten en eskiye sırala

      if (mounted) {
        setState(() {
          _benimCihazlarim = List<Map<String, dynamic>>.from(response);
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Hata oluştu: $e')),
        );
      }
    }
  }

  // İkon metnine göre IconData döndüren yardımcı metod
  IconData _getIconData(String iconName) {
    switch (iconName) {
      case 'laptop_mac':
        return Icons.laptop_mac_rounded;
      case 'mouse':
        return Icons.mouse_rounded;
      case 'monitor':
        return Icons.monitor_rounded;
      case 'smartphone':
        return Icons.smartphone_rounded;
      case 'keyboard':
        return Icons.keyboard_rounded;
      case 'print':
        return Icons.print_rounded;
      default:
        return Icons.devices_other_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgDark,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Üzerimdeki Cihazlar',
          style: TextStyle(
            fontFamily: 'Inter',
            color: AppColors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: AppColors.celikelGold, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Stack(
        children: [
          // Arka plan efekti
          const Positioned.fill(child: AnimatedParticleBackground()),
          
          _isLoading
              ? const Center(
                  child: CircularProgressIndicator(
                      color: AppColors.celikelGold))
              : _benimCihazlarim.isEmpty
                  ? _buildEmptyState()
                  : _buildListView(),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.celikelDark,
              border: Border.all(
                  color: AppColors.celikelGold.withValues(alpha: 0.2)),
            ),
            child: const Icon(Icons.inventory_2_outlined,
                size: 64, color: AppColors.textHint),
          ),
          const SizedBox(height: 24),
          const Text(
            'Zimmet Bulunamadı',
            style: TextStyle(
                fontFamily: 'Inter',
                color: AppColors.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          const Text(
            'Üzerinize kayıtlı herhangi bir cihaz görünmüyor.',
            style: TextStyle(
                fontFamily: 'Inter',
                color: AppColors.textSecondary,
                fontSize: 14),
          ),
        ],
      ),
    );
  }

  Widget _buildListView() {
    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
      itemCount: _benimCihazlarim.length,
      itemBuilder: (context, index) {
        final zimmet = _benimCihazlarim[index];
        final cihaz = zimmet['tbl_cihaz'] ?? {};
        // İkon bilgisini MockData'da 'ikon' olarak tutmuştuk, DB'de tbl_cihaz'da tutmuyoruz.
        // Kategori id'sine göre ikon belirleyebiliriz veya basitçe varsayılan ikon verebiliriz.
        final ikonData = _getIconData(cihaz['kategori_id'] == 1 ? 'laptop_mac' : 'devices_other_rounded');

        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.bgCard,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.celikelGold.withValues(alpha: 0.15),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.25),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  // İkon Alanı
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: AppColors.celikelDarkest,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.celikelDark,
                      ),
                    ),
                    child: Icon(
                      ikonData,
                      color: AppColors.celikelGold,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 16),
                  
                  // Detaylar
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Başlık ve Durum
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                '${cihaz['marka_model'] ?? cihaz['cihaz_kodu']}',
                                style: const TextStyle(
                                  fontFamily: 'Inter',
                                  color: AppColors.textPrimary,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.success.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                    color: AppColors.success
                                        .withValues(alpha: 0.3)),
                              ),
                              child: const Text(
                                'Aktif',
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  color: AppColors.success,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        
                        // Kod
                        Row(
                          children: [
                            const Icon(Icons.qr_code_2_rounded,
                                size: 14, color: AppColors.textHint),
                            const SizedBox(width: 6),
                            Text(
                              cihaz['cihaz_kodu'] ?? '-',
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                color: AppColors.textSecondary,
                                fontSize: 13,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        
                        // Tarih
                        Row(
                          children: [
                            const Icon(Icons.calendar_today_rounded,
                                size: 14, color: AppColors.textHint),
                            const SizedBox(width: 6),
                            Text(
                              'Veriliş: ${(zimmet['verilis_tarihi'] as String?)?.split('T').first ?? '-'}',
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                color: AppColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
