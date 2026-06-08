import 'dart:async';
import 'package:flutter/material.dart';
import 'package:afsan_mobile/core/network/api_service.dart';
import 'package:afsan_mobile/core/constants/api_endpoints.dart';
import 'package:afsan_mobile/core/utils/notification_helper.dart';

class ActiveQueueModel {
  final String idVisit;
  final String visitDate;
  final int queueNumber;
  final String formattedQueueNumber;
  final String status;
  final int currentCallingNumber;
  final int sisaAntrean;
  final String doctorName;
  final String? specialty;
  final String clinicName;
  final String room;

  ActiveQueueModel({
    required this.idVisit,
    required this.visitDate,
    required this.queueNumber,
    required this.formattedQueueNumber,
    required this.status,
    required this.currentCallingNumber,
    required this.sisaAntrean,
    required this.doctorName,
    this.specialty,
    required this.clinicName,
    required this.room,
  });

  factory ActiveQueueModel.fromJson(Map<String, dynamic> json) {
    return ActiveQueueModel(
      idVisit: (json['id_visit'] ?? '').toString(),
      visitDate: json['visit_date'] ?? DateTime.now().toIso8601String(),
      queueNumber: json['queue_number'] ?? 0,
      formattedQueueNumber: json['formatted_queue_number'] ?? '-',
      status: json['status'] ?? 'Menunggu',
      currentCallingNumber: json['current_calling_number'] ?? 0,
      sisaAntrean: json['sisa_antrean'] ?? 0,
      doctorName: json['doctor_name'] ?? 'Dokter',
      specialty: json['specialty'] ?? '',
      clinicName: json['clinic_name'] ?? 'Poliklinik',
      room: json['room'] ?? 'Ruang A-1',
    );
  }
}

class QueueProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  ActiveQueueModel? _activeQueue;
  bool _isLoading = false;
  String? _errorMessage;
  Timer? _pollingTimer;

  ActiveQueueModel? get activeQueue => _activeQueue;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get hasActiveQueue => _activeQueue != null;

  // Fetch queue from API
  Future<void> fetchActiveQueue({bool isSilent = false}) async {
    if (!isSilent) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      final response = await _apiService.get(ApiEndpoints.activeQueue);
      final json = response.data;

      if (response.statusCode == 200 && json is Map<String, dynamic>) {
        final data = json['data'];
        final oldQueue = _activeQueue;

        if (data != null && data is Map<String, dynamic>) {
          _activeQueue = ActiveQueueModel.fromJson(data);
          
          // Trigger local notification alert if the queue status changed to called
          if (oldQueue != null && 
              _activeQueue!.currentCallingNumber != oldQueue.currentCallingNumber) {
            _checkAndNotifyQueueChange(_activeQueue!);
          }
        } else {
          _activeQueue = null;
        }
      } else {
        final message = json is Map ? json['message'] : null;
        _errorMessage = message ?? 'Gagal memuat status antrean';
      }
    } catch (e) {
      if (!isSilent) {
        _errorMessage = ApiService.errorMessage(e);
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Automatic real-time polling (every 20 seconds)
  void startQueuePolling() {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 20), (timer) {
      fetchActiveQueue(isSilent: true);
    });
  }

  void stopQueuePolling() {
    _pollingTimer?.cancel();
    _pollingTimer = null;
  }

  // Visual & sound cue when patient is called
  void _checkAndNotifyQueueChange(ActiveQueueModel queue) {
    if (queue.currentCallingNumber == queue.queueNumber) {
      NotificationHelper.showInstantNotification(
        id: 999,
        title: 'Antrean Anda Dipanggil!',
        body: 'Silakan menuju ke ${queue.clinicName} (${queue.room}). Dokter ${queue.doctorName} siap melayani Anda.',
      );
    } else if (queue.sisaAntrean == 1) {
      NotificationHelper.showInstantNotification(
        id: 998,
        title: 'Persiapan Antrean',
        body: 'Sisa antrean di depan Anda adalah 1 orang lagi. Silakan bersiap di dekat ${queue.clinicName}.',
      );
    }
  }

  @override
  void dispose() {
    stopQueuePolling();
    super.dispose();
  }
}
