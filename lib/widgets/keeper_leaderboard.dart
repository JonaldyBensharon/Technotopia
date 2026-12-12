import 'package:flutter/material.dart';

import '../models/game_models.dart';
import '../models/keeper.dart';
import '../services/game_state.dart';
import '../utils/app_colors.dart';
import '../utils/formatters.dart';
import '../utils/responsive.dart';
import 'game_panel.dart';
import 'stat_pill.dart';

// Pemeringkatan Keeper beserta pilihan urutannya
// Pilihan urutan dikendalikan layar pemanggil agar pemenang ikut berubah
class KeeperLeaderboard extends StatelessWidget {
  const KeeperLeaderboard({
    super.key,
    required this.game,
    required this.sortByReputation,
    required this.onSortChanged,
  });

  final GameState game;

  // true: Reputasi diutamakan
  // false: Koin diutamakan
  final bool sortByReputation;
  final ValueChanged<bool> onSortChanged;

  // Lebar kolom nilai pada ukuran acuan
  // judul kolom dan baris memakai lebar yang sama
  static const double _coinColumnWidth = 66;
  static const double _reputationColumnWidth = 74;
  static const double _columnGap = 8;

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
      initialValue: sortByReputation,
      onSelected: onSortChanged,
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
        value: sortByReputation ? 'Reputasi' : 'Koin',
        icon: Icons.keyboard_arrow_down_rounded,
        iconColor: AppColors.primary,
        iconOnRight: true,
        minWidth: 112,
        height: 40,
      ),
    );
  }

  PopupMenuItem<bool> _sortMenuItem(bool value, String label) {
    final selected = sortByReputation == value;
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
    final ranking = game.rankedKeepers(byReputation: sortByReputation);

    return GamePanel(
      padding: EdgeInsets.fromLTRB(r.dp(10), r.dp(11), r.dp(10), r.dp(10)),
      child: Column(
        children: [
          _buildHeader(r),
          SizedBox(height: r.dp(8)),
          for (var i = 0; i < ranking.length; i++) ...[
            if (i > 0) SizedBox(height: r.dp(7)),
            _buildKeeperRow(ranking[i], r),
          ],
        ],
      ),
    );
  }

  // Judul kolom
  Widget _buildHeader(Responsive r) {
    TextStyle style(bool emphasized) => TextStyle(
          color: emphasized ? AppColors.primary : AppColors.textSecondary,
          fontSize: r.sp(13),
          fontWeight: emphasized ? FontWeight.w800 : FontWeight.w700,
        );

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: r.dp(10)),
      child: Row(
        children: [
          Expanded(child: Text('Keeper', style: style(false))),
          SizedBox(width: r.dp(_columnGap)),
          SizedBox(
            width: r.dp(_coinColumnWidth),
            child: Text(
              'Koin',
              textAlign: TextAlign.right,
              style: style(!sortByReputation),
            ),
          ),
          SizedBox(width: r.dp(_columnGap)),
          SizedBox(
            width: r.dp(_reputationColumnWidth),
            child: Text(
              'Reputasi',
              textAlign: TextAlign.right,
              style: style(sortByReputation),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKeeperRow(KeeperRanking entry, Responsive r) {
    final keeper = entry.keeper;
    final isPlayer = keeper.type == KeeperType.player;
    final borderColor = isPlayer ? AppColors.capacityBlue : AppColors.outline;

    return Container(
      constraints: BoxConstraints(minHeight: r.dp(60)),
      padding: EdgeInsets.symmetric(horizontal: r.dp(10), vertical: r.dp(8)),
      decoration: BoxDecoration(
        color: AppColors.inputFill,
        borderRadius: BorderRadius.circular(r.dp(11)),
        border: Border.all(color: borderColor, width: isPlayer ? 1.6 : 1),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Peringkat ${entry.rank}',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: r.sp(12),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  keeper.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: r.sp(16),
                    fontWeight: isPlayer ? FontWeight.w800 : FontWeight.w700,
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
          SizedBox(width: r.dp(_columnGap)),
          _buildValue(
            keeper.coins,
            r.dp(_coinColumnWidth),
            !sortByReputation,
            r,
          ),
          SizedBox(width: r.dp(_columnGap)),
          _buildValue(
            keeper.reputation,
            r.dp(_reputationColumnWidth),
            sortByReputation,
            r,
          ),
        ],
      ),
    );
  }

  Widget _buildValue(int value, double width, bool emphasized, Responsive r) {
    return SizedBox(
      width: width,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerRight,
        child: Text(
          AppFormatters.number(value),
          maxLines: 1,
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: r.sp(16),
            fontWeight: emphasized ? FontWeight.w800 : FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }
}