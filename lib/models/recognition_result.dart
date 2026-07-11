class RecognitionResult {
  final String questionText;
  final String correctAnswer;
  final String? studentAnswer;
  final bool isCorrect;
  final String? knowledgePoint;

  RecognitionResult({
    required this.questionText,
    required this.correctAnswer,
    this.studentAnswer,
    required this.isCorrect,
    this.knowledgePoint,
  });

  factory RecognitionResult.fromJson(Map<String, dynamic> json) {
    return RecognitionResult(
      questionText: json['question_text'] as String,
      correctAnswer: json['correct_answer'] as String,
      studentAnswer: json['student_answer'] as String?,
      isCorrect: json['is_correct'] as bool,
      knowledgePoint: json['knowledge_point'] as String?,
    );
  }
}
