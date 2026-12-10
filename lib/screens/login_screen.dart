import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/app_colors.dart';
import '../core/portal_registry.dart';
import '../core/session_manager.dart';
import '../core/supabase_service.dart';
import 'admin/admin_shell.dart';
import 'forgot_password_screen.dart';
import 'hospital_admin/hospital_admin_shell.dart';
import 'patient/patient_shell.dart';
import 'signup_screen.dart';

class LoginScreen extends StatefulWidget {
  final bool sessionExpired;

  const LoginScreen({
    super.key,
    this.sessionExpired = false,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _rememberMe = true;
  bool _isLoading = false;

  late final AnimationController _entryController;
  late final Animation<double> _fadeAnim;
  late final Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    _fadeAnim = CurvedAnimation(
      parent: _entryController,
      curve: Curves.easeOut,
    );
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.04),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _entryController,
        curve: Curves.easeOutCubic,
      ),
    );
    _entryController.forward();
    _loadRememberedEmail();
  }

  Future<void> _loadRememberedEmail() async {
    final saved = await SessionManager.instance.loadRememberedCredentials();
    if (!mounted) return;
    setState(() {
      _rememberMe = saved.remember;
      if (saved.email != null && saved.email!.isNotEmpty) {
        _emailController.text = saved.email!;
      }
    });
  }

  @override
  void dispose() {
    _entryController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _showMessage(String message, {Color backgroundColor = AppColors.error}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: backgroundColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    final email = _emailController.text.trim().toLowerCase();
    final password = _passwordController.text;

    setState(() => _isLoading = true);

    await SessionManager.instance.saveRememberedEmail(
      email: email,
      remember: _rememberMe,
    );

    if (email == 'admin') {
      if (password == 'admin123') {
        bool remoteOk = false;
        if (SupabaseService.instance.isReady) {
          remoteOk = await SupabaseService.instance.signInSuperAdminSession();
        } else {
          await Future.delayed(const Duration(milliseconds: 450));
        }
        await SessionManager.instance.saveLoginSession(
          role: 'superadmin',
          email: email,
          fullName: 'SuperAdmin',
          isLocalFallback: !remoteOk,
        );
        if (!mounted) return;
        setState(() => _isLoading = false);

        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const AdminShell()),
        );
      } else {
        await Future.delayed(const Duration(milliseconds: 350));
        if (!mounted) return;
        setState(() => _isLoading = false);
        _showMessage('Invalid admin password');
      }
      return;
    }

    // Use Supabase Auth when configured for non-demo accounts
    if (SupabaseService.instance.isReady &&
        email != 'patient@carespectrum.com' &&
        email != 'dr.salman@carespectrum.com') {
      try {
        final profile = await SupabaseService.instance.signInAndFetchProfile(
          email: email,
          password: password,
        );
        if (!mounted) return;

        final role = (profile?['role'] as String?) ?? 'patient';
        final fullName = (profile?['full_name'] as String?) ?? '';

        if (role == 'superadmin') {
          await SessionManager.instance.saveLoginSession(
            role: 'superadmin',
            email: email,
            fullName: fullName.isEmpty ? 'SuperAdmin' : fullName,
          );
          if (!mounted) return;
          setState(() => _isLoading = false);
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => const AdminShell()),
          );
          return;
        }

        if (role == 'hospital_admin') {
          final hospital = PortalRegistry.instance.findHospitalByEmail(email);
          if (hospital == null || hospital['status'] == 'Pending') {
            await SessionManager.instance.clearSession();
            if (!mounted) return;
            setState(() => _isLoading = false);
            _showMessage(
              'Login locked: awaiting SuperAdmin approval.',
              backgroundColor: AppColors.warning,
            );
            return;
          }
          await SessionManager.instance.saveLoginSession(
            role: 'hospital_admin',
            email: email,
            fullName: fullName,
            hospital: hospital,
          );
          if (!mounted) return;
          setState(() => _isLoading = false);
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (_) => HospitalAdminShell(hospital: hospital),
            ),
          );
          return;
        }

        if (role == 'doctor') {
          await SessionManager.instance.saveLoginSession(
            role: 'doctor',
            email: email,
            fullName: fullName.isEmpty ? 'Doctor' : fullName,
          );
          final target = await SessionManager.instance.resolveDoctorScreen(
            email: email,
            fullName: fullName.isEmpty ? 'Doctor' : fullName,
          );
          if (!mounted) return;
          setState(() => _isLoading = false);
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => target),
          );
          return;
        }

        await SessionManager.instance.saveLoginSession(
          role: 'patient',
          email: email,
          fullName: fullName,
        );
        if (!mounted) return;
        setState(() => _isLoading = false);
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const PatientShell()),
        );
        return;
      } on AuthException catch (e) {
        if (!mounted) return;
        setState(() => _isLoading = false);
        final unconfirmed = e.message.toLowerCase().contains('not confirmed');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message),
            behavior: SnackBarBehavior.floating,
            backgroundColor: unconfirmed ? AppColors.warning : AppColors.error,
            action: unconfirmed
                ? SnackBarAction(
                    label: 'Resend',
                    textColor: Colors.white,
                    onPressed: () {
                      SupabaseService.instance
                          .resendConfirmationEmail(email)
                          .catchError((_) {});
                    },
                  )
                : null,
          ),
        );
        return;
      } catch (e) {
        if (!mounted) return;
        setState(() => _isLoading = false);
        _showMessage('Login failed: $e');
        return;
      }
    }

    // Local demo fallback / doctor-created Hospital Admin accounts
    await Future.delayed(const Duration(milliseconds: 550));
    if (!mounted) return;

    final hospital = PortalRegistry.instance.findHospitalByEmail(email);
    if (hospital != null) {
      if (hospital['adminPassword'] != password) {
        setState(() => _isLoading = false);
        _showMessage('Invalid hospital admin password');
        return;
      }
      final status = hospital['status'] as String;
      if (status == 'Pending') {
        setState(() => _isLoading = false);
        _showMessage(
          'Login locked: awaiting SuperAdmin approval.',
          backgroundColor: AppColors.warning,
        );
        return;
      }
      if (status == 'Suspended') {
        setState(() => _isLoading = false);
        _showMessage('Hospital login suspended by SuperAdmin.');
        return;
      }
      await SessionManager.instance.saveLoginSession(
        role: 'hospital_admin',
        email: email,
        hospital: hospital,
        isLocalFallback: true,
      );
      if (!mounted) return;
      setState(() => _isLoading = false);
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => HospitalAdminShell(hospital: hospital),
        ),
      );
      return;
    }

    if (email == 'dr.salman@carespectrum.com' ||
        PortalRegistry.instance.findDoctorByEmail(email) != null) {
      final docName = email == 'dr.salman@carespectrum.com'
          ? 'Dr. Salman Haider'
          : email.split('@').first;
      await SessionManager.instance.saveLoginSession(
        role: 'doctor',
        email: email,
        fullName: docName,
        isLocalFallback: true,
      );
      final target = await SessionManager.instance.resolveDoctorScreen(
        email: email,
        fullName: docName,
      );
      if (!mounted) return;
      setState(() => _isLoading = false);
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => target),
      );
    } else {
      await SessionManager.instance.saveLoginSession(
        role: 'patient',
        email: email,
        isLocalFallback: true,
      );
      if (!mounted) return;
      setState(() => _isLoading = false);
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const PatientShell()),
      );
    }
  }

  InputDecoration _fieldDecoration({
    required String hint,
    required IconData prefixIcon,
    Widget? suffixIcon,
  }) {
    const radius = BorderRadius.all(Radius.circular(14));
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        fontSize: 13.5,
        color: AppColors.textMuted,
      ),
      filled: true,
      fillColor: AppColors.background,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      prefixIcon: Icon(prefixIcon, size: 19, color: AppColors.textMuted),
      suffixIcon: suffixIcon,
      border: const OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: AppColors.border),
      ),
      enabledBorder: const OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: AppColors.border),
      ),
      focusedBorder: const OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: AppColors.primary, width: 1.5),
      ),
      errorBorder: const OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: AppColors.error),
      ),
      focusedErrorBorder: const OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: AppColors.error, width: 1.4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Soft ambient clinical background accents
          Positioned(
            top: -90,
            right: -70,
            child: Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primary.withValues(alpha: 0.06),
              ),
            ),
          ),
          Positioned(
            bottom: -100,
            left: -80,
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.secondary.withValues(alpha: 0.05),
              ),
            ),
          ),

          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 20,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: (constraints.maxHeight - 40).clamp(0, 2000),
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: FadeTransition(
                          opacity: _fadeAnim,
                          child: SlideTransition(
                            position: _slideAnim,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _buildBrandHeader(),
                                const SizedBox(height: 24),

                                if (widget.sessionExpired) ...[
                                  _buildSessionExpiredNotice(),
                                  const SizedBox(height: 14),
                                ],

                                _buildLoginCard(),
                                const SizedBox(height: 20),

                                _buildSecurityFooter(),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBrandHeader() {
    return Column(
      children: [
        Container(
          width: 68,
          height: 68,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.10),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.asset(
              'assets/images/logo.png',
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const Icon(
                Icons.local_hospital_rounded,
                color: AppColors.primary,
                size: 36,
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        RichText(
          text: const TextSpan(
            text: 'Care',
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              letterSpacing: -0.6,
            ),
            children: [
              TextSpan(
                text: 'Spectrum',
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Connected Healthcare & Telemedicine',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildSessionExpiredNotice() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: const Row(
        children: [
          Icon(
            Icons.timer_off_outlined,
            size: 18,
            color: Color(0xFFD97706),
          ),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Signed out after 30 minutes away. Sign in again to continue.',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Color(0xFF92400E),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoginCard() {
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Welcome back',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Sign in to access your dashboard',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 22),

            const Text(
              'Email Address',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 7),
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
              decoration: _fieldDecoration(
                hint: 'name@example.com',
                prefixIcon: Icons.mail_outline_rounded,
              ),
              validator: (val) {
                if (val == null || val.trim().isEmpty) {
                  return 'Please enter your email';
                }
                final trimmed = val.trim().toLowerCase();
                if (trimmed != 'admin' && !trimmed.contains('@')) {
                  return 'Enter a valid email address';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            const Text(
              'Password',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 7),
            TextFormField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              onFieldSubmitted: (_) {
                if (!_isLoading) _handleLogin();
              },
              style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
              decoration: _fieldDecoration(
                hint: 'Enter your password',
                prefixIcon: Icons.lock_outline_rounded,
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    size: 19,
                    color: AppColors.textMuted,
                  ),
                  onPressed: () {
                    setState(() => _obscurePassword = !_obscurePassword);
                  },
                ),
              ),
              validator: (val) {
                if (val == null || val.isEmpty) {
                  return 'Please enter your password';
                }
                if (val.length < 6) {
                  return 'Password must be at least 6 characters';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                InkWell(
                  onTap: () => setState(() => _rememberMe = !_rememberMe),
                  borderRadius: BorderRadius.circular(6),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 20,
                          height: 20,
                          child: Checkbox(
                            value: _rememberMe,
                            activeColor: AppColors.primary,
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(5),
                            ),
                            onChanged: (val) {
                              setState(() => _rememberMe = val ?? false);
                            },
                          ),
                        ),
                        const SizedBox(width: 7),
                        const Text(
                          'Remember email',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const ForgotPasswordScreen(),
                      ),
                    );
                  },
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text(
                    'Forgot Password?',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _handleLogin,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Sign In',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.1,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 18),

            Divider(
              height: 1,
              color: AppColors.border.withValues(alpha: 0.7),
            ),
            const SizedBox(height: 16),

            Center(
              child: Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text(
                    "Don't have an account? ",
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const SignupScreen(),
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(6),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                      child: Text(
                        'Create Account',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSecurityFooter() {
    return const Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.verified_user_outlined,
          size: 14,
          color: AppColors.textMuted,
        ),
        SizedBox(width: 6),
        Text(
          'Protected session • Auto-locks after 30 min away',
          style: TextStyle(
            fontSize: 11,
            color: AppColors.textMuted,
          ),
        ),
      ],
    );
  }
}
