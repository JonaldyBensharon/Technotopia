import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../services/game_history_store.dart';
import '../utils/app_colors.dart';
import '../utils/formatters.dart';
import '../utils/responsive.dart';
import '../widgets/game_header.dart';
import '../widgets/info_panel.dart';

// Layar riwayat dan statistik seluruh permainan yang telah diselesaikan
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late Future<GameHistorySummary> _summaryFuture;

  @override
  void initState() {
    super.initState();
    _summaryFuture = _loadSummary();
  }

  Future<GameHistorySummary> _loadSummary() async {
    try {
      return await GameHistoryStore.loadSummary();
    } catch (error) {
      debugPrint('Gagal memuat riwayat permainan: $error');
      return const GameHistorySummary.empty();
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: math.min(r.maxContentWidth, r.screenSize.width),
            ),
            child: Padding(
              padding: EdgeInsets.fromLTRB(r.dp(16), r.dp(8), r.dp(16), r.dp(12)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  GameHeader(
                    onBack: () => Navigator.of(context).pop(),
                    backTooltip: 'Kembali',
                  ),
                  SizedBox(height: r.dp(14)),
                  Expanded(
                    child: FutureBuilder<GameHistorySummary>(
                      future: _summaryFuture,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState != ConnectionState.done) {
                          return const Center(
                            child: CircularProgressIndicator(
                              color: AppColors.primary,
                            ),
                          );
                        }
                        return SingleChildScrollView(
                          child: _buildContent(
                            r,
                            snapshot.data ?? const GameHistorySummary.empty(),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(Responsive r, GameHistorySummary summary) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GameInfoPanel(
          title: 'Riwayat Permainan',
          children: [
            GameInfoRow(
              label: 'Jumlah permainan',
              value: AppFormatters.number(summary.totalGames),
            ),
          ],
        ),
        SizedBox(height: r.dp(14)),
        GameInfoPanel(
          title: 'Proporsi Akhir Permainan',
          children: [
            _proportionRow(summary, GameEndCategory.maxRoundsReached,
                'Putaran mencapai maksimal'),
            _proportionRow(summary, GameEndCategory.noCompanyLeft,
                'Tidak ada perusahaan tersisa'),
            _proportionRow(summary, GameEndCategory.oneKeeperLeft,
                'Hanya satu Keeper tersisa'),
            _proportionRow(summary, GameEndCategory.other, 'Lainnya'),
          ],
        ),
        if (summary.totalGames == 0) ...[
          SizedBox(height: r.dp(14)),
          Text(
            'Belum ada permainan yang diselesaikan.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: r.sp(14),
            ),
          ),
        ],
      ],
    );
  }

  Widget _proportionRow(
    GameHistorySummary summary,
    GameEndCategory category,
    String label,
  ) {
    final count = summary.countOf(category);
    final percent = AppFormatters.percent(summary.proportionOf(category));
    return GameInfoRow(label: label, value: '$count ($percent)');
  }
}
