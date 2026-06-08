import 'package:flutter/material.dart';
import 'package:afsan_mobile/core/network/api_service.dart';
import 'package:afsan_mobile/core/constants/api_endpoints.dart';
import 'dart:convert';
import 'package:google_fonts/google_fonts.dart';
import 'package:afsan_mobile/core/theme/app_theme.dart';

class ApiTesterView extends StatefulWidget {
  const ApiTesterView({super.key});

  @override
  State<ApiTesterView> createState() => _ApiTesterViewState();
}

class _ApiTesterViewState extends State<ApiTesterView> {
  final ApiService _apiService = ApiService();
  String _result = "Pilih salah satu endpoint di atas untuk melakukan pengujian.\nPastikan server Laravel sudah berjalan (php artisan serve).";
  bool _isLoading = false;

  void _testEndpoint(String name, Future<dynamic> Function() apiCall) async {
    setState(() {
      _isLoading = true;
      _result = "Fetching data dari $name...";
    });

    try {
      final response = await apiCall();
      setState(() {
        _result = "=== BERHASIL: $name ===\n\nHTTP Status: ${response.statusCode}\n\nResponse Data:\n${const JsonEncoder.withIndent('  ').convert(response.data)}";
      });
    } catch (e) {
      setState(() {
        _result = "=== ERROR: $name ===\n\nException:\n${e.toString()}";
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('API Tester (Developer Mode)', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 18)),
        backgroundColor: Colors.white,
        elevation: 1,
        centerTitle: false,
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            width: double.infinity,
            color: Colors.grey.shade50,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                const SizedBox(width: double.infinity, child: Text('GET Requests:', style: TextStyle(fontWeight: FontWeight.bold))),
                _buildTestButton('GET /system/time', () => _apiService.get('/system/time')),
                _buildTestButton('GET /clinics', () => _apiService.get(ApiEndpoints.clinics)),
                _buildTestButton('GET /clinics/{id}/doctors', _testDoctorsApi),
                _buildTestButton('GET /doctors/{id}/quota', _testQuotaApi),
                _buildTestButton('GET /visits', () => _apiService.get(ApiEndpoints.visits)),
                _buildTestButton('GET /visits/active-queue', () => _apiService.get(ApiEndpoints.activeQueue)),
                _buildTestButton('GET /prescriptions/active', () => _apiService.get(ApiEndpoints.activePrescriptions)),
                
                const Padding(
                  padding: EdgeInsets.only(top: 8.0),
                  child: SizedBox(width: double.infinity, child: Text('POST Requests (Tes Payload):', style: TextStyle(fontWeight: FontWeight.bold))),
                ),
                _buildTestButton('POST /login', () => _apiService.post(ApiEndpoints.login, data: {'email': 'test@example.com', 'password': 'wrongpassword'})),
                _buildTestButton('POST /device-token', () => _apiService.post(ApiEndpoints.deviceToken, data: {'token': 'dummy_fcm_token_123'})),
                _buildTestButton('POST /visits (Booking)', () => _apiService.post(ApiEndpoints.visits, data: {'id_clinic': 'dummy', 'id_doctor': 'dummy', 'visit_date': '2026-10-10', 'complaint': 'Sakit perut'})),
                _buildTestButton('POST /visits/{id}/cancel', () => _apiService.post('${ApiEndpoints.visits}/dummy-id-123/cancel')),
                _buildTestButton('POST /prescriptions/log-intake', () => _apiService.post(ApiEndpoints.logIntake, data: {'id_prescription': 'dummy', 'status': 'diminum'})),
                _buildTestButton('POST /logout', () => _apiService.post(ApiEndpoints.logout)),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: Container(
              width: double.infinity,
              color: const Color(0xFF1E1E1E), // Dark background like terminal
              padding: const EdgeInsets.all(16),
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryGreen))
                  : SingleChildScrollView(
                      child: SelectableText(
                        _result,
                        style: const TextStyle(
                          color: Colors.greenAccent,
                          fontFamily: 'Consolas', // Monospace font
                          fontSize: 13,
                        ),
                      ),
                    ),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildTestButton(String label, Future<dynamic> Function() action) {
    return ElevatedButton(
      onPressed: () => _testEndpoint(label, action),
      style: ElevatedButton.styleFrom(
        backgroundColor: label.startsWith('POST') ? Colors.orange.shade700 : AppTheme.primaryDarkGreen,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      child: Text(label, style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 12)),
    );
  }

  // --- Helper Methods for Chained APIs ---

  Future<dynamic> _testDoctorsApi() async {
    // 1. Fetch clinics first to get an ID
    final clinicRes = await _apiService.get(ApiEndpoints.clinics);
    final clinics = clinicRes.data['data'] as List;
    if (clinics.isEmpty) throw Exception("Tidak bisa tes dokter, daftar poli kosong dari database.");
    
    final firstClinicId = clinics.first['id_clinic'];
    // 2. Fetch doctors for that clinic
    return await _apiService.get('${ApiEndpoints.clinics}/$firstClinicId/doctors');
  }

  Future<dynamic> _testQuotaApi() async {
    // 1. Fetch clinics first
    final clinicRes = await _apiService.get(ApiEndpoints.clinics);
    final clinics = clinicRes.data['data'] as List;
    if (clinics.isEmpty) throw Exception("Daftar poli kosong.");
    
    // 2. Fetch doctors
    final firstClinicId = clinics.first['id_clinic'];
    final docRes = await _apiService.get('${ApiEndpoints.clinics}/$firstClinicId/doctors');
    final doctors = docRes.data['data'] as List;
    if (doctors.isEmpty) throw Exception("Poli ini tidak memiliki dokter, tidak bisa tes kuota.");

    // 3. Fetch quota for today
    final firstDocId = doctors.first['id_doctor'];
    final today = DateTime.now().toIso8601String().split('T').first;
    return await _apiService.get('${ApiEndpoints.doctorsBase}/$firstDocId/quota', queryParameters: {'date': today});
  }
}
