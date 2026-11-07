import 'package:flutter/material.dart';

/// Validates email format and returns an error message if invalid, or null if valid.
String? validateEmail(String? email) {
  if (email == null || email.trim().isEmpty) {
    return "Please enter your email address.";
  }
  final trimmed = email.trim();
  final emailRegex = RegExp(
    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
  );
  if (!emailRegex.hasMatch(trimmed)) {
    return "Please enter a valid email address (e.g., user@example.com).";
  }
  return null;
}

/// A reusable custom text field widget designed for cinematic styling.
/// Supports explicit FocusNode binding and TV focus highlight styling.
class CustomTextField extends StatefulWidget {
  final String hintText;
  final IconData icon;
  final bool obscureText;
  final IconData? suffixIcon;
  final VoidCallback? onSuffixTap;
  final TextEditingController? controller;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;
  final FocusNode? focusNode;

  const CustomTextField({
    this.onSuffixTap,
    this.suffixIcon,
    required this.hintText,
    required this.icon,
    this.obscureText = false,
    this.controller,
    this.keyboardType,
    this.textInputAction,
    this.onSubmitted,
    this.autofocus = false,
    this.focusNode,
    super.key,
  });

  @override
  State<CustomTextField> createState() => _CustomTextFieldState();
}

class _CustomTextFieldState extends State<CustomTextField> {
  late FocusNode _effectiveFocusNode;
  bool _isInternalFocusNode = false;
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    _setupFocusNode();
  }

  void _setupFocusNode() {
    if (widget.focusNode != null) {
      _effectiveFocusNode = widget.focusNode!;
      _isInternalFocusNode = false;
    } else {
      _effectiveFocusNode = FocusNode();
      _isInternalFocusNode = true;
    }
    _effectiveFocusNode.addListener(_handleFocusChange);
  }

  @override
  void didUpdateWidget(CustomTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.focusNode != oldWidget.focusNode) {
      _effectiveFocusNode.removeListener(_handleFocusChange);
      if (_isInternalFocusNode) {
        _effectiveFocusNode.dispose();
      }
      _setupFocusNode();
    }
  }

  @override
  void dispose() {
    _effectiveFocusNode.removeListener(_handleFocusChange);
    if (_isInternalFocusNode) {
      _effectiveFocusNode.dispose();
    }
    super.dispose();
  }

  void _handleFocusChange() {
    if (mounted) {
      setState(() {
        _isFocused = _effectiveFocusNode.hasFocus;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: widget.controller,
      focusNode: _effectiveFocusNode,
      autofocus: widget.autofocus,
      obscureText: widget.obscureText,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      onSubmitted: widget.onSubmitted,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        filled: true,
        fillColor: _isFocused
            ? Colors.white.withOpacity(0.12)
            : Colors.black.withOpacity(0.3),
        hintText: widget.hintText,
        hintStyle: TextStyle(color: Colors.white.withOpacity(0.5)),
        prefixIcon: Icon(
          widget.icon,
          color: _isFocused ? Colors.white : const Color(0xFFE8894D),
        ),
        suffixIcon: widget.suffixIcon != null
            ? ExcludeFocus(
                child: IconButton(
                  icon: Icon(
                    widget.suffixIcon,
                    color: _isFocused ? Colors.white70 : Colors.white54,
                  ),
                  onPressed: widget.onSuffixTap,
                ),
              )
            : null,
        contentPadding: const EdgeInsets.symmetric(vertical: 18, horizontal: 24),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: const BorderSide(color: Color(0xFFE8894D), width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: const BorderSide(color: Colors.white, width: 2.5),
        ),
      ),
    );
  }
}
