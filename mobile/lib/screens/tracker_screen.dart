import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/job.dart';
import 'job_detail_screen.dart';

class TrackerScreen extends StatefulWidget {
  const TrackerScreen({super.key});

  @override
  State<TrackerScreen> createState() => _TrackerScreenState();
}

class _TrackerScreenState extends State<TrackerScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<Job> _savedJobs = [];
  Map<String, String> _jobStatus = {}; 
  // Statuses: 'Saved', 'Applied', 'Interviewing', 'Offer'

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList('saved_jobs') ?? [];
    final statuses = prefs.getString('job_statuses');

    List<Job> jobs = [];
    for (var j in saved) {
      try {
        jobs.add(Job.fromJson(json.decode(j)));
      } catch (_) {}
    }

    Map<String, String> parsedStatuses = {};
    if (statuses != null) {
      try {
        parsedStatuses = Map<String, String>.from(json.decode(statuses));
      } catch (_) {}
    }

    setState(() {
      _savedJobs = jobs;
      _jobStatus = parsedStatuses;
    });
  }

  Future<void> _updateStatus(Job job, String newStatus) async {
    final prefs = await SharedPreferences.getInstance();
    final key = '${job.company}_${job.title}';
    
    setState(() {
      _jobStatus[key] = newStatus;
    });

    await prefs.setString('job_statuses', json.encode(_jobStatus));
  }

  List<Job> _getJobsForStatus(String status) {
    return _savedJobs.where((job) {
      final key = '${job.company}_${job.title}';
      final currentStatus = _jobStatus[key] ?? 'Saved';
      return currentStatus == status;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -0.6),
            radius: 1.0,
            colors: [
              const Color(0xFFC86AF7).withOpacity(0.08),
              const Color(0xFF0A0A0F),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildAppBar(),
              TabBar(
                controller: _tabController,
                isScrollable: true,
                indicatorColor: const Color(0xFFC86AF7),
                labelColor: const Color(0xFFC86AF7),
                unselectedLabelColor: const Color(0xFF6B6B8A),
                labelStyle: GoogleFonts.dmMono(fontSize: 12, fontWeight: FontWeight.w700),
                tabs: const [
                  Tab(text: 'SAVED'),
                  Tab(text: 'APPLIED'),
                  Tab(text: 'INTERVIEWING'),
                  Tab(text: 'OFFERS'),
                ],
              ),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildList('Saved'),
                    _buildList('Applied'),
                    _buildList('Interviewing'),
                    _buildList('Offer'),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Row(
        children: [
          const Icon(Icons.dashboard_rounded, size: 24, color: Color(0xFFC86AF7)),
          const SizedBox(width: 12),
          Text(
            'Application Tracker',
            style: GoogleFonts.syne(fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildList(String status) {
    final jobs = _getJobsForStatus(status);

    if (jobs.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: const Color(0xFF1A1A26),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF2A2A3E)),
              ),
              child: const Icon(Icons.inbox_rounded, size: 48, color: Color(0xFF6B6B8A)),
            ),
            const SizedBox(height: 24),
            Text(
              'No jobs in this stage',
              style: GoogleFonts.syne(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white),
            ),
            const SizedBox(height: 8),
            Text(
              'Move jobs here to track them',
              style: GoogleFonts.dmSans(fontSize: 13, color: const Color(0xFF6B6B8A)),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: jobs.length,
      itemBuilder: (_, i) {
        final job = jobs[i];
        return _buildJobCard(job, status);
      },
    );
  }

  Widget _buildJobCard(Job job, String currentStatus) {
    final color = job.sourceColor;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            color.withOpacity(0.08),
            const Color(0xFF1A1A26),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        job.title,
                        style: GoogleFonts.syne(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        job.company,
                        style: GoogleFonts.dmSans(fontSize: 14, color: const Color(0xFF9999BB)),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert, color: Color(0xFF6B6B8A)),
                  color: const Color(0xFF1A1A26),
                  onSelected: (val) => _updateStatus(job, val),
                  itemBuilder: (context) => [
                    _popupItem('Saved', currentStatus == 'Saved'),
                    _popupItem('Applied', currentStatus == 'Applied'),
                    _popupItem('Interviewing', currentStatus == 'Interviewing'),
                    _popupItem('Offer', currentStatus == 'Offer'),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => JobDetailScreen(job: job, isSaved: true, onSave: () {})),
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text('View Details', style: GoogleFonts.dmMono(fontSize: 12, color: color)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  PopupMenuItem<String> _popupItem(String text, bool isCurrent) {
    return PopupMenuItem<String>(
      value: text,
      child: Text(
        text,
        style: GoogleFonts.dmSans(
          color: isCurrent ? const Color(0xFFC86AF7) : Colors.white,
          fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
        ),
      ),
    );
  }
}
