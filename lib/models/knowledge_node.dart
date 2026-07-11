class KnowledgeNode {
  final int id;
  final int? parentId;
  final int subjectId;
  final int? gradeId;
  final String name;
  final String path;

  KnowledgeNode({
    required this.id,
    this.parentId,
    required this.subjectId,
    this.gradeId,
    required this.name,
    required this.path,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'parent_id': parentId,
        'subject_id': subjectId,
        'grade_id': gradeId,
        'name': name,
        'path': path,
      };

  factory KnowledgeNode.fromMap(Map<String, dynamic> map) => KnowledgeNode(
        id: map['id'] as int,
        parentId: map['parent_id'] as int?,
        subjectId: map['subject_id'] as int,
        gradeId: map['grade_id'] as int?,
        name: map['name'] as String,
        path: map['path'] as String,
      );
}
