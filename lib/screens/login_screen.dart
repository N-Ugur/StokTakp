import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../controllers/auth_controller.dart';

/// Kullanıcı Giriş Ekranı (GetX versiyonu).
/// Animasyonlar basitleştirildi, durum yönetimi AuthController'a aktarıldı.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _sicilController = TextEditingController();
  final _sifreController = TextEditingController();

  // GetX Auth Controller
  final AuthController _authController = Get.find<AuthController>();

  @override
  void dispose() {
    _sicilController.dispose();
    _sifreController.dispose();
    super.dispose();
  }

  void _girisYap() {
    if (!_formKey.currentState!.validate()) return;

    // AuthController üzerinden giriş işlemini tetikliyoruz
    _authController.girisYap(_sicilController.text, _sifreController.text);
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

          // ── Animasyonlu grid deseni (Ortak widget içinde var) ───────────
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
                      _buildLogo(),
                      const SizedBox(height: 20),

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

                      const SizedBox(height: 44),

                      // ╔══════════════════════════════════════════╗
                      // ║              GİRİŞ FORMU                 ║
                      // ╚══════════════════════════════════════════╝
                      Container(
                        padding: const EdgeInsets.all(30),
                        decoration: BoxDecoration(
                          gradient: AppColors.cardGradient,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: AppColors.celikelGold.withValues(alpha: 0.2),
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
                              Row(
                                children: [
                                  Container(
                                    width: 4,
                                    height: 22,
                                    decoration: BoxDecoration(
                                      gradient: AppColors.buttonGradient,
                                      borderRadius: BorderRadius.circular(2),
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

                              CustomTextField(
                                controller: _sicilController,
                                label: 'SİCİL NO',
                                hint: "Sicil no'nuz",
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

                              // Hata mesajı (Obx ile dinleniyor)
                              Obx(() {
                                if (_authController.errorMessage.value !=
                                    null) {
                                  return Container(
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
                                            _authController.errorMessage.value!,
                                            style: const TextStyle(
                                              fontFamily: 'Inter',
                                              color: AppColors.error,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }
                                return const SizedBox.shrink();
                              }),

                              const SizedBox(height: 28),

                              // Giriş Butonu
                              _buildLoginButton(),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 32),

                      Column(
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
                            'v1.0 (GetX)',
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

  Widget _buildLogo() {
    return Stack(
      alignment: Alignment.center,
      children: [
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
                'assets/images/celikel_gercek_logo.jpg',
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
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

  Widget _buildLoginButton() {
    return SizedBox(
      height: 56,
      child: Obx(() {
        final isLoading = _authController.isLoading.value;
        return ElevatedButton(
          onPressed: isLoading ? null : _girisYap,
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
              gradient: isLoading
                  ? LinearGradient(
                      colors: [
                        AppColors.celikelGoldDark.withValues(alpha: 0.4),
                        AppColors.celikelGoldDark.withValues(alpha: 0.4),
                      ],
                    )
                  : AppColors.buttonGradient,
              borderRadius: BorderRadius.circular(14),
              boxShadow: isLoading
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
              child: isLoading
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
        );
      }),
    );
  }
}
