class UserModel {
  final String idUser;
  final String name;
  final String email;

  UserModel({
    required this.idUser,
    required this.name,
    required this.email,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      idUser: (json['id_user'] ?? json['id'] ?? '').toString(),
      name: json['name'] ?? '',
      email: json['email'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id_user': idUser,
      'name': name,
      'email': email,
    };
  }
}

class PatientModel {
  final String idPatient;
  final String name;
  final String nik;
  final String phone;
  final String gender;
  final String address;

  PatientModel({
    required this.idPatient,
    required this.name,
    required this.nik,
    required this.phone,
    required this.gender,
    required this.address,
  });

  factory PatientModel.fromJson(Map<String, dynamic> json) {
    return PatientModel(
      idPatient: json['id_patient'] ?? json['id'] ?? '',
      name: json['name'] ?? '',
      nik: json['nik'] ?? json['NIK'] ?? '',
      phone: json['phone'] ?? '',
      gender: json['gender'] ?? '',
      address: json['address'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id_patient': idPatient,
      'name': name,
      'nik': nik,
      'phone': phone,
      'gender': gender,
      'address': address,
    };
  }
}
