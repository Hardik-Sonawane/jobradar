import 'dart:convert';
import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:http/http.dart' as http;
import '../models/job.dart';

class ApiService {
  /// Production URL (Railway). Change this to your deployed backend URL.
  static const String _prodUrl = 'https://jobradar-production.up.railway.app';
  /// Local dev URL (Android emulator uses 10.0.2.2 to reach host localhost)
  static const String _devUrl = 'http://10.0.2.2:8080';

  static String get baseUrl => kReleaseMode ? _prodUrl : _devUrl;

  static Future<SearchResult> searchJobs({
    required String keyword,
    required String location,
    bool remoteOnly = false,
    String exp = 'any',
    String type = 'any',
    String sort = 'default',
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/api/search').replace(
        queryParameters: {
          'keyword': keyword,
          'location': location,
          'remote': remoteOnly.toString(),
          'exp': exp,
          'type': type,
          'sort': sort,
        },
      );

      final response = await http.get(uri).timeout(
        const Duration(seconds: 45),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final jobs = (data['jobs'] as List? ?? [])
            .map((j) => Job.fromJson(j))
            .toList();
        return SearchResult(
          jobs: jobs,
          total: data['total'] ?? 0,
          errors: List<String>.from(data['errors'] ?? []),
          duration: data['duration'] ?? '',
        );
      } else {
        throw Exception('Server error: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Failed to fetch jobs: $e');
    }
  }

  static Future<SearchResult> matchResume({
    required String resumePath,
    required String location,
    bool remoteOnly = false,
    String exp = 'any',
    String type = 'any',
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/api/resume/match').replace(
        queryParameters: {
          'location': location,
          'remote': remoteOnly.toString(),
          'exp': exp,
          'type': type,
        },
      );

      var request = http.MultipartRequest('POST', uri);
      request.files.add(await http.MultipartFile.fromPath('resume', resumePath));

      final streamedResponse = await request.send().timeout(const Duration(seconds: 45));
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final jobs = (data['jobs'] as List? ?? [])
            .map((j) => Job.fromJson(j))
            .toList();
        return SearchResult(
          jobs: jobs,
          total: data['total'] ?? 0,
          errors: List<String>.from(data['errors'] ?? []),
          duration: data['duration'] ?? '',
        );
      } else {
        throw Exception('Server error: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Failed to match resume: $e');
    }
  }

  static Future<String> generateCoverLetter({
    required String jobTitle,
    required String company,
    required List<String> skills,
    required String experience,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/api/cover-letter');
      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'job_title': jobTitle,
          'company': company,
          'skill_set': skills,
          'experience': experience,
        }),
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['cover_letter'] ?? 'Failed to generate cover letter.';
      } else {
        throw Exception('Server error: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Failed to generate cover letter: $e');
    }
  }

  static Future<bool> checkHealth() async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/api/health'))
          .timeout(const Duration(seconds: 5));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}

class SearchResult {
  final List<Job> jobs;
  final int total;
  final List<String> errors;
  final String duration;

  SearchResult({
    required this.jobs,
    required this.total,
    required this.errors,
    required this.duration,
  });
}




