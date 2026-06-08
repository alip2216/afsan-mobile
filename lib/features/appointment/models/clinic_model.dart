class ClinicModel {
  final String idClinic;
  final String name;
  final String? practiceDays;
  final String? practiceHours;

  ClinicModel({
    required this.idClinic,
    required this.name,
    this.practiceDays,
    this.practiceHours,
  });

  factory ClinicModel.fromJson(Map<String, dynamic> json) {
    return ClinicModel(
      idClinic: json['id_clinic'],
      name: json['name'] ?? '',
      practiceDays: json['practice_days'],
      practiceHours: json['practice_hours'],
    );
  }
}
