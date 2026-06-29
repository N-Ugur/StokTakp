import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';

// ─── Animasyonlu Arka Plan (Görsel Derinlik / Devre Kartı Deseni) ─────────────────

/// Uygulamanın sayfalarında zemin üzerinde akan altın sarısı çizgiler ve parlayan
/// dairesel sinyaller (pulsing dots) çizen animasyonlu arka plan bileşeni.
class AnimatedParticleBackground extends StatefulWidget {
  const AnimatedParticleBackground({super.key});

  @override
  State<AnimatedParticleBackground> createState() =>
      _AnimatedParticleBackgroundState();
}

class _AnimatedParticleBackgroundState
    extends State<AnimatedParticleBackground>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    // 10 saniyelik bir döngüde sürekli tekrar eden animasyon kontrolcüsü
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return CustomPaint(
          // _CircuitPainter sınıfı ekran üzerine matematiksel çizgileri çizer
          painter: _CircuitPainter(_controller.value),
          child: child,
        );
      },
    );
  }
}

/// Ekran üzerine devre kartı deseni, grid çizgileri ve animasyonlu tarama çizgisi çizen CustomPainter.
class _CircuitPainter extends CustomPainter {
  final double progress;
  _CircuitPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    // Grid çizgilerinin boyası (Açık sarı / altın tonu - çok düşük opaklıkta)
    final linePaint = Paint()
      ..color = AppColors.celikelGold.withValues(alpha: 0.06)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    // Koyu petrol gölge/vurgu çizgileri (Şu an kullanılmıyor)
    // final accentPaint = Paint()
    //   ..color = AppColors.celikelDark.withValues(alpha: 0.4)
    //   ..strokeWidth = 0.5
    //   ..style = PaintingStyle.stroke;

    // Yatay grid çizgilerini çiz (Ekranı 8 dikey parçaya böler)
    for (int i = 0; i < 8; i++) {
      double y = (size.height / 8) * i;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);
    }

    // Dikey grid çizgilerini çiz (Ekranı 10 yatay parçaya böler)
    for (int i = 0; i < 10; i++) {
      double x = (size.width / 10) * i;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), linePaint);
    }

    // Animasyonlu yatay çizgi (Ekranın yukarısından aşağıya doğru akan altın tarama şeridi)
    double scanY = size.height * ((progress * 1.3) % 1.0);
    final scanPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [
          Colors.transparent,
          AppColors.celikelGold.withValues(alpha: 0.12),
          AppColors.celikelGold.withValues(alpha: 0.25),
          AppColors.celikelGold.withValues(alpha: 0.12),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, scanY - 2, size.width, 4))
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(0, scanY), Offset(size.width, scanY), scanPaint);

    // Ekranda rastgele yerleştirilmiş parlayan (pulsing) altın noktaları çiz
    final dotPaint = Paint()..style = PaintingStyle.fill;
    final positions = [
      Offset(size.width * 0.15, size.height * 0.12),
      Offset(size.width * 0.82, size.height * 0.18),
      Offset(size.width * 0.08, size.height * 0.75),
      Offset(size.width * 0.92, size.height * 0.72),
      Offset(size.width * 0.5, size.height * 0.04),
      Offset(size.width * 0.35, size.height * 0.9),
      Offset(size.width * 0.65, size.height * 0.85),
    ];

    for (int i = 0; i < positions.length; i++) {
      // Her noktanın parıldama zamanı hafifçe kaydırılarak doğal durması sağlanır
      double pulse = ((progress * 2 + i * 0.3) % 1.0);
      double radius = 2 + pulse * 3;
      dotPaint.color =
          AppColors.celikelGold.withValues(alpha: 0.4 - pulse * 0.3);
      canvas.drawCircle(positions[i], radius, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _CircuitPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

// ─── Parlayan İkon Bileşeni (Glow Effect) ──────────────────────────────────────

/// İkon etrafında hafifçe parlayıp sönen (pulse glow) gölge efekti oluşturan widget.
class GlowingIconWidget extends StatefulWidget {
  final IconData icon;
  final Color color;
  final double size;

  const GlowingIconWidget({
    super.key,
    required this.icon,
    required this.color,
    this.size = 24,
  });

  @override
  State<GlowingIconWidget> createState() => _GlowingIconWidgetState();
}

class _GlowingIconWidgetState extends State<GlowingIconWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _glowAnimation;

  @override
  void initState() {
    super.initState();
    // 2 saniyelik bir döngüyle parlayıp sönme animasyonu başlatılır
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _glowAnimation = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _glowAnimation,
      builder: (context, child) {
        return Icon(
          widget.icon,
          color: widget.color.withValues(alpha: _glowAnimation.value),
          size: widget.size,
          shadows: [
            Shadow(
              color: widget.color
                  .withValues(alpha: _glowAnimation.value * 0.8),
              blurRadius: 12,
            ),
          ],
        );
      },
    );
  }
}

// ─── Kurumsal Custom Text Field (Özel Giriş Alanı) ──────────────────────────────

/// Çelikel tasarım standartlarına uygun, odaklanıldığında parlayan çerçeveye,
/// sol tarafta animasyonlu/parlayan ikona ve isteğe bağlı şifre gizleme seçeneğine sahip TextField.
class CustomTextField extends StatefulWidget {
  final TextEditingController controller;
  final String label; // Alanın üstünde yer alan etiket metni
  final String hint; // Alanın içindeki ipucu metni
  final IconData prefixIcon; // Sol taraftaki ikon
  final bool isPassword; // Şifre alanı olup olmadığı
  final TextInputType keyboardType; // Klavye tipi (örn: sayısal sicil no için)
  final String? Function(String?)? validator; // Validasyon/kontrol fonksiyonu
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onFieldSubmitted;
  final List<TextInputFormatter>? inputFormatters; // Giriş formatlayıcılar
  final TextCapitalization textCapitalization; // Otomatik büyük harf vb.

  const CustomTextField({
    super.key,
    required this.controller,
    required this.label,
    required this.hint,
    required this.prefixIcon,
    this.isPassword = false,
    this.keyboardType = TextInputType.text,
    this.validator,
    this.textInputAction,
    this.onFieldSubmitted,
    this.inputFormatters,
    this.textCapitalization = TextCapitalization.none,
  });

  @override
  State<CustomTextField> createState() => _CustomTextFieldState();
}

class _CustomTextFieldState extends State<CustomTextField>
    with SingleTickerProviderStateMixin {
  bool _obscureText = true; // Şifre gizli/görünür durumu
  bool _isFocused = false; // Alana odaklanılıp odaklanılmadığı bilgisi
  late AnimationController _focusController;
  late FocusNode _suffixFocusNode;

  @override
  void initState() {
    super.initState();
    // Odaklanma gölgesi geçişi için animasyon kontrolcüsü
    _focusController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _suffixFocusNode = FocusNode(skipTraversal: true);
  }

  @override
  void dispose() {
    _focusController.dispose();
    _suffixFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Giriş alanının üstündeki etiket (Focus durumunda altın rengini alır)
        Text(
          widget.label,
          style: TextStyle(
            fontFamily: 'Inter',
            color: _isFocused
                ? AppColors.celikelGold
                : AppColors.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.0,
          ),
        ),
        const SizedBox(height: 8),
        // Odaklanma gölgesini animasyonlu göstermek için AnimatedBuilder
        AnimatedBuilder(
          animation: _focusController,
          builder: (context, child) {
            return Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                // Odaklanıldığında dışarıya doğru altın sarısı bir parlama (glow) verir
                boxShadow: _isFocused
                    ? [
                        BoxShadow(
                          color: AppColors.celikelGold
                              .withValues(alpha: 0.2),
                          blurRadius: 16,
                          spreadRadius: 0,
                        )
                      ]
                    : [],
              ),
              child: child,
            );
          },
          child: Focus(
            canRequestFocus: false,
            // Alana giriş yapıldığında focus durumunu yakalar
            onFocusChange: (focused) {
              setState(() => _isFocused = focused);
              if (focused) {
                _focusController.forward();
              } else {
                _focusController.reverse();
              }
            },
            child: TextFormField(
              controller: widget.controller,
              obscureText: widget.isPassword ? _obscureText : false,
              keyboardType: widget.keyboardType,
              validator: widget.validator,
              textInputAction: widget.textInputAction,
              onFieldSubmitted: widget.onFieldSubmitted,
              inputFormatters: widget.inputFormatters,
              textCapitalization: widget.textCapitalization,
              style: const TextStyle(
                fontFamily: 'Inter',
                color: AppColors.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w400,
              ),
              decoration: InputDecoration(
                hintText: widget.hint,
                // Sol taraftaki parlayan ikon
                prefixIcon: Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: GlowingIconWidget(
                    icon: widget.prefixIcon,
                    color: _isFocused
                        ? AppColors.celikelGold
                        : AppColors.textHint,
                    size: 20,
                  ),
                ),
                // Şifre alanlarında göz ikonu göster/gizle
                suffixIcon: widget.isPassword
                    ? IconButton(
                        focusNode: _suffixFocusNode,
                        icon: Icon(
                          _obscureText
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          color: AppColors.textHint,
                          size: 20,
                        ),
                        onPressed: () {
                          setState(
                              () => _obscureText = !_obscureText);
                        },
                      )
                    : null,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Cihaz kodunun (Seri No) 'CLK-' ile başlamasını ve tamamen büyük harf olmasını
/// zorunlu kılan özel giriş formatlayıcı.
class CihazKoduFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    String text = newValue.text.toUpperCase();
    
    // Eğer metin CLK- ile başlamıyorsa, otomatik ekle
    if (!text.startsWith('CLK-')) {
      if (text.length < 4) {
        text = 'CLK-';
      } else {
        text = 'CLK-${text.replaceAll('CLK-', '')}';
      }
    }
    
    // İmleç (cursor) konumunu koru (en az 4. karakterden sonra olmasını sağla)
    int offset = newValue.selection.baseOffset;
    if (offset < 4) {
      offset = 4;
    }
    if (offset > text.length) {
      offset = text.length;
    }
    
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: offset),
    );
  }
}
