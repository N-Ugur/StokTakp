import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../theme/app_theme.dart';
import '../../../routes/app_routes.dart';
import '../../../controllers/auth_controller.dart';

class ProfilTab extends StatefulWidget {
  const ProfilTab({super.key});

  @override
  State<ProfilTab> createState() => _ProfilTabState();
}

class _ProfilTabState extends State<ProfilTab> {
  final AuthController _auth = Get.find<AuthController>();
  final _formKey = GlobalKey<FormState>();
  
  final _mevcutSifreCtrl = TextEditingController();
  final _yeniSifreCtrl = TextEditingController();
  final _yeniSifreTekrarCtrl = TextEditingController();
  
  bool _mevcutGizle = true;
  bool _yeniGizle = true;
  bool _tekrarGizle = true;
  bool _yukleniyor = false;

  @override
  void dispose() {
    _mevcutSifreCtrl.dispose();
    _yeniSifreCtrl.dispose();
    _yeniSifreTekrarCtrl.dispose();
    super.dispose();
  }

  Future<void> _sifreDegistir() async {
    if (!_formKey.currentState!.validate()) return;
    
    setState(() => _yukleniyor = true);
    
    try {
      final client = Supabase.instance.client;
      final kullaniciId = _auth.kullanici.value!['kullanici_id'];
      
      // Mevcut şifre kontrol
      final kontrol = await client
          .from('tbl_kullanici')
          .select('kullanici_id')
          .eq('kullanici_id', kullaniciId)
          .eq('sifre', _mevcutSifreCtrl.text.trim())
          .maybeSingle();
          
      if (kontrol == null) {
        setState(() => _yukleniyor = false);
        Get.snackbar('Hata', 'Mevcut şifre hatalı!', backgroundColor: AppColors.error, colorText: Colors.white);
        return;
      }
      
      // Şifre güncelle
      await client
          .from('tbl_kullanici')
          .update({'sifre': _yeniSifreCtrl.text.trim()})
          .eq('kullanici_id', kullaniciId);
          
      setState(() {
        _yukleniyor = false;
        _mevcutSifreCtrl.clear();
        _yeniSifreCtrl.clear();
        _yeniSifreTekrarCtrl.clear();
      });
      
      Get.snackbar('Başarılı', 'Şifreniz başarıyla değiştirildi.', backgroundColor: AppColors.success, colorText: Colors.white);
      
    } catch (e) {
      setState(() => _yukleniyor = false);
      Get.snackbar('Hata', 'İşlem başarısız: $e', backgroundColor: AppColors.error, colorText: Colors.white);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Profil Ayarları',
            style: TextStyle(
              fontFamily: 'Inter',
              color: AppColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 24),
          
          // Profil Bilgileri
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.bgInput,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Obx(() {
              final k = _auth.kullanici.value ?? {};
              return Column(
                children: [
                  const CircleAvatar(
                    radius: 40,
                    backgroundColor: AppColors.bgDark,
                    child: Icon(Icons.person, size: 40, color: AppColors.celikelGold),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    k['ad_soyad'] ?? 'Personel',
                    style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Sicil No: ${k['sicil_no'] ?? '-'}',
                    style: const TextStyle(color: AppColors.textHint, fontSize: 14),
                  ),
                ],
              );
            }),
          ),
          
          const SizedBox(height: 32),
          const Text(
            'Şifre Değiştir',
            style: TextStyle(
              fontFamily: 'Inter',
              color: AppColors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          
          // Şifre Değiştir Formu
          Form(
            key: _formKey,
            child: Column(
              children: [
                _buildSifreAlani(
                  controller: _mevcutSifreCtrl,
                  label: 'Mevcut Şifre',
                  gizle: _mevcutGizle,
                  onGizleToggle: () => setState(() => _mevcutGizle = !_mevcutGizle),
                  validator: (v) => (v == null || v.isEmpty) ? 'Mevcut şifreyi girin' : null,
                ),
                const SizedBox(height: 12),
                _buildSifreAlani(
                  controller: _yeniSifreCtrl,
                  label: 'Yeni Şifre',
                  gizle: _yeniGizle,
                  onGizleToggle: () => setState(() => _yeniGizle = !_yeniGizle),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Yeni şifreyi girin';
                    if (v.length < 4) return 'Şifre en az 4 karakter olmalı';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                _buildSifreAlani(
                  controller: _yeniSifreTekrarCtrl,
                  label: 'Yeni Şifre (Tekrar)',
                  gizle: _tekrarGizle,
                  onGizleToggle: () => setState(() => _tekrarGizle = !_tekrarGizle),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Şifreyi tekrar girin';
                    if (v != _yeniSifreCtrl.text) return 'Şifreler eşleşmiyor';
                    return null;
                  },
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _yukleniyor ? null : _sifreDegistir,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.celikelGold,
                      foregroundColor: AppColors.celikelDarkest,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: _yukleniyor
                        ? const CircularProgressIndicator(color: AppColors.celikelDarkest)
                        : const Text('Şifreyi Güncelle', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          
          // Geçmiş İşlemler Butonu
          SizedBox(
            width: double.infinity,
            height: 50,
            child: OutlinedButton.icon(
              onPressed: () {
                final user = _auth.kullanici.value;
                if (user != null) {
                  Get.toNamed(Routes.islemGecmisi, arguments: {'personelId': user['kullanici_id']});
                }
              },
              icon: const Icon(Icons.history_rounded, color: Colors.white),
              label: const Text('İşlem Geçmişimi Görüntüle (Excel)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: BorderSide(color: AppColors.celikelGold.withValues(alpha: 0.5), width: 1.5),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSifreAlani({
    required TextEditingController controller,
    required String label,
    required bool gizle,
    required VoidCallback onGizleToggle,
    required String? Function(String?) validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: gizle,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: AppColors.textHint),
        filled: true,
        fillColor: AppColors.bgInput,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        suffixIcon: IconButton(
          icon: Icon(gizle ? Icons.visibility_off : Icons.visibility, color: AppColors.textHint),
          onPressed: onGizleToggle,
        ),
      ),
      validator: validator,
    );
  }
}
