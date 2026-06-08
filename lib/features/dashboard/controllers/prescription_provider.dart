import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:afsan_mobile/core/network/api_service.dart';
import 'package:afsan_mobile/core/constants/api_endpoints.dart';
import 'package:afsan_mobile/core/utils/notification_helper.dart';
import 'package:intl/intl.dart';

class PrescriptionModel {
  final String idPrescription;
  final String idVisit;
  final String medicineName;
  final int quantity;
  final String notes;
  final String? doctorName;
  final DateTime? redeemedAt;
  final List<String> reminders;

  PrescriptionModel({
    required this.idPrescription,
    required this.idVisit,
    required this.medicineName,
    required this.quantity,
    required this.notes,
    this.doctorName,
    this.redeemedAt,
    this.reminders = const [],
  });

  factory PrescriptionModel.fromJson(Map<String, dynamic> json) {
    return PrescriptionModel(
      idPrescription: (json['id_prescription'] ?? json['id'] ?? '').toString(),
      idVisit: (json['id_visit'] ?? json['visit_id'] ?? '').toString(),
      medicineName: json['medicine_name'] ?? json['name'] ?? '',
      quantity: json['quantity'] ?? 10,
      notes: json['notes'] ?? '',
      doctorName: json['doctor_name'],
      redeemedAt: json['redeemed_at'] != null ? DateTime.tryParse(json['redeemed_at']) : null,
      reminders: List<String>.from(json['reminders'] ?? []),
    );
  }

  List<String> get reminderTimes {
    if (reminders.isNotEmpty) {
      return reminders;
    }
    final lowerDosage = notes.toLowerCase();
    int timesPerDay = 1;

    if (lowerDosage.contains('3x1') || lowerDosage.contains('3 x 1')) {
      timesPerDay = 3;
    } else if (lowerDosage.contains('2x1') || lowerDosage.contains('2 x 1')) {
      timesPerDay = 2;
    } else if (lowerDosage.contains('1x1') || lowerDosage.contains('1 x 1')) {
      timesPerDay = 1;
    }

    // Mencegah jadwal minum lebih banyak dari sisa/total obat yang dimiliki (Qty)
    if (quantity > 0 && timesPerDay > quantity) {
      timesPerDay = quantity;
    }

    if (timesPerDay == 3) {
      return ['07:00', '13:00', '19:00'];
    } else if (timesPerDay == 2) {
      return ['07:00', '19:00'];
    } else {
      return ['08:00'];
    }
  }
}

class PrescriptionProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();

  List<PrescriptionModel> _prescriptions = [];
  bool _isLoading = false;
  String? _errorMessage;

  // Track checked doses: Map of DateString -> List of "PrescriptionID_ReminderTime"
  Map<String, List<String>> _takenDoses = {};

  List<PrescriptionModel> get prescriptions => _prescriptions;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  String get _todayDateString => DateFormat('yyyy-MM-dd').format(DateTime.now());

  List<String> get takenDosesToday => _takenDoses[_todayDateString] ?? [];

  // Compliance calculations
  double get complianceRate {
    if (_prescriptions.isEmpty) return 0.0;
    
    int totalPlannedDoses = 0;
    for (var pres in _prescriptions) {
      totalPlannedDoses += pres.reminderTimes.length;
    }

    if (totalPlannedDoses == 0) return 0.0;
    
    final completed = takenDosesToday.length;
    return (completed / totalPlannedDoses).clamp(0.0, 1.0);
  }

  Future<void> initLocalLogs() async {
    try {
      final logsStr = await _secureStorage.read(key: 'taken_doses_logs');
      if (logsStr != null) {
        final Map<String, dynamic> decoded = jsonDecode(logsStr);
        _takenDoses = decoded.map((key, value) => MapEntry(key, List<String>.from(value)));
      }
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading intake logs: $e');
    }
  }

  // Fetch prescriptions and schedule alarms
  Future<void> fetchActivePrescriptions() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _apiService.get(ApiEndpoints.activePrescriptions);
      final dynamic responseData = response.data;

      if (response.statusCode == 200) {
        List<dynamic> listData = [];
        if (responseData is List) {
          listData = responseData;
        } else if (responseData is Map && responseData.containsKey('data')) {
          listData = responseData['data'] ?? [];
        } else if (responseData is Map && responseData['status'] == 'success') {
          listData = responseData['data'] ?? [];
        }
        _prescriptions = listData.map((item) => PrescriptionModel.fromJson(item)).toList();
        
        // Auto-schedule offline notifications
        await _scheduleAllAlarms();
      } else {
        _errorMessage = 'Gagal memuat resep obat';
      }
    } catch (e) {
      _errorMessage = ApiService.errorMessage(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Schedule local alarms based on prescriptions list
  Future<void> _scheduleAllAlarms() async {
    await NotificationHelper.cancelAllReminders();

    int notificationId = 100; // unique ID offset for scheduled notifications
    for (var prescription in _prescriptions) {
      final times = prescription.reminderTimes;
      for (var time in times) {
        final timeParts = time.split(':');
        if (timeParts.length >= 2) {
          final int hour = int.parse(timeParts[0]);
          final int minute = int.parse(timeParts[1]);

          await NotificationHelper.scheduleDailyMedicineReminder(
            id: notificationId++,
            title: 'Waktunya Minum Obat!',
            body: '${prescription.medicineName} (${prescription.notes})',
            hour: hour,
            minute: minute,
            payload: 'checklist', // Click routes directly to the checklist
          );
        }
      }
    }
    debugPrint('Scheduled ${notificationId - 100} medication reminders.');
  }

  // Toggle dose checklist item
  Future<void> toggleDose(String prescriptionId, String reminderTime) async {
    final String doseKey = '${prescriptionId}_$reminderTime';
    final today = _todayDateString;

    if (!_takenDoses.containsKey(today)) {
      _takenDoses[today] = [];
    }

    final isTaken = _takenDoses[today]!.contains(doseKey);
    
    if (!isTaken) {
      // User is checking it off (Minum Obat)
      _takenDoses[today]!.add(doseKey);
      notifyListeners(); // Immediate UI feedback

      // Persist logs in secure storage
      await _secureStorage.write(key: 'taken_doses_logs', value: jsonEncode(_takenDoses));

      // Call API to sync with server backend
      try {
        final formattedNow = DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.now());
        await _apiService.post(
          ApiEndpoints.logIntake,
          data: {
            'prescription_id': int.tryParse(prescriptionId) ?? prescriptionId,
            'taken_at': formattedNow,
          },
        );
      } catch (e) {
        debugPrint('Failed to sync intake with server: $e');
      }
    } else {
      // User is undoing the check
      _takenDoses[today]!.remove(doseKey);
      notifyListeners();

      await _secureStorage.write(key: 'taken_doses_logs', value: jsonEncode(_takenDoses));

      // Call API to sync with server (send cancel update status if needed)
      try {
        await _apiService.post(
          ApiEndpoints.logIntake,
          data: {
            'prescription_id': int.tryParse(prescriptionId) ?? prescriptionId,
            'status': 'Skipped'
          },
        );
      } catch (e) {
        debugPrint('Failed to sync intake cancel with server: $e');
      }
    }
  }

  bool isDoseTaken(String prescriptionId, String reminderTime) {
    final String doseKey = '${prescriptionId}_$reminderTime';
    return takenDosesToday.contains(doseKey);
  }
}
