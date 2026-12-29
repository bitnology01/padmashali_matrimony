import '../models/admin_models.dart';

class BackendMapper {
  static String formatHeightFromCm(int? cm) {
    if (cm == null || cm <= 0) return '';
    final totalInches = (cm / 2.54).round();
    final feet = totalInches ~/ 12;
    final inches = totalInches % 12;
    return '$feet ft $inches in';
  }

  static bool hasValidHeightInches(String heightStr) {
    final ftIn = RegExp(r"(\d+)\s*(?:ft|')\s*(\d+)?")
        .firstMatch(heightStr.trim().toLowerCase());
    if (ftIn == null) return true;
    final inches = int.tryParse(ftIn.group(2) ?? '0') ?? 0;
    return inches >= 0 && inches <= 11;
  }

  static int? parseHeightToCm(String heightStr) {
    final trimmed = heightStr.trim();
    if (trimmed.isEmpty) return null;

    final ftIn = RegExp(r"(\d+)\s*(?:ft|')\s*(\d+)?").firstMatch(trimmed.toLowerCase());
    if (ftIn != null) {
      final feet = int.tryParse(ftIn.group(1) ?? '') ?? 0;
      final inches = int.tryParse(ftIn.group(2) ?? '0') ?? 0;
      if (inches > 11) return null;
      final cm = ((feet * 12 + inches) * 2.54).round();
      if (cm >= 100 && cm <= 250) return cm;
    }

    final cmMatch = RegExp(r'(\d{3})').firstMatch(trimmed);
    if (cmMatch != null) {
      final cm = int.tryParse(cmMatch.group(1) ?? '');
      if (cm != null && cm >= 100 && cm <= 250) return cm;
    }
    return null;
  }

  static double? parseIncome(String incomeStr) {
    final cleaned = incomeStr.replaceAll(',', '').trim();
    final match = RegExp(r'(\d+(?:\.\d+)?)').firstMatch(cleaned);
    if (match == null) return null;
    final numVal = double.tryParse(match.group(1) ?? '');
    if (numVal == null) return null;
    final lower = cleaned.toLowerCase();
    if (lower.contains('cr')) {
      return numVal * 10000000;
    }
    if (lower.contains('lpa') ||
        lower.contains('lakh') ||
        lower.contains('lac') ||
        RegExp(r'\d\s*l\b').hasMatch(lower)) {
      return numVal * 100000;
    }
    return numVal;
  }

  static String formatIncome(dynamic incomeVal) {
    if (incomeVal == null) return '';
    final val = double.tryParse(incomeVal.toString());
    if (val == null || val <= 0) return incomeVal.toString();
    if (val >= 100000) {
      final lpa = val / 100000;
      return '${lpa % 1 == 0 ? lpa.toStringAsFixed(0) : lpa.toStringAsFixed(1)} LPA';
    }
    return '₹${val.toStringAsFixed(0)}';
  }

  static DateTime parseDate(dynamic value, {DateTime? fallback}) {
    if (value == null) return fallback ?? DateTime.now();
    final raw = value.toString().trim();
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) return fallback ?? DateTime.now();
    if (parsed.isUtc) return parsed.toLocal();

    // If the backend returned a naive datetime string (no Z / offset),
    // treat it as UTC and convert to local time.
    final hasTimePart = raw.contains('T') || raw.contains(':');
    final hasTimezone = raw.endsWith('Z') ||
        raw.endsWith('z') ||
        RegExp(r'[+-]\d{2}:?\d{2}$').hasMatch(raw);
    if (hasTimePart && !hasTimezone) {
      return DateTime.utc(
        parsed.year,
        parsed.month,
        parsed.day,
        parsed.hour,
        parsed.minute,
        parsed.second,
        parsed.millisecond,
        parsed.microsecond,
      ).toLocal();
    }
    return parsed;
  }

  static String toIsoDate(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static AccountStatus parseAccountStatus(dynamic value) {
    switch ((value ?? '').toString().toUpperCase()) {
      case 'SUSPENDED':
        return AccountStatus.suspended;
      case 'DEACTIVATED':
        return AccountStatus.deactivated;
      default:
        return AccountStatus.active;
    }
  }

  static String accountStatusToApi(AccountStatus status) {
    switch (status) {
      case AccountStatus.active:
        return 'ACTIVE';
      case AccountStatus.suspended:
        return 'SUSPENDED';
      case AccountStatus.deactivated:
        return 'DEACTIVATED';
    }
  }

  static MatchRequestStatus parseMatchStatus(dynamic value) {
    switch ((value ?? '').toString().toUpperCase()) {
      case 'ADMIN_PENDING':
        return MatchRequestStatus.adminPending;
      case 'ACCEPTED':
        return MatchRequestStatus.accepted;
      case 'REJECTED':
        return MatchRequestStatus.rejected;
      case 'CANCELLED':
        return MatchRequestStatus.cancelled;
      default:
        return MatchRequestStatus.pending;
    }
  }

  static SubscriptionStatus computeSubscriptionStatus(DateTime expiry, [String? rawStatus]) {
    if ((rawStatus ?? '').toUpperCase() == 'EXPIRED') {
      return SubscriptionStatus.expired;
    }
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final exp = DateTime(expiry.year, expiry.month, expiry.day);
    final days = exp.difference(today).inDays;
    if (days < 0) return SubscriptionStatus.expired;
    if (days <= 10) return SubscriptionStatus.expiringSoon;
    return SubscriptionStatus.active;
  }

  static Profile profileFromJson(
    Map<String, dynamic> json, {
    Map<String, dynamic>? subscriptionJson,
  }) {
    final genderStr = (json['gender'] ?? 'BRIDE').toString().toUpperCase();
    final gender = genderStr == 'GROOM' ? ProfileGender.groom : ProfileGender.bride;
    final profileCode = (json['profile_code'] ?? '').toString();
    final family = (json['family_details'] as Map?)?.cast<String, dynamic>() ?? {};
    final address = (json['address'] as Map?)?.cast<String, dynamic>() ?? {};
    final horoscope = (json['horoscope_details'] as Map?)?.cast<String, dynamic>() ?? {};

    final imagesRaw = (json['images'] as List?) ?? const [];
    ProfilePhoto? kundliPhoto;
    final photos = <ProfilePhoto>[];
    for (final img in imagesRaw) {
      final m = (img as Map).cast<String, dynamic>();
      final displayOrder = (m['display_order'] as num?)?.toInt() ?? 1;
      final photo = ProfilePhoto(
        id: m['id'].toString(),
        backendId: (m['id'] as num?)?.toInt(),
        label: displayOrder == 99
            ? 'Kundli'
            : (m['is_primary'] == true)
                ? 'Primary'
                : 'Photo ${m['display_order'] ?? ''}',
        imageUrl: m['image_url']?.toString(),
        thumbnailUrl: m['thumbnail_url']?.toString(),
        cloudinaryPublicId: m['cloudinary_public_id']?.toString(),
        isPrimary: m['is_primary'] == true,
      );
      if (displayOrder == 99) {
        kundliPhoto = photo;
      } else {
        photos.add(photo);
      }
    }

    final createdAt = parseDate(json['created_at']);
    final subStart = subscriptionJson != null
        ? parseDate(subscriptionJson['start_date'], fallback: createdAt)
        : createdAt;
    final subExpiry = subscriptionJson != null
        ? parseDate(subscriptionJson['expiry_date'], fallback: createdAt.add(const Duration(days: 365)))
        : createdAt.add(const Duration(days: 365));
    final subStatus = computeSubscriptionStatus(
      subExpiry,
      subscriptionJson?['subscription_status']?.toString(),
    );

    return Profile(
      id: profileCode,
      uniqueId: (json['unique_id'] ?? '').toString(),
      backendId: (json['id'] as num?)?.toInt(),
      userId: (json['user_id'] as num?)?.toInt(),
      gender: gender,
      username: (json['username'] ?? profileCode.toLowerCase()).toString(),
      isLoggedIn: json['is_logged_in'] == true,
      lastLoginAt: json['last_login_at'] != null
          ? parseDate(json['last_login_at'])
          : null,
      accountStatus: parseAccountStatus(json['profile_status']),
      subscriptionStatus: subStatus,
      subscriptionStart: subStart,
      subscriptionExpiry: subExpiry,
      createdAt: createdAt,
      updatedAt: parseDate(json['updated_at'], fallback: createdAt),
      fullName: (json['full_name'] ?? '').toString(),
      dateOfBirth: parseDate(json['date_of_birth'], fallback: DateTime(1998, 1, 1)),
      height: formatHeightFromCm((json['height_cm'] as num?)?.toInt()),
      maritalStatus: (json['marital_status'] ?? 'Never Married').toString(),
      religion: (json['religion'] ?? 'Hindu').toString(),
      caste: (json['caste'] ?? 'Padmashali').toString(),
      gotra: (json['gotra'] ?? '').toString(),
      motherTongue: (json['mother_tongue'] ?? '').toString(),
      knownLanguages: (json['known_languages'] ?? '').toString(),
      timeOfBirth: (horoscope['time_of_birth'] ?? '')
          .toString()
          .trim()
          .replaceAllMapped(
            RegExp(r'\b(AM|PM)(?:\s+\1)+\b', caseSensitive: false),
            (m) => m.group(1)!.toUpperCase(),
          ),
      placeOfBirth: (horoscope['place_of_birth'] ?? '').toString(),
      rashi: (horoscope['rashi'] ?? '').toString(),
      contactNumber: (json['contact_number'] ?? '').toString(),
      contactNumber2: (json['contact_number_2'] ?? '').toString(),
      contactNumber3: (json['contact_number_3'] ?? '').toString(),
      addressLine: (address['full_address'] ?? '').toString(),
      qualification: (json['education'] ?? '').toString(),
      occupation: (json['occupation'] ?? '').toString(),
      employerOrBusiness: (json['employer_or_business'] ?? '').toString(),
      annualIncome: formatIncome(json['income']),
      fatherNameAndOccupation: (family['father'] ?? '').toString(),
      motherNameAndOccupation: (family['mother'] ?? '').toString(),
      brothers: (family['brothers'] ?? '').toString(),
      brotherDetails: (family['brother_details'] ?? '').toString(),
      sisters: (family['sisters'] ?? '').toString(),
      sisterDetails: (family['sister_details'] ?? '').toString(),
      city: (address['city'] ?? '').toString(),
      state: (address['state'] ?? '').toString(),
      country: (address['country'] ?? 'India').toString(),
      otherDetails: (json['other_details'] ?? '').toString(),
      adminRemarks: (json['admin_remarks'] ?? '').toString(),
      photos: photos,
      kundliPhoto: kundliPhoto,
    );
  }

  static Map<String, dynamic> profileToPayload(Profile p) {
    String? nonEmpty(String s) => s.trim().isEmpty ? null : s.trim();

    final city = p.city.trim();
    final state = p.state.trim();
    final country = p.country.trim();

    return {
      'full_name': p.fullName.trim(),
      'unique_id': nonEmpty(p.uniqueId),
      'date_of_birth': toIsoDate(p.dateOfBirth),
      'height_cm': parseHeightToCm(p.height),
      'marital_status': nonEmpty(p.maritalStatus),
      'religion': nonEmpty(p.religion),
      'caste': nonEmpty(p.caste),
      'gotra': nonEmpty(p.gotra),
      'mother_tongue': nonEmpty(p.motherTongue),
      'known_languages': nonEmpty(p.knownLanguages),
      'contact_number': nonEmpty(p.contactNumber),
      'contact_number_2': nonEmpty(p.contactNumber2),
      'contact_number_3': nonEmpty(p.contactNumber3),
      'education': nonEmpty(p.qualification),
      'occupation': nonEmpty(p.occupation),
      'employer_or_business': nonEmpty(p.employerOrBusiness),
      'income': nonEmpty(p.annualIncome),
      'address': {
        'full_address': p.addressLine.trim(),
        'city': city,
        'state': state,
        'country': country,
      },
      'horoscope_details': {
        'time_of_birth': p.timeOfBirth.trim(),
        'place_of_birth': p.placeOfBirth.trim(),
        'rashi': p.rashi.trim(),
      },
      'family_details': {
        'father': p.fatherNameAndOccupation.trim(),
        'mother': p.motherNameAndOccupation.trim(),
        'brothers': p.brothers.trim(),
        'brother_details': p.brotherDetails.trim(),
        'sisters': p.sisters.trim(),
        'sister_details': p.sisterDetails.trim(),
      },
      'other_details': nonEmpty(p.otherDetails),
    };
  }
}
