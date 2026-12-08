import 'package:material_ui/material_ui.dart';

import 'package:foodprint_mobile/theme/app_theme.dart';

/// Small rounded label, e.g. the article topic or the author's role.
class LearnBadge extends StatelessWidget {
  const LearnBadge(
    this.text, {
    super.key,
    this.background = AppColors.green100,
    this.small = false,
  });

  /// Role pill next to an author name ("Organization").
  const LearnBadge.role(String text, {Key? key})
    : this(text, key: key, background: AppColors.surface, small: true);

  final String text;
  final Color background;
  final bool small;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: small ? 8 : 12,
        vertical: small ? 2 : 4,
      ),
      decoration: ShapeDecoration(
        color: background,
        shape: const StadiumBorder(),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppColors.green700,
        ),
      ),
    );
  }
}

/// "Section Label": a green dot followed by the section name.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: const BoxDecoration(
            color: AppColors.green600,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          text,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppColors.green800,
          ),
        ),
      ],
    );
  }
}

/// "By author [Role]".
class AuthorLine extends StatelessWidget {
  const AuthorLine({
    super.key,
    required this.author,
    required this.role,
    this.prefix = '',
  });

  final String author;
  final String role;

  /// Text before the name, e.g. "By ".
  final String prefix;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 4,
      children: [
        Text.rich(
          TextSpan(
            children: [
              if (prefix.isNotEmpty)
                TextSpan(
                  text: prefix,
                  style: const TextStyle(color: AppColors.inkSoft),
                ),
              TextSpan(
                text: author,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
          ),
          style: const TextStyle(fontSize: 14, color: AppColors.ink),
        ),
        if (role.isNotEmpty) LearnBadge.role(role),
      ],
    );
  }
}
