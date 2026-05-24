class AppUser {
  AppUser({
    required this.id,
    required this.email,
    required this.fullName,
    required this.role,
    this.schoolId,
  });

  final int id;
  final String email;
  final String fullName;
  final String role;
  final int? schoolId;

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: json['id'] as int,
      email: json['email'] as String,
      fullName: json['full_name'] as String,
      role: json['role'] as String,
      schoolId: json['school_id'] as int?,
    );
  }
}

class Question {
  Question({
    required this.id,
    required this.subject,
    required this.topic,
    required this.grade,
    required this.text,
    required this.options,
    required this.correctOption,
    required this.difficulty,
    this.chapter,
    this.method,
    this.concept,
    this.estimatedSolveTimeSec = 60,
  });

  final int id;
  final String subject;
  final String topic;
  final int grade;
  final String? chapter;
  final String text;
  final List<String> options;
  final String correctOption;
  final String difficulty;
  final String? method;
  final String? concept;
  final int estimatedSolveTimeSec;

  factory Question.fromJson(Map<String, dynamic> json) {
    return Question(
      id: json['id'] as int? ?? 0,
      subject: json['subject'] as String,
      topic: json['topic'] as String,
      grade: json['grade'] as int,
      chapter: json['chapter'] as String?,
      text: json['text'] as String,
      options: List<String>.from(json['options'] as List),
      correctOption: json['correct_option'] as String,
      difficulty: json['difficulty'] as String? ?? 'medium',
      method: json['method'] as String?,
      concept: json['concept'] as String?,
      estimatedSolveTimeSec: json['estimated_solve_time_sec'] as int? ?? 60,
    );
  }
}

class Exam {
  Exam({
    required this.id,
    required this.title,
    required this.subject,
    required this.topic,
    required this.grade,
    required this.difficulty,
    required this.totalQuestions,
    required this.optionsCount,
    required this.sheetMode,
    required this.numericDigits,
    required this.durationMinutes,
    required this.status,
    required this.questions,
    required this.answerKey,
  });

  final int id;
  final String title;
  final String subject;
  final String topic;
  final int grade;
  final String difficulty;
  final int totalQuestions;
  final int optionsCount;
  final String sheetMode;
  final int numericDigits;
  final int durationMinutes;
  final String status;
  final List<Question> questions;
  final Map<String, String> answerKey;

  factory Exam.fromJson(Map<String, dynamic> json) {
    return Exam(
      id: json['id'] as int,
      title: json['title'] as String,
      subject: json['subject'] as String,
      topic: json['topic'] as String,
      grade: json['grade'] as int,
      difficulty: json['difficulty'] as String,
      totalQuestions: json['total_questions'] as int,
      optionsCount: json['options_count'] as int,
      sheetMode: json['sheet_mode'] as String? ?? 'mcq',
      numericDigits: json['numeric_digits'] as int? ?? 6,
      durationMinutes: json['duration_minutes'] as int,
      status: json['status'] as String,
      questions: (json['questions'] as List? ?? [])
          .map((item) => Question.fromJson(item))
          .toList(),
      answerKey: Map<String, String>.from(json['answer_key'] as Map? ?? {}),
    );
  }
}

class ClassGroup {
  ClassGroup({
    required this.id,
    required this.schoolId,
    required this.grade,
    required this.name,
    required this.academicYear,
    required this.studentCount,
  });

  final int id;
  final int schoolId;
  final int grade;
  final String name;
  final String academicYear;
  final int studentCount;

  factory ClassGroup.fromJson(Map<String, dynamic> json) {
    return ClassGroup(
      id: json['id'] as int,
      schoolId: json['school_id'] as int? ?? 1,
      grade: json['grade'] as int,
      name: json['name'] as String,
      academicYear: json['academic_year'] as String? ?? '2026',
      studentCount: json['student_count'] as int? ?? 0,
    );
  }
}

class Student {
  Student({
    required this.id,
    required this.rollNumber,
    required this.name,
    required this.classId,
  });

  final int id;
  final String rollNumber;
  final String name;
  final int classId;

  factory Student.fromJson(Map<String, dynamic> json) {
    return Student(
      id: json['id'] as int,
      rollNumber: json['roll_number'].toString(),
      name: json['name'] as String,
      classId: json['class_id'] as int? ?? 0,
    );
  }
}

class ScanResult {
  ScanResult({
    required this.resultId,
    required this.scannedPaperId,
    required this.score,
    required this.total,
    required this.percentage,
    required this.correctAnswers,
    required this.wrongAnswers,
    required this.skippedAnswers,
    required this.answers,
    required this.topicAnalysis,
    required this.solvingTimeAnalysis,
    required this.confidence,
    required this.aiRecommendations,
    this.rollNumber,
    this.offline = false,
  });

  final int resultId;
  final int scannedPaperId;
  final String? rollNumber;
  final double score;
  final int total;
  final double percentage;
  final int correctAnswers;
  final int wrongAnswers;
  final int skippedAnswers;
  final Map<String, dynamic> answers;
  final Map<String, dynamic> topicAnalysis;
  final Map<String, dynamic> solvingTimeAnalysis;
  final double confidence;
  final List<String> aiRecommendations;
  final bool offline;

  factory ScanResult.fromJson(Map<String, dynamic> json) {
    return ScanResult(
      resultId: json['result_id'] as int? ?? 0,
      scannedPaperId: json['scanned_paper_id'] as int? ?? 0,
      rollNumber: json['roll_number'] as String?,
      score: (json['score'] as num).toDouble(),
      total: json['total'] as int,
      percentage: (json['percentage'] as num).toDouble(),
      correctAnswers: json['correct_answers'] as int,
      wrongAnswers: json['wrong_answers'] as int,
      skippedAnswers: json['skipped_answers'] as int,
      answers: Map<String, dynamic>.from(json['answers'] as Map),
      topicAnalysis: Map<String, dynamic>.from(json['topic_analysis'] as Map),
      solvingTimeAnalysis:
          Map<String, dynamic>.from(json['solving_time_analysis'] as Map),
      confidence: (json['confidence'] as num).toDouble(),
      aiRecommendations:
          List<String>.from(json['ai_recommendations'] as List? ?? []),
    );
  }
}

class AnalyticsSummary {
  AnalyticsSummary({
    required this.averageScore,
    required this.scanCount,
    required this.weakStudents,
    required this.strugglingStudents,
    required this.studentRankings,
    required this.weakTopics,
    required this.hardestQuestions,
    required this.slowestQuestions,
    required this.aiAlerts,
  });

  final double averageScore;
  final int scanCount;
  final List<Map<String, dynamic>> weakStudents;
  final List<Map<String, dynamic>> strugglingStudents;
  final List<Map<String, dynamic>> studentRankings;
  final List<Map<String, dynamic>> weakTopics;
  final List<Map<String, dynamic>> hardestQuestions;
  final List<Map<String, dynamic>> slowestQuestions;
  final List<String> aiAlerts;

  factory AnalyticsSummary.fromJson(Map<String, dynamic> json) {
    List<Map<String, dynamic>> listOfMaps(String key) =>
        (json[key] as List? ?? [])
            .map((item) => Map<String, dynamic>.from(item as Map))
            .toList();
    return AnalyticsSummary(
      averageScore: (json['average_score'] as num).toDouble(),
      scanCount: json['scan_count'] as int,
      weakStudents: listOfMaps('weak_students'),
      strugglingStudents: listOfMaps('struggling_students'),
      studentRankings: listOfMaps('student_rankings'),
      weakTopics: listOfMaps('weak_topics'),
      hardestQuestions: listOfMaps('hardest_questions'),
      slowestQuestions: listOfMaps('slowest_questions'),
      aiAlerts: List<String>.from(json['ai_alerts'] as List? ?? []),
    );
  }
}
