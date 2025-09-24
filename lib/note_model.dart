// lib/note_model.dart
class Note {
  final String id;       // $id Appwrite
  final String title;
  final String content;

  Note({
    required this.id,
    required this.title,
    required this.content,
  });

  factory Note.fromMap(Map<String, dynamic> map) {
    return Note(
      id: map[r'$id'] as String,
      title: (map['title'] ?? '') as String,
      content: (map['content'] ?? '') as String,
    );
  }

  Map<String, dynamic> toMap() => {
        'title': title,
        'content': content,
      };

  Note copyWith({String? title, String? content}) {
    return Note(
      id: id,
      title: title ?? this.title,
      content: content ?? this.content,
    );
  }
}