import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/keeper_account.dart';
import '../repositories/keeper_auth_repository.dart';
import '../services/keeper_auth_store.dart';
import '../utils/app_colors.dart';
import '../utils/responsive.dart';
import 'game_button.dart';
import 'game_dialog.dart';
import 'game_text_field.dart';

// Dialog pendaftaran dan pemulihan akun Keeper
// Controller input dimiliki State dialog sehingga baru dibuang setelah
// animasi penutupan dialog selesai

// Meminta Nama Keeper untuk Email yang belum terdaftar
// Mengembalikan nama yang sudah valid dan dikonfirmasi, atau null bila dibatalkan
// Akun baru baru dibuat oleh pemanggil setelah nama dikonfirmasi
Future<String?> showKeeperNameDialog(
  BuildContext context, {
  required String email,
}) {
  return showGameModal<String>(
    context,
    barrierDismissible: false,
    builder: (_) => _KeeperNameDialog(email: email),
  );
}

// Meminta Email akun lalu mengirim email pemulihan kata sandi
// Mengembalikan Email tujuan bila pengiriman berhasil, atau null bila dibatalkan
Future<String?> showPasswordResetDialog(
  BuildContext context, {
  String initialEmail = '',
}) {
  return showGameModal<String>(
    context,
    barrierDismissible: false,
    builder: (_) => _PasswordResetDialog(initialEmail: initialEmail),
  );
}

TextStyle _messageStyle(Responsive r) => TextStyle(
      color: AppColors.textSecondary,
      fontSize: r.sp(14),
      height: 1.4,
    );

class _KeeperNameDialog extends StatefulWidget {
  const _KeeperNameDialog({required this.email});

  final String email;

  @override
  State<_KeeperNameDialog> createState() => _KeeperNameDialogState();
}

class _KeeperNameDialogState extends State<_KeeperNameDialog> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    if (_error != null && KeeperCredentialRules.nameError(value) == null) {
      setState(() => _error = null);
    }
  }

  void _confirm() {
    final error = KeeperCredentialRules.nameError(_controller.text);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    FocusScope.of(context).unfocus();
    Navigator.of(context).pop(_controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);

    return GameDialogCard(
      title: 'Pendaftaran Akun',
      children: [
        SizedBox(height: r.dp(8)),
        Text(
          'Akun ini belum terdaftar.\nMasukkan nama Keeper untuk '
          'membuat akun.',
          textAlign: TextAlign.center,
          style: _messageStyle(r),
        ),
        SizedBox(height: r.dp(16)),
        GameTextField(
          title: 'Nama Keeper',
          hint: 'Masukkan nama Keeper',
          icon: Icons.person_outline,
          controller: _controller,
          errorText: _error,
          maxLength: KeeperCredentialRules.maxLength,
          showCounter: true,
          autofocus: true,
          onChanged: _onChanged,
          onSubmitted: (_) => _confirm(),
        ),
        SizedBox(height: r.dp(14)),
        Row(
          children: [
            Expanded(
              child: GameButton(
                tone: GameButtonTone.danger,
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Batal'),
              ),
            ),
            SizedBox(width: r.dp(12)),
            Expanded(
              child: GameButton(
                onPressed: _confirm,
                child: const Text('Daftar'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _PasswordResetDialog extends StatefulWidget {
  const _PasswordResetDialog({required this.initialEmail});

  final String initialEmail;

  @override
  State<_PasswordResetDialog> createState() => _PasswordResetDialogState();
}

class _PasswordResetDialogState extends State<_PasswordResetDialog> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initialEmail);
  bool _isBusy = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    if (_error != null && KeeperCredentialRules.emailError(value) == null) {
      setState(() => _error = null);
    }
  }

  Future<void> _submit() async {
    if (_isBusy) return;
    final email = _controller.text.trim();
    final inputError = KeeperCredentialRules.emailError(email);
    if (inputError != null) {
      setState(() => _error = inputError);
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _isBusy = true;
      _error = null;
    });

    String? error;
    try {
      await KeeperAuthStore.sendPasswordResetEmail(email);
    } on KeeperAccountNotFoundException {
      error = 'Email belum terdaftar.';
    } catch (e) {
      debugPrint('Pengiriman email pemulihan gagal: $e');
      error = 'Email pemulihan gagal dikirim. Coba lagi.';
    }
    if (!mounted) return;

    if (error == null) {
      Navigator.of(context).pop(email);
      return;
    }
    setState(() {
      _isBusy = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);

    return PopScope(
      canPop: !_isBusy,
      child: GameDialogCard(
        title: 'Pemulihan Akun',
        children: [
          SizedBox(height: r.dp(8)),
          Text(
            'Masukkan Email akun Anda. Email pemulihan kata sandi akan '
            'dikirim ke alamat tersebut.',
            textAlign: TextAlign.center,
            style: _messageStyle(r),
          ),
          SizedBox(height: r.dp(16)),
          GameTextField(
            title: 'Email',
            hint: 'Masukkan email',
            icon: Icons.mail_outline,
            controller: _controller,
            errorText: _error,
            maxLength: KeeperCredentialRules.maxEmailLength,
            enabled: !_isBusy,
            autofocus: true,
            keyboardType: TextInputType.emailAddress,
            inputFormatters: [FilteringTextInputFormatter.deny(RegExp(r'\s'))],
            onChanged: _onChanged,
            onSubmitted: (_) => _submit(),
          ),
          SizedBox(height: r.dp(14)),
          Row(
            children: [
              Expanded(
                child: GameButton(
                  tone: GameButtonTone.danger,
                  onPressed: _isBusy ? null : () => Navigator.of(context).pop(),
                  child: const Text('Batal'),
                ),
              ),
              SizedBox(width: r.dp(12)),
              Expanded(
                child: GameButton(
                  onPressed: _submit,
                  isLoading: _isBusy,
                  child: const Text('Kirim'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}