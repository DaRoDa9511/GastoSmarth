import 'package:material_ui/material_ui.dart';

/// Perfil del usuario. Corresponde a la tabla `profiles` en Supabase.
@immutable
class UserProfile {
  const UserProfile({
    required this.id,
    required this.email,
    required this.fullName,
    this.currency = 'COP',
  });

  final String id;
  final String email;
  final String fullName;
  final String currency;

  String get firstName => fullName.trim().split(RegExp(r'\s+')).first;

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    final first = parts.first[0];
    final last = parts.length > 1 ? parts.last[0] : '';
    return (first + last).toUpperCase();
  }

  UserProfile copyWith({String? fullName, String? currency}) => UserProfile(
        id: id,
        email: email,
        fullName: fullName ?? this.fullName,
        currency: currency ?? this.currency,
      );
}
