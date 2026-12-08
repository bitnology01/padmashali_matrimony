import 'package:flutter/material.dart';

import '../data/demo_data.dart';
import '../services/api_client.dart';
import '../services/app_language.dart';
import '../theme/app_theme.dart';
import 'admin_shell.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _loading = false;
  String? _error;
  String _serverUrl = ApiClient.instance.baseUrl;

  @override
  void initState() {
    super.initState();
    _initApi();
  }

  Future<void> _initApi() async {
    await ApiClient.instance.init();
    if (mounted) {
      setState(() {
        _serverUrl = ApiClient.instance.baseUrl;
      });
    }
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _configureServerUrl() async {
    final ctrl = TextEditingController(text: _serverUrl);
    final saved = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('Backend Server URL')),
        content: TextField(
          controller: ctrl,
          decoration: InputDecoration(
            labelText: tr('API Base URL'),
            hintText: 'http://127.0.0.1:8000',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(tr('Cancel')),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: Text(tr('Save')),
          ),
        ],
      ),
    );
    if (saved != null && saved.isNotEmpty) {
      await ApiClient.instance.setBaseUrl(saved);
      if (mounted) {
        setState(() {
          _serverUrl = ApiClient.instance.baseUrl;
        });
      }
    }
    ctrl.dispose();
  }

  Future<bool> _promptChangePassword(String currentPassword) async {
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    String? dialogError;
    bool saving = false;

    final changed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(tr('Change Temporary Password')),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  tr('You must set a new password (at least 8 characters) before accessing the Admin Portal.'),
                  style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: newCtrl,
                  obscureText: true,
                  decoration: InputDecoration(labelText: tr('New Password')),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: confirmCtrl,
                  obscureText: true,
                  decoration:
                      InputDecoration(labelText: tr('Confirm Password')),
                ),
                if (dialogError != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    dialogError!,
                    style:
                        const TextStyle(color: AppColors.danger, fontSize: 12.5),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(ctx, false),
              child: Text(tr('Cancel')),
            ),
            ElevatedButton(
              onPressed: saving
                  ? null
                  : () async {
                      final np = newCtrl.text;
                      if (np.length < 8) {
                        setDialogState(() => dialogError =
                            tr('Password must be at least 8 characters.'));
                        return;
                      }
                      if (np != confirmCtrl.text) {
                        setDialogState(
                            () => dialogError = tr('Passwords do not match.'));
                        return;
                      }
                      setDialogState(() {
                        saving = true;
                        dialogError = null;
                      });
                      try {
                        await ApiClient.instance.changePassword(
                          currentPassword: currentPassword,
                          newPassword: np,
                        );
                        if (ctx.mounted) Navigator.pop(ctx, true);
                      } catch (e) {
                        setDialogState(() {
                          saving = false;
                          dialogError = e.toString();
                        });
                      }
                    },
              child: saving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(tr('Update Password')),
            ),
          ],
        ),
      ),
    );
    newCtrl.dispose();
    confirmCtrl.dispose();
    return changed == true;
  }

  Future<void> _submit() async {
    final username = _usernameController.text.trim();
    final password = _passwordController.text;
    if (username.length < 3 || password.length < 4) {
      setState(() {
        _error = tr('Please enter a valid username and password.');
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final resp = await ApiClient.instance.login(
        username: username,
        password: password,
      );

      if (resp['must_change_password'] == true) {
        if (!mounted) return;
        final ok = await _promptChangePassword(password);
        if (!ok) {
          await ApiClient.instance.clearSession();
          if (mounted) {
            setState(() {
              _loading = false;
              _error = tr('Password change is required to continue.');
            });
          }
          return;
        }
      }

      DemoStore.instance.loadAllFromBackend();
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const AdminShell()),
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e.toString();
        });
      }
    }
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
          child: Stack(
            children: [
              // Floating Top-Right Server Settings Button
              Positioned(
                top: 14,
                right: 16,
                child: Material(
                  color: Colors.white,
                  elevation: 3,
                  shadowColor: navyColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: _configureServerUrl,
                    child: Tooltip(
                      message: 'Server URL: $_serverUrl',
                      child: const SizedBox(
                        width: 44,
                        height: 44,
                        child: Icon(
                          Icons.dns_outlined,
                          size: 20,
                          color: navyColor,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 20,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 400),
                    child: Stack(
                      alignment: Alignment.topCenter,
                      children: [
                        // Softly blended Lotus Logo in background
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
                                stops: [0.0, 0.65, 1.0],
                              ).createShader(rect),
                              blendMode: BlendMode.dstIn,
                              child: Opacity(
                                opacity: 0.36,
                                child: Image.asset(
                                  'assets/images/app_logo.png',
                                  height: 250,
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ),
                          ),
                        ),

                        // Foreground Title, Frosted Card & API Footer
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const SizedBox(height: 162),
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
                                  TextField(
                                    controller: _usernameController,
                                    enabled: !_loading,
                                    textInputAction: TextInputAction.next,
                                    decoration: InputDecoration(
                                      hintText: tr('Username'),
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
                                      contentPadding:
                                          const EdgeInsets.symmetric(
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
                                  TextField(
                                    controller: _passwordController,
                                    enabled: !_loading,
                                    obscureText: _obscurePassword,
                                    onSubmitted: (_) => _submit(),
                                    decoration: InputDecoration(
                                      hintText: tr('Password'),
                                      hintStyle: const TextStyle(
                                        color: Color(0xFF64748B),
                                        fontSize: 14.5,
                                      ),
                                      prefixIcon: const Icon(
                                        Icons.lock_outline_rounded,
                                        color: navyColor,
                                        size: 20,
                                      ),
                                      filled: true,
                                      fillColor: Colors.white,
                                      suffixIcon: IconButton(
                                        tooltip: _obscurePassword
                                            ? tr('Show password')
                                            : tr('Hide password'),
                                        icon: Icon(
                                          _obscurePassword
                                              ? Icons.visibility_outlined
                                              : Icons.visibility_off_outlined,
                                          color: navyColor,
                                          size: 20,
                                        ),
                                        onPressed: () {
                                          setState(() {
                                            _obscurePassword =
                                                !_obscurePassword;
                                          });
                                        },
                                      ),
                                      contentPadding:
                                          const EdgeInsets.symmetric(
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
                                  if (_error != null) ...[
                                    const SizedBox(height: 12),
                                    Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: AppColors.dangerBg,
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: AppColors.danger
                                              .withValues(alpha: 0.35),
                                        ),
                                      ),
                                      child: Text(
                                        _error!,
                                        style: const TextStyle(
                                          color: AppColors.danger,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 18),

                                  // Navy Sign In Button with Gold Bottom Accent
                                  Container(
                                    decoration: BoxDecoration(
                                      color: goldColor,
                                      borderRadius: BorderRadius.circular(14),
                                      boxShadow: [
                                        BoxShadow(
                                          color:
                                              navyColor.withValues(alpha: 0.25),
                                          blurRadius: 12,
                                          offset: const Offset(0, 6),
                                        ),
                                      ],
                                    ),
                                    padding: const EdgeInsets.only(bottom: 2.5),
                                    child: SizedBox(
                                      width: double.infinity,
                                      child: FilledButton(
                                        onPressed: _loading ? null : _submit,
                                        style: FilledButton.styleFrom(
                                          backgroundColor: navyColor,
                                          disabledBackgroundColor:
                                              navyColor.withValues(alpha: 0.7),
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 15,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(13),
                                          ),
                                          elevation: 0,
                                        ),
                                        child: _loading
                                            ? const SizedBox(
                                                height: 20,
                                                width: 20,
                                                child:
                                                    CircularProgressIndicator(
                                                  strokeWidth: 2.2,
                                                  color: Colors.white,
                                                ),
                                              )
                                            : Text(
                                                tr('Sign In'),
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
                            const SizedBox(height: 22),
                            Text.rich(
                              TextSpan(
                                children: [
                                  const TextSpan(
                                    text: 'API: ',
                                    style: TextStyle(
                                      color: Color(0xFF64748B),
                                      fontSize: 11.5,
                                    ),
                                  ),
                                  TextSpan(
                                    text: _serverUrl,
                                    style: const TextStyle(
                                      color: navyColor,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
