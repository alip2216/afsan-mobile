class VisitHistoryModel {
  final String idVisit;
  final String visitDate;
  final int queueNumber;
  final String formattedQueueNumber;
  final String status;
  final String? complaint;
  final String doctorName;
  final String clinicName;

  VisitHistoryModel({
    required this.idVisit,
    required this.visitDate,
    required this.queueNumber,
    required this.formattedQueueNumber,
    required this.status,
    this.complaint,
    required this.doctorName,
    required this.clinicName,
  });

  factory VisitHistoryModel.fromJson(Map<String, dynamic> json) {
    return VisitHistoryModel(
      idVisit: json['id_visit'],
      visitDate: json['visit_date'] ?? '',
      queueNumber: json['queue_number'] ?? 0,
      formattedQueueNumber: json['formatted_queue_number'] ?? '',
      status: json['status'] ?? '',
      complaint: json['complaint'],
      doctorName: json['doctor_name'] ?? '',
      clinicName: json['clinic_name'] ?? '',
    );
  }
}
