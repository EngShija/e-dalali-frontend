import 'package:flutter/material.dart';

class FadeOnHoverButton extends StatefulWidget {
  final Widget child;
  final VoidCallback? onPressed;
  final ButtonStyle? style;
  const FadeOnHoverButton({Key? key, required this.child, this.onPressed, this.style}) : super(key: key);

  @override
  State<FadeOnHoverButton> createState() => _FadeOnHoverButtonState();
}

class _FadeOnHoverButtonState extends State<FadeOnHoverButton> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 400),
        opacity: _hovering ? 0.6 : 1.0,
        child: ElevatedButton(
          style: widget.style,
          onPressed: widget.onPressed,
          child: widget.child,
        ),
      ),
    );
  }
}
