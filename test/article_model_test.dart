import 'package:flutter_test/flutter_test.dart';

import 'package:foodprint_mobile/models/article.dart';
import 'package:foodprint_mobile/models/article_comment.dart';

Map<String, dynamic> articleJson([Map<String, dynamic> changes = const {}]) => {
  'id': 7,
  'title': 'How to tell compostable scraps apart',
  'category': 'COMPOSTING',
  'category_label': 'Composting',
  'summary': 'A quick guide.',
  'excerpt': 'A quick guide.',
  'content': 'First paragraph.\n\nSecond paragraph.\n   \nThird.',
  'author': 'sample_org',
  'author_role_label': 'Organization',
  'views': 12,
  'like_count': 3,
  'favorite_count': 1,
  'comment_count': 2,
  'is_liked': true,
  'is_favorited': false,
  'can_manage': true,
  'created_at': '2026-10-12T07:05:00Z',
  'updated_at': '2026-10-12T07:05:20Z',
  ...changes,
};

void main() {
  group('Article.fromJson', () {
    test('reads every field the API sends', () {
      final article = Article.fromJson(articleJson());

      expect(article.id, 7);
      expect(article.category, 'COMPOSTING');
      expect(article.categoryLabel, 'Composting');
      expect(article.author, 'sample_org');
      expect(article.authorRoleLabel, 'Organization');
      expect(article.views, 12);
      expect(article.likeCount, 3);
      expect(article.favoriteCount, 1);
      expect(article.commentCount, 2);
      expect(article.isLiked, isTrue);
      expect(article.isFavorited, isFalse);
      expect(article.canManage, isTrue);
      expect(article.createdAt, DateTime.utc(2026, 10, 12, 7, 5));
    });

    test('splits the content into paragraphs on blank lines', () {
      final article = Article.fromJson(articleJson());
      expect(article.paragraphs, [
        'First paragraph.',
        'Second paragraph.',
        'Third.',
      ]);
    });

    test('a save a few seconds after publishing is not an edit', () {
      expect(Article.fromJson(articleJson()).wasEdited, isFalse);
      final edited = Article.fromJson(
        articleJson({'updated_at': '2026-10-13T09:00:00Z'}),
      );
      expect(edited.wasEdited, isTrue);
    });

    test('guest responses and missing optional fields use safe defaults', () {
      final article = Article.fromJson(
        articleJson({
          'summary': null,
          'author_role_label': null,
          'is_liked': null,
          'can_manage': null,
          'updated_at': null,
        }),
      );
      expect(article.summary, '');
      expect(article.authorRoleLabel, '');
      expect(article.isLiked, isFalse);
      expect(article.canManage, isFalse);
      expect(article.updatedAt, article.createdAt);
    });

    test('every category has a label', () {
      expect(articleCategories.keys, [
        'BASICS',
        'SORTING',
        'COMPOSTING',
        'REDUCING',
        'COMMUNITY',
      ]);
    });
  });

  test('ArticleComment.fromJson reads a comment', () {
    final comment = ArticleComment.fromJson({
      'id': 1,
      'author': 'sample_user',
      'content': 'Can I compost plain cooked rice too?',
      'created_at': '2026-10-12T07:05:00Z',
    });
    expect(comment.author, 'sample_user');
    expect(comment.content, startsWith('Can I compost'));
    expect(comment.createdAt.isUtc, isTrue);
  });
}
