import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:excel/excel.dart' hide Border;

/// IT Yetkili Kullanıcılarının diğer sistem kullanıcılarını (IT Yetkilisi veya Normal Personel)
/// yönetebilmesini sağlayan ekran.
class KullaniciYonetimScreen extends StatefulWidget {
  /// Giriş yapan aktif kullanıcının bilgileri (kendisini listede silmesini engellemek için kullanılır)
  final Map<String, dynamic> kullanici;

  const KullaniciYonetimScreen({super.key, required this.kullanici});

  @override
  State<KullaniciYonetimScreen> createState() => _KullaniciYonetimScreenState();
}

class _KullaniciYonetimScreenState extends State<KullaniciYonetimScreen>
    with SingleTickerProviderStateMixin {
  List<Map<String, dynamic>> _kullanicilar = [];
  List<Map<String, dynamic>> _roller = [];
  bool _isLoading = true;

  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _verileriGetir();

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOut),
    );
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  /// Supabase üzerinden tüm kullanıcıları (`tbl_kullanici`) ve rolleri (`tbl_rol`) çeker.
  Future<void> _verileriGetir() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      final client = Supabase.instance.client;

      // Kullanıcıları ve rolleri eş zamanlı sorgula
      final results = await Future.wait([
        client.from('tbl_kullanici').select('*, tbl_rol(*)').order('ad_soyad'),
        client.from('tbl_rol').select('*').order('rol_id'),
      ]);

      if (mounted) {
        setState(() {
          _kullanicilar = List<Map<String, dynamic>>.from(results[0]);
          _roller = List<Map<String, dynamic>>.from(results[1]);
          
          // Eğer veritabanından roller boş gelirse yedek şema koy
          if (_roller.isEmpty) {
            _roller = [
              {'rol_id': 1, 'rol_adi': 'IT Yetkilisi'},
              {'rol_id': 2, 'rol_adi': 'Normal Personel'}
            ];
          }
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Veriler yüklenirken hata oluştu: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  /// Excel dosyasından toplu kullanıcı aktarımı gerçekleştiren fonksiyon.
  Future<void> _topluKullaniciEkleExcel() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['xlsx', 'xls'],
      );

      if (result == null || result.files.isEmpty) {
        return; // Seçim iptal edildi
      }

      // Yükleme ekranı (Loader Dialog) göster
      if (!mounted) return;
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => const PopScope(
          canPop: false,
          child: AlertDialog(
            backgroundColor: AppColors.bgCard,
            content: Row(
              children: [
                CircularProgressIndicator(color: AppColors.celikelGold),
                SizedBox(width: 20),
                Expanded(
                  child: Text(
                    'Excel dosyası çözümleniyor ve kullanıcılar veritabanına aktarılıyor, lütfen bekleyin...',
                    style: TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      final fileBytes = result.files.single.bytes;
      Excel? excel;
      if (fileBytes != null) {
        excel = Excel.decodeBytes(fileBytes);
      } else {
        final filePath = result.files.single.path;
        if (filePath != null) {
          final file = File(filePath);
          final bytes = file.readAsBytesSync();
          excel = Excel.decodeBytes(bytes);
        }
      }

      if (excel == null) {
        throw Exception('Excel dosyası okunamadı veya formatı geçersiz.');
      }

      int totalRows = 0;
      int successCount = 0;
      int existCount = 0;
      int errorCount = 0;

      final client = Supabase.instance.client;
      final existingSicils = _kullanicilar
          .map((u) => u['sicil_no'].toString().trim().toLowerCase())
          .toSet();

      for (var table in excel.tables.keys) {
        var sheet = excel.tables[table];
        if (sheet == null) continue;

        for (int i = 0; i < sheet.rows.length; i++) {
          final row = sheet.rows[i];
          if (row.isEmpty) continue;

          // Yardımcı fonksiyon: Sayısal alanlar (.0 ile biten) için temizleme yap
          String cleanExcelVal(String val) {
            val = val.trim();
            if (val.endsWith('.0')) {
              final beforeDot = val.substring(0, val.length - 2);
              if (RegExp(r'^\d+$').hasMatch(beforeDot)) {
                return beforeDot;
              }
            }
            return val;
          }

          // Excel hücre verileri parsing:
          final val0 = row[0]?.value?.toString() ?? '';
          final val1 = row.length > 1 ? (row[1]?.value?.toString() ?? '') : '';

          // İlk satır başlık kelimeleri içeriyorsa atla
          if (i == 0 && (val0.toLowerCase().contains('sicil') || val1.toLowerCase().contains('ad') || val1.toLowerCase().contains('name') || val0.toLowerCase().contains('no'))) {
            continue;
          }

          totalRows++;

          final sicilNo = cleanExcelVal(val0);
          final adSoyad = val1.trim();
          final rolText = row.length > 2 ? (row[2]?.value?.toString() ?? '').trim().toLowerCase() : '';
          final sifreRaw = row.length > 3 ? (row[3]?.value?.toString() ?? '') : '';
          final sifre = cleanExcelVal(sifreRaw);

          if (adSoyad.isEmpty || sicilNo.isEmpty) {
            errorCount++;
            continue;
          }

          // Çift kayıt engelleme
          if (existingSicils.contains(sicilNo.toLowerCase())) {
            existCount++;
            continue;
          }

          // Rol tespiti
          int rolId = 2; // Varsayılan: Normal Personel
          final cleanRol = cleanExcelVal(rolText);
          if (cleanRol == '1' || cleanRol.contains('it') || cleanRol.contains('admin') || cleanRol.contains('yetkili') || cleanRol.contains('yönetici')) {
            rolId = 1; // IT Yetkilisi
          }

          try {
            final defaultSifre = sifre.isNotEmpty ? sifre : '12345';
            
            await client.from('tbl_kullanici').insert({
              'ad_soyad': adSoyad,
              'sicil_no': sicilNo,
              'sifre': defaultSifre,
              'rol_id': rolId,
            });

            successCount++;
            existingSicils.add(sicilNo.toLowerCase()); // local listeye ekle
          } catch (e) {
            debugPrint('Toplu ekleme satır hatası ($sicilNo): $e');
            errorCount++;
          }
        }
      }

      if (mounted) {
        Navigator.pop(context); // Loader'ı kapat
        _verileriGetir(); // Listeyi yenile

        // Detaylı Rapor Penceresi
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: AppColors.bgCard,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: AppColors.celikelGold.withValues(alpha: 0.2)),
            ),
            title: const Text(
              'Excel Toplu Kullanıcı Ekleme',
              style: TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary, fontWeight: FontWeight.bold),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Excel dosyasındaki kullanıcı verileri başarıyla işlendi. Sonuç raporu aşağıdadır:',
                  style: TextStyle(fontFamily: 'Inter', color: AppColors.textSecondary, fontSize: 13, height: 1.4),
                ),
                const SizedBox(height: 20),
                _buildReportLine('Toplam Okunan Satır:', '$totalRows'),
                _buildReportLine('Başarıyla Eklenen:', '$successCount', color: AppColors.success),
                _buildReportLine('Mevcut Olan (Atlanan):', '$existCount', color: AppColors.celikelGold),
                _buildReportLine('Hatalı/Eksik Satırlar:', '$errorCount', color: AppColors.error),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Tamam', style: TextStyle(fontFamily: 'Inter', color: AppColors.celikelGold, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context); // Dialog açıksa kapat
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Dosya işlenirken hata oluştu: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Widget _buildReportLine(String label, String value, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontFamily: 'Inter', color: AppColors.textSecondary, fontSize: 13)),
          Text(
            value,
            style: TextStyle(
              fontFamily: 'Inter',
              color: color ?? AppColors.textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  /// Bir kullanıcıyı veritabanından silen fonksiyon.
  Future<void> _kullaniciSil(Map<String, dynamic> hedefKullanici) async {
    try {
      final client = Supabase.instance.client;
      final hedefId = hedefKullanici['kullanici_id'];

      // İlişkili tüm geçmiş kayıtları sırayla temizle (Yabancı anahtar kısıtlamalarını aşmak için)
      try {
        await client.from('tbl_ariza_takip').delete().eq('kullanici_id', hedefId);
      } catch (e) {
        debugPrint('Arıza takip temizleme hatası: $e');
      }

      try {
        await client.from('tbl_islem_gecmisi').delete().eq('kullanici_id', hedefId);
      } catch (e) {
        debugPrint('İşlem geçmişi (kullanıcı) temizleme hatası: $e');
      }

      try {
        await client.from('tbl_islem_gecmisi').delete().eq('islem_yapan_id', hedefId);
      } catch (e) {
        debugPrint('İşlem geçmişi (yapan) temizleme hatası: $e');
      }

      try {
        await client.from('tbl_zimmet').delete().eq('kullanici_id', hedefId);
      } catch (e) {
        debugPrint('Zimmet geçmişi temizleme hatası: $e');
      }

      // Silme işlemini yap
      await client.from('tbl_kullanici').delete().eq('kullanici_id', hedefId);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle_outline, color: AppColors.success),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '${hedefKullanici['ad_soyad']} isimli kullanıcı ve ilişkili geçmiş kayıtları başarıyla silindi.',
                    style: const TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary),
                  ),
                ),
              ],
            ),
            backgroundColor: AppColors.bgCard,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
              side: BorderSide(color: AppColors.success.withValues(alpha: 0.5)),
            ),
          ),
        );
        // Listeyi yeniden yükle
        _verileriGetir();
      }
    } catch (e) {
      if (mounted) {
        String hataMesaji = 'Kullanıcı silinirken hata oluştu: $e';
        // Yabancı anahtar kısıtlaması hatası kontrolü (kullanıcıya zimmetli cihaz varsa)
        if (e.toString().contains('foreign key') || e.toString().contains('violates foreign key constraint')) {
          hataMesaji = 'Bu kullanıcı silinemez. Üzerinde aktif zimmetli cihaz veya işlem geçmişi bulunmaktadır.';
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(hataMesaji, style: const TextStyle(fontFamily: 'Inter')),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  /// Silme işleminden önce kullanıcının üzerindeki aktif zimmetli cihazları sorgular
  /// ve ardından onay penceresini açar.
  void _onSilmeTiklandi(Map<String, dynamic> hedefKullanici) async {
    // Arama yükleniyor göstergesi
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const Center(
        child: CircularProgressIndicator(color: AppColors.celikelGold),
      ),
    );

    List<Map<String, dynamic>> aktifZimmetler = [];
    try {
      final client = Supabase.instance.client;
      final response = await client
          .from('tbl_zimmet')
          .select('*, tbl_cihaz(*)')
          .eq('kullanici_id', hedefKullanici['kullanici_id'])
          .eq('durum', 'Aktif');
      
      aktifZimmetler = List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Zimmet kontrolü hatası: $e');
    }

    if (mounted) {
      Navigator.pop(context); // Yükleniyor spinner'ını kapat
      _silmeOnayDialog(hedefKullanici, aktifZimmetler);
    }
  }

  /// Kullanıcıyı silmeden önce onay isteyen ve varsa üzerindeki zimmetli cihazları listeyen dialog.
  void _silmeOnayDialog(Map<String, dynamic> hedefKullanici, List<Map<String, dynamic>> aktifZimmetler) {
    final hasZimmet = aktifZimmetler.isNotEmpty;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.bgCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: hasZimmet 
                ? AppColors.error.withValues(alpha: 0.4) 
                : AppColors.celikelGold.withValues(alpha: 0.2),
            width: 1.5,
          ),
        ),
        title: Row(
          children: [
            Icon(
              hasZimmet ? Icons.warning_amber_rounded : Icons.person_remove_outlined,
              color: hasZimmet ? AppColors.error : AppColors.celikelGold,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                hasZimmet ? 'Kullanıcı Silinemez!' : 'Kullanıcıyı Sil',
                style: const TextStyle(
                  fontFamily: 'Inter',
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                  fontSize: 17,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${hedefKullanici['ad_soyad']} (Sicil: ${hedefKullanici['sicil_no']}) isimli kullanıcıyı sistemden silmek istediğinize emin misiniz?',
              style: const TextStyle(
                fontFamily: 'Inter',
                color: AppColors.textSecondary,
                fontSize: 14,
              ),
            ),
            if (hasZimmet) ...[
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.error.withValues(alpha: 0.25)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Kullanıcının Üzerindeki Aktif Cihazlar:',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        color: AppColors.error,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...aktifZimmetler.map((z) {
                      final cihaz = z['tbl_cihaz'] ?? {};
                      final markaModel = cihaz['marka_model'] ?? 'Bilinmeyen Cihaz';
                      final kod = cihaz['cihaz_kodu'] ?? '—';
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          children: [
                            const Icon(Icons.qr_code_2_rounded, color: AppColors.textSecondary, size: 14),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                '$markaModel ($kod)',
                                style: const TextStyle(
                                  fontFamily: 'Inter',
                                  color: AppColors.textPrimary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                    const SizedBox(height: 8),
                    const Text(
                      'Lütfen kullanıcıyı silmeden önce bu cihazları "İade / Arıza Al" ekranından depoya iade alın.',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        color: AppColors.textSecondary,
                        fontSize: 11,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              const SizedBox(height: 12),
              const Text(
                'Bu işlem geri alınamaz.',
                style: TextStyle(
                  fontFamily: 'Inter',
                  color: AppColors.textHint,
                  fontSize: 12,
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              hasZimmet ? 'Kapat' : 'İptal',
              style: const TextStyle(fontFamily: 'Inter', color: AppColors.textSecondary),
            ),
          ),
          if (!hasZimmet)
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                _kullaniciSil(hedefKullanici);
              },
              child: const Text(
                'Sil',
                style: TextStyle(
                  fontFamily: 'Inter',
                  color: AppColors.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Yeni kullanıcı ekleme formunun gösterildiği alt panel (Bottom Sheet).
  void _yeniKullaniciEklePanel() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return _YeniKullaniciFormPanel(
          roller: _roller,
          mevcutKullanicilar: _kullanicilar,
          onKullaniciEklendi: () {
            Navigator.pop(context);
            _verileriGetir();
          },
        );
      },
    );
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
          'Kullanıcı Yönetimi',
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
        actions: [
          IconButton(
            tooltip: "Excel'den Toplu Ekle",
            icon: const Icon(Icons.upload_file_rounded, color: AppColors.celikelGold),
            onPressed: _topluKullaniciEkleExcel,
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: AppColors.celikelGold),
            onPressed: _verileriGetir,
          ),
        ],
      ),
      body: Stack(
        children: [
          const Positioned.fill(child: AnimatedParticleBackground()),
          _isLoading
              ? const Center(child: CircularProgressIndicator(color: AppColors.celikelGold))
              : SafeArea(
                  child: FadeTransition(
                    opacity: _fadeAnim,
                    child: _kullanicilar.isEmpty
                        ? const Center(
                            child: Text(
                              'Kayıtlı kullanıcı bulunamadı.',
                              style: TextStyle(fontFamily: 'Inter', color: AppColors.textSecondary),
                            ),
                          )
                        : ListView.builder(
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(20, 12, 20, 90),
                            itemCount: _kullanicilar.length,
                            itemBuilder: (context, index) {
                              final user = _kullanicilar[index];
                              final isMe = user['kullanici_id'] == widget.kullanici['kullanici_id'];
                              final rolAdi = user['tbl_rol'] != null 
                                  ? user['tbl_rol']['rol_adi'] 
                                  : (user['rol_id'] == 1 ? 'IT Yetkilisi' : 'Normal Personel');
                              
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: AppColors.bgCard,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: isMe 
                                          ? AppColors.celikelGold.withValues(alpha: 0.35) 
                                          : AppColors.celikelGold.withValues(alpha: 0.1),
                                      width: 1,
                                    ),
                                  ),
                                  child: ListTile(
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                    leading: CircleAvatar(
                                      backgroundColor: isMe 
                                          ? AppColors.celikelGold.withValues(alpha: 0.2) 
                                          : AppColors.celikelDark,
                                      child: Icon(
                                        user['rol_id'] == 1 
                                            ? Icons.admin_panel_settings_outlined 
                                            : Icons.person_outline_rounded,
                                        color: isMe ? AppColors.celikelGold : AppColors.textPrimary,
                                      ),
                                    ),
                                    title: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            user['ad_soyad'],
                                            style: const TextStyle(
                                              fontFamily: 'Inter',
                                              color: AppColors.textPrimary,
                                              fontSize: 15,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                        if (isMe)
                                          Container(
                                            margin: const EdgeInsets.only(left: 8),
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: AppColors.celikelGold.withValues(alpha: 0.15),
                                              borderRadius: BorderRadius.circular(6),
                                              border: Border.all(color: AppColors.celikelGold.withValues(alpha: 0.3)),
                                            ),
                                            child: const Text(
                                              'SİZ',
                                              style: TextStyle(
                                                fontFamily: 'Inter',
                                                color: AppColors.celikelGold,
                                                fontSize: 9,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    subtitle: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const SizedBox(height: 4),
                                        Text(
                                          'Sicil No: ${user['sicil_no']}',
                                          style: const TextStyle(
                                            fontFamily: 'Inter',
                                            color: AppColors.textSecondary,
                                            fontSize: 12,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          'Rol: $rolAdi',
                                          style: TextStyle(
                                            fontFamily: 'Inter',
                                            color: user['rol_id'] == 1 
                                                ? AppColors.celikelGoldLight 
                                                : AppColors.textHint,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                    trailing: isMe
                                        ? null // Kendisini silemez
                                        : IconButton(
                                            icon: const Icon(
                                              Icons.delete_outline_rounded,
                                              color: AppColors.error,
                                            ),
                                            onPressed: () => _onSilmeTiklandi(user),
                                          ),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.celikelGold,
        foregroundColor: AppColors.celikelDarkest,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: 6,
        onPressed: _yeniKullaniciEklePanel,
        child: const Icon(Icons.add_rounded, size: 28),
      ),
    );
  }
}

/// Yeni kullanıcı ekleme form paneli
class _YeniKullaniciFormPanel extends StatefulWidget {
  final List<Map<String, dynamic>> roller;
  final List<Map<String, dynamic>> mevcutKullanicilar;
  final VoidCallback onKullaniciEklendi;

  const _YeniKullaniciFormPanel({
    required this.roller,
    required this.mevcutKullanicilar,
    required this.onKullaniciEklendi,
  });

  @override
  State<_YeniKullaniciFormPanel> createState() => _YeniKullaniciFormPanelState();
}

class _YeniKullaniciFormPanelState extends State<_YeniKullaniciFormPanel> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _adSoyadController = TextEditingController();
  final TextEditingController _sicilController = TextEditingController();
  final TextEditingController _sifreController = TextEditingController();

  Map<String, dynamic>? _secilenRol;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    if (widget.roller.isNotEmpty) {
      // Varsayılan rolü "Normal Personel" yapmaya çalış, yoksa ilkini seç
      final normalPersonel = widget.roller.firstWhere(
        (rol) => rol['rol_id'] == 2,
        orElse: () => widget.roller.first,
      );
      _secilenRol = normalPersonel;
    }
  }

  @override
  void dispose() {
    _adSoyadController.dispose();
    _sicilController.dispose();
    _sifreController.dispose();
    super.dispose();
  }

  /// Formu doğrulayıp yeni kullanıcıyı Supabase'e ekleyen asenkron metot.
  void _kaydet() async {
    if (_formKey.currentState!.validate()) {
      if (_secilenRol == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Lütfen bir rol seçin.'),
            backgroundColor: AppColors.error,
          ),
        );
        return;
      }

      final sicil = _sicilController.text.trim();

      // Sicil Numarasının eşsiz olup olmadığını yerel listede kontrol et (Hızlı UX için)
      final sicilVarMi = widget.mevcutKullanicilar.any(
        (u) => u['sicil_no'].toString().trim().toLowerCase() == sicil.toLowerCase(),
      );

      if (sicilVarMi) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Bu sicil numarasına sahip bir kullanıcı zaten kayıtlı.'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }

      setState(() => _isSubmitting = true);

      final adSoyad = _adSoyadController.text.trim();
      final sifre = _sifreController.text.trim();

      try {
        final client = Supabase.instance.client;

        // Çift kontrol: Supabase'den de sicil no sorgula
        final dbMevcut = await client
            .from('tbl_kullanici')
            .select('kullanici_id')
            .eq('sicil_no', sicil)
            .maybeSingle();

        if (dbMevcut != null) {
          throw Exception('Bu sicil numarası veritabanında zaten kayıtlı.');
        }

        // Kullanıcıyı ekle
        await client.from('tbl_kullanici').insert({
          'ad_soyad': adSoyad,
          'sicil_no': sicil,
          'sifre': sifre,
          'rol_id': _secilenRol!['rol_id'],
        });

        widget.onKullaniciEklendi();
      } catch (e) {
        if (mounted) {
          setState(() => _isSubmitting = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Kullanıcı eklenirken hata: $e', style: const TextStyle(fontFamily: 'Inter')),
              backgroundColor: AppColors.error,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Klavye açıldığında formun yukarı kaymasını sağlamak için padding ayarı
    final bottomPadding = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.bgDark,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black54,
            blurRadius: 20,
            offset: Offset(0, -5),
          ),
        ],
      ),
      padding: EdgeInsets.fromLTRB(24, 20, 24, 24 + bottomPadding),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Üst Sürükleme Çizgisi
              Center(
                child: Container(
                  width: 48,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.textHint.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              
              // Başlık
              const Text(
                'Yeni Kullanıcı Hesabı Ekle',
                style: TextStyle(
                  fontFamily: 'Inter',
                  color: AppColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 24),

              // Ad Soyad Girişi
              CustomTextField(
                controller: _adSoyadController,
                label: 'Ad Soyad',
                hint: 'Örn: Ahmet Yılmaz',
                prefixIcon: Icons.person_outline_rounded,
                textInputAction: TextInputAction.next,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Lütfen ad soyad bilgisini girin';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),

              // Sicil No Girişi
              CustomTextField(
                controller: _sicilController,
                label: 'Sicil Numarası',
                hint: 'Örn: 10423',
                prefixIcon: Icons.badge_outlined,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Lütfen sicil numarasını girin';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),

              // Şifre Girişi
              CustomTextField(
                controller: _sifreController,
                label: 'Şifre',
                hint: 'Hesap giriş şifresi',
                prefixIcon: Icons.lock_outline_rounded,
                isPassword: true,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _kaydet(),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Lütfen şifre girin';
                  }
                  if (value.trim().length < 4) {
                    return 'Şifre en az 4 karakter olmalıdır';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),

              // Rol Seçim Dropdown
              const Text(
                'Hesap Rolü Yetkilendirmesi',
                style: TextStyle(
                  fontFamily: 'Inter',
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.0,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                height: 56,
                decoration: BoxDecoration(
                  color: AppColors.bgInput,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF1E4A5E), width: 1),
                ),
                alignment: Alignment.center,
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<Map<String, dynamic>>(
                    value: _secilenRol,
                    isExpanded: true,
                    dropdownColor: AppColors.bgCard,
                    icon: const Padding(
                      padding: EdgeInsets.only(right: 16),
                      child: Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.textHint),
                    ),
                    items: widget.roller.map((rol) {
                      return DropdownMenuItem<Map<String, dynamic>>(
                        value: rol,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Text(
                            rol['rol_adi'],
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              color: AppColors.textPrimary,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() => _secilenRol = value);
                    },
                  ),
                ),
              ),
              const SizedBox(height: 32),

              // Kaydet Butonu
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _kaydet,
                  style: ElevatedButton.styleFrom(
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Ink(
                    decoration: BoxDecoration(
                      gradient: AppColors.buttonGradient,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Container(
                      alignment: Alignment.center,
                      child: _isSubmitting
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                color: AppColors.celikelDarkest,
                                strokeWidth: 3,
                              ),
                            )
                          : const Text(
                              'KULLANICIYI KAYDET',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColors.celikelDarkest,
                                letterSpacing: 1.2,
                              ),
                            ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
