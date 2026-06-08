class DoctorModel {
  final String idDoctor;
  final String name;
  final String specialty;
  final int dailyPatientQuota;

  DoctorModel({
    required this.idDoctor,
    required this.name,
    required this.specialty,
    required this.dailyPatientQuota,
  });

  factory DoctorModel.fromJson(Map<String, dynamic> json) {
    return DoctorModel(
      idDoctor: json['id_doctor'],
      name: json['name'] ?? '',
      specialty: json['specialty'] ?? '',
      dailyPatientQuota: json['daily_patient_quota'] ?? 0,
    );
  }
}
