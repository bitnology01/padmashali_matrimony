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
  'Unknown',
];

class ProfilePhoto {
  final String id;
  final int? backendId;
  final String label;
  final String? imageUrl;
  final String? thumbnailUrl;
  final String? cloudinaryPublicId;
  final bool isPrimary;

  const ProfilePhoto({
    required this.id,
    this.backendId,
    required this.label,
    this.imageUrl,
    this.thumbnailUrl,
    this.cloudinaryPublicId,
    this.isPrimary = false,
  });

  String? get preferredThumbnailUrl =>
      (thumbnailUrl != null && thumbnailUrl!.isNotEmpty)
          ? thumbnailUrl
          : imageUrl;

  ProfilePhoto copyWith({
    String? id,
    int? backendId,
    String? label,
    String? imageUrl,
    String? thumbnailUrl,
    String? cloudinaryPublicId,
    bool? isPrimary,
  }) {
    return ProfilePhoto(
      id: id ?? this.id,
      backendId: backendId ?? this.backendId,
      label: label ?? this.label,
      imageUrl: imageUrl ?? this.imageUrl,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      cloudinaryPublicId: cloudinaryPublicId ?? this.cloudinaryPublicId,
      isPrimary: isPrimary ?? this.isPrimary,
    );
  }
}

class Profile {
  final String id; // e.g., BRD1001, GRM1001
  final String uniqueId; // Admin-assigned login Unique ID
  final int? backendId;
  final int? userId;
  final ProfileGender gender;
  final String username;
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
  final String motherNameAndOccupation;
  final String brothers;
  final String brotherDetails;
  final String sisters;
  final String sisterDetails;
  final String nativePlace;
  final String familyTypeAndLocation;
  final String familyNotes;

  // 6. Contact & Address
  final String contactNumber; // Phone 1
  final String contactNumber2; // Phone 2
  final String contactNumber3; // Phone 3
  final String whatsappNumber;
  final String addressLine;
  final String city;
  final String state;
  final String country;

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
  final ProfilePhoto? kundliPhoto;

  const Profile({
    required this.id,
    this.uniqueId = '',
    this.backendId,
    this.userId,
    required this.gender,
    required this.username,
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
    required this.nativePlace,
    required this.contactNumber,
    this.contactNumber2 = '',
    this.contactNumber3 = '',
    this.whatsappNumber = '',
    this.addressLine = '',
    required this.qualification,
    required this.institution,
    this.educationField = '',
    required this.occupation,
    required this.employerOrBusiness,
    this.workLocation = '',
    required this.annualIncome,
    required this.fatherNameAndOccupation,
    required this.motherNameAndOccupation,
    required this.brothers,
    this.brotherDetails = '',
    required this.sisters,
    this.sisterDetails = '',
    this.familyTypeAndLocation = '',
    this.familyNotes = '',
    this.city = '',
    this.state = '',
    this.country = 'India',
    this.preferredAgeRange = '',
    this.preferredHeightRange = '',
    this.preferredEducation = '',
    this.preferredOccupation = '',
    this.preferredLocation = '',
    this.preferredOther = '',
    this.aboutMe = '',
    this.otherDetails = '',
    this.adminRemarks = '',
    this.avatarAsset,
    this.photos = const [],
    this.kundliPhoto,
  });

  String get displayLocation =>
      [city, state, country].where((e) => e.trim().isNotEmpty).join(', ');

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

  String? get primaryThumbnailUrl {
    for (final ph in photos) {
      final thumb = ph.preferredThumbnailUrl;
      if (ph.isPrimary && thumb != null && thumb.isNotEmpty) {
        return thumb;
      }
    }
    for (final ph in photos) {
      final thumb = ph.preferredThumbnailUrl;
      if (thumb != null && thumb.isNotEmpty) {
        return thumb;
      }
    }
    return null;
  }

  Profile copyWith({
    String? uniqueId,
    int? backendId,
    int? userId,
    bool? isLoggedIn,
    AccountStatus? accountStatus,
    SubscriptionStatus? subscriptionStatus,
    DateTime? subscriptionStart,
    DateTime? subscriptionExpiry,
    DateTime? updatedAt,
    String? fullName,
    DateTime? dateOfBirth,
    String? height,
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
    String? nativePlace,
    String? contactNumber,
    String? contactNumber2,
    String? contactNumber3,
    String? whatsappNumber,
    String? addressLine,
    String? qualification,
    String? institution,
    String? educationField,
    String? occupation,
    String? employerOrBusiness,
    String? workLocation,
    String? annualIncome,
    String? fatherNameAndOccupation,
    String? motherNameAndOccupation,
    String? brothers,
    String? brotherDetails,
    String? sisters,
    String? sisterDetails,
    String? familyTypeAndLocation,
    String? familyNotes,
    String? city,
    String? state,
    String? country,
    String? preferredAgeRange,
    String? preferredHeightRange,
    String? preferredEducation,
    String? preferredOccupation,
    String? preferredLocation,
    String? preferredOther,
    String? aboutMe,
    String? otherDetails,
    String? adminRemarks,
    String? avatarAsset,
    List<ProfilePhoto>? photos,
    ProfilePhoto? kundliPhoto,
  }) {
    return Profile(
      id: id,
      uniqueId: uniqueId ?? this.uniqueId,
      backendId: backendId ?? this.backendId,
      userId: userId ?? this.userId,
      gender: gender,
      username: username,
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
      nativePlace: nativePlace ?? this.nativePlace,
      contactNumber: contactNumber ?? this.contactNumber,
      contactNumber2: contactNumber2 ?? this.contactNumber2,
      contactNumber3: contactNumber3 ?? this.contactNumber3,
      whatsappNumber: whatsappNumber ?? this.whatsappNumber,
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
      motherNameAndOccupation:
          motherNameAndOccupation ?? this.motherNameAndOccupation,
      brothers: brothers ?? this.brothers,
      brotherDetails: brotherDetails ?? this.brotherDetails,
      sisters: sisters ?? this.sisters,
      sisterDetails: sisterDetails ?? this.sisterDetails,
      familyTypeAndLocation:
          familyTypeAndLocation ?? this.familyTypeAndLocation,
      familyNotes: familyNotes ?? this.familyNotes,
      city: city ?? this.city,
      state: state ?? this.state,
      country: country ?? this.country,
      preferredAgeRange: preferredAgeRange ?? this.preferredAgeRange,
      preferredHeightRange: preferredHeightRange ?? this.preferredHeightRange,
      preferredEducation: preferredEducation ?? this.preferredEducation,
      preferredOccupation: preferredOccupation ?? this.preferredOccupation,
      preferredLocation: preferredLocation ?? this.preferredLocation,
      preferredOther: preferredOther ?? this.preferredOther,
      aboutMe: aboutMe ?? this.aboutMe,
      otherDetails: otherDetails ?? this.otherDetails,
      adminRemarks: adminRemarks ?? this.adminRemarks,
      avatarAsset: avatarAsset ?? this.avatarAsset,
      photos: photos ?? this.photos,
      kundliPhoto: kundliPhoto ?? this.kundliPhoto,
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
  final String? adminAction;
  final DateTime? adminActionDate;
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
    this.adminAction,
    this.adminActionDate,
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
      adminAction: adminAction,
      adminActionDate: adminActionDate,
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
  final String applicationWorkingVideoUrl;

  const AppSettingsData({
    this.defaultSubscriptionDays = 365,
    this.defaultSubscriptionMonths = 12,
    this.reminderLeadDays = 7,
    this.maxPhotosPerProfile = 4,
    this.requireGroomSubscription = false,
    this.marathiOcrEnabled = true,
    this.bitnologyWebsiteUrl = 'https://bitnology.in',
    this.appDownloadLink = 'https://padmashalimatrimony.in/app',
    this.applicationWorkingVideoUrl = '',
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
    String? applicationWorkingVideoUrl,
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
      applicationWorkingVideoUrl:
          applicationWorkingVideoUrl ?? this.applicationWorkingVideoUrl,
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

class SharedProfileRecord {
  final int id;
  final int sharedProfileId;
  final int recipientProfileId;
  final DateTime sharedAt;
  final Profile? sharedProfile;
  final Profile? recipientProfile;

  const SharedProfileRecord({
    required this.id,
    required this.sharedProfileId,
    required this.recipientProfileId,
    required this.sharedAt,
    this.sharedProfile,
    this.recipientProfile,
  });
}

class AdvertisementItem {
  final int id;
  final String title;
  final String imageUrl;
  final int displayOrder;
  final DateTime createdAt;

  const AdvertisementItem({
    required this.id,
    this.title = '',
    required this.imageUrl,
    this.displayOrder = 0,
    required this.createdAt,
  });
}
