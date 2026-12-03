import 'package:flutter/material.dart';

import '../models/user_role.dart';
import '../services/client_store.dart';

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

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
      children: [
        // Top Padmashali Matrimony Card (Name, Phone, Address only)
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFFE0F2FE),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Padmashali Matrimony',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'Version 1.0.0',
                style: TextStyle(
                  fontSize: 12.5,
                  color: Color(0xFF475569),
                ),
              ),
              const SizedBox(height: 18),
              _ContactRow(
                icon: Icons.person_outline_rounded,
                label: 'Name',
                value: contactName,
              ),
              const SizedBox(height: 12),
              _ContactRow(
                icon: Icons.phone_outlined,
                label: 'Phone',
                value: contactPhone,
              ),
              const SizedBox(height: 12),
              _ContactRow(
                icon: Icons.location_on_outlined,
                label: 'Address',
                value: contactAddress,
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Styled Terms & Conditions Card
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: const Color(0xFF0284C7).withValues(alpha: 0.28),
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0284C7).withValues(alpha: 0.06),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: const BoxDecoration(
                  color: Color(0xFFE0F2FE),
                  borderRadius:
                      BorderRadius.vertical(top: Radius.circular(17)),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.gavel_rounded,
                      size: 20,
                      color: Color(0xFF0C4A6E),
                    ),
                    SizedBox(width: 10),
                    Text(
                      'Terms & Conditions',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  termsText,
                  style: const TextStyle(
                    fontSize: 13.5,
                    height: 1.55,
                    color: Color(0xFF334155),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        const Column(
          children: [
            Text(
              'Made with',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
                color: Color(0xFF475569),
              ),
            ),
            SizedBox(height: 6),
            Image(
              image: ExactAssetImage('assets/images/bitnology_logo.png'),
              height: 36,
              fit: BoxFit.contain,
            ),
          ],
        ),
      ],
    );
  }
}

class _ContactRow extends StatelessWidget {
  const _ContactRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          icon,
          size: 18,
          color: const Color(0xFF0C4A6E),
        ),
        const SizedBox(width: 12),
        Text(
          '$label: ',
          style: const TextStyle(
            fontSize: 13.5,
            color: Color(0xFF475569),
            fontWeight: FontWeight.w500,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 13.5,
              color: Color(0xFF0F172A),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
