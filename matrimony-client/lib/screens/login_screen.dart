import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/user_role.dart';
import '../services/api_client.dart';
import '../services/app_language.dart';
import '../services/client_store.dart';
import 'consent_screen.dart';
import 'main_shell_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;
  String? _errorMessage;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    final username = _usernameController.text.trim();
    final password = _passwordController.text;
    if (username.isEmpty || password.isEmpty) {
      setState(() {
        _errorMessage =
            'Please enter both username/phone number and date of birth.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final res = await ClientApiClient.instance.login(
        username: username,
        password: password,
      );
      final roleStr = (res['role'] as String? ?? '').toUpperCase();
      if (roleStr != 'BRIDE' && roleStr != 'GROOM') {
        await ClientApiClient.instance.logout();
        if (!mounted) return;
        setState(() {
          _isLoading = false;
          _errorMessage =
              'This app is for Bride and Groom accounts only.';
        });
        return;
      }

      final role = roleStr == 'GROOM' ? UserRole.groom : UserRole.bride;
      if (!mounted) return;
      setState(() => _isLoading = false);

      if (ClientApiClient.instance.requiresConsent) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => ConsentScreen(role: role),
          ),
        );
      } else {
        ClientStore.instance.loadAll(role);
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => MainShellScreen(role: role),
          ),
        );
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      final lower = e.message.toLowerCase();
      final isAuthError = e.statusCode == 401 ||
          lower.contains('incorrect') ||
          lower.contains('invalid') ||
          lower.contains('password');
      setState(() {
        _isLoading = false;
        _errorMessage = isAuthError
            ? tr('Incorrect username or date of birth (password). Please check and try again.')
            : e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = tr(
            'Cannot connect to the server right now. Please check your internet connection and try again.');
      });
    }
  }

  Future<void> _showServerSettingsDialog() async {
    final controller =
        TextEditingController(text: ClientApiClient.instance.baseUrl);
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Server URL'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Backend Base URL',
            hintText: 'http://127.0.0.1:8000',
          ),
          keyboardType: TextInputType.url,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (saved == true && controller.text.trim().isNotEmpty) {
      await ClientApiClient.instance.setBaseUrl(controller.text.trim());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Server URL updated to ${ClientApiClient.instance.baseUrl}',
            ),
          ),
        );
      }
    }
    controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const navyColor = Color(0xFF1B2778);
    const goldColor = Color(0xFFF59E0B);

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFF6F8FF),
              Color(0xFFEAEFFF),
              Color(0xFFD7DFFE),
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 380),
                child: Stack(
                  alignment: Alignment.topCenter,
                  children: [
                    // Softly blended Couple Illustration in background
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: IgnorePointer(
                        child: ShaderMask(
                          shaderCallback: (rect) => const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.white,
                              Colors.white,
                              Colors.transparent,
                            ],
                            stops: [0.0, 0.58, 1.0],
                          ).createShader(rect),
                          blendMode: BlendMode.dstIn,
                          child: Opacity(
                            opacity: 0.42,
                            child: Image.asset(
                              'assets/images/app_logo.png',
                              height: 290,
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                      ),
                    ),

                    // Foreground Title, Frosted Card & Footer
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(height: 158),
                        Text(
                          tr('Padmashali Matrimony'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 25,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                            color: navyColor,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          width: 68,
                          height: 3,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            gradient: const LinearGradient(
                              colors: [
                                Colors.transparent,
                                goldColor,
                                Colors.transparent,
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 26),

                        // Frosted White Login Card
                        Container(
                          padding: const EdgeInsets.fromLTRB(20, 24, 20, 22),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.94),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.8),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: navyColor.withValues(alpha: 0.12),
                                blurRadius: 28,
                                offset: const Offset(0, 14),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Username
                              TextField(
                                controller: _usernameController,
                                textInputAction: TextInputAction.next,
                                decoration: InputDecoration(
                                  hintText: tr('Phone Number'),
                                  hintStyle: const TextStyle(
                                    color: Color(0xFF64748B),
                                    fontSize: 14.5,
                                  ),
                                  prefixIcon: const Icon(
                                    Icons.person_outline_rounded,
                                    color: navyColor,
                                    size: 20,
                                  ),
                                  filled: true,
                                  fillColor: Colors.white,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 14,
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: const BorderSide(
                                      color: Color(0xFFDCE3F4),
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: const BorderSide(
                                      color: navyColor,
                                      width: 1.5,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),

                              // Password
                              TextField(
                                controller: _passwordController,
                                obscureText: _obscurePassword,
                                inputFormatters: [_DobInputFormatter()],
                                onSubmitted: (_) =>
                                    _isLoading ? null : _handleLogin(),
                                decoration: InputDecoration(
                                  hintText: tr('DD-MM-YYYY'),
                                  hintStyle: const TextStyle(
                                    color: Color(0xFF64748B),
                                    fontSize: 14.5,
                                  ),
                                  prefixIcon: const Icon(
                                    Icons.calendar_today_outlined,
                                    color: navyColor,
                                    size: 20,
                                  ),
                                  filled: true,
                                  fillColor: Colors.white,
                                  suffixIcon: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        tooltip: 'Select Date of Birth',
                                        icon: const Icon(
                                          Icons.date_range_rounded,
                                          color: navyColor,
                                          size: 20,
                                        ),
                                        onPressed: () async {
                                          final picked = await showDatePicker(
                                            context: context,
                                            initialDate: DateTime(1998, 1, 1),
                                            firstDate: DateTime(1950, 1, 1),
                                            lastDate: DateTime.now(),
                                          );
                                          if (picked != null) {
                                            final dd = picked.day
                                                .toString()
                                                .padLeft(2, '0');
                                            final mm = picked.month
                                                .toString()
                                                .padLeft(2, '0');
                                            final yyyy = picked.year.toString();
                                            _passwordController.text =
                                                '$dd-$mm-$yyyy';
                                          }
                                        },
                                      ),
                                      IconButton(
                                        icon: Icon(
                                          _obscurePassword
                                              ? Icons.visibility_outlined
                                              : Icons.visibility_off_outlined,
                                          color: navyColor,
                                          size: 20,
                                        ),
                                        onPressed: () => setState(
                                          () => _obscurePassword =
                                              !_obscurePassword,
                                        ),
                                      ),
                                    ],
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 14,
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: const BorderSide(
                                      color: Color(0xFFDCE3F4),
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: const BorderSide(
                                      color: navyColor,
                                      width: 1.5,
                                    ),
                                  ),
                                ),
                              ),
                              if (_errorMessage != null) ...[
                                const SizedBox(height: 12),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFEF2F2),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: const Color(0xFFFECACA),
                                    ),
                                  ),
                                  child: Text(
                                    _errorMessage!,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: Color(0xFFB91C1C),
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 18),

                              // Navy Continue Button with Gold Bottom Accent
                              Container(
                                decoration: BoxDecoration(
                                  color: goldColor,
                                  borderRadius: BorderRadius.circular(14),
                                  boxShadow: [
                                    BoxShadow(
                                      color: navyColor.withValues(alpha: 0.25),
                                      blurRadius: 12,
                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),
                                padding: const EdgeInsets.only(bottom: 2.5),
                                child: SizedBox(
                                  width: double.infinity,
                                  child: FilledButton(
                                    onPressed:
                                        _isLoading ? null : _handleLogin,
                                    style: FilledButton.styleFrom(
                                      backgroundColor: navyColor,
                                      disabledBackgroundColor:
                                          navyColor.withValues(alpha: 0.7),
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 15,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(13),
                                      ),
                                      elevation: 0,
                                    ),
                                    child: _isLoading
                                        ? const SizedBox(
                                            height: 20,
                                            width: 20,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2.2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : Text(
                                            tr('Continue'),
                                            style: const TextStyle(
                                              fontSize: 15.5,
                                              fontWeight: FontWeight.w700,
                                              letterSpacing: 0.2,
                                            ),
                                          ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        Text(
                          tr('Need access? Contact support.'),
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: Color(0xFF64748B),
                          ),
                        ),
                        const SizedBox(height: 6),
                      ],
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

class _DobInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    // Only auto-format as DD-MM-YYYY when the user is entering digits/dashes.
    if (text.isEmpty || !RegExp(r'^[\d-]+$').hasMatch(text)) {
      return newValue;
    }

    final digits = text.replaceAll('-', '');
    final clamped = digits.length > 8 ? digits.substring(0, 8) : digits;
    final buf = StringBuffer();
    for (int i = 0; i < clamped.length; i++) {
      if (i == 2 || i == 4) {
        buf.write('-');
      }
      buf.write(clamped[i]);
    }
    final formatted = buf.toString();
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
