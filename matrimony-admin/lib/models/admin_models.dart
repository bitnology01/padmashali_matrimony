enum ProfileGender { bride, groom }

enum AccountStatus { active, suspended, deactivated }

enum SubscriptionStatus { active, expiringSoon, expired }

enum PaymentMode { cash, upi, bankTransfer, other }

enum PaymentStatus { paid, unpaid, partial, refunded }

enum MatchRequestStatus { adminPending, pending, accepted, rejected, cancelled }

const List<String> kRashiOptions = [
  'Mesha (Aries)',
  'Vrishabha (Taurus)',
  'Mithuna (Gemini)',
  'Karka (Cancer)',
  'Simha (Leo)',
  'Kanya (Virgo)',
  'Tula (Libra)',
  'Vrishchika (Scorpio)',
  'Dhanu (Sagittarius)',
  'Makara (Capricorn)',
  'Kumbha (Aquarius)',
  'Meena (Pisces)',
];

const List<String> kNakshatraOptions = [
  'Ashwini',
  'Bharani',
  'Krittika',
  'Rohini',
  'Mrigashira',
  'Ardra',
  'Punarvasu',
  'Pushya',
  'Ashlesha',
  'Magha',
  'Purva Phalguni',
  'Uttara Phalguni',
  'Hasta',
  'Chitra',
  'Swati',
  'Vishakha',
  'Anuradha',
  'Jyeshtha',
  'Mula',
  'Purva Ashadha',
  'Uttara Ashadha',
  'Shravana',
  'Dhanishta',
  'Shatabhisha',
  'Purva Bhadrapada',
  'Uttara Bhadrapada',
  'Revati',
];

class ProfilePhoto {
  final String id;
  final int? backendId;
  final String label;
  final String? imageUrl;
  final String? cloudinaryPublicId;
  final bool isPrimary;

  const ProfilePhoto({
    required this.id,
    this.backendId,
    required this.label,
    this.imageUrl,
    this.cloudinaryPublicId,
    this.isPrimary = false,
  });

  ProfilePhoto copyWith({
    String? id,
    int? backendId,
    String? label,
    String? imageUrl,
    String? cloudinaryPublicId,
    bool? isPrimary,
  }) {
    return ProfilePhoto(
      id: id ?? this.id,
      backendId: backendId ?? this.backendId,
      label: label ?? this.label,
      imageUrl: imageUrl ?? this.imageUrl,
      cloudinaryPublicId: cloudinaryPublicId ?? this.cloudinaryPublicId,
      isPrimary: isPrimary ?? this.isPrimary,
    );
  }
}

class Profile {
  final String id; // e.g., BRD1001, GRM1001
  final int? backendId;
  final int? userId;
  final ProfileGender gender;
  final String username;
  final String currentPassword;
  final bool isLoggedIn;
  final AccountStatus accountStatus;
  final SubscriptionStatus subscriptionStatus;
  final DateTime subscriptionStart;
  final DateTime subscriptionExpiry;
  final DateTime createdAt;
  final DateTime updatedAt;

  // 1. Basic
  final String fullName;
  final DateTime dateOfBirth;
  final String height;
  final String weight;
  final String maritalStatus;
  final String motherTongue;
  final String knownLanguages;

  // 2. Community
  final String religion;
  final String caste;
  final String gotra;
  final String communityDetails;

  // 3. Horoscope
  final String timeOfBirth;
  final String placeOfBirth;
  final String rashi;
  final String nakshatra;
  final String pada;
  final String manglik;
  final String grahaDetails;
  final String kundliImageUrl;

  // 4. Education & Career
  final String qualification;
  final String institution; // College
  final String educationField; // Field
  final String occupation;
  final String employerOrBusiness; // Company
  final String workLocation;
  final String annualIncome;

  // 5. Family
  final String fatherNameAndOccupation;
  final String fatherAge;
  final String motherNameAndOccupation;
  final String motherAge;
  final String brothers;
  final String brotherDetails;
  final String sisters;
  final String sisterDetails;
  final String nativePlace;
  final String familyTypeAndLocation;
  final String familyNotes;

  // 6. Lifestyle & Location
  final String diet;
  final String smoking;
  final String drinking;
  final String hobbies;
  final String city;
  final String state;
  final String country;
  final String willingToRelocate;
  final String currentLocation;

  // 7. Contact & Address
  final String contactNumber; // Mobile number
  final String whatsappNumber;
  final String email;
  final String addressLine;

  // Optional / Legacy
  final String preferredAgeRange;
  final String preferredHeightRange;
  final String preferredEducation;
  final String preferredOccupation;
  final String preferredLocation;
  final String preferredOther;
  final String aboutMe;
  final String otherDetails;
  final String adminRemarks; // Private to Admin

  // Photos (max 3)
  final String? avatarAsset;
  final List<ProfilePhoto> photos;

  const Profile({
    required this.id,
    this.backendId,
    this.userId,
    required this.gender,
    required this.username,
    this.currentPassword = '',
    this.isLoggedIn = false,
    required this.accountStatus,
    required this.subscriptionStatus,
    required this.subscriptionStart,
    required this.subscriptionExpiry,
    required this.createdAt,
    required this.updatedAt,
    required this.fullName,
    required this.dateOfBirth,
    required this.height,
    this.weight = '',
    required this.maritalStatus,
    this.religion = 'Hindu',
    this.caste = 'Padmashali',
    this.gotra = '',
    this.communityDetails = '',
    required this.motherTongue,
    this.knownLanguages = '',
    this.timeOfBirth = '',
    this.placeOfBirth = '',
    this.rashi = '',
    this.nakshatra = '',
    this.pada = '',
    this.manglik = '',
    this.grahaDetails = '',
    this.kundliImageUrl = '',
    required this.nativePlace,
    this.currentLocation = '',
    required this.contactNumber,
    this.whatsappNumber = '',
    this.email = '',
    this.addressLine = '',
    required this.qualification,
    required this.institution,
    this.educationField = '',
    required this.occupation,
    required this.employerOrBusiness,
    this.workLocation = '',
    required this.annualIncome,
    required this.fatherNameAndOccupation,
    this.fatherAge = '',
    required this.motherNameAndOccupation,
    this.motherAge = '',
    required this.brothers,
    this.brotherDetails = '',
    required this.sisters,
    this.sisterDetails = '',
    this.familyTypeAndLocation = '',
    this.familyNotes = '',
    this.diet = '',
    this.smoking = '',
    this.drinking = '',
    this.city = '',
    this.state = '',
    this.country = 'India',
    this.willingToRelocate = '',
    this.preferredAgeRange = '',
    this.preferredHeightRange = '',
    this.preferredEducation = '',
    this.preferredOccupation = '',
    this.preferredLocation = '',
    this.preferredOther = '',
    this.aboutMe = '',
    this.hobbies = '',
    this.otherDetails = '',
    this.adminRemarks = '',
    this.avatarAsset,
    this.photos = const [],
  });

  int get age {
    final now = DateTime.now();
    int years = now.year - dateOfBirth.year;
    if (now.month < dateOfBirth.month ||
        (now.month == dateOfBirth.month && now.day < dateOfBirth.day)) {
      years--;
    }
    return years;
  }

  int get daysRemaining {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final expiry = DateTime(
        subscriptionExpiry.year, subscriptionExpiry.month, subscriptionExpiry.day);
    return expiry.difference(today).inDays;
  }

  SubscriptionStatus get effectiveSubscriptionStatus {
    final days = daysRemaining;
    if (days < 0) return SubscriptionStatus.expired;
    if (days <= 10) return SubscriptionStatus.expiringSoon;
    return SubscriptionStatus.active;
  }

  String? get primaryImageUrl {
    for (final ph in photos) {
      if (ph.isPrimary && ph.imageUrl != null && ph.imageUrl!.isNotEmpty) {
        return ph.imageUrl;
      }
    }
    for (final ph in photos) {
      if (ph.imageUrl != null && ph.imageUrl!.isNotEmpty) {
        return ph.imageUrl;
      }
    }
    return null;
  }

  Profile copyWith({
    int? backendId,
    int? userId,
    String? currentPassword,
    bool? isLoggedIn,
    AccountStatus? accountStatus,
    SubscriptionStatus? subscriptionStatus,
    DateTime? subscriptionStart,
    DateTime? subscriptionExpiry,
    DateTime? updatedAt,
    String? fullName,
    DateTime? dateOfBirth,
    String? height,
    String? weight,
    String? maritalStatus,
    String? religion,
    String? caste,
    String? gotra,
    String? communityDetails,
    String? motherTongue,
    String? knownLanguages,
    String? timeOfBirth,
    String? placeOfBirth,
    String? rashi,
    String? nakshatra,
    String? pada,
    String? manglik,
    String? grahaDetails,
    String? kundliImageUrl,
    String? nativePlace,
    String? currentLocation,
    String? contactNumber,
    String? whatsappNumber,
    String? email,
    String? addressLine,
    String? qualification,
    String? institution,
    String? educationField,
    String? occupation,
    String? employerOrBusiness,
    String? workLocation,
    String? annualIncome,
    String? fatherNameAndOccupation,
    String? fatherAge,
    String? motherNameAndOccupation,
    String? motherAge,
    String? brothers,
    String? brotherDetails,
    String? sisters,
    String? sisterDetails,
    String? familyTypeAndLocation,
    String? familyNotes,
    String? diet,
    String? smoking,
    String? drinking,
    String? city,
    String? state,
    String? country,
    String? willingToRelocate,
    String? preferredAgeRange,
    String? preferredHeightRange,
    String? preferredEducation,
    String? preferredOccupation,
    String? preferredLocation,
    String? preferredOther,
    String? aboutMe,
    String? hobbies,
    String? otherDetails,
    String? adminRemarks,
    String? avatarAsset,
    List<ProfilePhoto>? photos,
  }) {
    return Profile(
      id: id,
      backendId: backendId ?? this.backendId,
      userId: userId ?? this.userId,
      gender: gender,
      username: username,
      currentPassword: currentPassword ?? this.currentPassword,
      isLoggedIn: isLoggedIn ?? this.isLoggedIn,
      accountStatus: accountStatus ?? this.accountStatus,
      subscriptionStatus: subscriptionStatus ?? this.subscriptionStatus,
      subscriptionStart: subscriptionStart ?? this.subscriptionStart,
      subscriptionExpiry: subscriptionExpiry ?? this.subscriptionExpiry,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      fullName: fullName ?? this.fullName,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      height: height ?? this.height,
      weight: weight ?? this.weight,
      maritalStatus: maritalStatus ?? this.maritalStatus,
      religion: religion ?? this.religion,
      caste: caste ?? this.caste,
      gotra: gotra ?? this.gotra,
      communityDetails: communityDetails ?? this.communityDetails,
      motherTongue: motherTongue ?? this.motherTongue,
      knownLanguages: knownLanguages ?? this.knownLanguages,
      timeOfBirth: timeOfBirth ?? this.timeOfBirth,
      placeOfBirth: placeOfBirth ?? this.placeOfBirth,
      rashi: rashi ?? this.rashi,
      nakshatra: nakshatra ?? this.nakshatra,
      pada: pada ?? this.pada,
      manglik: manglik ?? this.manglik,
      grahaDetails: grahaDetails ?? this.grahaDetails,
      kundliImageUrl: kundliImageUrl ?? this.kundliImageUrl,
      nativePlace: nativePlace ?? this.nativePlace,
      currentLocation: currentLocation ?? this.currentLocation,
      contactNumber: contactNumber ?? this.contactNumber,
      whatsappNumber: whatsappNumber ?? this.whatsappNumber,
      email: email ?? this.email,
      addressLine: addressLine ?? this.addressLine,
      qualification: qualification ?? this.qualification,
      institution: institution ?? this.institution,
      educationField: educationField ?? this.educationField,
      occupation: occupation ?? this.occupation,
      employerOrBusiness: employerOrBusiness ?? this.employerOrBusiness,
      workLocation: workLocation ?? this.workLocation,
      annualIncome: annualIncome ?? this.annualIncome,
      fatherNameAndOccupation:
          fatherNameAndOccupation ?? this.fatherNameAndOccupation,
      fatherAge: fatherAge ?? this.fatherAge,
      motherNameAndOccupation:
          motherNameAndOccupation ?? this.motherNameAndOccupation,
      motherAge: motherAge ?? this.motherAge,
      brothers: brothers ?? this.brothers,
      brotherDetails: brotherDetails ?? this.brotherDetails,
      sisters: sisters ?? this.sisters,
      sisterDetails: sisterDetails ?? this.sisterDetails,
      familyTypeAndLocation:
          familyTypeAndLocation ?? this.familyTypeAndLocation,
      familyNotes: familyNotes ?? this.familyNotes,
      diet: diet ?? this.diet,
      smoking: smoking ?? this.smoking,
      drinking: drinking ?? this.drinking,
      city: city ?? this.city,
      state: state ?? this.state,
      country: country ?? this.country,
      willingToRelocate: willingToRelocate ?? this.willingToRelocate,
      preferredAgeRange: preferredAgeRange ?? this.preferredAgeRange,
      preferredHeightRange: preferredHeightRange ?? this.preferredHeightRange,
      preferredEducation: preferredEducation ?? this.preferredEducation,
      preferredOccupation: preferredOccupation ?? this.preferredOccupation,
      preferredLocation: preferredLocation ?? this.preferredLocation,
      preferredOther: preferredOther ?? this.preferredOther,
      aboutMe: aboutMe ?? this.aboutMe,
      hobbies: hobbies ?? this.hobbies,
      otherDetails: otherDetails ?? this.otherDetails,
      adminRemarks: adminRemarks ?? this.adminRemarks,
      avatarAsset: avatarAsset ?? this.avatarAsset,
      photos: photos ?? this.photos,
    );
  }
}

class PaymentRecord {
  final String id;
  final String receiptNumber;
  final String profileId;
  final String customerName;
  final double amount;
  final DateTime paymentDate;
  final PaymentMode paymentMode;
  final String transactionReference;
  final DateTime subscriptionStart;
  final DateTime subscriptionExpiry;
  final PaymentStatus status;
  final String adminRemarks;
  final String? correctionNote;
  final bool billGenerated;

  const PaymentRecord({
    required this.id,
    required this.receiptNumber,
    required this.profileId,
    required this.customerName,
    required this.amount,
    required this.paymentDate,
    required this.paymentMode,
    this.transactionReference = '',
    required this.subscriptionStart,
    required this.subscriptionExpiry,
    required this.status,
    this.adminRemarks = '',
    this.correctionNote,
    this.billGenerated = false,
  });

  PaymentRecord copyWith({
    double? amount,
    DateTime? paymentDate,
    PaymentStatus? status,
    String? adminRemarks,
    String? correctionNote,
    bool? billGenerated,
  }) {
    return PaymentRecord(
      id: id,
      receiptNumber: receiptNumber,
      profileId: profileId,
      customerName: customerName,
      amount: amount ?? this.amount,
      paymentDate: paymentDate ?? this.paymentDate,
      paymentMode: paymentMode,
      transactionReference: transactionReference,
      subscriptionStart: subscriptionStart,
      subscriptionExpiry: subscriptionExpiry,
      status: status ?? this.status,
      adminRemarks: adminRemarks ?? this.adminRemarks,
      correctionNote: correctionNote ?? this.correctionNote,
      billGenerated: billGenerated ?? this.billGenerated,
    );
  }
}

class MatchRequest {
  final String id;
  final String brideId;
  final String brideName;
  final String groomId;
  final String groomName;
  final DateTime requestDate;
  final DateTime? responseDate;
  final MatchRequestStatus status;
  final bool flaggedUnusual;
  final List<String> interactionTimeline;

  const MatchRequest({
    required this.id,
    required this.brideId,
    required this.brideName,
    required this.groomId,
    required this.groomName,
    required this.requestDate,
    this.responseDate,
    required this.status,
    this.flaggedUnusual = false,
    this.interactionTimeline = const [],
  });

  MatchRequest copyWith({bool? flaggedUnusual}) {
    return MatchRequest(
      id: id,
      brideId: brideId,
      brideName: brideName,
      groomId: groomId,
      groomName: groomName,
      requestDate: requestDate,
      responseDate: responseDate,
      status: status,
      flaggedUnusual: flaggedUnusual ?? this.flaggedUnusual,
      interactionTimeline: interactionTimeline,
    );
  }
}

class AdminNotification {
  final String id;
  final String title;
  final String message;
  final String type;
  final DateTime timestamp;
  final bool isRead;

  const AdminNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    required this.timestamp,
    this.isRead = false,
  });

  AdminNotification copyWith({bool? isRead}) {
    return AdminNotification(
      id: id,
      title: title,
      message: message,
      type: type,
      timestamp: timestamp,
      isRead: isRead ?? this.isRead,
    );
  }
}

class ActivityLogEntry {
  final String id;
  final String adminUser;
  final String action;
  final String target;
  final DateTime timestamp;

  const ActivityLogEntry({
    required this.id,
    required this.adminUser,
    required this.action,
    required this.target,
    required this.timestamp,
  });
}

class AppSettingsData {
  final int defaultSubscriptionDays;
  final int defaultSubscriptionMonths;
  final int reminderLeadDays;
  final int maxPhotosPerProfile;
  final bool requireGroomSubscription;
  final bool marathiOcrEnabled;
  final String bitnologyWebsiteUrl;
  final String appDownloadLink;

  const AppSettingsData({
    this.defaultSubscriptionDays = 365,
    this.defaultSubscriptionMonths = 12,
    this.reminderLeadDays = 7,
    this.maxPhotosPerProfile = 4,
    this.requireGroomSubscription = false,
    this.marathiOcrEnabled = true,
    this.bitnologyWebsiteUrl = 'https://bitnology.in',
    this.appDownloadLink = 'https://padmashalimatrimony.in/app',
  });

  AppSettingsData copyWith({
    int? defaultSubscriptionDays,
    int? defaultSubscriptionMonths,
    int? reminderLeadDays,
    int? maxPhotosPerProfile,
    bool? requireGroomSubscription,
    bool? marathiOcrEnabled,
    String? bitnologyWebsiteUrl,
    String? appDownloadLink,
  }) {
    final nextMonths = defaultSubscriptionMonths ??
        (defaultSubscriptionDays != null
            ? (defaultSubscriptionDays / 30).round().clamp(1, 36)
            : this.defaultSubscriptionMonths);
    final nextDays = defaultSubscriptionDays ??
        (defaultSubscriptionMonths != null
            ? defaultSubscriptionMonths * 30
            : this.defaultSubscriptionDays);
    return AppSettingsData(
      defaultSubscriptionDays: nextDays,
      defaultSubscriptionMonths: nextMonths,
      reminderLeadDays: reminderLeadDays ?? this.reminderLeadDays,
      maxPhotosPerProfile: maxPhotosPerProfile ?? this.maxPhotosPerProfile,
      requireGroomSubscription:
          requireGroomSubscription ?? this.requireGroomSubscription,
      marathiOcrEnabled: marathiOcrEnabled ?? this.marathiOcrEnabled,
      bitnologyWebsiteUrl: bitnologyWebsiteUrl ?? this.bitnologyWebsiteUrl,
      appDownloadLink: appDownloadLink ?? this.appDownloadLink,
    );
  }
}

class DashboardStats {
  final int totalBrides;
  final int totalGrooms;
  final int activeProfiles;
  final int expiredSubscriptions;
  final int totalRequests;
  final int pendingRequests;
  final int acceptedRequests;
  final int rejectedRequests;

  const DashboardStats({
    this.totalBrides = 0,
    this.totalGrooms = 0,
    this.activeProfiles = 0,
    this.expiredSubscriptions = 0,
    this.totalRequests = 0,
    this.pendingRequests = 0,
    this.acceptedRequests = 0,
    this.rejectedRequests = 0,
  });
}

class CompanyDetailsData {
  final String companyName;
  final String tagline;
  final String phone;
  final String email;
  final String address;
  final String termsSummary;
  final String privacySummary;
  final String digitalSignatureUrl;

  const CompanyDetailsData({
    required this.companyName,
    required this.tagline,
    required this.phone,
    required this.email,
    required this.address,
    required this.termsSummary,
    required this.privacySummary,
    this.digitalSignatureUrl = '',
  });

  CompanyDetailsData copyWith({
    String? companyName,
    String? tagline,
    String? phone,
    String? email,
    String? address,
    String? termsSummary,
    String? privacySummary,
    String? digitalSignatureUrl,
  }) {
    return CompanyDetailsData(
      companyName: companyName ?? this.companyName,
      tagline: tagline ?? this.tagline,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      address: address ?? this.address,
      termsSummary: termsSummary ?? this.termsSummary,
      privacySummary: privacySummary ?? this.privacySummary,
      digitalSignatureUrl: digitalSignatureUrl ?? this.digitalSignatureUrl,
    );
  }
}
