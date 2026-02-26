import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:file_picker/file_picker.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String _resumeName = 'None uploaded';
  String _resumePath = '';
  String _experienceLevel = 'any';

  final Map<String, String> _expDisplay = {
    'any': 'Any Experience',
    'fresher': 'Fresher / Entry Level',
    'senior': 'Senior / Lead',
  };

  @override
  void initState() {
    super.initState();
    _loadProfileData();
  }

  Future<void> _loadProfileData() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _resumeName = prefs.getString('resume_name') ?? 'None uploaded';
      _resumePath = prefs.getString('resume_path') ?? '';
      _experienceLevel = prefs.getString('experience_level') ?? 'any';
    });
  }

  Future<void> _uploadResume() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );
    if (result != null && result.files.single.path != null) {
      final path = result.files.single.path!;
      final name = result.files.single.name;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('resume_path', path);
      await prefs.setString('resume_name', name);
      setState(() {
        _resumePath = path;
        _resumeName = name;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Resume uploaded successfully!', style: GoogleFonts.dmMono(fontSize: 12))),
        );
      }
    }
  }

  Future<void> _selectExperience() async {
    final newExp = await showDialog<String>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1A1A26),
          title: Text('Select Experience', style: GoogleFonts.syne(color: Colors.white)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: _expDisplay.keys.map((key) {
              return ListTile(
                title: Text(_expDisplay[key]!, style: GoogleFonts.dmSans(color: Colors.white)),
                onTap: () => Navigator.pop(context, key),
                trailing: _experienceLevel == key ? const Icon(Icons.check, color: Color(0xFF7C6AF7)) : null,
              );
            }).toList(),
          ),
        );
      },
    );

    if (newExp != null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('experience_level', newExp);
      setState(() => _experienceLevel = newExp);
    }
  }

  Future<void> _clearData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    setState(() {
      _resumeName = 'None uploaded';
      _resumePath = '';
      _experienceLevel = 'any';
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('All local data cleared.', style: GoogleFonts.dmMono(fontSize: 12, color: const Color(0xFFF76A6A)))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -0.8),
            radius: 1.2,
            colors: [
              const Color(0xFF7C6AF7).withOpacity(0.08),
              const Color(0xFF0A0A0F),
            ],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 16),
                Text(
                  'Profile & Settings',
                  style: GoogleFonts.syne(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 32),
                _buildCard(
                  title: 'Resume & Skills',
                  subtitle: _resumeName,
                  icon: Icons.upload_file_rounded,
                  color: const Color(0xFF6AF7C2),
                  onTap: _uploadResume,
                ),
                const SizedBox(height: 16),
                _buildCard(
                  title: 'Experience Level',
                  subtitle: _expDisplay[_experienceLevel],
                  icon: Icons.work_outline_rounded,
                  color: const Color(0xFF7C6AF7),
                  onTap: _selectExperience,
                ),
                const SizedBox(height: 48),
                Center(
                  child: TextButton.icon(
                    onPressed: _clearData,
                    icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFF76A6A), size: 18),
                    label: Text(
                      'Clear App Data',
                      style: GoogleFonts.dmMono(color: const Color(0xFFF76A6A), fontSize: 13),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCard({required String title, String? subtitle, required IconData icon, required Color color, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF1A1A26),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF2A2A3E)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.syne(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: GoogleFonts.dmSans(fontSize: 13, color: const Color(0xFF9999BB)),
                    ),
                  ],
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Color(0xFF6B6B8A)),
          ],
        ),
      ),
    );
  }
}
