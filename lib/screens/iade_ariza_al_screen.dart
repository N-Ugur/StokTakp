import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/auth_controller.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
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
      // 1. ADIM: Sicil numarasından personelin kullanici_id değerini al
      final personel = await Supabase.instance.client
          .from('tbl_kullanici')
          .select('kullanici_id')
          .eq('sicil_no', sicil)
          .maybeSingle();

      if (personel == null) {
        throw Exception('$sicil numaralı personel bulunamadı.');
      }

      // 2. ADIM: Personelin üzerine kayıtlı olan AKTİF zimmetleri ve bunlara bağlı cihaz detaylarını sorgula
      final response = await Supabase.instance.client
          .from('tbl_zimmet')
          .select('*, tbl_cihaz(*)')
          .eq('kullanici_id', personel['kullanici_id'])
          .eq('durum', 'Aktif');

      if (mounted) {
        setState(() {
          _kullaniciCihazlari = List<Map<String, dynamic>>.from(response);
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
  /// 4 farklı alt veritabanı adımını gerçekleştirir:
  /// 1. tbl_zimmet tablosundaki zimmeti 'Pasif' yapar ve iade tarihini kaydeder.
  /// 2. tbl_cihaz tablosundaki durum değerini 'Normal' (sağlam iade) ya da 'Arızalı' yapar.
  /// 3. tbl_islem_gecmisi tablosuna yapılan işlemi log olarak kaydeder.
  /// 4. Eğer işlem arızalı iade ise, tbl_ariza_takip tablosuna yeni bir kayıt atarak takip başlatır.
  void _islemiTamamla() async {
    if (_formKey.currentState!.validate() && _secilenCihaz != null) {
      setState(() => _isSubmitting = true);

      try {
        final zimmetId = _secilenCihaz!['zimmet_id'];
        final cihaz = _secilenCihaz!['tbl_cihaz'];
        final cihazId = cihaz['cihaz_id'];
        final kullaniciId = _secilenCihaz!['kullanici_id'];
        final aciklama = _aciklamaController.text.trim();
        final islemTuruDb = _islemTuru == 'saglam_iade' ? 'IADE' : 'ARIZA';
        final cihazYeniDurum = _islemTuru == 'saglam_iade' ? 'Normal' : 'Arızalı';

        // 1. ADIM: Zimmet tablosunda durumu 'Pasif' yap ve iade_tarihi olarak şu anı ata
        await Supabase.instance.client.from('tbl_zimmet').update({
          'durum': 'Pasif',
          'iade_tarihi': DateTime.now().toIso8601String(),
        }).eq('zimmet_id', zimmetId);

        // Depoları çekip uygun depo ID'lerini bulalım
        final depolar = await Supabase.instance.client.from('tbl_depo').select('*');
        int? hedefDepoId;
        for (var d in depolar) {
          final depoAdi = d['depo_adi'].toString().toLowerCase();
          if (cihazYeniDurum == 'Normal' && depoAdi == 'normal') {
            hedefDepoId = d['depo_id'] as int;
            break;
          } else if (cihazYeniDurum == 'Arızalı' && (depoAdi == 'arızalı' || depoAdi == 'arizali')) {
            hedefDepoId = d['depo_id'] as int;
            break;
          }
        }

        // 2. ADIM: Cihaz durumunu ve deposunu güncelle
        final Map<String, dynamic> cihazGuncelleme = {
          'durum': cihazYeniDurum
        };
        if (hedefDepoId != null) {
          cihazGuncelleme['bulundugu_depo_id'] = hedefDepoId;
        }
        await Supabase.instance.client.from('tbl_cihaz').update(cihazGuncelleme).eq('cihaz_id', cihazId);

        // 3. ADIM: İşlem geçmişi tablosuna işlem kaydını yaz
        await Supabase.instance.client.from('tbl_islem_gecmisi').insert({
          'islem_tipi': islemTuruDb,
          'kullanici_id': kullaniciId,
          'cihaz_id': cihazId,
          'islem_yapan_id': Get.find<AuthController>().kullanici.value!['kullanici_id']
        });

        // 4. ADIM: Arızalı iade durumunda ariza_takip tablosuna yeni bir arıza kaydı oluştur
        if (_islemTuru == 'arizali_iade') {
          await Supabase.instance.client.from('tbl_ariza_takip').insert({
            'ariza_aciklamasi': aciklama.isNotEmpty ? aciklama : 'Arıza bildirimi yapıldı',
            'kullanici_id': kullaniciId,
            'cihaz_id': cihazId,
            'talep_durumu': 'Açık' // Yeni arıza talepleri 'Açık' olarak başlar
          });
        }

        if (mounted) {
          setState(() => _isSubmitting = false);

          String islemMetni = _islemTuru == 'saglam_iade'
              ? 'sağlam olarak depoya iade alındı'
              : 'arızalı olarak servise yönlendirildi';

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
                      '${cihaz['cihaz_kodu']} kodlu cihaz $islemMetni.',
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
            ),
          );

          Get.back();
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
