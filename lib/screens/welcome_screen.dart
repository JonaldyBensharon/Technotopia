import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/keeper_account.dart';
import '../repositories/keeper_auth_repository.dart';
import '../routes/game_routes.dart';
import '../services/game_progress_store.dart';
import '../services/keeper_auth_store.dart';
import '../utils/app_colors.dart';
import '../utils/responsive.dart';
import '../widgets/account_dialogs.dart';
import '../widgets/game_button.dart';
import '../widgets/game_text_field.dart';

// Layar masuk dan daftar akun Keeper berbasis Email
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  String? _emailError;
  String? _passwordError;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _onEmailChanged(String value) {
    setState(() {
      if (KeeperCredentialRules.emailError(value) == null) _emailError = null;
      // "Kata sandi salah." tidak berlaku lagi untuk Email yang berbeda
      _passwordError = null;
    });
  }

  void _onPasswordChanged(String value) {
    if (_passwordError != null &&
        KeeperCredentialRules.passwordError(value) == null) {
      setState(() => _passwordError = null);
    }
  }

  bool _validateInputs() {
    setState(() {
      _emailError = KeeperCredentialRules.emailError(_emailController.text);
      _passwordError =
          KeeperCredentialRules.passwordError(_passwordController.text);
    });
    return _emailError == null && _passwordError == null;
  }

  Future<void> _submit() async {
    if (_isSubmitting || !_validateInputs()) return;
    FocusScope.of(context).unfocus();
    setState(() => _isSubmitting = true);

    final email = _emailController.text.trim();
    final password = _passwordController.text;

    try {
      final account = await _authenticate(email, password);
      if (account != null && mounted) await _openOverview(account);
    } on KeeperWrongPasswordException {
      if (mounted) setState(() => _passwordError = 'Kata sandi salah.');
    } on TimeoutException {
      if (mounted) {
        _showMessage('Koneksi lambat atau terputus. Periksa jaringan lalu coba lagi.');
      }
    } catch (error, stackTrace) {
      debugPrint('Autentikasi Keeper gagal: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (mounted) _showMessage('Akun gagal diproses. Coba lagi.');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  // Percobaan masuk
  // - Email belum terdaftar: dialog Nama Keeper, akun baru dibuat setelah dikonfirmasi
  // - Akun ada tetapi profil belum lengkap (pendaftaran sebelumnya terputus):
  //   dialog Nama Keeper yang sama untuk melengkapi profil
  // Mengembalikan null bila pengguna membatalkan
  Future<KeeperAccount?> _authenticate(String email, String password) async {
    try {
      return await KeeperAuthStore.signIn(email, password);
    } on KeeperAccountNotFoundException {
      if (!mounted) return null;
      final keeperName = await showKeeperNameDialog(context, email: email);
      if (keeperName == null || !mounted) return null;
      return KeeperAuthStore.register(
        email: email,
        password: password,
        keeperName: keeperName,
      );
    } on KeeperProfileMissingException {
      if (!mounted) return null;
      final keeperName = await showKeeperNameDialog(context, email: email);
      if (keeperName == null || !mounted) {
        // Tanpa profil, akun tidak boleh tetap berstatus masuk
        await KeeperAuthStore.signOut();
        return null;
      }
      return KeeperAuthStore.completeProfile(keeperName);
    }
  }

  // Kegagalan membaca progres diteruskan ke _submit agar permainan tersimpan
  // tidak tertimpa permainan baru
  Future<void> _openOverview(KeeperAccount account) async {
    final savedGame = await GameProgressStore.load(account);
    if (!mounted) return;

    if (!GameProgressStore.isDeviceStorageAvailable) {
      _showMessage(
        'Penyimpanan progres perangkat tidak tersedia. Progres hanya '
        'tersimpan selama aplikasi terbuka.',
      );
    }
    Navigator.of(context).pushReplacement(
      GameRoutes.overview(account, savedGame: savedGame),
    );
  }

  Future<void> _recoverAccount() async {
    FocusScope.of(context).unfocus();
    final sentTo = await showPasswordResetDialog(
      context,
      initialEmail: _emailController.text.trim(),
    );
    if (sentTo == null || !mounted) return;

    _showMessage('Email pemulihan telah dikirim ke $sentTo.');
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(behavior: SnackBarBehavior.floating, content: Text(message)),
      );
  }

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: r.maxContentWidth + r.dp(32)),
            // Tombol dan tautan menempel di bawah layar; konten dapat
            // di-scroll bila tidak muat, misalnya saat keyboard terbuka
            child: CustomScrollView(
              slivers: [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      r.dp(16), r.dp(32), r.dp(16), r.dp(20),
                    ),
                    child: _buildContent(r),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(Responsive r) {
    return Column(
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
        SizedBox(height: r.dp(15)),
        GameTextField(
          title: 'Email',
          hint: 'Masukkan email',
          icon: Icons.mail_outline,
          controller: _emailController,
          errorText: _emailError,
          maxLength: KeeperCredentialRules.maxEmailLength,
          enabled: !_isSubmitting,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          inputFormatters: [FilteringTextInputFormatter.deny(RegExp(r'\s'))],
          onChanged: _onEmailChanged,
        ),
        SizedBox(height: r.dp(12)),
        GameTextField(
          title: 'Kata Sandi',
          hint: 'Masukkan kata sandi',
          icon: Icons.lock_outline,
          controller: _passwordController,
          errorText: _passwordError,
          maxLength: KeeperCredentialRules.maxLength,
          showCounter: true,
          isPassword: true,
          enabled: !_isSubmitting,
          onChanged: _onPasswordChanged,
          onSubmitted: (_) => _submit(),
        ),
        SizedBox(height: r.dp(16)),
        const Spacer(),
        GameButton(
          onPressed: _submit,
          isLoading: _isSubmitting,
          child: const Text('Masuk/Daftar'),
        ),
        SizedBox(height: r.dp(6)),
        TextButton(
          onPressed: _isSubmitting ? null : _recoverAccount,
          child: const Text('Lupa kata sandi akun?'),
        ),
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
        padding: EdgeInsets.symmetric(horizontal: r.dp(32), vertical: r.dp(14)),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(r.dp(20)),
        ),
        child: Text('Technotopia', style: TextStyle(
          color: AppColors.onPrimary,
          fontSize: r.sp(30),
          fontWeight: FontWeight.w800,
          letterSpacing: 0.4,
        )),
      ),
    );
  }
}

class _GuideCard extends StatelessWidget {
  const _GuideCard();

  static const List<({String title, String description})> _items = [
    (
      title: 'Secret', 
      description: 'Informasi rahasia milik perusahaan.',
    ),
    (
      title: 'Koin',
      description: 'Sumber daya untuk membayar layanan operasional, dan meningkatkan infrastruktur.',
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
      padding: EdgeInsets.fromLTRB(r.dp(16), r.dp(10), r.dp(16), r.dp(16)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.outline, width: 1.2),
        borderRadius: BorderRadius.circular(r.dp(16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(child: Text('Glosarium', style: TextStyle(
            color: AppColors.textPrimary, fontSize: r.sp(18), fontWeight: FontWeight.w700,
          ))),
          SizedBox(height: r.dp(12)),
          for (var i = 0; i < _items.length; i++) ...[
            Text(_items[i].title, style: TextStyle(
              color: AppColors.textPrimary, fontSize: r.sp(15), fontWeight: FontWeight.w700,
            )),
            SizedBox(height: r.dp(2)),
            Text(_items[i].description, style: TextStyle(
              color: AppColors.textSecondary, fontSize: r.sp(13), height: 1.3,
            )),
            if (i != _items.length - 1) SizedBox(height: r.dp(10)),
          ],
        ],
      ),
    );
  }
}