import 'package:flutter/material.dart';

class Validators {
  Validators._();

  // TODO: put YOUR university email domain here
  static const List<String> allowedDomains = ['students.cuisahiwal.edu.pk'];

  static String? name(String? v) {
    if (v == null || v.trim().length < 3) return 'Enter your full name';
    return null;
  }

  static String? universityEmail(String? v) {
    final email = (v ?? '').trim().toLowerCase();
    if (email.isEmpty) return 'Enter your university email';
    final parts = email.split('@');
    if (parts.length != 2 || parts[0].isEmpty) return 'Enter a valid email';
    final domain = parts[1];
    final ok = allowedDomains.any((d) => domain == d || domain.endsWith('.$d'));
    if (!ok) return 'Use your university email (@${allowedDomains.first})';
    return null;
  }

  static String? newPassword(String? v) {
    if (v == null || v.isEmpty) return 'Enter a password';
    if (v.length < 8) return 'Use at least 8 characters';
    return null;
  }

  static String? loginPassword(String? v) {
    if (v == null || v.isEmpty) return 'Enter your password';
    return null;
  }

  static String? Function(String?) confirmPassword(
      TextEditingController original) {
    return (v) {
      if (v == null || v.isEmpty) return 'Confirm your password';
      if (v != original.text) return 'Passwords do not match';
      return null;
    };
  }
}