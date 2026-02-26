import 'package:flutter/material.dart';

class Job {
  final String title;
  final String company;
  final String location;
  final String salary;
  final String experience;
  final String source;
  final String link;
  final String domain;
  final String postedAt;
  final int matchScore;
  final List<String> matchedSkills;
  final List<String> missingSkills;

  Job({
    required this.title,
    required this.company,
    required this.location,
    required this.salary,
    required this.experience,
    required this.source,
    required this.link,
    required this.domain,
    required this.postedAt,
    this.matchScore = 0,
    this.matchedSkills = const [],
    this.missingSkills = const [],
  });

  factory Job.fromJson(Map<String, dynamic> json) {
    return Job(
      title: json['title'] ?? '',
      company: json['company'] ?? '',
      location: json['location'] ?? '',
      salary: json['salary'] ?? 'Not disclosed',
      experience: json['experience'] ?? 'Fresher',
      source: json['source'] ?? '',
      link: json['link'] ?? '',
      domain: json['domain'] ?? '',
      postedAt: json['posted_at'] ?? '',
      matchScore: json['match_score'] ?? 0,
      matchedSkills: List<String>.from(json['matched_skills'] ?? []),
      missingSkills: List<String>.from(json['missing_skills'] ?? []),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'company': company,
      'location': location,
      'salary': salary,
      'experience': experience,
      'source': source,
      'link': link,
      'domain': domain,
      'posted_at': postedAt,
      'match_score': matchScore,
      'matched_skills': matchedSkills,
      'missing_skills': missingSkills,
    };
  }

  Color get sourceColor {
    switch (source.toLowerCase()) {
      case _ when source.contains('Internshala'):
        return const Color(0xFFFF6B35);
      case _ when source.contains('TimesJobs'):
        return const Color(0xFF7C6AF7);
      case _ when source.contains('Shine'):
        return const Color(0xFF6AF7C2);
      case _ when source.contains('Greenhouse'):
        return const Color(0xFF6AF76A);
      case _ when source.contains('Lever'):
        return const Color(0xFFF76A6A);
      case _ when source.contains('Workday'):
        return const Color(0xFFF7C26A);
      default:
        return const Color(0xFFC86AF7);
    }
  }
}


