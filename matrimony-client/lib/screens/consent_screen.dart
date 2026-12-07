import 'package:flutter/material.dart';

import '../models/user_role.dart';
import '../services/api_client.dart';
import '../services/app_language.dart';
import '../services/client_store.dart';
import 'login_screen.dart';
import 'main_shell_screen.dart';

class ConsentScreen extends StatefulWidget {
  const ConsentScreen({super.key, required this.role});

  final UserRole role;

  @override
  State<ConsentScreen> createState() => _ConsentScreenState();
}

class _ConsentScreenState extends State<ConsentScreen> {
  bool _loadingLegal = true;
  bool _submitting = false;
  bool _accepted = false;
  int _selectedTab = 0; // 0 = Privacy Policy, 1 = Terms & Conditions
  String? _error;

  String _companyName = 'Padmashali Matrimony';
  String _privacyText = ClientStore.instance.companyPrivacyPolicy;
  String _termsText = ClientStore.instance.companyTerms;

  @override
  void initState() {
    super.initState();
    _loadLegal();
  }

  Future<void> _loadLegal() async {
    try {
      final data = await ClientApiClient.instance.getPublicLegal();
      if (!mounted) return;
      final name = (data['company_name'] ?? '').toString().trim();
      final privacy = (data['privacy_policy'] ?? '').toString().trim();
      final terms = (data['terms_and_conditions'] ?? '').toString().trim();
      setState(() {
        if (name.isNotEmpty) _companyName = name;
        if (privacy.isNotEmpty) _privacyText = privacy;
        if (terms.isNotEmpty) _termsText = terms;
        _loadingLegal = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingLegal = false);
    }
  }

  Future<void> _onAccept() async {
    if (!_accepted || _submitting) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ClientApiClient.instance.acceptTerms();
      if (!mounted) return;
      ClientStore.instance.loadAll(widget.role);
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => MainShellScreen(role: widget.role),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = e.toString();
      });
    }
  }

  Future<void> _onDecline() async {
    if (_submitting) return;
    setState(() => _submitting = true);
    await ClientApiClient.instance.logout();
    ClientStore.instance.clearAll();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeText = _selectedTab == 0 ? _privacyText : _termsText;

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: AppBar(
          automaticallyImplyLeading: false,
          backgroundColor: const Color(0xFFE0F2FE),
          foregroundColor: const Color(0xFF0C4A6E),
          elevation: 0,
          title: Text(tr('Privacy Policy & Terms')),
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE0F2FE),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFBAE6FD)),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.verified_user_outlined,
                              color: Color(0xFF0284C7),
                              size: 22,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Welcome to $_companyName',
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF0C4A6E),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  const Text(
                                    'Please review our Privacy Policy (including OCR biodata processing) and Terms & Conditions before continuing.',
                                    style: TextStyle(
                                      fontSize: 13,
                                      height: 1.4,
                                      color: Color(0xFF0369A1),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _TabPill(
                              label: tr('Privacy Policy'),
                              icon: Icons.privacy_tip_outlined,
                              selected: _selectedTab == 0,
                              onTap: () => setState(() => _selectedTab = 0),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _TabPill(
                              label: tr('Terms & Conditions'),
                              icon: Icons.gavel_rounded,
                              selected: _selectedTab == 1,
                              onTap: () => setState(() => _selectedTab = 1),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: _loadingLegal
                          ? const Center(child: CircularProgressIndicator())
                          : SingleChildScrollView(
                              padding: const EdgeInsets.all(18),
                              child: SelectableText(
                                activeText,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  height: 1.65,
                                  color: Color(0xFF334155),
                                ),
                              ),
                            ),
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(
                      top: BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_error != null) ...[
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text(
                              _error!,
                              style: const TextStyle(
                                color: Color(0xFFDC2626),
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                        InkWell(
                          onTap: _submitting
                              ? null
                              : () => setState(() => _accepted = !_accepted),
                          borderRadius: BorderRadius.circular(10),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Checkbox(
                                value: _accepted,
                                activeColor: const Color(0xFF0284C7),
                                onChanged: _submitting
                                    ? null
                                    : (v) =>
                                        setState(() => _accepted = v ?? false),
                              ),
                              const Expanded(
                                child: Text(
                                  'I confirm I am 18+ years old and agree to the Privacy Policy and Terms & Conditions.',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w500,
                                    color: Color(0xFF0F172A),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: _submitting ? null : _onDecline,
                                style: OutlinedButton.styleFrom(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 14),
                                  side: const BorderSide(
                                      color: Color(0xFFCBD5E1)),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: Text(tr('Decline & Logout')),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 2,
                              child: FilledButton(
                                onPressed: (_accepted && !_submitting)
                                    ? _onAccept
                                    : null,
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFF0284C7),
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: _submitting
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : Text(tr('Accept & Continue')),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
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

class _TabPill extends StatelessWidget {
  const _TabPill({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 12),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF0284C7) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color:
                selected ? const Color(0xFF0284C7) : const Color(0xFFE2E8F0),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 17,
              color: selected ? Colors.white : const Color(0xFF475569),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: selected ? Colors.white : const Color(0xFF334155),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
