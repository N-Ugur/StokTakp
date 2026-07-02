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

class ZimmetVerScreen extends StatefulWidget {
  const ZimmetVerScreen({super.key});

  @override
  State<ZimmetVerScreen> createState() => _ZimmetVerScreenState();
}

class _ZimmetVerScreenState extends State<ZimmetVerScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _sicilController = TextEditingController();
  final TextEditingController _notController = TextEditingController();
  final TextEditingController _adetController = TextEditingController(text: '1');
  
  final ZimmetController _zimmetController = Get.find<ZimmetController>();
  final CihazController _cihazController = Get.find<CihazController>();
  
  Map<String, dynamic>? _secilenCihaz;
  List<Map<String, dynamic>> _secilebilirCihazlar = [];
  Map<String, dynamic>? _bulunanPersonel; // Sicil sorgusundan gelen personel
  bool _isSubmitting = false;
  bool _isLoading = true;

  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  /// Seçilen cihazın kategorisi Sarf Malzeme mi?
  bool get _isSarfMalzeme {
    if (_secilenCihaz == null) return false;
    final tur = _secilenCihaz!['tbl_kategori']?['tur'] as String? ?? '';
    return tur == 'Sarf Malzeme';
  }

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _fadeAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _animController, curve: Curves.easeOut));
    _animController.forward();
    // Build tamamlandıktan sonra cihazları yükle (Obx build-time hatasını önler)
    WidgetsBinding.instance.addPostFrameCallback((_) => _cihazlariGetir());
  }

  /// Depoda yer alan ve durumu 'Normal' olan cihazları kategori bilgisiyle birlikte çeker.
  Future<void> _cihazlariGetir() async {
    try {
      await _cihazController.fetchCihazlar();
      if (mounted) {
        setState(() {
          _secilebilirCihazlar = _cihazController.cihazlarListesi
              .where((c) => c['durum'] == 'Normal')
              .toList();
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Cihazlar yüklenirken hata: $e')),
        );
      }
    }
  }

  @override
  void dispose() {
    _sicilController.dispose();
    _notController.dispose();
    _adetController.dispose();
    _animController.dispose();
    super.dispose();
  }

  /// Sicil numarasından personeli sorgular
  Future<void> _personelSorgula() async {
    final sicil = _sicilController.text.trim();
    if (sicil.isEmpty) return;
    try {
      final personel = await Supabase.instance.client
          .from('tbl_kullanici')
          .select('kullanici_id, ad_soyad, sicil_no')
          .eq('sicil_no', sicil)
          .maybeSingle();
      if (mounted) setState(() => _bulunanPersonel = personel);
      if (personel == null && mounted) {
        Get.snackbar('Uyarı', 'Bu sicil numarasına ait personel bulunamadı.',
            backgroundColor: AppColors.warning, colorText: Colors.white);
      }
    } catch (e) {
      if (mounted) {
        Get.snackbar('Hata', 'Personel sorgulanırken hata: $e',
            backgroundColor: AppColors.error, colorText: Colors.white);
      }
    }
  }

  /// Word/HTML zimmet tutanağı oluşturur ve kaydeder/yazdırır
  Future<void> _zimmetBelgesiOlustur({
    required Map<String, dynamic> cihaz,
    required Map<String, dynamic> personel,
    required int adet,
  }) async {
    try {
      final tarih = DateTime.now();
      final tarihStr = '${tarih.day.toString().padLeft(2,'0')}.${tarih.month.toString().padLeft(2,'0')}.${tarih.year}';
      
      final personelAd = personel['ad_soyad'] ?? '';
      final sicilNo = personel['sicil_no'] ?? '';
      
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

      // Dosya kaydet dialogu (.docx olarak)
      final dosyaYolu = await FilePicker.platform.saveFile(
        dialogTitle: 'Zimmet Tutanağını Kaydet',
        fileName: 'Zimmet_$sicilNo${cihazKodu.isNotEmpty ? '_$cihazKodu' : ''}_$tarihStr.docx',
        allowedExtensions: ['docx'],
        type: FileType.custom,
      );

      if (dosyaYolu != null) {
        // Python script'ini çalıştır
        final pythonResult = await Process.run('python', [
          'c:\\StokTkp\\scripts\\generate_docx.py',
          '--output', dosyaYolu,
          '--mode', 'zimmet',
          '--personel-ad', personelAd,
          '--personel-sicil', sicilNo.toString(),
          '--it-ad', itAd,
          '--cihaz-kodu', cihazKodu,
          '--marka-model', markaModel,
          '--kategori-adi', kategoriAdi,
          '--adet', adet.toString(),
          '--not', _notController.text.trim(),
          '--logo-path', 'c:\\StokTkp\\assets\\images\\celikel_logo.jpg',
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
              Text('Tutanak Hazır!', style: TextStyle(color: AppColors.textPrimary, fontFamily: 'Inter')),
            ]),
            content: Text('Zimmet tutanağı Word formatında (.docx) kaydedildi:\n$dosyaYolu',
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

  /// Seçilen cihazı belirtilen personele zimmetleyen fonksiyon.
  void _zimmetle() async {
    if (_formKey.currentState!.validate() && _secilenCihaz != null) {
      // Personel bilgisi yoksa önce sorgula
      if (_bulunanPersonel == null) {
        await _personelSorgula();
        if (_bulunanPersonel == null) return;
      }

      // Sarf malzeme için adet kontrolü
      if (_isSarfMalzeme) {
        final istenenAdet = int.tryParse(_adetController.text.trim()) ?? 1;
        final mevcutAdet = _secilenCihaz!['adet'] as int? ?? 0;
        if (istenenAdet > mevcutAdet) {
          Get.snackbar(
            'Yetersiz Stok!',
            'Depoda yeterli stok yok. Mevcut: $mevcutAdet, İstenen: $istenenAdet',
            backgroundColor: AppColors.error,
            colorText: Colors.white,
            snackPosition: SnackPosition.TOP,
          );
          return;
        }
      }

      setState(() => _isSubmitting = true);
      
      final sicil = _sicilController.text.trim();

      try {
        final personelId = _bulunanPersonel!['kullanici_id'];
        final cihazId = _secilenCihaz!['cihaz_id'];
        final itId = Get.find<AuthController>().kullanici.value!['kullanici_id'];
        final adet = _isSarfMalzeme ? (int.tryParse(_adetController.text.trim()) ?? 1) : 1;
        final mevcutAdet = _secilenCihaz!['adet'] as int? ?? 0;

        final success = await _zimmetController.zimmetVer(
          cihazId: cihazId,
          personelId: personelId,
          adet: adet,
          isSarfMalzeme: _isSarfMalzeme,
          mevcutAdet: mevcutAdet,
          itId: itId,
        );

        if (success) {
          if (mounted) {
            setState(() => _isSubmitting = false);
            
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Row(children: [
                  const Icon(Icons.check_circle_outline, color: AppColors.success),
                  const SizedBox(width: 12),
                  Expanded(child: Text(
                    '${_secilenCihaz!['cihaz_kodu']} kodlu ürün, $sicil sicil numarasına zimmetlendi!',
                    style: const TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary),
                  )),
                ]),
                backgroundColor: AppColors.bgCard,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: BorderSide(color: AppColors.success.withValues(alpha: 0.5)),
                ),
                action: SnackBarAction(
                  label: 'Tutanak Oluştur',
                  textColor: AppColors.celikelGold,
                  onPressed: () => _zimmetBelgesiOlustur(
                    cihaz: _secilenCihaz!,
                    personel: _bulunanPersonel!,
                    adet: adet,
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
          content: Text('Lütfen depodan bir cihaz seçin.', style: TextStyle(fontFamily: 'Inter')),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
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
          'Yeni Zimmet Ver',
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
                              color: AppColors.celikelGold.withValues(alpha: 0.3)),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.info_outline, color: AppColors.celikelGold),
                            SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Depodaki uygun bir cihazı seçerek personele zimmet kaydı oluşturabilirsiniz.',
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

                      // Cihaz Seçimi
                      const Text(
                        'Cihaz Seçimi',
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
                          border: Border.all(color: AppColors.celikelGold.withValues(alpha: 0.3)),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: _isLoading 
                            ? const Padding(
                                padding: EdgeInsets.all(16.0),
                                child: Text('Cihazlar yükleniyor...', style: TextStyle(color: AppColors.textHint)),
                              )
                            : DropdownButton<Map<String, dynamic>>(
                            value: _secilenCihaz,
                            isExpanded: true,
                            hint: const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 16),
                              child: Text(
                                'Depodan Cihaz Seçin...',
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
                              items: _secilebilirCihazlar.map((cihaz) {
                                return DropdownMenuItem<Map<String, dynamic>>(
                                  value: cihaz,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 16),
                                    child: Row(
                                      children: [
                                        Icon(
                                          cihaz['tbl_kategori']?['tur'] == 'Sarf Malzeme'
                                              ? Icons.layers_outlined
                                              : Icons.devices_outlined,
                                          size: 18,
                                          color: cihaz['tbl_kategori']?['tur'] == 'Sarf Malzeme'
                                              ? AppColors.warning
                                              : AppColors.celikelGold,
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            cihaz['tbl_kategori']?['tur'] == 'Sarf Malzeme'
                                                ? '${cihaz['marka_model']} (Stok: ${cihaz['adet'] ?? 0})'
                                                : '${cihaz['cihaz_kodu']} - ${cihaz['marka_model']}',
                                            style: const TextStyle(
                                                fontFamily: 'Inter',
                                                color: AppColors.textPrimary,
                                                fontSize: 14),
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
                      // Seçilen cihaz bilgi kartı
                      if (_secilenCihaz != null)
                        Container(
                          margin: const EdgeInsets.only(bottom: 16),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: _isSarfMalzeme
                                ? AppColors.warning.withValues(alpha: 0.1)
                                : AppColors.celikelGold.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: _isSarfMalzeme
                                ? AppColors.warning.withValues(alpha: 0.4)
                                : AppColors.celikelGold.withValues(alpha: 0.3)),
                          ),
                          child: Row(children: [
                            Icon(_isSarfMalzeme ? Icons.layers_outlined : Icons.devices_rounded,
                                color: _isSarfMalzeme ? AppColors.warning : AppColors.celikelGold, size: 20),
                            const SizedBox(width: 10),
                            Expanded(child: Text(
                              _isSarfMalzeme
                                  ? 'Sarf Malzeme • Depoda ${_secilenCihaz!['adet'] ?? 0} adet mevcut'
                                  : 'Demirbaş • Tekil cihaz zimmetleniyor',
                              style: TextStyle(
                                  fontFamily: 'Inter',
                                  color: _isSarfMalzeme ? AppColors.warning : AppColors.celikelGold,
                                  fontSize: 13, fontWeight: FontWeight.w500),
                            )),
                          ]),
                        ),

                      // Adet Girişi (Sarf Malzeme için)
                      if (_isSarfMalzeme) ...[
                        const Text(
                          'Verilecek Adet',
                          style: TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary,
                              fontSize: 15, fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 12),
                        CustomTextField(
                          controller: _adetController,
                          label: 'Adet',
                          hint: '1',
                          prefixIcon: Icons.format_list_numbered_rounded,
                          keyboardType: TextInputType.number,
                          validator: (value) {
                            final a = int.tryParse(value ?? '');
                            if (a == null || a <= 0) return 'Geçerli bir adet girin';
                            return null;
                          },
                        ),
                        const SizedBox(height: 24),
                      ],

                      // Personel Sicil No
                      const Text(
                        'Zimmetlenecek Personel',
                        style: TextStyle(
                            fontFamily: 'Inter',
                            color: AppColors.textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 12),
                      Row(children: [
                        Expanded(
                          child: CustomTextField(
                            controller: _sicilController,
                            label: 'Sicil No',
                            hint: 'Personel Sicil No',
                            prefixIcon: Icons.badge_outlined,
                            keyboardType: TextInputType.number,
                            textInputAction: TextInputAction.search,
                            onFieldSubmitted: (_) => _personelSorgula(),
                            validator: (value) {
                              if (value == null || value.isEmpty) return 'Lütfen sicil numarası girin';
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          height: 56, width: 56,
                          decoration: BoxDecoration(
                            color: AppColors.bgInput,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.celikelGold.withValues(alpha: 0.4)),
                          ),
                          child: IconButton(
                            icon: const Icon(Icons.search_rounded, color: AppColors.celikelGold),
                            onPressed: _personelSorgula,
                            tooltip: 'Personeli Sorgula',
                          ),
                        ),
                      ]),
                      // Personel bilgisi gösterimi
                      if (_bulunanPersonel != null)
                        Container(
                          margin: const EdgeInsets.only(top: 10),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: AppColors.success.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.success.withValues(alpha: 0.4)),
                          ),
                          child: Row(children: [
                            const Icon(Icons.person_outline, color: AppColors.success, size: 18),
                            const SizedBox(width: 8),
                            Text(
                              '${_bulunanPersonel!['ad_soyad']} • Sicil: ${_bulunanPersonel!['sicil_no']}',
                              style: const TextStyle(fontFamily: 'Inter', color: AppColors.success, fontSize: 13),
                            ),
                          ]),
                        ),

                      // Not / Açıklama
                      const Text(
                        'Ek Açıklama (İsteğe Bağlı)',
                        style: TextStyle(
                            fontFamily: 'Inter',
                            color: AppColors.textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 12),
                      CustomTextField(
                        controller: _notController,
                        label: 'Not',
                        hint: 'Zimmet ile ilgili notunuz...',
                        prefixIcon: Icons.notes_rounded,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _zimmetle(),
                      ),
                      
                      const SizedBox(height: 40),

                      // Kaydet Butonu
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: ElevatedButton(
                          onPressed: _isSubmitting ? null : _zimmetle,
                          style: ElevatedButton.styleFrom(
                            padding: EdgeInsets.zero,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: Ink(
                            decoration: BoxDecoration(
                              gradient: AppColors.buttonGradient,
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
                                  : const Text(
                                      'CİHAZI ZİMMETLE',
                                      style: TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 16,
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
            ),
          ),
        ],
      ),
    );
  }
}
