import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter/services.dart';
import '../models/job.dart';
import '../services/api_service.dart';

class JobDetailScreen extends StatelessWidget {
  final Job job;
  final bool isSaved;
  final VoidCallback onSave;

  const JobDetailScreen({
    super.key,
    required this.job,
    required this.isSaved,
    required this.onSave,
  });

  Future<void> _openLink(BuildContext context) async {
    final uri = Uri.parse(job.link);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open link', style: GoogleFonts.dmMono(fontSize: 12))),
        );
      }
    }
  }

  Future<void> _generateCoverLetter(BuildContext context) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Center(
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: const Color(0xFF1A1A26),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(color: Color(0xFFC86AF7)),
              const SizedBox(height: 16),
              Text('Generating AI Cover Letter...', style: GoogleFonts.dmMono(color: Colors.white, fontSize: 12, decoration: TextDecoration.none)),
            ],
          ),
        ),
      ),
    );

    try {
      final coverLetter = await ApiService.generateCoverLetter(
        jobTitle: job.title,
        company: job.company,
        skills: job.matchedSkills,
        experience: job.experience,
      );

      if (context.mounted) {
        Navigator.pop(context); // Close loading
        _showCoverLetterDialog(context, coverLetter);
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context); // Close loading
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to generate cover letter', style: GoogleFonts.dmMono(fontSize: 12))),
        );
      }
    }
  }

  void _showCoverLetterDialog(BuildContext context, String coverLetter) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        height: MediaQuery.of(context).size.height * 0.85,
        decoration: const BoxDecoration(
          color: Color(0xFF12121A),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.symmetric(vertical: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFF2A2A3E),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              child: Row(
                children: [
                  const Icon(Icons.auto_awesome, color: Color(0xFFC86AF7), size: 18),
                  const SizedBox(width: 8),
                  Text(
                    'AI COVER LETTER',
                    style: GoogleFonts.dmMono(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 1),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.copy_rounded, color: Color(0xFF6B6B8A), size: 20),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: coverLetter));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Copied to clipboard', style: GoogleFonts.dmMono(fontSize: 12)),
                          backgroundColor: const Color(0xFF6B6B8A),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            const Divider(color: Color(0xFF2A2A3E)),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Text(
                  coverLetter,
                  style: GoogleFonts.dmSans(fontSize: 14, color: Colors.white, height: 1.6),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _shareJob() async {
    final text = 'Check out this job on JobRadar:\n\n'
        '${job.title} at ${job.company}\n'
        'Location: ${job.location}\n'
        'Link: ${job.link}';
    await Share.share(text);
  }

  @override
  Widget build(BuildContext context) {
    final color = job.sourceColor;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -0.8),
            radius: 0.9,
            colors: [color.withOpacity(0.08), const Color(0xFF0A0A0F)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // App bar
              Padding(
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
                    const Spacer(),
                    GestureDetector(
                      onTap: _shareJob,
                      child: Container(
                        width: 40, height: 40,
                        margin: const EdgeInsets.only(right: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1A1A26),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFF2A2A3E)),
                        ),
                        child: const Icon(Icons.share_rounded, size: 16, color: Colors.white),
                      ),
                    ),
                    GestureDetector(
                      onTap: onSave,
                      child: Container(
                        width: 40, height: 40,
                        decoration: BoxDecoration(
                          color: isSaved
                              ? const Color(0xFFF7C26A).withOpacity(0.15)
                              : const Color(0xFF1A1A26),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isSaved
                                ? const Color(0xFFF7C26A).withOpacity(0.4)
                                : const Color(0xFF2A2A3E),
                          ),
                        ),
                        child: Icon(
                          isSaved ? Icons.bookmark_rounded : Icons.bookmark_outline_rounded,
                          size: 18,
                          color: isSaved ? const Color(0xFFF7C26A) : const Color(0xFF6B6B8A),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              color: color.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: color.withOpacity(0.2)),
                            ),
                            child: Center(
                              child: Text(
                                job.company.isNotEmpty ? job.company[0].toUpperCase() : '?',
                                style: GoogleFonts.syne(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w800,
                                  color: color,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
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
                                    style: GoogleFonts.dmMono(fontSize: 9, color: color, letterSpacing: 0.8),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  job.company,
                                  style: GoogleFonts.dmSans(fontSize: 16, color: const Color(0xFF9999BB)),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Text(
                        job.title,
                        style: GoogleFonts.syne(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          height: 1.2,
                          letterSpacing: -0.8,
                        ),
                      ),
                      const SizedBox(height: 28),

                      // Info cards
                      _infoGrid(),

                      const SizedBox(height: 28),
                      Container(
                        height: 1,
                        color: const Color(0xFF2A2A3E),
                      ),
                      const SizedBox(height: 24),

                      Text(
                        'ABOUT THIS ROLE',
                        style: GoogleFonts.dmMono(
                          fontSize: 10,
                          color: const Color(0xFF6B6B8A),
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'This is a ${job.experience} level ${job.title} position at ${job.company}, located in ${job.location}. The listing was found on ${job.source}.\n\nClick "Apply Now" to view the full job description and apply directly on the company\'s website.',
                        style: GoogleFonts.dmSans(
                          fontSize: 14,
                          color: const Color(0xFF9999BB),
                          height: 1.7,
                          fontWeight: FontWeight.w300,
                        ),
                      ),

                      if (job.domain.isNotEmpty) ...[
                        const SizedBox(height: 20),
                        Text(
                          'DOMAIN / SKILLS',
                          style: GoogleFonts.dmMono(fontSize: 10, color: const Color(0xFF6B6B8A), letterSpacing: 1),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: job.domain.split('/').map((d) => Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: const Color(0xFF7C6AF7).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: const Color(0xFF7C6AF7).withOpacity(0.25)),
                            ),
                            child: Text(d.trim(), style: GoogleFonts.dmMono(fontSize: 11, color: const Color(0xFF7C6AF7))),
                          )).toList(),
                        ),
                      ],

                      if (job.matchScore > 0) ...[
                        const SizedBox(height: 24),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFF6AF7C2).withOpacity(0.05),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFF6AF7C2).withOpacity(0.2)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.auto_awesome_rounded, color: Color(0xFF6AF7C2), size: 18),
                                  const SizedBox(width: 8),
                                  Text(
                                    'RESUME MATCH SCORE: ${job.matchScore}%',
                                    style: GoogleFonts.dmMono(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: const Color(0xFF6AF7C2),
                                      letterSpacing: 1,
                                    ),
                                  ),
                                ],
                              ),
                              if (job.matchedSkills.isNotEmpty) ...[
                                const SizedBox(height: 16),
                                Text(
                                  'MATCHED SKILLS',
                                  style: GoogleFonts.dmMono(fontSize: 10, color: const Color(0xFF6AF7C2)),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: job.matchedSkills.map((s) => Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF6AF7C2).withOpacity(0.15),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(s, style: GoogleFonts.dmMono(fontSize: 11, color: const Color(0xFF6AF7C2))),
                                  )).toList(),
                                ),
                              ],
                              if (job.missingSkills.isNotEmpty) ...[
                                const SizedBox(height: 16),
                                Text(
                                  'MISSING SKILLS',
                                  style: GoogleFonts.dmMono(fontSize: 10, color: const Color(0xFFF76A6A)),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: job.missingSkills.map((s) => Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF76A6A).withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(s, style: GoogleFonts.dmMono(fontSize: 11, color: const Color(0xFFF76A6A))),
                                  )).toList(),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),

              // Apply and AI buttons
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                child: Row(
                  children: [
                    Expanded(
                      flex: 1,
                      child: SizedBox(
                        height: 54,
                        child: OutlinedButton(
                          onPressed: () => _generateCoverLetter(context),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: const Color(0xFFC86AF7).withOpacity(0.5)),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          child: const Icon(Icons.auto_awesome, color: Color(0xFFC86AF7)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 4,
                      child: SizedBox(
                        height: 54,
                        child: ElevatedButton(
                          onPressed: () => _openLink(context),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF7C6AF7),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text('Apply Now', style: GoogleFonts.syne(fontWeight: FontWeight.w700, fontSize: 16, color: Colors.white)),
                              const SizedBox(width: 8),
                              const Icon(Icons.open_in_new_rounded, size: 18, color: Colors.white),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoGrid() {
    final items = [
      {'icon': Icons.location_on_outlined, 'label': 'LOCATION', 'value': job.location},
      {'icon': Icons.work_outline_rounded, 'label': 'EXPERIENCE', 'value': job.experience},
      {'icon': Icons.currency_rupee_rounded, 'label': 'SALARY', 'value': job.salary},
      {'icon': Icons.business_rounded, 'label': 'SOURCE', 'value': job.source},
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 2.2,
      ),
      itemCount: items.length,
      itemBuilder: (_, i) {
        final item = items[i];
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF12121A),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFF2A2A3E)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                item['label'] as String,
                style: GoogleFonts.dmMono(fontSize: 9, color: const Color(0xFF6B6B8A), letterSpacing: 0.8),
              ),
              const SizedBox(height: 4),
              Text(
                item['value'] as String,
                style: GoogleFonts.dmSans(fontSize: 12, color: Colors.white, fontWeight: FontWeight.w500),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        );
      },
    );
  }
}
