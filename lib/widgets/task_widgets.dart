import 'package:material_ui/material_ui.dart';

import 'package:foodprint_mobile/models/collection_task.dart';
import 'package:foodprint_mobile/screens/login_page.dart';
import 'package:foodprint_mobile/services/api_service.dart';
import 'package:foodprint_mobile/services/auth_service.dart';
import 'package:foodprint_mobile/theme/app_theme.dart';
import 'package:foodprint_mobile/widgets/state_views.dart';

/// Coloured status pill, same colours as .td-status on the website.
class TaskStatusChip extends StatelessWidget {
  const TaskStatusChip({super.key, required this.status, required this.label});

  final String status;
  final String label;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (status) {
      CollectionTask.inProgress => (
        const Color(0xFFE3ECF7),
        const Color(0xFF2D5487),
      ),
      CollectionTask.closed => (AppColors.green100, AppColors.green700),
      _ => (const Color(0xFFFBEFD6), const Color(0xFF8A5D0E)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: foreground,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// The small severity dot in front of each report, like .rp-dot on the website.
class SeverityDot extends StatelessWidget {
  const SeverityDot({super.key, required this.severity});

  final String severity;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: switch (severity) {
          'HIGH' => AppColors.severityHigh,
          'MEDIUM' => AppColors.severityMedium,
          _ => AppColors.severityLow,
        },
      ),
    );
  }
}

/// Page heading with a subtitle, like .rp-title / .rp-subtitle.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.trailing,
  });

  final String title;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            color: AppColors.green800,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(subtitle, style: const TextStyle(color: AppColors.inkSoft)),
        if (trailing != null) ...[const SizedBox(height: 8), trailing!],
      ],
    );
  }
}

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Opens the sign-in page. Returns true once someone signed in.
Future<bool> signInForTasks(BuildContext context) async {
  final signedIn = await Navigator.push<bool>(
    context,
    MaterialPageRoute(builder: (context) => const LoginPage()),
  );
  return signedIn == true;
}

/// Error state for Task Dispatch pages.
///
/// When the token stopped working (ApiService then forgets it), it offers to
/// sign in again. When the user is signed in but not allowed (403), it shows
/// the server's reason instead of asking for a sign-in that wouldn't help.
class TaskErrorView extends StatelessWidget {
  const TaskErrorView({
    super.key,
    required this.error,
    required this.onRetry,
    this.onSignedIn,
  });

  final Object error;
  final VoidCallback onRetry;

  /// Called after signing in again; defaults to [onRetry].
  final VoidCallback? onSignedIn;

  @override
  Widget build(BuildContext context) {
    final error = this.error;
    if (error is ApiException && error.needsLogin) {
      if (!AuthService.isLoggedIn) {
        return MessageView(
          icon: Icons.lock_outline,
          title: 'Sign in again',
          message: 'Your sign-in has expired. Sign in to continue.',
          action: FilledButton.icon(
            onPressed: () async {
              if (await signInForTasks(context)) (onSignedIn ?? onRetry)();
            },
            icon: const Icon(Icons.login),
            label: const Text('Sign in'),
          ),
        );
      }
      return MessageView(
        icon: Icons.block_outlined,
        title: 'Not allowed',
        message: error.message,
        action: OutlinedButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh),
          label: const Text('Try again'),
        ),
      );
    }
    return ErrorView(error: error, onRetry: onRetry);
  }
}
