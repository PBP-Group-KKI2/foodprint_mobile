/// A comment on an article, as sent by `/api/v1/learn/articles/<id>/comments/`.
class ArticleComment {
  const ArticleComment({
    required this.id,
    required this.author,
    required this.content,
    required this.createdAt,
  });

  final int id;
  final String author;
  final String content;
  final DateTime createdAt;

  factory ArticleComment.fromJson(Map<String, dynamic> json) => ArticleComment(
    id: json['id'] as int,
    author: json['author'] as String? ?? '',
    content: json['content'] as String? ?? '',
    createdAt: DateTime.parse(json['created_at'] as String),
  );
}
