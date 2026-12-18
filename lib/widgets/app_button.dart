import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/services/translation_service.dart';
import 'three_dot_loader.dart';

enum ButtonType { filled, outlined, text, danger }

class AppButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final ButtonType type;
  final bool isLoading;
  final IconData? icon;
  final double? width;
  final double height;

  const AppButton({
    super.key,
    required this.label,
    this.onPressed,
    this.type = ButtonType.filled,
    this.isLoading = false,
    this.icon,
    this.width,
    this.height = 20,
  });

  @override
  Widget build(BuildContext context) {
    final child = isLoading
        ? Center(
            child: ThreeDotLoader(
              color: type == ButtonType.filled
                  ? AppColors.black
                  : AppColors.accent,
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 20),
                const SizedBox(width: 8),
              ],
              Text(label.tr),
            ],
          );

    final sizedChild = SizedBox(
      width: width ?? double.infinity,
      height: height,
      child: child,
    );

    switch (type) {
      case ButtonType.filled:
        return ElevatedButton(
          onPressed: isLoading ? null : onPressed,
          child: sizedChild,
        );
      case ButtonType.outlined:
        return OutlinedButton(
          onPressed: isLoading ? null : onPressed,
          child: sizedChild,
        );
      case ButtonType.text:
        return TextButton(
          onPressed: isLoading ? null : onPressed,
          child: child,
        );
      case ButtonType.danger:
        return ElevatedButton(
          onPressed: isLoading ? null : onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.error,
            foregroundColor: AppColors.white,
          ),
          child: sizedChild,
        );
    }
  }
}
