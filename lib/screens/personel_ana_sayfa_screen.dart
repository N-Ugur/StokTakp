import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'login_screen.dart';

/// Normal Personel (Kullanıcı) Ana Sayfası Dashboard Ekranı.
/// Bu ekranda normal şirket çalışanlarına kendi zimmetli cihazlarını inceleme ve arıza kaydı bildirme seçenekleri sunulur:
/// 1. Üzerimdeki Cihazlar: Supabase veritabanında aktif olarak kendilerine zimmetlenmiş donanımların listesi
/// 2. Arıza Bildir: Bir cihaz için arıza kaydı oluşturma akışı (Faz 2)
class PersonelAnaSayfaScreen extends StatefulWidget {
  /// Giriş yapan personelin Supabase üzerinden çekilen verileri (id, ad-soyad, sicil no)
  final Map<String, dynamic> kullanici;

  const PersonelAnaSayfaScreen({super.key, required this.kullanici});

  @override
  State<PersonelAnaSayfaScreen> createState() =>
      _PersonelAnaSayfaScreenState();
}

class _PersonelAnaSayfaScreenState extends State<PersonelAnaSayfaScreen>
    with TickerProviderStateMixin {
  late AnimationController _fadeController; // Sayfa yüklenirken fade-in etkisi
  late AnimationController _staggerController; // Kartların animasyonlu yükselişi
  late Animation<double> _fadeIn;
  int _selectedIndex = 0; // Navigasyon barı aktif sekme indeksi

  // Cihazlarım sekmesi verileri
  List<Map<String, dynamic>> _cihazlarim = [];
  List<Map<String, dynamic>> _cihazlarimFiltered = [];
  bool _cihazlarimLoading = true;
  final TextEditingController _cihazSearchController = TextEditingController();

  // Arıza Bildir sekmesi verileri
  List<Map<String, dynamic>> _aktifZimmetler = [];
  Map<String, dynamic>? _secilenZimmet;
  bool _arizaLoading = true;
  bool _arizaSubmitting = false;
  final _arizaFormKey = GlobalKey<FormState>();
  final TextEditingController _arizaAciklamaController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 700));
    _staggerController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1100));
    _fadeIn = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _fadeController, curve: Curves.easeOut));
    
    // Animasyonları başlat
    _fadeController.forward();
    _staggerController.forward();
    _verileriGetir();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _staggerController.dispose();
    _cihazSearchController.dispose();
    _arizaAciklamaController.dispose();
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
        content: const Text(
            'Sistemden çıkış yapmak istediğinize emin misiniz?',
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
                      if (v == null || v.isEmpty) return 'Şifreyi tekrar girin';
                      if (v != yeniSifreCtrl.text) return 'Şifreler eşleşmiyor';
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
                        final kullaniciId = widget.kullanici['kullanici_id'];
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



  /// Supabase üzerinden, giriş yapmış personele ait aktif zimmet kayıtlarını ve cihaz detaylarını çeker.
  Future<void> _verileriGetir() async {
    if (!mounted) return;
    setState(() {
      _cihazlarimLoading = true;
      _arizaLoading = true;
    });

    try {
      final client = Supabase.instance.client;
      final userId = widget.kullanici['kullanici_id'];

      final response = await client
          .from('tbl_zimmet')
          .select('*, tbl_cihaz(*)')
          .eq('kullanici_id', userId)
          .eq('durum', 'Aktif')
          .order('verilis_tarihi', ascending: false);

      if (mounted) {
        setState(() {
          _cihazlarim = List<Map<String, dynamic>>.from(response);
          _aktifZimmetler = _cihazlarim;
          if (_aktifZimmetler.isNotEmpty) {
            _secilenZimmet = _aktifZimmetler.first;
          } else {
            _secilenZimmet = null;
          }
          _cihazlarimLoading = false;
          _arizaLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _cihazlarimLoading = false;
          _arizaLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Veriler yüklenirken hata oluştu: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  void _cihazlarimFiltrele(String query) {
    setState(() {
      if (query.isEmpty) {
        _cihazlarimFiltered = [];
      } else {
        _cihazlarimFiltered = _cihazlarim.where((zimmet) {
          final cihaz = zimmet['tbl_cihaz'] ?? {};
          final markaModel = (cihaz['marka_model'] ?? '').toString().toLowerCase();
          final kod = (cihaz['cihaz_kodu'] ?? '').toString().toLowerCase();
          return markaModel.contains(query.toLowerCase()) || kod.contains(query.toLowerCase());
        }).toList();
      }
    });
  }

  Future<void> _gonderAriza() async {
    if (_secilenZimmet == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen arızalı cihazı seçin.')),
      );
      return;
    }

    if (_arizaFormKey.currentState!.validate()) {
      setState(() => _arizaSubmitting = true);
      
      final aciklama = _arizaAciklamaController.text.trim();
      final cihazId = _secilenZimmet!['cihaz_id'];
      final kullaniciId = widget.kullanici['kullanici_id'];

      try {
        await Supabase.instance.client.from('tbl_ariza_takip').insert({
          'ariza_aciklamasi': aciklama,
          'kullanici_id': kullaniciId,
          'cihaz_id': cihazId,
          'talep_durumu': 'Açık',
        });

        if (mounted) {
          setState(() {
            _arizaSubmitting = false;
            _arizaAciklamaController.clear();
            _selectedIndex = 0; // Başarı durumunda Ana Sayfa sekmesine dön
          });
          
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
              behavior: SnackBarBehavior.floating,
            ),
          );
          
          _verileriGetir(); // Verileri tekrar yükle
        }
      } catch (e) {
        if (mounted) {
          setState(() => _arizaSubmitting = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Hata oluştu: $e'),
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
      body: Container(
        decoration:
            const BoxDecoration(gradient: AppColors.backgroundGradient),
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

  Widget _buildBodyContent() {
    switch (_selectedIndex) {
      case 0:
        return _buildHomeView();
      case 1:
        return _buildCihazlarimView();
      case 2:
        return _buildArizaBildirView();
      case 3:
        return _buildProfileView();
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildHomeView() {
    return Column(
      children: [
        _buildAppBar(),
        _buildRoleBadge(),
        const SizedBox(height: 20),
        _buildGreetingCard(),
        const SizedBox(height: 28),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Hızlı Erişim',
              style: TextStyle(
                fontFamily: 'Inter',
                color: AppColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Expanded(child: _buildActionCards()),
      ],
    );
  }

  Widget _buildCihazlarimView() {
    final list = _cihazSearchController.text.isEmpty ? _cihazlarim : _cihazlarimFiltered;

    return RefreshIndicator(
      onRefresh: _verileriGetir,
      color: AppColors.celikelGold,
      backgroundColor: AppColors.bgCard,
      child: Column(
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
                controller: _cihazSearchController,
                onChanged: _cihazlarimFiltrele,
                style: const TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary, fontSize: 14),
                decoration: const InputDecoration(
                  hintText: 'Cihaz adı veya koduna göre ara...',
                  hintStyle: TextStyle(color: AppColors.textHint, fontSize: 13),
                  prefixIcon: Icon(Icons.search_rounded, color: AppColors.textHint, size: 20),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
              ),
            ),
          ),
          
          Expanded(
            child: _cihazlarimLoading
                ? const Center(child: CircularProgressIndicator(color: AppColors.celikelGold))
                : list.isEmpty
                    ? _buildEmptyState()
                    : ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
                        itemCount: list.length,
                        itemBuilder: (context, index) {
                          final zimmet = list[index];
                          final cihaz = zimmet['tbl_cihaz'] ?? {};
                          final isLaptop = cihaz['kategori_id'] == 1;
                          final ikonData = isLaptop ? Icons.laptop_mac_rounded : Icons.devices_other_rounded;

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Container(
                              decoration: BoxDecoration(
                                color: AppColors.bgCard,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: AppColors.celikelGold.withValues(alpha: 0.1),
                                  width: 1,
                                ),
                              ),
                              child: ListTile(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                leading: CircleAvatar(
                                  backgroundColor: AppColors.celikelDark,
                                  child: Icon(ikonData, color: AppColors.celikelGold),
                                ),
                                title: Text(
                                  cihaz['marka_model'] ?? 'Bilinmeyen Cihaz',
                                  style: const TextStyle(
                                    fontFamily: 'Inter',
                                    color: AppColors.textPrimary,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(height: 4),
                                    Text(
                                      'Cihaz Kodu: ${cihaz['cihaz_kodu'] ?? '-'}',
                                      style: const TextStyle(fontFamily: 'Inter', color: AppColors.textSecondary, fontSize: 12),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Veriliş Tarihi: ${(zimmet['verilis_tarihi'] as String?)?.split('T').first ?? '-'}',
                                      style: const TextStyle(fontFamily: 'Inter', color: AppColors.textHint, fontSize: 11),
                                    ),
                                  ],
                                ),
                                trailing: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: AppColors.success.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
                                  ),
                                  child: const Text(
                                    'ZİMMETLİ',
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      color: AppColors.success,
                                      fontSize: 9,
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

  Widget _buildArizaBildirView() {
    return RefreshIndicator(
      onRefresh: _verileriGetir,
      color: AppColors.celikelGold,
      backgroundColor: AppColors.bgCard,
      child: Column(
        children: [
          _buildAppBar(),
          Expanded(
            child: _arizaLoading
                ? const Center(child: CircularProgressIndicator(color: AppColors.celikelGold))
                : SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                    padding: const EdgeInsets.all(24.0),
                    child: _aktifZimmetler.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                SizedBox(height: MediaQuery.of(context).size.height * 0.15),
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
                            key: _arizaFormKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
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
                                  controller: _arizaAciklamaController,
                                  label: 'Açıklama',
                                  hint: 'Arızanın belirtileri, ne zaman başladığı gibi detayları yazın...',
                                  prefixIcon: Icons.description_outlined,
                                  textInputAction: TextInputAction.done,
                                  onFieldSubmitted: (_) => _gonderAriza(),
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

                                SizedBox(
                                  width: double.infinity,
                                  height: 56,
                                  child: ElevatedButton(
                                    onPressed: _arizaSubmitting ? null : _gonderAriza,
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
                                        child: _arizaSubmitting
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
        ],
      ),
    );
  }

  Widget _buildProfileView() {
    return Column(
      children: [
        _buildAppBar(),
        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
              children: [
                const SizedBox(height: 20),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.bgCard,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: AppColors.celikelGold.withValues(alpha: 0.15),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.25),
                        blurRadius: 15,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 90,
                        height: 90,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.celikelDarkest,
                          border: Border.all(
                            color: AppColors.celikelGold,
                            width: 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.celikelGold.withValues(alpha: 0.3),
                              blurRadius: 12,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.person_rounded,
                          size: 52,
                          color: AppColors.celikelGold,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        widget.kullanici['ad_soyad'] ?? 'Bilinmeyen Kullanıcı',
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          color: AppColors.textPrimary,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.celikelGold.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.celikelGold.withValues(alpha: 0.3)),
                        ),
                        child: const Text(
                          'Normal Personel',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            color: AppColors.celikelGold,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      const Divider(color: Color(0xFF163745), thickness: 1),
                      const SizedBox(height: 16),
                      _buildProfileDetailRow(Icons.badge_outlined, 'Sicil Numarası', widget.kullanici['sicil_no'] ?? '-'),
                      const SizedBox(height: 16),
                      _buildProfileDetailRow(Icons.verified_user_outlined, 'Hesap Türü', 'Sınırlı Yetki (Personel)'),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _sifreDegistirDialog,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      elevation: 0,
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                            color: AppColors.celikelGold.withValues(alpha: 0.5),
                            width: 1.5),
                      ),
                    ),
                    child: Container(
                      alignment: Alignment.center,
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.lock_reset_rounded,
                              color: AppColors.celikelGold, size: 20),
                          SizedBox(width: 10),
                          Text(
                            'ŞİFRE DEĞİŞTİR',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: AppColors.celikelGold,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _cikisYap,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      elevation: 0,
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(color: AppColors.error.withValues(alpha: 0.5), width: 1.5),
                      ),
                    ),
                    child: Container(
                      alignment: Alignment.center,
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.logout_rounded, color: AppColors.error, size: 20),
                          SizedBox(width: 10),
                          Text(
                            'OTURUMU KAPAT',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: AppColors.error,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProfileDetailRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, color: AppColors.textHint, size: 20),
        const SizedBox(width: 16),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontFamily: 'Inter',
                color: AppColors.textHint,
                fontSize: 11,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(
                fontFamily: 'Inter',
                color: AppColors.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ─── AppBar ──────────────────────────────────────────────────────────────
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
                    color: AppColors.celikelGold.withValues(alpha: 0.25),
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
          IconButton(
            icon: const Icon(Icons.logout_rounded,
                color: AppColors.textSecondary, size: 22),
            onPressed: _cikisYap,
          ),
        ],
      ),
    );
  }

  // ─── Rol Rozeti ──────────────────────────────────────────────────────────
  Widget _buildRoleBadge() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFF173B4A),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                  color: AppColors.celikelGold.withValues(alpha: 0.3),
                  width: 1),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.person_outline,
                    color: AppColors.celikelGold, size: 13),
                SizedBox(width: 5),
                Text('PERSONEL',
                    style: TextStyle(
                        fontFamily: 'Inter',
                        color: AppColors.celikelGold,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Text('• Sınırlı Yetki',
              style: TextStyle(
                  fontFamily: 'Inter',
                  color: AppColors.textHint,
                  fontSize: 12)),
        ],
      ),
    );
  }

  // ─── Hoşgeldiniz Kartı ───────────────────────────────────────────────────
  Widget _buildGreetingCard() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.bgInput,
              AppColors.celikelDark.withValues(alpha: 0.6),
            ],
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
              color: AppColors.celikelGold.withValues(alpha: 0.2), width: 1),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.2), blurRadius: 16,
                offset: const Offset(0, 6)),
          ],
        ),
        child: Row(
          children: [
            // Avatar çemberi
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: AppColors.buttonGradient,
                boxShadow: [
                  BoxShadow(
                      color: AppColors.celikelGold.withValues(alpha: 0.35),
                      blurRadius: 12),
                ],
              ),
              child: const Icon(Icons.person_rounded,
                  color: AppColors.celikelDarkest, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hoş geldiniz!',
                    style: const TextStyle(
                        fontFamily: 'Inter',
                        color: AppColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Sicil No: ${widget.kullanici['sicil_no']}\nZimmetlerinizi görüntüleyebilir veya arıza bildirimi yapabilirsiniz.',
                    style: const TextStyle(
                        fontFamily: 'Inter',
                        color: AppColors.textSecondary,
                        fontSize: 11,
                        height: 1.5),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── 2 Ana Kart ─────────────────────────────────────────────────────────
  Widget _buildActionCards() {
    final cards = [
      _PersonelCard(
        icon: Icons.devices_rounded,
        title: 'Üzerimdeki Cihazlar',
        subtitle: 'Zimmetli cihazlarınızı ve malzemelerinizi görüntüleyin',
        badgeText: null,
        primaryColor: AppColors.celikelGold,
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
          setState(() => _selectedIndex = 1);
        },
      ),
      _PersonelCard(
        icon: Icons.report_problem_outlined,
        title: 'Arıza Bildir',
        subtitle: 'Cihaz arızası için destek talebi oluşturun',
        badgeText: null,
        primaryColor: AppColors.error,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1E5266), Color(0xFF132D3A)],
        ),
        iconBgColor: const Color(0x33D32F2F),
        iconColor: const Color(0xFFFF6B6B),
        textColor: AppColors.textPrimary,
        subtextColor: AppColors.textSecondary,
        borderColor: const Color(0x33D32F2F),
        onTap: () {
          setState(() => _selectedIndex = 2);
        },
      ),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: List.generate(cards.length, (i) {
          final delay = i * 0.2;
          final anim = Tween<double>(begin: 0.0, end: 1.0).animate(
            CurvedAnimation(
              parent: _staggerController,
              curve: Interval(delay, (delay + 0.6).clamp(0, 1),
                  curve: Curves.easeOutCubic),
            ),
          );
          return AnimatedBuilder(
            animation: anim,
            builder: (_, child) => Transform.translate(
              offset: Offset(0, 50 * (1 - anim.value)),
              child: Opacity(opacity: anim.value, child: child),
            ),
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: _PersonelCardWidget(card: cards[i]),
            ),
          );
        }),
      ),
    );
  }

  // ─── Bottom Navigation ────────────────────────────────────────────────────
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
        onTap: (i) => setState(() => _selectedIndex = i),
        backgroundColor: Colors.transparent,
        elevation: 0,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: AppColors.celikelGold,
        unselectedItemColor: AppColors.textHint,
        selectedLabelStyle: const TextStyle(
            fontFamily: 'Inter', fontSize: 11, fontWeight: FontWeight.w600),
        unselectedLabelStyle:
            const TextStyle(fontFamily: 'Inter', fontSize: 11),
        items: const [
          BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home_rounded),
              label: 'Ana Sayfa'),
          BottomNavigationBarItem(
              icon: Icon(Icons.devices_outlined),
              activeIcon: Icon(Icons.devices),
              label: 'Cihazlarım'),
          BottomNavigationBarItem(
              icon: Icon(Icons.build_outlined),
              activeIcon: Icon(Icons.build),
              label: 'Arıza Bildir'),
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

class _PersonelCard {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? badgeText;
  final Color primaryColor;
  final LinearGradient gradient;
  final Color iconBgColor;
  final Color iconColor;
  final Color textColor;
  final Color subtextColor;
  final Color? borderColor;
  final VoidCallback onTap;

  const _PersonelCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.primaryColor,
    required this.gradient,
    required this.iconBgColor,
    required this.iconColor,
    required this.textColor,
    required this.subtextColor,
    required this.onTap,
    this.badgeText,
    this.borderColor,
  });
}

class _PersonelCardWidget extends StatefulWidget {
  final _PersonelCard card;
  const _PersonelCardWidget({required this.card});

  @override
  State<_PersonelCardWidget> createState() => _PersonelCardWidgetState();
}

class _PersonelCardWidgetState extends State<_PersonelCardWidget>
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
          // Personel ekranında daha büyük kartlar (2 kart olduğundan)
          height: 130,
          decoration: BoxDecoration(
            gradient: widget.card.gradient,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: widget.card.borderColor ?? Colors.transparent,
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.3),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Row(
            children: [
              // İkon kutusu
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: widget.card.iconBgColor,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(widget.card.icon,
                    color: widget.card.iconColor, size: 34),
              ),
              const SizedBox(width: 20),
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
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      widget.card.subtitle,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        color: widget.card.subtextColor,
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              // Ok
              Icon(
                Icons.arrow_forward_ios_rounded,
                color: widget.card.iconColor.withValues(alpha: 0.7),
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
