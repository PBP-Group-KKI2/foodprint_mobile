import 'package:material_ui/material_ui.dart';

import 'package:foodprint_mobile/models/article.dart';
import 'package:foodprint_mobile/theme/app_theme.dart';
import 'package:foodprint_mobile/theme/learn_theme.dart';
import 'package:foodprint_mobile/utils/date_format.dart';
import 'package:foodprint_mobile/widgets/learn/learn_badges.dart';

/// "1 like", "3 comments".
String plural(int count, String word) => '$count $word${count == 1 ? '' : 's'}';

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
              Text(article.title, style: LearnText.cardTitle),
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
