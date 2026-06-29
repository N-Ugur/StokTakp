import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/auth_controller.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:excel/excel.dart' hide Border;
import 'package:file_picker/file_picker.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

/// IT İşlem Geçmişi (Audit Logs) Ekranı.
/// Sistemdeki zimmet, iade, arıza ve stok ekleme hareketlerini listeler ve Excel çıktısı sunar.
class IslemGecmisiScreen extends StatefulWidget {
  const IslemGecmisiScreen({super.key});

  @override
  State<IslemGecmisiScreen> createState() => _IslemGecmisiScreenState();
}

class _IslemGecmisiScreenState extends State<IslemGecmisiScreen> {
  List<Map<String, dynamic>> _loglar = [];
  List<Map<String, dynamic>> _filtrelenmisLoglar = [];
  bool _isLoading = true;
  bool _isExporting = false;

  final TextEditingController _aramaController = TextEditingController();
  String _seciliFiltre = 'Tümü'; // Tümü, STOK_EKLE, ZIMMET, IADE, ARIZA

  @override
  void initState() {
    super.initState();
    _loglariYukle();
  }

  @override
  void dispose() {
    _aramaController.dispose();
    super.dispose();
  }

  /// Supabase üzerinden tüm işlem geçmişi loglarını ilişkileriyle birlikte asenkron çeker.
  Future<void> _loglariYukle() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      final client = Supabase.instance.client;
      
      // Çift ilişkiyi (personel ve işlem yapan yetkili) explicit fkey belirterek JOIN'liyoruz.
      var query = client
          .from('tbl_islem_gecmisi')
          .select('*, tbl_cihaz(*), kullanici:tbl_kullanici!tbl_islem_gecmisi_kullanici_id_fkey(*), islem_yapan:tbl_kullanici!tbl_islem_gecmisi_islem_yapan_id_fkey(*)');

      // Eğer sayfaya bir personel ID parametresi geldiyse (Personel Profilinden), sadece o kişinin kayıtlarını filtrele
      final args = Get.arguments;
      if (args != null && args is Map<String, dynamic> && args['personelId'] != null) {
        query = query.eq('kullanici_id', args['personelId']);
      }

      final response = await query.order('islem_tarihi', ascending: false);

      if (mounted) {
        setState(() {
          _loglar = List<Map<String, dynamic>>.from(response);
          _loglariFiltrele();
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('İşlem geçmişi yüklenirken hata: $e', style: const TextStyle(fontFamily: 'Inter')),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  /// Seçili filtre (Chip) ve arama metnine göre log listesini filtreler.
  void _loglariFiltrele() {
    final query = _aramaController.text.trim().toLowerCase();
    
    setState(() {
      _filtrelenmisLoglar = _loglar.where((log) {
        // 1. İşlem Tipi Filtresi
        if (_seciliFiltre != 'Tümü') {
          if (log['islem_tipi'] != _seciliFiltre) {
            return false;
          }
        }

        // 2. Arama Sorgusu Filtresi
        if (query.isEmpty) return true;

        final cihaz = log['tbl_cihaz'] ?? {};
        final personel = log['kullanici'] ?? {};
        final islemYapan = log['islem_yapan'] ?? {};

        final cihazKod = (cihaz['cihaz_kodu'] ?? '').toString().toLowerCase();
        final cihazModel = (cihaz['marka_model'] ?? '').toString().toLowerCase();
        final personelAd = (personel['ad_soyad'] ?? '').toString().toLowerCase();
        final personelSicil = (personel['sicil_no'] ?? '').toString().toLowerCase();
        final yapanAd = (islemYapan['ad_soyad'] ?? '').toString().toLowerCase();
        final islemTipiTr = _getIslemTipiAdi(log['islem_tipi']).toLowerCase();

        return cihazKod.contains(query) ||
            cihazModel.contains(query) ||
            personelAd.contains(query) ||
            personelSicil.contains(query) ||
            yapanAd.contains(query) ||
            islemTipiTr.contains(query);
      }).toList();
    });
  }

  /// İngilizce işlem tipini kullanıcı dostu Türkçe metne dönüştürür.
  String _getIslemTipiAdi(String? tip) {
    switch (tip) {
      case 'STOK_EKLE':
        return 'Stok Eklendi';
      case 'ZIMMET':
        return 'Zimmet Verildi';
      case 'IADE':
        return 'İade Alındı';
      case 'ARIZA':
        return 'Arıza/Hurdaya Ayrıldı';
      default:
        return tip ?? 'Bilinmeyen İşlem';
    }
  }

  /// Tarih verisini formatlar (Örn: 24.06.2026 09:30).
  String _formatTarih(String? tarihStr) {
    if (tarihStr == null || tarihStr.isEmpty) return '—';
    try {
      final dt = DateTime.parse(tarihStr).toLocal();
      final gun = dt.day.toString().padLeft(2, '0');
      final ay = dt.month.toString().padLeft(2, '0');
      final yil = dt.year;
      final saat = dt.hour.toString().padLeft(2, '0');
      final dakika = dt.minute.toString().padLeft(2, '0');
      return '$gun.$ay.$yil $saat:$dakika';
    } catch (e) {
      return tarihStr;
    }
  }

  /// İşlem tipine uygun renk ataması yapar.
  Color _getIslemColor(String? tip) {
    switch (tip) {
      case 'STOK_EKLE':
        return AppColors.success;
      case 'ZIMMET':
        return const Color(0xFF0288D1);
      case 'IADE':
        return const Color(0xFFEF6C00);
      case 'ARIZA':
        return AppColors.error;
      default:
        return AppColors.textHint;
    }
  }

  /// İşlem tipine uygun ikon ataması yapar.
  IconData _getIslemIcon(String? tip) {
    switch (tip) {
      case 'STOK_EKLE':
        return Icons.add_box_rounded;
      case 'ZIMMET':
        return Icons.assignment_ind_rounded;
      case 'IADE':
        return Icons.assignment_return_rounded;
      case 'ARIZA':
        return Icons.delete_forever_rounded;
      default:
        return Icons.history_rounded;
    }
  }

  /// Listelenen logları Excel (.xlsx) formatında dışa aktarır.
  Future<void> _excelDisaAktar() async {
    if (_filtrelenmisLoglar.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Aktarılacak veri bulunamadı.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() => _isExporting = true);

    try {
      var excel = Excel.createExcel();
      Sheet sheetObject = excel['Sheet1'];

      // Başlıkları ekleyelim
      sheetObject.appendRow([
        TextCellValue('İşlem ID'),
        TextCellValue('İşlem Tipi'),
        TextCellValue('İşlem Tarihi'),
        TextCellValue('Cihaz Kodu'),
        TextCellValue('Marka / Model'),
        TextCellValue('Zimmet Alan Personel'),
        TextCellValue('Zimmet Alan Sicil No'),
        TextCellValue('İşlemi Yapan Yetkili'),
      ]);

      // Satırları ekleyelim
      for (var log in _filtrelenmisLoglar) {
        final cihaz = log['tbl_cihaz'] ?? {};
        final personel = log['kullanici'] ?? {};
        final islemYapan = log['islem_yapan'] ?? {};

        sheetObject.appendRow([
          TextCellValue((log['islem_id'] ?? '').toString()),
          TextCellValue(_getIslemTipiAdi(log['islem_tipi'])),
          TextCellValue(_formatTarih(log['islem_tarihi'])),
          TextCellValue((cihaz['cihaz_kodu'] ?? '').toString()),
          TextCellValue((cihaz['marka_model'] ?? '').toString()),
          TextCellValue((personel['ad_soyad'] ?? '—').toString()),
          TextCellValue((personel['sicil_no'] ?? '—').toString()),
          TextCellValue((islemYapan['ad_soyad'] ?? '—').toString()),
        ]);
      }

      final bytes = Uint8List.fromList(excel.encode()!);

      // Windows ve Mobil platformlar için Dosya Kaydetme Penceresini Aç
      String? secilenYol = await FilePicker.platform.saveFile(
        dialogTitle: 'İşlem Geçmişi Raporunu Kaydet',
        fileName: 'islem_gecmisi_raporu.xlsx',
        type: FileType.custom,
        allowedExtensions: ['xlsx'],
        bytes: bytes,
      );

      if (secilenYol != null) {
        // Windows/Desktop'ta dosya yazmayı garantiye almak için manuel kayıt
        if (Platform.isWindows || Platform.isMacOS || Platform.isLinux) {
          if (!secilenYol.endsWith('.xlsx')) {
            secilenYol += '.xlsx';
          }
          final dosya = File(secilenYol);
          await dosya.create(recursive: true);
          await dosya.writeAsBytes(bytes);
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Rapor başarıyla kaydedildi: $secilenYol', style: const TextStyle(fontFamily: 'Inter')),
              backgroundColor: AppColors.success,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Excel dışa aktarılırken hata: $e', style: const TextStyle(fontFamily: 'Inter')),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
        child: Stack(
          children: [
            const Positioned.fill(child: AnimatedParticleBackground()),
            SafeArea(
              child: Column(
                children: [
                  _buildHeader(),
                  _buildAramaVeFiltre(),
                  _buildFiltreChips(),
                  Expanded(
                    child: _isLoading
                        ? const Center(child: CircularProgressIndicator(color: AppColors.celikelGold))
                        : RefreshIndicator(
                            onRefresh: _loglariYukle,
                            color: AppColors.celikelGold,
                            backgroundColor: AppColors.bgCard,
                            child: _buildLogListesi(),
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Sayfa Üst Başlığı (Geri butonu ve Excel Export butonu ile)
  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 20, 10),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.textPrimary, size: 20),
            onPressed: () => Get.back(),
          ),
          const SizedBox(width: 8),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'İşlem Geçmişi',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    color: AppColors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Sistem envanter ve zimmet audit kayıtları',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          // Excel Export Butonu
          _isExporting
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(color: AppColors.celikelGold, strokeWidth: 2),
                )
              : Container(
                  decoration: BoxDecoration(
                    color: AppColors.celikelGold.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.celikelGold.withValues(alpha: 0.25)),
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.download_rounded, color: AppColors.celikelGold, size: 20),
                    tooltip: 'Excel Raporu Al',
                    onPressed: _excelDisaAktar,
                  ),
                ),
        ],
      ),
    );
  }

  /// Arama Kutusu Widget'ı
  Widget _buildAramaVeFiltre() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.bgCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.celikelGold.withValues(alpha: 0.15)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: TextField(
          controller: _aramaController,
          onChanged: (_) => _loglariFiltrele(),
          style: const TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary, fontSize: 14),
          decoration: InputDecoration(
            hintText: 'Cihaz kodu, personel adı veya yetkili ara...',
            prefixIcon: const Icon(Icons.search_rounded, color: AppColors.textHint, size: 20),
            suffixIcon: _aramaController.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear_rounded, color: AppColors.textHint, size: 18),
                    onPressed: () {
                      _aramaController.clear();
                      _loglariFiltrele();
                    },
                  )
                : null,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
        ),
      ),
    );
  }

  /// Yatay Kaydırılabilir İşlem Tipi Filtre Çipleri (Chips)
  Widget _buildFiltreChips() {
    final filtreler = [
      {'key': 'Tümü', 'label': 'Tümü'},
      {'key': 'STOK_EKLE', 'label': 'Stok Ekle'},
      {'key': 'ZIMMET', 'label': 'Zimmet Ver'},
      {'key': 'IADE', 'label': 'İade Al'},
      {'key': 'ARIZA', 'label': 'Arıza/Hurda'},
    ];

    return SizedBox(
      height: 48,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: filtreler.length,
        itemBuilder: (context, index) {
          final f = filtreler[index];
          final isSelected = _seciliFiltre == f['key'];

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              label: Text(
                f['label']!,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  color: isSelected ? AppColors.celikelDarkest : AppColors.textPrimary,
                ),
              ),
              selected: isSelected,
              onSelected: (val) {
                setState(() {
                  _seciliFiltre = f['key']!;
                  _loglariFiltrele();
                });
              },
              selectedColor: AppColors.celikelGold,
              backgroundColor: AppColors.bgCard,
              checkmarkColor: AppColors.celikelDarkest,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: BorderSide(
                  color: isSelected ? AppColors.celikelGold : AppColors.celikelGold.withValues(alpha: 0.15),
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            ),
          );
        },
      ),
    );
  }

  /// Log Listesinin Kendisi
  Widget _buildLogListesi() {
    if (_filtrelenmisLoglar.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        children: [
          SizedBox(height: MediaQuery.of(context).size.height * 0.2),
          const Center(
            child: Column(
              children: [
                Icon(Icons.history_toggle_off_rounded, color: AppColors.textHint, size: 48),
                SizedBox(height: 16),
                Text(
                  'Herhangi bir işlem kaydı bulunamadı.',
                  style: TextStyle(fontFamily: 'Inter', color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
      itemCount: _filtrelenmisLoglar.length,
      itemBuilder: (context, index) {
        final log = _filtrelenmisLoglar[index];
        final tip = log['islem_tipi'];
        final tipRenk = _getIslemColor(tip);
        final tipIcon = _getIslemIcon(tip);
        final tipAdi = _getIslemTipiAdi(tip);
        
        final cihaz = log['tbl_cihaz'] ?? {};
        final personel = log['kullanici'] ?? {};
        final islemYapan = log['islem_yapan'] ?? {};

        final cihazModel = cihaz['marka_model'] ?? 'Bilinmeyen Cihaz';
        final cihazKod = cihaz['cihaz_kodu'] ?? '—';
        final personelAd = personel['ad_soyad'] ?? '—';
        final personelSicil = personel['sicil_no'] ?? '';
        final yetkiliAd = islemYapan['ad_soyad'] ?? 'Bilinmeyen Yetkili';

        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.bgCard,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.celikelGold.withValues(alpha: 0.1)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Sol: İşlem Tipi İkonu (Yuvarlak arka plan içinde)
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: tipRenk.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: tipRenk.withValues(alpha: 0.25)),
                    ),
                    child: Icon(tipIcon, color: tipRenk, size: 22),
                  ),
                  const SizedBox(width: 16),
                  
                  // Orta: İşlem Detayları
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // İşlem Tipi Başlığı ve Tarihi
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              tipAdi,
                              style: TextStyle(
                                fontFamily: 'Inter',
                                color: tipRenk,
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              _formatTarih(log['islem_tarihi']),
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                color: AppColors.textHint,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        
                        // Cihaz Bilgisi
                        Text(
                          '$cihazModel (${cihazKod})',
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            color: AppColors.textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),

                        // Zimmet Alan Personel (Zimmet ve İade tiplerinde)
                        if (personelAd != '—') ...[
                          Text(
                            'İşlem Yapılan Personel: $personelAd ${personelSicil.isNotEmpty ? '($personelSicil)' : ''}',
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 2),
                        ],

                        // İşlemi Yapan Yönetici
                        Text(
                          'İşlemi Yapan: $yetkiliAd',
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            color: AppColors.textHint,
                            fontSize: 11,
                          ),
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
