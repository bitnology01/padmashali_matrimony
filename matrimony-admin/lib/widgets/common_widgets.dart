import 'dart:ui';

import 'package:flutter/material.dart';

import '../models/admin_models.dart';
import '../services/app_language.dart';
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
      case AccountStatus.deactivated:
        return const StatusBadge(
          label: 'Deactivated',
          color: AppColors.textSecondary,
          backgroundColor: AppColors.border,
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
      case MatchRequestStatus.adminPending:
        return const StatusBadge(
          label: 'Admin Review',
          color: AppColors.primary,
          backgroundColor: AppColors.primaryContainer,
        );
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
            tr(label),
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
                    tr(title),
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

    if (profile.primaryImageUrl != null) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: bg,
        backgroundImage: NetworkImage(profile.primaryImageUrl!),
        onBackgroundImageError: (_, _) {},
      );
    }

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
    final loc = profile.city.trim().isNotEmpty
        ? profile.city.trim()
        : profile.nativePlace.trim();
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: profile.primaryImageUrl != null
                      ? Image.network(
                          profile.primaryImageUrl!,
                          fit: BoxFit.cover,
                          alignment: Alignment.topCenter,
                          loadingBuilder: (context, child, loadingProgress) {
                            if (loadingProgress == null) return child;
                            return const SkySkeletonBox(borderRadius: 0);
                          },
                          errorBuilder: (_, __, ___) => Center(
                            child: Icon(
                              isBride
                                  ? Icons.person_3_rounded
                                  : Icons.person_rounded,
                              size: 110,
                              color: (isBride
                                      ? const Color(0xFF0284C7)
                                      : const Color(0xFF0369A1))
                                  .withValues(alpha: 0.28),
                            ),
                          ),
                        )
                      : profile.avatarAsset != null
                          ? Image.asset(
                              profile.avatarAsset!,
                              fit: BoxFit.cover,
                              alignment: Alignment.topCenter,
                            )
                          : Center(
                              child: Icon(
                                isBride
                                    ? Icons.person_3_rounded
                                    : Icons.person_rounded,
                                size: 110,
                                color: (isBride
                                        ? const Color(0xFF0284C7)
                                        : const Color(0xFF0369A1))
                                    .withValues(alpha: 0.28),
                              ),
                            ),
                ),
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        profile.fullName,
                        softWrap: true,
                        style: const TextStyle(
                          fontSize: 15,
                          height: 1.2,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${profile.age} ${tr('yrs')} • $_shortCity',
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

  List<int?> _visiblePageTokens() {
    if (totalPages <= 5) {
      return List<int?>.generate(totalPages, (i) => i);
    }
    final tokens = <int?>[0];
    final start = (currentPage - 1).clamp(1, totalPages - 3);
    final end = (currentPage + 1).clamp(2, totalPages - 2);
    if (start > 1) tokens.add(null); // ellipsis
    for (int i = start; i <= end; i++) {
      tokens.add(i);
    }
    if (end < totalPages - 2) tokens.add(null); // ellipsis
    tokens.add(totalPages - 1);
    return tokens;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = _visiblePageTokens();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _navArrow(
            icon: Icons.chevron_left_rounded,
            enabled: currentPage > 0,
            onTap: () => onPageChanged(currentPage - 1),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: tokens.map((index) {
                  if (index == null) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6),
                      child: Text(
                        '...',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                          letterSpacing: 1.5,
                        ),
                      ),
                    );
                  }
                  final isActive = index == currentPage;
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(6),
                      onTap: isActive ? null : () => onPageChanged(index),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        constraints:
                            const BoxConstraints(minWidth: 32, minHeight: 32),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isActive
                              ? AppColors.primary
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '${index + 1}',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight:
                                isActive ? FontWeight.w700 : FontWeight.w600,
                            color: isActive
                                ? Colors.white
                                : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(width: 8),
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
      borderRadius: BorderRadius.circular(6),
      onTap: enabled ? onTap : null,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: enabled ? const Color(0xFFF1F5F9) : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Icon(
          icon,
          size: 20,
          color: enabled
              ? AppColors.textSecondary
              : AppColors.textSecondary.withValues(alpha: 0.4),
        ),
      ),
    );
  }
}

class NumberedFormCard extends StatelessWidget {
  final int number;
  final String title;
  final Widget child;

  const NumberedFormCard({
    super.key,
    required this.number,
    required this.title,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '$number',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                tr(title),
                style: const TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class LabeledField extends StatelessWidget {
  final String label;
  final bool isRequired;
  final String? optionalText;
  final Widget child;

  const LabeledField({
    super.key,
    required this.label,
    this.isRequired = false,
    this.optionalText,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: TextSpan(
            text: tr(label),
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
            children: [
              if (isRequired)
                const TextSpan(
                  text: ' *',
                  style: TextStyle(color: AppColors.primary),
                ),
              if (optionalText != null)
                TextSpan(
                  text: ' ${tr(optionalText!)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w400,
                    color: AppColors.textSecondary,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        child,
      ],
    );
  }
}

class SkySegmentedToggle<T> extends StatelessWidget {
  final T value;
  final List<({T value, String label})> options;
  final ValueChanged<T> onChanged;

  const SkySegmentedToggle({
    super.key,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.primaryContainer.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: options.map((opt) {
          final selected = opt.value == value;
          return Expanded(
            child: Semantics(
              button: true,
              selected: selected,
              label: opt.label,
              child: GestureDetector(
                onTap: () => onChanged(opt.value),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(vertical: 11),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: selected
                      ? [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.12),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Text(
                  tr(opt.label),
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color:
                        selected ? AppColors.primary : AppColors.textSecondary,
                  ),
                ),
              ),
            ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class SkyChoiceChips extends StatelessWidget {
  final List<String> options;
  final String value;
  final ValueChanged<String> onChanged;

  const SkyChoiceChips({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: options.map((opt) {
        final selected = opt.toLowerCase() == value.toLowerCase();
        return InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: () => onChanged(opt),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: selected ? AppColors.primary : Colors.white,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: selected ? AppColors.primary : AppColors.border,
              ),
            ),
            child: Text(
              tr(opt),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : AppColors.textPrimary,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

InputDecoration skyInputDecoration(String hint, {Widget? suffixIcon}) {
  return InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 13.5),
    filled: true,
    fillColor: Colors.white,
    suffixIcon: suffixIcon,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
    ),
  );
}

class SkyCounterField extends StatelessWidget {
  final int value;
  final ValueChanged<int> onChanged;

  const SkyCounterField({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: value > 0 ? () => onChanged(value - 1) : null,
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AppColors.primaryContainer.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.remove_rounded,
                  size: 18, color: AppColors.primary),
            ),
          ),
          Text(
            '$value',
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: value < 20 ? () => onChanged(value + 1) : null,
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AppColors.primaryContainer.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.add_rounded,
                  size: 18, color: AppColors.primary),
            ),
          ),
        ],
      ),
    );
  }
}

Future<DateTime?> showSkyBirthDatePicker({
  required BuildContext context,
  required DateTime initialDate,
  int firstYear = 1970,
  int lastYear = 2008,
}) {
  return showDialog<DateTime>(
    context: context,
    builder: (_) => _SkyYearMonthDayDialog(
      initialDate: initialDate,
      firstYear: firstYear,
      lastYear: lastYear,
    ),
  );
}

class _SkyYearMonthDayDialog extends StatefulWidget {
  final DateTime initialDate;
  final int firstYear;
  final int lastYear;

  const _SkyYearMonthDayDialog({
    required this.initialDate,
    required this.firstYear,
    required this.lastYear,
  });

  @override
  State<_SkyYearMonthDayDialog> createState() => _SkyYearMonthDayDialogState();
}

class _SkyYearMonthDayDialogState extends State<_SkyYearMonthDayDialog> {
  // 0 = Year, 1 = Month, 2 = Day
  int _step = 0;
  late int _year = widget.initialDate.year.clamp(widget.firstYear, widget.lastYear);
  late int _month = widget.initialDate.month;
  late int _day = widget.initialDate.day;

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  static const _weekdays = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

  @override
  Widget build(BuildContext context) {
    final stepTitles = [
      tr('Select Year'),
      tr('Select Month'),
      tr('Select Date'),
    ];
    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: AppColors.border),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Sky-blue header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
              decoration: const BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.vertical(top: Radius.circular(23)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    stepTitles[_step],
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: Colors.white.withValues(alpha: 0.9),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      _headerChip(
                        label: '$_year',
                        active: _step == 0,
                        onTap: () => setState(() => _step = 0),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 6),
                        child: Text('/', style: TextStyle(color: Colors.white70)),
                      ),
                      _headerChip(
                        label: _months[_month - 1],
                        active: _step == 1,
                        onTap: () => setState(() => _step = 1),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 6),
                        child: Text('/', style: TextStyle(color: Colors.white70)),
                      ),
                      _headerChip(
                        label: '$_day'.padLeft(2, '0'),
                        active: _step == 2,
                        onTap: () => setState(() => _step = 2),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                height: 290,
                child: _step == 0
                    ? _buildYearGrid()
                    : _step == 1
                        ? _buildMonthGrid()
                        : _buildDayGrid(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (_step > 0)
                    TextButton.icon(
                      onPressed: () => setState(() => _step--),
                      icon: const Icon(Icons.chevron_left_rounded, size: 18),
                      label: Text(tr('Back')),
                    )
                  else
                    const SizedBox.shrink(),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(tr('Cancel')),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _headerChip({
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: active ? Colors.white : Colors.white.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: active ? AppColors.primary : Colors.white,
          ),
        ),
      ),
    );
  }

  Widget _buildYearGrid() {
    final years = List.generate(
      widget.lastYear - widget.firstYear + 1,
      (i) => widget.lastYear - i,
    );
    return GridView.builder(
      itemCount: years.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 1.75,
      ),
      itemBuilder: (_, i) {
        final y = years[i];
        final selected = y == _year;
        return InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => setState(() {
            _year = y;
            _step = 1;
          }),
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? AppColors.primary : AppColors.background,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? AppColors.primary : AppColors.border,
              ),
            ),
            child: Text(
              '$y',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : AppColors.textPrimary,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildMonthGrid() {
    return GridView.builder(
      itemCount: 12,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1.7,
      ),
      itemBuilder: (_, i) {
        final m = i + 1;
        final selected = m == _month;
        return InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => setState(() {
            _month = m;
            final maxDays = DateTime(_year, _month + 1, 0).day;
            if (_day > maxDays) _day = maxDays;
            _step = 2;
          }),
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? AppColors.primary : AppColors.background,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected ? AppColors.primary : AppColors.border,
              ),
            ),
            child: Text(
              _months[i],
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : AppColors.textPrimary,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildDayGrid() {
    final daysInMonth = DateTime(_year, _month + 1, 0).day;
    final firstWeekday = DateTime(_year, _month, 1).weekday % 7; // 0=Sun..6=Sat
    final totalCells = firstWeekday + daysInMonth;

    return Column(
      children: [
        Row(
          children: _weekdays
              .map(
                (w) => Expanded(
                  child: Center(
                    child: Text(
                      w,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: GridView.builder(
            itemCount: totalCells,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
            ),
            itemBuilder: (_, idx) {
              if (idx < firstWeekday) return const SizedBox.shrink();
              final d = idx - firstWeekday + 1;
              final selected = d == _day;
              return InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: () {
                  Navigator.of(context).pop(DateTime(_year, _month, d));
                },
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected ? AppColors.primary : Colors.transparent,
                    shape: BoxShape.circle,
                    border: selected
                        ? null
                        : Border.all(
                            color: AppColors.border.withValues(alpha: 0.6)),
                  ),
                  child: Text(
                    '$d',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: selected ? Colors.white : AppColors.textPrimary,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class SkyBlurLoadingOverlay extends StatelessWidget {
  final String message;

  const SkyBlurLoadingOverlay({
    super.key,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: AbsorbPointer(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
          child: Container(
            color: Colors.black.withValues(alpha: 0.28),
            alignment: Alignment.center,
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppColors.border),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.16),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(
                      width: 42,
                      height: 42,
                      child: CircularProgressIndicator(
                        strokeWidth: 3.5,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      message,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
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

Future<T> runWithSkyBlurLoader<T>({
  required BuildContext context,
  required String message,
  required Future<T> Function() task,
}) async {
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierColor: Colors.transparent,
    builder: (_) => PopScope(
      canPop: false,
      child: Material(
        type: MaterialType.transparency,
        child: Stack(
          children: [SkyBlurLoadingOverlay(message: message)],
        ),
      ),
    ),
  );
  try {
    return await task();
  } finally {
    if (context.mounted) {
      Navigator.of(context, rootNavigator: true).pop();
    }
  }
}

class SkyPillActionsRow extends StatelessWidget {
  final VoidCallback? onBack;
  final String backLabel;
  final VoidCallback? onNext;
  final String nextLabel;
  final IconData nextIcon;

  const SkyPillActionsRow({
    super.key,
    this.onBack,
    this.backLabel = 'Back',
    required this.onNext,
    required this.nextLabel,
    this.nextIcon = Icons.arrow_forward_rounded,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (onBack != null) ...[
          Expanded(
            flex: 1,
            child: SizedBox(
              height: 50,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.textPrimary,
                  side: const BorderSide(color: AppColors.border),
                  shape: const StadiumBorder(),
                ),
                onPressed: onBack,
                child: Text(
                  tr(backLabel),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
        ],
        Expanded(
          flex: 2,
          child: SizedBox(
            height: 50,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: const StadiumBorder(),
                elevation: 0,
              ),
              onPressed: onNext,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      tr(nextLabel),
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(nextIcon, size: 18),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class SkySkeletonBox extends StatefulWidget {
  final double? width;
  final double? height;
  final double borderRadius;

  const SkySkeletonBox({
    super.key,
    this.width,
    this.height,
    this.borderRadius = 12,
  });

  @override
  State<SkySkeletonBox> createState() => _SkySkeletonBoxState();
}

class _SkySkeletonBoxState extends State<SkySkeletonBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final color = Color.lerp(
          AppColors.primaryContainer.withValues(alpha: 0.45),
          const Color(0xFFE2EFF7),
          _controller.value,
        )!;
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(widget.borderRadius),
          ),
        );
      },
    );
  }
}

class ProfileShowcaseSkeletonCard extends StatelessWidget {
  const ProfileShowcaseSkeletonCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      padding: const EdgeInsets.all(10),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: SkySkeletonBox(
              width: double.infinity,
              borderRadius: 16,
            ),
          ),
          SizedBox(height: 10),
          SkySkeletonBox(width: 110, height: 14, borderRadius: 8),
          SizedBox(height: 6),
          SkySkeletonBox(width: 75, height: 11, borderRadius: 8),
          SizedBox(height: 8),
          Row(
            children: [
              SkySkeletonBox(width: 54, height: 20, borderRadius: 999),
              SizedBox(width: 6),
              SkySkeletonBox(width: 48, height: 20, borderRadius: 999),
            ],
          ),
        ],
      ),
    );
  }
}
