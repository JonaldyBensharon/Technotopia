import 'package:flutter/material.dart';

// Teks nilai
class GameValueText extends StatelessWidget {
  const GameValueText(
    this.value, {
    super.key,
    required this.style,
    this.textAlign = TextAlign.right,
  });

  static const String _arrow = '→';

  final String value;
  final TextStyle style;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    if (!value.contains(_arrow)) {
      return Text(value, textAlign: textAlign, style: style);
    }

    final parts = value.split(_arrow).map((part) => part.trim()).toList();
    final iconSize = (style.fontSize ?? 14) * 1.2;
    final gap = iconSize * 0.3;

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        for (var i = 0; i < parts.length; i++) ...[
          if (i > 0)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: gap),
              child: Icon(
                Icons.arrow_forward_rounded,
                size: iconSize,
                color: style.color,
              ),
            ),
          Text(parts[i], style: style),
        ],
      ],
    );
  }
}