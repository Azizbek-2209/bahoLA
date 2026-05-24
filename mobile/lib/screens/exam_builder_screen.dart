import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/auth_service.dart';

class ExamBuilderScreen extends StatefulWidget {
  const ExamBuilderScreen({super.key});

  static const route = '/exam-builder';

  @override
  State<ExamBuilderScreen> createState() => _ExamBuilderScreenState();
}

class _ExamBuilderScreenState extends State<ExamBuilderScreen> {
  static const _subjects = [
    'Mathematics',
    'Science',
    'Physics',
    'Chemistry',
    'Biology',
    'English',
    'History',
    'Computer Science',
  ];

  static const _topicsBySubject = {
    'Science': ['Plants', 'Animals', 'Matter', 'Weather', 'Earth and Space'],
    'Physics': ['Motion', 'Forces', 'Electricity', 'Waves', 'Energy'],
    'Chemistry': [
      'Atomic Structure',
      'Acids and Bases',
      'Chemical Reactions',
      'Periodic Table'
    ],
    'Biology': ['Cells', 'Human Body', 'Genetics', 'Ecosystems'],
    'English': ['Grammar', 'Reading Comprehension', 'Vocabulary', 'Writing'],
    'History': [
      'Ancient Civilizations',
      'World Wars',
      'Silk Road',
      'Modern History'
    ],
    'Computer Science': [
      'Algorithms',
      'Python Basics',
      'Databases',
      'Networks'
    ],
  };

  final _title = TextEditingController();
  var _grade = 8.0;
  var _count = 20.0;
  var _numericDigits = 6.0;
  var _subject = 'Mathematics';
  var _topic = 'Linear Equations';
  var _difficulty = 'mixed';
  var _sheetMode = 'mcq';
  bool _loading = false;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final subjects = _subjectsFor(_grade.round());
    if (!subjects.contains(_subject)) {
      _subject = subjects.first;
    }
    final topics = _topicsFor(_subject, _grade.round());
    if (!topics.contains(_topic)) {
      _topic = topics.first;
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Create AI Exam')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Grade ${_grade.round()}',
              style: Theme.of(context).textTheme.labelLarge),
          Slider(
              value: _grade,
              min: 1,
              max: 12,
              divisions: 11,
              label: '${_grade.round()}',
              onChanged: _setGrade),
          DropdownButtonFormField<String>(
            initialValue: _subject,
            decoration: const InputDecoration(labelText: 'Subject'),
            items: [
              for (final subject in subjects)
                DropdownMenuItem(value: subject, child: Text(subject)),
            ],
            onChanged: (value) {
              if (value == null) return;
              setState(() {
                _subject = value;
                _topic = _topicsFor(value, _grade.round()).first;
              });
            },
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  key: ValueKey('$_subject-${_grade.round()}'),
                  initialValue: _topic,
                  decoration: const InputDecoration(labelText: 'Topic'),
                  items: [
                    for (final topic in topics)
                      DropdownMenuItem(value: topic, child: Text(topic)),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _topic = value);
                  },
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                tooltip: 'Random topic',
                onPressed: _randomTopic,
                icon: const Icon(Icons.shuffle_outlined),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text('${_count.round()} questions',
              style: Theme.of(context).textTheme.labelLarge),
          Slider(
              value: _count,
              min: 5,
              max: 100,
              divisions: 19,
              label: '${_count.round()}',
              onChanged: (value) => setState(() => _count = value)),
          const SizedBox(height: 12),
          TextField(
              controller: _title,
              decoration: InputDecoration(
                  labelText: 'Exam title',
                  hintText: 'Grade ${_grade.round()} $_subject - $_topic')),
          const SizedBox(height: 18),
          Card(
            child: ListTile(
              leading: const Icon(Icons.format_list_bulleted_outlined),
              title: const Text('Answer options'),
              subtitle: Text(_sheetMode == 'true_false'
                  ? 'True and False bubbles'
                  : _sheetMode == 'hybrid'
                      ? '15 A-E questions + 5 True/False'
                      : 'A, B, C, D, E only'),
              trailing: Text(_sheetMode == 'true_false' ? '2' : '5',
                  style: Theme.of(context).textTheme.titleLarge),
            ),
          ),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'mcq', label: Text('MCQ')),
              ButtonSegment(value: 'true_false', label: Text('True/False')),
              ButtonSegment(value: 'hybrid', label: Text('15+5 Demo')),
              ButtonSegment(value: 'matrix', label: Text('Matrix')),
              ButtonSegment(value: 'numeric', label: Text('Numeric')),
            ],
            selected: {_sheetMode},
            onSelectionChanged: (value) => setState(() {
              _sheetMode = value.first;
              if (_sheetMode == 'hybrid') _count = 20;
            }),
          ),
          if (_sheetMode == 'numeric') ...[
            const SizedBox(height: 12),
            Text('${_numericDigits.round()} digit numeric answer',
                style: Theme.of(context).textTheme.labelLarge),
            Slider(
              value: _numericDigits,
              min: 1,
              max: 9,
              divisions: 8,
              label: '${_numericDigits.round()}',
              onChanged: (value) => setState(() => _numericDigits = value),
            ),
          ],
          const SizedBox(height: 12),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'easy', label: Text('Easy')),
              ButtonSegment(value: 'mixed', label: Text('Mixed')),
              ButtonSegment(value: 'hard', label: Text('Hard')),
            ],
            selected: {_difficulty},
            onSelectionChanged: (value) =>
                setState(() => _difficulty = value.first),
          ),
          const SizedBox(height: 22),
          FilledButton.icon(
            onPressed: _loading ? null : _create,
            icon: _loading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.auto_awesome),
            label: const Text('Generate Exam'),
          ),
        ],
      ),
    );
  }

  void _randomTopic() {
    final random = Random();
    final grade = 1 + random.nextInt(12);
    final subjects = _subjectsFor(grade);
    final subject = subjects[random.nextInt(subjects.length)];
    final topics = _topicsFor(subject, grade);
    setState(() {
      _grade = grade.toDouble();
      _subject = subject;
      _topic = topics[random.nextInt(topics.length)];
    });
  }

  void _setGrade(double value) {
    setState(() {
      _grade = value;
      final subjects = _subjectsFor(_grade.round());
      if (!subjects.contains(_subject)) {
        _subject = subjects.first;
      }
      final topics = _topicsFor(_subject, _grade.round());
      if (!topics.contains(_topic)) _topic = topics.first;
    });
  }

  List<String> _topicsFor(String subject, int grade) {
    if (subject == 'Science') {
      if (grade <= 2) {
        return const [
          'Living and Nonliving Things',
          'Plants Around Us',
          'Animals and Habitats',
          'Weather and Seasons',
          'Healthy Habits',
        ];
      }
      if (grade <= 4) {
        return const [
          'Plants and Photosynthesis',
          'Animal Life Cycles',
          'Matter and Materials',
          'Earth and Space',
          'Simple Machines',
        ];
      }
      return const [
        'Cells and Organisms',
        'Forces and Motion',
        'Energy Transfer',
        'Mixtures and Solutions',
        'Ecosystems',
      ];
    }
    if (subject == 'English') {
      if (grade <= 2) {
        return const [
          'Phonics',
          'Sight Words',
          'Simple Sentences',
          'Picture Reading',
          'Basic Grammar',
        ];
      }
      if (grade <= 6) {
        return const [
          'Reading Comprehension',
          'Parts of Speech',
          'Vocabulary in Context',
          'Paragraph Writing',
          'Punctuation',
        ];
      }
      return const [
        'Inference and Evidence',
        'Essay Structure',
        'Advanced Grammar',
        'Literary Devices',
        'Academic Vocabulary',
      ];
    }
    if (subject == 'History' && grade <= 6) {
      return const [
        'Local History',
        'Ancient Civilizations',
        'Silk Road',
        'Famous Leaders',
        'Maps and Timelines',
      ];
    }
    if (subject == 'Computer Science' && grade <= 6) {
      return const [
        'Digital Safety',
        'Keyboard Skills',
        'Sequencing',
        'Block Coding',
        'Data Basics',
      ];
    }
    if (subject != 'Mathematics') return _topicsBySubject[subject]!;
    if (grade <= 2) {
      return const [
        'Counting and Place Value',
        'Addition and Subtraction',
        'Shapes and Patterns',
        'Money and Time',
        'Measurement Basics',
      ];
    }
    if (grade <= 4) {
      return const [
        'Multiplication and Division',
        'Fractions',
        'Perimeter and Area',
        'Decimals',
        'Data and Graphs',
      ];
    }
    if (grade <= 6) {
      return const [
        'Ratios and Proportions',
        'Percentages',
        'Integers',
        'Coordinate Plane',
        'Volume and Surface Area',
      ];
    }
    if (grade <= 8) {
      return const [
        'Linear Equations',
        'Systems of Equations',
        'Pythagorean Theorem',
        'Probability',
        'Functions and Graphs',
      ];
    }
    if (grade <= 10) {
      return const [
        'Quadratic Equations',
        'Trigonometry',
        'Polynomials',
        'Statistics',
        'Circle Geometry',
      ];
    }
    return const [
      'Limits',
      'Derivatives',
      'Integrals',
      'Vectors',
      'Combinatorics',
    ];
  }

  List<String> _subjectsFor(int grade) {
    if (grade <= 4) {
      return const ['Mathematics', 'Science', 'English'];
    }
    if (grade <= 6) {
      return const [
        'Mathematics',
        'Science',
        'English',
        'History',
        'Computer Science'
      ];
    }
    return _subjects;
  }

  Future<void> _create() async {
    setState(() => _loading = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final exam = await context.read<AppSession>().api.createExamFromAi(
            title: _title.text.trim().isEmpty
                ? 'Grade ${_grade.round()} $_subject - $_topic'
                : _title.text.trim(),
            subject: _subject,
            topic: _topic,
            grade: _grade.round(),
            totalQuestions: _sheetMode == 'hybrid' ? 20 : _count.round(),
            difficulty: _difficulty,
            optionsCount: _sheetMode == 'true_false' ? 2 : 5,
            sheetMode: _sheetMode,
            numericDigits: _numericDigits.round(),
          );
      messenger.showSnackBar(SnackBar(content: Text('Created ${exam.title}')));
      if (mounted) Navigator.of(context).pop(exam);
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
}
