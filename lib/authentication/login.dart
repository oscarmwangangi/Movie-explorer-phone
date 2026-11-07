import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:movie_explorer/reusable/reusable.dart';
import '../reusable/responsive.dart';
import 'forgot_password.dart';
import '../appUI/home/home.dart';
import '../api/api_service.dart';
import 'register.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  static String id = 'login_screen';

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool obscureText = true;
  bool rememberMe = false;

  // Controllers read whatever the user typed into the text fields.
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  // Explicit focus nodes to enable smooth D-Pad navigation on Android TV / remotes
  late final FocusNode emailFocusNode;
  late final FocusNode passwordFocusNode;

  bool isLoading = false;
  String? errorMessage;

  @override
  void initState() {
    super.initState();

    // Configure focus nodes with directional key listeners so Down/Up arrows
    // move focus reliably between input fields on TV remote without getting stuck.
    emailFocusNode = FocusNode(
      debugLabel: 'EmailField',
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.arrowDown) {
          passwordFocusNode.requestFocus();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
    );

    passwordFocusNode = FocusNode(
      debugLabel: 'PasswordField',
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.arrowUp) {
          emailFocusNode.requestFocus();
          return KeyEventResult.handled;
        } else if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.arrowDown) {
          FocusScope.of(context).focusInDirection(TraversalDirection.down);
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
    );

    _checkAutoLogin();
    _loadRememberedCredentials();
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    emailFocusNode.dispose();
    passwordFocusNode.dispose();
    super.dispose();
  }

  Future<void> _checkAutoLogin() async {
    final token = await ApiService.getToken();
    if (token != null && mounted) {
      Navigator.pushReplacementNamed(context, HomeScreen.id);
    }
  }

  Future<void> _loadRememberedCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      rememberMe = prefs.getBool('remember_me') ?? false;
      if (rememberMe) {
        emailController.text = prefs.getString('remembered_email') ?? '';
        passwordController.text = prefs.getString('remembered_password') ?? '';
      }
    });
  }

  Future<void> _handleLogin() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    final email = emailController.text.trim();
    final password = passwordController.text;

    final error = await ApiService.login(email, password);

    if (!mounted) return; // screen was closed while we were waiting

    if (error != null) {
      setState(() {
        isLoading = false;
        errorMessage = error;
      });
      return;
    }

    // Save or clear remembered credentials
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('remember_me', rememberMe);
    if (rememberMe) {
      await prefs.setString('remembered_email', email);
      await prefs.setString('remembered_password', password);
    } else {
      await prefs.remove('remembered_email');
      await prefs.remove('remembered_password');
    }

    if (mounted) {
      Navigator.pushReplacementNamed(context, HomeScreen.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Detect if running in TV directional navigation mode for UI scaling & safe padding
    final bool tv = isTV(context);

    return Scaffold(
      body: Stack(
        children: [
          // 1. Background Image with Scrim
          Positioned.fill(
            child: Image.asset(
              'images/view-urban-dark-city-with-fog.jpg',
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                color: const Color(0xFF121212),
              ),
            ),
          ),
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withOpacity(0.4),
                    Colors.black.withOpacity(0.8),
                  ],
                ),
              ),
            ),
          ),

          // 2. Content with auto-scroll and TV edge margins
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: tv ? 32.0 : 24.0,
                  vertical: tv ? 16.0 : 24.0,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // App Logo with Glow
                      Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFFF8C42).withOpacity(0.3),
                              blurRadius: 20,
                              spreadRadius: 5,
                            ),
                          ],
                        ),
                        child: ShaderMask(
                          shaderCallback: (bounds) => const LinearGradient(
                            colors: [Color(0xFFFF8C42), Color(0xFFE85D25)],
                          ).createShader(bounds),
                          child: Icon(
                            Icons.movie_creation_outlined,
                            size: tv ? 64 : 80,
                            color: Colors.white,
                          ),
                        ),
                      ),

                      SizedBox(height: tv ? 12 : 16),

                      // App Name with Gradient
                      ShaderMask(
                        shaderCallback: (bounds) => const LinearGradient(
                          colors: [Color(0xFFFF8C42), Color(0xFFE85D25)],
                        ).createShader(bounds),
                        child: Text(
                          'MOVIE EXPLORER',
                          style: TextStyle(
                            fontSize: tv ? 24 : 28,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 3.0,
                            color: Colors.white,
                          ),
                        ),
                      ),

                      SizedBox(height: tv ? 24 : 48),

                      // Email Field
                      CustomTextField(
                        controller: emailController,
                        focusNode: emailFocusNode,
                        autofocus: true,
                        hintText: "Email",
                        icon: Icons.email_outlined,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        onSubmitted: (_) {
                          passwordFocusNode.requestFocus();
                        },
                      ),

                      SizedBox(height: tv ? 16 : 24),

                      // Password Field
                      CustomTextField(
                        controller: passwordController,
                        focusNode: passwordFocusNode,
                        hintText: "Password",
                        icon: Icons.lock_outline,
                        obscureText: obscureText,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _handleLogin(),
                        suffixIcon: obscureText ? Icons.visibility_off : Icons.visibility,
                        onSuffixTap: () {
                          setState(() {
                            obscureText = !obscureText;
                          });
                        },
                      ),

                      SizedBox(height: tv ? 8 : 12),

                      // Remember Me Checkbox with TV Focus support
                      _RememberMeTile(
                        value: rememberMe,
                        onChanged: (val) => setState(() => rememberMe = val),
                      ),

                      SizedBox(height: tv ? 16 : 24),

                      // Gradient Login Button with TV Focus support
                      _FocusableGradientButton(
                        onPressed: isLoading ? null : _handleLogin,
                        child: isLoading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text(
                                'LOGIN',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                  letterSpacing: 1.5,
                                ),
                              ),
                      ),

                      if (errorMessage != null) ...[
                        const SizedBox(height: 16),
                        Text(
                          errorMessage!,
                          style: const TextStyle(color: Colors.redAccent),
                          textAlign: TextAlign.center,
                        ),
                      ],

                      SizedBox(height: tv ? 16 : 24),

                      // Footer Links with focusable buttons for D-Pad
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _FocusableTextButton(
                            text: 'Forgot Password?',
                            onPressed: () {
                              Navigator.pushNamed(context, ForgotPasswordScreen.id);
                            },
                          ),
                          _FocusableTextButton(
                            text: 'Sign Up',
                            isBold: true,
                            onPressed: () {
                              Navigator.pushNamed(context, RegisterScreen.id);
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RememberMeTile extends StatefulWidget {
  final bool value;
  final ValueChanged<bool> onChanged;

  const _RememberMeTile({required this.value, required this.onChanged});

  @override
  State<_RememberMeTile> createState() => _RememberMeTileState();
}

class _RememberMeTileState extends State<_RememberMeTile> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    return Focus(
      onFocusChange: (f) => setState(() => _focused = f),
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent &&
            (event.logicalKey == LogicalKeyboardKey.select ||
             event.logicalKey == LogicalKeyboardKey.enter ||
             event.logicalKey == LogicalKeyboardKey.numpadEnter ||
             event.logicalKey == LogicalKeyboardKey.gameButtonA)) {
          widget.onChanged(!widget.value);
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: InkWell(
        onTap: () => widget.onChanged(!widget.value),
        borderRadius: BorderRadius.circular(8),
        focusColor: Colors.transparent,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            color: _focused ? Colors.white.withOpacity(0.15) : Colors.transparent,
            border: Border.all(
              color: _focused ? const Color(0xFFFF8C42) : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 24,
                width: 24,
                child: Checkbox(
                  value: widget.value,
                  activeColor: const Color(0xFFFF8C42),
                  checkColor: Colors.white,
                  onChanged: (val) => widget.onChanged(val ?? false),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Remember Me',
                style: TextStyle(
                  color: _focused ? Colors.white : Colors.white70,
                  fontSize: 14,
                  fontWeight: _focused ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FocusableGradientButton extends StatefulWidget {
  final VoidCallback? onPressed;
  final Widget child;

  const _FocusableGradientButton({required this.onPressed, required this.child});

  @override
  State<_FocusableGradientButton> createState() => _FocusableGradientButtonState();
}

class _FocusableGradientButtonState extends State<_FocusableGradientButton> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    return Focus(
      onFocusChange: (f) => setState(() => _focused = f),
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent &&
            (event.logicalKey == LogicalKeyboardKey.select ||
             event.logicalKey == LogicalKeyboardKey.enter ||
             event.logicalKey == LogicalKeyboardKey.numpadEnter ||
             event.logicalKey == LogicalKeyboardKey.gameButtonA)) {
          if (widget.onPressed != null) {
            widget.onPressed!();
            return KeyEventResult.handled;
          }
        }
        return KeyEventResult.ignored;
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: double.infinity,
        height: 56,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: const LinearGradient(
            colors: [Color(0xFF8B2E1F), Color(0xFFF4A03F)],
          ),
          border: Border.all(
            color: _focused ? Colors.white : Colors.transparent,
            width: 2.5,
          ),
          boxShadow: [
            BoxShadow(
              color: _focused
                  ? const Color(0xFFFF8C42).withOpacity(0.6)
                  : const Color(0xFF8B2E1F).withOpacity(0.4),
              blurRadius: _focused ? 18 : 12,
              spreadRadius: _focused ? 2 : 0,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ElevatedButton(
          onPressed: widget.onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(28),
            ),
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

class _FocusableTextButton extends StatefulWidget {
  final String text;
  final VoidCallback onPressed;
  final bool isBold;

  const _FocusableTextButton({
    required this.text,
    required this.onPressed,
    this.isBold = false,
  });

  @override
  State<_FocusableTextButton> createState() => _FocusableTextButtonState();
}

class _FocusableTextButtonState extends State<_FocusableTextButton> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    return Focus(
      onFocusChange: (f) => setState(() => _focused = f),
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent &&
            (event.logicalKey == LogicalKeyboardKey.select ||
             event.logicalKey == LogicalKeyboardKey.enter ||
             event.logicalKey == LogicalKeyboardKey.numpadEnter ||
             event.logicalKey == LogicalKeyboardKey.gameButtonA)) {
          widget.onPressed();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: InkWell(
        onTap: widget.onPressed,
        borderRadius: BorderRadius.circular(8),
        focusColor: Colors.transparent,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            color: _focused ? Colors.white.withOpacity(0.15) : Colors.transparent,
            border: Border.all(
              color: _focused ? const Color(0xFFFF8C42) : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: Text(
            widget.text,
            style: TextStyle(
              color: _focused ? const Color(0xFFFF8C42) : Colors.white,
              fontSize: 14,
              fontWeight: widget.isBold || _focused ? FontWeight.bold : FontWeight.normal,
              decoration: TextDecoration.underline,
            ),
          ),
        ),
      ),
    );
  }
}
