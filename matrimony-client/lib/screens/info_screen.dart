import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/user_role.dart';
import '../services/app_language.dart';
import '../services/client_store.dart';
import 'privacy_policy_screen.dart';

class InfoScreen extends StatelessWidget {
  const InfoScreen({
    super.key,
    required this.currentUser,
  });

  final ProfileModel currentUser;

  @override
  Widget build(BuildContext context) {
    final store = ClientStore.instance;
    final contactName = store.companyName.isNotEmpty
        ? store.companyName
        : 'Venkatesh Narayan Donta';
    final contactPhone =
        store.companyPhone.isNotEmpty ? store.companyPhone : '9028724449';
    final contactAddress =
        store.companyAddress.isNotEmpty ? store.companyAddress : 'Solapur';
    final termsText = store.companyTerms;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
          children: [
            // Padmashali Matrimony Contact Card
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE2E8F0)),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0284C7).withValues(alpha: 0.05),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 14),
                    decoration: const BoxDecoration(
                      color: Color(0xFFE0F2FE),
                      borderRadius:
                          BorderRadius.vertical(top: Radius.circular(17)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          tr('Padmashali Matrimony'),
                          style: const TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border:
                                Border.all(color: const Color(0xFFBAE6FD)),
                          ),
                          child: const Text(
                            'v1.0.0',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF0284C7),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      children: [
                        _ContactRow(
                          icon: Icons.person_outline_rounded,
                          label: tr('Name'),
                          value: contactName,
                        ),
                        const Divider(height: 22, color: Color(0xFFE2E8F0)),
                        _ContactRow(
                          icon: Icons.phone_outlined,
                          label: tr('Phone'),
                          value: contactPhone,
                          onTap: () => launchUrl(
                            Uri(scheme: 'tel', path: contactPhone.trim()),
                            mode: LaunchMode.externalApplication,
                          ),
                        ),
                        const Divider(height: 22, color: Color(0xFFE2E8F0)),
                        _ContactRow(
                          icon: Icons.location_on_outlined,
                          label: tr('Address'),
                          value: contactAddress,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Styled Terms & Conditions Card
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE2E8F0)),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0284C7).withValues(alpha: 0.05),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 13),
                    decoration: const BoxDecoration(
                      color: Color(0xFFE0F2FE),
                      borderRadius:
                          BorderRadius.vertical(top: Radius.circular(17)),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.gavel_rounded,
                          size: 19,
                          color: Color(0xFF0284C7),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          tr('Terms & Conditions'),
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(18),
                    child: Text(
                      termsText,
                      style: const TextStyle(
                        fontSize: 13.5,
                        height: 1.6,
                        color: Color(0xFF334155),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Privacy Policy Link Card (opens Google-style Privacy Policy page)
            Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => PrivacyPolicyScreen(
                        userName: currentUser.fullName,
                      ),
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 16,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF0284C7).withValues(alpha: 0.05),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8F0FE),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.privacy_tip_outlined,
                          color: Color(0xFF1A73E8),
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tr('Privacy Policy'),
                              style: const TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'View Privacy Policy for ${currentUser.fullName}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: Color(0xFF1A73E8),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 16,
                        color: Color(0xFF1A73E8),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 30),

            // Made with Bitnology Footer
            Column(
              children: [
                Text(
                  tr('Made with'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF475569),
                  ),
                ),
                const SizedBox(height: 8),
                const Image(
                  image: ExactAssetImage('assets/images/bitnology_logo.png'),
                  height: 64,
                  fit: BoxFit.contain,
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFE0F2FE),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: IconButton(
                        tooltip: 'bitnology01@gmail.com',
                        onPressed: () => launchUrl(
                          Uri(scheme: 'mailto', path: 'bitnology01@gmail.com'),
                          mode: LaunchMode.externalApplication,
                        ),
                        icon: const Icon(
                          Icons.email_outlined,
                          color: Color(0xFF0284C7),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFE0F2FE),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: IconButton(
                        tooltip: 'Visit Website',
                        onPressed: () {
                          final raw =
                              ClientStore.instance.bitnologyWebsiteUrl.trim();
                          final normalized = raw.isEmpty
                              ? 'https://bitnology.in'
                              : (raw.startsWith('http://') ||
                                      raw.startsWith('https://'))
                                  ? raw
                                  : 'https://$raw';
                          launchUrl(
                            Uri.parse(normalized),
                            mode: LaunchMode.externalApplication,
                          );
                        },
                        icon: const Icon(
                          Icons.language_rounded,
                          color: Color(0xFF0284C7),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ContactRow extends StatelessWidget {
  const _ContactRow({
    required this.icon,
    required this.label,
    required this.value,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final row = Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: const Color(0xFFE0F2FE),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            icon,
            size: 18,
            color: const Color(0xFF0284C7),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: Color(0xFF64748B),
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(
                  fontSize: 14.5,
                  color: onTap != null
                      ? const Color(0xFF0284C7)
                      : const Color(0xFF0F172A),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        if (onTap != null)
          const Icon(
            Icons.call_made_rounded,
            size: 16,
            color: Color(0xFF0284C7),
          ),
      ],
    );
    if (onTap == null) return row;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: row,
      ),
    );
  }
}
