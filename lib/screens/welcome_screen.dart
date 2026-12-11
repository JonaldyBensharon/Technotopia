import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../utils/app_colors.dart';
import '../utils/responsive.dart';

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

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _onNameChanged(String value) {
    if (_errorMessage != null &&
        value.trim().characters.length >= _minNameLength) {
      setState(() => _errorMessage = null);
    } else {
      setState(() {});
    }
  }

  void _startGame() {
    final keeperName = _nameController.text.trim();

    if (keeperName.characters.length < _minNameLength) {
      setState(() => _errorMessage = 'Nama minimal $_minNameLength karakter.');
      return;
    }

    setState(() => _errorMessage = null);
    FocusScope.of(context).unfocus();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Nama Keeper "$keeperName" berhasil disimpan.'),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);
    final horizontalPadding = r.dp(24);
    final topPadding = r.dp(32);
    final bottomPadding = r.dp(28);

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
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
                          _buildNameField(r),
                          SizedBox(height: r.dp(12)),
                          _buildStartButton(r),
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

  Widget _buildStartButton(Responsive r) {
    return SizedBox(
      height: r.dp(54),
      child: FilledButton(
        onPressed: _startGame,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(r.dp(14)),
          ),
          textStyle: TextStyle(
            fontSize: r.sp(18),
            fontWeight: FontWeight.w700,
            letterSpacing: 0.3,
          ),
        ),
        child: const Text('Mulai'),
      ),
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