class ApiEndpoints {
  // IP 127.0.0.1 is used when running on local machine (e.g. Chrome, Windows Desktop, iOS Simulator)
  static const String baseUrl = 'http://127.0.0.1:8001/api/v1'; // 10.0.2.2 if emulator
  
  // Auth
  static const String login = '/login';
  static const String register = '/register';
  static const String logout = '/logout';
  static const String updateProfile = '/profile/update';
  static const String updatePassword = '/password/update';
  
  // Device Token Update (FCM Push Notifications)
  static const String deviceToken = '/device-token';

  // Prescription / Medication Reminders
  static const String activePrescriptions = '/prescriptions/active';
  static const String logIntake = '/prescriptions/log-intake';

  // Patient Visit & Queue Status
  static const String activeQueue = '/visits/active-queue';

  // Appointments / Visits
  static const String clinics = '/clinics';
  static const String doctorsBase = '/doctors';
  static const String visits = '/visits';
}
