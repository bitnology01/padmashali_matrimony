import 'package:flutter/material.dart';

import '../models/user_role.dart';
import '../services/app_language.dart';

class ProfileGridCard extends StatelessWidget {
  const ProfileGridCard({
    super.key,
    required this.profile,
    required this.onReviewTap,
    this.statusBadge,
  });

  final ProfileModel profile;
  final VoidCallback onReviewTap;
  final RequestStatus? statusBadge;

  @override
  Widget build(BuildContext context) {
    final city = profile.currentLocation.split(',').first.trim();

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onReviewTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            color: Colors.white,
            border: Border.all(
              color: Colors.white,
              width: 2.5,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0284C7).withValues(alpha: 0.14),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Full-bleed photo background
                if (profile.primaryPhoto != null &&
                    (profile.primaryPhoto!.startsWith('http://') ||
                        profile.primaryPhoto!.startsWith('https://')))
                  Image.network(
                    profile.primaryPhoto!,
                    fit: BoxFit.cover,
                    alignment: Alignment.topCenter,
                    errorBuilder: (_, _, _) => _FallbackAvatarBg(profile: profile),
                  )
                else if (profile.primaryPhoto != null &&
                    profile.primaryPhoto!.startsWith('assets/'))
                  Image.asset(
                    profile.primaryPhoto!,
                    fit: BoxFit.cover,
                    alignment: Alignment.topCenter,
                  )
                else
                  _FallbackAvatarBg(profile: profile),

                // Bottom frosted fade
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 112,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.white.withValues(alpha: 0.0),
                          const Color(0xFFE0F2FE).withValues(alpha: 0.88),
                          const Color(0xFFF0F9FF),
                        ],
                        stops: const [0.0, 0.45, 1.0],
                      ),
                    ),
                  ),
                ),

                // Optional status badge (e.g., Waiting for admin approval)
                if (statusBadge != null)
                  Positioned(
                    top: 10,
                    left: 10,
                    right: 10,
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: statusBadge == RequestStatus.adminPending
                              ? const Color(0xFF1D4ED8).withValues(alpha: 0.92)
                              : statusBadge!.color.withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(999),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.14),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Text(
                          statusBadge == RequestStatus.adminPending
                              ? tr('Waiting for admin approval')
                              : tr(statusBadge!.label),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),

                // Bottom-aligned details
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
                          color: Color(0xFF0F172A),
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        city.isNotEmpty
                            ? '${profile.age} yrs • $city'
                            : '${profile.age} yrs',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF475569),
                          fontSize: 11.5,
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

class _FallbackAvatarBg extends StatelessWidget {
  const _FallbackAvatarBg({required this.profile});

  final ProfileModel profile;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            profile.avatarColor.withValues(alpha: 0.75),
            const Color(0xFFBAE6FD),
            const Color(0xFFF0F9FF),
          ],
          stops: const [0.0, 0.58, 1.0],
        ),
      ),
      child: Align(
        alignment: const Alignment(0, -0.15),
        child: Icon(
          Icons.person,
          size: 132,
          color: Colors.white.withValues(alpha: 0.45),
        ),
      ),
    );
  }
}
