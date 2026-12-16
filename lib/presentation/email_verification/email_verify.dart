import 'dart:async'; // For Timer
import 'package:fitness_app/utils/managers/color_manager.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import 'package:fitness_app/utils/router/router.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({super.key});

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  bool _isCooldownActive = false;
  int _cooldownSeconds = 30; // 30-second cooldown
  Timer? _cooldownTimer;

  Future<void> _checkEmailVerification(BuildContext context) async {
    await FirebaseAuth.instance.currentUser?.reload();
    final user = FirebaseAuth.instance.currentUser;

    if (user != null && user.emailVerified) {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          // Merge: never wipe an existing profile (or its Pro record).
          .set({'email': user.email}, SetOptions(merge: true));
      context.push(Routes.addDataRoute);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: ColorManager.error,
          content: Text('Email not verified yet. Please check again.', style: TextStyle(color: Colors.white)),
        ),
      );
    }
  }

  Future<void> _resendVerificationEmail(BuildContext context) async {
    if (_isCooldownActive) return; // Prevent spamming

    setState(() => _isCooldownActive = true);

    await FirebaseAuth.instance.currentUser?.sendEmailVerification();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: ColorManager.limerGreen2,
        content: Text(
          'Verification email resent. Please check your inbox.',
          style: TextStyle(color: ColorManager.onMint),
        ),
      ),
    );

    // Start cooldown timer
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_cooldownSeconds == 0) {
        setState(() {
          _isCooldownActive = false;
          _cooldownSeconds = 30; // Reset countdown
        });
        _cooldownTimer?.cancel();
      } else {
        setState(() => _cooldownSeconds--);
      }
    });
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ColorManager.background,
      appBar: AppBar(
        backgroundColor: ColorManager.background,
        title: Padding(
          padding: const EdgeInsets.only(left: 20),
          child: Text(
            'Verify Your Email',
            style: TextStyle(color: ColorManager.textPrimary, fontWeight: FontWeight.bold),
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.email_outlined,
                size: 80, color: ColorManager.primaryText),
            const SizedBox(height: 20),
            Text(
              'Please check your email and verify your account.',
              textAlign: TextAlign.center,
              style: TextStyle(color: ColorManager.textPrimary, fontSize: 18.sp),
            ),
            const SizedBox(height: 30),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: ColorManager.black54,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 50),
              ),
              onPressed: () => _checkEmailVerification(context),
              icon: Icon(Icons.verified, color: ColorManager.textPrimary),
              label: const Text('I Verified My Email'),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: _isCooldownActive
                    ? ColorManager.black54
                    : ColorManager.black54,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 50),
              ),
              onPressed: _isCooldownActive
                  ? null
                  : () => _resendVerificationEmail(context),
              icon: Icon(Icons.refresh, color: ColorManager.textPrimary),
              label: Text(
                _isCooldownActive
                    ? 'Resend in $_cooldownSeconds s'
                    : 'Resend Verification Email',
                style: TextStyle(color: ColorManager.textPrimary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
