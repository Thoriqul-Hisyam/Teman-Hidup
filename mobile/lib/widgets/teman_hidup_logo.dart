import 'package:flutter/material.dart';

class TemanHidupLogo extends StatelessWidget {
  final double size;

  const TemanHidupLogo({super.key, this.size = 100});

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/logo.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
    );
  }
}
