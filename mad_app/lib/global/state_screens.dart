import 'package:flutter/material.dart';

import '../shared/settings_shared.dart';
import '../ui/pp.dart';

/// Global state: No internet connection screen.
/// Page 9 of the PrePeer complete app flow.
class NoInternetScreen extends StatelessWidget {
  final VoidCallback? onRetry;

  const NoInternetScreen({super.key, this.onRetry});

  @override
  Widget build(BuildContext context) {
    return PpScreen(
      children: [
        const SizedBox(height: 120),
        Center(
          child: Container(
            width: 88,
            height: 88,
            decoration: const BoxDecoration(
              color: Color(0xFFE8ECF8),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.warning_amber_rounded,
              size: 44,
              color: Pp.blue,
            ),
          ),
        ),
        const SizedBox(height: 24),
        Center(
          child: Text(
            'No internet connection',
            style: Pp.t(24, w: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 10),
        Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Text(
              'Check your Wi-Fi or mobile data, then try again.',
              textAlign: TextAlign.center,
              style: Pp.t(15, c: Pp.muted, h: 1.5),
            ),
          ),
        ),
        const SizedBox(height: 32),
        Center(
          child: SizedBox(
            width: 200,
            child: PrimaryBtn(
              'Try again',
              onTap: onRetry ??
                  () {
                    ppSnack(context, 'Checking connection...');
                    Navigator.pop(context);
                  },
            ),
          ),
        ),
      ],
    );
  }
}

/// Global state: Something went wrong screen.
/// Page 9 of the PrePeer complete app flow.
class SomethingWentWrongScreen extends StatelessWidget {
  final VoidCallback? onRetry;

  const SomethingWentWrongScreen({super.key, this.onRetry});

  @override
  Widget build(BuildContext context) {
    return PpScreen(
      children: [
        const SizedBox(height: 120),
        Center(
          child: Container(
            width: 88,
            height: 88,
            decoration: const BoxDecoration(
              color: Color(0xFFE8ECF8),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                '!',
                style: Pp.t(40, w: FontWeight.w700, c: Pp.blue, h: 1),
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),
        Center(
          child: Text(
            'Something went wrong',
            style: Pp.t(24, w: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 10),
        Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Text(
              "We couldn't load this screen. Your data is safe.",
              textAlign: TextAlign.center,
              style: Pp.t(15, c: Pp.muted, h: 1.5),
            ),
          ),
        ),
        const SizedBox(height: 32),
        Center(
          child: SizedBox(
            width: 200,
            child: PrimaryBtn(
              'Retry',
              onTap: onRetry ??
                  () {
                    ppSnack(context, 'Retrying...');
                    Navigator.pop(context);
                  },
            ),
          ),
        ),
        const SizedBox(height: 18),
        Center(
          child: GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ReportProblemScreen()),
              );
            },
            child: Text(
              'Report a problem',
              style: Pp.t(14, w: FontWeight.w600, c: Pp.blue),
            ),
          ),
        ),
      ],
    );
  }
}
