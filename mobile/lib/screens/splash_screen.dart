import 'package:flutter/material.dart';
import '../core/theme.dart';

import '../widgets/teman_hidup_logo.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.lightGray,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Logo — native TemanHidupLogo
            const TemanHidupLogo(size: 108),
            const SizedBox(height: 28),

            // App name
            Text(
              'Teman Hidup',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                color: AppTheme.primaryBlack,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Your Personal Life Companion',
              style: TextStyle(
                fontSize: 14,
                color: const Color(0xFF6B7280),
                letterSpacing: 0.3,
              ),
            ),
            const SizedBox(height: 48),

            // Loading spinner
            SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryBlue),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
