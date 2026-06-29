import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/auth_controller.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

/// Depo ve Kategori Yönetim Paneli.
/// IT Yetkilileri (Admin) sistemdeki depoları ve ürün kategorilerini listeler, yeni ekler veya siler.
class DepoKategoriYonetimScreen extends StatefulWidget {
  const DepoKategoriYonetimScreen({super.key});

  @override
  State<DepoKategoriYonetimScreen> createState() => _DepoKategoriYonetimScreenState();
}

class _DepoKategoriYonetimScreenState extends State<DepoKategoriYonetimScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  
  List<Map<String, dynamic>> _depolar = [];
  List<Map<String, dynamic>> _kategoriler = [];
  Map<int, int> _depoCihazSayilari = {}; // depo_id -> cihaz_sayisi
  Map<int, int> _kategoriCihazSayilari = {}; // kategori_id -> cihaz_sayisi

  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      setState(() {});
    });
    _verileriYukle();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  /// Depoları, kategorileri ve bunlara ait cihaz sayılarını veritabanından asenkron yükler.
  Future<void> _verileriYukle() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      final client = Supabase.instance.client;

      // Depo, kategori ve cihaz referanslarını paralel çek
      final results = await Future.wait([
        client.from('tbl_depo').select('*').order('depo_adi'),
        client.from('tbl_kategori').select('*').order('kategori_adi'),
        client.from('tbl_cihaz').select('bulundugu_depo_id, kategori_id'),
      ]);

      final depolarList = List<Map<String, dynamic>>.from(results[0]);
      final kategorilerList = List<Map<String, dynamic>>.from(results[1]);
      final cihazlarList = List<Map<String, dynamic>>.from(results[2]);

      // Cihaz sayılarını hesapla
      final Map<int, int> depoSays = {};
      final Map<int, int> katSays = {};

      for (var cihaz in cihazlarList) {
        final depoId = cihaz['bulundugu_depo_id'];
        final katId = cihaz['kategori_id'];
        if (depoId != null) {
          depoSays[depoId] = (depoSays[depoId] ?? 0) + 1;
        }
        if (katId != null) {
          katSays[katId] = (katSays[katId] ?? 0) + 1;
        }
      }

      if (mounted) {
        setState(() {
          _depolar = depolarList;
          _kategoriler = kategorilerList;
          _depoCihazSayilari = depoSays;
          _kategoriCihazSayilari = katSays;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Veriler yüklenirken hata oluştu: $e', style: const TextStyle(fontFamily: 'Inter')),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  /// Yeni Depo ekleme dialogunu açar.
  void _yeniDepoEkleDialog() {
    final nameController = TextEditingController();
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
                'Yeni Depo Ekle',
                style: TextStyle(
                  fontFamily: 'Inter',
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Eklemek istediğiniz deponun adını girin:',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      color: AppColors.textSecondary,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 16),
                  CustomTextField(
                    controller: nameController,
                    label: 'Depo Adı',
                    hint: 'Örn: Şantiye Deposu, Merkez 3. Kat',
                    prefixIcon: Icons.warehouse_outlined,
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: isSaving ? null : () => Get.back(),
                  child: const Text(
                    'İptal',
                    style: TextStyle(fontFamily: 'Inter', color: AppColors.textSecondary),
                  ),
                ),
                ElevatedButton(
                  onPressed: isSaving
                      ? null
                      : () async {
                          final name = nameController.text.trim();
                          if (name.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Lütfen geçerli bir depo adı girin.'),
                                backgroundColor: AppColors.error,
                              ),
                            );
                            return;
                          }

                          setDialogState(() => isSaving = true);
                          final navigator = Navigator.of(context);
                          final scaffoldMessenger = ScaffoldMessenger.of(context);
                          try {
                            final client = Supabase.instance.client;
                            await client.from('tbl_depo').insert({
                              'depo_adi': name,
                            });

                            await _verileriYukle();
                            Get.back();
                          } catch (e) {
                            setDialogState(() => isSaving = false);
                            scaffoldMessenger.showSnackBar(
                              SnackBar(
                                content: Text('Depo eklenirken hata: $e'),
                                backgroundColor: AppColors.error,
                              ),
                            );
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.celikelGold,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: isSaving
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(color: AppColors.celikelDarkest, strokeWidth: 2),
                        )
                      : const Text(
                          'Ekle',
                          style: TextStyle(fontFamily: 'Inter', color: AppColors.celikelDarkest, fontWeight: FontWeight.bold),
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  /// Yeni Kategori ekleme dialogunu açar.
  void _yeniKategoriEkleDialog() {
    final nameController = TextEditingController();
    String selectedType = 'Donanım';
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
                  fontSize: 17,
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Eklemek istediğiniz kategori adını ve türünü seçin:',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      color: AppColors.textSecondary,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 16),
                  CustomTextField(
                    controller: nameController,
                    label: 'Kategori Adı',
                    hint: 'Örn: Tablet, Yazıcı, Network',
                    prefixIcon: Icons.category_outlined,
                  ),
                  const SizedBox(height: 20),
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
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.celikelGold.withValues(alpha: 0.3)),
                    ),
                    alignment: Alignment.center,
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: selectedType,
                        dropdownColor: AppColors.bgCard,
                        isExpanded: true,
                        icon: const Padding(
                          padding: EdgeInsets.only(right: 16),
                          child: Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.textHint),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'Donanım',
                            child: Padding(
                              padding: EdgeInsets.symmetric(horizontal: 16),
                              child: Text('Donanım (PC, Mobil, Çevre vb.)',
                                  style: TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary, fontSize: 14)),
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'Sarf Malzeme',
                            child: Padding(
                              padding: EdgeInsets.symmetric(horizontal: 16),
                              child: Text('Sarf Malzeme (Ofis, Kağıt vb.)',
                                  style: TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary, fontSize: 14)),
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'Yazılım',
                            child: Padding(
                              padding: EdgeInsets.symmetric(horizontal: 16),
                              child: Text('Yazılım (Lisans, OS, SaaS vb.)',
                                  style: TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary, fontSize: 14)),
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'Diğer',
                            child: Padding(
                              padding: EdgeInsets.symmetric(horizontal: 16),
                              child: Text('Diğer Malzemeler',
                                  style: TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary, fontSize: 14)),
                            ),
                          ),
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
                  child: const Text(
                    'İptal',
                    style: TextStyle(fontFamily: 'Inter', color: AppColors.textSecondary),
                  ),
                ),
                ElevatedButton(
                  onPressed: isSaving
                      ? null
                      : () async {
                          final name = nameController.text.trim();
                          if (name.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Lütfen geçerli bir kategori adı girin.'),
                                backgroundColor: AppColors.error,
                              ),
                            );
                            return;
                          }

                          setDialogState(() => isSaving = true);
                          final navigator = Navigator.of(context);
                          final scaffoldMessenger = ScaffoldMessenger.of(context);
                          try {
                            final client = Supabase.instance.client;
                            await client.from('tbl_kategori').insert({
                              'kategori_adi': name,
                              'tur': selectedType,
                            });

                            await _verileriYukle();
                            Get.back();
                          } catch (e) {
                            setDialogState(() => isSaving = false);
                            scaffoldMessenger.showSnackBar(
                              SnackBar(
                                content: Text('Kategori eklenirken hata: $e'),
                                backgroundColor: AppColors.error,
                              ),
                            );
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.celikelGold,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: isSaving
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(color: AppColors.celikelDarkest, strokeWidth: 2),
                        )
                      : const Text(
                          'Ekle',
                          style: TextStyle(fontFamily: 'Inter', color: AppColors.celikelDarkest, fontWeight: FontWeight.bold),
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  /// Bir depoyu siler (Güvenli Kontrollü).
  void _depoSilmeKontrol(Map<String, dynamic> depo) async {
    final int depoId = depo['depo_id'];
    final int cihazSayisi = _depoCihazSayilari[depoId] ?? 0;

    if (cihazSayisi > 0) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppColors.bgCard,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: AppColors.error.withValues(alpha: 0.3)),
          ),
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: AppColors.error),
              SizedBox(width: 10),
              Text(
                'Depo Silinemez!',
                style: TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 17),
              ),
            ],
          ),
          content: Text(
            '"${depo['depo_adi']}" deposu silinemez. Bu depoda aktif olarak kayıtlı $cihazSayisi adet cihaz bulunmaktadır. Lütfen depoyu silmeden önce bu cihazların konumlarını/depolarını güncelleyin.',
            style: const TextStyle(fontFamily: 'Inter', color: AppColors.textSecondary, fontSize: 13, height: 1.4),
          ),
          actions: [
            TextButton(
              onPressed: () => Get.back(),
              child: const Text('Tamam', style: TextStyle(fontFamily: 'Inter', color: AppColors.celikelGold, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );
      return;
    }

    // Depoda cihaz yoksa silme onayı
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.bgCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: AppColors.celikelGold.withValues(alpha: 0.2)),
        ),
        title: const Text(
          'Depoyu Sil',
          style: TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 17),
        ),
        content: Text(
          '"${depo['depo_adi']}" deposunu kalıcı olarak silmek istediğinize emin misiniz?',
          style: const TextStyle(fontFamily: 'Inter', color: AppColors.textSecondary, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('İptal', style: TextStyle(fontFamily: 'Inter', color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () async {
              Get.back();
              _isLoadingGoster();
              final navigator = Navigator.of(context);
              final scaffoldMessenger = ScaffoldMessenger.of(context);
              try {
                await Supabase.instance.client.from('tbl_depo').delete().eq('depo_id', depoId);
                await _verileriYukle();
                Get.back(); // Loader kapat
              } catch (e) {
                Get.back(); // Loader kapat
                scaffoldMessenger.showSnackBar(
                  SnackBar(content: Text('Depo silinirken hata: $e'), backgroundColor: AppColors.error),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Sil', style: TextStyle(fontFamily: 'Inter', color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  /// Bir kategoriyi siler (Güvenli Kontrollü).
  void _kategoriSilmeKontrol(Map<String, dynamic> kat) async {
    final int katId = kat['kategori_id'];
    final int cihazSayisi = _kategoriCihazSayilari[katId] ?? 0;

    if (cihazSayisi > 0) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppColors.bgCard,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: AppColors.error.withValues(alpha: 0.3)),
          ),
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: AppColors.error),
              SizedBox(width: 10),
              Text(
                'Kategori Silinemez!',
                style: TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 17),
              ),
            ],
          ),
          content: Text(
            '"${kat['kategori_adi']}" kategorisi silinemez. Bu kategoriye ait $cihazSayisi adet cihaz bulunmaktadır. Lütfen kategoriyi silmeden önce bu cihazların kategorilerini güncelleyin.',
            style: const TextStyle(fontFamily: 'Inter', color: AppColors.textSecondary, fontSize: 13, height: 1.4),
          ),
          actions: [
            TextButton(
              onPressed: () => Get.back(),
              child: const Text('Tamam', style: TextStyle(fontFamily: 'Inter', color: AppColors.celikelGold, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );
      return;
    }

    // Kategoride cihaz yoksa silme onayı
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.bgCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: AppColors.celikelGold.withValues(alpha: 0.2)),
        ),
        title: const Text(
          'Kategoriyi Sil',
          style: TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 17),
        ),
        content: Text(
          '"${kat['kategori_adi']}" kategorisini kalıcı olarak silmek istediğinize emin misiniz?',
          style: const TextStyle(fontFamily: 'Inter', color: AppColors.textSecondary, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('İptal', style: TextStyle(fontFamily: 'Inter', color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () async {
              Get.back();
              _isLoadingGoster();
              final navigator = Navigator.of(context);
              final scaffoldMessenger = ScaffoldMessenger.of(context);
              try {
                await Supabase.instance.client.from('tbl_kategori').delete().eq('kategori_id', katId);
                await _verileriYukle();
                Get.back(); // Loader kapat
              } catch (e) {
                Get.back(); // Loader kapat
                scaffoldMessenger.showSnackBar(
                  SnackBar(content: Text('Kategori silinirken hata: $e'), backgroundColor: AppColors.error),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Sil', style: TextStyle(fontFamily: 'Inter', color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _isLoadingGoster() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const Center(
        child: CircularProgressIndicator(color: AppColors.celikelGold),
      ),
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
          'Depo & Kategori Yönetimi',
          style: TextStyle(
            fontFamily: 'Inter',
            color: AppColors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.celikelGold, size: 20),
          onPressed: () => Get.back(),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.celikelGold,
          labelColor: AppColors.celikelGold,
          unselectedLabelColor: AppColors.textSecondary,
          labelStyle: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.bold, fontSize: 13),
          tabs: const [
            Tab(text: 'DEPOLAR', icon: Icon(Icons.warehouse_rounded, size: 20)),
            Tab(text: 'KATEGORİLER', icon: Icon(Icons.category_rounded, size: 20)),
          ],
        ),
      ),
      body: Stack(
        children: [
          const Positioned.fill(child: AnimatedParticleBackground()),
          _isLoading
              ? const Center(child: CircularProgressIndicator(color: AppColors.celikelGold))
              : TabBarView(
                  controller: _tabController,
                  children: [
                    _buildDepolarTab(),
                    _buildKategorilerTab(),
                  ],
                ),
        ],
      ),
    );
  }

  Widget _buildDepolarTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Kayıtlı Depo Listesi',
                style: TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 15),
              ),
              ElevatedButton.icon(
                onPressed: _yeniDepoEkleDialog,
                icon: const Icon(Icons.add_rounded, color: AppColors.celikelDarkest, size: 18),
                label: const Text('Depo Ekle', style: TextStyle(fontFamily: 'Inter', color: AppColors.celikelDarkest, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.celikelGold,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            physics: const BouncingScrollPhysics(),
            itemCount: _depolar.length,
            itemBuilder: (context, index) {
              final depo = _depolar[index];
              final int depoId = depo['depo_id'];
              final int count = _depoCihazSayilari[depoId] ?? 0;
              final isDefault = depo['depo_adi'] == 'Normal';

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: AppColors.bgCard,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.celikelGold.withValues(alpha: 0.1)),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFF1E3A4A),
                    child: Icon(Icons.warehouse_rounded, color: AppColors.celikelGold, size: 20),
                  ),
                  title: Text(
                    isDefault ? 'Depoda (Merkez Depo)' : depo['depo_adi'],
                    style: const TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary, fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                  subtitle: Text(
                    '$count cihaz konumlandırıldı',
                    style: const TextStyle(fontFamily: 'Inter', color: AppColors.textSecondary, fontSize: 12),
                  ),
                  trailing: isDefault
                      ? const Icon(Icons.lock_outline_rounded, color: AppColors.textHint, size: 18)
                      : IconButton(
                          icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error, size: 20),
                          onPressed: () => _depoSilmeKontrol(depo),
                        ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildKategorilerTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Kayıtlı Kategori Listesi',
                style: TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 15),
              ),
              ElevatedButton.icon(
                onPressed: _yeniKategoriEkleDialog,
                icon: const Icon(Icons.add_rounded, color: AppColors.celikelDarkest, size: 18),
                label: const Text('Kategori Ekle', style: TextStyle(fontFamily: 'Inter', color: AppColors.celikelDarkest, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.celikelGold,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            physics: const BouncingScrollPhysics(),
            itemCount: _kategoriler.length,
            itemBuilder: (context, index) {
              final kat = _kategoriler[index];
              final int katId = kat['kategori_id'];
              final int count = _kategoriCihazSayilari[katId] ?? 0;

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: AppColors.bgCard,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.celikelGold.withValues(alpha: 0.1)),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFF1E3A4A),
                    child: Icon(Icons.category_rounded, color: AppColors.celikelGold, size: 20),
                  ),
                  title: Text(
                    kat['kategori_adi'],
                    style: const TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary, fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                  subtitle: Text(
                    'Tür: ${kat['tur']} • $count cihaz var',
                    style: const TextStyle(fontFamily: 'Inter', color: AppColors.textSecondary, fontSize: 12),
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error, size: 20),
                    onPressed: () => _kategoriSilmeKontrol(kat),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
