import 'package:equatable/equatable.dart';

/// User model representing a person in the app
class UserModel extends Equatable {
  final String id;
  final String name;
  final String email;
  final String phone;
  final String? avatarUrl;
  final String preferredCurrency;
  final double totalOwed;
  final double totalOwing;
  final DateTime createdAt;
  final bool isPlaceholder;

  /// When the user confirmed their email via the OTP flow; `null` = not
  /// verified. Verification is optional — the profile just highlights it.
  final DateTime? emailVerifiedAt;

  bool get isEmailVerified => emailVerifiedAt != null;

  /// The user's own UPI VPA (e.g. name@okhdfcbank). Only ever present on
  /// the signed-in user's profile; to pay someone else, use
  /// GET /users/:id/payment-info.
  final String? upiId;

  /// The user's PayPal.me / Revolut.me link, to be paid outside India
  /// (signed-in user only, like [upiId]).
  final String? paymentLink;

  /// The country the home currency was set from ("DE"); null until set.
  final String? countryCode;

  /// How [preferredCurrency] was set: 'default' (never: INR), 'auto'
  /// (detected and confirmed) or 'manual' (picked by the user).
  final String currencySource;

  /// IANA time zone last reported by the phone ("Europe/Berlin").
  final String? timezone;

  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    this.avatarUrl,
    this.preferredCurrency = 'INR',
    this.totalOwed = 0,
    this.totalOwing = 0,
    required this.createdAt,
    this.isPlaceholder = false,
    this.emailVerifiedAt,
    this.upiId,
    this.paymentLink,
    this.countryCode,
    this.currencySource = 'default',
    this.timezone,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final created = json['created_at'] ?? json['createdAt'] ?? json['joinedAt'];
    final verified = json['emailVerifiedAt'] ?? json['email_verified_at'];
    return UserModel(
      emailVerifiedAt: verified is String ? DateTime.tryParse(verified) : null,
      id: (json['id'] ?? json['userId'] ?? '') as String,
      name: (json['name'] as String?) ?? '',
      email: (json['email'] as String?) ?? '',
      phone:
          (json['phoneNumber'] ?? json['phone_number'] ?? json['phone'] ?? '')
              as String,
      avatarUrl:
          (json['profileImageBase64'] ??
                  json['profileImage'] ??
                  json['avatar_url'] ??
                  json['avatarUrl'])
              as String?,
      preferredCurrency:
          (json['preferredCurrency'] ?? json['preferred_currency'] ?? 'INR')
              as String,
      totalOwed: (json['totalOwed'] as num?)?.toDouble() ?? 0,
      totalOwing: (json['totalOwing'] as num?)?.toDouble() ?? 0,
      createdAt: created is String ? DateTime.parse(created) : DateTime.now(),
      isPlaceholder:
          (json['isPlaceholder'] ?? json['is_placeholder'] ?? false) as bool,
      upiId: (json['upiId'] ?? json['upi_id']) as String?,
      paymentLink: (json['paymentLink'] ?? json['payment_link']) as String?,
      countryCode: (json['countryCode'] ?? json['country_code']) as String?,
      currencySource:
          (json['currencySource'] ?? json['currency_source'] ?? 'default')
              as String,
      timezone: json['timezone'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'phoneNumber': phone,
    if (avatarUrl != null) 'profileImageBase64': avatarUrl,
    'preferredCurrency': preferredCurrency,
    'totalOwed': totalOwed,
    'totalOwing': totalOwing,
    'createdAt': createdAt.toIso8601String(),
    'isPlaceholder': isPlaceholder,
    if (emailVerifiedAt != null)
      'emailVerifiedAt': emailVerifiedAt!.toIso8601String(),
    if (upiId != null) 'upiId': upiId,
    if (paymentLink != null) 'paymentLink': paymentLink,
    if (countryCode != null) 'countryCode': countryCode,
    'currencySource': currencySource,
    if (timezone != null) 'timezone': timezone,
  };

  UserModel copyWith({
    String? id,
    String? name,
    String? email,
    String? phone,
    String? avatarUrl,
    String? preferredCurrency,
    double? totalOwed,
    double? totalOwing,
    DateTime? createdAt,
    bool? isPlaceholder,
    DateTime? emailVerifiedAt,
    String? upiId,
    bool clearUpiId = false,
    String? paymentLink,
    String? countryCode,
    String? currencySource,
    String? timezone,
  }) {
    return UserModel(
      emailVerifiedAt: emailVerifiedAt ?? this.emailVerifiedAt,
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      preferredCurrency: preferredCurrency ?? this.preferredCurrency,
      totalOwed: totalOwed ?? this.totalOwed,
      totalOwing: totalOwing ?? this.totalOwing,
      createdAt: createdAt ?? this.createdAt,
      isPlaceholder: isPlaceholder ?? this.isPlaceholder,
      upiId: clearUpiId ? null : (upiId ?? this.upiId),
      paymentLink: paymentLink ?? this.paymentLink,
      countryCode: countryCode ?? this.countryCode,
      currencySource: currencySource ?? this.currencySource,
      timezone: timezone ?? this.timezone,
    );
  }

  @override
  List<Object?> get props => [
    id,
    name,
    email,
    phone,
    avatarUrl,
    preferredCurrency,
    totalOwed,
    totalOwing,
    createdAt,
    emailVerifiedAt,
    isPlaceholder,
    upiId,
    paymentLink,
    countryCode,
    currencySource,
    timezone,
  ];
}
