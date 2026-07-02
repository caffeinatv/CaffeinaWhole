import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../config/theme.dart';
import '../../core/services/guest_session_service.dart';
import '../../navigation/app_shell.dart';

/// EULA / Terms of Service screen shown on first launch.
/// Required by Apple Guideline 1.2 for apps with user-generated content.
class EulaScreen extends StatelessWidget {
  final GuestSessionService sessionService;

  const EulaScreen({super.key, required this.sessionService});

  static const _eulaAcceptedKey = 'eula_accepted';

  /// Check if EULA was already accepted
  static Future<bool> isAccepted() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_eulaAcceptedKey) ?? false;
  }

  Future<void> _accept(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_eulaAcceptedKey, true);

    if (context.mounted) {
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (_, __, ___) =>
              AppShell(sessionService: sessionService),
          transitionsBuilder: (_, animation, __, child) {
            return FadeTransition(opacity: animation, child: child);
          },
          transitionDuration: const Duration(milliseconds: 500),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const SizedBox(height: 40),
              const Icon(
                Icons.description_outlined,
                color: AppTheme.primaryColor,
                size: 56,
              ),
              const SizedBox(height: 20),
              const Text(
                'Terms of Use',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Please review and accept to continue',
                style: TextStyle(color: Colors.grey[500], fontSize: 14),
              ),
              const SizedBox(height: 24),

              // Scrollable terms
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.dividerColor),
                  ),
                  child: SingleChildScrollView(
                    child: Text(
                      _termsText,
                      style: TextStyle(
                        color: Colors.grey[400],
                        fontSize: 13,
                        height: 1.6,
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () => _accept(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'I Agree & Continue',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}

const _termsText = '''
CAFFEINATV TERMS OF USE

Last updated: March 2026

By using CaffeinaTv, you agree to the following terms:

1. ACCEPTABLE USE
You agree not to post, upload, or share any content that is:
• Offensive, abusive, harassing, or threatening
• Hateful, discriminatory, or promotes violence
• Sexually explicit or pornographic
• Illegal or promotes illegal activities
• Spam, misleading, or fraudulent
• Infringing on intellectual property rights

2. ZERO TOLERANCE POLICY
CaffeinaTv has a zero tolerance policy for objectionable content or abusive behavior. Any user who violates these terms will have their content removed and may be permanently banned from the platform.

3. USER-GENERATED CONTENT
Comments and interactions you post are visible to other users. You are solely responsible for the content you share. CaffeinaTv reserves the right to remove any content that violates these terms without prior notice.

4. REPORTING & BLOCKING
If you encounter objectionable content or abusive users, you can:
• Report content by tapping the report icon on any comment
• Block users to prevent them from appearing in your feed
All reports are reviewed within 24 hours.

5. CONTENT MODERATION
CaffeinaTv actively moderates content using automated filters and manual review. Content that violates our guidelines will be removed, and the offending user will be ejected from the platform.

6. PRIVACY
We collect minimal data necessary for app functionality. Guest sessions use anonymous identifiers. We do not sell your data to third parties.

7. DISCLAIMER
CaffeinaTv is provided "as is" without warranties of any kind. We are not responsible for user-generated content. Content is curated by our editorial team unless otherwise noted.

8. CHANGES TO TERMS
We may update these terms at any time. Continued use of the app constitutes acceptance of the updated terms.

By tapping "I Agree & Continue", you acknowledge that you have read, understood, and agree to these Terms of Use.
''';
