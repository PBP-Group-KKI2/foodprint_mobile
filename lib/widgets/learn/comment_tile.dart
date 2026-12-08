import 'package:material_ui/material_ui.dart';

import 'package:foodprint_mobile/models/article_comment.dart';
import 'package:foodprint_mobile/theme/app_theme.dart';
import 'package:foodprint_mobile/theme/learn_theme.dart';
import 'package:foodprint_mobile/utils/date_format.dart';

/// "just now" for a comment posted in the last minute,
/// otherwise "12 Oct 2026, 14:05".
String commentTime(DateTime createdAt, {DateTime? now}) {
  final age = (now ?? DateTime.now()).difference(createdAt);
  if (age.inMinutes < 1) return 'just now';
  final local = createdAt.toLocal();
  String two(int value) => value.toString().padLeft(2, '0');
  return '${formatDate(local)}, ${two(local.hour)}:${two(local.minute)}';
}

/// One comment in a grey box. [isAuthor] marks the article's author.
class CommentTile extends StatelessWidget {
  const CommentTile({super.key, required this.comment, this.isAuthor = false});

  final ArticleComment comment;
  final bool isAuthor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.all(Radius.circular(10)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                comment.author,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
              if (isAuthor)
                const Text(
                  'Author',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.green600,
                  ),
                ),
              Text(
                commentTime(comment.createdAt),
                style: const TextStyle(
                  fontSize: 12,
                  color: LearnColors.inkMute,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            comment.content,
            style: const TextStyle(
              fontSize: 14,
              height: 1.6,
              color: AppColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}
