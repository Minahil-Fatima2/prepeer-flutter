import 'package:flutter/material.dart';

import '../app_gate.dart';
import '../auth/auth_service.dart';

/// Entry point after login. Decides Student / Mentor / Admin.
class DashboardScreen extends StatelessWidget {
  final AppUser user;
  const DashboardScreen({super.key, required this.user});

  @override
  Widget build(BuildContext context) => ModeGate(user: user);
}