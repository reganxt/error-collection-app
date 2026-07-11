class Question {
  final int id;
  final String type;
  final String content;
  final String answer;
  final String? userAnswer;
  final int isCorrect;
  final int? knowledgeNodeId;
  final int? sourceQuestionId;
  final String createdAt;

  Question({
    required this.id,
    required this.type,
    required this.content,
    required this.answer,
    this.userAnswer,
    required this.isCorrect,
    this.knowledgeNodeId,
    this.sourceQuestionId,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'type': type,
        'content': content,
        'answer': answer,
        'user_answer': userAnswer,
        'is_correct': isCorrect,
        'knowledge_node_id': knowledgeNodeId,
        'source_question_id': sourceQuestionId,
        'created_at': createdAt,
      };

  factory Question.fromMap(Map<String, dynamic> map) => Question(
        id: map['id'] as int,
        type: map['type'] as String,
        content: map['content'] as String,
        answer: map['answer'] as String,
        userAnswer: map['user_answer'] as String?,
        isCorrect: map['is_correct'] as int,
        knowledgeNodeId: map['knowledge_node_id'] as int?,
        sourceQuestionId: map['source_question_id'] as int?,
        createdAt: map['created_at'] as String,
      );
}
