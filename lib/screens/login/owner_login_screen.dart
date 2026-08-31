import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../dashboard/owner_dashboard_screen.dart';
import '../../services/auth_service.dart';

class OwnerLoginScreen extends StatefulWidget {
  const OwnerLoginScreen({super.key});

  @override
  State<OwnerLoginScreen> createState() => _OwnerLoginScreenState();
}

class _OwnerLoginScreenState extends State<OwnerLoginScreen> {
  // ============================================================
  // COLORS
  // ============================================================

  static const Color black = Color(0xFF090909);
  static const Color cardBlack = Color(0xFF151515);
  static const Color orange = Color(0xFFFF6A00);
  static const Color white = Colors.white;
  static const Color grey = Color(0xFF9E9E9E);
  static const Color border = Color(0xFF292929);

  // ============================================================
  // CONTROLLERS
  // ============================================================

  final TextEditingController emailController =
      TextEditingController();

  final TextEditingController passwordController =
      TextEditingController();

  final GlobalKey<FormState> _formKey =
      GlobalKey<FormState>();

  // ============================================================
  // STATE
  // ============================================================

  bool obscurePassword = true;
  bool isLoading = false;

  // ============================================================
  // DISPOSE
  // ============================================================

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: black,

      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              24,
              30,
              24,
              30,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: 430,
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [

                    // ==================================================
                    // LOGO
                    // ==================================================

                    Center(
                      child: Image.asset(
                        'assets/images/shin_logo.png',
                        width: 150,
                        fit: BoxFit.contain,
                      ),
                    ),

                    const SizedBox(height: 35),

                    // ==================================================
                    // TITLE
                    // ==================================================

                    const Text(
                      'OWNER LOGIN',
                      style: TextStyle(
                        color: white,
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        letterSpacing: .8,
                      ),
                    ),

                    const SizedBox(height: 7),

                    const Text(
                      'Sign in to manage your SHIN orders.',
                      style: TextStyle(
                        color: grey,
                        fontSize: 13,
                      ),
                    ),

                    const SizedBox(height: 30),

                    // ==================================================
                    // EMAIL
                    // ==================================================

                    _textField(
                      controller: emailController,
                      label: 'Email',
                      hint: 'Enter owner email',
                      icon: Icons.email_outlined,
                      keyboardType:
                          TextInputType.emailAddress,
                      obscureText: false,
                      validator: (value) {
                        final email =
                            value?.trim() ?? '';

                        if (email.isEmpty) {
                          return 'Email is required';
                        }

                        final emailRegex = RegExp(
                          r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                        );

                        if (!emailRegex
                            .hasMatch(email)) {
                          return 'Enter a valid email';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 15),

                    // ==================================================
                    // PASSWORD
                    // ==================================================

                    _textField(
                      controller: passwordController,
                      label: 'Password',
                      hint: 'Enter owner password',
                      icon: Icons.lock_outline_rounded,
                      keyboardType:
                          TextInputType.visiblePassword,
                      obscureText: obscurePassword,
                      validator: (value) {
                        final password =
                            value ?? '';

                        if (password.isEmpty) {
                          return 'Password is required';
                        }

                        if (password.length < 6) {
                          return 'Password must be at least 6 characters';
                        }

                        return null;
                      },
                      suffixIcon: IconButton(
                        onPressed: () {
                          setState(() {
                            obscurePassword =
                                !obscurePassword;
                          });
                        },
                        icon: Icon(
                          obscurePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          color: Colors.white54,
                          size: 20,
                        ),
                      ),
                    ),

                    const SizedBox(height: 28),

                    // ==================================================
                    // LOGIN BUTTON
                    // ==================================================

                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton(
                        onPressed:
                            isLoading ? null : _login,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: orange,
                          foregroundColor: black,
                          disabledBackgroundColor:
                              orange.withOpacity(.45),
                          elevation: 0,
                          shape:
                              RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(15),
                          ),
                        ),
                        child: isLoading
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child:
                                    CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: black,
                                ),
                              )
                            : const Text(
                                'OWNER LOGIN',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight:
                                      FontWeight.w900,
                                  letterSpacing: .6,
                                ),
                              ),
                      ),
                    ),

                    const SizedBox(height: 28),

                    // ==================================================
                    // FOOTER
                    // ==================================================

                    const Center(
                      child: Text(
                        'SHIN OWNER • YOU REALLY WANT IT!',
                        style: TextStyle(
                          color: Color(0xFF555555),
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          letterSpacing: .8,
                        ),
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

  // ============================================================
  // TEXT FIELD
  // ============================================================

  Widget _textField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    required TextInputType keyboardType,
    required bool obscureText,
    required String? Function(String?) validator,
    Widget? suffixIcon,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscureText,
      validator: validator,

      style: const TextStyle(
        color: white,
        fontSize: 13,
      ),

      cursorColor: orange,

      decoration: InputDecoration(
        labelText: label,
        hintText: hint,

        prefixIcon: Icon(
          icon,
          color: orange,
          size: 20,
        ),

        suffixIcon: suffixIcon,

        labelStyle: const TextStyle(
          color: grey,
          fontSize: 12,
        ),

        floatingLabelStyle:
            const TextStyle(
          color: orange,
          fontSize: 12,
        ),

        hintStyle: const TextStyle(
          color: Colors.white30,
          fontSize: 12,
        ),

        errorStyle: const TextStyle(
          color: Colors.redAccent,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),

        filled: true,
        fillColor: cardBlack,

        contentPadding:
            const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 15,
        ),

        enabledBorder:
            OutlineInputBorder(
          borderRadius:
              BorderRadius.circular(14),
          borderSide:
              const BorderSide(
            color: border,
          ),
        ),

        focusedBorder:
            OutlineInputBorder(
          borderRadius:
              BorderRadius.circular(14),
          borderSide:
              const BorderSide(
            color: orange,
            width: 1.5,
          ),
        ),

        errorBorder:
            OutlineInputBorder(
          borderRadius:
              BorderRadius.circular(14),
          borderSide:
              const BorderSide(
            color: Colors.redAccent,
          ),
        ),

        focusedErrorBorder:
            OutlineInputBorder(
          borderRadius:
              BorderRadius.circular(14),
          borderSide:
              const BorderSide(
            color: Colors.redAccent,
            width: 1.5,
          ),
        ),
      ),
    );
  }

   // ============================================================
  // LOGIN
  // ============================================================

  Future<void> _login() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      final email = emailController.text.trim();
      final password = passwordController.text;

      debugPrint('OWNER LOGIN EMAIL: $email');

      final response =
          await Supabase.instance.client.auth.signInWithPassword(
        email: email,
        password: password,
      );

      final user = response.user;

      debugPrint('SUPABASE USER: ${user?.id}');

      if (user == null) {
        _showError('Login failed: No user returned.');
        return;
      }

      // ============================================================
      // CHECK OWNER
      // ============================================================

      final ownerRecord = await Supabase.instance.client
          .from('owner_users')
          .select('user_id')
          .eq('user_id', user.id)
          .maybeSingle();

      debugPrint('OWNER RECORD: $ownerRecord');

      if (ownerRecord == null) {
        await Supabase.instance.client.auth.signOut();

        if (!mounted) return;

        _showError(
          'Login successful, but this account is NOT registered as an owner.',
        );

        return;
      }

      // ============================================================
      // OWNER VERIFIED
      // ============================================================

      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => const OwnerDashboardScreen(),
        ),
        (route) => false,
      );
    } on AuthException catch (e) {
      debugPrint('AUTH ERROR: ${e.message}');

      if (!mounted) return;

      _showError(
        'Supabase Auth Error:\n${e.message}',
      );
    } catch (e) {
      debugPrint('OWNER LOGIN ERROR: $e');

      if (!mounted) return;

      _showError(
        'OWNER LOGIN ERROR:\n$e',
      );
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  // ============================================================
  // SHOW ERROR
  // ============================================================

  void _showError(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.redAccent,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}