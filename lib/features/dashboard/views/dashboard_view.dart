import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:afsan_mobile/core/theme/app_theme.dart';
import 'package:afsan_mobile/core/utils/date_formatter.dart';
import 'package:afsan_mobile/core/utils/notification_helper.dart';
import 'package:afsan_mobile/features/auth/controllers/auth_provider.dart';
import 'package:afsan_mobile/features/dashboard/controllers/queue_provider.dart';
import 'package:afsan_mobile/features/dashboard/controllers/prescription_provider.dart';
import 'package:afsan_mobile/features/history/medication_history_view.dart';
import 'package:afsan_mobile/features/profile/profile_view.dart';
import 'package:afsan_mobile/features/appointment/views/appointment_list_view.dart';
import 'package:afsan_mobile/features/dev/api_tester_view.dart';

class DashboardView extends StatefulWidget {
  const DashboardView({super.key});

  @override
  State<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<DashboardView> with SingleTickerProviderStateMixin {
  int _currentIndex = 0;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    // Pulse animation for active queue calling state
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 0.96, end: 1.04).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // Fetch initial data
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final queueProv = Provider.of<QueueProvider>(context, listen: false);
      final prescProv = Provider.of<PrescriptionProvider>(context, listen: false);
      
      queueProv.fetchActiveQueue();
      queueProv.startQueuePolling();
      
      prescProv.initLocalLogs();
      prescProv.fetchActivePrescriptions();

      // Listen to local notification clicks
      NotificationHelper.selectNotificationStream.stream.listen((String? payload) {
        if (mounted && payload == 'checklist') {
          setState(() {
            _currentIndex = 0; // Route to dashboard checklist
          });
        }
      });
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    // Stop polling when widget is disposed
    if (mounted) {
      Provider.of<QueueProvider>(context, listen: false).stopQueuePolling();
    }
    super.dispose();
  }

  Future<void> _handleRefresh() async {
    final queueProv = Provider.of<QueueProvider>(context, listen: false);
    final prescProv = Provider.of<PrescriptionProvider>(context, listen: false);
    
    await Future.wait([
      queueProv.fetchActiveQueue(),
      prescProv.fetchActivePrescriptions(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = [
      _buildDashboardHome(),
      const MedicationHistoryView(),
      const ProfileView(),
    ];

    return Scaffold(
      extendBody: true,
      body: pages[_currentIndex],
      bottomNavigationBar: Container(
        margin: const EdgeInsets.only(left: 20, right: 20, bottom: 24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primaryDarkGreen.withValues(alpha: 0.15),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: BottomNavigationBar(
            currentIndex: _currentIndex,
            onTap: (index) {
              setState(() {
                _currentIndex = index;
              });
            },
            selectedItemColor: AppTheme.primaryDarkGreen,
            unselectedItemColor: AppTheme.textMuted,
            selectedLabelStyle: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 12),
            unselectedLabelStyle: GoogleFonts.outfit(fontSize: 12),
            backgroundColor: Colors.white.withValues(alpha: 0.95),
            elevation: 0,
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.dashboard_rounded),
                activeIcon: Icon(Icons.dashboard_rounded, color: AppTheme.primaryDarkGreen),
                label: 'Beranda',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.history_edu_rounded),
                activeIcon: Icon(Icons.history_edu_rounded, color: AppTheme.primaryDarkGreen),
                label: 'Riwayat',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.person_outline_rounded),
                activeIcon: Icon(Icons.person_rounded, color: AppTheme.primaryDarkGreen),
                label: 'Profil',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDashboardHome() {
    final authProvider = Provider.of<AuthProvider>(context);
    final queueProvider = Provider.of<QueueProvider>(context);
    final prescriptionProvider = Provider.of<PrescriptionProvider>(context);
    final patientName = authProvider.patient?.name ?? authProvider.user?.name ?? 'Pasien';

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _handleRefresh,
        color: AppTheme.primaryDarkGreen,
        backgroundColor: Colors.white,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Profil & Tanggal
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Halo,',
                            style: GoogleFonts.outfit(
                              fontSize: 16,
                              color: AppTheme.textMuted,
                            ),
                          ),
                          Text(
                            patientName,
                            style: GoogleFonts.outfit(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textDark,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryGreen.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        DateFormatter.formatFullDate(DateTime.now()),
                        style: GoogleFonts.outfit(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.primaryDarkGreen,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // ==================== APPOINTMENT BOOKING ACTION ====================
                InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const AppointmentListView()),
                    );
                  },
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppTheme.primaryDarkGreen, AppTheme.primaryGreen],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.primaryGreen.withValues(alpha: 0.3),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.edit_calendar_rounded, color: Colors.white, size: 28),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Daftar Kunjungan Berobat',
                                style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Buat janji temu dengan dokter',
                                style: GoogleFonts.outfit(fontSize: 13, color: Colors.white70),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right_rounded, color: Colors.white),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // ==================== QUEUE STATUS SECTION ====================
                Text(
                  'Antrean Klinik Hari Ini',
                  style: GoogleFonts.outfit(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textDark,
                  ),
                ),
                const SizedBox(height: 12),
                _buildQueueCard(queueProvider),
                const SizedBox(height: 24),

                // ==================== COMPLIANCE SECTION ====================
                Text(
                  'Kepatuhan Minum Obat',
                  style: GoogleFonts.outfit(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textDark,
                  ),
                ),
                const SizedBox(height: 12),
                _buildComplianceCard(prescriptionProvider),
                const SizedBox(height: 24),

                // ==================== CHECKLIST SECTION ====================
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Jadwal Obat Hari Ini',
                      style: GoogleFonts.outfit(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textDark,
                      ),
                    ),
                    if (prescriptionProvider.isLoading)
                      const SizedBox(
                        height: 16,
                        width: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation(AppTheme.primaryGreen)),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                _buildMedicationChecklist(prescriptionProvider),
                const SizedBox(height: 24),
                
                // ==================== DEV: API TESTER ====================
                Center(
                  child: TextButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const ApiTesterView()),
                      );
                    },
                    icon: const Icon(Icons.bug_report_rounded, color: Colors.grey),
                    label: Text(
                      'Buka API Tester',
                      style: GoogleFonts.outfit(color: Colors.grey, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Widget to display active queue status details
  Widget _buildQueueCard(QueueProvider provider) {
    if (provider.isLoading) {
      return _buildQueueShimmer();
    }

    final queue = provider.activeQueue;

    if (queue == null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
          child: Column(
            children: [
              Icon(
                Icons.event_busy_rounded,
                size: 64,
                color: AppTheme.primaryGreen.withValues(alpha: 0.4),
              ),
              const SizedBox(height: 16),
              Text(
                'Tidak Ada Antrean Aktif',
                style: GoogleFonts.outfit(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Anda tidak terdaftar dalam antrean kunjungan hari ini.',
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  color: AppTheme.textMuted,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    // Determine if the status is active / currently called
    final isCallingNow = queue.sisaAntrean == 0 || queue.status.toLowerCase() == 'dipanggil';

    Widget cardContent = Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isCallingNow ? AppTheme.primaryDarkGreen : Colors.grey.shade200,
          width: isCallingNow ? 2 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: isCallingNow 
                ? AppTheme.primaryGreen.withValues(alpha: 0.12)
                : Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Doctor & Poli Header
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.primaryGreen.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.medical_services_outlined,
                  color: AppTheme.primaryDarkGreen,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      queue.doctorName,
                      style: GoogleFonts.outfit(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textDark,
                      ),
                    ),
                    Text(
                      '${queue.clinicName} • Ruang ${queue.room}',
                      style: GoogleFonts.outfit(
                        fontSize: 13,
                        color: AppTheme.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isCallingNow ? AppTheme.errorRed.withValues(alpha: 0.1) : Colors.amber.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  isCallingNow ? 'Sedang Dipanggil' : queue.status,
                  style: GoogleFonts.outfit(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: isCallingNow ? AppTheme.errorRed : AppTheme.warningOrange,
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 30, thickness: 1),

          // Numbers Summary
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              // Patient's Ticket
              Column(
                children: [
                  Text(
                    'Nomor Anda',
                    style: GoogleFonts.outfit(
                      fontSize: 12,
                      color: AppTheme.textMuted,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    queue.formattedQueueNumber,
                    style: GoogleFonts.outfit(
                      fontSize: 36,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.primaryDarkGreen,
                    ),
                  ),
                ],
              ),
              // Current Called Ticket
              Column(
                children: [
                  Text(
                    'Antrean Berjalan',
                    style: GoogleFonts.outfit(
                      fontSize: 12,
                      color: AppTheme.textMuted,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    queue.currentCallingNumber.toString(),
                    style: GoogleFonts.outfit(
                      fontSize: 36,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textDark,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Waiting status details
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
            decoration: BoxDecoration(
              color: isCallingNow ? AppTheme.errorRed.withValues(alpha: 0.05) : AppTheme.backgroundLight,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              isCallingNow 
                  ? 'Nomor Anda dipanggil! Harap segera menuju ke ruangan dokter.'
                  : 'Sisa antrean di depan Anda: ${queue.sisaAntrean} orang.',
              style: GoogleFonts.outfit(
                fontSize: 13,
                fontWeight: isCallingNow ? FontWeight.bold : FontWeight.normal,
                color: isCallingNow ? AppTheme.errorRed : AppTheme.textDark,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );

    // Apply scaling heartbeat animation if active call is on
    if (isCallingNow) {
      return ScaleTransition(
        scale: _pulseAnimation,
        child: cardContent,
      );
    }
    return cardContent;
  }

  // Widget to display compliance progress stats
  Widget _buildComplianceCard(PrescriptionProvider provider) {
    final rate = provider.complianceRate;
    final ratePercentage = (rate * 100).toInt();

    // Compliance color rating
    Color progressColor = AppTheme.errorRed;
    String ratingText = 'Perlu ditingkatkan!';
    if (rate >= 0.8) {
      progressColor = AppTheme.primaryGreen;
      ratingText = 'Sangat Bagus! Kepatuhan Anda luar biasa.';
    } else if (rate >= 0.5) {
      progressColor = AppTheme.warningOrange;
      ratingText = 'Cukup Bagus. Pertahankan dan minum teratur.';
    }

    return Card(
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Row(
          children: [
            // Circular progress indicator (Compliance Chart)
            Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  height: 80,
                  width: 80,
                  child: CircularProgressIndicator(
                    value: rate,
                    strokeWidth: 10,
                    backgroundColor: Colors.grey.shade100,
                    valueColor: AlwaysStoppedAnimation<Color>(progressColor),
                  ),
                ),
                Text(
                  '$ratePercentage%',
                  style: GoogleFonts.outfit(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textDark,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 20),
            // Text Summary
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Kepatuhan Hari Ini',
                    style: GoogleFonts.outfit(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    ratingText,
                    style: GoogleFonts.outfit(
                      fontSize: 13,
                      color: AppTheme.textMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${provider.takenDosesToday.length} dari ${_getPlannedDosesCount(provider)} jadwal obat sudah dicatat.',
                    style: GoogleFonts.outfit(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.primaryDarkGreen,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  int _getPlannedDosesCount(PrescriptionProvider provider) {
    int total = 0;
    for (var pres in provider.prescriptions) {
      total += pres.reminderTimes.length;
    }
    return total;
  }

  // Widget to display medication schedules
  Widget _buildMedicationChecklist(PrescriptionProvider provider) {
    if (provider.isLoading && provider.prescriptions.isEmpty) {
      return _buildChecklistShimmer();
    }

    final prescriptions = provider.prescriptions;

    if (prescriptions.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Center(
            child: Column(
              children: [
                Icon(Icons.done_all_rounded, size: 48, color: AppTheme.primaryGreen.withValues(alpha: 0.5)),
                const SizedBox(height: 12),
                Text(
                  'Tidak Ada Jadwal Obat',
                  style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.textDark),
                ),
                const SizedBox(height: 6),
                Text(
                  'Belum ada resep obat aktif yang terdaftar hari ini.',
                  style: GoogleFonts.outfit(fontSize: 13, color: AppTheme.textMuted),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      children: prescriptions.map((prescription) {
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        prescription.medicineName,
                        style: GoogleFonts.outfit(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textDark,
                        ),
                      ),
                    ),
                    Text(
                      'Qty: ${prescription.quantity}',
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        color: AppTheme.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  prescription.notes,
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    color: AppTheme.accentTeal,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (prescription.doctorName != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Resep: ${prescription.doctorName}',
                    style: GoogleFonts.outfit(
                      fontSize: 11,
                      color: AppTheme.textMuted,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
                const SizedBox(height: 14),

                // Intake checklist buttons per hour slot
                Row(
                  children: prescription.reminderTimes.map((time) {
                    final isTaken = provider.isDoseTaken(prescription.idPrescription, time);
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(right: 8.0),
                        child: InkWell(
                          onTap: () {
                            provider.toggleDose(prescription.idPrescription, time);
                          },
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: isTaken 
                                  ? AppTheme.primaryDarkGreen 
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: isTaken ? AppTheme.primaryDarkGreen : Colors.grey.shade300,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  isTaken ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
                                  size: 16,
                                  color: isTaken ? Colors.white : AppTheme.textMuted,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  time,
                                  style: GoogleFonts.outfit(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: isTaken ? Colors.white : AppTheme.textDark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  // Shimmer Loading Placeholders (clean native placeholders simulating skeleton loads)
  Widget _buildQueueShimmer() {
    return Container(
      height: 160,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(width: 40, height: 40, decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(8))),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(width: 140, height: 16, color: Colors.grey.shade100),
                    const SizedBox(height: 6),
                    Container(width: 80, height: 12, color: Colors.grey.shade100),
                  ],
                ),
              ),
            ],
          ),
          const Spacer(),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Container(width: 60, height: 40, color: Colors.grey.shade100),
              Container(width: 60, height: 40, color: Colors.grey.shade100),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildChecklistShimmer() {
    return Column(
      children: List.generate(2, (index) {
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade100),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(width: 160, height: 16, color: Colors.grey.shade100),
                  Container(width: 40, height: 12, color: Colors.grey.shade100),
                ],
              ),
              const SizedBox(height: 8),
              Container(width: 100, height: 12, color: Colors.grey.shade100),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: Container(height: 36, color: Colors.grey.shade100)),
                  const SizedBox(width: 10),
                  Expanded(child: Container(height: 36, color: Colors.grey.shade100)),
                ],
              ),
            ],
          ),
        );
      }),
    );
  }
}
