// Settings-style grouped list, shared by Home, Profile and Settings.
// In plain words: the white box of menu rows used in Home, Profile and
// Settings.
import 'package:flutter/material.dart';

import '../core/colors.dart';

// White bordered card that stacks rows with hairline dividers between them.
class ListGroup extends StatelessWidget {
  const ListGroup({super.key, required this.children});

  // Usually ListRow widgets; dividers are added between them here, so a
  // caller never adds its own.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: AppColors.border),
            children[i],
          ],
        ],
      ),
    );
  }
}

// One row in a ListGroup: outline icon, title, subtitle and a trailing widget.
// Shows a chevron when tappable and no trailing widget is given.
class ListRow extends StatelessWidget {
  const ListRow({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.color = AppColors.textDark,
  });

  final IconData icon;
  final String title;

  // Optional second line under the title.
  final String? subtitle;

  // Replaces the chevron, for example a switch or a count badge.
  final Widget? trailing;

  // Null makes the row non-tappable and hides the chevron.
  final VoidCallback? onTap;

  // Icon and title color, e.g. errorRed for Sign out.
  final Color color;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        child: Row(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: color,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null)
              trailing!
            else if (onTap != null)
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textMuted,
                size: 20,
              ),
          ],
        ),
      ),
    );
  }
}
