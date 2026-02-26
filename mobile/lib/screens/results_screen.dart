import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/job.dart';
import '../services/api_service.dart';
import 'job_detail_screen.dart';

class ResultsScreen extends StatefulWidget {
  final SearchResult result;
  final String keyword;
  final String location;

  const ResultsScreen({
    super.key,
    required this.result,
    required this.keyword,
    required this.location,
  });

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  String _activeFilter = 'All';
  String _activeSort = 'Relevance';
  List<String> _savedLinks = [];
  late List<Job> _filtered;

  final _filters = ['All', 'Internshala', 'TimesJobs', 'Shine', 'Greenhouse', 'Lever', 'Direct'];
  final _sorts = ['Relevance', 'Title', 'Company'];

  @override
  void initState() {
    super.initState();
    _filtered = widget.result.jobs;
    _loadSaved();
  }

  Future<void> _loadSaved() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _savedLinks = prefs.getStringList('saved_jobs') ?? [];
    });
  }

  Future<void> _toggleSave(Job job) async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList('saved_jobs') ?? [];
    final jobJson = json.encode(job.toJson());

    if (saved.contains(jobJson)) {
      saved.remove(jobJson);
    } else {
      saved.add(jobJson);
    }

    await prefs.setStringList('saved_jobs', saved);
    setState(() => _savedLinks = saved);
  }

  bool _isSaved(Job job) {
    return _savedLinks.contains(json.encode(job.toJson()));
  }

  void _applyFilter(String filter) {
    setState(() {
      _activeFilter = filter;
      _updateResults();
    });
  }

  void _updateResults() {
    List<Job> temp = widget.result.jobs;

    // Apply filter
    if (_activeFilter != 'All') {
      temp = temp
          .where((j) => j.source.toLowerCase().contains(_activeFilter.toLowerCase()))
          .toList();
    }

    // Apply sort
    if (_activeSort == 'Title') {
      temp.sort((a, b) => a.title.compareTo(b.title));
    } else if (_activeSort == 'Company') {
      temp.sort((a, b) => a.company.compareTo(b.company));
    }

    setState(() => _filtered = temp);
  }

  void _showSortPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF12121A),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: _sorts.map((s) => ListTile(
            title: Text(s, style: GoogleFonts.dmSans(color: Colors.white)),
            trailing: _activeSort == s ? const Icon(Icons.check_circle_rounded, color: Color(0xFF7C6AF7)) : null,
            onTap: () {
              setState(() => _activeSort = s);
              _updateResults();
              Navigator.pop(context);
            },
          )).toList(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0.8, -0.6),
            radius: 1.0,
            colors: [
              const Color(0xFF6AF7C2).withOpacity(0.05),
              const Color(0xFF0A0A0F),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildAppBar(),
              _buildStats(),
              _buildFilters(),
              Expanded(
                child: _filtered.isEmpty
                    ? _buildEmpty()
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                        itemCount: _filtered.length,
                        itemBuilder: (_, i) => _buildJobCard(_filtered[i], i),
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
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                color: const Color(0xFF1A1A26),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFF2A2A3E)),
              ),
              child: const Icon(Icons.arrow_back_ios_new_rounded, size: 16, color: Colors.white),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.keyword,
                  style: GoogleFonts.syne(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                Text(
                  '${widget.location} • ${widget.result.duration}',
                  style: GoogleFonts.dmMono(fontSize: 10, color: const Color(0xFF6B6B8A)),
                ),
              ],
                ),
              ),
              const SizedBox(width: 12),
              GestureDetector(
                onTap: _showSortPicker,
                child: Container(
                  width: 40, height: 40,
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A1A26),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFF2A2A3E)),
                  ),
                  child: const Icon(Icons.sort_rounded, size: 18, color: Colors.white),
                ),
              ),
            ],
          ),
    );
  }

  Widget _buildStats() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF7C6AF7), Color(0xFF5B4FD4)],
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '${widget.result.total} jobs found',
              style: GoogleFonts.syne(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white),
            ),
          ),
          const SizedBox(width: 8),
          if (widget.result.errors.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFF76A6A).withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFF76A6A).withOpacity(0.3)),
              ),
              child: Text(
                '${widget.result.errors.length} errors',
                style: GoogleFonts.dmMono(fontSize: 10, color: const Color(0xFFF76A6A)),
              ),
            ),
          const Spacer(),
          Text(
            '${_filtered.length} shown',
            style: GoogleFonts.dmMono(fontSize: 10, color: const Color(0xFF6B6B8A)),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    return SizedBox(
      height: 48,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
        itemCount: _filters.length,
        itemBuilder: (_, i) {
          final f = _filters[i];
          final active = _activeFilter == f;
          return GestureDetector(
            onTap: () => _applyFilter(f),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: active
                    ? const Color(0xFF7C6AF7).withOpacity(0.15)
                    : const Color(0xFF1A1A26),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: active
                      ? const Color(0xFF7C6AF7).withOpacity(0.5)
                      : const Color(0xFF2A2A3E),
                ),
              ),
              child: Text(
                f,
                style: GoogleFonts.dmMono(
                  fontSize: 11,
                  color: active ? const Color(0xFF7C6AF7) : const Color(0xFF9999BB),
                  letterSpacing: 0.3,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildJobCard(Job job, int index) {
    final saved = _isSaved(job);
    final color = job.sourceColor;

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => JobDetailScreen(job: job, isSaved: saved, onSave: () => _toggleSave(job))),
      ),
      child: AnimatedContainer(
        duration: Duration(milliseconds: 200 + (index * 30).clamp(0, 300)),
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
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top accent line
              Container(
                height: 2,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [color, color.withOpacity(0.1)]),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: color.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: color.withOpacity(0.2)),
                          ),
                          child: Center(
                            child: Text(
                              job.company.isNotEmpty ? job.company[0].toUpperCase() : '?',
                              style: GoogleFonts.syne(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: color,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                job.title,
                                style: GoogleFonts.syne(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                  height: 1.3,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                job.company,
                                style: GoogleFonts.dmSans(
                                  fontSize: 13,
                                  color: const Color(0xFF9999BB),
                                ),
                              ),
                            ],
                          ),
                        ),
                        GestureDetector(
                          onTap: () => _toggleSave(job),
                          child: Icon(
                            saved ? Icons.bookmark_rounded : Icons.bookmark_outline_rounded,
                            color: saved ? const Color(0xFFF7C26A) : const Color(0xFF6B6B8A),
                            size: 20,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: color.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: color.withOpacity(0.25)),
                          ),
                          child: Text(
                            job.source.toUpperCase(),
                            style: GoogleFonts.dmMono(fontSize: 8, color: color, letterSpacing: 0.6),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _metaChip(Icons.location_on_outlined, job.location),
                        const SizedBox(width: 10),
                        _metaChip(Icons.work_outline_rounded, job.experience),
                        if (job.salary != 'Not disclosed') ...[
                          const SizedBox(width: 10),
                          _metaChip(Icons.currency_rupee_rounded, job.salary),
                        ],
                      ],
                    ),
                    if (job.matchScore > 0) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFF6AF7C2).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: const Color(0xFF6AF7C2).withOpacity(0.3)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.auto_awesome_rounded, size: 12, color: Color(0xFF6AF7C2)),
                                const SizedBox(width: 6),
                                Text(
                                  '${job.matchScore}% Resume Match',
                                  style: GoogleFonts.dmMono(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFF6AF7C2),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _metaChip(IconData icon, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: const Color(0xFF6B6B8A)),
        const SizedBox(width: 3),
        Text(
          label.length > 18 ? '${label.substring(0, 18)}...' : label,
          style: GoogleFonts.dmMono(fontSize: 10, color: const Color(0xFF6B6B8A)),
        ),
      ],
    );
  }

  Widget _buildEmpty() {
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
            child: const Icon(Icons.search_off_rounded, size: 48, color: Color(0xFF6B6B8A)),
          ),
          const SizedBox(height: 24),
          Text(
            'No jobs found',
            style: GoogleFonts.syne(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white),
          ),
          const SizedBox(height: 8),
          Text(
            'Try adjusting your filters or search terms',
            style: GoogleFonts.dmSans(fontSize: 13, color: const Color(0xFF6B6B8A)),
          ),
        ],
      ),
    );
  }
}
