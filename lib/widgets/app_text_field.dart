import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/services/translation_service.dart';

class AppTextField extends StatelessWidget {
  final String? label;
  final String? hint;
  final TextEditingController? controller;
  final String? Function(String?)? validator;
  final TextInputType keyboardType;
  final bool obscureText;
  final int maxLines;
  final int? maxLength;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final String? suffixText;
  final VoidCallback? onTap;
  final bool readOnly;
  final TextInputAction textInputAction;
  final Function(String)? onChanged;
  final Function(String)? onFieldSubmitted;
  final FocusNode? focusNode;

  const AppTextField({
    super.key,
    this.label,
    this.hint,
    this.controller,
    this.validator,
    this.keyboardType = TextInputType.text,
    this.obscureText = false,
    this.maxLines = 1,
    this.maxLength,
    this.prefixIcon,
    this.suffixIcon,
    this.suffixText,
    this.onTap,
    this.readOnly = false,
    this.textInputAction = TextInputAction.next,
    this.onChanged,
    this.onFieldSubmitted,
    this.focusNode,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: keyboardType,
      obscureText: obscureText,
      maxLines: maxLines,
      maxLength: maxLength,
      onTap: onTap,
      readOnly: readOnly,
      textInputAction: textInputAction,
      onChanged: onChanged,
      onFieldSubmitted: onFieldSubmitted,
      focusNode: focusNode,
      style: TextStyle(color: AppColors.white, fontSize: 16),
      decoration: InputDecoration(
        labelText: label?.tr,
        hintText: hint?.tr,
        prefixIcon: prefixIcon,
        suffixIcon: suffixIcon,
        suffixText: suffixText?.tr,
        counterStyle: TextStyle(color: AppColors.gray400),
      ),
    );
  }
}
