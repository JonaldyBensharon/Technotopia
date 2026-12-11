import 'dart:math' as math;
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/game_config.dart';
import '../services/game_state.dart';
import '../services/session_countdown.dart';
import '../models/keeper.dart';
import '../utils/app_colors.dart';
import '../utils/formatters.dart';
import '../utils/responsive.dart';
import '../widgets/game_button.dart';
import '../widgets/game_dialog.dart';
import '../widgets/game_header.dart';
import '../widgets/game_panel.dart';
import '../widgets/stat_pill.dart';

// Layar sesi persiapan sebelum putaran dimulai
class PreparationScreen extends StatefulWidget {
  const PreparationScreen({
    super.key,
    required this.game,
    required this.onSave,
  });

  final GameState game;
  final Future<void> Function(GameState game) onSave;

  @override
  State<PreparationScreen> createState() => _PreparationScreenState();
}

class _PreparationScreenState extends State<PreparationScreen>
    with WidgetsBindingObserver {
  // Batas teknis panjang input agar nilai tetap aman diproses sebagai bilangan bulat
  static const int _maxPriceDigits = 9;

  static const String _preparationPhase = 'preparation';

  static const IconData _upgradeIcon = Icons.keyboard_double_arrow_up;
  static const IconData _illegalSaleIcon = Icons.currency_exchange;

  late final GameState _game;
  late final TextEditingController _priceController;

  // Timer sesi persiapan
  // null pada putaran tanpa batas waktu
  SessionCountdown? _countdown;
  Duration _timeLeft = Duration.zero;

  // Sesi persiapan berakhir karena waktu habis 
  //aksi tidak dapat dilakukan lagi
  bool _isSessionClosed = false;

  // Pengguna sedang keluar dari layar
  // timer tidak dijalankan
  bool _isLeaving = false;

  // Mencegah kotak dialog terbuka lebih dari satu kali akibat ketukan beruntun
  bool _isDialogOpen = false;

  Keeper get _player => _game.player;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _game = widget.game;
    _game.sessionPhase = _preparationPhase;
    _priceController = TextEditingController(
      text: '${_player.managementPrice}',
    );
    _setUpCountdown();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _countdown?.dispose();
    _priceController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        _resumeCountdown();
      case AppLifecycleState.inactive:
        _persistProgressSilently();
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        // Aplikasi ditinggalkan
        // timer dihentikan dan sisa waktunya disimpan
        _countdown?.pause();
        _persistProgressSilently();
    }
  }

  // Timer
  // Putaran pertama tidak menggunakan timer. Mulai putaran kedua, sisa waktu
  // yang tersimpan digunakan kembali agar permainan berlanjut tepat seperti saat ditinggalkan.
  void _setUpCountdown() {
    if (!_game.isTimedRound) return;

    final initial = _game.timerStartFor(GameConfig.preparationDuration);

    _timeLeft = initial;
    _countdown = SessionCountdown(
      initial: initial,
      onTick: (remaining) {
        if (mounted) setState(() => _timeLeft = remaining);
      },
      onFinished: _onPreparationTimeout,
    );

    // Timer baru berjalan setelah layar selesai ditampilkan
    WidgetsBinding.instance.addPostFrameCallback((_) => _resumeCountdown());
  }

  void _resumeCountdown() {
    if (!mounted || _isLeaving) return;
    _countdown?.start();
  }

  // Waktu sesi persiapan habis
  // Harga yang belum dikonfirmasi dibatalkan sehingga harga tetap menggunakan harga terakhir 
  // tidak ada upgrade maupun penjualan ilegal otomatis.
  void _onPreparationTimeout() {
    if (!mounted || _isSessionClosed) return;

    // Menutup kotak dialog yang masih terbuka tanpa menjalankan aksinya
    if (_isDialogOpen) Navigator.of(context).pop();
    FocusScope.of(context).unfocus();

    setState(() {
      _isSessionClosed = true;
      _priceController.text = '${_player.managementPrice}';
    });
    _persistProgressSilently();
    _showMessage(
      'Waktu sesi persiapan habis. '
      'Layar sesi berikutnya akan dikembangkan pada tahap selanjutnya.',
    );
  }

  // Penyimpanan progres
  Future<void> _persistProgress() async {
    if (!_isSessionClosed) {
      final enteredPrice = int.tryParse(_priceController.text.trim());
      if (enteredPrice != null) {
        _player.managementPrice = enteredPrice;
      }
    }
    final countdown = _countdown;
    if (countdown != null) {
      _game.remainingTimerMilliseconds = countdown.remaining.inMilliseconds;
    }
    await widget.onSave(_game);
  }

  void _persistProgressSilently() {
    unawaited(_persistProgress().catchError((_) {}));
  }

  // Mengembalikan true bila aksi sesi persiapan masih dapat dilakukan
  bool _ensureSessionOpen() {
    if (!_isSessionClosed) return true;
    _showMessage('Waktu sesi persiapan telah habis.');
    return false;
  }

  // Harga
  void _changePrice(int difference) {
    if (!_ensureSessionOpen()) return;
    FocusScope.of(context).unfocus();
    _commitPrice();
    _setPrice(_player.managementPrice + difference);
  }

  // Input kosong dikembalikan ke harga terakhir
  void _commitPrice() {
    if (_isSessionClosed) {
      _priceController.text = '${_player.managementPrice}';
      return;
    }
    final enteredPrice = int.tryParse(_priceController.text.trim());
    _setPrice(enteredPrice ?? _player.managementPrice);
  }

  void _setPrice(int price) {
    setState(() {
      _player.managementPrice = price;
      _priceController.text = '${_player.managementPrice}';
    });
    _persistProgressSilently();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  // Menutup keyboard dan menyimpan harga sebelum dialog ditampilkan
  void _prepareForDialog() {
    FocusScope.of(context).unfocus();
    _commitPrice();
  }

  // Dialog tidak menghentikan timer
  Future<T?> _openDialog<T>(Future<T?> Function() show) async {
    if (_isDialogOpen) return null;
    _isDialogOpen = true;
    try {
      return await show();
    } finally {
      _isDialogOpen = false;
    }
  }

  String _blockMessage(ActionBlock block) => switch (block) {
        ActionBlock.keeperInactive => 'Keeper sudah berhenti beroperasi.',
        ActionBlock.maxInfrastructureLevel =>
          'Infrastruktur sudah mencapai level maksimal.',
        ActionBlock.upgradedThisRound =>
          'Peningkatan hanya dapat dilakukan satu kali setiap putaran.',
        ActionBlock.insufficientCoins => 'Koin tidak mencukupi.',
        ActionBlock.noManagedSecret =>
          'Diperlukan minimal satu Secret untuk melakukan penjualan ilegal.',
        ActionBlock.soldThisRound =>
          'Penjualan ilegal hanya dapat dilakukan satu kali setiap putaran.',
      };

  GameDialogAction<bool> get _cancelAction => const GameDialogAction(
        child: Text('Batal'),
        tone: GameButtonTone.danger,
        value: false,
      );

  Future<void> _onBackPressed() async {
    if (_isLeaving) return;
    _prepareForDialog();

    final confirmed = await _openDialog(
      () => showGameDialog<bool>(
        context,
        title: 'Apakah Anda yakin ingin keluar?',
        message: _countdown != null && !_isSessionClosed
            ? 'Timer putaran tetap berjalan selama kotak dialog ini terbuka. '
                'Timer dihentikan setelah Anda keluar.'
            : null,
        leading: const GameDialogAction(
          child: Text('Kembali'),
          tone: GameButtonTone.danger,
          value: true,
        ),
        trailing: const GameDialogAction(
          child: Text('Lanjutkan'),
          tone: GameButtonTone.primary,
          value: false,
        ),
      ),
    );

    if (confirmed != true || !mounted) return;

    // Timer dihentikan sebelum sisa waktunya disimpan
    _isLeaving = true;
    _countdown?.pause();
    try {
      await _persistProgress();
    } catch (_) {
      _isLeaving = false;
      _resumeCountdown();
      if (mounted) _showMessage('Progres gagal disimpan. Coba keluar kembali.');
      return;
    }
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _onUpgradePressed() async {
    if (!_ensureSessionOpen()) return;
    _prepareForDialog();

    final block = _game.upgradeBlock(_player);
    if (block != null && block != ActionBlock.insufficientCoins) {
      _showMessage(_blockMessage(block));
      return;
    }

    // Dialog tetap ditampilkan saat koin kurang agar biaya upgrade terlihat
    final quote = _game.upgradeQuote(_player)!;
    final canAfford = block == null;

    final confirmed = await _openDialog(
      () => showGameDialog<bool>(
        context,
        title: 'Tingkatkan Infrastruktur?',
        details: [
          GameDialogDetail(
            label: 'Kapasitas Secret',
            value: '${quote.currentCapacity} → ${quote.nextCapacity}',
            valueColor: AppColors.success,
          ),
          GameDialogDetail(
            label: 'Reputasi',
            value: '+${quote.reputationBonus}',
            valueColor: AppColors.success,
          ),
        ],
        note: canAfford ? null : _blockMessage(ActionBlock.insufficientCoins),
        leading: _cancelAction,
        trailing: GameDialogAction(
          child: GameDialogCoinLabel(
            icon: _upgradeIcon,
            amount: '-${AppFormatters.number(quote.cost)}',
          ),
          tone: GameButtonTone.primary,
          value: true,
          enabled: canAfford,
          tooltip: 'Bayar ${AppFormatters.number(quote.cost)} Koin',
        ),
      ),
    );

    if (confirmed != true || !mounted || _isSessionClosed) return;
    if (!_game.upgradeInfrastructure(_player)) {
      final latestBlock = _game.upgradeBlock(_player);
      if (latestBlock != null) _showMessage(_blockMessage(latestBlock));
      return;
    }

    setState(() {});
    _persistProgressSilently();
    _showMessage(
      'Infrastruktur naik ke Level ${_player.infrastructureLevel}. '
      'Kapasitas Secret menjadi ${_player.capacity}.',
    );
  }

  Future<void> _onIllegalSalePressed() async {
    if (!_ensureSessionOpen()) return;
    _prepareForDialog();

    final block = _game.illegalSaleBlock(_player);
    if (block != null) {
      _showMessage(_blockMessage(block));
      return;
    }

    final quote = _game.illegalSaleQuote(_player)!;

    final confirmed = await _openDialog(
      () => showGameDialog<bool>(
        context,
        title: 'Jual Secret secara Ilegal?',
        details: [
          GameDialogDetail(
            label: 'Risiko Kebocoran',
            value: '${AppFormatters.percent(quote.currentRisk)} → '
                '${AppFormatters.percent(quote.nextRisk)}',
            valueColor: AppColors.error,
          ),
        ],
        leading: _cancelAction,
        trailing: GameDialogAction(
          child: GameDialogCoinLabel(
            icon: _illegalSaleIcon,
            amount: '+${AppFormatters.number(quote.reward)}',
          ),
          tone: GameButtonTone.primary,
          value: true,
          tooltip: 'Terima ${AppFormatters.number(quote.reward)} Koin',
        ),
      ),
    );

    if (confirmed != true || !mounted || _isSessionClosed) return;
    final reward = _game.sellSecretIllegally(_player);
    if (reward == null) {
      final latestBlock = _game.illegalSaleBlock(_player);
      if (latestBlock != null) _showMessage(_blockMessage(latestBlock));
      return;
    }

    setState(() {});
    _persistProgressSilently();
    _showMessage(
      'Secret terjual. +${AppFormatters.number(reward)} Koin diterima.',
    );
  }

  void _startRound() {
    FocusScope.of(context).unfocus();
    _commitPrice();
    _persistProgressSilently();
    _showMessage('Layar sesi berikutnya akan dikembangkan pada tahap selanjutnya.');
  }

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);
    final horizontalPadding = r.dp(16);
    final topPadding = r.dp(8);
    final bottomPadding = r.dp(12);

  // Tombol kembali sistem akan melalui validasi
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBackPressed();
      },
      child: Scaffold(
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final contentWidth = math.max(
                0.0,
                math.min(
                  constraints.maxWidth - horizontalPadding * 2,
                  r.maxContentWidth,
                ),
              );
              final minContentHeight = math.max(
                0.0,
                constraints.maxHeight - topPadding - bottomPadding,
              );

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
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: minContentHeight),
                      child: IntrinsicHeight(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            GameHeader(
                              onBack: _onBackPressed,
                              backTooltip: 'Keluar',
                            ),
                            SizedBox(height: r.dp(6)),
                            _buildSessionStatus(),
                            SizedBox(height: r.dp(12)),
                            _buildCitySummary(r),
                            SizedBox(height: r.dp(12)),
                            _buildRivalKeepers(r),
                            SizedBox(height: r.dp(14)),
                            _buildPlayerSection(r),
                            SizedBox(height: r.dp(14)),
                            _buildPriceSection(r),
                            SizedBox(height: r.dp(12)),
                            _buildActions(r),
                            const Spacer(),
                            _buildStartAction(),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  // Timer
  Widget _buildSessionStatus() {
    final isTimed = _countdown != null;

    return Row(
      children: [
        StatPill(
          value: AppFormatters.countdown(isTimed ? _timeLeft : Duration.zero),
          minWidth: 76,
          muted: !isTimed || _isSessionClosed,
        ),
        const Spacer(),
        StatPill(
          value: 'Putaran: ${_game.round}/${GameConfig.maxRounds}',
        ),
      ],
    );
  }

  Widget _buildCitySummary(Responsive r) {
    return GamePanel(
      padding: EdgeInsets.symmetric(
        horizontal: r.dp(16),
        vertical: r.dp(10),
      ),
      child: Column(
        children: [
          _InfoRow(
            label: 'Total Koin',
            value: AppFormatters.number(_game.totalCityCoins),
          ),
          SizedBox(height: r.dp(6)),
          _InfoRow(
            label: 'Jumlah Perusahaan',
            value: '${_game.activeCompanyCount}',
          ),
          SizedBox(height: r.dp(6)),
          _InfoRow(
            label: 'Jumlah Keeper',
            value: '${_game.activeKeeperCount}',
          ),
        ],
      ),
    );
  }

  Widget _buildRivalKeepers(Responsive r) {
    final rivals = _game.rivals;

    return Column(
      children: [
        for (var i = 0; i < rivals.length; i++) ...[
          if (i > 0) SizedBox(height: r.dp(8)),
          GamePanel(
            padding: EdgeInsets.symmetric(
              horizontal: r.dp(16),
              vertical: r.dp(7),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    rivals[i].name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: r.sp(16),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                StatPill.reputation(rivals[i].reputation),
                SizedBox(width: r.dp(8)),
                StatPill.coin(rivals[i].coins),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildPlayerSection(Responsive r) {
    final player = _player;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Nama berada di luar kartu agar 20 karakter tetap muat dalam satu baris
        Text(
          player.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: r.sp(18),
            fontWeight: FontWeight.w800,
          ),
        ),
        SizedBox(height: r.dp(6)),
        GamePanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  StatPill.reputation(player.reputation),
                  const Spacer(),
                  StatPill.coin(player.coins),
                ],
              ),
              SizedBox(height: r.dp(12)),
              _InfoRow(
                label: 'Kapasitas Secret',
                value: '${player.managedSecrets}/${player.capacity}',
              ),
              SizedBox(height: r.dp(6)),
              ClipRRect(
                borderRadius: BorderRadius.circular(r.dp(20)),
                child: LinearProgressIndicator(
                  value: player.capacityUsage,
                  minHeight: r.dp(8),
                  backgroundColor: AppColors.border,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppColors.capacityBlue,
                  ),
                ),
              ),
              SizedBox(height: r.dp(12)),
              _InfoRow(
                label: 'Biaya Operasional',
                value: '${AppFormatters.number(player.operationalCost)} Koin',
              ),
              SizedBox(height: r.dp(6)),
              _InfoRow(
                label: 'Risiko Kebocoran',
                value: AppFormatters.percent(player.leakRisk),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPriceSection(Responsive r) {
    final canDecrease = !_isSessionClosed &&
        _player.managementPrice > GameConfig.minimumManagementPrice;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Harga Pengelolaan Secret',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: r.sp(16),
            fontWeight: FontWeight.w800,
          ),
        ),
        SizedBox(height: r.dp(6)),
        Container(
          height: r.dp(50),
          padding: EdgeInsets.symmetric(horizontal: r.dp(6)),
          decoration: BoxDecoration(
            color: AppColors.inputFill,
            borderRadius: BorderRadius.circular(r.dp(12)),
            border: Border.all(color: AppColors.outline),
          ),
          child: Row(
            children: [
              _PriceButton(
                icon: Icons.remove,
                tooltip: 'Kurangi harga',
                onPressed: canDecrease
                    ? () => _changePrice(-GameConfig.managementPriceStep)
                    : null,
              ),
              Expanded(
                child: TextField(
                  controller: _priceController,
                  enabled: !_isSessionClosed,
                  textAlign: TextAlign.center,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(_maxPriceDigits),
                  ],
                  cursorColor: AppColors.primary,
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: r.sp(20),
                    fontWeight: FontWeight.w800,
                  ),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    isCollapsed: true,
                    contentPadding: EdgeInsets.zero,
                    suffixStyle: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: r.sp(12),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onSubmitted: (_) => _commitPrice(),
                  onTapOutside: (_) {
                    FocusScope.of(context).unfocus();
                    _commitPrice();
                  },
                ),
              ),
              _PriceButton(
                icon: Icons.add,
                tooltip: 'Tambah harga',
                onPressed: _isSessionClosed
                    ? null
                    : () => _changePrice(GameConfig.managementPriceStep),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActions(Responsive r) {
    return Row(
      children: [
        Expanded(
          child: _ActionButton(
            icon: _upgradeIcon,
            label: 'Infrastruktur',
            color: AppColors.accentOrange,
            onPressed: _onUpgradePressed,
          ),
        ),
        SizedBox(width: r.dp(12)),
        Expanded(
          child: _ActionButton(
            icon: Icons.receipt_long,
            label: 'Jual Secret',
            color: AppColors.accentOrange,
            onPressed: _onIllegalSalePressed,
          ),
        ),
      ],
    );
  }

  Widget _buildStartAction() {
    return GameActionBar(
      buttons: [
        GameButton(
          onPressed: _startRound,
          child: const Text('Mulai Putaran'),
        ),
      ],
    );
  }
}

// Baris label di kiri dan nilai di kanan
class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);

    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: r.sp(13),
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        SizedBox(width: r.dp(8)),
        Text(
          value,
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: r.sp(14),
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _PriceButton extends StatelessWidget {
  const _PriceButton({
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

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);

    return SizedBox(
      height: r.dp(46),
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: color,
          foregroundColor: AppColors.primary,
          elevation: 0,
          padding: EdgeInsets.symmetric(horizontal: r.dp(10)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(r.dp(12)),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: r.dp(24)),
            SizedBox(width: r.dp(8)),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                    fontSize: r.sp(14),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}