import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:get/get.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../controllers/auth_controller.dart';

/// Yeni Ürün / Stok Ekleme Ekranı.
/// IT Yetkilileri envantere yeni cihazlar (laptop, monitör, aksesuar vb.) eklemek için bu formu kullanır.
class UrunEkleScreen extends StatefulWidget {
  const UrunEkleScreen({super.key});

  @override
  State<UrunEkleScreen> createState() => _UrunEkleScreenState();
}

class _UrunEkleScreenState extends State<UrunEkleScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _cihazKoduController = TextEditingController(text: 'CLK-');
  final TextEditingController _markaModelController = TextEditingController();

  List<Map<String, dynamic>> _kategoriler = [];
  List<Map<String, dynamic>> _depolar = [];
  
  Map<String, dynamic>? _secilenKategori;
  Map<String, dynamic>? _secilenDepo;
  String _secilenDurum = 'Normal'; // 'Normal', 'Arızalı', 'Hurda'

  bool _isLoading = true;
  bool _isSubmitting = false;

  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _formVerileriniGetir();

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOut),
    );
    _animController.forward();
  }

  /// Veritabanındaki aktif kategori (`tbl_kategori`) ve depoları (`tbl_depo`) asenkron olarak çeker.
  Future<void> _formVerileriniGetir() async {
    try {
      final client = Supabase.instance.client;

      // Kategorileri ve depoları eş zamanlı sorgula
      final results = await Future.wait([
        client.from('tbl_kategori').select('*').order('kategori_adi'),
        client.from('tbl_depo').select('*').order('depo_adi'),
      ]);

      if (mounted) {
        setState(() {
          _kategoriler = List<Map<String, dynamic>>.from(results[0]);
          _depolar = List<Map<String, dynamic>>.from(results[1]);
          
          // İlk değerleri otomatik seç
          if (_kategoriler.isNotEmpty) _secilenKategori = _kategoriler.first;
          if (_depolar.isNotEmpty) _secilenDepo = _depolar.first;
          
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Form seçenekleri yüklenirken hata oluştu: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  /// Yeni bir kategori eklemek için pop-up pencere açar.
  void _yeniKategoriEkleDialog() {
    final nameController = TextEditingController();
    String selectedType = 'Sarf Malzeme'; // Varsayılan "Sarf Malzeme" (defter, kitap vb. için)
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: AppColors.bgCard,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: AppColors.celikelGold.withValues(alpha: 0.2)),
              ),
              title: const Text(
                'Yeni Kategori Ekle',
                style: TextStyle(
                  fontFamily: 'Inter',
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Eklemek istediğiniz kategori adını ve türünü girin:',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      color: AppColors.textSecondary,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  // Kategori Adı Girişi
                  CustomTextField(
                    controller: nameController,
                    label: 'Kategori Adı',
                    hint: 'Örn: Defter, Kırtasiye, Kitap',
                    prefixIcon: Icons.category_outlined,
                  ),
                  const SizedBox(height: 20),

                  // Kategori Türü Girişi
                  const Text(
                    'Kategori Türü',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      color: AppColors.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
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
                      child: DropdownButton<String>(
                        value: selectedType,
                        isExpanded: true,
                        dropdownColor: AppColors.bgCard,
                        icon: const Padding(
                          padding: EdgeInsets.only(right: 16),
                          child: Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.textHint),
                        ),
                        items: const [
                          DropdownMenuItem(value: 'Donanım', child: Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Text('Donanım (PC, Monitör vb.)', style: TextStyle(color: AppColors.textPrimary)))),
                          DropdownMenuItem(value: 'Sarf Malzeme', child: Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Text('Sarf Malzeme (Defter, Kalem vb.)', style: TextStyle(color: AppColors.textPrimary)))),
                          DropdownMenuItem(value: 'Yazılım', child: Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Text('Yazılım (Lisans vb.)', style: TextStyle(color: AppColors.textPrimary)))),
                          DropdownMenuItem(value: 'Diğer', child: Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Text('Diğer', style: TextStyle(color: AppColors.textPrimary)))),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            setDialogState(() => selectedType = val);
                          }
                        },
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: isSaving ? null : () => Get.back(),
                  child: const Text('İptal', style: TextStyle(fontFamily: 'Inter', color: AppColors.textSecondary)),
                ),
                TextButton(
                  onPressed: isSaving
                      ? null
                      : () async {
                          final ad = nameController.text.trim();
                          if (ad.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Lütfen kategori adı girin.'), backgroundColor: AppColors.error),
                            );
                            return;
                          }

                          setDialogState(() => isSaving = true);

                          try {
                            final client = Supabase.instance.client;
                            
                            // Aynı isimde kategori var mı kontrol et
                            final mevcut = await client
                                .from('tbl_kategori')
                                .select('kategori_id')
                                .ilike('kategori_adi', ad)
                                .maybeSingle();

                            if (mevcut != null) {
                              throw Exception('Bu kategori zaten mevcut.');
                            }

                            final inserted = await client.from('tbl_kategori').insert({
                              'kategori_adi': ad,
                              'tur': selectedType,
                            }).select().single();

                            // Listeyi güncelle ve yeni ekleneni otomatik seç
                            await _formVerileriniGetir();
                            
                            if (mounted) {
                               Map<String, dynamic>? foundKategori;
                               for (var k in _kategoriler) {
                                 if (k['kategori_id'] == inserted['kategori_id']) {
                                   foundKategori = k;
                                   break;
                                 }
                               }
                               setState(() {
                                 _secilenKategori = foundKategori ?? (_kategoriler.isNotEmpty ? _kategoriler.first : null);
                               });
                             }

                            if (mounted) {
                              Get.back();
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('"$ad" kategorisi başarıyla eklendi!'),
                                  backgroundColor: AppColors.success,
                                ),
                              );
                            }
                          } catch (e) {
                            setDialogState(() => isSaving = false);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Kategori eklenirken hata: ${e.toString().replaceAll('Exception: ', '')}'),
                                  backgroundColor: AppColors.error,
                                ),
                              );
                            }
                          }
                        },
                  child: isSaving
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(color: AppColors.celikelGold, strokeWidth: 2),
                        )
                      : const Text(
                          'Ekle',
                          style: TextStyle(fontFamily: 'Inter', color: AppColors.celikelGold, fontWeight: FontWeight.bold),
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  void dispose() {

    _cihazKoduController.dispose();
    _markaModelController.dispose();
    _animController.dispose();
    super.dispose();
  }

  /// Yeni cihaz kaydını veritabanına ekleyen fonksiyon.
  void _urunKaydet() async {
    if (_formKey.currentState!.validate()) {
      if (_secilenKategori == null || _secilenDepo == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Lütfen kategori ve depo seçimlerini tamamlayın.'),
            backgroundColor: AppColors.error,
          ),
        );
        return;
      }

      setState(() => _isSubmitting = true);

      final cihazKodu = _cihazKoduController.text.trim();
      final markaModel = _markaModelController.text.trim();

      try {
        final client = Supabase.instance.client;

        // Cihaz kodunun benzersiz (unique) olup olmadığını denetle
        final mevcutCihaz = await client
            .from('tbl_cihaz')
            .select('cihaz_id')
            .eq('cihaz_kodu', cihazKodu)
            .maybeSingle();

        if (mevcutCihaz != null) {
          throw Exception('Bu cihaz koduyla kayıtlı başka bir ürün zaten var.');
        }

        // Cihazı tbl_cihaz tablosuna kaydet
        final yeniCihaz = await client.from('tbl_cihaz').insert({
          'cihaz_kodu': cihazKodu,
          'marka_model': markaModel,
          'durum': _secilenDurum,
          'kategori_id': _secilenKategori!['kategori_id'],
          'bulundugu_depo_id': _secilenDepo!['depo_id'],
        }).select().single();

        // Yapılan işlemi geçmiş log tablosuna ekle
        await client.from('tbl_islem_gecmisi').insert({
          'islem_tipi': 'STOK_EKLE',
          'cihaz_id': yeniCihaz['cihaz_id'],
          'islem_yapan_id': Get.find<AuthController>().kullanici.value!['kullanici_id'],
        });

        if (mounted) {
          setState(() => _isSubmitting = false);
          
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.check_circle_outline, color: AppColors.success),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '${yeniCihaz['cihaz_kodu']} kodlu cihaz envantere başarıyla eklendi!',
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
          
          Get.back(); // Önceki sayfaya dön
        }
      } catch (e) {
        if (mounted) {
          setState(() => _isSubmitting = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Kayıt oluşturulurken hata: $e', style: const TextStyle(fontFamily: 'Inter')),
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
    return Scaffold(
      backgroundColor: AppColors.bgDark,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Yeni Ürün / Stok Ekle',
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
          _isLoading
              ? const Center(child: CircularProgressIndicator(color: AppColors.celikelGold))
              : SafeArea(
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
                            // Bilgi Mesaj Paneli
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
                                  Icon(Icons.inventory_2_outlined, color: AppColors.celikelGold),
                                  SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      'Envantere yeni bir demirbaş veya donanım eklemek için aşağıdaki bilgileri eksiksiz doldurun.',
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

                            // Cihaz Kodu Giriş Alanı
                            const Text(
                              'Cihaz Seri/Barkod Kodu',
                              style: TextStyle(
                                  fontFamily: 'Inter',
                                  color: AppColors.textPrimary,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600),
                            ),
                            CustomTextField(
                              controller: _cihazKoduController,
                              label: 'Cihaz Kodu',
                              hint: 'Örn: CLK-MON-001',
                              prefixIcon: Icons.qr_code_scanner_rounded,
                              textInputAction: TextInputAction.next,
                              inputFormatters: [CihazKoduFormatter()],
                              textCapitalization: TextCapitalization.characters,
                              validator: (value) {
                                if (value == null || value.trim().isEmpty || value.trim() == 'CLK-') {
                                  return 'Lütfen geçerli bir cihaz kodu girin';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 24),
 
                            // Marka ve Model Giriş Alanı
                            const Text(
                              'Marka ve Model Bilgisi',
                              style: TextStyle(
                                  fontFamily: 'Inter',
                                  color: AppColors.textPrimary,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 12),
                            CustomTextField(
                              controller: _markaModelController,
                              label: 'Marka / Model',
                              hint: 'Örn: Asus ROG Strix G16',
                              prefixIcon: Icons.devices_other_rounded,
                              textInputAction: TextInputAction.next,
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Lütfen marka ve model bilgisini yazın';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 24),

                            // Kategori Seçim Dropdown
                            const Text(
                              'Kategori',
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
                                  child: _buildDropdownContainer(
                                    child: DropdownButtonHideUnderline(
                                      child: DropdownButton<Map<String, dynamic>>(
                                        value: _secilenKategori,
                                        isExpanded: true,
                                        dropdownColor: AppColors.bgCard,
                                        icon: const Padding(
                                          padding: EdgeInsets.only(right: 16),
                                          child: Icon(Icons.keyboard_arrow_down_rounded,
                                              color: AppColors.textHint),
                                        ),
                                        items: _kategoriler.map((kat) {
                                          return DropdownMenuItem<Map<String, dynamic>>(
                                            value: kat,
                                            child: Padding(
                                              padding: const EdgeInsets.symmetric(horizontal: 16),
                                              child: Text(
                                                '${kat['kategori_adi']} (${kat['tur']})',
                                                style: const TextStyle(
                                                    fontFamily: 'Inter',
                                                    color: AppColors.textPrimary,
                                                    fontSize: 14),
                                              ),
                                            ),
                                          );
                                        }).toList(),
                                        onChanged: (value) {
                                          setState(() => _secilenKategori = value);
                                        },
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Container(
                                  height: 56,
                                  width: 56,
                                  decoration: BoxDecoration(
                                    color: AppColors.bgInput,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: AppColors.celikelGold.withValues(alpha: 0.3)),
                                  ),
                                  child: IconButton(
                                    icon: const Icon(Icons.add_rounded, color: AppColors.celikelGold, size: 28),
                                    tooltip: 'Yeni Kategori Ekle',
                                    onPressed: _yeniKategoriEkleDialog,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 24),

                            // Depo Seçim Dropdown
                            const Text(
                              'Konumlandırılacağı Depo',
                              style: TextStyle(
                                  fontFamily: 'Inter',
                                  color: AppColors.textPrimary,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 12),
                            _buildDropdownContainer(
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<Map<String, dynamic>>(
                                  value: _secilenDepo,
                                  isExpanded: true,
                                  dropdownColor: AppColors.bgCard,
                                  icon: const Padding(
                                    padding: EdgeInsets.only(right: 16),
                                    child: Icon(Icons.keyboard_arrow_down_rounded,
                                        color: AppColors.textHint),
                                  ),
                                  items: _depolar.map((depo) {
                                    return DropdownMenuItem<Map<String, dynamic>>(
                                      value: depo,
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 16),
                                        child: Text(
                                          depo['depo_adi'],
                                          style: const TextStyle(
                                              fontFamily: 'Inter',
                                              color: AppColors.textPrimary,
                                              fontSize: 14),
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                  onChanged: (value) {
                                    setState(() => _secilenDepo = value);
                                  },
                                ),
                              ),
                            ),
                            const SizedBox(height: 24),

                            // Cihaz Durumu Dropdown
                            const Text(
                              'Cihazın Durumu',
                              style: TextStyle(
                                  fontFamily: 'Inter',
                                  color: AppColors.textPrimary,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 12),
                            _buildDropdownContainer(
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  value: _secilenDurum,
                                  isExpanded: true,
                                  dropdownColor: AppColors.bgCard,
                                  icon: const Padding(
                                    padding: EdgeInsets.only(right: 16),
                                    child: Icon(Icons.keyboard_arrow_down_rounded,
                                        color: AppColors.textHint),
                                  ),
                                  items: const [
                                    DropdownMenuItem(
                                      value: 'Normal',
                                      child: Padding(
                                        padding: EdgeInsets.symmetric(horizontal: 16),
                                        child: Text('Depoda (Kullanılabilir)',
                                            style: TextStyle(fontFamily: 'Inter', fontSize: 14)),
                                      ),
                                    ),
                                    DropdownMenuItem(
                                      value: 'Arızalı',
                                      child: Padding(
                                        padding: EdgeInsets.symmetric(horizontal: 16),
                                        child: Text('Arızalı (Bakım Lazım)',
                                            style: TextStyle(fontFamily: 'Inter', fontSize: 14)),
                                      ),
                                    ),
                                    DropdownMenuItem(
                                      value: 'Hurda',
                                      child: Padding(
                                        padding: EdgeInsets.symmetric(horizontal: 16),
                                        child: Text('Hurda (Kullanım Dışı)',
                                            style: TextStyle(fontFamily: 'Inter', fontSize: 14)),
                                      ),
                                    ),
                                  ],
                                  onChanged: (value) {
                                    if (value != null) {
                                      setState(() => _secilenDurum = value);
                                    }
                                  },
                                ),
                              ),
                            ),
                            const SizedBox(height: 40),

                            // Stok Kaydet Butonu
                            SizedBox(
                              width: double.infinity,
                              height: 56,
                              child: ElevatedButton(
                                onPressed: _isSubmitting ? null : _urunKaydet,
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
                                            'ÜRÜNÜ STOKA EKLE',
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

  /// Dropdown stillerini TextField ile uyumlu hale getiren sarmalayıcı Container.
  Widget _buildDropdownContainer({required Widget child}) {
    return Container(
      height: 56,
      decoration: BoxDecoration(
        color: AppColors.bgInput,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.celikelGold.withValues(alpha: 0.3)),
      ),
      alignment: Alignment.center,
      child: child,
    );
  }
}
