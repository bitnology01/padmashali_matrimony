import 'package:flutter/material.dart';

import '../models/admin_models.dart';
import '../theme/app_theme.dart';

String formatDate(DateTime dt) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${dt.day.toString().padLeft(2, '0')} ${months[dt.month - 1]} ${dt.year}';
}

String formatDateTime(DateTime dt) {
  final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
  final amPm = dt.hour >= 12 ? 'PM' : 'AM';
  return '${formatDate(dt)}, ${hour12.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')} $amPm';
}

String paymentModeLabel(PaymentMode mode) {
  switch (mode) {
    case PaymentMode.cash:
      return 'Cash';
    case PaymentMode.upi:
      return 'UPI';
    case PaymentMode.bankTransfer:
      return 'Bank Transfer';
    case PaymentMode.other:
      return 'Other';
  }
}

class StatusBadge extends StatelessWidget {
  final String label;
  final Color color;
  final Color backgroundColor;
  final IconData? icon;

  const StatusBadge({
    super.key,
    required this.label,
    required this.color,
    required this.backgroundColor,
    this.icon,
  });

  factory StatusBadge.account(AccountStatus status) {
    switch (status) {
      case AccountStatus.active:
        return const StatusBadge(
          label: 'Active',
          color: AppColors.success,
          backgroundColor: AppColors.successBg,
        );
      case AccountStatus.suspended:
        return const StatusBadge(
          label: 'Suspended',
          color: AppColors.danger,
          backgroundColor: AppColors.dangerBg,
        );
    }
  }

  factory StatusBadge.subscription(SubscriptionStatus status) {
    switch (status) {
      case SubscriptionStatus.active:
        return const StatusBadge(
          label: 'Sub Active',
          color: AppColors.success,
          backgroundColor: AppColors.successBg,
        );
      case SubscriptionStatus.expiringSoon:
        return const StatusBadge(
          label: 'Expiring Soon',
          color: AppColors.warning,
          backgroundColor: AppColors.warningBg,
        );
      case SubscriptionStatus.expired:
        return const StatusBadge(
          label: 'Expired',
          color: AppColors.danger,
          backgroundColor: AppColors.dangerBg,
        );
    }
  }

  factory StatusBadge.payment(PaymentStatus status) {
    switch (status) {
      case PaymentStatus.paid:
        return const StatusBadge(
          label: 'Paid',
          color: AppColors.success,
          backgroundColor: AppColors.successBg,
        );
      case PaymentStatus.unpaid:
        return const StatusBadge(
          label: 'Unpaid',
          color: AppColors.danger,
          backgroundColor: AppColors.dangerBg,
        );
      case PaymentStatus.partial:
        return const StatusBadge(
          label: 'Partial',
          color: AppColors.warning,
          backgroundColor: AppColors.warningBg,
        );
      case PaymentStatus.refunded:
        return const StatusBadge(
          label: 'Refunded',
          color: AppColors.info,
          backgroundColor: AppColors.infoBg,
        );
    }
  }

  factory StatusBadge.request(MatchRequestStatus status) {
    switch (status) {
      case MatchRequestStatus.pending:
        return const StatusBadge(
          label: 'Pending',
          color: AppColors.warning,
          backgroundColor: AppColors.warningBg,
        );
      case MatchRequestStatus.accepted:
        return const StatusBadge(
          label: 'Accepted',
          color: AppColors.success,
          backgroundColor: AppColors.successBg,
        );
      case MatchRequestStatus.rejected:
        return const StatusBadge(
          label: 'Rejected',
          color: AppColors.danger,
          backgroundColor: AppColors.dangerBg,
        );
      case MatchRequestStatus.cancelled:
        return const StatusBadge(
          label: 'Cancelled',
          color: AppColors.textSecondary,
          backgroundColor: Color(0xFFE5E7EB),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class KpiStatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  const KpiStatCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 145;
            if (compact) {
              return Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, color: color, size: 20),
                    const SizedBox(height: 4),
                    Text(
                      value,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              );
            }
            return Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, color: color, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          value,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class SectionCard extends StatelessWidget {
  final String title;
  final Widget? trailing;
  final Widget child;

  const SectionCard({
    super.key,
    required this.title,
    this.trailing,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                if (trailing != null) trailing!,
              ],
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

class ProfileAvatar extends StatelessWidget {
  final Profile profile;
  final double radius;

  const ProfileAvatar({
    super.key,
    required this.profile,
    this.radius = 22,
  });

  @override
  Widget build(BuildContext context) {
    final isBride = profile.gender == ProfileGender.bride;
    final bg = isBride ? const Color(0xFFE0F2FE) : const Color(0xFFBAE6FD);
    final fg = isBride ? const Color(0xFF0284C7) : const Color(0xFF0369A1);
    final initials = profile.fullName
        .trim()
        .split(RegExp(r'\s+'))
        .take(2)
        .map((e) => e.isNotEmpty ? e[0].toUpperCase() : '')
        .join();

    if (profile.avatarAsset != null) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: bg,
        backgroundImage: AssetImage(profile.avatarAsset!),
      );
    }

    return CircleAvatar(
      radius: radius,
      backgroundColor: bg,
      child: Text(
        initials,
        style: TextStyle(
          color: fg,
          fontWeight: FontWeight.w700,
          fontSize: radius * 0.65,
        ),
      ),
    );
  }
}

class ProfileShowcaseCard extends StatelessWidget {
  final Profile profile;
  final VoidCallback onTap;
  final String actionLabel;
  final VoidCallback? onActionTap;

  const ProfileShowcaseCard({
    super.key,
    required this.profile,
    required this.onTap,
    this.actionLabel = 'Review',
    this.onActionTap,
  });

  String get _shortCity {
    final loc = profile.currentLocation.trim();
    if (loc.isEmpty) return 'India';
    return loc.split(',').first.trim();
  }

  @override
  Widget build(BuildContext context) {
    final isBride = profile.gender == ProfileGender.bride;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      elevation: 2,
      shadowColor: const Color(0xFF0284C7).withValues(alpha: 0.14),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: Colors.white, width: 3),
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFF9CD4F0),
                Color(0xFFC9E8F8),
                Color(0xFFF3FAFE),
                Colors.white,
              ],
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(19),
            child: Stack(
              children: [
                // Full-bleed background portrait visual (no circle icon)
                Positioned.fill(
                  child: profile.avatarAsset != null
                      ? Image.asset(
                          profile.avatarAsset!,
                          fit: BoxFit.cover,
                          alignment: Alignment.topCenter,
                        )
                      : Align(
                          alignment: const Alignment(0, -0.35),
                          child: Icon(
                            isBride
                                ? Icons.person_3_rounded
                                : Icons.person_rounded,
                            size: 165,
                            color: (isBride
                                    ? const Color(0xFF0284C7)
                                    : const Color(0xFF0369A1))
                                .withValues(alpha: 0.28),
                          ),
                        ),
                ),

                // Bottom fade so text & pills stay crisp over background
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: const [0.42, 0.72, 1.0],
                        colors: [
                          Colors.white.withValues(alpha: 0.0),
                          Colors.white.withValues(alpha: 0.85),
                          Colors.white,
                        ],
                      ),
                    ),
                  ),
                ),

                // Bottom info & action pills
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 12,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        profile.fullName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${profile.age} yrs • $_shortCity',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF475569),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class PaginationBar extends StatelessWidget {
  final int currentPage;
  final int totalPages;
  final int totalItems;
  final int startItem;
  final int endItem;
  final ValueChanged<int> onPageChanged;

  const PaginationBar({
    super.key,
    required this.currentPage,
    required this.totalPages,
    required this.totalItems,
    required this.startItem,
    required this.endItem,
    required this.onPageChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              totalItems == 0
                  ? '0 results'
                  : '$startItem–$endItem of $totalItems',
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          _navArrow(
            icon: Icons.chevron_left_rounded,
            enabled: currentPage > 0,
            onTap: () => onPageChanged(currentPage - 1),
          ),
          const SizedBox(width: 6),
          ...List.generate(totalPages, (index) {
            final isActive = index == currentPage;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: isActive ? null : () => onPageChanged(index),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 30,
                  height: 30,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isActive ? AppColors.primary : AppColors.background,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isActive ? AppColors.primary : AppColors.border,
                    ),
                  ),
                  child: Text(
                    '${index + 1}',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: isActive ? Colors.white : AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
            );
          }),
          const SizedBox(width: 6),
          _navArrow(
            icon: Icons.chevron_right_rounded,
            enabled: currentPage < totalPages - 1,
            onTap: () => onPageChanged(currentPage + 1),
          ),
        ],
      ),
    );
  }

  Widget _navArrow({
    required IconData icon,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: enabled ? onTap : null,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: enabled ? Colors.white : AppColors.background,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: enabled
                ? AppColors.border
                : AppColors.border.withValues(alpha: 0.5),
          ),
        ),
        child: Icon(
          icon,
          size: 20,
          color: enabled
              ? AppColors.primary
              : AppColors.textSecondary.withValues(alpha: 0.4),
        ),
      ),
    );
  }
}
