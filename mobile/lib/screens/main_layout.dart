import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme_notifier.dart';
import 'home_screen.dart';
import 'tracker_screen.dart';
import 'profile_screen.dart';

class MainLayout extends StatefulWidget {
  final ThemeNotifier themeNotifier;
  const MainLayout({super.key, required this.themeNotifier});

  @override
  State<MainLayout> createState() => _MainLayoutState();
}

class _MainLayoutState extends State<MainLayout> {
  int _currentIndex = 0;

  List<Widget> get _screens => [
        HomeScreen(themeNotifier: widget.themeNotifier),
        const TrackerScreen(),
        const ProfileScreen(),
      ];

  void _openSettings() {
    final isDark = widget.themeNotifier.isDark;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? const Color(0xFF12121A) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _SettingsSheet(themeNotifier: widget.themeNotifier),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.themeNotifier.isDark;
    final border = isDark ? const Color(0xFF2A2A3E) : const Color(0xFFE5E7EB);
    final barBg = isDark ? const Color(0xFF12121A) : Colors.white;

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Action bar above nav ──────────────────────────────────────────
          Container(
            height: 52,
            decoration: BoxDecoration(
              color: barBg,
              border: Border(top: BorderSide(color: border, width: 1)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Dark / Light mode toggle
                _NavIconBtn(
                  icon: widget.themeNotifier.isDark
                      ? Icons.light_mode_rounded
                      : Icons.dark_mode_rounded,
                  label: widget.themeNotifier.isDark ? 'Light' : 'Dark',
                  onTap: () {
                    widget.themeNotifier.toggle();
                    setState(() {});
                  },
                  isDark: isDark,
                ),
                // Settings
                _NavIconBtn(
                  icon: Icons.settings_rounded,
                  label: 'Settings',
                  onTap: _openSettings,
                  isDark: isDark,
                ),
              ],
            ),
          ),
          // ── Bottom nav ────────────────────────────────────────────────────
          Container(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: border, width: 1)),
            ),
            child: BottomNavigationBar(
              backgroundColor: barBg,
              currentIndex: _currentIndex,
              onTap: (i) => setState(() => _currentIndex = i),
              selectedItemColor: const Color(0xFF7C6AF7),
              unselectedItemColor: isDark
                  ? const Color(0xFF6B6B8A)
                  : const Color(0xFF94A3B8),
              showSelectedLabels: true,
              showUnselectedLabels: true,
              type: BottomNavigationBarType.fixed,
              items: const [
                BottomNavigationBarItem(
                    icon: Icon(Icons.search_rounded), label: 'Search'),
                BottomNavigationBarItem(
                    icon: Icon(Icons.dashboard_rounded), label: 'Tracker'),
                BottomNavigationBarItem(
                    icon: Icon(Icons.person_rounded), label: 'Profile'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Small icon button for the action bar ────────────────────────────────────
class _NavIconBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isDark;

  const _NavIconBtn({
    required this.icon,
    required this.label,
    required this.onTap,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final mutedColor =
        isDark ? const Color(0xFF6B6B8A) : const Color(0xFF94A3B8);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: mutedColor),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.dmMono(
                  fontSize: 11,
                  color: mutedColor,
                  fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Settings Bottom Sheet ────────────────────────────────────────────────────
class _SettingsSheet extends StatefulWidget {
  final ThemeNotifier themeNotifier;
  const _SettingsSheet({required this.themeNotifier});

  @override
  State<_SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends State<_SettingsSheet> {
  @override
  Widget build(BuildContext context) {
    final isDark = widget.themeNotifier.isDark;
    final bg = isDark ? const Color(0xFF12121A) : Colors.white;
    final cardBg = isDark ? const Color(0xFF1A1A26) : const Color(0xFFF8FAFC);
    final border = isDark ? const Color(0xFF2A2A3E) : const Color(0xFFE5E7EB);
    final textColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final mutedColor =
        isDark ? const Color(0xFF6B6B8A) : const Color(0xFF94A3B8);
    const purple = Color(0xFF7C6AF7);
    const green = Color(0xFF10B981);

    return Container(
      color: bg,
      padding: EdgeInsets.only(
        top: 8,
        left: 24,
        right: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 32,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle bar
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(bottom: 24),
            decoration: BoxDecoration(
                color: mutedColor.withOpacity(0.4),
                borderRadius: BorderRadius.circular(2)),
          ),

          // Title
          Row(
            children: [
              Text('Settings',
                  style: GoogleFonts.syne(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: textColor)),
              const Spacer(),
              IconButton(
                icon: Icon(Icons.close_rounded, color: mutedColor, size: 20),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // ── Theme ──────────────────────────────────────────────────────────
          _SectionLabel(label: 'Appearance', muted: mutedColor),
          _SettingsRow(
            icon: isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
            iconColor: isDark ? const Color(0xFFFBBF24) : purple,
            label: isDark ? 'Dark Mode' : 'Light Mode',
            cardBg: cardBg,
            border: border,
            textColor: textColor,
            trailing: Switch.adaptive(
              value: isDark,
              activeThumbColor: purple,
              onChanged: (_) {
                widget.themeNotifier.toggle();
                setState(() {});
              },
            ),
          ),

          const SizedBox(height: 16),

          // ── Backend ────────────────────────────────────────────────────────
          _SectionLabel(label: 'Backend Connection', muted: mutedColor),
          _SettingsRow(
            icon: Icons.circle,
            iconColor: green,
            label: 'Server Status',
            cardBg: cardBg,
            border: border,
            textColor: textColor,
            trailing: Text('Online',
                style: GoogleFonts.dmMono(color: green, fontSize: 12)),
          ),
          const SizedBox(height: 8),
          _SettingsRow(
            icon: Icons.api_rounded,
            iconColor: const Color(0xFF06B6D4),
            label: 'API Endpoint',
            cardBg: cardBg,
            border: border,
            textColor: textColor,
            trailing: Text('port 8080',
                style: GoogleFonts.dmMono(
                    color: const Color(0xFF06B6D4), fontSize: 11)),
          ),

          const SizedBox(height: 16),

          // ── App Info ───────────────────────────────────────────────────────
          _SectionLabel(label: 'About', muted: mutedColor),
          _SettingsRow(
            icon: Icons.info_outline_rounded,
            iconColor: mutedColor,
            label: 'Version',
            cardBg: cardBg,
            border: border,
            textColor: textColor,
            trailing: Text('v2.0 VIP',
                style: GoogleFonts.dmMono(color: mutedColor, fontSize: 12)),
          ),
          const SizedBox(height: 8),
          _SettingsRow(
            icon: Icons.source_rounded,
            iconColor: mutedColor,
            label: 'Active Sources',
            cardBg: cardBg,
            border: border,
            textColor: textColor,
            trailing: Text('9 Platforms',
                style: GoogleFonts.dmMono(color: mutedColor, fontSize: 12)),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;
  final Color muted;
  const _SectionLabel({required this.label, required this.muted});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          label.toUpperCase(),
          style: GoogleFonts.dmMono(
              fontSize: 10,
              color: muted,
              letterSpacing: 1.5,
              fontWeight: FontWeight.w500),
        ),
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final Color cardBg;
  final Color border;
  final Color textColor;
  final Widget trailing;

  const _SettingsRow({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.cardBg,
    required this.border,
    required this.textColor,
    required this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: iconColor),
          const SizedBox(width: 14),
          Expanded(
            child: Text(label,
                style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: textColor)),
          ),
          trailing,
        ],
      ),
    );
  }
}
