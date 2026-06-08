import 'package:flutter/material.dart';
import 'package:afsan_mobile/core/network/api_service.dart';
import 'package:afsan_mobile/core/constants/api_endpoints.dart';
import 'package:afsan_mobile/features/appointment/models/clinic_model.dart';
import 'package:afsan_mobile/features/appointment/models/doctor_model.dart';
import 'package:afsan_mobile/features/appointment/models/visit_history_model.dart';

class AppointmentProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();

  bool _isLoading = false;
  String? _errorMessage;

  List<ClinicModel> _clinics = [];
  List<DoctorModel> _doctors = [];
  List<VisitHistoryModel> _visitHistory = [];

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  List<ClinicModel> get clinics => _clinics;
  List<DoctorModel> get doctors => _doctors;
  List<VisitHistoryModel> get visitHistory => _visitHistory;

  Future<void> fetchClinics() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _apiService.get(ApiEndpoints.clinics);
      final data = response.data;
      if (response.statusCode == 200 && data['status'] == 'success') {
        _clinics = (data['data'] as List)
            .map((item) => ClinicModel.fromJson(item))
            .toList();
      } else {
        _errorMessage = data['message'] ?? 'Gagal mengambil data klinik.';
      }
    } catch (e) {
      _errorMessage = ApiService.errorMessage(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchDoctorsByClinic(String clinicId) async {
    _isLoading = true;
    _errorMessage = null;
    _doctors = [];
    notifyListeners();

    try {
      final response = await _apiService.get('${ApiEndpoints.clinics}/$clinicId/doctors');
      final data = response.data;
      if (response.statusCode == 200 && data['status'] == 'success') {
        _doctors = (data['data'] as List)
            .map((item) => DoctorModel.fromJson(item))
            .toList();
      } else {
        _errorMessage = data['message'] ?? 'Gagal mengambil data dokter.';
      }
    } catch (e) {
      _errorMessage = ApiService.errorMessage(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>> checkDoctorQuota(String doctorId, String date) async {
    try {
      final response = await _apiService.get(
        '${ApiEndpoints.doctorsBase}/$doctorId/quota',
        queryParameters: {'visit_date': date},
      );
      final data = response.data;
      if (response.statusCode == 200 && data['status'] == 'success') {
        return data['data'];
      }
      return {'is_full': true, 'error': data['message']};
    } catch (e) {
      return {'is_full': true, 'error': ApiService.errorMessage(e)};
    }
  }

  Future<bool> createAppointment(String doctorId, String date, String complaint) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _apiService.post(
        ApiEndpoints.visits,
        data: {
          'id_doctor': doctorId,
          'visit_date': date,
          'complaint': complaint,
        },
      );
      final data = response.data;
      if (response.statusCode == 201 && data['status'] == 'success') {
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _errorMessage = data['message'] ?? 'Gagal membuat janji temu.';
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _errorMessage = ApiService.errorMessage(e);
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> fetchVisitHistory() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _apiService.get(ApiEndpoints.visits);
      final data = response.data;
      if (response.statusCode == 200 && data['status'] == 'success') {
        _visitHistory = (data['data'] as List)
            .map((item) => VisitHistoryModel.fromJson(item))
            .toList();
      } else {
        _errorMessage = data['message'] ?? 'Gagal memuat riwayat kunjungan.';
      }
    } catch (e) {
      _errorMessage = ApiService.errorMessage(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> cancelVisit(String visitId) async {
    try {
      final response = await _apiService.post('${ApiEndpoints.visits}/$visitId/cancel');
      final data = response.data;
      if (response.statusCode == 200 && data['status'] == 'success') {
        // Update local status instead of refetching all
        final index = _visitHistory.indexWhere((v) => v.idVisit == visitId);
        if (index != -1) {
          final old = _visitHistory[index];
          _visitHistory[index] = VisitHistoryModel(
            idVisit: old.idVisit,
            visitDate: old.visitDate,
            queueNumber: old.queueNumber,
            formattedQueueNumber: old.formattedQueueNumber,
            status: 'Batal',
            complaint: old.complaint,
            doctorName: old.doctorName,
            clinicName: old.clinicName,
          );
          notifyListeners();
        }
        return true;
      } else {
        _errorMessage = data['message'] ?? 'Gagal membatalkan kunjungan.';
        return false;
      }
    } catch (e) {
      _errorMessage = ApiService.errorMessage(e);
      return false;
    }
  }
}
