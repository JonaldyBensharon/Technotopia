import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/app_settings.dart';
import '../services/game_progress_store.dart';
import '../services/game_state.dart';
import 'game_overview_screen.dart';
import 'history_screen.dart';
import 'settings_screen.dart';
import '../utils/app_colors.dart';
import '../utils/formatters.dart';
import '../utils/responsive.dart';
import '../widgets/game_button.dart';

// Layar awal menampilkan judul, panduan singkat, dan pengisian nama Keeper
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  static const int _minNameLength = 2;
  static const int _maxNameLength = 20;

  final TextEditingController _nameController = TextEditingController();
  String? _errorMessage;
  String? _lastKeeperName;
  bool _isOpening = false;
  bool _isResuming = false;

  @override
  void initState() {
    super.initState();
    _loadLastKeeperName();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  // Menampilkan tombol lanjut bila sesi terakhir masih tersimpan
  // null menghapus penanda lama saat progres sudah tidak ada
  Future<void> _loadLastKeeperName() async {
    String? name;
    try {
      name = await GameProgressStore.lastPlayableKeeper();
    } catch (error, stackTrace) {
      debugPrint('Gagal membaca sesi terakhir: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
    if (!mounted) return;
    final playable = name != null && name.isNotEmpty ? name : null;
    if (playable != _lastKeeperName) {
      setState(() => _lastKeeperName = playable);
    }
  }

  Future<void> _resumeLastSession() async {
    if (_isOpening || _isResuming) return;
    final keeperName = _lastKeeperName;
    if (keeperName == null) return;

    setState(() => _isResuming = true);
    FocusScope.of(context).unfocus();

    GameState? savedGame;
    try {
      savedGame = await GameProgressStore.load(keeperName);
    } catch (error, stackTrace) {
      debugPrint('Gagal memuat sesi terakhir: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
    if (!mounted) return;

    if (savedGame == null) {
      setState(() {
        _lastKeeperName = null;
        _isResuming = false;
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text('Sesi terakhir tidak ditemukan.'),
          ),
        );
      return;
    }

    setState(() => _isResuming = false);
    Navigator.of(context)
        .push(
          MaterialPageRoute<void>(
            builder: (context) => GameOverviewScreen(
              game: savedGame!,
              isResume: true,
            ),
          ),
        )
        // Perbarui penanda ketika pemain kembali ke layar sambutan
        .then((_) => _loadLastKeeperName());
  }

  void _onNameChanged(String value) {
    if (_errorMessage != null &&
        value.trim().characters.length >= _minNameLength) {
      setState(() => _errorMessage = null);
    } else {
      setState(() {});
    }
  }

  Future<void> _startGame() async {
    if (_isOpening || _isResuming) return;
    final keeperName = _nameController.text.trim();

    if (keeperName.characters.length < _minNameLength) {
      setState(() => _errorMessage = 'Nama minimal $_minNameLength karakter.');
      return;
    }

    setState(() {
      _errorMessage = null;
      _isOpening = true;
    });
    FocusScope.of(context).unfocus();

    // Progres hanya dicari berdasarkan nama yang dimasukkan sehingga
    // Keeper lain tidak dapat membuka permainan milik nama tersebut
    GameState? savedGame;
    try {
      savedGame = await GameProgressStore.load(keeperName);
    } catch (error, stackTrace) {
      // Kegagalan membaca progres tidak boleh menghalangi pengguna masuk
      debugPrint('Gagal membaca progres Keeper: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
    if (!mounted) return;

    final game = savedGame ?? GameState.initial(playerName: keeperName);
    setState(() => _isOpening = false);

    if (!GameProgressStore.isDeviceStorageAvailable) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text(
              'Penyimpanan perangkat tidak tersedia. Progres hanya tersimpan '
              'selama aplikasi terbuka.',
            ),
          ),
        );
    }

    Navigator.of(context)
        .push(
          MaterialPageRoute<void>(
            builder: (context) => GameOverviewScreen(
              game: game,
              isResume: savedGame != null,
            ),
          ),
        )
        // Perbarui penanda ketika pemain kembali ke layar sambutan
        .then((_) => _loadLastKeeperName());

    // Kolom nama dikosongkan setelah masuk
    setState(_nameController.clear);
  }

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);
    final horizontalPadding = r.dp(16);
    final topPadding = r.dp(32);
    final bottomPadding = r.dp(12);

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                final contentWidth = math.max(
                  0.0,
                  math.min(
                    constraints.maxWidth - (horizontalPadding * 2),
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
                              const _AppLogo(),
                              SizedBox(height: r.dp(15)),
                              Text(
                                'Permainan Simulasi\nPengelolaan Sumber Daya',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: r.sp(18),
                                  height: 1.2,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              SizedBox(height: r.dp(15)),
                              const _GuideCard(),
                              const Spacer(),
                              _buildHighScoreNotice(r),
                              if (_lastKeeperName != null) ...[
                                SizedBox(height: r.dp(12)),
                                _buildResumeNotice(r),
                              ],
                              SizedBox(height: r.dp(12)),
                              _buildNameField(r),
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
            Positioned(
              top: r.dp(4),
              right: r.dp(4),
              child: IconButton(
                onPressed: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (context) => const SettingsScreen(),
                    ),
                  );
                  // Perbarui skor tertinggi bila berubah di layar pengaturan
                  if (mounted) setState(() {});
                },
                icon: Icon(Icons.settings, size: r.dp(26)),
                color: AppColors.primary,
                tooltip: 'Pengaturan',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHighScoreNotice(Responsive r) {
    final highScore = AppSettings.instance.highScore;

    return Container(
      padding: EdgeInsets.fromLTRB(r.dp(16), r.dp(10), r.dp(16), r.dp(10)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border, width: 1.2),
        borderRadius: BorderRadius.circular(r.dp(12)),
      ),
      child: Row(
        children: [
          Icon(Icons.emoji_events, size: r.dp(20), color: AppColors.coin),
          SizedBox(width: r.dp(10)),
          Expanded(
            child: Text(
              'Skor Tertinggi: ${AppFormatters.number(highScore)}',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: r.sp(13),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNameField(Responsive r) {
    final radius = BorderRadius.circular(r.dp(12));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Nama Keeper',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: r.sp(16),
            fontWeight: FontWeight.w700,
          ),
        ),
        SizedBox(height: r.dp(8)),
        TextField(
          controller: _nameController,
          onChanged: _onNameChanged,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _startGame(),
          maxLength: _maxNameLength,
          maxLengthEnforcement: MaxLengthEnforcement.enforced,
          cursorColor: AppColors.primary,
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: r.sp(16),
            fontWeight: FontWeight.w500,
          ),
          decoration: InputDecoration(
            hintText: 'Masukkan nama Keeper',
            hintStyle: TextStyle(
              color: AppColors.textHint,
              fontSize: r.sp(15),
            ),
            prefixIcon: Icon(
              Icons.person_outline,
              size: r.dp(24),
              color: AppColors.textSecondary,
            ),
            filled: true,
            fillColor: AppColors.inputFill,
            contentPadding: EdgeInsets.symmetric(
              horizontal: r.dp(16),
              vertical: r.dp(16),
            ),
            counterText: '',
            border: OutlineInputBorder(
              borderRadius: radius,
              borderSide: const BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: radius,
              borderSide: const BorderSide(color: AppColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: radius,
              borderSide: const BorderSide(color: AppColors.primary, width: 2),
            ),
          ),
        ),
        SizedBox(height: r.dp(6)),
        SizedBox(
          height: r.dp(20),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  _errorMessage ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.error,
                    fontSize: r.sp(13),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                '${_nameController.text.characters.length}/$_maxNameLength',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: r.sp(13),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildResumeNotice(Responsive r) {
    final name = _lastKeeperName;
    if (name == null) return const SizedBox.shrink();

    return Container(
      padding: EdgeInsets.fromLTRB(r.dp(16), r.dp(12), r.dp(16), r.dp(12)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border, width: 1.2),
        borderRadius: BorderRadius.circular(r.dp(12)),
      ),
      child: Row(
        children: [
          Icon(Icons.history, size: r.dp(22), color: AppColors.primary),
          SizedBox(width: r.dp(10)),
          Expanded(
            child: Text(
              'Sesi "$name" masih tersimpan dan dapat dilanjutkan.',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: r.sp(13),
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openHistory() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const HistoryScreen()),
    );
  }

  Widget _buildStartAction() {
    final historyButton = GameButton(
      tone: GameButtonTone.accent,
      onPressed: _isOpening ? null : _openHistory,
      child: const Text('Riwayat'),
    );
    final startButton = GameButton(
      onPressed: _startGame,
      isLoading: _isOpening,
      child: const Text('Masuk'),
    );

    // Tanpa sesi tersimpan: cukup Riwayat dan Masuk
    if (_lastKeeperName == null) {
      return GameActionBar(buttons: [historyButton, startButton]);
    }

    // Dengan sesi tersimpan: tambah aksi Lanjutkan
    return GameActionBar(
      buttons: [
        historyButton,
        GameButton(
          tone: GameButtonTone.accent,
          onPressed: _isOpening || _isResuming ? null : _resumeLastSession,
          child: const Text('Lanjutkan'),
        ),
        startButton,
      ],
    );
  }
}

class _AppLogo extends StatelessWidget {
  const _AppLogo();

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);

    return Center(
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: r.dp(32),
          vertical: r.dp(14),
        ),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(r.dp(20)),
        ),
        child: Text(
          'Technotopia',
          style: TextStyle(
            color: AppColors.onPrimary,
            fontSize: r.sp(30),
            fontWeight: FontWeight.w800,
            letterSpacing: 0.4,
          ),
        ),
      ),
    );
  }
}

class _GuideCard extends StatelessWidget {
  const _GuideCard();

  static const List<({String title, String description})> _items = [
    (
      title: 'Keeper',
      description:
          'Organisasi pengelola dan pelindung Secret. Anda akan berperan sebagai Keeper.',
    ),
    (
      title: 'Perusahaan',
      description:
          'Perusahaan teknologi yang menghasilkan Koin dan memiliki Secret yang perlu dilindungi.',
    ),
    (
      title: 'Secret',
      description: 'Informasi rahasia milik perusahaan.',
    ),
    (
      title: 'Koin',
      description:
          'Sumber daya untuk membayar layanan operasional, dan meningkatkan infrastruktur.',
    ),
    (
      title: 'Reputasi',
      description: 'Nilai kepercayaan perusahaan terhadap Keeper.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);

    return Container(
      padding: EdgeInsets.fromLTRB(r.dp(20), r.dp(10), r.dp(20), r.dp(18)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border, width: 1.2),
        borderRadius: BorderRadius.circular(r.dp(16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Text(
              'Panduan',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: r.sp(18),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          SizedBox(height: r.dp(10)),
          const Divider(height: 1, thickness: 1, color: AppColors.border),
          SizedBox(height: r.dp(12)),
          for (var i = 0; i < _items.length; i++)
            _GuideItem(
              title: _items[i].title,
              description: _items[i].description,
              last: i == _items.length - 1,
            ),
        ],
      ),
    );
  }
}

class _GuideItem extends StatelessWidget {
  const _GuideItem({
    required this.title,
    required this.description,
    this.last = false,
  });

  final String title;
  final String description;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);

    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : r.dp(10)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: r.sp(15),
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: r.dp(2)),
          Text(
            description,
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: r.sp(13),
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}