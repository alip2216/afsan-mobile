import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:afsan_mobile/core/theme/app_theme.dart';
import 'package:afsan_mobile/core/widgets/modern_text_field.dart';
import 'package:afsan_mobile/core/widgets/modern_button.dart';
import 'package:afsan_mobile/features/auth/controllers/auth_provider.dart';

class EditProfileView extends StatefulWidget {
  const EditProfileView({super.key});

  @override
  State<EditProfileView> createState() => _EditProfileViewState();
}

class _EditProfileViewState extends State<EditProfileView> {
  final _formKey = GlobalKey<FormState>();
  
  late TextEditingController _nameController;
  late TextEditingController _nikController;
  late TextEditingController _phoneController;
  late TextEditingController _addressController;
  String _selectedGender = 'Laki-Laki';

  @override
  void initState() {
    super.initState();
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final patient = authProvider.patient;
    
    _nameController = TextEditingController(text: patient?.name ?? authProvider.user?.name ?? '');
    _nikController = TextEditingController(text: patient?.nik ?? '');
    _phoneController = TextEditingController(text: patient?.phone ?? '');
    _addressController = TextEditingController(text: patient?.address ?? '');
    _selectedGender = patient?.gender == 'Perempuan' || patient?.gender == 'P' ? 'Perempuan' : 'Laki-Laki';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _nikController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    
    final data = {
      'name': _nameController.text,
      'nik': _nikController.text,
      'phone': _phoneController.text,
      'gender': _selectedGender,
      'address': _addressController.text,
    };

    final success = await authProvider.updateProfile(data);

    if (mounted) {
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profil berhasil diperbarui'), backgroundColor: AppTheme.primaryDarkGreen),
        );
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(authProvider.errorMessage ?? 'Gagal memperbarui profil'), backgroundColor: AppTheme.errorRed),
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
        title: Text('Edit Profil', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: AppTheme.textDark)),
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
              Text(
                'Perbarui Data Diri',
                style: GoogleFonts.outfit(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.primaryDarkGreen,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Pastikan data yang Anda masukkan sesuai dengan identitas asli.',
                style: GoogleFonts.outfit(fontSize: 14, color: AppTheme.textMuted),
              ),
              const SizedBox(height: 32),

              ModernTextField(
                controller: _nameController,
                labelText: 'Nama Lengkap',
                hintText: 'Masukkan nama sesuai KTP',
                prefixIcon: Icons.person_outline_rounded,
                validator: (val) => val == null || val.isEmpty ? 'Nama harus diisi' : null,
              ),
              const SizedBox(height: 16),

              ModernTextField(
                controller: _nikController,
                labelText: 'Nomor Induk Kependudukan (NIK)',
                hintText: '16 digit NIK',
                prefixIcon: Icons.badge_outlined,
                keyboardType: TextInputType.number,
                validator: (val) {
                  if (val == null || val.isEmpty) return 'NIK harus diisi';
                  if (val.length < 16) return 'NIK minimal 16 digit';
                  return null;
                },
              ),
              const SizedBox(height: 16),

              ModernTextField(
                controller: _phoneController,
                labelText: 'Nomor WhatsApp / HP',
                hintText: 'Contoh: 08123456789',
                prefixIcon: Icons.phone_android_rounded,
                keyboardType: TextInputType.phone,
                validator: (val) => val == null || val.isEmpty ? 'Nomor HP harus diisi' : null,
              ),
              const SizedBox(height: 16),

              // Gender Selector
              Text(
                'Jenis Kelamin',
                style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.textDark),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _buildGenderCard('Laki-Laki', Icons.male_rounded),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildGenderCard('Perempuan', Icons.female_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              ModernTextField(
                controller: _addressController,
                labelText: 'Alamat Lengkap',
                hintText: 'Masukkan alamat rumah saat ini',
                prefixIcon: Icons.home_work_outlined,
                maxLines: 3,
              ),
              const SizedBox(height: 40),

              ModernButton(
                text: 'Simpan Perubahan',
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

  Widget _buildGenderCard(String gender, IconData icon) {
    bool isSelected = _selectedGender == gender;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedGender = gender;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primaryDarkGreen : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppTheme.primaryDarkGreen : Colors.grey.shade300,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppTheme.primaryDarkGreen.withValues(alpha: 0.2),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  )
                ]
              : [],
        ),
        child: Column(
          children: [
            Icon(icon, color: isSelected ? Colors.white : AppTheme.textMuted, size: 28),
            const SizedBox(height: 8),
            Text(
              gender,
              style: GoogleFonts.outfit(
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected ? Colors.white : AppTheme.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
