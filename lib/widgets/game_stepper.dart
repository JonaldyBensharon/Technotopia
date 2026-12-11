import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../utils/app_colors.dart';
import '../utils/responsive.dart';

// Kotak angka dengan tombol kurang/tambah dan input langsung
// Dipakai untuk harga pengelolaan pada layar persiapan dan jumlah Secret pada layar hasil
class GameNumberStepper extends StatelessWidget {
  const GameNumberStepper({
    super.key,
    required this.controller,
    required this.onDecrease,
    required this.onIncrease,
    required this.onCommit,
    this.onChanged,
    this.enabled = true,
    this.maxValue,
    this.decreaseTooltip = 'Kurangi',
    this.increaseTooltip = 'Tambah',
  });

  final TextEditingController controller;

  // null menonaktifkan tombol
  final VoidCallback? onDecrease;
  final VoidCallback? onIncrease;

  // Dipanggil saat input disubmit atau fokus berpindah
  final VoidCallback onCommit;
  final ValueChanged<String>? onChanged;
  final bool enabled;

  // Input keyboard yang melebihi nilai ini ditolak
  final int? maxValue;
  final String decreaseTooltip;
  final String increaseTooltip;

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);
    final max = maxValue;

    return Container(
      height: r.dp(50),
      padding: EdgeInsets.symmetric(horizontal: r.dp(6)),
      decoration: BoxDecoration(
        color: AppColors.inputFill,
        borderRadius: BorderRadius.circular(r.dp(12)),
        border: Border.all(color: AppColors.outline),
      ),
      child: Row(
        children: [
          _StepButton(
            icon: Icons.remove,
            tooltip: decreaseTooltip,
            onPressed: onDecrease,
          ),
          Expanded(
            child: TextField(
              controller: controller,
              enabled: enabled,
              textAlign: TextAlign.center,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                if (max != null) _MaxValueFormatter(max),
              ],
              cursorColor: AppColors.primary,
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: r.sp(20),
                fontWeight: FontWeight.w800,
              ),
              decoration: const InputDecoration(
                border: InputBorder.none,
                isCollapsed: true,
                contentPadding: EdgeInsets.zero,
              ),
              onChanged: onChanged,
              onSubmitted: (_) => onCommit(),
              onTapOutside: (_) {
                FocusScope.of(context).unfocus();
                onCommit();
              },
            ),
          ),
          _StepButton(
            icon: Icons.add,
            tooltip: increaseTooltip,
            onPressed: onIncrease,
          ),
        ],
      ),
    );
  }
}

// Menolak perubahan teks yang membuat nilainya melebihi batas
class _MaxValueFormatter extends TextInputFormatter {
  const _MaxValueFormatter(this.max);

  final int max;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final value = int.tryParse(newValue.text);
    if (value == null || value <= max) return newValue;
    return oldValue;
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);

    return SizedBox.square(
      dimension: r.dp(40),
      child: IconButton.filledTonal(
        onPressed: onPressed,
        tooltip: tooltip,
        icon: Icon(icon, size: r.dp(22)),
        style: IconButton.styleFrom(
          backgroundColor: AppColors.mutedSurface,
          foregroundColor: AppColors.primary,
          disabledBackgroundColor: AppColors.mutedSurface,
          disabledForegroundColor: AppColors.textHint,
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(r.dp(10)),
          ),
        ),
      ),
    );
  }
}