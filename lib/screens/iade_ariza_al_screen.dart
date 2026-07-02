import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../controllers/auth_controller.dart';
import '../controllers/zimmet_controller.dart';
import '../controllers/cihaz_controller.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:io';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class IadeArizaAlScreen extends StatefulWidget {
  const IadeArizaAlScreen({super.key});

  @override
  State<IadeArizaAlScreen> createState() => _IadeArizaAlScreenState();
}

class _IadeArizaAlScreenState extends State<IadeArizaAlScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _sicilController = TextEditingController();
  final TextEditingController _aciklamaController = TextEditingController();
  
  final ZimmetController _zimmetController = Get.find<ZimmetController>();

  List<Map<String, dynamic>> _kullaniciCihazlari = [];
  Map<String, dynamic>? _secilenCihaz;
  String _islemTuru = 'saglam_iade'; // 'saglam_iade' veya 'arizali_iade'
  bool _isSubmitting = false;
  bool _isLoading = false;

  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _fadeAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _animController, curve: Curves.easeOut));
    _animController.forward();
  }

  @override
  void dispose() {
    _sicilController.dispose();
    _aciklamaController.dispose();
    _animController.dispose();
    super.dispose();
  }

  /// Girilen sicil numarasına sahip personeli bulup, üzerindeki aktif cihaz zimmetlerini çeken fonksiyon.
  void _sicilNoSorgula() async {
    final sicil = _sicilController.text.trim();
    if (sicil.isEmpty) return;

    setState(() {
      _isLoading = true;
      _kullaniciCihazlari = [];
      _secilenCihaz = null;
    });

    try {
      final activeZimmets = await _zimmetController.getPersonelAktifZimmetler(sicil);

      if (mounted) {
        setState(() {
          _kullaniciCihazlari = activeZimmets;
          _isLoading = false;
        });

        // Eğer aktif zimmet kaydı yoksa uyarı göster
        if (_kullaniciCihazlari.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('$sicil numaralı personele ait aktif zimmet bulunamadı.',
                  style: const TextStyle(fontFamily: 'Inter')),
              backgroundColor: AppColors.error,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Hata: $e', style: const TextStyle(fontFamily: 'Inter')),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  /// Cihaz iade veya arıza alma işlemini tamamlayan ana işlem fonksiyonu.
  void _islemiTamamla() async {
    if (_formKey.currentState!.validate() && _secilenCihaz != null) {
      setState(() => _isSubmitting = true);

      try {
        final zimmetId = _secilenCihaz!['zimmet_id'];
        final cihaz = _secilenCihaz!['tbl_cihaz'];
        final cihazId = cihaz['cihaz_id'];
        final kullaniciId = _secilenCihaz!['kullanici_id'];
        final aciklama = _aciklamaController.text.trim();
        final itId = Get.find<AuthController>().kullanici.value!['kullanici_id'];

        final success = await _zimmetController.iadeAl(
          zimmetId: zimmetId,
          cihazId: cihazId,
          kullaniciId: kullaniciId,
          islemTuru: _islemTuru,
          aciklama: aciklama,
          itId: itId,
        );

        if (success) {
          // İstatistikleri ve cihaz listesini de tetikle
          Get.find<CihazController>().fetchCihazlar();
          Get.find<CihazController>().fetchStats();

          if (mounted) {
            setState(() => _isSubmitting = false);

            final cihazKodu = cihaz['cihaz_kodu'] ?? '';
            String islemMetni = _islemTuru == 'saglam_iade'
                ? 'sağlam olarak depoya iade alındı'
                : 'arızalı olarak Arıza Deposu\'na gönderildi';

            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Row(
                  children: [
                    Icon(
                      _islemTuru == 'saglam_iade'
                          ? Icons.check_circle_outline
                          : Icons.build_circle_outlined,
                      color: _islemTuru == 'saglam_iade'
                          ? AppColors.success
                          : AppColors.warning,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '$cihazKodu kodlu cihaz $islemMetni.',
                        style: const TextStyle(
                            fontFamily: 'Inter', color: AppColors.textPrimary),
                      ),
                    ),
                  ],
                ),
                backgroundColor: AppColors.bgCard,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: BorderSide(
                      color: _islemTuru == 'saglam_iade'
                          ? AppColors.success.withValues(alpha: 0.5)
                          : AppColors.warning.withValues(alpha: 0.5)),
                ),
                duration: const Duration(seconds: 4),
                action: SnackBarAction(
                  label: 'Tutanak Oluştur',
                  textColor: AppColors.celikelGold,
                  onPressed: () => _iadeBelgesiOlustur(
                    cihaz: cihaz,
                    kullaniciId: kullaniciId,
                  ),
                ),
              ),
            );

            Get.back();
          }
        } else {
          if (mounted) {
            setState(() => _isSubmitting = false);
          }
        }
      } catch (e) {
        if (mounted) {
          setState(() => _isSubmitting = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Hata: $e', style: const TextStyle(fontFamily: 'Inter')),
              backgroundColor: AppColors.error,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } else if (_secilenCihaz == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lütfen iade/arıza alınacak bir cihaz seçin.',
              style: TextStyle(fontFamily: 'Inter')),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  /// Word/HTML iade tutanağı oluşturur ve kaydet/yazdır seçeneği sunar
  Future<void> _iadeBelgesiOlustur({
    required Map<String, dynamic> cihaz,
    required int kullaniciId,
  }) async {
    try {
      // Personel bilgilerini çek
      final personel = await Supabase.instance.client
          .from('tbl_kullanici')
          .select('ad_soyad, sicil_no')
          .eq('kullanici_id', kullaniciId)
          .maybeSingle();

      final tarih = DateTime.now();
      final tarihStr = '${tarih.day.toString().padLeft(2,'0')}.${tarih.month.toString().padLeft(2,'0')}.${tarih.year}';
      
      final personelAd = personel?['ad_soyad'] ?? 'Bilinmiyor';
      final sicilNo = personel?['sicil_no'] ?? '-';
      
      final cihazKodu = cihaz['cihaz_kodu'] ?? '';
      final markaModel = cihaz['marka_model'] ?? '';
      final kategoriMap = cihaz['tbl_kategori'] as Map<String, dynamic>?;
      final kategoriAdi = kategoriMap?['kategori_adi'] ?? 'Cihaz';
      
      final itAd = Get.find<AuthController>().kullanici.value?['ad_soyad'] ?? '';

      // Mobile/Web cihazlarda Python desteklenmiyor: sadece desktop'ta
      if (kIsWeb || Platform.isAndroid || Platform.isIOS) {
        Get.snackbar(
          'Bilgi',
          'Tutanak oluşturma yalnızca masaüstü (PC) sürümünde desteklenir.',
          backgroundColor: AppColors.warning,
          colorText: Colors.white,
        );
        return;
      }

      final dosyaYolu = await FilePicker.platform.saveFile(
        dialogTitle: 'İade Tutanağını Kaydet',
        fileName: 'Iade_$sicilNo${cihazKodu.isNotEmpty ? '_$cihazKodu' : ''}_$tarihStr.docx',
        allowedExtensions: ['docx'],
        type: FileType.custom,
      );

      if (dosyaYolu != null) {
        // Python script'ini çalıştır
        final pythonResult = await Process.run('python', [
          'c:\\StokTkp\\scripts\\generate_docx.py',
          '--output', dosyaYolu,
          '--mode', 'iade',
          '--personel-ad', personelAd,
          '--personel-sicil', sicilNo.toString(),
          '--it-ad', itAd,
          '--cihaz-kodu', cihazKodu,
          '--marka-model', markaModel,
          '--kategori-adi', kategoriAdi,
          '--adet', '1',
          '--not', _aciklamaController.text.trim(),
          '--logo-path', 'c:\\StokTkp\\assets\\images\\celikel_logo.jpg',
          '--islem-turu', _islemTuru,
        ]);

        if (pythonResult.exitCode != 0) {
          throw Exception(pythonResult.stderr);
        }

        // Get.dialog context'e bağlı değil, ekran kapansa bile çalışır
        Get.dialog(
          AlertDialog(
            backgroundColor: AppColors.bgCard,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Row(children: [
              Icon(Icons.check_circle_outline, color: AppColors.success),
              SizedBox(width: 10),
              Text('İade Tutanağı Hazır!', style: TextStyle(color: AppColors.textPrimary, fontFamily: 'Inter')),
            ]),
            content: Text('İade tutanağı Word formatında (.docx) kaydedildi:\n$dosyaYolu',
                style: const TextStyle(color: AppColors.textSecondary, fontFamily: 'Inter', fontSize: 13)),
            actions: [
              TextButton(
                onPressed: () => Get.back(),
                child: const Text('Tamam', style: TextStyle(color: AppColors.celikelGold)),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.celikelGold),
                icon: const Icon(Icons.print_rounded, color: AppColors.celikelDarkest, size: 18),
                label: const Text('Yazdır', style: TextStyle(color: AppColors.celikelDarkest, fontFamily: 'Inter')),
                onPressed: () async {
                  Get.back();
                  await Process.run('powershell', ['-Command', 'Start-Process', '-FilePath', '"$dosyaYolu"', '-Verb', 'Print']);
                },
              ),
            ],
          ),
        );
      }
    } catch (e) {
      Get.snackbar('Uyarı', 'Tutanak oluşturulamadı: $e',
          backgroundColor: AppColors.warning, colorText: Colors.white);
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
          'İade / Arıza Kaydı',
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
          onPressed: () => Get.back(),
        ),
      ),
      body: Stack(
        children: [
          const Positioned.fill(child: AnimatedParticleBackground()),
          SafeArea(
            child: FadeTransition(
              opacity: _fadeAnim,
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.all(24.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Bilgi Kartı
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.bgCard,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                              color: AppColors.celikelGold
                                  .withValues(alpha: 0.3)),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.assignment_return_outlined,
                                color: AppColors.celikelGold),
                            SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Personelin üzerindeki cihazı sağlam iade alabilir veya arızalı olarak servise gönderebilirsiniz.',
                                style: TextStyle(
                                    fontFamily: 'Inter',
                                    color: AppColors.textSecondary,
                                    fontSize: 13,
                                    height: 1.4),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 28),

                      // Sicil No Sorgulama
                      const Text(
                        'Personel Sorgulama',
                        style: TextStyle(
                            fontFamily: 'Inter',
                            color: AppColors.textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: CustomTextField(
                              controller: _sicilController,
                              label: 'Sicil No',
                              hint: 'Personel Sicil No (Örn: 12345)',
                              prefixIcon: Icons.badge_outlined,
                              keyboardType: TextInputType.number,
                              textInputAction: TextInputAction.search,
                              onFieldSubmitted: (_) => _sicilNoSorgula(),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Zorunlu alan';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          // Sorgula Butonu
                          Container(
                            margin: const EdgeInsets.only(top: 24),
                            height: 52,
                            width: 52,
                            decoration: BoxDecoration(
                              gradient: AppColors.buttonGradient,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: _isLoading
                                ? const Padding(
                                    padding: EdgeInsets.all(14.0),
                                    child: CircularProgressIndicator(color: AppColors.celikelDarkest, strokeWidth: 2),
                                  )
                                : IconButton(
                                    icon: const Icon(Icons.search_rounded,
                                        color: AppColors.celikelDarkest),
                                    onPressed: _sicilNoSorgula,
                                  ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Cihaz Seçimi (Eğer cihazlar yüklendiyse göster)
                      if (_kullaniciCihazlari.isNotEmpty) ...[
                        const Text(
                          'İade Alınacak Cihaz',
                          style: TextStyle(
                              fontFamily: 'Inter',
                              color: AppColors.textPrimary,
                              fontSize: 15,
                              fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          decoration: BoxDecoration(
                            color: AppColors.bgInput,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                                color: AppColors.celikelGold
                                    .withValues(alpha: 0.3)),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<Map<String, dynamic>>(
                              value: _secilenCihaz,
                              isExpanded: true,
                              hint: const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 16),
                                child: Text(
                                  'Zimmetli Cihazlardan Seçin...',
                                  style: TextStyle(
                                      fontFamily: 'Inter',
                                      color: AppColors.textHint,
                                      fontSize: 15),
                                ),
                              ),
                              dropdownColor: AppColors.bgCard,
                              icon: const Padding(
                                padding: EdgeInsets.only(right: 16),
                                child: Icon(Icons.keyboard_arrow_down_rounded,
                                    color: AppColors.textHint),
                              ),
                              items: _kullaniciCihazlari.map((zimmet) {
                                final cihaz = zimmet['tbl_cihaz'];
                                return DropdownMenuItem<Map<String, dynamic>>(
                                  value: zimmet,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 16),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.devices_outlined,
                                            size: 18,
                                            color: AppColors.celikelGold),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            '${cihaz['cihaz_kodu']} - ${cihaz['marka_model']}',
                                            style: const TextStyle(
                                                fontFamily: 'Inter',
                                                color: AppColors.textPrimary,
                                                fontSize: 14),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }).toList(),
                              onChanged: (value) {
                                setState(() {
                                  _secilenCihaz = value;
                                });
                              },
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),

                        // İşlem Türü (Sağlam İade / Arızalı İade)
                        const Text(
                          'İşlem Türü',
                          style: TextStyle(
                              fontFamily: 'Inter',
                              color: AppColors.textPrimary,
                              fontSize: 15,
                              fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _buildRadioOption(
                                title: 'Sağlam İade',
                                value: 'saglam_iade',
                                icon: Icons.check_circle_outline,
                                activeColor: AppColors.success,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildRadioOption(
                                title: 'Arızalı İade',
                                value: 'arizali_iade',
                                icon: Icons.build_circle_outlined,
                                activeColor: AppColors.warning,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        // Açıklama
                        const Text(
                          'Açıklama / Arıza Sebebi',
                          style: TextStyle(
                              fontFamily: 'Inter',
                              color: AppColors.textPrimary,
                              fontSize: 15,
                              fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 12),
                        CustomTextField(
                          controller: _aciklamaController,
                          label: 'Açıklama',
                          hint: _islemTuru == 'saglam_iade'
                              ? 'Cihazın durumu hakkında notlar...'
                              : 'Arıza belirtilerini detaylıca yazın...',
                          prefixIcon: Icons.notes_rounded,
                        ),

                        const SizedBox(height: 40),

                        // Kaydet Butonu
                        SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: ElevatedButton(
                            onPressed: _isSubmitting ? null : _islemiTamamla,
                            style: ElevatedButton.styleFrom(
                              padding: EdgeInsets.zero,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: Ink(
                              decoration: BoxDecoration(
                                color: _islemTuru == 'saglam_iade'
                                    ? AppColors.success
                                    : AppColors.warning,
                                borderRadius: BorderRadius.circular(14),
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
                                    : Text(
                                        _islemTuru == 'saglam_iade'
                                            ? 'SAĞLAM OLARAK İADE AL'
                                            : 'ARIZALI OLARAK İADE AL',
                                        style: const TextStyle(
                                          fontFamily: 'Inter',
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.celikelDarkest,
                                          letterSpacing: 1.0,
                                        ),
                                      ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Özel Radio Buton Tasarımı
  Widget _buildRadioOption({
    required String title,
    required String value,
    required IconData icon,
    required Color activeColor,
  }) {
    final isSelected = _islemTuru == value;

    return GestureDetector(
      onTap: () => setState(() => _islemTuru = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: isSelected
              ? activeColor.withValues(alpha: 0.15)
              : AppColors.bgCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected
                ? activeColor
                : AppColors.celikelGold.withValues(alpha: 0.2),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon,
                color: isSelected ? activeColor : AppColors.textSecondary,
                size: 28),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(
                fontFamily: 'Inter',
                color: isSelected ? activeColor : AppColors.textSecondary,
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
