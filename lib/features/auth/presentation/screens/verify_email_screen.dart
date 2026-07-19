import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/config/supabase_config.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/primary_button.dart';
import '../providers/auth_providers.dart';

/// Shown right after sign-up (or whenever the router detects a logged-in
/// but unverified user). Polls the profile every few seconds so the
/// student is moved to the dashboard automatically the moment they tap
/// the confirmation link in their email — no manual refresh needed.
class VerifyEmailScreen extends ConsumerStatefulWidget {
  final String? email;
  const VerifyEmailScreen({super.key, this.email});

  @override
  ConsumerState<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends ConsumerState<VerifyEmailScreen> {
  Timer? _pollTimer;
  bool _resent = false;

  @override
  void initState() {
    super.initState();
    _pollTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      // Re-fetching the profile refreshes authStateProvider's cached
      // AppUser; once emailVerified flips true, the router redirect
      // (app_router.dart) takes the student straight to the dashboard.
      ref.read(authRepositoryProvider).refreshProfile().catchError((_) {});
      ref.invalidate(authStateProvider);
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _resend() async {
    final email = widget.email ?? SupabaseConfig.currentUser?.email;
    if (email == null) return;
    final ok = await ref.read(authControllerProvider.notifier).resendVerification(email);
    if (mounted) {
      setState(() => _resent = ok);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ok ? 'Verification email resent.' : 'Could not resend — try again shortly.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(28),
                decoration: const BoxDecoration(
                  color: AppColors.primarySurface,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.mark_email_unread_rounded,
                    size: 56, color: AppColors.primary),
              ),
              const SizedBox(height: 24),
              Text(
                'Verify your email',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                'We sent a confirmation link to${widget.email != null ? ' ${widget.email}' : ' your email'}. '
                'Tap it, then come back here — this screen updates automatically.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 32),
              PrimaryButton(
                label: _resent ? 'Email Resent' : 'Resend Email',
                onPressed: _resent ? null : _resend,
                icon: Icons.refresh_rounded,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
