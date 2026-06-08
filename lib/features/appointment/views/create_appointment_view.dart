import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:afsan_mobile/core/theme/app_theme.dart';
import 'package:afsan_mobile/features/appointment/controllers/appointment_provider.dart';
import 'package:afsan_mobile/features/appointment/models/clinic_model.dart';
import 'package:afsan_mobile/features/appointment/models/doctor_model.dart';

class CreateAppointmentView extends StatefulWidget {
  const CreateAppointmentView({super.key});

  @override
  State<CreateAppointmentView> createState() => _CreateAppointmentViewState();
}

class _CreateAppointmentViewState extends State<CreateAppointmentView> {
  int _currentStep = 0;
  
  ClinicModel? _selectedClinic;
  DoctorModel? _selectedDoctor;
  DateTime? _selectedDate;
  final TextEditingController _complaintController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<AppointmentProvider>(context, listen: false).fetchClinics();
    });
  }

  @override
  void dispose() {
    _complaintController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<AppointmentProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: Text('Buat Janji Temu', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 20)),
        backgroundColor: Colors.white,
        centerTitle: false,
        elevation: 0,
      ),
      body: provider.isLoading && _currentStep == 0
          ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryGreen))
          : Stepper(
              type: StepperType.vertical,
              currentStep: _currentStep,
              onStepContinue: () async {
                if (_currentStep == 0) {
                  if (_selectedClinic != null) {
                    await provider.fetchDoctorsByClinic(_selectedClinic!.idClinic);
                    setState(() => _currentStep += 1);
                  } else {
                    _showError('Pilih poli terlebih dahulu');
                  }
                } else if (_currentStep == 1) {
                  if (_selectedDoctor != null) {
                    setState(() => _currentStep += 1);
                  } else {
                    _showError('Pilih dokter terlebih dahulu');
                  }
                } else if (_currentStep == 2) {
                  if (_selectedDate != null) {
                    // Check quota
                    final result = await provider.checkDoctorQuota(
                      _selectedDoctor!.idDoctor, 
                      "${_selectedDate!.year}-${_selectedDate!.month.toString().padLeft(2,'0')}-${_selectedDate!.day.toString().padLeft(2,'0')}"
                    );
                    if (result['is_full'] == true) {
                      _showError(result['error'] ?? 'Kuota penuh');
                    } else {
                      setState(() => _currentStep += 1);
                    }
                  } else {
                    _showError('Pilih tanggal kunjungan');
                  }
                } else if (_currentStep == 3) {
                  if (_complaintController.text.trim().isNotEmpty) {
                    _submitAppointment(provider);
                  } else {
                    _showError('Isi keluhan Anda');
                  }
                }
              },
              onStepCancel: () {
                if (_currentStep > 0) {
                  setState(() => _currentStep -= 1);
                } else {
                  Navigator.pop(context);
                }
              },
              controlsBuilder: (context, details) {
                return Padding(
                  padding: const EdgeInsets.only(top: 20.0),
                  child: Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: details.onStepContinue,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryDarkGreen,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          child: Text(_currentStep == 3 ? 'Kirim Pendaftaran' : 'Selanjutnya', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16)),
                        ),
                      ),
                      if (_currentStep > 0) ...[
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: details.onStepCancel,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppTheme.textMuted,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            child: Text('Kembali', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16)),
                          ),
                        ),
                      ]
                    ],
                  ),
                );
              },
              steps: [
                Step(
                  title: Text('Pilih Poli', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
                  content: _buildClinicSelection(provider),
                  isActive: _currentStep >= 0,
                  state: _currentStep > 0 ? StepState.complete : StepState.indexed,
                ),
                Step(
                  title: Text('Pilih Dokter', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
                  content: _buildDoctorSelection(provider),
                  isActive: _currentStep >= 1,
                  state: _currentStep > 1 ? StepState.complete : StepState.indexed,
                ),
                Step(
                  title: Text('Tanggal Kunjungan', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
                  content: _buildDateSelection(),
                  isActive: _currentStep >= 2,
                  state: _currentStep > 2 ? StepState.complete : StepState.indexed,
                ),
                Step(
                  title: Text('Keluhan Pasien', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
                  content: _buildComplaintInput(),
                  isActive: _currentStep >= 3,
                ),
              ],
            ),
    );
  }

  Widget _buildClinicSelection(AppointmentProvider provider) {
    if (provider.errorMessage != null) {
      return Padding(
        padding: const EdgeInsets.all(8.0),
        child: Text('Error: ${provider.errorMessage}', style: const TextStyle(color: Colors.red)),
      );
    }
    if (provider.clinics.isEmpty) {
      return const Text('Tidak ada poli tersedia.');
    }
    return Column(
      children: provider.clinics.map((clinic) {
        return RadioListTile<ClinicModel>(
          title: Text(clinic.name, style: GoogleFonts.outfit(fontWeight: FontWeight.w600)),
          subtitle: Text('Jadwal: ${clinic.practiceDays ?? '-'}', style: GoogleFonts.outfit(fontSize: 12)),
          value: clinic,
          groupValue: _selectedClinic,
          activeColor: AppTheme.primaryDarkGreen,
          onChanged: (val) {
            setState(() {
              _selectedClinic = val;
              _selectedDoctor = null; // reset doctor
            });
          },
        );
      }).toList(),
    );
  }

  Widget _buildDoctorSelection(AppointmentProvider provider) {
    if (provider.isLoading) {
      return const CircularProgressIndicator();
    }
    if (provider.doctors.isEmpty) {
      return const Text('Tidak ada dokter di poli ini.');
    }
    return Column(
      children: provider.doctors.map((doc) {
        return RadioListTile<DoctorModel>(
          title: Text(doc.name, style: GoogleFonts.outfit(fontWeight: FontWeight.w600)),
          subtitle: Text(doc.specialty, style: GoogleFonts.outfit(fontSize: 12)),
          value: doc,
          groupValue: _selectedDoctor,
          activeColor: AppTheme.primaryDarkGreen,
          onChanged: (val) {
            setState(() {
              _selectedDoctor = val;
            });
          },
        );
      }).toList(),
    );
  }

  Widget _buildDateSelection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_selectedClinic?.practiceDays != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12.0),
            child: Text(
              'Jadwal Praktik Poli: ${_selectedClinic!.practiceDays}',
              style: GoogleFonts.outfit(color: AppTheme.warningOrange, fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
        InkWell(
          onTap: () async {
            final date = await showDatePicker(
              context: context,
              initialDate: DateTime.now(),
              firstDate: DateTime.now(),
              lastDate: DateTime.now().add(const Duration(days: 30)),
              builder: (context, child) {
                return Theme(
                  data: Theme.of(context).copyWith(
                    colorScheme: const ColorScheme.light(
                      primary: AppTheme.primaryDarkGreen,
                    ),
                  ),
                  child: child!,
                );
              },
            );
            if (date != null) {
              setState(() {
                _selectedDate = date;
              });
            }
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade300),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _selectedDate != null 
                      ? "${_selectedDate!.day}-${_selectedDate!.month}-${_selectedDate!.year}"
                      : 'Pilih Tanggal',
                  style: GoogleFonts.outfit(fontSize: 16),
                ),
                const Icon(Icons.calendar_today_rounded, color: AppTheme.primaryDarkGreen),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildComplaintInput() {
    return TextField(
      controller: _complaintController,
      maxLines: 3,
      decoration: InputDecoration(
        hintText: 'Tuliskan keluhan atau gejala yang Anda rasakan...',
        hintStyle: GoogleFonts.outfit(color: AppTheme.textMuted),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppTheme.primaryDarkGreen, width: 2),
        ),
      ),
    );
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: AppTheme.errorRed,
    ));
  }

  Future<void> _submitAppointment(AppointmentProvider provider) async {
    final dateStr = "${_selectedDate!.year}-${_selectedDate!.month.toString().padLeft(2,'0')}-${_selectedDate!.day.toString().padLeft(2,'0')}";
    final success = await provider.createAppointment(
      _selectedDoctor!.idDoctor,
      dateStr,
      _complaintController.text.trim(),
    );

    if (success) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Kunjungan berhasil didaftarkan!'),
          backgroundColor: AppTheme.primaryDarkGreen,
        ));
        Navigator.pop(context, true); // Return true to refresh list
      }
    } else {
      if (mounted) {
        _showError(provider.errorMessage ?? 'Gagal');
      }
    }
  }
}
