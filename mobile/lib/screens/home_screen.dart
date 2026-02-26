import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:async';
import 'package:file_picker/file_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';
import '../models/job.dart';
import '../theme_notifier.dart';
import 'results_screen.dart';

class HomeScreen extends StatefulWidget {
  final ThemeNotifier themeNotifier;
  const HomeScreen({super.key, required this.themeNotifier});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  final _keywordCtrl = TextEditingController(text: 'Business Analyst');
  final _locationCtrl = TextEditingController(text: 'Pune');
  bool _isLoading = false;
  bool _remoteOnly = false;
  bool _isInternship = false;
  bool _isFresher = false;
  int _loadingStep = 0;
  Timer? _loadingTimer;
  late AnimationController _animCtrl;
  late Animation<double> _fadeAnim;

  final List<String> _loadingSteps = [
    'Initializing secure connection...',
    'Scraping Internshala...',
    'Scraping TimesJobs...',
    'Scraping Shine...',
    'Scraping Greenhouse...',
    'Scraping Lever...',
    'Scraping Direct Company Pages...',
    'Aggregating and deduplicating results...',
  ];

  final List<String> _quickTags = [
    'GenAI Engineer', 'Prompt Engineer', 'Business Analyst',
    'Product Manager', 'FinTech Analyst', 'Data Analyst',
    'AI Engineer', 'Management Trainee', 'Frontend Developer',
  ];

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 800));
    _fadeAnim = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut),
    );
    _animCtrl.forward();
  }

  @override
  void dispose() {
    _loadingTimer?.cancel();
    _animCtrl.dispose();
    _keywordCtrl.dispose();
    _locationCtrl.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final keyword = _keywordCtrl.text.trim();
    final location = _locationCtrl.text.trim();
    if (keyword.isEmpty) return;

    setState(() {
      _isLoading = true;
      _loadingStep = 0;
    });

    _loadingTimer = Timer.periodic(const Duration(milliseconds: 600), (timer) {
      if (mounted) {
        setState(() {
          if (_loadingStep < _loadingSteps.length - 1) {
            _loadingStep++;
          }
        });
      }
    });

    final prefs = await SharedPreferences.getInstance();
    final globalExp = prefs.getString('experience_level') ?? 'any';
    final requestExp = _isFresher ? 'fresher' : globalExp;

    try {
      final result = await ApiService.searchJobs(
        keyword: keyword,
        location: location,
        remoteOnly: _remoteOnly,
        exp: requestExp,
        type: _isInternship ? 'internship' : 'any',
      );
      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ResultsScreen(
              result: result,
              keyword: keyword,
              location: location,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Could not connect to backend.\nMake sure Go server is running.',
              style: GoogleFonts.dmMono(fontSize: 12),
            ),
            backgroundColor: const Color(0xFFF76A6A),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    } finally {
      if (mounted) {
        _loadingTimer?.cancel();
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _matchResume() async {
    final location = _locationCtrl.text.trim();
    
    final prefs = await SharedPreferences.getInstance();
    final filePath = prefs.getString('resume_path');

    if (filePath == null || filePath.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'No resume found! Please upload one in the Profile tab.',
              style: GoogleFonts.dmMono(fontSize: 12),
            ),
            backgroundColor: const Color(0xFFF76A6A),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }

    final globalExp = prefs.getString('experience_level') ?? 'any';
    final requestExp = _isFresher ? 'fresher' : globalExp;
    final keyword = "Resume Match";

    setState(() {
      _isLoading = true;
      _loadingStep = 0;
    });

    _loadingTimer = Timer.periodic(const Duration(milliseconds: 600), (timer) {
      if (mounted) {
        setState(() {
          if (_loadingStep < _loadingSteps.length - 1) {
            _loadingStep++;
          }
        });
      }
    });

    try {
      final searchResult = await ApiService.matchResume(
        resumePath: filePath,
        location: location,
        remoteOnly: _remoteOnly,
        exp: requestExp,
        type: _isInternship ? 'internship' : 'any',
      );
      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ResultsScreen(
              result: searchResult,
              keyword: keyword,
              location: location,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Failed to match resume: $e',
              style: GoogleFonts.dmMono(fontSize: 12),
            ),
            backgroundColor: const Color(0xFFF76A6A),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    } finally {
      if (mounted) {
        _loadingTimer?.cancel();
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scaffoldBg = cs.background;
    return Scaffold(
      backgroundColor: scaffoldBg,
      body: CustomPaint(
        painter: GridPainter(isDark: isDark),
        child: SafeArea(
          child: FadeTransition(
            opacity: _fadeAnim,
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 32),
                  _buildHeader(isDark),
                  const SizedBox(height: 40),
                  _buildHero(isDark),
                  const SizedBox(height: 36),
                  _buildSearchCard(isDark),
                  const SizedBox(height: 24),
                  if (_isLoading)
                    _buildLoadingState(isDark)
                  else ...[
                    _buildQuickTags(isDark),
                    const SizedBox(height: 32),
                    _buildSourcesGrid(isDark),
                  ],
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(bool isDark) {
    return Row(
      children: [
        RichText(
          text: TextSpan(
            children: [
              TextSpan(
                text: 'Job',
                style: GoogleFonts.syne(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: isDark ? Colors.white : const Color(0xFF111827),
                ),
              ),
              TextSpan(
                text: 'Radar',
                style: GoogleFonts.syne(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF7C6AF7),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHero(bool isDark) {
    final textColor = isDark ? Colors.white : const Color(0xFF111827);
    final mutedColor = isDark ? const Color(0xFF6B6B8A) : const Color(0xFF6B7280);
    final badgeBg = isDark ? const Color(0xFF1A1A26) : const Color(0xFFF3F4F6);
    final badgeBorder = isDark ? const Color(0xFF2A2A3E) : const Color(0xFFE5E7EB);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: badgeBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: badgeBorder),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6, height: 6,
                decoration: const BoxDecoration(
                  color: Color(0xFF7C6AF7),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Real-time from 9 sources',
                style: GoogleFonts.inter(
                  fontSize: 11, fontWeight: FontWeight.w600, color: mutedColor,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        RichText(
          text: TextSpan(
            children: [
              TextSpan(
                text: 'Find Your\n',
                style: GoogleFonts.syne(
                  fontSize: 34, fontWeight: FontWeight.w800,
                  color: textColor, height: 1.1, letterSpacing: -1.5,
                ),
              ),
              TextSpan(
                text: 'Dream Role ',
                style: GoogleFonts.syne(
                  fontSize: 34, fontWeight: FontWeight.w800,
                  color: textColor, height: 1.1, letterSpacing: -1.5,
                ),
              ),
              TextSpan(
                text: '🎯',
                style: GoogleFonts.syne(fontSize: 28, height: 1.1),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Scrapes Internshala, TimesJobs, Shine,\nGreenhouse, Lever & company career pages.',
          style: GoogleFonts.dmSans(
            fontSize: 13, color: mutedColor, height: 1.5, fontWeight: FontWeight.w300,
          ),
        ),
      ],
    );
  }

  Widget _buildSearchCard(bool isDark) {
    final cardBg = isDark ? const Color(0xFF12121A) : Colors.white;
    final borderColor = isDark ? const Color(0xFF2A2A3E) : const Color(0xFFE5E7EB);
    final hintColor = isDark ? const Color(0xFF6B6B8A) : const Color(0xFF9CA3AF);
    final textColor = isDark ? Colors.white : const Color(0xFF111827);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.3 : 0.04),
            blurRadius: 30, spreadRadius: 5,
          ),
        ],
      ),
      child: Column(
        children: [
          TextField(
            controller: _keywordCtrl,
            style: GoogleFonts.inter(color: textColor),
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: 'JOB TITLE / KEYWORD',
              hintText: 'e.g. Business Analyst, GenAI...',
              hintStyle: GoogleFonts.inter(color: hintColor, fontSize: 13),
              prefixIcon: Icon(Icons.search_rounded, color: hintColor, size: 18),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _locationCtrl,
            style: GoogleFonts.inter(color: textColor),
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _search(),
            decoration: InputDecoration(
              labelText: 'LOCATION',
              hintText: 'e.g. Pune, Mumbai, Remote',
              hintStyle: GoogleFonts.inter(color: hintColor, fontSize: 13),
              prefixIcon: Icon(Icons.location_on_outlined, color: hintColor, size: 18),
            ),
          ),
          const SizedBox(height: 16),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildFilterChip('Remote', _remoteOnly, (v) => setState(() => _remoteOnly = v)),
                const SizedBox(width: 8),
                _buildFilterChip('Internships', _isInternship, (v) => setState(() => _isInternship = v)),
                const SizedBox(width: 8),
                _buildFilterChip('Fresher/Entry', _isFresher, (v) => setState(() => _isFresher = v)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity, height: 52,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _search,
              child: _isLoading
                  ? const SizedBox(width: 20, height: 20,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('Search Jobs',
                          style: GoogleFonts.syne(fontWeight: FontWeight.w700, fontSize: 15, color: Colors.white)),
                        const SizedBox(width: 8),
                        const Icon(Icons.arrow_forward_rounded, size: 18, color: Colors.white),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 16),
          GestureDetector(
            onTap: _isLoading ? null : _matchResume,
            child: Container(
              height: 52,
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1A1A26) : const Color(0xFFF9FAFB),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: borderColor),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.upload_file_rounded, size: 18,
                      color: isDark ? const Color(0xFF7C6AF7) : const Color(0xFF4B5563)),
                  const SizedBox(width: 8),
                  Text('Match Local Resume',
                    style: GoogleFonts.syne(
                      fontWeight: FontWeight.w700, fontSize: 15,
                      color: isDark ? Colors.white : const Color(0xFF111827),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, bool isSelected, Function(bool) onSelected) {
    return FilterChip(
      label: Text(
        label,
        style: GoogleFonts.dmMono(
          color: isSelected ? const Color(0xFF111827) : const Color(0xFF6B7280),
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
      selected: isSelected,
      onSelected: onSelected,
      showCheckmark: false,
      selectedColor: const Color(0xFFFFC000).withOpacity(0.2),
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isSelected ? const Color(0xFFFFC000) : const Color(0xFFE5E7EB),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    );
  }

  Widget _buildQuickTags(bool isDark) {
    final cardBg = isDark ? const Color(0xFF1A1A26) : const Color(0xFFF3F4F6);
    final cardBorder = isDark ? const Color(0xFF2A2A3E) : const Color(0xFFE5E7EB);
    final tagColor = isDark ? const Color(0xFF9999BB) : const Color(0xFF4B5563);
    final labelColor = isDark ? const Color(0xFF6B6B8A) : const Color(0xFF9CA3AF);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('QUICK SEARCH', style: GoogleFonts.dmMono(fontSize: 10, color: labelColor, letterSpacing: 1)),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8, runSpacing: 8,
          children: _quickTags.map((tag) {
            return GestureDetector(
              onTap: () { _keywordCtrl.text = tag; _search(); },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: cardBorder),
                ),
                child: Text(tag,
                  style: GoogleFonts.dmMono(fontSize: 11, color: tagColor, letterSpacing: 0.3)),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildSourcesGrid(bool isDark) {
    final labelColor = isDark ? const Color(0xFF6B6B8A) : const Color(0xFF9CA3AF);
    final sources = [
      {'name': 'Internshala', 'color': 0xFFFF6B35, 'icon': '🎓'},
      {'name': 'TimesJobs',   'color': 0xFF7C6AF7, 'icon': '📰'},
      {'name': 'Shine.com',   'color': 0xFF06B6D4, 'icon': '✨'},
      {'name': 'Greenhouse',  'color': 0xFF10B981, 'icon': '🌱'},
      {'name': 'Lever',       'color': 0xFFF43F5E, 'icon': '⚡'},
      {'name': 'Direct Co.',  'color': 0xFFC86AF7, 'icon': '🏢'},
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('SOURCES', style: GoogleFonts.dmMono(fontSize: 10, color: labelColor, letterSpacing: 1)),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3, crossAxisSpacing: 10, mainAxisSpacing: 10, childAspectRatio: 2,
          ),
          itemCount: sources.length,
          itemBuilder: (_, i) {
            final s = sources[i];
            final color = Color(s['color'] as int);
            return Container(
              decoration: BoxDecoration(
                color: color.withOpacity(0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: color.withOpacity(0.2)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(s['icon'] as String, style: const TextStyle(fontSize: 14)),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(s['name'] as String,
                      style: GoogleFonts.dmMono(fontSize: 9, color: color, letterSpacing: 0.2),
                      overflow: TextOverflow.ellipsis),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildLoadingState(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF12121A) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isDark ? const Color(0xFF2A2A3E) : const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('RADAR ACTIVE',
            style: GoogleFonts.dmMono(fontSize: 10, color: const Color(0xFF7C6AF7), letterSpacing: 1)),
          const SizedBox(height: 16),
          ...List.generate(_loadingSteps.length, (index) {
            if (index > _loadingStep) return const SizedBox.shrink();
            final isCurrent = index == _loadingStep;
            final textColor = isDark ? Colors.white : const Color(0xFF111827);
            final mutedColor = isDark ? const Color(0xFF6B6B8A) : const Color(0xFF94A3B8);
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  SizedBox(
                    width: 16, height: 16,
                    child: isCurrent
                      ? const CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF7C6AF7))
                      : const Icon(Icons.check_circle_rounded, color: Color(0xFF10B981), size: 16),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(_loadingSteps[index],
                      style: GoogleFonts.dmMono(
                        fontSize: 12,
                        color: isCurrent ? textColor : mutedColor,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

// ── Background grid ──────────────────────────────────────────────────────────
class GridPainter extends CustomPainter {
  final bool isDark;
  GridPainter({this.isDark = true});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = isDark
          ? const Color(0xFF7C6AF7).withOpacity(0.04)
          : const Color(0xFF7C6AF7).withOpacity(0.06)
      ..strokeWidth = 1;

    const gap = 32.0;
    for (double x = 0; x < size.width; x += gap) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += gap) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(GridPainter old) => old.isDark != isDark;
}
