import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/auth_controller.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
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
  
  Map<String, dynamic>? _secilenCihaz;
  List<Map<String, dynamic>> _secilebilirCihazlar = [];
  bool _isSubmitting = false;
  bool _isLoading = true;

  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _cihazlariGetir();
    _animController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _fadeAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _animController, curve: Curves.easeOut));
    _animController.forward();
  }

  /// Depoda yer alan ve durumu 'Normal' (yani zimmetlenmeye uygun, sağlam) olan cihazları çeker.
  Future<void> _cihazlariGetir() async {
    try {
      // Supabase: Sadece depoda olan ve arızalı/zimmetli olmayan cihazları getir (durum = 'Normal')
      final response = await Supabase.instance.client
          .from('tbl_cihaz')
          .select('*')
          .eq('durum', 'Normal');
          
      if (mounted) {
        setState(() {
          // Gelen sonucu seçim listesine aktarıyoruz
          _secilebilirCihazlar = List<Map<String, dynamic>>.from(response);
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
    _animController.dispose();
    super.dispose();
  }

  /// Seçilen cihazı belirtilen personele zimmetleme işlemini gerçekleştiren fonksiyon.
  /// Bu metot Supabase üzerinde ardışık 3 işlem (Zimmet kaydı oluşturma, Cihaz durumu güncelleme ve Geçmişe log atma) gerçekleştirir.
  void _zimmetle() async {
    if (_formKey.currentState!.validate() && _secilenCihaz != null) {
      setState(() => _isSubmitting = true);
      
      final sicil = _sicilController.text.trim();
      // final not = _notController.text.trim(); // Not/Açıklama veritabanı tablosunda bir kolon olarak yer almadığından şu an devre dışıdır.

      try {
        // 1. ADIM: Personelin sicil numarasından kullanici_id'sini sorgula
        final personel = await Supabase.instance.client
            .from('tbl_kullanici')
            .select('kullanici_id')
            .eq('sicil_no', sicil)
            .maybeSingle();

        if (personel == null) {
          throw Exception('Girdiğiniz sicil numarasına ait personel bulunamadı.');
        }

        final personelId = personel['kullanici_id'];
        final cihazId = _secilenCihaz!['cihaz_id'];

        // 2. ADIM: Zimmet tablosuna (tbl_zimmet) yeni bir aktif kayıt ekle
        await Supabase.instance.client.from('tbl_zimmet').insert({
          'cihaz_id': cihazId,
          'kullanici_id': personelId,
          'durum': 'Aktif'
        });

        // 3. ADIM: Cihazın (tbl_cihaz) durumunu 'Zimmetli' olarak güncelle
        await Supabase.instance.client.from('tbl_cihaz')
            .update({'durum': 'Zimmetli'})
            .eq('cihaz_id', cihazId);

        // 4. ADIM: Yapılan işlemi işlem geçmişi tablosuna (tbl_islem_gecmisi) log olarak kaydet
        await Supabase.instance.client.from('tbl_islem_gecmisi').insert({
          'islem_tipi': 'ZIMMET',
          'kullanici_id': personelId,
          'cihaz_id': cihazId,
          'islem_yapan_id': Get.find<AuthController>().kullanici.value!['kullanici_id'] // İşlemi yapan IT admin ID'si
        });

        if (mounted) {
          setState(() => _isSubmitting = false);
          
          // Kullanıcıya başarılı SnackBar bildirimi göster
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.check_circle_outline, color: AppColors.success),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '${_secilenCihaz!['cihaz_kodu']} kodlu cihaz, $sicil sicil numarasına zimmetlendi!',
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
          
          Get.back(); // İşlem başarılı olduğundan önceki sayfaya (Dashboard) dön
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
                                      const Icon(Icons.devices_outlined, 
                                           size: 18, color: AppColors.celikelGold),
                                      const SizedBox(width: 12),
                                      Text(
                                        '${cihaz['cihaz_kodu']} - ${cihaz['marka_model']}',
                                        style: const TextStyle(
                                            fontFamily: 'Inter',
                                            color: AppColors.textPrimary,
                                            fontSize: 14),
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
                      CustomTextField(
                        controller: _sicilController,
                        label: 'Sicil No',
                        hint: 'Personel Sicil No (Örn: 12345)',
                        prefixIcon: Icons.badge_outlined,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.next,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Lütfen sicil numarası girin';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 24),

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
