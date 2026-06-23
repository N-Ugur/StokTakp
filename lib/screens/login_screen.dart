import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'it_ana_sayfa_screen.dart';
import 'personel_ana_sayfa_screen.dart';

/// Kullanıcı Giriş Ekranı.
/// Sistemde kayıtlı olan personeller sicil numaraları ve şifreleriyle sisteme giriş yaparlar.
/// Giriş yapıldıktan sonra kullanıcı rolüne göre (IT Yetkilisi veya Normal Personel) ilgili dashboard ekranına yönlendirilir.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with TickerProviderStateMixin {
  // Form durumunu ve validasyonları yöneten anahtar
  final _formKey = GlobalKey<FormState>();

  // Sicil numarası ve şifre giriş kutularının veri kontrolcüleri
  final _sicilController = TextEditingController();
  final _sifreController = TextEditingController();

  bool _isLoading =
      false; // Sunucudan yanıt beklenirken yüklenme spinner'ını tetikler
  String? _errorMessage; // Giriş hatalarında kullanıcıya gösterilecek mesaj

  // Animasyon kontrolcüleri ve tanımları (Ekran açılışındaki akıcı görsel efektler için)
  late AnimationController
  _slideController; // Alt form panelinin yukarı kayma animasyonu
  late AnimationController _logoController; // Üst logonun büyüme animasyonu

  late Animation<Offset> _slideAnimation; // Panel pozisyon koordinat animasyonu
  late Animation<double> _logoScaleAnimation; // Logo boyut ölçek animasyonu
  late Animation<double>
  _logoFadeAnimation; // Logo şeffaflık (opaklık) animasyonu

  @override
  void initState() {
    super.initState();

    // Logonun büyüme animasyonu ayarı (Elastic eğrisi ile zıplama etkisi)
    _logoController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _logoScaleAnimation = Tween<double>(begin: 0.4, end: 1.0).animate(
      CurvedAnimation(parent: _logoController, curve: Curves.elasticOut),
    );
    _logoFadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _logoController,
        curve: const Interval(0.0, 0.5, curve: Curves.easeOut),
      ),
    );

    // Giriş form kartının alttan yukarıya kayma animasyonu
    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _slideAnimation =
        Tween<Offset>(
          begin: const Offset(0, 0.6), // Ekranın %60 altından başlar
          end: Offset.zero, // Orijinal konumunda durur
        ).animate(
          CurvedAnimation(parent: _slideController, curve: Curves.easeOutCubic),
        );

    // Animasyonları sırayla başlat
    _logoController.forward();
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) _slideController.forward();
    });
  }

  @override
  void dispose() {
    // Hafıza sızıntılarını (memory leak) önlemek için tüm kontrolcüler yok edilir
    _sicilController.dispose();
    _sifreController.dispose();
    _slideController.dispose();
    _logoController.dispose();
    super.dispose();
  }

  /// Supabase üzerinden sicil numarası ve şifre doğrulaması yapan giriş fonksiyonu.
  Future<void> _girisYap() async {
    // Form validasyonu başarısız ise işlemi durdur
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final sicilNo = _sicilController.text.trim();
    final sifre = _sifreController.text.trim();

    try {
      // Supabase'den kullanıcıyı rol bilgisiyle birlikte sorgula (Join işlemi)
      final response = await Supabase.instance.client
          .from('tbl_kullanici')
          .select('*, tbl_rol(*)')
          .eq('sicil_no', sicilNo)
          .eq('sifre', sifre)
          .maybeSingle();

      if (!mounted) return;

      if (response == null) {
        // Eşleşen kullanıcı bulunamazsa hata mesajı göster ve cihazı titret (Heavy Impact)
        setState(() {
          _errorMessage = 'Sicil No veya Şifre hatalı!';
          _isLoading = false;
        });
        HapticFeedback.heavyImpact();
        return;
      }

      // Giriş başarılı
      setState(() => _isLoading = false);
      HapticFeedback.lightImpact(); // Hafif titreşim geri bildirimi

      final rolId = response['rol_id'] as int;

      // Rol bazlı ana ekran yönlendirmesi
      // rol_id == 1 -> IT Yetkilisi
      // rol_id == 2 (veya diğerleri) -> Normal Personel
      final Widget hedefEkran = rolId == 1
          ? ItAnaSayfaScreen(kullanici: response)
          : PersonelAnaSayfaScreen(kullanici: response);

      // Giriş ekranı geçmişten silinerek ana sayfaya geçilir (Çıkış yapıldığında tekrar girilmesi gerekir)
      Navigator.pushReplacement(
        context,
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) => hedefEkran,
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position:
                    Tween<Offset>(
                      begin: const Offset(0.05, 0),
                      end: Offset.zero,
                    ).animate(
                      CurvedAnimation(parent: animation, curve: Curves.easeOut),
                    ),
                child: child,
              ),
            );
          },
          transitionDuration: const Duration(milliseconds: 500),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Sunucu bağlantı hatası: ${e.toString()}';
        _isLoading = false;
      });
      HapticFeedback.heavyImpact();
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      body: Stack(
        children: [
          // ── Arka plan ──────────────────────────────────────────────────
          Container(
            decoration: const BoxDecoration(
              gradient: AppColors.backgroundGradient,
            ),
          ),

          // ── Animasyonlu grid deseni ─────────────────────────────────────
          const Positioned.fill(child: AnimatedParticleBackground()),

          // ── Sol üst köşe altın glow ──────────────────────────────────────
          Positioned(
            top: -80,
            left: -80,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.celikelGold.withValues(alpha: 0.12),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          // ── Sağ alt köşe petrol glow ─────────────────────────────────────
          Positioned(
            bottom: -120,
            right: -80,
            child: Container(
              width: 400,
              height: 400,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.celikelDark.withValues(alpha: 0.6),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          // ── Ana içerik ──────────────────────────────────────────────────
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: 420,
                    minHeight: size.height - 100,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(height: 40),

                      // ╔══════════════════════════════════════════╗
                      // ║           LOGO VE MARKA ALANI            ║
                      // ╚══════════════════════════════════════════╝
                      FadeTransition(
                        opacity: _logoFadeAnimation,
                        child: ScaleTransition(
                          scale: _logoScaleAnimation,
                          child: Column(
                            children: [
                              // Çelikel gerçek logosu
                              _buildLogo(),
                              const SizedBox(height: 20),

                              // Şirket adı
                              const Text(
                                'ÇELİKEL',
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  color: AppColors.textPrimary,
                                  fontSize: 32,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 8,
                                ),
                              ),
                              const SizedBox(height: 6),

                              // Altın ayırıcı çizgi + başlık
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    height: 1,
                                    width: 30,
                                    decoration: const BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          Colors.transparent,
                                          AppColors.celikelGold,
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  const Text(
                                    'IT ENVANTERLEMESİ',
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      color: AppColors.celikelGold,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 3,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Container(
                                    height: 1,
                                    width: 30,
                                    decoration: const BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          AppColors.celikelGold,
                                          Colors.transparent,
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 44),

                      // ╔══════════════════════════════════════════╗
                      // ║              GİRİŞ FORMU                 ║
                      // ╚══════════════════════════════════════════╝
                      SlideTransition(
                        position: _slideAnimation,
                        child: FadeTransition(
                          opacity: _slideController,
                          child: Container(
                            padding: const EdgeInsets.all(30),
                            decoration: BoxDecoration(
                              gradient: AppColors.cardGradient,
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: AppColors.celikelGold.withValues(
                                  alpha: 0.2,
                                ),
                                width: 1,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.5),
                                  blurRadius: 40,
                                  offset: const Offset(0, 20),
                                ),
                                BoxShadow(
                                  color: AppColors.celikelGold.withValues(
                                    alpha: 0.06,
                                  ),
                                  blurRadius: 60,
                                  spreadRadius: -5,
                                ),
                              ],
                            ),
                            child: Form(
                              key: _formKey,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  // Form başlığı
                                  Row(
                                    children: [
                                      Container(
                                        width: 4,
                                        height: 22,
                                        decoration: BoxDecoration(
                                          gradient: AppColors.buttonGradient,
                                          borderRadius: BorderRadius.circular(
                                            2,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      const Text(
                                        'Sisteme Giriş',
                                        style: TextStyle(
                                          fontFamily: 'Inter',
                                          color: AppColors.textPrimary,
                                          fontSize: 20,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: -0.3,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  const Padding(
                                    padding: EdgeInsets.only(left: 16),
                                    child: Text(
                                      'Kimlik bilgilerinizi girerek devam edin',
                                      style: TextStyle(
                                        fontFamily: 'Inter',
                                        color: AppColors.textHint,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),

                                  const SizedBox(height: 28),

                                  // Sicil No
                                  CustomTextField(
                                    controller: _sicilController,
                                    label: 'SİCİL NO',
                                    hint: "Sicil no'nuz veya 'admin'",
                                    prefixIcon: Icons.badge_outlined,
                                    keyboardType: TextInputType.text,
                                    textInputAction: TextInputAction.next,
                                    validator: (value) {
                                      if (value == null || value.isEmpty) {
                                        return 'Sicil no boş bırakılamaz';
                                      }
                                      if (value.trim().length < 3) {
                                        return 'En az 3 karakter girin';
                                      }
                                      return null;
                                    },
                                  ),

                                  const SizedBox(height: 18),

                                  // Şifre
                                  CustomTextField(
                                    controller: _sifreController,
                                    label: 'ŞİFRE',
                                    hint: 'Şifrenizi girin',
                                    prefixIcon: Icons.lock_outline_rounded,
                                    isPassword: true,
                                    textInputAction: TextInputAction.done,
                                    onFieldSubmitted: (_) => _girisYap(),
                                    validator: (value) {
                                      if (value == null || value.isEmpty) {
                                        return 'Şifre boş bırakılamaz';
                                      }
                                      if (value.length < 4) {
                                        return 'Şifre en az 4 karakter olmalıdır';
                                      }
                                      return null;
                                    },
                                  ),

                                  const SizedBox(height: 10),

                                  // Hata mesajı
                                  if (_errorMessage != null)
                                    Container(
                                      margin: const EdgeInsets.only(top: 8),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 12,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.error.withValues(
                                          alpha: 0.1,
                                        ),
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: AppColors.error.withValues(
                                            alpha: 0.3,
                                          ),
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.error_outline_rounded,
                                            color: AppColors.error,
                                            size: 18,
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Text(
                                              _errorMessage!,
                                              style: const TextStyle(
                                                fontFamily: 'Inter',
                                                color: AppColors.error,
                                                fontSize: 13,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),

                                  const SizedBox(height: 28),

                                  // GİRİŞ YAP Butonu
                                  _buildLoginButton(),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 32),

                      // Alt bilgi
                      FadeTransition(
                        opacity: _slideController,
                        child: Column(
                          children: [
                            const Text(
                              'Çelikel IT Envanter Yönetim Sistemi',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                color: AppColors.textHint,
                                fontSize: 11,
                                letterSpacing: 0.3,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'v1.0',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                color: AppColors.celikelGold.withValues(
                                  alpha: 0.5,
                                ),
                                fontSize: 10,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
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

  // ─── Logo Widget ──────────────────────────────────────────────────────────

  Widget _buildLogo() {
    return Stack(
      alignment: Alignment.center,
      children: [
        // Dış altın halka (glow efekti)
        Container(
          width: 150,
          height: 150,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                AppColors.celikelGold.withValues(alpha: 0.15),
                Colors.transparent,
              ],
            ),
          ),
        ),
        // Orta halka
        Container(
          width: 132,
          height: 132,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white,
            border: Border.all(
              color: AppColors.celikelGold.withValues(alpha: 0.5),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.celikelGold.withValues(alpha: 0.35),
                blurRadius: 30,
                spreadRadius: 4,
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.4),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ClipOval(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Image.asset(
                'assets/images/celikel_logo.jpg',
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  // Fallback: Boğa simgesi
                  return const Icon(
                    Icons.emoji_events_outlined,
                    color: AppColors.celikelGold,
                    size: 60,
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ─── Giriş Butonu ─────────────────────────────────────────────────────────

  Widget _buildLoginButton() {
    return SizedBox(
      height: 56,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _girisYap,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: Ink(
          decoration: BoxDecoration(
            gradient: _isLoading
                ? LinearGradient(
                    colors: [
                      AppColors.celikelGoldDark.withValues(alpha: 0.4),
                      AppColors.celikelGoldDark.withValues(alpha: 0.4),
                    ],
                  )
                : AppColors.buttonGradient,
            borderRadius: BorderRadius.circular(14),
            boxShadow: _isLoading
                ? []
                : [
                    BoxShadow(
                      color: AppColors.celikelGold.withValues(alpha: 0.45),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
          ),
          child: Container(
            alignment: Alignment.center,
            child: _isLoading
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      color: AppColors.celikelDark,
                      strokeWidth: 2.5,
                    ),
                  )
                : const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.login_rounded,
                        color: AppColors.celikelDarkest,
                        size: 20,
                      ),
                      SizedBox(width: 10),
                      Text(
                        'GİRİŞ YAP',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          color: AppColors.celikelDarkest,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
