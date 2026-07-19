import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/entities/app_user.dart';

/// Maps a `profiles` row (+ the Supabase auth `User`) into the domain
/// `AppUser` entity, and back for writes.
class AppUserModel extends AppUser {
  const AppUserModel({
    required super.id,
    required super.fullName,
    required super.email,
    super.phone,
    super.school,
    super.studentClass,
    required super.subscriptionStatus,
    super.expiryDate,
    required super.emailVerified,
    required super.createdAt,
  });

  factory AppUserModel.fromProfileRow(
    Map<String, dynamic> row, {
    required User authUser,
  }) {
    return AppUserModel(
      id: row['id'] as String,
      fullName: row['full_name'] as String? ?? '',
      email: row['email'] as String,
      phone: row['phone'] as String?,
      school: row['school'] as String?,
      studentClass: row['class'] as String?,
      subscriptionStatus: row['subscription_status'] as String? ?? 'free',
      expiryDate: row['expiry_date'] != null
          ? DateTime.parse(row['expiry_date'] as String)
          : null,
      emailVerified: authUser.emailConfirmedAt != null,
      createdAt: DateTime.parse(row['created_at'] as String),
    );
  }
}
