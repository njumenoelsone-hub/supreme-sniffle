/// Pure domain entity — no Supabase / Postgres types leak above the
/// data layer. Presentation code only ever depends on this.
class AppUser {
  final String id;
  final String fullName;
  final String email;
  final String? phone;
  final String? school;
  final String? studentClass;
  final String subscriptionStatus; // 'free' | 'pending' | 'premium' | 'expired' | 'suspended'
  final DateTime? expiryDate;
  final bool emailVerified;
  final DateTime createdAt;

  const AppUser({
    required this.id,
    required this.fullName,
    required this.email,
    this.phone,
    this.school,
    this.studentClass,
    required this.subscriptionStatus,
    this.expiryDate,
    required this.emailVerified,
    required this.createdAt,
  });

  bool get isPremium =>
      subscriptionStatus == 'premium' &&
      (expiryDate == null || expiryDate!.isAfter(DateTime.now()));

  AppUser copyWith({
    String? fullName,
    String? phone,
    String? school,
    String? studentClass,
    String? subscriptionStatus,
    DateTime? expiryDate,
    bool? emailVerified,
  }) {
    return AppUser(
      id: id,
      fullName: fullName ?? this.fullName,
      email: email,
      phone: phone ?? this.phone,
      school: school ?? this.school,
      studentClass: studentClass ?? this.studentClass,
      subscriptionStatus: subscriptionStatus ?? this.subscriptionStatus,
      expiryDate: expiryDate ?? this.expiryDate,
      emailVerified: emailVerified ?? this.emailVerified,
      createdAt: createdAt,
    );
  }
}
