import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../theme/app_theme.dart';

// ─── Animasyonlu Arka Plan (Görsel Derinlik / Devre Kartı Deseni) ─────────────────

class AnimatedParticleBackgroundController extends GetxController with GetSingleTickerProviderStateMixin {
  late AnimationController animController;

  @override
  void onInit() {
    super.onInit();
    animController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();
  }

  @override
  void onClose() {
    animController.dispose();
    super.onClose();
  }
}

class AnimatedParticleBackground extends StatelessWidget {
  const AnimatedParticleBackground({super.key});

  @override
  Widget build(BuildContext context) {
    final tag = UniqueKey().toString();
    final controller = Get.put(AnimatedParticleBackgroundController(), tag: tag);
    
    return GetBuilder<AnimatedParticleBackgroundController>(
      tag: tag,
      builder: (_) {
        return AnimatedBuilder(
          animation: controller.animController,
          builder: (context, child) {
            return CustomPaint(
              painter: _CircuitPainter(controller.animController.value),
              child: child,
            );
          },
        );
      },
    );
  }
}

class _CircuitPainter extends CustomPainter {
  final double progress;
  _CircuitPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = AppColors.celikelGold.withValues(alpha: 0.06)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    for (int i = 0; i < 8; i++) {
      double y = (size.height / 8) * i;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);
    }

    for (int i = 0; i < 10; i++) {
      double x = (size.width / 10) * i;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), linePaint);
    }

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
      double pulse = ((progress * 2 + i * 0.3) % 1.0);
      double radius = 2 + pulse * 3;
      dotPaint.color = AppColors.celikelGold.withValues(alpha: 0.4 - pulse * 0.3);
      canvas.drawCircle(positions[i], radius, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _CircuitPainter oldDelegate) => oldDelegate.progress != progress;
}

// ─── Parlayan İkon Bileşeni (Glow Effect) ──────────────────────────────────────

class GlowingIconController extends GetxController with GetSingleTickerProviderStateMixin {
  late AnimationController animController;
  late Animation<double> glowAnimation;

  @override
  void onInit() {
    super.onInit();
    animController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    glowAnimation = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: animController, curve: Curves.easeInOut),
    );
  }

  @override
  void onClose() {
    animController.dispose();
    super.onClose();
  }
}

class GlowingIconWidget extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final tag = UniqueKey().toString();
    final controller = Get.put(GlowingIconController(), tag: tag);

    return AnimatedBuilder(
      animation: controller.glowAnimation,
      builder: (context, child) {
        return Icon(
          icon,
          color: color.withValues(alpha: controller.glowAnimation.value),
          size: size,
          shadows: [
            Shadow(
              color: color.withValues(alpha: controller.glowAnimation.value * 0.8),
              blurRadius: 12,
            ),
          ],
        );
      },
    );
  }
}

// ─── Kurumsal Custom Text Field (Özel Giriş Alanı) ──────────────────────────────

class CustomTextFieldController extends GetxController with GetSingleTickerProviderStateMixin {
  final obscureText = true.obs;
  final isFocused = false.obs;
  late AnimationController focusController;
  late FocusNode suffixFocusNode;

  @override
  void onInit() {
    super.onInit();
    focusController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    suffixFocusNode = FocusNode(skipTraversal: true);
  }

  @override
  void onClose() {
    focusController.dispose();
    suffixFocusNode.dispose();
    super.onClose();
  }

  void onFocusChange(bool focused) {
    isFocused.value = focused;
    if (focused) {
      focusController.forward();
    } else {
      focusController.reverse();
    }
  }

  void toggleObscure() {
    obscureText.value = !obscureText.value;
  }
}

class CustomTextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData prefixIcon;
  final bool isPassword;
  final TextInputType keyboardType;
  final String? Function(String?)? validator;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onFieldSubmitted;
  final List<TextInputFormatter>? inputFormatters;
  final TextCapitalization textCapitalization;

  CustomTextField({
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

  // Unique tag per instance so multiple fields can coexist independently.
  final String tag = UniqueKey().toString();

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.put(CustomTextFieldController(), tag: tag);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Obx(() => Text(
          label,
          style: TextStyle(
            fontFamily: 'Inter',
            color: ctrl.isFocused.value ? AppColors.celikelGold : AppColors.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.0,
          ),
        )),
        const SizedBox(height: 8),
        AnimatedBuilder(
          animation: ctrl.focusController,
          builder: (context, child) {
            return Obx(() => Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                boxShadow: ctrl.isFocused.value
                    ? [
                        BoxShadow(
                          color: AppColors.celikelGold.withValues(alpha: 0.2),
                          blurRadius: 16,
                          spreadRadius: 0,
                        )
                      ]
                    : [],
              ),
              child: child,
            ));
          },
          child: Focus(
            canRequestFocus: false,
            onFocusChange: ctrl.onFocusChange,
            child: Obx(() => TextFormField(
              controller: controller,
              obscureText: isPassword ? ctrl.obscureText.value : false,
              keyboardType: keyboardType,
              validator: validator,
              textInputAction: textInputAction,
              onFieldSubmitted: onFieldSubmitted,
              inputFormatters: inputFormatters,
              textCapitalization: textCapitalization,
              style: const TextStyle(
                fontFamily: 'Inter',
                color: AppColors.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w400,
              ),
              decoration: InputDecoration(
                hintText: hint,
                prefixIcon: Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: GlowingIconWidget(
                    icon: prefixIcon,
                    color: ctrl.isFocused.value ? AppColors.celikelGold : AppColors.textHint,
                    size: 20,
                  ),
                ),
                suffixIcon: isPassword
                    ? IconButton(
                        focusNode: ctrl.suffixFocusNode,
                        icon: Icon(
                          ctrl.obscureText.value ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                          color: AppColors.textHint,
                          size: 20,
                        ),
                        onPressed: ctrl.toggleObscure,
                      )
                    : null,
              ),
            )),
          ),
        ),
      ],
    );
  }
}

class CihazKoduFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    String text = newValue.text.toUpperCase();
    
    if (!text.startsWith('CLK-')) {
      if (text.length < 4) {
        text = 'CLK-';
      } else {
        text = 'CLK-${text.replaceAll('CLK-', '')}';
      }
    }
    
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
