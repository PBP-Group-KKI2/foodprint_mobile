import 'package:flutter/material.dart';

import 'package:foodprint_mobile/theme/app_theme.dart';

/// Like / Save pill. Three looks, as in the design system:
/// default (outlined), active (green tint, filled icon) and loading
/// (faded with a spinner while the request is running).
/// Switching between default and active pops the icon, and a new count
/// slides in.
class ReactionButton extends StatelessWidget {
  const ReactionButton({
    super.key,
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.activeLabel,
    required this.active,
    required this.loading,
    required this.onPressed,
    this.count,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final String activeLabel;
  final bool active;
  final bool loading;
  final VoidCallback onPressed;

  /// Shown after the label when set (likes have a count, saves don't).
  final int? count;

  @override
  Widget build(BuildContext context) {
    final foreground = active ? AppColors.green800 : AppColors.ink;
    return Semantics(
      button: true,
      toggled: active,
      child: Opacity(
        opacity: loading ? 0.6 : 1,
        child: Material(
          color: active ? AppColors.green100 : Colors.white,
          shape: StadiumBorder(
            side: BorderSide(
              color: active ? AppColors.green600 : AppColors.line,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            // Ignore taps while the last one is still being sent.
            onTap: loading ? null : onPressed,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (loading)
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    else
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        transitionBuilder: (child, animation) =>
                            ScaleTransition(
                              scale: CurvedAnimation(
                                parent: animation,
                                curve: Curves.easeOutBack,
                              ),
                              child: child,
                            ),
                        child: Icon(
                          active ? activeIcon : icon,
                          key: ValueKey(active),
                          size: 18,
                          color: active ? AppColors.green600 : foreground,
                        ),
                      ),
                    const SizedBox(width: 8),
                    Text(
                      active ? activeLabel : label,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: foreground,
                      ),
                    ),
                    if (count != null) ...[
                      const SizedBox(width: 8),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        transitionBuilder: (child, animation) =>
                            SlideTransition(
                              position: Tween(
                                begin: const Offset(0, 0.5),
                                end: Offset.zero,
                              ).animate(animation),
                              child: FadeTransition(
                                opacity: animation,
                                child: child,
                              ),
                            ),
                        child: Text(
                          '$count',
                          key: ValueKey(count),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: AppColors.inkSoft,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
