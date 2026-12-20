import 'package:fitness_app/presentation/auth/pages/profile_setup_flow.dart';
import 'package:fitness_app/presentation/auth/pages/login_or_register_page.dart';
import 'package:fitness_app/presentation/auth/providers/auth_provider.dart';
import 'package:fitness_app/presentation/email_verification/email_verify.dart';
import 'package:fitness_app/presentation/main/pages/main_page.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class AuthPage extends StatelessWidget {
  const AuthPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Consumer<AuthProvider>(
        builder: (context, authProvider, _) {
          final user = authProvider.user;
          final hasAgeParameter = authProvider.hasAgeParameter;

          // New Condition: Check if email is verified
          var isEmailVerified = user?.emailVerified ?? false;
          var isRegisteredUser =
              user != null && hasAgeParameter == true && isEmailVerified;
          var isAddDataMode =
              user != null && hasAgeParameter == false && isEmailVerified;

          if (isRegisteredUser) {
            // Just saved the details here (e.g. Google sign-up): keep the
            // setup flow on screen until it opens "Your plan is ready".
            if (ProfileSetupFlow.finishing) {
              // Same settings as before, so Flutter keeps its state.
              return ProfileSetupFlow(
                embedded: true,
                dryRun: ProfileSetupFlow.finishingDryRun,
              );
            }
            return const MainPage();
          } else if (isAddDataMode) {
            // Google sign-up lands here (no email step), inside AuthPage.
            return const ProfileSetupFlow(embedded: true);
          } else if (user != null && !isEmailVerified) {
            return const VerifyEmailScreen(); // Route to verify email
          } else {
            return const LoginPage();
          }
        },
      ),
    );
  }
}
