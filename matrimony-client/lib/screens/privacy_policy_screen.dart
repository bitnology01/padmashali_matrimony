import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/api_client.dart';
import '../services/app_language.dart';
import '../services/client_store.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({
    super.key,
    required this.userName,
  });

  final String userName;

  static const Color _gBlue = Color(0xFF1A73E8);
  static const Color _gText = Color(0xFF202124);
  static const Color _gBody = Color(0xFF3C4043);
  static const Color _gMuted = Color(0xFF5F6368);
  static const Color _gBorder = Color(0xFFDADCE0);
  static const Color _gSurface = Color(0xFFF8F9FA);

  String _sanitizePolicyText(String raw, String companyName) {
    var text = raw.trim();
    final trimmedCompany = companyName.trim();
    if (trimmedCompany.isNotEmpty && trimmedCompany != 'Padmashali Matrimony') {
      text = text.replaceAll(trimmedCompany, 'Padmashali Matrimony');
    }
    return text;
  }

  List<_PolicySection> _parseSections(String rawText) {
    final blocks = rawText
        .split('\n\n')
        .map((b) => b.trim())
        .where((b) => b.isNotEmpty)
        .toList();

    final sections = <_PolicySection>[];
    for (final block in blocks) {
      final lines = block
          .split('\n')
          .map((l) => l.trim())
          .where((l) => l.isNotEmpty)
          .toList();
      if (lines.isEmpty) continue;
      final first = lines.first;
      if (first.startsWith('Privacy Policy') && lines.length == 1) {
        continue;
      }
      final isNumbered =
          RegExp(r'^\d+\.\s+').hasMatch(first) && lines.length > 1;
      if (isNumbered) {
        sections.add(_PolicySection(
          heading: first,
          lines: lines.sublist(1),
        ));
      } else {
        sections.add(_PolicySection(
          heading: null,
          lines: lines,
        ));
      }
    }
    return sections;
  }

  @override
  Widget build(BuildContext context) {
    final store = ClientStore.instance;
    final cleanUserName =
        userName.trim().isNotEmpty ? userName.trim() : 'Valued Member';
    final initial = cleanUserName[0].toUpperCase();
    final policyText =
        _sanitizePolicyText(store.companyPrivacyPolicy, store.companyName);
    final sections = _parseSections(policyText);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: _gText,
        elevation: 0,
        scrolledUnderElevation: 1,
        surfaceTintColor: Colors.white,
        titleSpacing: 0,
        title: Row(
          children: [
            Container(
              width: 9,
              height: 9,
              decoration: const BoxDecoration(
                color: _gBlue,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            const Flexible(
              child: Text(
                'Padmashali Matrimony',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: _gText,
                  letterSpacing: -0.2,
                ),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: tr('Open in Browser'),
            icon: const Icon(Icons.open_in_new_rounded, color: _gBlue),
            onPressed: () {
              final base = ClientApiClient.instance.baseUrl.replaceAll(
                RegExp(r'/+$'),
                '',
              );
              final url = Uri.parse(
                '$base/privacy-policy?user=${Uri.encodeComponent(cleanUserName)}',
              );
              launchUrl(url, mode: LaunchMode.externalApplication);
            },
          ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: _gBorder),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              // Google-style Hero Header
              Container(
                width: double.infinity,
                color: _gSurface,
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Signed-in User Pill
                    Container(
                      padding: const EdgeInsets.fromLTRB(6, 5, 14, 5),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: _gBorder),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircleAvatar(
                            radius: 13,
                            backgroundColor: _gBlue,
                            child: Text(
                              initial,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text.rich(
                              TextSpan(
                                children: [
                                  const TextSpan(
                                    text: 'Prepared for ',
                                    style: TextStyle(color: _gMuted),
                                  ),
                                  TextSpan(
                                    text: cleanUserName,
                                    style: const TextStyle(
                                      color: _gText,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'PRIVACY & TERMS',
                      style: TextStyle(
                        color: _gBlue,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      tr('Privacy Policy'),
                      style: const TextStyle(
                        color: _gText,
                        fontSize: 28,
                        fontWeight: FontWeight.w500,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      "When you use Padmashali Matrimony, you're trusting us with your information. We understand this is a big responsibility and work hard to protect your data.",
                      style: TextStyle(
                        color: _gMuted,
                        fontSize: 14.5,
                        height: 1.55,
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: _gBorder),

              // Policy Sections
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (int i = 0; i < sections.length; i++) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (sections[i].heading != null) ...[
                              Text(
                                sections[i].heading!,
                                style: const TextStyle(
                                  color: _gText,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: -0.2,
                                ),
                              ),
                              const SizedBox(height: 10),
                            ],
                            for (final line in sections[i].lines)
                              if (line.startsWith('- '))
                                Padding(
                                  padding:
                                      const EdgeInsets.only(left: 8, bottom: 8),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Padding(
                                        padding:
                                            EdgeInsets.only(top: 7, right: 10),
                                        child: Icon(
                                          Icons.circle,
                                          size: 5,
                                          color: _gBlue,
                                        ),
                                      ),
                                      Expanded(
                                        child: Text(
                                          line.substring(2).trim(),
                                          style: const TextStyle(
                                            color: _gBody,
                                            fontSize: 14.5,
                                            height: 1.6,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              else
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: Text(
                                    line,
                                    style: const TextStyle(
                                      color: _gBody,
                                      fontSize: 14.5,
                                      height: 1.6,
                                    ),
                                  ),
                                ),
                          ],
                        ),
                      ),
                      if (i < sections.length - 1)
                        const Divider(height: 1, color: Color(0xFFF1F3F4)),
                    ],
                    const Divider(height: 1, color: _gBorder),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          '© Padmashali Matrimony',
                          style: TextStyle(color: _gMuted, fontSize: 13),
                        ),
                        Text(
                          cleanUserName,
                          style: const TextStyle(
                            color: _gBlue,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PolicySection {
  const _PolicySection({
    required this.heading,
    required this.lines,
  });

  final String? heading;
  final List<String> lines;
}
