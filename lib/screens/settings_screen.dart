import 'package:flutter/material.dart';

import '../services/app_settings.dart';
import '../utils/app_colors.dart';
import '../utils/formatters.dart';
import '../utils/responsive.dart';
import '../widgets/game_button.dart';

// Layar pengaturan: sakelar suara, skor tertinggi, panduan singkat, dan versi
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  void initState() {
    super.initState();
    AppSettings.instance.addListener(_onSettingsChanged);
  }

  @override
  void dispose() {
    AppSettings.instance.removeListener(_onSettingsChanged);
    super.dispose();
  }

  void _onSettingsChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _toggleSound(bool value) async {
    await AppSettings.instance.setSoundEnabled(value);
  }

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);
    final horizontalPadding = r.dp(16);
    final topPadding = r.dp(16);
    final bottomPadding = r.dp(16);

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final contentWidth = (constraints.maxWidth - horizontalPadding * 2)
                .clamp(0.0, r.maxContentWidth);

            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                topPadding,
                horizontalPadding,
                bottomPadding,
              ),
              child: Center(
                child: SizedBox(
                  width: contentWidth,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildHeader(r),
                      SizedBox(height: r.dp(16)),
                      _buildSoundCard(r),
                      SizedBox(height: r.dp(12)),
                      _buildHighScoreCard(r),
                      SizedBox(height: r.dp(12)),
                      _buildGuideCard(r),
                      SizedBox(height: r.dp(12)),
                      _buildVersionCard(r),
                      SizedBox(height: r.dp(16)),
                      GameActionBar(
                        buttons: [
                          GameButton(
                            onPressed: () => Navigator.of(context).pop(),
                            child: const Text('Kembali'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader(Responsive r) {
    return Row(
      children: [
        IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: Icon(Icons.arrow_back, size: r.dp(26)),
          color: AppColors.primary,
          tooltip: 'Kembali',
        ),
        SizedBox(width: r.dp(4)),
        Expanded(
          child: Text(
            'Pengaturan',
            style: TextStyle(
              color: AppColors.primary,
              fontSize: r.sp(24),
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSoundCard(Responsive r) {
    final enabled = AppSettings.instance.soundEnabled;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: r.dp(16), vertical: r.dp(12)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border, width: 1.2),
        borderRadius: BorderRadius.circular(r.dp(12)),
      ),
      child: Row(
        children: [
          Icon(
            enabled ? Icons.volume_up : Icons.volume_off,
            size: r.dp(24),
            color: AppColors.primary,
          ),
          SizedBox(width: r.dp(12)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Suara Efek',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: r.sp(15),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: r.dp(2)),
                Text(
                  enabled ? 'Aktif' : 'Nonaktif',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: r.sp(13),
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: enabled,
            onChanged: _toggleSound,
            activeThumbColor: AppColors.onPrimary,
            activeTrackColor: AppColors.primary,
          ),
        ],
      ),
    );
  }

  Widget _buildHighScoreCard(Responsive r) {
    final highScore = AppSettings.instance.highScore;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: r.dp(16), vertical: r.dp(14)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border, width: 1.2),
        borderRadius: BorderRadius.circular(r.dp(12)),
      ),
      child: Row(
        children: [
          Icon(Icons.emoji_events, size: r.dp(26), color: AppColors.coin),
          SizedBox(width: r.dp(12)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Skor Tertinggi',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: r.sp(15),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: r.dp(2)),
                Text(
                  'Reputasi akhir terbaik yang pernah dicapai',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: r.sp(13),
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: r.dp(8)),
          Text(
            AppFormatters.number(highScore),
            style: TextStyle(
              color: AppColors.primary,
              fontSize: r.sp(22),
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGuideCard(Responsive r) {
    const items = <({String title, String description})>[
      (
        title: 'Tujuan',
        description:
            'Kelola perusahaan dan Secret dengan baik agar reputasi Keeper tertinggi di akhir permainan.',
      ),
      (
        title: 'Koin',
        description:
            'Bayar layanan operasional dan tingkatkan infrastrustruktur perusahaan.',
      ),
      (
        title: 'Reputasi',
        description:
            'Nilai kepercayaan perusahaan; menentukan pemenang dan skor tertinggi.',
      ),
      (
        title: 'Kebocoran Secret',
        description:
            'Jaga Secret tetap aman. Kebocoran menurunkan reputasi Anda.',
      ),
    ];

    return Container(
      padding: EdgeInsets.fromLTRB(r.dp(16), r.dp(12), r.dp(16), r.dp(16)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border, width: 1.2),
        borderRadius: BorderRadius.circular(r.dp(12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Text(
              'Panduan Singkat',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: r.sp(16),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          SizedBox(height: r.dp(10)),
          const Divider(height: 1, thickness: 1, color: AppColors.border),
          SizedBox(height: r.dp(10)),
          for (var i = 0; i < items.length; i++)
            Padding(
              padding: EdgeInsets.only(bottom: i == items.length - 1 ? 0 : r.dp(10)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    items[i].title,
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: r.sp(14),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: r.dp(2)),
                  Text(
                    items[i].description,
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: r.sp(13),
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildVersionCard(Responsive r) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: r.dp(16), vertical: r.dp(12)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border, width: 1.2),
        borderRadius: BorderRadius.circular(r.dp(12)),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, size: r.dp(22), color: AppColors.textSecondary),
          SizedBox(width: r.dp(10)),
          Text(
            'Versi',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: r.sp(14),
              fontWeight: FontWeight.w600,
            ),
          ),
          const Spacer(),
          Text(
            '1.0.0',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: r.sp(13),
            ),
          ),
        ],
      ),
    );
  }
}
