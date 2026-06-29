import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/auth_controller.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class ArizaTakipYonetimScreen extends StatefulWidget {
  const ArizaTakipYonetimScreen({super.key});

  @override
  State<ArizaTakipYonetimScreen> createState() => _ArizaTakipYonetimScreenState();
}

class _ArizaTakipYonetimScreenState extends State<ArizaTakipYonetimScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _aramaController = TextEditingController();

  List<Map<String, dynamic>> _talepListesi = [];
  List<Map<String, dynamic>> _filtrelenmisTalepler = [];

  bool _isLoading = true;
  bool _isActionLoading = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      setState(() {});
    });
    _fetchTalepler();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _aramaController.dispose();
    super.dispose();
  }

  /// Tüm arıza taleplerini çeker.
  Future<void> _fetchTalepler() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      final response = await Supabase.instance.client
          .from('tbl_ariza_takip')
          .select('*, tbl_cihaz(*, tbl_kategori(*)), tbl_kullanici(*)')
          .order('talep_id', ascending: false);

      if (mounted) {
        setState(() {
          _talepListesi = List<Map<String, dynamic>>.from(response);
          _talepleriFiltrele(_aramaController.text);
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Talepler yüklenirken hata: $e')),
        );
      }
    }
  }

  /// Talepleri arama ve sekme (Açık/Kapatılmış) durumlarına göre filtreler.
  void _talepleriFiltrele(String query) {
    final q = query.trim().toLowerCase();
    
    // Geçerli sekme indeksi
    final tabIndex = _tabController.index;

    setState(() {
      _filtrelenmisTalepler = _talepListesi.where((talep) {
        final durum = (talep['talep_durumu'] ?? '').toString();
        
        // Sekme filtresi
        bool tabMatches = false;
        if (tabIndex == 0) {
          // Aktif Sekmesi: Açık veya Serviste
          tabMatches = (durum == 'Açık' || durum == 'Serviste');
        } else {
          // Geçmiş Sekmesi: Çözüldü veya Hurda
          tabMatches = (durum == 'Çözüldü' || durum == 'Hurda');
        }

        if (!tabMatches) return false;

        // Arama sorgusu filtresi
        if (q.isEmpty) return true;

        final cihaz = talep['tbl_cihaz'] ?? {};
        final kullanici = talep['tbl_kullanici'] ?? {};
        
        final cihazKodu = (cihaz['cihaz_kodu'] ?? '').toString().toLowerCase();
        final model = (cihaz['marka_model'] ?? '').toString().toLowerCase();
        final adSoyad = (kullanici['ad_soyad'] ?? '').toString().toLowerCase();
        final sicil = (kullanici['sicil_no'] ?? '').toString().toLowerCase();
        final aciklama = (talep['ariza_aciklamasi'] ?? '').toString().toLowerCase();

        return cihazKodu.contains(q) ||
            model.contains(q) ||
            adSoyad.contains(q) ||
            sicil.contains(q) ||
            aciklama.contains(q);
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
    switch (status) {
      case 'Açık':
        return AppColors.celikelGold;
      case 'Serviste':
        return Colors.orange;
      case 'Çözüldü':
        return AppColors.success;
      case 'Hurda':
        return AppColors.error;
      default:
        return AppColors.textHint;
    }
  }

  /// Talep durumu güncelleme işlemlerini yürütür (Servise Gönder / Çözüldü / Hurda)
  Future<void> _updateTicketStatus(Map<String, dynamic> ticket, String yeniTalepDurumu) async {
    setState(() => _isActionLoading = true);
    final client = Supabase.instance.client;
    final int talepId = ticket['talep_id'];
    final int cihazId = ticket['cihaz_id'];
    final int kullaniciId = ticket['kullanici_id'];
    
    try {
      String yeniCihazDurumu = 'Arızalı';
      if (yeniTalepDurumu == 'Çözüldü') {
        yeniCihazDurumu = 'Normal';
      } else if (yeniTalepDurumu == 'CozulduZimmetle') {
        yeniCihazDurumu = 'Zimmetli';
      } else if (yeniTalepDurumu == 'Hurda') {
        yeniCihazDurumu = 'Hurda';
      }
      
      // Depoları çekip uygun depo ID'lerini bulalım
      int? hedefDepoId;
      if (yeniTalepDurumu != 'CozulduZimmetle') {
        final depolar = await client.from('tbl_depo').select('*');
        for (var d in depolar) {
          final depoAdi = d['depo_adi'].toString().toLowerCase();
          if (yeniCihazDurumu == 'Normal' && depoAdi == 'normal') {
            hedefDepoId = d['depo_id'] as int;
            break;
          } else if (yeniCihazDurumu == 'Arızalı' && (depoAdi == 'arızalı' || depoAdi == 'arizali')) {
            hedefDepoId = d['depo_id'] as int;
            break;
          } else if (yeniCihazDurumu == 'Hurda' && depoAdi == 'hurda') {
            hedefDepoId = d['depo_id'] as int;
            break;
          }
        }
      }

      // 1. ADIM: Ariza takip durumunu güncelle
      await client.from('tbl_ariza_takip').update({
        'talep_durumu': yeniTalepDurumu == 'CozulduZimmetle' ? 'Çözüldü' : yeniTalepDurumu,
      }).eq('talep_id', talepId);
      
      // 2. ADIM: Cihaz durumunu ve deposunu güncelle
      final Map<String, dynamic> cihazGuncelleme = {
        'durum': yeniCihazDurumu,
      };
      if (hedefDepoId != null) {
        cihazGuncelleme['bulundugu_depo_id'] = hedefDepoId;
      }
      await client.from('tbl_cihaz').update(cihazGuncelleme).eq('cihaz_id', cihazId);
      
      // 3. ADIM: Cihazın üzerindeki aktif zimmeti pasife al (fiziksel olarak kullanıcıdan çıktığı veya tamir edildiği için)
      await client.from('tbl_zimmet').update({
        'durum': 'Pasif',
        'iade_tarihi': DateTime.now().toIso8601String(),
      }).eq('cihaz_id', cihazId).eq('durum', 'Aktif');

      // 3.5. ADIM: Eğer CozulduZimmetle ise, yeni bir aktif zimmet oluştur
      if (yeniTalepDurumu == 'CozulduZimmetle') {
        await client.from('tbl_zimmet').insert({
          'cihaz_id': cihazId,
          'kullanici_id': kullaniciId,
          'durum': 'Aktif'
        });
      }

      // 4. ADIM: İşlem geçmişine log kaydet
      if (yeniTalepDurumu == 'Çözüldü') {
        await client.from('tbl_islem_gecmisi').insert({
          'islem_tipi': 'IADE',
          'kullanici_id': kullaniciId,
          'cihaz_id': cihazId,
          'islem_yapan_id': Get.find<AuthController>().kullanici.value!['kullanici_id'],
        });
      } else if (yeniTalepDurumu == 'CozulduZimmetle') {
        await client.from('tbl_islem_gecmisi').insert({
          'islem_tipi': 'ZIMMET',
          'kullanici_id': kullaniciId,
          'cihaz_id': cihazId,
          'islem_yapan_id': Get.find<AuthController>().kullanici.value!['kullanici_id'],
        });
      } else if (yeniTalepDurumu == 'Hurda') {
        await client.from('tbl_islem_gecmisi').insert({
          'islem_tipi': 'ARIZA',
          'kullanici_id': kullaniciId,
          'cihaz_id': cihazId,
          'islem_yapan_id': Get.find<AuthController>().kullanici.value!['kullanici_id'],
        });
      }

      if (mounted) {
        setState(() => _isActionLoading = false);
        Get.back(); // BottomSheet'i kapat
        String durumMesaji = yeniTalepDurumu == 'CozulduZimmetle' ? 'Çözüldü ve Tekrar Zimmetlendi' : yeniTalepDurumu;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Talep başarıyla güncellendi ($durumMesaji)'),
            backgroundColor: AppColors.bgCard,
          ),
        );
        _fetchTalepler(); // Listeyi yenile
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isActionLoading = false);
        Get.back();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Güncelleme hatası: $e')),
        );
      }
    }
  }

  /// Bir arıza kaydı için detay ve işlem BottomSheet'ini açar.
  void _showActionBottomSheet(Map<String, dynamic> talep) {
    final cihaz = talep['tbl_cihaz'] ?? {};
    final kullanici = talep['tbl_kullanici'] ?? {};
    final kat = cihaz['tbl_kategori'] ?? {};
    final durum = talep['talep_durumu'];
    final durumColor = _getStatusColor(durum);

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.bgCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Küçük üst çizgi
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

                  // Cihaz Bilgisi ve Rozet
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
                          color: durumColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: durumColor.withValues(alpha: 0.3)),
                        ),
                        child: Text(
                          durum.toString().toUpperCase(),
                          style: TextStyle(
                            fontFamily: 'Inter',
                            color: durumColor,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Kod: ${cihaz['cihaz_kodu']} • Kategori: ${kat['kategori_adi'] ?? 'Genel'}',
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  const Divider(color: Color(0xFF1E4A5E), height: 32),

                  // Personel Bilgisi
                  const Text(
                    'BİLDİREN PERSONEL',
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
                    '${kullanici['ad_soyad']} (Sicil: ${kullanici['sicil_no']})',
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      color: AppColors.textPrimary,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Açıklama
                  const Text(
                    'ARIZA DETAYI',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      color: AppColors.celikelGold,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.bgDark,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      talep['ariza_aciklamasi'] ?? 'Açıklama belirtilmedi.',
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        color: AppColors.textPrimary,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),

                  // AKSİYON BUTONLARI (Sadece aktif talepler için)
                  if (durum == 'Açık' || durum == 'Serviste') ...[
                    _isActionLoading
                        ? const Center(child: CircularProgressIndicator(color: AppColors.celikelGold))
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  // Servise Gönder (Sadece Açık durumdaysa)
                                  if (durum == 'Açık') ...[
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        icon: const Icon(Icons.local_shipping_outlined, size: 18),
                                        label: const Text('Servise Gönder'),
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: Colors.orange,
                                          side: const BorderSide(color: Colors.orange),
                                          padding: const EdgeInsets.symmetric(vertical: 14),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                        ),
                                        onPressed: () => _updateTicketStatus(talep, 'Serviste'),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                  ],

                                  // Çözüldü (Depoya Al)
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      icon: const Icon(Icons.check_circle_outline, size: 18, color: AppColors.celikelDarkest),
                                      label: const Text('Çözüldü (Depoya Al)'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.success,
                                        foregroundColor: AppColors.celikelDarkest,
                                        padding: const EdgeInsets.symmetric(vertical: 14),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                      ),
                                      onPressed: () => _updateTicketStatus(talep, 'Çözüldü'),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              
                              // Aynı Kişiye Zimmetle
                              ElevatedButton.icon(
                                icon: const Icon(Icons.assignment_turned_in_outlined, size: 18, color: AppColors.celikelDarkest),
                                label: const Text('Aynı Kişiye Tekrar Zimmetle'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.celikelGold,
                                  foregroundColor: AppColors.celikelDarkest,
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                onPressed: () => _updateTicketStatus(talep, 'CozulduZimmetle'),
                              ),
                            ],
                          ),
                    const SizedBox(height: 12),
                    
                    // Hurdaya Ayır Butonu (IT Yetkilisi onayına bağlı)
                    if (!_isActionLoading)
                      TextButton.icon(
                        icon: const Icon(Icons.delete_forever_rounded, size: 18, color: AppColors.error),
                        label: const Text('Cihazı Hurdaya Ayır'),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.error,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        onPressed: () {
                          // Hurdaya ayırma onayı iste
                          showDialog(
                            context: context,
                            builder: (dialogCtx) => AlertDialog(
                              backgroundColor: AppColors.bgCard,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                                side: BorderSide(color: AppColors.error.withValues(alpha: 0.3)),
                              ),
                              title: const Text(
                                'Cihazı Hurdaya Ayır',
                                style: TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary),
                              ),
                              content: const Text(
                                'Bu cihaz kalıcı olarak envanter dışı bırakılacak (HURDA). Onaylıyor musunuz?',
                                style: TextStyle(fontFamily: 'Inter', color: AppColors.textSecondary),
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(dialogCtx),
                                  child: const Text('İptal', style: TextStyle(color: AppColors.textSecondary)),
                                ),
                                TextButton(
                                  onPressed: () {
                                    Get.back(); // Onay dialogunu kapat
                                    _updateTicketStatus(talep, 'Hurda');
                                  },
                                  child: const Text('Evet, Hurda yap', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.bold)),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                  ],
                ],
              ),
            );
          },
        );
      },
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
          'Arıza & Servis Takibi',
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
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.celikelGold,
          labelColor: AppColors.celikelGold,
          unselectedLabelColor: AppColors.textHint,
          onTap: (_) {
            _talepleriFiltrele(_aramaController.text);
          },
          tabs: const [
            Tab(text: 'Aktif Talepler'),
            Tab(text: 'Kapatılmış (Geçmiş)'),
          ],
        ),
      ),
      body: Stack(
        children: [
          const Positioned.fill(child: AnimatedParticleBackground()),
          SafeArea(
            child: Column(
              children: [
                // Arama Çubuğu
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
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
                      onChanged: _talepleriFiltrele,
                      style: const TextStyle(fontFamily: 'Inter', color: AppColors.textPrimary, fontSize: 14),
                      decoration: InputDecoration(
                        hintText: 'Cihaz, personel adı, sicili veya arıza ara...',
                        prefixIcon: const Icon(Icons.search_rounded, color: AppColors.textHint, size: 20),
                        suffixIcon: _aramaController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear_rounded, color: AppColors.textHint, size: 18),
                                onPressed: () {
                                  _aramaController.clear();
                                  _talepleriFiltrele('');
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

                // Liste Bölümü
                Expanded(
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator(color: AppColors.celikelGold))
                      : RefreshIndicator(
                          onRefresh: _fetchTalepler,
                          color: AppColors.celikelGold,
                          backgroundColor: AppColors.bgCard,
                          child: _filtrelenmisTalepler.isEmpty
                              ? ListView(
                                  physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                                  children: [
                                    SizedBox(height: MediaQuery.of(context).size.height * 0.18),
                                    Center(
                                      child: Column(
                                        children: [
                                          Icon(
                                            _tabController.index == 0
                                                ? Icons.build_circle_outlined
                                                : Icons.history_rounded,
                                            color: AppColors.textHint,
                                            size: 48,
                                          ),
                                          const SizedBox(height: 16),
                                          Text(
                                            _tabController.index == 0
                                                ? 'Aktif arıza kaydı bulunmamaktadır.'
                                                : 'Kapatılmış arıza kaydı bulunmamaktadır.',
                                            style: const TextStyle(
                                              fontFamily: 'Inter',
                                              color: AppColors.textSecondary,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                )
                              : ListView.builder(
                                  physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
                                  itemCount: _filtrelenmisTalepler.length,
                                  itemBuilder: (context, index) {
                                    final talep = _filtrelenmisTalepler[index];
                                    final cihaz = talep['tbl_cihaz'] ?? {};
                                    final kullanici = talep['tbl_kullanici'] ?? {};
                                    final kat = cihaz['tbl_kategori'] ?? {};
                                    final durum = talep['talep_durumu'];
                                    final durumColor = _getStatusColor(durum);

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
                                              _getCategoryIcon(kat['kategori_adi']),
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
                                                'Bildiren: ${kullanici['ad_soyad']} (Sicil: ${kullanici['sicil_no']})',
                                                style: const TextStyle(
                                                  fontFamily: 'Inter',
                                                  color: AppColors.textSecondary,
                                                  fontSize: 12,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                'Detay: ${talep['ariza_aciklamasi']}',
                                                style: const TextStyle(
                                                  fontFamily: 'Inter',
                                                  color: AppColors.textHint,
                                                  fontSize: 11,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ],
                                          ),
                                          trailing: Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: durumColor.withValues(alpha: 0.1),
                                              borderRadius: BorderRadius.circular(8),
                                              border: Border.all(color: durumColor.withValues(alpha: 0.3)),
                                            ),
                                            child: Text(
                                              durum.toString().toUpperCase(),
                                              style: TextStyle(
                                                fontFamily: 'Inter',
                                                color: durumColor,
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                          onTap: () => _showActionBottomSheet(talep),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
