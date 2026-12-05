import 'package:flutter/material.dart';

import '../auth/auth_service.dart';
import '../screens/login_screen.dart';
import '../ui/pp.dart';

/// Shows the "You were logged out" session expired bottom sheet.
/// Page 9 of the PrePeer complete app flow.
Future<void> showSessionExpiredSheet(BuildContext context) {
  return showPpSheet<void>(context, (ctx) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sheetTitle('You were logged out'),
        sheetPara(
          'For your safety we log you out after a long time away. Log in again to continue.',
        ),
        fullW(
          PrimaryBtn(
            'Log in',
            onTap: () async {
              Navigator.pop(ctx);
              try {
                await AuthService.instance.clearSession();
              } catch (_) {}
              if (context.mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (_) => false,
                );
              }
            },
          ),
        ),
        const SizedBox(height: 10),
      ],
    );
  });
}

/// Standalone preview screen showing background with session expired sheet.
class SessionExpiredScreen extends StatefulWidget {
  const SessionExpiredScreen({super.key});

  @override
  State<SessionExpiredScreen> createState() => _SessionExpiredScreenState();
}

class _SessionExpiredScreenState extends State<SessionExpiredScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) showSessionExpiredSheet(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1B2F72),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Text('PP',
                    style: Pp.t(18, w: FontWeight.w800, c: Pp.navy)),
              ),
              const SizedBox(height: 20),
              Text(
                'Welcome back',
                style: Pp.t(28, w: FontWeight.w700, c: Colors.white),
              ),
              const Spacer(),
              Center(
                child: OutBtn(
                  'Show session expired sheet',
                  kind: OutKind.fill,
                  onTap: () => showSessionExpiredSheet(context),
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}
