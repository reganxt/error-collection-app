class Subject {
  final int id;
  final String name;
  final String icon;

  Subject({required this.id, required this.name, required this.icon});

  Map<String, dynamic> toMap() => {'id': id, 'name': name, 'icon': icon};

  factory Subject.fromMap(Map<String, dynamic> map) => Subject(
        id: map['id'] as int,
        name: map['name'] as String,
        icon: map['icon'] as String,
      );
}
