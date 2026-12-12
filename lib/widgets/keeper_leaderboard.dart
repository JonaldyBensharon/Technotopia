import 'package:flutter/material.dart';

import '../models/keeper.dart';
import '../services/game_state.dart';
import '../utils/app_colors.dart';
import '../utils/formatters.dart';
import '../utils/responsive.dart';
import 'game_panel.dart';
import 'stat_pill.dart';

// Pemeringkatan Keeper beserta pilihan urutannya
class KeeperLeaderboard extends StatefulWidget {
  const KeeperLeaderboard({super.key, required this.game});

  final GameState game;

  @override
  State<KeeperLeaderboard> createState() => _KeeperLeaderboardState();
}

class _KeeperLeaderboardState extends State<KeeperLeaderboard> {
  // Lebar kolom peringkat pada judul kolom dan baris agar tetap sejajar
  static const double _rankColumnWidth = 55;

  // Aturan peringkat permainan mendahulukan Reputasi
  bool _sortByReputation = true;

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Row menjaga pill selebar isinya (Align akan membuatnya selebar layar)
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [_buildSortMenu(r)],
        ),
        SizedBox(height: r.dp(8)),
        _buildTable(r),
      ],
    );
  }

  Widget _buildSortMenu(Responsive r) {
    return PopupMenuButton<bool>(
      tooltip: 'Urutkan pemeringkatan',
      initialValue: _sortByReputation,
      onSelected: (value) => setState(() => _sortByReputation = value),
      position: PopupMenuPosition.under,
      offset: Offset(0, r.dp(5)),
      color: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(r.dp(12)),
        side: const BorderSide(color: AppColors.outline),
      ),
      itemBuilder: (context) => [
        _sortMenuItem(true, 'Reputasi'),
        _sortMenuItem(false, 'Koin'),
      ],
      child: StatPill(
        value: _sortByReputation ? 'Reputasi' : 'Koin',
        icon: Icons.keyboard_arrow_down_rounded,
        iconColor: AppColors.primary,
        iconOnRight: true,
        minWidth: 112,
        height: 40,
      ),
    );
  }

  PopupMenuItem<bool> _sortMenuItem(bool value, String label) {
    final selected = _sortByReputation == value;
    return PopupMenuItem<bool>(
      value: value,
      child: Text(
        label,
        style: TextStyle(
          color: AppColors.primary,
          fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildTable(Responsive r) {
    final ranked =
        widget.game.rankedKeepers(byReputation: _sortByReputation);
    final columnStyle = TextStyle(
      color: AppColors.textSecondary,
      fontSize: r.sp(11),
      fontWeight: FontWeight.w700,
    );

    return GamePanel(
      padding: EdgeInsets.fromLTRB(r.dp(10), r.dp(11), r.dp(10), r.dp(10)),
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: r.dp(8)),
            child: Row(
              children: [
                SizedBox(
                  width: r.dp(_rankColumnWidth),
                  child: Text(
                    'Peringkat',
                    textAlign: TextAlign.center,
                    style: columnStyle,
                  ),
                ),
                SizedBox(width: r.dp(8)),
                Expanded(child: Text('Keeper', style: columnStyle)),
                Text('Statistik', style: columnStyle),
              ],
            ),
          ),
          SizedBox(height: r.dp(8)),
          for (var i = 0; i < ranked.length; i++) ...[
            if (i > 0) SizedBox(height: r.dp(7)),
            _buildKeeperRow(ranked[i], i + 1, r),
          ],
        ],
      ),
    );
  }

  Widget _buildKeeperRow(Keeper keeper, int rank, Responsive r) {
    final isPlayer = keeper.type == KeeperType.player;
    final borderColor = isPlayer ? AppColors.capacityBlue : AppColors.outline;

    return Container(
      constraints: BoxConstraints(minHeight: r.dp(54)),
      padding: EdgeInsets.symmetric(horizontal: r.dp(8), vertical: r.dp(6)),
      decoration: BoxDecoration(
        color: AppColors.inputFill,
        borderRadius: BorderRadius.circular(r.dp(11)),
        border: Border.all(color: borderColor, width: isPlayer ? 1.6 : 1),
      ),
      child: Row(
        children: [
          SizedBox(
            width: r.dp(_rankColumnWidth),
            child: Center(
              child: Container(
                width: r.dp(30),
                height: r.dp(28),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(r.dp(7)),
                  border: Border.all(color: borderColor),
                ),
                child: Text(
                  '$rank.',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: r.sp(12),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
          SizedBox(width: r.dp(8)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  keeper.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: r.sp(14),
                    fontWeight: isPlayer ? FontWeight.w800 : FontWeight.w600,
                  ),
                ),
                if (!keeper.isActive)
                  Text(
                    'Tereliminasi',
                    style: TextStyle(
                      color: AppColors.error,
                      fontSize: r.sp(11),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(width: r.dp(8)),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildStatistic(
                Icons.monetization_on,
                AppColors.coin,
                keeper.coins,
                r,
              ),
              SizedBox(height: r.dp(2)),
              _buildStatistic(
                Icons.workspace_premium,
                AppColors.reputation,
                keeper.reputation,
                r,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatistic(
    IconData icon,
    Color iconColor,
    int value,
    Responsive r,
  ) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: iconColor, size: r.dp(14)),
        SizedBox(width: r.dp(5)),
        SizedBox(
          width: r.dp(52),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              AppFormatters.number(value),
              maxLines: 1,
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: r.sp(12),
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
      ],
    );
  }
}