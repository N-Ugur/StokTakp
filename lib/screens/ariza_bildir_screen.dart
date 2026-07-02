import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class ArizaBildirScreen extends StatefulWidget {
  final Map<String, dynamic> kullanici;

  const ArizaBildirScreen({super.key, required this.kullanici});

  @override
  State<ArizaBildirScreen> createState() => _ArizaBildirScreenState();
}

class _ArizaBildirScreenState extends State<ArizaBildirScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _aciklamaController = TextEditingController();

  List<Map<String, dynamic>> _aktifZimmetler = [];
  Map<String, dynamic>? _secilenZimmet;

  bool _isLoading = true;
  bool _isSubmitting = false;

  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _animController, curve: Curves.easeOut));
    _animController.forward();
    // Build tamamlandıktan sonra aktif zimmetleri yükle
    WidgetsBinding.instance.addPostFrameCallback((_) => _aktifZimmetleriGetir());
  }

  @override
  void dispose() {
    _aciklamaController.dispose();
    _animController.dispose();
    super.dispose();
  }

  /// Kullanıcının üzerindeki aktif zimmetli cihazları çeker.
  Future<void> _aktifZimmetleriGetir() async {
    try {
      final response = await Supabase.instance.client
          .from('tbl_zimmet')
          .select('*, tbl_cihaz(*)')
          .eq('kullanici_id', widget.kullanici['kullanici_id'])
          .eq('durum', 'Aktif');

      if (mounted) {
        setState(() {
          _aktifZimmetler = List<Map<String, dynamic>>.from(response);
          if (_aktifZimmetler.isNotEmpty) {
            _secilenZimmet = _aktifZimmetler.first;
          }
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Zimmetler yüklenirken hata: $e')),
        );
      }
    }
  }

  /// Arıza kaydını veritabanına ekler.
  Future<void> _arizaBildir() async {
    if (_secilenZimmet == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen arızalı cihazı seçin.')),
      );
      return;
    }

    if (_formKey.currentState!.validate()) {
      setState(() => _isSubmitting = true);
      
      final aciklama = _aciklamaController.text.trim();
      final cihazId = _secilenZimmet!['cihaz_id'];
      final kullaniciId = widget.kullanici['kullanici_id'];

      try {
        // 1. ADIM: tbl_ariza_takip tablosuna yeni talep ekle
        await Supabase.instance.client.from('tbl_ariza_takip').insert({
          'ariza_aciklamasi': aciklama,
          'kullanici_id': kullaniciId,
          'cihaz_id': cihazId,
          'talep_durumu': 'Açık',
        });

        if (mounted) {
          setState(() => _isSubmitting = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Row(
                children: [
                  Icon(Icons.check_circle_outline, color: AppColors.success),
                  SizedBox(width: 10),
                  Text('Arıza bildirimi başarıyla oluşturuldu.'),
                ],
              ),
              backgroundColor: AppColors.bgCard,
            ),
          );
          Navigator.pop(context, true); // Önceki ekrana geri dön ve yenileme sinyali gönder
        }
      } catch (e) {
        if (mounted) {
          setState(() => _isSubmitting = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Hata oluştu: $e')),
          );
        }
      }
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
          'Arıza Bildir',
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
          const Positioned.fill(child: AnimatedParticleBackground()),
          SafeArea(
            child: FadeTransition(
              opacity: _fadeAnim,
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(color: AppColors.celikelGold),
                    )
                  : SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.all(24.0),
                      child: _aktifZimmetler.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  SizedBox(height: MediaQuery.of(context).size.height * 0.2),
                                  Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: AppColors.error.withValues(alpha: 0.1),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.info_outline_rounded,
                                      color: AppColors.error,
                                      size: 48,
                                    ),
                                  ),
                                  const SizedBox(height: 20),
                                  const Text(
                                    'Arıza Bildirilecek Cihaz Yok',
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      color: AppColors.textPrimary,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  const Text(
                                    'Üzerinizde aktif zimmetli bir cihaz bulunmamaktadır.',
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      color: AppColors.textSecondary,
                                      fontSize: 13,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            )
                          : Form(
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
                                        Icon(Icons.report_gmailerrorred_outlined,
                                            color: AppColors.celikelGold),
                                        SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            'Üzerinizdeki zimmetli cihazlardan birinde oluşan teknik arızayı IT birimine bildirebilirsiniz.',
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
                                    'Arızalı Cihaz',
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
                                          color: AppColors.celikelGold.withValues(alpha: 0.3)),
                                    ),
                                    child: DropdownButtonHideUnderline(
                                      child: DropdownButton<Map<String, dynamic>>(
                                        value: _secilenZimmet,
                                        isExpanded: true,
                                        dropdownColor: AppColors.bgCard,
                                        icon: const Padding(
                                          padding: EdgeInsets.only(right: 16),
                                          child: Icon(Icons.keyboard_arrow_down_rounded,
                                              color: AppColors.textHint),
                                        ),
                                        items: _aktifZimmetler.map((zimmet) {
                                          final cihaz = zimmet['tbl_cihaz'] ?? {};
                                          return DropdownMenuItem<Map<String, dynamic>>(
                                            value: zimmet,
                                            child: Padding(
                                              padding: const EdgeInsets.symmetric(horizontal: 16),
                                              child: Row(
                                                children: [
                                                  const Icon(Icons.devices_outlined,
                                                      size: 18, color: AppColors.celikelGold),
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
                                            _secilenZimmet = value;
                                          });
                                        },
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 24),

                                  // Arıza Açıklaması
                                  const Text(
                                    'Arıza Açıklaması',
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
                                    hint: 'Arızanın belirtileri, ne zaman başladığı gibi detayları yazın...',
                                    prefixIcon: Icons.description_outlined,
                                    textInputAction: TextInputAction.done,
                                    onFieldSubmitted: (_) => _arizaBildir(),
                                    validator: (value) {
                                      if (value == null || value.trim().isEmpty) {
                                        return 'Lütfen arıza açıklamasını yazın';
                                      }
                                      if (value.trim().length < 10) {
                                        return 'Lütfen daha detaylı bir açıklama yazın (en az 10 karakter)';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 40),

                                  // Gönder Butonu
                                  SizedBox(
                                    width: double.infinity,
                                    height: 56,
                                    child: ElevatedButton(
                                      onPressed: _isSubmitting ? null : _arizaBildir,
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
                                                  'ARIZA BİLDİRİMİNİ GÖNDER',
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
