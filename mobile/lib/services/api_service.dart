import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/app_models.dart';

class ApiService {
  ApiService({String? baseUrl})
      : baseUrl = _normalizeBaseUrl(baseUrl ?? 'http://10.0.2.2:8000');

  static const _requestTimeout = Duration(seconds: 8);

  String baseUrl;
  String? _token;

  void setToken(String? token) {
    _token = token;
  }

  void setBaseUrl(String value) {
    baseUrl = _normalizeBaseUrl(value);
  }

  Uri _uri(String path, [Map<String, String>? query]) {
    return Uri.parse('$baseUrl$path').replace(queryParameters: query);
  }

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (_token != null) 'Authorization': 'Bearer $_token',
      };

  Future<AppUser> login(String email, String password) async {
    final response = await _send(
      http.post(
        _uri('/auth/login'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {'username': email, 'password': password},
      ),
    );
    _throwIfBad(response);
    final jsonBody = jsonDecode(response.body) as Map<String, dynamic>;
    _token = jsonBody['access_token'] as String;
    return AppUser.fromJson(jsonBody['user'] as Map<String, dynamic>);
  }

  Future<List<Exam>> exams() async {
    final response = await http.get(_uri('/exams'), headers: _headers);
    _throwIfBad(response);
    final data = jsonDecode(response.body) as List;
    return data
        .map((item) => Exam.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<Exam> exam(int examId) async {
    final response = await http.get(_uri('/exams/$examId'), headers: _headers);
    _throwIfBad(response);
    return Exam.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  Future<Exam> createExamFromAi({
    required String title,
    required String subject,
    required String topic,
    required int grade,
    required int totalQuestions,
    required String difficulty,
    required int optionsCount,
    required String sheetMode,
    required int numericDigits,
  }) async {
    final body = {
      'school_id': 1,
      'teacher_id': 1,
      'class_id': 1,
      'title': title,
      'subject': subject,
      'topic': topic,
      'grade': grade,
      'difficulty': difficulty,
      'total_questions': totalQuestions,
      'options_count': optionsCount,
      'sheet_mode': sheetMode,
      'numeric_digits': numericDigits,
      'duration_minutes': 45,
      'questions': [],
    };
    final response = await http.post(_uri('/exams/from-ai'),
        headers: _headers, body: jsonEncode(body));
    _throwIfBad(response);
    return Exam.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  Future<Exam> updateExamSettings(
    int examId, {
    required String title,
    required int durationMinutes,
    required String difficulty,
    required String status,
  }) async {
    final response = await http.put(
      _uri('/exams/$examId/settings'),
      headers: _headers,
      body: jsonEncode({
        'title': title,
        'duration_minutes': durationMinutes,
        'difficulty': difficulty,
        'status': status,
      }),
    );
    _throwIfBad(response);
    return Exam.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  Future<void> updateAnswerKey(
      int examId, Map<String, String> answerKey) async {
    final response = await http.put(_uri('/exams/$examId/answer-key'),
        headers: _headers, body: jsonEncode(answerKey));
    _throwIfBad(response);
  }

  Future<List<ClassGroup>> classes() async {
    final response =
        await http.get(_uri('/schools/classes'), headers: _headers);
    _throwIfBad(response);
    final data = jsonDecode(response.body) as List;
    return data
        .map((item) => ClassGroup.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<ClassGroup> createClass(
      {required String name, required int grade, int schoolId = 1}) async {
    final response = await http.post(
      _uri('/schools/classes'),
      headers: _headers,
      body: jsonEncode({'school_id': schoolId, 'grade': grade, 'name': name}),
    );
    _throwIfBad(response);
    final created = jsonDecode(response.body) as Map<String, dynamic>;
    return ClassGroup(
      id: created['id'] as int,
      schoolId: schoolId,
      grade: grade,
      name: name,
      academicYear: '2026',
      studentCount: 0,
    );
  }

  Future<List<Student>> students(int classId) async {
    final response = await http.get(_uri('/schools/classes/$classId/students'),
        headers: _headers);
    _throwIfBad(response);
    final data = jsonDecode(response.body) as List;
    return data
        .map((item) => Student.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<Map<String, dynamic>> importStudents(
      List<Map<String, dynamic>> students) async {
    final response = await http.post(
      _uri('/schools/students/import'),
      headers: _headers,
      body: jsonEncode({'students': students}),
    );
    _throwIfBad(response);
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> addDemoRoster(int classId) async {
    final response = await http
        .post(_uri('/schools/classes/$classId/demo-roster'), headers: _headers);
    _throwIfBad(response);
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Future<ScanResult> scanSheet(
      {required int examId,
      required File image,
      int? studentId,
      String? offlineScanId,
      String? deviceId}) async {
    final request = http.MultipartRequest('POST', _uri('/omr/scan'));
    if (_token != null) {
      request.headers['Authorization'] = 'Bearer $_token';
    }
    request.fields['exam_id'] = '$examId';
    if (studentId != null) {
      request.fields['student_id'] = '$studentId';
    }
    if (offlineScanId != null) {
      request.fields['offline_scan_id'] = offlineScanId;
    }
    if (deviceId != null) {
      request.fields['device_id'] = deviceId;
    }
    request.files.add(await http.MultipartFile.fromPath('file', image.path));
    final streamed = await request.send().timeout(_requestTimeout);
    final response = await http.Response.fromStream(streamed);
    _throwIfBad(response);
    return ScanResult.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>);
  }

  Future<ScanResult> checkAnswers({
    required int examId,
    required Map<String, String?> detectedAnswers,
    int? studentId,
    String? rollNumber,
    String? deviceId,
  }) async {
    final response = await http.post(
      _uri('/omr/check'),
      headers: _headers,
      body: jsonEncode({
        'exam_id': examId,
        'student_id': studentId,
        'roll_number': rollNumber,
        'detected_answers': detectedAnswers,
        'confidence': 1,
        'device_id': deviceId,
      }),
    );
    _throwIfBad(response);
    return ScanResult.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>);
  }

  Future<AnalyticsSummary> teacherAnalytics({int? classId}) async {
    final response = await http.get(
        _uri('/analytics/teacher',
            {if (classId != null) 'class_id': '$classId'}),
        headers: _headers);
    _throwIfBad(response);
    return AnalyticsSummary.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>);
  }

  Future<Map<String, dynamic>> regionalAnalytics(
      {String subject = 'Mathematics'}) async {
    final response = await http.get(
        _uri('/analytics/regional', {'subject': subject}),
        headers: _headers);
    _throwIfBad(response);
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> itemAnalytics(int examId) async {
    final response = await http.get(_uri('/analytics/exams/$examId/items'),
        headers: _headers);
    _throwIfBad(response);
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> examReports(int examId) async {
    final response = await http.get(_uri('/analytics/exams/$examId/reports'),
        headers: _headers);
    _throwIfBad(response);
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> examAbsentees(int examId) async {
    final response = await http.get(_uri('/analytics/exams/$examId/absentees'),
        headers: _headers);
    _throwIfBad(response);
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> shareLinks(int examId) async {
    final response = await http.post(_uri('/exports/exams/$examId/share'),
        headers: _headers);
    _throwIfBad(response);
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> integrations() async {
    final response =
        await http.get(_uri('/integrations/catalog'), headers: _headers);
    _throwIfBad(response);
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> publishResults(
      {required String platform, int? examId}) async {
    final response = await http.post(
      _uri('/integrations/publish'),
      headers: _headers,
      body: jsonEncode({'platform': platform, 'exam_id': examId}),
    );
    _throwIfBad(response);
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> syncScans(
      List<Map<String, dynamic>> scans) async {
    final response = await http.post(_uri('/sync/scans'),
        headers: _headers, body: jsonEncode(scans));
    _throwIfBad(response);
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Uri omrSheetUrl(int examId, {String language = 'en'}) =>
      _uri('/exports/exams/$examId/omr-sheet', {'language': language});
  Uri pdfReportUrl(int examId) => _uri('/exports/exams/$examId/pdf');
  Uri excelReportUrl(int examId) => _uri('/exports/exams/$examId/excel');
  Uri csvReportUrl(int examId) => _uri('/exports/exams/$examId/csv');

  Future<File> downloadFile(Uri url, String filename) async {
    final response = await http.get(url, headers: _headers);
    _throwIfBad(response);
    final dir = Directory.systemTemp;
    final file = File('${dir.path}${Platform.pathSeparator}$filename');
    await file.writeAsBytes(response.bodyBytes);
    return file;
  }

  String? get token => _token;

  static String _normalizeBaseUrl(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return 'http://10.0.2.2:8000';
    return trimmed.endsWith('/')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
  }

  void _throwIfBad(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return;
    }
    var message = response.body;
    try {
      final body = jsonDecode(response.body);
      if (body is Map && body['detail'] != null) {
        message = body['detail'].toString();
      }
    } catch (_) {
      message = response.body;
    }
    throw ApiException(message, response.statusCode);
  }

  Future<http.Response> _send(Future<http.Response> request) async {
    try {
      return await request.timeout(_requestTimeout);
    } on TimeoutException {
      throw ApiException(
          'Cannot reach server. Start backend on PC and keep phone on same Wi-Fi.',
          0);
    } on SocketException {
      throw ApiException(
          'Cannot reach server. Check Server URL, Wi-Fi, and Windows firewall.',
          0);
    }
  }
}

class ApiException implements Exception {
  ApiException(this.message, this.statusCode);

  final String message;
  final int statusCode;

  @override
  String toString() => message;
}
