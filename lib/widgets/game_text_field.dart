import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../utils/app_colors.dart';
import '../utils/responsive.dart';

// Kolom input berjudul dengan pesan kesalahan di bawahnya
class GameTextField extends StatefulWidget {
  const GameTextField({
    super.key,
    required this.title,
    required this.hint,
    required this.icon,
    required this.controller,
    this.errorText,
    this.maxLength,
    this.showCounter = false,
    this.isPassword = false,
    this.enabled = true,
    this.autofocus = false,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.none,
    this.textInputAction = TextInputAction.done,
    this.inputFormatters,
    this.onChanged,
    this.onSubmitted,
  }) : assert(!showCounter || maxLength != null);

  final String title;
  final String hint;
  final IconData icon;
  final TextEditingController controller;
  final String? errorText;
  final int? maxLength;

  // Menampilkan jumlah karakter terhadap maxLength
  final bool showCounter;

  // Isi disamarkan dan dapat ditampilkan melalui tombol mata
  final bool isPassword;
  final bool enabled;
  final bool autofocus;

  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  final TextInputAction textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  State<GameTextField> createState() => _GameTextFieldState();
}

class _GameTextFieldState extends State<GameTextField> {
  late bool _obscured = widget.isPassword;

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);
    final plainText =
        !widget.isPassword && widget.keyboardType != TextInputType.emailAddress;

    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(r.dp(10)),
          borderSide: BorderSide(color: color, width: width),
        );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.title,
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: r.sp(16),
            fontWeight: FontWeight.w700,
          ),
        ),
        SizedBox(height: r.dp(8)),
        TextField(
          controller: widget.controller,
          enabled: widget.enabled,
          autofocus: widget.autofocus,
          obscureText: _obscured,
          keyboardType: widget.keyboardType,
          autocorrect: plainText,
          enableSuggestions: plainText,
          textCapitalization: widget.textCapitalization,
          textInputAction: widget.textInputAction,
          inputFormatters: widget.inputFormatters,
          maxLength: widget.maxLength,
          maxLengthEnforcement: MaxLengthEnforcement.enforced,
          onChanged: widget.onChanged,
          onSubmitted: widget.onSubmitted,
          cursorColor: AppColors.primary,
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: r.sp(15),
            fontWeight: FontWeight.w500,
          ),
          decoration: InputDecoration(
            hintText: widget.hint,
            hintStyle: TextStyle(color: AppColors.textHint, fontSize: r.sp(13)),
            prefixIcon: Icon(
              widget.icon,
              size: r.dp(22),
              color: AppColors.textSecondary,
            ),
            suffixIcon: widget.isPassword
                ? IconButton(
                    onPressed: () => setState(() => _obscured = !_obscured),
                    tooltip: _obscured
                        ? 'Tampilkan kata sandi'
                        : 'Sembunyikan kata sandi',
                    icon: Icon(
                      _obscured
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      size: r.dp(22),
                      color: AppColors.textSecondary,
                    ),
                  )
                : null,
            filled: true,
            fillColor: AppColors.inputFill,
            contentPadding: EdgeInsets.symmetric(
              horizontal: r.dp(14),
              vertical: r.dp(14),
            ),
            counterText: '',
            border: border(AppColors.border),
            enabledBorder: border(AppColors.border),
            disabledBorder: border(AppColors.border),
            focusedBorder: border(AppColors.primary, 2),
          ),
        ),
        SizedBox(height: r.dp(4)),
        // Tinggi minimal dipertahankan agar tata letak tidak bergeser
        ConstrainedBox(
          constraints: BoxConstraints(minHeight: r.dp(19)),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  widget.errorText ?? '',
                  style: TextStyle(
                    color: AppColors.error,
                    fontSize: r.sp(12),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (widget.showCounter)
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: widget.controller,
                  builder: (context, value, _) => Text(
                    '${value.text.characters.length}/${widget.maxLength}',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: r.sp(12),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}