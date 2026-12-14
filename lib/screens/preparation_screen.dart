import 'package:flutter/material.dart';

import '../models/game_models.dart';
import '../models/keeper.dart';
import '../routes/game_routes.dart';
import '../services/game_config.dart';
import '../services/game_session.dart';
import '../services/game_state.dart';
import '../utils/app_colors.dart';
import '../utils/formatters.dart';
import '../utils/responsive.dart';
import '../widgets/game_button.dart';
import '../widgets/game_dialog.dart';
import '../widgets/game_header.dart';
import '../widgets/game_panel.dart';
import '../widgets/game_stepper.dart';
import '../widgets/info_panel.dart';
import '../widgets/keeper_action_dialogs.dart';
import '../widgets/keeper_status_card.dart';
import '../widgets/session_frame.dart';
import '../widgets/session_status_bar.dart';
import 'session_screen_mixin.dart';

// Layar sesi persiapan pemain atau mode pengamat setelah pemain tereliminasi
class PreparationScreen extends StatefulWidget {
  const PreparationScreen({super.key, required this.session});

  final GameSession session;

  @override
  State<PreparationScreen> createState() => _PreparationScreenState();
}

class _PreparationScreenState extends State<PreparationScreen>
    with WidgetsBindingObserver, SessionScreenMixin<PreparationScreen> {
  // Lama indikator proses ditampilkan saat pengamat memulai putaran
  static const Duration _roundTransitionDuration = Duration(milliseconds: 1000);

  late final GameState _game;
  late final TextEditingController _priceController;

  // Ditetapkan sekali agar tampilan tidak berubah saat putaran sedang diproses
  late final bool _isObserverMode;

  // Keeper NPC beserta keputusan persiapannya hanya untuk mode pengamat
  late final List<Keeper> _observedRivals;

  GameState? _frozenView;

  // Sesi persiapan berakhir
  // aksi tidak dapat dilakukan lagi
  bool _isSessionClosed = false;

  // Dialog aksi (infrastruktur, penjualan ilegal) yang sedang terbuka.
  // Dialog keluar dikelola oleh GameSession dan tidak ditutup saat waktu habis.
  bool _isActionDialogOpen = false;
  bool _isStartingRound = false;

  // Teks indikator proses
  // null bila tidak sedang ditampilkan
  String? _busyLabel;

  @override
  GameSession get session => widget.session;

  @override
  bool get isSessionFinished => _isSessionClosed;

  Keeper get _player => _game.player;

  GameState get _view => _frozenView ?? _game;

  @override
  void initState() {
    super.initState();
    _game = widget.session.game;
    _isObserverMode = !_player.isActive;
    _observedRivals =
        _isObserverMode ? _game.previewRivals() : const <Keeper>[];
    _priceController = TextEditingController(
      text: '${_player.managementPrice}',
    );
    setUpCountdown(GameConfig.preparationDuration);
  }

  @override
  void dispose() {
    _priceController.dispose();
    super.dispose();
  }

  // Waktu sesi persiapan habis
  // Harga yang sudah diubah pemain (tombol atau input langsung) menjadi ketetapan walau belum dikonfirmasi
  // tidak ada upgrade maupun penjualan ilegal otomatis.
  @override
  void onTimeout() {
    if (!mounted || _isSessionClosed) return;

    // Menutup dialog aksi yang masih terbuka tanpa menjalankan aksinya
    if (_isActionDialogOpen) Navigator.of(context).pop();
    FocusScope.of(context).unfocus();

    if (_player.isActive) _commitPrice();
    setState(() => _isSessionClosed = true);
    _startRound(alreadyClosed: true);
  }

  @override
  void onBeforeLeaveDialog() {
    if (_player.isActive) _commitPrice();
  }

  // Penyimpanan progres
  @override
  Future<void> persistProgress() async {
    // Putaran sudah diproses dan disimpan oleh _startRound
    if (_isStartingRound) return;
    if (!_isSessionClosed && _player.isActive) {
      final enteredPrice = int.tryParse(_priceController.text.trim());
      if (enteredPrice != null) {
        _player.managementPrice = enteredPrice;
      }
    }
    await saveSession();
  }

  // Mengembalikan true bila aksi sesi persiapan masih dapat dilakukan
  bool _ensureSessionOpen() {
    if (!_isSessionClosed) return true;
    showMessage('Waktu sesi persiapan telah habis.');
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
    persistSilently();
  }

  // Menutup keyboard dan menyimpan harga sebelum dialog aksi ditampilkan
  void _prepareForDialog() {
    FocusScope.of(context).unfocus();
    if (_player.isActive) _commitPrice();
  }

  // Dialog tidak menghentikan timer
  Future<T?> _openActionDialog<T>(Future<T?> Function() show) async {
    if (_isActionDialogOpen || session.dialogOpen.value) return null;
    _isActionDialogOpen = true;
    try {
      return await show();
    } finally {
      _isActionDialogOpen = false;
    }
  }

  Future<void> _onUpgradePressed() async {
    if (!_ensureSessionOpen()) return;
    _prepareForDialog();

    final block = _game.upgradeBlock(_player);
    if (block != null && block != ActionBlock.insufficientCoins) {
      showMessage(actionBlockMessage(block));
      return;
    }

    // Dialog tetap ditampilkan saat koin kurang agar biaya upgrade terlihat
    final quote = _game.upgradeQuote(_player)!;

    final confirmed = await _openActionDialog(
      () => showUpgradeDialog(
        context,
        quote: quote,
        canAfford: block == null,
        shade: session.dialogOpen,
      ),
    );

    if (confirmed != true || !mounted || _isSessionClosed) return;
    if (!_game.upgradeInfrastructure(_player)) {
      final latestBlock = _game.upgradeBlock(_player);
      if (latestBlock != null) showMessage(actionBlockMessage(latestBlock));
      return;
    }

    setState(() {});
    persistSilently();
    showMessage(
      'Infrastruktur naik ke Level ${_player.infrastructureLevel}. '
      'Kapasitas Secret menjadi ${_player.capacity}.',
    );
  }

  Future<void> _onIllegalSalePressed() async {
    if (!_ensureSessionOpen()) return;
    _prepareForDialog();

    final block = _game.illegalSaleBlock(_player);
    if (block != null) {
      showMessage(actionBlockMessage(block));
      return;
    }

    final quote = _game.illegalSaleQuote(_player)!;

    final confirmed = await _openActionDialog(
      () => showIllegalSaleDialog(
        context,
        quote: quote,
        shade: session.dialogOpen,
      ),
    );

    if (confirmed != true || !mounted || _isSessionClosed) return;
    final reward = _game.sellSecretIllegally(_player);
    if (reward == null) {
      final latestBlock = _game.illegalSaleBlock(_player);
      if (latestBlock != null) showMessage(actionBlockMessage(latestBlock));
      return;
    }

    setState(() {});
    persistSilently();
    showMessage(
      'Secret terjual. +${AppFormatters.number(reward)} Koin diterima.',
    );
  }

  Future<void> _endObserverGame() async {
    if (!_isObserverMode || isLeaving || _isStartingRound || _isSessionClosed) {
      return;
    }

    final confirmed = await _openActionDialog(
      () => showEndGameDialog(context, session),
    );
    if (confirmed != true ||
        !mounted ||
        isLeaving ||
        _isStartingRound ||
        _isSessionClosed) {
      return;
    }

    isLeaving = true;
    countdown?.pause();
    await GameRoutes.endEliminatedGame(context, session);
  }

  Future<void> _startRound({bool alreadyClosed = false}) async {
    if (_isStartingRound || isLeaving) return;
    if (!alreadyClosed && !_ensureSessionOpen()) return;
    final timer = countdown;
    if (!alreadyClosed && timer != null && timer.remaining == Duration.zero) {
      onTimeout();
      return;
    }

    FocusScope.of(context).unfocus();
    if (!alreadyClosed && _player.isActive) {
      final entered = int.tryParse(_priceController.text.trim());
      _player.managementPrice = entered ?? _player.managementPrice;
      _priceController.text = '${_player.managementPrice}';
    }
    _isStartingRound = true;
    isLeaving = true;
    countdown?.pause();

    final snapshot = GameState.fromJson(_game.toJson());
    var advanced = false;
    setState(() {
      _frozenView = snapshot;
      _isSessionClosed = true;
      if (_isObserverMode) {
        _busyLabel = 'Menjalankan Putaran Ke-${_game.round}';
      }
    });

    try {
      _game.playRound();
      advanced = true;
      _game.remainingTimerMilliseconds = null;
      await widget.session.save();
      // Timer putaran berikutnya baru dibuat bersama layar barunya
      if (_isObserverMode) {
        await Future<void>.delayed(_roundTransitionDuration);
      }
      if (!mounted) return;
      // Layar diganti tanpa menutup dialog keluar yang mungkin masih terbuka
      GameRoutes.replaceSession(context, widget.session);
    } catch (error) {
      _isStartingRound = false;
      isLeaving = false;
      if (mounted) {
        setState(() {
          _busyLabel = null;
          if (!advanced) _frozenView = null;
        });
        showMessage('Putaran gagal diproses atau disimpan. Coba kembali.');
        handlePendingExit();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);

    // Tombol kembali sistem akan melalui validasi
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) requestLeave();
      },
      child: SessionFrame(
        session: session,
        busyLabel: _busyLabel,
        header: GameHeader(onBack: requestLeave, backTooltip: 'Keluar'),
        statusBar: SessionStatusBar(
          timeLeft: timeLeft,
          isTimed: countdown != null,
          round: _view.round,
          muted: _isSessionClosed,
        ),
        children: [
          _buildCitySummary(r),
          SizedBox(height: r.dp(12)),
          if (_isObserverMode)
            ..._buildObserverContent(r)
          else
            ..._buildPlayerContent(r),
        ],
      ),
    );
  }

  Widget _buildCitySummary(Responsive r) {
    final view = _view;

    return GamePanel(
      padding: EdgeInsets.symmetric(horizontal: r.dp(16), vertical: r.dp(7)),
      child: Column(
        children: [
          GameInfoRow(
            label: 'Total Koin',
            value: AppFormatters.number(view.totalCityCoins),
            verticalPadding: 3,
          ),
          GameInfoRow(
            label: 'Jumlah Perusahaan',
            value: '${view.activeCompanyCount}',
            verticalPadding: 3,
          ),
          GameInfoRow(
            label: 'Jumlah Keeper',
            value: '${view.activeKeeperCount}',
            verticalPadding: 3,
          ),
        ],
      ),
    );
  }

  // Mode pengamat: kondisi lengkap Keeper yang masih beroperasi
  List<Widget> _buildObserverContent(Responsive r) {
    final keepers = _observedRivals.where((keeper) => keeper.isActive).toList();

    return [
      for (var i = 0; i < keepers.length; i++) ...[
        if (i > 0) SizedBox(height: r.dp(12)),
        KeeperStatusCard(keeper: keepers[i], showPrice: true),
      ],
      const Spacer(),
      GameChoiceBar(
        secondaryLabel: 'Akhiri Permainan',
        onSecondary: _isStartingRound ? null : _endObserverGame,
        primaryLabel: 'Mulai Putaran',
        onPrimary:
            _isStartingRound || _isSessionClosed ? null : () => _startRound(),
      ),
    ];
  }

  List<Widget> _buildPlayerContent(Responsive r) {
    final view = _view;
    final rivals = view.rivals;

    return [
      for (var i = 0; i < rivals.length; i++) ...[
        if (i > 0) SizedBox(height: r.dp(8)),
        KeeperSummaryCard(keeper: rivals[i]),
      ],
      SizedBox(height: r.dp(14)),
      KeeperStatusCard(keeper: view.player),
      SizedBox(height: r.dp(14)),
      _buildPriceSection(r),
      SizedBox(height: r.dp(12)),
      _buildActions(r),
      const Spacer(),
      GameActionBar(
        buttons: [
          GameButton(
            onPressed: _isStartingRound || _isSessionClosed
                ? null
                : () => _startRound(),
            isLoading: _isStartingRound,
            child: const Text('Mulai Putaran'),
          ),
        ],
      ),
    ];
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
        GameNumberStepper(
          controller: _priceController,
          enabled: !_isSessionClosed,
          decreaseTooltip: 'Kurangi harga',
          increaseTooltip: 'Tambah harga',
          onDecrease: canDecrease
              ? () => _changePrice(-GameConfig.managementPriceStep)
              : null,
          onIncrease: _isSessionClosed
              ? null
              : () => _changePrice(GameConfig.managementPriceStep),
          onCommit: _commitPrice,
        ),
      ],
    );
  }

  Widget _buildActions(Responsive r) {
    return Row(
      children: [
        Expanded(
          child: GameActionButton(
            icon: upgradeActionIcon,
            label: 'Infrastruktur',
            color: AppColors.accentOrange,
            onPressed: _onUpgradePressed,
          ),
        ),
        SizedBox(width: r.dp(12)),
        Expanded(
          child: GameActionButton(
            icon: Icons.receipt_long,
            label: 'Jual Secret',
            color: AppColors.accentOrange,
            onPressed: _onIllegalSalePressed,
          ),
        ),
      ],
    );
  }
}