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
    if (cleaned.toLowerCase().contains('lpa') || cleaned.toLowerCase().contains('lakh')) {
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
    return DateTime.tryParse(value.toString()) ?? (fallback ?? DateTime.now());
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

  static PaymentMode parsePaymentMode(dynamic value) {
    switch ((value ?? '').toString().toLowerCase()) {
      case 'cash':
        return PaymentMode.cash;
      case 'upi':
        return PaymentMode.upi;
      case 'bank transfer':
      case 'bank_transfer':
        return PaymentMode.bankTransfer;
      default:
        return PaymentMode.other;
    }
  }

  static String paymentModeToApi(PaymentMode mode) {
    switch (mode) {
      case PaymentMode.cash:
        return 'Cash';
      case PaymentMode.upi:
        return 'UPI';
      case PaymentMode.bankTransfer:
        return 'Bank Transfer';
      case PaymentMode.other:
        return 'Other';
    }
  }

  static PaymentStatus parsePaymentStatus(dynamic value) {
    switch ((value ?? '').toString().toLowerCase()) {
      case 'paid':
        return PaymentStatus.paid;
      case 'unpaid':
        return PaymentStatus.unpaid;
      case 'partial':
        return PaymentStatus.partial;
      case 'refunded':
        return PaymentStatus.refunded;
      default:
        return PaymentStatus.paid;
    }
  }

  static String paymentStatusToApi(PaymentStatus status) {
    switch (status) {
      case PaymentStatus.paid:
        return 'Paid';
      case PaymentStatus.unpaid:
        return 'Unpaid';
      case PaymentStatus.partial:
        return 'Partial';
      case PaymentStatus.refunded:
        return 'Refunded';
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
    final prefs = (json['partner_preferences'] as Map?)?.cast<String, dynamic>() ?? {};
    final address = (json['address'] as Map?)?.cast<String, dynamic>() ?? {};
    final horoscope = (json['horoscope_details'] as Map?)?.cast<String, dynamic>() ?? {};
    final lifestyle = (json['lifestyle_details'] as Map?)?.cast<String, dynamic>() ?? {};

    final imagesRaw = (json['images'] as List?) ?? const [];
    final photos = imagesRaw.map((img) {
      final m = (img as Map).cast<String, dynamic>();
      return ProfilePhoto(
        id: m['id'].toString(),
        backendId: (m['id'] as num?)?.toInt(),
        label: (m['is_primary'] == true) ? 'Primary' : 'Photo ${m['display_order'] ?? ''}',
        imageUrl: m['image_url']?.toString(),
        cloudinaryPublicId: m['cloudinary_public_id']?.toString(),
        isPrimary: m['is_primary'] == true,
      );
    }).toList();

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
      backendId: (json['id'] as num?)?.toInt(),
      userId: (json['user_id'] as num?)?.toInt(),
      gender: gender,
      username: (json['username'] ?? profileCode.toLowerCase()).toString(),
      currentPassword: (json['current_password'] ?? '').toString(),
      isLoggedIn: json['is_logged_in'] == true,
      accountStatus: parseAccountStatus(json['profile_status']),
      subscriptionStatus: subStatus,
      subscriptionStart: subStart,
      subscriptionExpiry: subExpiry,
      createdAt: createdAt,
      updatedAt: parseDate(json['updated_at'], fallback: createdAt),
      fullName: (json['full_name'] ?? '').toString(),
      dateOfBirth: parseDate(json['date_of_birth'], fallback: DateTime(1998, 1, 1)),
      height: formatHeightFromCm((json['height_cm'] as num?)?.toInt()),
      weight: json['weight_kg'] != null ? '${json['weight_kg']} kg' : '',
      maritalStatus: (json['marital_status'] ?? 'Never Married').toString(),
      religion: (json['religion'] ?? 'Hindu').toString(),
      caste: (json['caste'] ?? 'Padmashali').toString(),
      gotra: (json['gotra'] ?? '').toString(),
      communityDetails: (json['community_details'] ?? '').toString(),
      motherTongue: (json['mother_tongue'] ?? '').toString(),
      knownLanguages: (json['known_languages'] ?? '').toString(),
      timeOfBirth: (horoscope['time_of_birth'] ?? '').toString(),
      placeOfBirth: (horoscope['place_of_birth'] ?? '').toString(),
      rashi: (horoscope['rashi'] ?? '').toString(),
      nakshatra: (horoscope['nakshatra'] ?? '').toString(),
      pada: (horoscope['pada'] ?? '').toString(),
      manglik: (horoscope['manglik'] ?? '').toString(),
      grahaDetails: (horoscope['graha_details'] ?? '').toString(),
      kundliImageUrl: (horoscope['kundli_image_url'] ?? '').toString(),
      nativePlace: (json['native_place'] ?? '').toString(),
      currentLocation: (json['current_location'] ?? address['city'] ?? '').toString(),
      contactNumber: (json['contact_number'] ?? '').toString(),
      whatsappNumber: (json['whatsapp_number'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      addressLine: (address['full_address'] ?? '').toString(),
      qualification: (json['education'] ?? '').toString(),
      institution: (json['institution'] ?? '').toString(),
      educationField: (json['education_field'] ?? '').toString(),
      occupation: (json['occupation'] ?? '').toString(),
      employerOrBusiness: (json['employer_or_business'] ?? '').toString(),
      workLocation: (json['work_location'] ?? '').toString(),
      annualIncome: formatIncome(json['income']),
      fatherNameAndOccupation: (family['father'] ?? '').toString(),
      fatherAge: (family['father_age'] ?? '').toString(),
      motherNameAndOccupation: (family['mother'] ?? '').toString(),
      motherAge: (family['mother_age'] ?? '').toString(),
      brothers: (family['brothers'] ?? '').toString(),
      brotherDetails: (family['brother_details'] ?? '').toString(),
      sisters: (family['sisters'] ?? '').toString(),
      sisterDetails: (family['sister_details'] ?? '').toString(),
      familyTypeAndLocation: (family['family_type_and_location'] ?? '').toString(),
      familyNotes: (family['family_notes'] ?? '').toString(),
      diet: (lifestyle['diet'] ?? '').toString(),
      smoking: (lifestyle['smoking'] ?? '').toString(),
      drinking: (lifestyle['drinking'] ?? '').toString(),
      city: (lifestyle['city'] ?? address['city'] ?? '').toString(),
      state: (lifestyle['state'] ?? address['state'] ?? '').toString(),
      country: (lifestyle['country'] ?? address['country'] ?? 'India').toString(),
      willingToRelocate: (lifestyle['willing_to_relocate'] ?? '').toString(),
      preferredAgeRange: (prefs['age_range'] ?? '').toString(),
      preferredHeightRange: (prefs['height_range'] ?? '').toString(),
      preferredEducation: (prefs['education'] ?? '').toString(),
      preferredOccupation: (prefs['occupation'] ?? '').toString(),
      preferredLocation: (prefs['location'] ?? '').toString(),
      preferredOther: (prefs['other'] ?? '').toString(),
      aboutMe: (json['about_me'] ?? '').toString(),
      hobbies: (json['hobbies'] ?? '').toString(),
      otherDetails: (json['other_details'] ?? '').toString(),
      adminRemarks: (json['admin_remarks'] ?? '').toString(),
      photos: photos,
    );
  }

  static int? parseWeightKg(String weightStr) {
    final match = RegExp(r'(\d+)').firstMatch(weightStr.trim());
    if (match == null) return null;
    final val = int.tryParse(match.group(1) ?? '');
    if (val != null && val >= 25 && val <= 250) return val;
    return null;
  }

  static Map<String, dynamic> profileToPayload(Profile p) {
    String? nonEmpty(String s) => s.trim().isEmpty ? null : s.trim();

    final city = p.city.trim();
    final state = p.state.trim();
    final country = p.country.trim();
    final locParts = [city, state, country].where((e) => e.isNotEmpty).toList();
    final computedLocation =
        locParts.isNotEmpty ? locParts.join(', ') : p.currentLocation.trim();

    final communitySummary = [p.religion, p.caste, p.gotra]
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .join(' • ');

    return {
      'full_name': p.fullName.trim(),
      'date_of_birth': toIsoDate(p.dateOfBirth),
      'height_cm': parseHeightToCm(p.height),
      'weight_kg': parseWeightKg(p.weight),
      'marital_status': nonEmpty(p.maritalStatus),
      'religion': nonEmpty(p.religion),
      'caste': nonEmpty(p.caste),
      'gotra': nonEmpty(p.gotra),
      'community_details': nonEmpty(
          communitySummary.isNotEmpty ? communitySummary : p.communityDetails),
      'mother_tongue': nonEmpty(p.motherTongue),
      'known_languages': nonEmpty(p.knownLanguages),
      'native_place': nonEmpty(p.nativePlace),
      'current_location': nonEmpty(computedLocation),
      'contact_number': nonEmpty(p.contactNumber),
      'whatsapp_number': nonEmpty(p.whatsappNumber),
      'email': nonEmpty(p.email),
      'education': nonEmpty(p.qualification),
      'institution': nonEmpty(p.institution),
      'education_field': nonEmpty(p.educationField),
      'occupation': nonEmpty(p.occupation),
      'employer_or_business': nonEmpty(p.employerOrBusiness),
      'work_location': nonEmpty(p.workLocation),
      'income': parseIncome(p.annualIncome),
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
        'nakshatra': p.nakshatra.trim(),
        'pada': p.pada.trim(),
        'manglik': p.manglik.trim(),
        'graha_details': p.grahaDetails.trim(),
        if (p.kundliImageUrl.trim().isNotEmpty)
          'kundli_image_url': p.kundliImageUrl.trim(),
      },
      'family_details': {
        'father': p.fatherNameAndOccupation.trim(),
        'father_age': p.fatherAge.trim(),
        'mother': p.motherNameAndOccupation.trim(),
        'mother_age': p.motherAge.trim(),
        'brothers': p.brothers.trim(),
        'brother_details': p.brotherDetails.trim(),
        'sisters': p.sisters.trim(),
        'sister_details': p.sisterDetails.trim(),
        'family_type_and_location': p.familyTypeAndLocation.trim(),
        'family_notes': p.familyNotes.trim(),
      },
      'lifestyle_details': {
        'diet': p.diet.trim(),
        'smoking': p.smoking.trim(),
        'drinking': p.drinking.trim(),
        'city': city,
        'state': state,
        'country': country,
        'willing_to_relocate': p.willingToRelocate.trim(),
      },
      'partner_preferences': {
        'age_range': p.preferredAgeRange.trim(),
        'height_range': p.preferredHeightRange.trim(),
        'education': p.preferredEducation.trim(),
        'occupation': p.preferredOccupation.trim(),
        'location': p.preferredLocation.trim(),
        'other': p.preferredOther.trim(),
      },
      'about_me': nonEmpty(p.aboutMe),
      'hobbies': nonEmpty(p.hobbies),
      'other_details': nonEmpty(p.otherDetails),
    };
  }
}
