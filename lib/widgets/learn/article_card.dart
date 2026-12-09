import 'package:flutter/material.dart';

import 'package:foodprint_mobile/models/article.dart';
import 'package:foodprint_mobile/theme/app_theme.dart';
import 'package:foodprint_mobile/theme/learn_theme.dart';
import 'package:foodprint_mobile/utils/date_format.dart';
import 'package:foodprint_mobile/widgets/learn/learn_badges.dart';

/// "1 like", "3 comments".
String plural(int count, String word) => '$count $word${count == 1 ? '' : 's'}';

/// The title flies from the card to the article page (a Hero animation).
Object articleTitleHeroTag(int id) => 'article-title-$id';

/// The article title as a Hero. Material keeps the text style intact while
/// it is in flight between the two pages.
class ArticleTitleHero extends StatelessWidget {
  const ArticleTitleHero({
    super.key,
    required this.article,
    required this.style,
  });

  final Article article;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return Hero(
      tag: articleTitleHeroTag(article.id),
      child: Material(
        type: MaterialType.transparency,
        child: Text(article.title, style: style),
      ),
    );
  }
}

/// One article in the list, like the card on the website.
class ArticleCard extends StatelessWidget {
  const ArticleCard({super.key, required this.article, required this.onTap});

  final Article article;
  final VoidCallback onTap;

  static const _shape = RoundedRectangleBorder(
    side: BorderSide(color: AppColors.line),
    borderRadius: BorderRadius.all(Radius.circular(18)),
  );

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: _shape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(child: LearnBadge(article.categoryLabel)),
                  if (article.isFavorited)
                    const Text(
                      'Saved',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.green700,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              ArticleTitleHero(article: article, style: LearnText.cardTitle),
              const SizedBox(height: 8),
              Text(
                article.excerpt,
                style: LearnText.small,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 12),
              const Divider(),
              const SizedBox(height: 12),
              AuthorLine(author: article.author, role: article.authorRoleLabel),
              const SizedBox(height: 4),
              Text(
                '${formatDate(article.createdAt)} · '
                '${plural(article.likeCount, 'like')} · '
                '${plural(article.commentCount, 'comment')}',
                style: LearnText.caption,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
