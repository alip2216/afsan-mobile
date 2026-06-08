import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:afsan_mobile/core/theme/app_theme.dart';
import 'package:afsan_mobile/features/appointment/controllers/appointment_provider.dart';
import 'package:afsan_mobile/features/appointment/views/create_appointment_view.dart';
import 'package:afsan_mobile/features/appointment/models/visit_history_model.dart';

class AppointmentListView extends StatefulWidget {
  const AppointmentListView({super.key});

  @override
  State<AppointmentListView> createState() => _AppointmentListViewState();
}

class _AppointmentListViewState extends State<AppointmentListView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<AppointmentProvider>(context, listen: false).fetchVisitHistory();
    });
  }

  Future<void> _handleRefresh() async {
    await Provider.of<AppointmentProvider>(context, listen: false).fetchVisitHistory();
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<AppointmentProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Daftar Kunjungan',
          style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 20),
        ),
        backgroundColor: Colors.white,
        centerTitle: false,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_rounded, color: AppTheme.primaryDarkGreen),
            onPressed: () async {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CreateAppointmentView()),
              );
              if (result == true) {
                _handleRefresh();
              }
            },
          ),
        ],
      ),
      body: provider.isLoading && provider.visitHistory.isEmpty
          ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryGreen))
          : RefreshIndicator(
              onRefresh: _handleRefresh,
              color: AppTheme.primaryDarkGreen,
              child: provider.visitHistory.isEmpty
                  ? _buildEmptyState()
                  : ListView.builder(
                      padding: const EdgeInsets.all(20),
                      itemCount: provider.visitHistory.length,
                      itemBuilder: (context, index) {
                        return _buildVisitCard(provider.visitHistory[index], provider);
                      },
                    ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CreateAppointmentView()),
          );
          if (result == true) {
            _handleRefresh();
          }
        },
        backgroundColor: AppTheme.primaryDarkGreen,
        icon: const Icon(Icons.add_rounded),
        label: Text('Buat Janji', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildEmptyState() {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: Container(
        height: MediaQuery.of(context).size.height * 0.7,
        alignment: Alignment.center,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.event_note_rounded, size: 80, color: Colors.grey.shade300),
            const SizedBox(height: 16),
            Text(
              'Belum ada riwayat kunjungan.',
              style: GoogleFonts.outfit(fontSize: 16, color: AppTheme.textMuted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVisitCard(VisitHistoryModel visit, AppointmentProvider provider) {
    bool isMenunggu = visit.status == 'Menunggu';
    Color statusColor = isMenunggu ? AppTheme.warningOrange : (visit.status == 'Batal' ? AppTheme.errorRed : AppTheme.primaryDarkGreen);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    visit.status,
                    style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.bold, color: statusColor),
                  ),
                ),
                Text(
                  visit.visitDate,
                  style: GoogleFonts.outfit(fontSize: 13, color: AppTheme.textMuted, fontWeight: FontWeight.w600),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryGreen.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.medical_services_rounded, color: AppTheme.primaryDarkGreen),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(visit.doctorName, style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.textDark)),
                      const SizedBox(height: 4),
                      Text(visit.clinicName, style: GoogleFonts.outfit(fontSize: 14, color: AppTheme.textMuted)),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('Antrean', style: GoogleFonts.outfit(fontSize: 11, color: AppTheme.textMuted)),
                    Text(visit.formattedQueueNumber, style: GoogleFonts.outfit(fontSize: 24, fontWeight: FontWeight.w800, color: AppTheme.primaryDarkGreen)),
                  ],
                ),
              ],
            ),
            if (visit.complaint != null && visit.complaint!.isNotEmpty) ...[
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Divider(height: 1),
              ),
              Text('Keluhan:', style: GoogleFonts.outfit(fontSize: 12, color: AppTheme.textMuted)),
              const SizedBox(height: 4),
              Text(visit.complaint!, style: GoogleFonts.outfit(fontSize: 14, color: AppTheme.textDark)),
            ],
            if (isMenunggu) ...[
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => _confirmCancel(context, provider, visit.idVisit),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    foregroundColor: AppTheme.errorRed,
                    side: BorderSide(color: AppTheme.errorRed.withValues(alpha: 0.5), width: 1.5),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text('Batalkan Kunjungan', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 14)),
                ),
              ),
            ]
          ],
        ),
      ),
    );
  }

  Future<void> _confirmCancel(BuildContext context, AppointmentProvider provider, String idVisit) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Batal Kunjungan', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
        content: Text('Anda yakin ingin membatalkan jadwal kunjungan ini?', style: GoogleFonts.outfit()),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Tidak', style: GoogleFonts.outfit(color: AppTheme.textMuted))),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text('Ya, Batalkan', style: GoogleFonts.outfit(color: AppTheme.errorRed, fontWeight: FontWeight.bold))),
        ],
      ),
    );

    if (confirm == true) {
      bool success = await provider.cancelVisit(idVisit);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(success ? 'Kunjungan dibatalkan.' : (provider.errorMessage ?? 'Gagal membatalkan.')),
          backgroundColor: success ? AppTheme.primaryDarkGreen : AppTheme.errorRed,
        ));
      }
    }
  }
}
