import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../data/seed_data.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class LoginScreen extends StatefulWidget {
  final AppState state;
  const LoginScreen({super.key, required this.state});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _userCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _userCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit([String? u, String? p]) async {
    final username = (u ?? _userCtrl.text).trim();
    final password = p ?? _passCtrl.text;
    if (username.isEmpty || password.isEmpty) {
      setState(() => _error = widget.state.s.loginMissingError);
      return;
    }
    setState(() => _error = null);
    final ok = await widget.state.login(username, password);
    if (!ok && mounted) {
      setState(() => _error = widget.state.s.loginInvalidError);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state.s;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Soft airy Rayalaseema fodder landscape background (matching reference Login)
          Positioned.fill(
            child: IgnorePointer(
              child: Image.asset(
                'assets/images/login_bg.jpg',
                fit: BoxFit.cover,
                alignment: Alignment.bottomCenter,
                errorBuilder: (_, _, _) => Container(color: AppColors.background),
              ),
            ),
          ),
          // Subtle readability veil over center
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.white.withValues(alpha: 0.78),
                      Colors.white.withValues(alpha: 0.62),
                      Colors.white.withValues(alpha: 0.10),
                    ],
                    stops: const [0.0, 0.55, 1.0],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                // Top language switch row
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Semantics(
                        button: true,
                        excludeSemantics: true,
                        label: widget.state.lang.name == 'en'
                            ? 'Switch language to Telugu'
                            : 'Switch language to English',
                        child: TextButton.icon(
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.navy,
                            backgroundColor: Colors.white.withValues(alpha: 0.9),
                            minimumSize: const Size(48, 48),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(999),
                              side: const BorderSide(color: AppColors.borderSubtle),
                            ),
                          ),
                          onPressed: widget.state.toggleLanguage,
                          icon: const Icon(Icons.language_rounded, size: 17),
                          label: Text(
                            widget.state.lang.name == 'en' ? 'తెలుగు' : 'English',
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Official Sri Sathya Sai District Emblem & Logo
                            Center(
                              child: Semantics(
                                image: true,
                                label: 'Sri Sathya Sai District official logo',
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.92),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: AppColors.borderSubtle),
                                  ),
                                  child: Image.asset(
                                    'assets/images/sss_district_logo.jpg',
                                    height: 82,
                                    fit: BoxFit.contain,
                                    errorBuilder: (_, _, _) => const Text(
                                      'SSS District',
                                      style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.navy,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),

                            // Bold two-tone RSK-FMIS wordmark (scales cleanly on 320px/2x font)
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    s.wordmarkLead,
                                    style: const TextStyle(
                                      fontSize: 32,
                                      fontWeight: FontWeight.w900,
                                      color: AppColors.navy,
                                      letterSpacing: -0.8,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.all(5),
                                    margin: const EdgeInsets.only(right: 3),
                                    decoration: BoxDecoration(
                                      color: AppColors.orangeSoft,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: const Icon(
                                      Icons.eco_rounded,
                                      size: 24,
                                      color: AppColors.orangeAction,
                                    ),
                                  ),
                                  Text(
                                    s.wordmarkTail,
                                    style: const TextStyle(
                                      fontSize: 32,
                                      fontWeight: FontWeight.w900,
                                      color: AppColors.orangeAction,
                                      letterSpacing: -0.8,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              s.districtSubtitle,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              s.tagline.toUpperCase(),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textSecondary,
                                letterSpacing: 1.0,
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Floating Sign-in Card
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.96),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: AppColors.borderSubtle),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.navy.withValues(alpha: 0.10),
                                    blurRadius: 24,
                                    offset: const Offset(0, 10),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  PilotBanner(text: s.pilotBanner),
                                  const SizedBox(height: 14),
                                  _IconFieldLabel(
                                    icon: Icons.person_outline_rounded,
                                    text: s.username,
                                  ),
                                  const SizedBox(height: 6),
                                  Semantics(
                                    label: s.username,
                                    textField: true,
                                    child: TextField(
                                      controller: _userCtrl,
                                      textInputAction: TextInputAction.next,
                                      autofillHints: const [AutofillHints.username],
                                      decoration: const InputDecoration(
                                        hintText: 'admin',
                                        isDense: true,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  _IconFieldLabel(
                                    icon: Icons.lock_outline_rounded,
                                    text: s.password,
                                  ),
                                  const SizedBox(height: 6),
                                  Semantics(
                                    label: s.password,
                                    textField: true,
                                    child: TextField(
                                      controller: _passCtrl,
                                      obscureText: _obscure,
                                      textInputAction: TextInputAction.done,
                                      onSubmitted: (_) => _submit(),
                                      autofillHints: const [AutofillHints.password],
                                      decoration: InputDecoration(
                                        isDense: true,
                                        suffixIcon: IconButton(
                                          tooltip: _obscure ? 'Show password' : 'Hide password',
                                          icon: Icon(
                                            _obscure
                                                ? Icons.visibility_off_outlined
                                                : Icons.visibility_outlined,
                                            color: AppColors.textSecondary,
                                          ),
                                          onPressed: () => setState(() => _obscure = !_obscure),
                                        ),
                                      ),
                                    ),
                                  ),
                                  if (_error != null) ...[
                                    const SizedBox(height: 10),
                                    Semantics(
                                      container: true,
                                      liveRegion: true,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                        decoration: BoxDecoration(
                                          color: AppColors.criticalBg,
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(color: AppColors.criticalBorder),
                                        ),
                                        child: Row(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            const Icon(
                                              Icons.error_outline_rounded,
                                              size: 16,
                                              color: AppColors.critical,
                                            ),
                                            const SizedBox(width: 6),
                                            Expanded(
                                              child: Text(
                                                _error!,
                                                style: const TextStyle(
                                                  color: AppColors.critical,
                                                  fontSize: 12.5,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 16),
                                  ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.navy,
                                      foregroundColor: Colors.white,
                                      minimumSize: const Size.fromHeight(48),
                                    ),
                                    onPressed: widget.state.loading ? null : () => _submit(),
                                    icon: widget.state.loading
                                        ? const SizedBox(
                                            width: 18,
                                            height: 18,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : const Icon(Icons.login_rounded, size: 19),
                                    label: Text(s.signIn),
                                  ),
                                  if (widget.state.googleEnabled) ...[
                                    const SizedBox(height: 10),
                                    OutlinedButton.icon(
                                      style: OutlinedButton.styleFrom(
                                        minimumSize: const Size.fromHeight(48),
                                        backgroundColor: Colors.white,
                                        side: const BorderSide(color: AppColors.borderInput),
                                      ),
                                      onPressed: widget.state.loading
                                          ? null
                                          : () async {
                                              setState(() => _error = null);
                                              final errMsg =
                                                  await widget.state.loginWithGoogle();
                                              if (errMsg != null && mounted) {
                                                setState(() => _error = errMsg);
                                              }
                                            },
                                      icon: const Icon(
                                        Icons.g_mobiledata_rounded,
                                        size: 26,
                                        color: AppColors.navy,
                                      ),
                                      label: const Text('Continue with Google'),
                                    ),
                                  ],
                                  const SizedBox(height: 14),
                                  const Divider(height: 1),
                                  const SizedBox(height: 10),
                                  Text(
                                    s.demoAccounts,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      _DemoRoleChip(
                                        label: 'District Admin',
                                        sub: 'All 6 mandals',
                                        icon: Icons.admin_panel_settings_outlined,
                                        onTap: () => _submit(
                                          SeedData.demoAdminUser,
                                          SeedData.demoAdminPass,
                                        ),
                                      ),
                                      _DemoRoleChip(
                                        label: 'Mandal Verifier',
                                        sub: 'Puttaparthi',
                                        icon: Icons.fact_check_outlined,
                                        onTap: () => _submit(
                                          SeedData.demoMandalUser,
                                          SeedData.demoMandalPass,
                                        ),
                                      ),
                                      _DemoRoleChip(
                                        label: 'Field / RSK',
                                        sub: 'RSK-PTP-01',
                                        icon: Icons.edit_location_alt_outlined,
                                        onTap: () => _submit(
                                          SeedData.demoFieldUser,
                                          SeedData.demoFieldPass,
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
                  ),
                ),

                // Official Government of Andhra Pradesh Bottom Footer
                const ApGovtFooterBar(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _IconFieldLabel extends StatelessWidget {
  final IconData icon;
  final String text;
  const _IconFieldLabel({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Row(
        children: [
          Icon(icon, size: 15, color: AppColors.navy),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _DemoRoleChip extends StatelessWidget {
  final String label;
  final String sub;
  final IconData icon;
  final VoidCallback onTap;

  const _DemoRoleChip({
    required this.label,
    required this.sub,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceTint,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.infoBorder),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: AppColors.navy),
              const SizedBox(width: 6),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.navy,
                    ),
                  ),
                  Text(
                    sub,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
