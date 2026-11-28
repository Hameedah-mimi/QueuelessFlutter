import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../core/services/storage_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_logo.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _page = PageController();
  int _index = 0;

  final _slides = const [
    _Slide(
      tag: 'LIVE QUEUE',
      icon: LucideIcons.radio,
      title: 'Join virtual queues remotely',
      body:
          'Skip crowded lobbies. Track your place in line from anywhere and arrive just in time.',
    ),
    _Slide(
      tag: 'SMART SLOTS',
      icon: LucideIcons.calendarCheck,
      title: 'Smart conflict-free booking',
      body:
          'Book appointments with real availability. No double-booking, no surprise delays.',
    ),
    _Slide(
      tag: 'ZERO HIDDEN FEES',
      icon: LucideIcons.wallet,
      title: 'Pay at venue transparency',
      body:
          'Book for free online. Pay only when you receive the service — zero booking fees.',
    ),
    _Slide(
      tag: 'ONE ACCOUNT',
      icon: LucideIcons.users,
      title: 'One universal account',
      body:
          'Book services as a customer or run your own organization — all from the same account.',
    ),
  ];

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    HapticFeedback.lightImpact();
    await context.read<StorageService>().setHasSeenOnboarding(true);
    if (!mounted) return;
    context.go('/register');
  }

  Future<void> _signIn() async {
    await context.read<StorageService>().setHasSeenOnboarding(true);
    if (!mounted) return;
    context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.tealBright : AppColors.teal;
    final muted = isDark ? AppColors.darkMutedText : AppColors.mutedText;
    final last = _index == _slides.length - 1;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 14, 0),
              child: Row(
                children: [
                  const AppLogo(size: 28),
                  const Spacer(),
                  AnimatedOpacity(
                    opacity: last ? 0.0 : 1.0,
                    duration: const Duration(milliseconds: 200),
                    child: IgnorePointer(
                      ignoring: last,
                      child: TextButton(
                        onPressed: _finish,
                        child: Text(
                          'Skip',
                          style: TextStyle(
                            color: muted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _page,
                itemCount: _slides.length,
                onPageChanged: (i) {
                  HapticFeedback.selectionClick();
                  setState(() => _index = i);
                },
                itemBuilder: (_, i) {
                  final s = _slides[i];
                  return _SlideView(
                    slide: s,
                    index: i,
                    total: _slides.length,
                    isDark: isDark,
                    accent: accent,
                    muted: muted,
                  );
                },
              ),
            ),
            // Animated pill dots
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_slides.length, (i) {
                final active = i == _index;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: active ? 26 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: active
                        ? accent
                        : (isDark ? AppColors.darkBorder : AppColors.border),
                    borderRadius: BorderRadius.circular(4),
                  ),
                );
              }),
            ),
            const SizedBox(height: 28),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: AppButton(
                label: last ? 'Get started' : 'Next',
                icon: last ? LucideIcons.arrowRight : null,
                onPressed: () {
                  if (last) {
                    _finish();
                  } else {
                    _page.nextPage(
                      duration: const Duration(milliseconds: 350),
                      curve: Curves.easeOutCubic,
                    );
                  }
                },
              ),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: _signIn,
              child: Text.rich(
                TextSpan(
                  style: TextStyle(fontSize: 14, color: muted),
                  children: [
                    const TextSpan(text: 'Already have an account? '),
                    TextSpan(
                      text: 'Sign in',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: accent,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

class _SlideView extends StatelessWidget {
  final _Slide slide;
  final int index;
  final int total;
  final bool isDark;
  final Color accent;
  final Color muted;

  const _SlideView({
    required this.slide,
    required this.index,
    required this.total,
    required this.isDark,
    required this.accent,
    required this.muted,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      key: ValueKey(index),
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) {
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, (1 - t) * 18),
            child: child,
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 30),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Layered depth card
            SizedBox(
              width: 156,
              height: 156,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Transform.rotate(
                    angle: -0.09,
                    child: Container(
                      width: 128,
                      height: 128,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: isDark ? 0.10 : 0.12),
                        borderRadius: BorderRadius.circular(34),
                      ),
                    ),
                  ),
                  Container(
                    width: 128,
                    height: 128,
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.darkSurface : AppColors.white,
                      borderRadius: BorderRadius.circular(34),
                      border: Border.all(
                        color: isDark ? AppColors.darkBorder : AppColors.border,
                      ),
                      boxShadow: isDark
                          ? null
                          : [
                              BoxShadow(
                                color: AppColors.navy.withValues(alpha: 0.06),
                                blurRadius: 24,
                                offset: const Offset(0, 12),
                              ),
                            ],
                    ),
                    child: Icon(slide.icon, size: 48, color: accent),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: isDark ? 0.14 : 0.10),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '0${index + 1} · ${slide.tag}',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: accent,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              slide.title,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.headlineMedium?.copyWith(height: 1.2),
            ),
            const SizedBox(height: 14),
            Text(
              slide.body,
              textAlign: TextAlign.center,
              style: TextStyle(color: muted, fontSize: 15, height: 1.55),
            ),
          ],
        ),
      ),
    );
  }
}

class _Slide {
  final String tag;
  final IconData icon;
  final String title;
  final String body;
  const _Slide({
    required this.tag,
    required this.icon,
    required this.title,
    required this.body,
  });
}
