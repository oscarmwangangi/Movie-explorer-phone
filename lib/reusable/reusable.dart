import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'responsive.dart';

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

/// A reusable custom text field widget designed for cinematic styling and Android TV remote support.
/// On TV, highlights an outer wrapper during D-pad arrow navigation.
/// Pressing OK opens the virtual keyboard; completing/closing input returns focus to the wrapper.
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
  late FocusNode _wrapperFocusNode;
  late FocusNode _inputFocusNode;
  bool _isWrapperFocused = false;
  bool _isInputFocused = false;

  @override
  void initState() {
    super.initState();
    _wrapperFocusNode = widget.focusNode ?? FocusNode(debugLabel: 'Wrapper_${widget.hintText}');
    _inputFocusNode = FocusNode(debugLabel: 'Input_${widget.hintText}');

    _wrapperFocusNode.addListener(_onWrapperFocusChange);
    _inputFocusNode.addListener(_onInputFocusChange);
  }

  @override
  void dispose() {
    _wrapperFocusNode.removeListener(_onWrapperFocusChange);
    _inputFocusNode.removeListener(_onInputFocusChange);
    if (widget.focusNode == null) {
      _wrapperFocusNode.dispose();
    }
    _inputFocusNode.dispose();
    super.dispose();
  }

  void _onWrapperFocusChange() {
    if (mounted) {
      setState(() {
        _isWrapperFocused = _wrapperFocusNode.hasFocus;
      });
    }
  }

  void _onInputFocusChange() {
    if (mounted) {
      setState(() {
        _isInputFocused = _inputFocusNode.hasFocus;
      });
      // When input loses focus, return focus to wrapper if no other widget grabbed it
      if (!_inputFocusNode.hasFocus && !_wrapperFocusNode.hasFocus) {
        _wrapperFocusNode.requestFocus();
      }
    }
  }

  void _activateInput() {
    _inputFocusNode.requestFocus();
  }

  void _returnToWrapper() {
    _wrapperFocusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final bool tv = isTV(context);
    final bool highlighted = _isWrapperFocused || _isInputFocused;

    return Focus(
      focusNode: _wrapperFocusNode,
      autofocus: widget.autofocus,
      onKeyEvent: (node, event) {
        if (tv && !_isInputFocused) {
          if (event is KeyDownEvent &&
              (event.logicalKey == LogicalKeyboardKey.select ||
               event.logicalKey == LogicalKeyboardKey.enter ||
               event.logicalKey == LogicalKeyboardKey.numpadEnter ||
               event.logicalKey == LogicalKeyboardKey.gameButtonA)) {
            _activateInput();
            return KeyEventResult.handled;
          }
        }
        return KeyEventResult.ignored;
      },
      child: GestureDetector(
        onTap: () {
          if (tv) {
            _activateInput();
          }
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            color: highlighted
                ? Colors.white.withValues(alpha: 0.12)
                : Colors.black.withValues(alpha: 0.3),
            border: Border.all(
              color: highlighted ? Colors.white : const Color(0xFFE8894D),
              width: highlighted ? 2.5 : 1.5,
            ),
            boxShadow: _isWrapperFocused && tv
                ? [
                    BoxShadow(
                      color: const Color(0xFFFF8C42).withValues(alpha: 0.5),
                      blurRadius: 12,
                      spreadRadius: 1,
                    )
                  ]
                : [],
          ),
          child: Focus(
            onKeyEvent: (node, event) {
              if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.escape) {
                _returnToWrapper();
                return KeyEventResult.handled;
              }
              return KeyEventResult.ignored;
            },
            child: TextField(
              controller: widget.controller,
              focusNode: _inputFocusNode,
              obscureText: widget.obscureText,
              keyboardType: widget.keyboardType,
              textInputAction: widget.textInputAction,
              onSubmitted: (value) {
                _returnToWrapper();
                if (widget.onSubmitted != null) {
                  widget.onSubmitted!(value);
                }
              },
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                hintText: widget.hintText,
                hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.5)),
                prefixIcon: Icon(
                  widget.icon,
                  color: highlighted ? Colors.white : const Color(0xFFE8894D),
                ),
                suffixIcon: widget.suffixIcon != null
                    ? ExcludeFocus(
                        child: IconButton(
                          icon: Icon(
                            widget.suffixIcon,
                            color: highlighted ? Colors.white70 : Colors.white54,
                          ),
                          onPressed: widget.onSuffixTap,
                        ),
                      )
                    : null,
                contentPadding: const EdgeInsets.symmetric(vertical: 18, horizontal: 24),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
