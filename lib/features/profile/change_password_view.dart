import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:afsan_mobile/core/theme/app_theme.dart';
import 'package:afsan_mobile/core/widgets/modern_text_field.dart';
import 'package:afsan_mobile/core/widgets/modern_button.dart';
import 'package:afsan_mobile/features/auth/controllers/auth_provider.dart';

class ChangePasswordView extends StatefulWidget {
  const ChangePasswordView({super.key});

  @override
  State<ChangePasswordView> createState() => _ChangePasswordViewState();
}

class _ChangePasswordViewState extends State<ChangePasswordView> {
  final _formKey = GlobalKey<FormState>();
  
  final TextEditingController _oldPasswordController = TextEditingController();
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();

  @override
  void dispose() {
    _oldPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    
    final success = await authProvider.changePassword(
      _oldPasswordController.text,
      _newPasswordController.text,
      _confirmPasswordController.text,
    );

    if (mounted) {
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Kata sandi berhasil diperbarui'), backgroundColor: AppTheme.primaryDarkGreen),
        );
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(authProvider.errorMessage ?? 'Gagal memperbarui sandi'), backgroundColor: AppTheme.errorRed),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text('Ganti Sandi', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: AppTheme.textDark)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppTheme.textDark),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.warningOrange.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.shield_rounded,
                  size: 48,
                  color: AppTheme.warningOrange,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Ubah Kata Sandi',
                style: GoogleFonts.outfit(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.primaryDarkGreen,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Buat kata sandi baru yang kuat untuk menjaga keamanan akun Anda.',
                style: GoogleFonts.outfit(fontSize: 14, color: AppTheme.textMuted),
              ),
              const SizedBox(height: 32),

              ModernTextField(
                controller: _oldPasswordController,
                labelText: 'Kata Sandi Saat Ini',
                hintText: 'Masukkan sandi lama Anda',
                prefixIcon: Icons.lock_outline_rounded,
                isPassword: true,
                validator: (val) => val == null || val.isEmpty ? 'Kata sandi lama harus diisi' : null,
              ),
              const SizedBox(height: 16),

              ModernTextField(
                controller: _newPasswordController,
                labelText: 'Kata Sandi Baru',
                hintText: 'Minimal 8 karakter',
                prefixIcon: Icons.lock_reset_rounded,
                isPassword: true,
                validator: (val) {
                  if (val == null || val.isEmpty) return 'Kata sandi baru harus diisi';
                  if (val.length < 8) return 'Minimal 8 karakter';
                  return null;
                },
              ),
              const SizedBox(height: 16),

              ModernTextField(
                controller: _confirmPasswordController,
                labelText: 'Konfirmasi Sandi Baru',
                hintText: 'Ulangi sandi baru',
                prefixIcon: Icons.check_circle_outline_rounded,
                isPassword: true,
                validator: (val) {
                  if (val == null || val.isEmpty) return 'Konfirmasi sandi harus diisi';
                  if (val != _newPasswordController.text) return 'Sandi tidak cocok';
                  return null;
                },
              ),
              const SizedBox(height: 40),

              ModernButton(
                text: 'Simpan Sandi Baru',
                onPressed: _handleSave,
                isLoading: authProvider.isLoading,
                icon: Icons.save_rounded,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
