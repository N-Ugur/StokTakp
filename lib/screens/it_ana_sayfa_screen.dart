import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'zimmet_ver_screen.dart';
import 'iade_ariza_al_screen.dart';
import 'login_screen.dart';
import 'urun_ekle_screen.dart';
import 'kullanici_yonetim_screen.dart';
import 'ariza_takip_yonetim_screen.dart';

/// IT Yetkilisi (Yönetici) Ana Sayfası Dashboard Ekranı.
/// Bu ekranda IT yöneticilerine özel 3 ana işlem kartı sunulur:
/// 1. Zimmet Ver: Cihazları personele zimmetleme akışı
/// 2. İade / Arıza Al: Zimmetli cihazları geri alma ve durum güncelleme akışı
/// 3. Yeni Ürün / Stok Ekle: Envantere sıfırdan cihaz ekleme akışı (Faz 2)
class ItAnaSayfaScreen extends StatefulWidget {
  /// Supabase veritabanından çekilen giriş yapmış kullanıcının detaylı bilgileri (rol, ad-soyad, id)
  final Map<String, dynamic> kullanici;

  const ItAnaSayfaScreen({super.key, required this.kullanici});

  @override
  State<ItAnaSayfaScreen> createState() => _ItAnaSayfaScreenState();
}

class _ItAnaSayfaScreenState extends State<ItAnaSayfaScreen>
    with TickerProviderStateMixin {
  late AnimationController _fadeController; // Sayfa geneli yumuşak açılış (fade-in) animasyonu
  late AnimationController _staggerController; // Kartların sırayla yukarı kayarak (staggered) belirmesi animasyonu
  late Animation<double> _fadeIn;
  int _selectedIndex = 0; // Navigasyon barı için seçili sekme dizini

  String _totalDevices = '—';
  String _assignedDevices = '—';
  String _defectiveDevices = '—';
  String _inStockDevices = '—';

  List<Map<String, dynamic>> _cihazlarListesi = [];
  List<Map<String, dynamic>> _filtrelenmisCihazlarListesi = [];
  bool _cihazlarLoading = true;
  final TextEditingController _cihazAramaController = TextEditingController();

  List<Map<String, dynamic>> _zimmetlerListesi = [];
  List<Map<String, dynamic>> _filtrelenmisZimmetlerListesi = [];
  bool _zimmetlerLoading = true;
  final TextEditingController _zimmetAramaController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _staggerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _fadeIn = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeOut),
    );
    
    // Animasyonları başlat
    _fadeController.forward();
    _staggerController.forward();
    _fetchStats();
    _fetchCihazlar();
    _fetchZimmetler();
  }

  /// Supabase üzerinden envanter istatistiklerini (toplam cihaz, zimmetli, arızalı ve stoktaki adetleri) asenkron çeker.
  Future<void> _fetchStats() async {
    try {
      final client = Supabase.instance.client;

      // 4 ayrı sayımı Future.wait ile paralel ve asenkron çekelim
      final results = await Future.wait([
        client.from('tbl_cihaz').select('cihaz_id'),
        client.from('tbl_cihaz').select('cihaz_id').eq('durum', 'Zimmetli'),
        client.from('tbl_cihaz').select('cihaz_id').eq('durum', 'Arızalı'),
        client.from('tbl_cihaz').select('cihaz_id').eq('durum', 'Normal'),
      ]);

      if (mounted) {
        setState(() {
          _totalDevices = (results[0] as List).length.toString();
          _assignedDevices = (results[1] as List).length.toString();
          _defectiveDevices = (results[2] as List).length.toString();
          _inStockDevices = (results[3] as List).length.toString();
        });
      }
    } catch (e) {
      debugPrint('İstatistikler yüklenirken hata: $e');
    }
  }

  /// Cihaz listesini veritabanından asenkron olarak çeker.
  Future<void> _fetchCihazlar() async {
    if (!mounted) return;
    setState(() => _cihazlarLoading = true);

    try {
      final client = Supabase.instance.client;
      final response = await client
          .from('tbl_cihaz')
          .select('*, tbl_kategori(*), tbl_depo(*)')
          .order('cihaz_kodu');

      if (mounted) {
        setState(() {
          _cihazlarListesi = List<Map<String, dynamic>>.from(response);
          _cihazlariFiltrele(_cihazAramaController.text);
          _cihazlarLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Cihazlar yüklenirken hata: $e');
      if (mounted) {
        setState(() => _cihazlarLoading = false);
      }
    }
  }

  /// Cihaz arama filtresi uygulayan fonksiyon.
  void _cihazlariFiltrele(String query) {
    if (query.trim().isEmpty) {
      setState(() {
        _filtrelenmisCihazlarListesi = List.from(_cihazlarListesi);
      });
      return;
    }

    final q = query.trim().toLowerCase();
    setState(() {
      _filtrelenmisCihazlarListesi = _cihazlarListesi.where((cihaz) {
        final kod = (cihaz['cihaz_kodu'] ?? '').toString().toLowerCase();
        final model = (cihaz['marka_model'] ?? '').toString().toLowerCase();
        final rawDurum = (cihaz['durum'] ?? '').toString().toLowerCase();
        final durum = rawDurum == 'normal' ? 'depoda normal' : rawDurum;
        final katAdi = cihaz['tbl_kategori'] != null
            ? (cihaz['tbl_kategori']['kategori_adi'] ?? '').toString().toLowerCase()
            : '';
        final rawDepo = cihaz['tbl_depo'] != null
            ? (cihaz['tbl_depo']['depo_adi'] ?? '').toString().toLowerCase()
            : '';
        final depoAdi = rawDepo == 'normal' ? 'depoda normal' : rawDepo;

        return kod.contains(q) ||
            model.contains(q) ||
            durum.contains(q) ||
            katAdi.contains(q) ||
            depoAdi.contains(q);
      }).toList();
    });
  }

  /// Tüm zimmet kayıtlarını veritabanından asenkron olarak çeker.
  Future<void> _fetchZimmetler() async {
    if (!mounted) return;
    setState(() => _zimmetlerLoading = true);

    try {
      final client = Supabase.instance.client;
      final response = await client
          .from('tbl_zimmet')
          .select('*, tbl_cihaz(*, tbl_kategori(*)), tbl_kullanici(*)')
          .order('verilis_tarihi', ascending: false);

      if (mounted) {
        setState(() {
          _zimmetlerListesi = List<Map<String, dynamic>>.from(response);
          _zimmetleriFiltrele(_zimmetAramaController.text);
          _zimmetlerLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Zimmetler yüklenirken hata: $e');
      if (mounted) {
        setState(() => _zimmetlerLoading = false);
      }
    }
  }

  /// Zimmet arama filtresi uygulayan fonksiyon.
  void _zimmetleriFiltrele(String query) {
    if (query.trim().isEmpty) {
      setState(() {
        _filtrelenmisZimmetlerListesi = List.from(_zimmetlerListesi);
      });
      return;
    }

    final q = query.trim().toLowerCase();
    setState(() {
      _filtrelenmisZimmetlerListesi = _zimmetlerListesi.where((zimmet) {
        final cihaz = zimmet['tbl_cihaz'] ?? {};
        final kullanici = zimmet['tbl_kullanici'] ?? {};
        
        final personelAd = (kullanici['ad_soyad'] ?? '').toString().toLowerCase();
        final sicil = (kullanici['sicil_no'] ?? '').toString().toLowerCase();
        final model = (cihaz['marka_model'] ?? '').toString().toLowerCase();
        final kod = (cihaz['cihaz_kodu'] ?? '').toString().toLowerCase();
        final durum = (zimmet['durum'] ?? '').toString().toLowerCase();

        return personelAd.contains(q) ||
            sicil.contains(q) ||
            model.contains(q) ||
            kod.contains(q) ||
            durum.contains(q);
      }).toList();
    });
  }

  IconData _getCategoryIcon(String? kategoriAdi) {
    if (kategoriAdi == null) return Icons.devices_other_rounded;
    final name = kategoriAdi.toLowerCase();
    if (name.contains('bilgisayar') || name.contains('laptop') || name.contains('pc')) {
      return Icons.laptop_mac_rounded;
    } else if (name.contains('monitör') || name.contains('ekran') || name.contains('tv')) {
      return Icons.desktop_windows_rounded;
    } else if (name.contains('klavye') || name.contains('fare') || name.contains('mouse') || name.contains('aksesuar')) {
      return Icons.keyboard_rounded;
    }
    return Icons.devices_other_rounded;
  }

  Color _getStatusColor(String? status) {
    switch (status?.toLowerCase()) {
      case 'normal':
        return AppColors.success;
      case 'zimmetli':
      case 'aktif':
        return const Color(0xFF0288D1);
      case 'arızalı':
        return AppColors.warning;
      case 'hurda':
        return AppColors.error;
      default:
        return AppColors.textHint;
    }
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _staggerController.dispose();
    _cihazAramaController.dispose();
    _zimmetAramaController.dispose();
    super.dispose();
  }

  void _cikisYap() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.bgCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
              color: AppColors.celikelGold.withValues(alpha: 0.2), width: 1),
        ),
        title: const Text('Çıkış Yap',
            style: TextStyle(
                fontFamily: 'Inter',
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600)),
        content: const Text('Sistemden çıkış yapmak istediğinize emin misiniz?',
            style: TextStyle(
                fontFamily: 'Inter', color: AppColors.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('İptal',
                style: TextStyle(
                    fontFamily: 'Inter', color: AppColors.textSecondary)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (context) => const LoginScreen()),
                (route) => false,
              );
            },
            child: const Text('Çıkış Yap',
                style: TextStyle(
                    fontFamily: 'Inter',
                    color: AppColors.error,
                    fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  /// Şifre değiştirme dialogunu açar. Mevcut şifre doğrulama ve yeni şifre kontrolü yapar.
  Future<void> _sifreDegistirDialog() async {
    final mevcutSifreCtrl = TextEditingController();
    final yeniSifreCtrl = TextEditingController();
    final yeniSifreTekrarCtrl = TextEditingController();
    bool mevcutGizle = true;
    bool yeniGizle = true;
    bool tekrarGizle = true;
    bool yukleniyor = false;
    final formKey = GlobalKey<FormState>();

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          backgroundColor: AppColors.bgCard,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(
                color: AppColors.celikelGold.withValues(alpha: 0.25), width: 1),
          ),
          title: const Row(
            children: [
              Icon(Icons.lock_outline_rounded,
                  color: AppColors.celikelGold, size: 22),
              SizedBox(width: 10),
              Text('Şifre Değiştir',
                  style: TextStyle(
                      fontFamily: 'Inter',
                      color: AppColors.textPrimary,
                      fontSize: 17,
                      fontWeight: FontWeight.w700)),
            ],
          ),
          content: SizedBox(
            width: 360,
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: mevcutSifreCtrl,
                    obscureText: mevcutGizle,
                    style: const TextStyle(
                        fontFamily: 'Inter', color: AppColors.textPrimary),
                    decoration: InputDecoration(
                      labelText: 'Mevcut Şifre',
                      labelStyle: const TextStyle(
                          fontFamily: 'Inter', color: AppColors.textHint),
                      filled: true,
                      fillColor: AppColors.bgInput,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none),
                      focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                              color: AppColors.celikelGold, width: 1.5)),
                      prefixIcon: const Icon(Icons.lock_rounded,
                          color: AppColors.textHint, size: 20),
                      suffixIcon: IconButton(
                        icon: Icon(
                            mevcutGizle
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            color: AppColors.textHint,
                            size: 20),
                        onPressed: () =>
                            setDlgState(() => mevcutGizle = !mevcutGizle),
                      ),
                    ),
                    validator: (v) =>
                        (v == null || v.isEmpty) ? 'Mevcut şifreyi girin' : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: yeniSifreCtrl,
                    obscureText: yeniGizle,
                    style: const TextStyle(
                        fontFamily: 'Inter', color: AppColors.textPrimary),
                    decoration: InputDecoration(
                      labelText: 'Yeni Şifre',
                      labelStyle: const TextStyle(
                          fontFamily: 'Inter', color: AppColors.textHint),
                      filled: true,
                      fillColor: AppColors.bgInput,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none),
                      focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                              color: AppColors.celikelGold, width: 1.5)),
                      prefixIcon: const Icon(Icons.lock_open_rounded,
                          color: AppColors.textHint, size: 20),
                      suffixIcon: IconButton(
                        icon: Icon(
                            yeniGizle
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            color: AppColors.textHint,
                            size: 20),
                        onPressed: () =>
                            setDlgState(() => yeniGizle = !yeniGizle),
                      ),
                    ),
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'Yeni şifreyi girin';
                      if (v.length < 4) return 'Şifre en az 4 karakter olmalı';
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: yeniSifreTekrarCtrl,
                    obscureText: tekrarGizle,
                    style: const TextStyle(
                        fontFamily: 'Inter', color: AppColors.textPrimary),
                    decoration: InputDecoration(
                      labelText: 'Yeni Şifre (Tekrar)',
                      labelStyle: const TextStyle(
                          fontFamily: 'Inter', color: AppColors.textHint),
                      filled: true,
                      fillColor: AppColors.bgInput,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none),
                      focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                              color: AppColors.celikelGold, width: 1.5)),
                      prefixIcon: const Icon(Icons.lock_clock_outlined,
                          color: AppColors.textHint, size: 20),
                      suffixIcon: IconButton(
                        icon: Icon(
                            tekrarGizle
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            color: AppColors.textHint,
                            size: 20),
                        onPressed: () =>
                            setDlgState(() => tekrarGizle = !tekrarGizle),
                      ),
                    ),
                    validator: (v) {
                      if (v == null || v.isEmpty)
                        return 'Şifreyi tekrar girin';
                      if (v != yeniSifreCtrl.text)
                        return 'Şifreler eşleşmiyor';
                      return null;
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: yukleniyor ? null : () => Navigator.pop(ctx),
              child: const Text('İptal',
                  style: TextStyle(
                      fontFamily: 'Inter', color: AppColors.textSecondary)),
            ),
            ElevatedButton(
              onPressed: yukleniyor
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setDlgState(() => yukleniyor = true);
                      try {
                        final client = Supabase.instance.client;
                        final kullaniciId =
                            widget.kullanici['kullanici_id'];
                        // Mevcut şifre doğrulama
                        final kontrol = await client
                            .from('tbl_kullanici')
                            .select('kullanici_id')
                            .eq('kullanici_id', kullaniciId)
                            .eq('sifre', mevcutSifreCtrl.text.trim())
                            .maybeSingle();
                        if (kontrol == null) {
                          setDlgState(() => yukleniyor = false);
                          if (ctx.mounted) {
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              const SnackBar(
                                content: Text('Mevcut şifre hatalı!'),
                                backgroundColor: AppColors.error,
                              ),
                            );
                          }
                          return;
                        }
                        // Yeni şifre güncelleme
                        await client
                            .from('tbl_kullanici')
                            .update({'sifre': yeniSifreCtrl.text.trim()})
                            .eq('kullanici_id', kullaniciId);
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Row(
                                children: [
                                  Icon(Icons.check_circle_rounded,
                                      color: Colors.white, size: 20),
                                  SizedBox(width: 10),
                                  Text('Şifreniz başarıyla değiştirildi!',
                                      style: TextStyle(
                                          fontFamily: 'Inter',
                                          color: Colors.white)),
                                ],
                              ),
                              backgroundColor: AppColors.success,
                            ),
                          );
                        }
                      } catch (e) {
                        setDlgState(() => yukleniyor = false);
                        if (ctx.mounted) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            SnackBar(
                              content: Text('Hata: $e'),
                              backgroundColor: AppColors.error,
                            ),
                          );
                        }
                      }
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.celikelGold,
                foregroundColor: AppColors.celikelDarkest,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              ),
              child: yukleniyor
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: AppColors.celikelDarkest))
                  : const Text('Kaydet',
                      style: TextStyle(
                          fontFamily: 'Inter', fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
    mevcutSifreCtrl.dispose();
    yeniSifreCtrl.dispose();
    yeniSifreTekrarCtrl.dispose();
  }

  void _showComingSoon(String title) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.info_outline, color: AppColors.celikelGold, size: 18),
            const SizedBox(width: 10),
            Text('$title — yakında aktif edilecek',
                style: const TextStyle(fontFamily: 'Inter', fontSize: 13,
                    color: AppColors.textPrimary)),
          ],
        ),
        backgroundColor: AppColors.bgCard,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: AppColors.celikelGold.withValues(alpha: 0.3)),
        ),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 2),
      ),
    );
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
              child: FadeTransition(
                opacity: _fadeIn,
                child: _buildBodyContent(),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  /// Seçili sekmeye göre ana gövde içeriğini döndürür.
  Widget _buildBodyContent() {
    switch (_selectedIndex) {
      case 0:
        return RefreshIndicator(
          onRefresh: _fetchStats,
          color: AppColors.celikelGold,
          backgroundColor: AppColors.bgCard,
          child: Column(
            children: [
              _buildAppBar(),
              _buildRoleBadge(),
              const SizedBox(height: 12),
              _buildWelcomeHeader(),
              const SizedBox(height: 16),
              Expanded(
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  child: Column(
                    children: [
                      _buildActionCards(),
                      _buildQuickStats(),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      case 1:
        return _buildCihazlarView();
      case 2:
        return _buildZimmetlerView();
      case 3:
        return _buildProfileView();
      default:
        return const SizedBox.shrink();
    }
  }

  /// Envanterdeki tüm cihazları ve durumlarını arama özellikli listeleyen görünüm.
  Widget _buildCihazlarView() {
    return Column(
      children: [
        _buildAppBar(),
        // Arama Kutusu
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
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
              controller: _cihazAramaController,
              onChanged: _cihazlariFiltrele,
              style: const TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary, fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Cihaz kodu, marka, kategori veya depo ara...',
                prefixIcon: const Icon(Icons.search_rounded, color: AppColors.textHint, size: 20),
                suffixIcon: _cihazAramaController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded, color: AppColors.textHint, size: 18),
                        onPressed: () {
                          _cihazAramaController.clear();
                          _cihazlariFiltrele('');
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
        ),
        
        // Liste Alanı
        Expanded(
          child: _cihazlarLoading
              ? const Center(child: CircularProgressIndicator(color: AppColors.celikelGold))
              : RefreshIndicator(
                  onRefresh: _fetchCihazlar,
                  color: AppColors.celikelGold,
                  backgroundColor: AppColors.bgCard,
                  child: _filtrelenmisCihazlarListesi.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                          children: [
                            SizedBox(height: MediaQuery.of(context).size.height * 0.2),
                            const Center(
                              child: Column(
                                children: [
                                  Icon(Icons.devices_outlined, color: AppColors.textHint, size: 48),
                                  SizedBox(height: 16),
                                  Text(
                                    'Kayıtlı cihaz bulunamadı.',
                                    style: TextStyle(fontFamily: 'Inter', color: AppColors.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        )
                      : ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                          itemCount: _filtrelenmisCihazlarListesi.length,
                          itemBuilder: (context, index) {
                            final cihaz = _filtrelenmisCihazlarListesi[index];
                            final katAdi = cihaz['tbl_kategori'] != null
                                ? cihaz['tbl_kategori']['kategori_adi']
                                : 'Genel';
                            final rawDepo = cihaz['tbl_depo'] != null
                                ? cihaz['tbl_depo']['depo_adi']
                                : 'Merkez Depo';
                            final depoAdi = (rawDepo == 'Normal' || rawDepo == 'normal') ? 'Depoda' : rawDepo;
                            final durum = cihaz['durum'] ?? 'Normal';
                            final durumRenk = _getStatusColor(durum);

                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: AppColors.bgCard,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: AppColors.celikelGold.withValues(alpha: 0.1),
                                  ),
                                ),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                  leading: Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: AppColors.celikelDark,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Icon(
                                      _getCategoryIcon(katAdi),
                                      color: AppColors.celikelGold,
                                      size: 22,
                                    ),
                                  ),
                                  title: Text(
                                    cihaz['marka_model'] ?? 'Bilinmeyen Cihaz',
                                    style: const TextStyle(
                                      fontFamily: 'Inter',
                                      color: AppColors.textPrimary,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  subtitle: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const SizedBox(height: 4),
                                      Text(
                                        'Kod: ${cihaz['cihaz_kodu']}',
                                        style: const TextStyle(
                                          fontFamily: 'Inter',
                                          color: AppColors.textSecondary,
                                          fontSize: 12,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '$katAdi • $depoAdi',
                                        style: const TextStyle(
                                          fontFamily: 'Inter',
                                          color: AppColors.textHint,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ),
                                  trailing: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: durumRenk.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: durumRenk.withValues(alpha: 0.3)),
                                    ),
                                    child: Text(
                                      (durum.toLowerCase() == 'normal') ? 'DEPODA' : durum.toUpperCase(),
                                      style: TextStyle(
                                        fontFamily: 'Inter',
                                        color: durumRenk,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  onTap: () => _showCihazDetayBottomSheet(cihaz),
                                ),
                              ),
                            );
                          },
                        ),
                ),
        ),
      ],
    );
  }

  /// Cihaz detayını ve eğer zimmetliyse kimde olduğunu gösteren BottomSheet.
  void _showCihazDetayBottomSheet(Map<String, dynamic> cihaz) {
    final int cihazId = cihaz['cihaz_id'];
    final String durum = cihaz['durum'] ?? 'Normal';
    final bool isZimmetli = durum.toLowerCase() == 'zimmetli';
    final kat = cihaz['tbl_kategori'] ?? {};
    final depo = cihaz['tbl_depo'] ?? {};
    
    Map<String, dynamic>? activeZimmet;
    bool isQuerying = isZimmetli;
    
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.bgCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            if (isQuerying && activeZimmet == null) {
              Supabase.instance.client
                  .from('tbl_zimmet')
                  .select('*, tbl_kullanici(*)')
                  .eq('cihaz_id', cihazId)
                  .eq('durum', 'Aktif')
                  .maybeSingle()
                  .then((response) {
                    if (sheetCtx.mounted) {
                      setSheetState(() {
                        activeZimmet = response;
                        isQuerying = false;
                      });
                    }
                  }).catchError((e) {
                    if (sheetCtx.mounted) {
                      setSheetState(() {
                        isQuerying = false;
                      });
                    }
                  });
            }
            
            final durumRenk = _getStatusColor(durum);
            
            return Container(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          cihaz['marka_model'] ?? 'Bilinmeyen Cihaz',
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            color: AppColors.textPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: durumRenk.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: durumRenk.withValues(alpha: 0.3)),
                        ),
                        child: Text(
                          (durum.toLowerCase() == 'normal') ? 'DEPODA' : durum.toUpperCase(),
                          style: TextStyle(
                            fontFamily: 'Inter',
                            color: durumRenk,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Cihaz Kodu: ${cihaz['cihaz_kodu']} • Kategori: ${kat['kategori_adi'] ?? 'Genel'}',
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  const Divider(color: Color(0xFF1E4A5E), height: 32),
                  
                  const Text(
                    'DEPO BİLGİSİ',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      color: AppColors.celikelGold,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    depo['depo_adi'] == 'Normal' ? 'Depoda (Merkez Depo)' : (depo['depo_adi'] ?? 'Belirtilmemiş'),
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      color: AppColors.textPrimary,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  if (isZimmetli) ...[
                    const Text(
                      'ZİMMET DURUMU (KİMDE?)',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        color: AppColors.celikelGold,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 6),
                    if (isQuerying)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(8.0),
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(color: AppColors.celikelGold, strokeWidth: 2),
                          ),
                        ),
                      )
                    else if (activeZimmet == null)
                      const Text(
                        'Aktif zimmet kaydı veritabanında bulunamadı.',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          color: AppColors.error,
                          fontSize: 13,
                        ),
                      )
                    else ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.bgDark,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.celikelGold.withValues(alpha: 0.15)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.person_pin_outlined, color: AppColors.celikelGold, size: 18),
                                const SizedBox(width: 8),
                                Text(
                                  activeZimmet!['tbl_kullanici']?['ad_soyad'] ?? 'Bilinmeyen Kullanıcı',
                                  style: const TextStyle(
                                    fontFamily: 'Inter',
                                    color: AppColors.textPrimary,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Sicil No: ${activeZimmet!['tbl_kullanici']?['sicil_no'] ?? '-'}',
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                color: AppColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Zimmet Tarihi: ${activeZimmet!['verilis_tarihi'] != null ? activeZimmet!['verilis_tarihi'].toString().split('T')[0] : '-'}',
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                color: AppColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ] else ...[
                    const Text(
                      'ZİMMET DURUMU',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        color: AppColors.celikelGold,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Bu cihaz şu anda kimseye zimmetli değildir.',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        color: AppColors.textSecondary,
                        fontSize: 13,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                ],
              ),
            );
          },
        );
      }
    );
  }

  /// Tüm şirket içi zimmet kayıtlarını arama özellikli listeleyen görünüm.
  Widget _buildZimmetlerView() {
    return Column(
      children: [
        _buildAppBar(),
        // Arama Kutusu
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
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
              controller: _zimmetAramaController,
              onChanged: _zimmetleriFiltrele,
              style: const TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary, fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Personel adı, sicil, cihaz veya durum ara...',
                prefixIcon: const Icon(Icons.search_rounded, color: AppColors.textHint, size: 20),
                suffixIcon: _zimmetAramaController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded, color: AppColors.textHint, size: 18),
                        onPressed: () {
                          _zimmetAramaController.clear();
                          _zimmetleriFiltrele('');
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
        ),
        
        // Liste Alanı
        Expanded(
          child: _zimmetlerLoading
              ? const Center(child: CircularProgressIndicator(color: AppColors.celikelGold))
              : RefreshIndicator(
                  onRefresh: _fetchZimmetler,
                  color: AppColors.celikelGold,
                  backgroundColor: AppColors.bgCard,
                  child: _filtrelenmisZimmetlerListesi.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                          children: [
                            SizedBox(height: MediaQuery.of(context).size.height * 0.2),
                            const Center(
                              child: Column(
                                children: [
                                  Icon(Icons.assignment_outlined, color: AppColors.textHint, size: 48),
                                  SizedBox(height: 16),
                                  Text(
                                    'Zimmet kaydı bulunamadı.',
                                    style: TextStyle(fontFamily: 'Inter', color: AppColors.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        )
                      : ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                          itemCount: _filtrelenmisZimmetlerListesi.length,
                          itemBuilder: (context, index) {
                            final zimmet = _filtrelenmisZimmetlerListesi[index];
                            final cihaz = zimmet['tbl_cihaz'] ?? {};
                            final kullanici = zimmet['tbl_kullanici'] ?? {};
                            
                            final personelAd = kullanici['ad_soyad'] ?? 'Bilinmeyen Personel';
                            final sicil = kullanici['sicil_no'] ?? '—';
                            final model = cihaz['marka_model'] ?? 'Bilinmeyen Cihaz';
                            final kod = cihaz['cihaz_kodu'] ?? '—';
                            final durum = zimmet['durum'] ?? 'Aktif';
                            
                            final katAdi = cihaz['tbl_kategori'] != null
                                ? cihaz['tbl_kategori']['kategori_adi']
                                : 'Genel';
                            
                            final durumRenk = _getStatusColor(durum);
                            final tarih = (zimmet['verilis_tarihi'] as String?)?.split('T').first ?? '—';

                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: AppColors.bgCard,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: AppColors.celikelGold.withValues(alpha: 0.1),
                                  ),
                                ),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                  leading: Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: AppColors.celikelDark,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Icon(
                                      _getCategoryIcon(katAdi),
                                      color: AppColors.celikelGold,
                                      size: 22,
                                    ),
                                  ),
                                  title: Text(
                                    personelAd,
                                    style: const TextStyle(
                                      fontFamily: 'Inter',
                                      color: AppColors.textPrimary,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  subtitle: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const SizedBox(height: 4),
                                      Text(
                                        'Sicil: $sicil • Cihaz: $model',
                                        style: const TextStyle(
                                          fontFamily: 'Inter',
                                          color: AppColors.textSecondary,
                                          fontSize: 12,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Kod: $kod • Tarih: $tarih',
                                        style: const TextStyle(
                                          fontFamily: 'Inter',
                                          color: AppColors.textHint,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ),
                                  trailing: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: durumRenk.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: durumRenk.withValues(alpha: 0.3)),
                                    ),
                                    child: Text(
                                      durum.toUpperCase(),
                                      style: TextStyle(
                                        fontFamily: 'Inter',
                                        color: durumRenk,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
        ),
      ],
    );
  }



  Widget _buildProfileView() {
    final String adSoyad = widget.kullanici['ad_soyad']?.toString() ?? 'Bilinmeyen Kullanıcı';
    final String sicilNo = widget.kullanici['sicil_no']?.toString() ?? '—';
    
    // Rol adını List veya Map olma durumuna göre güvenli şekilde al
    String rolAdi = 'IT Yetkilisi';
    if (widget.kullanici['tbl_rol'] != null) {
      final tblRol = widget.kullanici['tbl_rol'];
      if (tblRol is Map) {
        rolAdi = tblRol['rol_adi']?.toString() ?? 'IT Yetkilisi';
      } else if (tblRol is List && tblRol.isNotEmpty) {
        rolAdi = tblRol.first['rol_adi']?.toString() ?? 'IT Yetkilisi';
      }
    }
    
    // Ad soyad baş harflerinden avatar metni oluştur (boşluk durumlarını ve boş stringleri güvenli şekilde eler)
    String basHarfler = 'IT';
    if (adSoyad.trim().isNotEmpty) {
      try {
        basHarfler = adSoyad
            .split(' ')
            .where((s) => s.trim().isNotEmpty)
            .map((s) => s[0])
            .take(2)
            .join('')
            .toUpperCase();
      } catch (e) {
        debugPrint('Baş harf oluşturulurken hata: $e');
      }
    }

    return Column(
      children: [
        _buildAppBar(),
        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                const SizedBox(height: 12),
                
                // Profil Bilgi Kartı
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.bgCard,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColors.celikelGold.withValues(alpha: 0.25),
                      width: 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.25),
                        blurRadius: 16,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 40,
                        backgroundColor: AppColors.celikelGold.withValues(alpha: 0.15),
                        child: Text(
                          basHarfler,
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            color: AppColors.celikelGold,
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        adSoyad,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          color: AppColors.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          gradient: AppColors.buttonGradient,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          rolAdi.toUpperCase(),
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            color: AppColors.celikelDarkest,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Divider(color: Color(0xFF1E4A5E), height: 1),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          Column(
                            children: [
                              const Text('Sicil No',
                                  style: TextStyle(fontFamily: 'Inter', color: AppColors.textHint, fontSize: 11)),
                              const SizedBox(height: 4),
                              Text(sicilNo,
                                  style: const TextStyle(
                                      fontFamily: 'Inter', color: AppColors.textPrimary, fontSize: 15, fontWeight: FontWeight.w600)),
                            ],
                          ),
                          Container(width: 1, height: 24, color: const Color(0xFF1E4A5E)),
                          const Column(
                            children: [
                              Text('Yetki Düzeyi',
                                  style: TextStyle(fontFamily: 'Inter', color: AppColors.textHint, fontSize: 11)),
                              SizedBox(height: 4),
                              Text('Yönetici',
                                  style: TextStyle(
                                      fontFamily: 'Inter', color: AppColors.textPrimary, fontSize: 15, fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                
                // İşlem Seçenekleri
                // Kullanıcı Yönetim Kartı
                _ProfileOptionCard(
                  icon: Icons.manage_accounts_rounded,
                  title: 'Kullanıcı Hesaplarını Yönet',
                  subtitle: 'Yeni kullanıcı ekle, sil ve yetkilendir',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => KullaniciYonetimScreen(kullanici: widget.kullanici),
                      ),
                    ).then((_) {
                      // Silme veya ekleme yapılmış olabileceğinden istatistikleri ve veriyi güncelle
                      _fetchStats();
                    });
                  },
                ),
                const SizedBox(height: 12),

                // Şifre Değiştir Kartı
                _ProfileOptionCard(
                  icon: Icons.lock_reset_rounded,
                  title: 'Şifre Değiştir',
                  subtitle: 'Hesabınızın giriş şifresini güncelleyin',
                  onTap: _sifreDegistirDialog,
                ),
                const SizedBox(height: 12),
                
                // Çıkış Yap Kartı
                _ProfileOptionCard(
                  icon: Icons.logout_rounded,
                  title: 'Oturumu Kapat',
                  subtitle: 'Güvenli çıkış gerçekleştirin',
                  iconColor: AppColors.error,
                  onTap: _cikisYap,
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ─── AppBar ────────────────────────────────────────────────────────────────
  Widget _buildAppBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 16, 10),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: AppColors.celikelGold.withValues(alpha: 0.5),
                  width: 1.5),
              boxShadow: [
                BoxShadow(
                    color: AppColors.celikelGold.withValues(alpha: 0.3),
                    blurRadius: 10,
                    offset: const Offset(0, 3)),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Image.asset(
                  'assets/images/celikel_logo.jpg',
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Icon(
                      Icons.emoji_events_outlined,
                      color: AppColors.celikelGold,
                      size: 22),
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Çelikel IT Envanter',
                    style: TextStyle(
                        fontFamily: 'Inter',
                        color: AppColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w700)),
                Text('Sicil: ${widget.kullanici['sicil_no']}',
                    style: const TextStyle(
                        fontFamily: 'Inter',
                        color: AppColors.textSecondary,
                        fontSize: 12)),
              ],
            ),
          ),
          // Bildirim butonu
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.notifications_outlined,
                    color: AppColors.textSecondary, size: 24),
                onPressed: () => _showComingSoon('Bildirimler'),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                      color: AppColors.error, shape: BoxShape.circle),
                ),
              ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.logout_rounded,
                color: AppColors.textSecondary, size: 22),
            onPressed: _cikisYap,
          ),
        ],
      ),
    );
  }

  // ─── Rol Rozeti ────────────────────────────────────────────────────────────
  Widget _buildRoleBadge() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              gradient: AppColors.buttonGradient,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                    color: AppColors.celikelGold.withValues(alpha: 0.35),
                    blurRadius: 8),
              ],
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.admin_panel_settings_outlined,
                    color: AppColors.celikelDarkest, size: 13),
                SizedBox(width: 5),
                Text('IT YETKİLİSİ',
                    style: TextStyle(
                        fontFamily: 'Inter',
                        color: AppColors.celikelDarkest,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Text('• Tam Yetki',
              style: TextStyle(
                  fontFamily: 'Inter',
                  color: AppColors.textHint,
                  fontSize: 12)),
        ],
      ),
    );
  }

  // ─── Hoşgeldiniz başlığı ────────────────────────────────────────────────────
  Widget _buildWelcomeHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('İşlem seçin',
                    style: TextStyle(
                        fontFamily: 'Inter',
                        color: AppColors.textPrimary,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.5)),
                const SizedBox(height: 4),
                Text('Ne yapmak istersiniz?',
                    style: TextStyle(
                        fontFamily: 'Inter',
                        color: AppColors.textHint,
                        fontSize: 13)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── 3 Ana Kart ────────────────────────────────────────────────────────────
  Widget _buildActionCards() {
    final cards = [
      _ActionCard(
        icon: Icons.assignment_add,
        title: 'Zimmet Ver',
        subtitle: 'Personele cihaz veya malzeme zimmetle',
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFDB913), Color(0xFFE09A00)],
        ),
        iconBgColor: const Color(0xFFFFF3CC),
        iconColor: const Color(0xFF7A5000),
        textColor: const Color(0xFF0A1C25),
        subtextColor: const Color(0xFF3D2800),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ZimmetVerScreen(kullanici: widget.kullanici),
            ),
          );
        },
      ),
      _ActionCard(
        icon: Icons.assignment_return_outlined,
        title: 'İade / Arıza Al',
        subtitle: 'Cihaz iadesi veya arıza kaydı oluştur',
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1E5266), Color(0xFF132D3A)],
        ),
        iconBgColor: const Color(0xFF173B4A),
        iconColor: AppColors.celikelGoldLight,
        textColor: AppColors.textPrimary,
        subtextColor: AppColors.textSecondary,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => IadeArizaAlScreen(kullanici: widget.kullanici),
            ),
          );
        },
        borderColor: AppColors.celikelGold.withValues(alpha: 0.25),
      ),
      _ActionCard(
        icon: Icons.add_box_outlined,
        title: 'Yeni Ürün / Stok Ekle',
        subtitle: 'Envantere yeni cihaz veya sarf malzeme ekle',
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1E5266), Color(0xFF132D3A)],
        ),
        iconBgColor: const Color(0xFF173B4A),
        iconColor: AppColors.celikelGoldLight,
        textColor: AppColors.textPrimary,
        subtextColor: AppColors.textSecondary,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => UrunEkleScreen(kullanici: widget.kullanici),
            ),
          );
        },
        borderColor: AppColors.celikelGold.withValues(alpha: 0.25),
      ),
      _ActionCard(
        icon: Icons.construction_rounded,
        title: 'Arıza & Servis Takibi',
        subtitle: 'Açık arıza taleplerini ve servis süreçlerini yönet',
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1E5266), Color(0xFF132D3A)],
        ),
        iconBgColor: const Color(0xFF173B4A),
        iconColor: AppColors.celikelGoldLight,
        textColor: AppColors.textPrimary,
        subtextColor: AppColors.textSecondary,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ArizaTakipYonetimScreen(kullanici: widget.kullanici),
            ),
          );
        },
        borderColor: AppColors.celikelGold.withValues(alpha: 0.25),
      ),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: List.generate(cards.length, (i) {
          final delay = i * 0.18;
          final anim = Tween<double>(begin: 0.0, end: 1.0).animate(
            CurvedAnimation(
              parent: _staggerController,
              curve: Interval(delay, (delay + 0.55).clamp(0, 1),
                  curve: Curves.easeOutCubic),
            ),
          );
          return AnimatedBuilder(
            animation: anim,
            builder: (_, child) => Transform.translate(
              offset: Offset(0, 40 * (1 - anim.value)),
              child: Opacity(opacity: anim.value, child: child),
            ),
            child: Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: _ActionCardWidget(card: cards[i]),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildQuickStats() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.bgCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: AppColors.celikelGold.withValues(alpha: 0.15), width: 1),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _QuickStat(label: 'Toplam\nCihaz', value: _totalDevices,
                icon: Icons.devices_outlined),
            _divider(),
            _QuickStat(label: 'Zimmetli', value: _assignedDevices,
                icon: Icons.person_pin_outlined),
            _divider(),
            _QuickStat(label: 'Arızalı', value: _defectiveDevices,
                icon: Icons.build_circle_outlined,
                valueColor: AppColors.warning),
            _divider(),
            _QuickStat(label: 'Stokta', value: _inStockDevices,
                icon: Icons.inventory_2_outlined,
                valueColor: AppColors.success),
          ],
        ),
      ),
    );
  }

  Widget _divider() => Container(
      width: 1, height: 32,
      color: AppColors.celikelGold.withValues(alpha: 0.15));

  // ─── Bottom Navigation ─────────────────────────────────────────────────────
  Widget _buildBottomNav() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        border: Border(
            top: BorderSide(
                color: AppColors.celikelGold.withValues(alpha: 0.15),
                width: 1)),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 20,
              offset: const Offset(0, -5)),
        ],
      ),
      child: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (i) {
          setState(() {
            _selectedIndex = i;
          });
          if (i == 1) {
            _fetchCihazlar();
          } else if (i == 2) {
            _fetchZimmetler();
          } else if (i == 0) {
            _fetchStats();
          }
        },
        backgroundColor: Colors.transparent,
        elevation: 0,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: AppColors.celikelGold,
        unselectedItemColor: AppColors.textHint,
        selectedLabelStyle: const TextStyle(
            fontFamily: 'Inter', fontSize: 11, fontWeight: FontWeight.w600),
        unselectedLabelStyle: const TextStyle(fontFamily: 'Inter', fontSize: 11),
        items: const [
          BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home_rounded),
              label: 'Ana Sayfa'),
          BottomNavigationBarItem(
              icon: Icon(Icons.devices_outlined),
              activeIcon: Icon(Icons.devices),
              label: 'Cihazlar'),
          BottomNavigationBarItem(
              icon: Icon(Icons.assignment_outlined),
              activeIcon: Icon(Icons.assignment),
              label: 'Zimmetler'),
          BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              activeIcon: Icon(Icons.person),
              label: 'Profil'),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// Yardımcı Sınıflar
// ═══════════════════════════════════════════════════════════════════════════════

class _ActionCard {
  final IconData icon;
  final String title;
  final String subtitle;
  final LinearGradient gradient;
  final Color iconBgColor;
  final Color iconColor;
  final Color textColor;
  final Color subtextColor;
  final VoidCallback onTap;
  final Color? borderColor;

  const _ActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.gradient,
    required this.iconBgColor,
    required this.iconColor,
    required this.textColor,
    required this.subtextColor,
    required this.onTap,
    this.borderColor,
  });
}

class _ActionCardWidget extends StatefulWidget {
  final _ActionCard card;
  const _ActionCardWidget({required this.card});

  @override
  State<_ActionCardWidget> createState() => _ActionCardWidgetState();
}

class _ActionCardWidgetState extends State<_ActionCardWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _pressCtrl;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _pressCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 120));
    _scale = Tween<double>(begin: 1.0, end: 0.97)
        .animate(CurvedAnimation(parent: _pressCtrl, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _pressCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _pressCtrl.forward(),
      onTapUp: (_) {
        _pressCtrl.reverse();
        widget.card.onTap();
      },
      onTapCancel: () => _pressCtrl.reverse(),
      child: AnimatedBuilder(
        animation: _scale,
        builder: (_, child) =>
            Transform.scale(scale: _scale.value, child: child),
        child: Container(
          height: 110,
          decoration: BoxDecoration(
            gradient: widget.card.gradient,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: widget.card.borderColor ?? Colors.transparent,
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.25),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
          child: Row(
            children: [
              // İkon kutusu
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: widget.card.iconBgColor,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(widget.card.icon,
                    color: widget.card.iconColor, size: 30),
              ),
              const SizedBox(width: 18),
              // Metin
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      widget.card.title,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        color: widget.card.textColor,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      widget.card.subtitle,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        color: widget.card.subtextColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              // Ok ikonu
              Icon(
                Icons.arrow_forward_ios_rounded,
                color: widget.card.iconColor.withValues(alpha: 0.7),
                size: 18,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickStat extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color valueColor;

  const _QuickStat({
    required this.label,
    required this.value,
    required this.icon,
    this.valueColor = AppColors.celikelGold,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: valueColor, size: 18),
        const SizedBox(height: 4),
        Text(value,
            style: TextStyle(
                fontFamily: 'Inter',
                color: valueColor,
                fontSize: 16,
                fontWeight: FontWeight.w700)),
        const SizedBox(height: 2),
        Text(label,
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontFamily: 'Inter',
                color: AppColors.textHint,
                fontSize: 10,
                height: 1.3)),
      ],
    );
  }
}

/// Profil sekmesindeki yönlendirme kartları için kullanılan özelleştirilmiş buton bileşeni.
class _ProfileOptionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color iconColor;
  final VoidCallback onTap;

  const _ProfileOptionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.iconColor = AppColors.celikelGold,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.celikelGold.withValues(alpha: 0.1)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: iconColor, size: 24),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          color: AppColors.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          color: AppColors.textHint,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: AppColors.textHint,
                  size: 14,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
