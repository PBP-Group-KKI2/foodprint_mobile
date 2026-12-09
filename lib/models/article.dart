/// The article topics, in the same order as `Article.Category` in Django.
/// The key is what the API expects in `category`; the value is shown to people.
const Map<String, String> articleCategories = {
  'BASICS': 'Food waste basics',
  'SORTING': 'Sorting & separation',
  'COMPOSTING': 'Composting',
  'REDUCING': 'Reducing waste at home',
  'COMMUNITY': 'Community & policy',
};

/// Plain-text paragraphs; authors separate them with a blank line.
List<String> splitParagraphs(String text) => text
    .split(RegExp(r'\n\s*\n'))
    .map((paragraph) => paragraph.trim())
    .where((paragraph) => paragraph.isNotEmpty)
    .toList();

/// One Educational Hub article, as sent by `/api/v1/learn/articles/`.
class Article {
  const Article({
    required this.id,
    required this.title,
    required this.category,
    required this.categoryLabel,
    required this.summary,
    required this.excerpt,
    required this.content,
    required this.author,
    required this.authorRoleLabel,
    required this.views,
    required this.likeCount,
    required this.favoriteCount,
    required this.commentCount,
    required this.isLiked,
    required this.isFavorited,
    required this.canManage,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final String title;

  /// API value such as `COMPOSTING`; see [articleCategories].
  final String category;
  final String categoryLabel;

  /// Optional short summary written by the author (may be empty).
  final String summary;

  /// The summary, or the start of the content when there is no summary.
  final String excerpt;
  final String content;
  final String author;

  /// The author's role on FoodPrint, e.g. "Organization".
  final String authorRoleLabel;
  final int views;
  final int likeCount;
  final int favoriteCount;
  final int commentCount;

  /// Whether the signed-in user liked / saved this article (false for guests).
  final bool isLiked;
  final bool isFavorited;

  /// True for the author and for staff: they may edit or delete it.
  final bool canManage;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// True when the author changed the article after publishing it.
  bool get wasEdited => updatedAt.difference(createdAt).inMinutes >= 1;

  /// This article as it will look once a Like (or Save) tap goes through.
  /// Used to update the screen straight away, before the server answers.
  Article withToggled({required bool like}) {
    if (!like) return copyWith(isFavorited: !isFavorited);
    return copyWith(
      isLiked: !isLiked,
      likeCount: isLiked ? likeCount - 1 : likeCount + 1,
    );
  }

  Article copyWith({
    int? likeCount,
    int? commentCount,
    bool? isLiked,
    bool? isFavorited,
  }) => Article(
    id: id,
    title: title,
    category: category,
    categoryLabel: categoryLabel,
    summary: summary,
    excerpt: excerpt,
    content: content,
    author: author,
    authorRoleLabel: authorRoleLabel,
    views: views,
    likeCount: likeCount ?? this.likeCount,
    favoriteCount: favoriteCount,
    commentCount: commentCount ?? this.commentCount,
    isLiked: isLiked ?? this.isLiked,
    isFavorited: isFavorited ?? this.isFavorited,
    canManage: canManage,
    createdAt: createdAt,
    updatedAt: updatedAt,
  );

  /// Plain-text paragraphs; authors separate them with a blank line.
  List<String> get paragraphs => splitParagraphs(content);

  factory Article.fromJson(Map<String, dynamic> json) {
    final createdAt = DateTime.parse(json['created_at'] as String);
    return Article(
      id: json['id'] as int,
      title: json['title'] as String,
      category: json['category'] as String? ?? '',
      categoryLabel: json['category_label'] as String? ?? '',
      summary: json['summary'] as String? ?? '',
      excerpt: json['excerpt'] as String? ?? '',
      content: json['content'] as String? ?? '',
      author: json['author'] as String? ?? '',
      authorRoleLabel: json['author_role_label'] as String? ?? '',
      views: json['views'] as int? ?? 0,
      likeCount: json['like_count'] as int? ?? 0,
      favoriteCount: json['favorite_count'] as int? ?? 0,
      commentCount: json['comment_count'] as int? ?? 0,
      isLiked: json['is_liked'] as bool? ?? false,
      isFavorited: json['is_favorited'] as bool? ?? false,
      canManage: json['can_manage'] as bool? ?? false,
      createdAt: createdAt,
      updatedAt: json['updated_at'] == null
          ? createdAt
          : DateTime.parse(json['updated_at'] as String),
    );
  }
}
