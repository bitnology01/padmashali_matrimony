enum ProfileGender { bride, groom }

enum AccountStatus { active, suspended }

enum SubscriptionStatus { active, expiringSoon, expired }

enum PaymentMode { cash, upi, bankTransfer, other }

enum PaymentStatus { paid, unpaid, partial, refunded }

enum MatchRequestStatus { pending, accepted, rejected, cancelled }

class ProfilePhoto {
  final String id;
  final String label;
  final bool isPrimary;

  const ProfilePhoto({
    required this.id,
    required this.label,
    this.isPrimary = false,
  });

  ProfilePhoto copyWith({String? id, String? label, bool? isPrimary}) {
    return ProfilePhoto(
      id: id ?? this.id,
      label: label ?? this.label,
      isPrimary: isPrimary ?? this.isPrimary,
    );
  }
}

class Profile {
  final String id; // e.g., BRD1001, GRM1001
  final ProfileGender gender;
  final String username;
  final AccountStatus accountStatus;
  final SubscriptionStatus subscriptionStatus;
  final DateTime subscriptionStart;
  final DateTime subscriptionExpiry;
  final DateTime createdAt;
  final DateTime updatedAt;

  // 1. Personal
  final String fullName;
  final DateTime dateOfBirth;
  final String height;
  final String maritalStatus;
  final String communityDetails;
  final String motherTongue;
  final String nativePlace;
  final String currentLocation;
  final String contactNumber;

  // 2. Education & Occupation
  final String qualification;
  final String institution;
  final String occupation;
  final String employerOrBusiness;
  final String workLocation;
  final String annualIncome;

  // 3. Family
  final String fatherNameAndOccupation;
  final String motherNameAndOccupation;
  final String brothers;
  final String sisters;
  final String familyTypeAndLocation;
  final String familyNotes;

  // 4. Partner Preferences (Optional)
  final String preferredAgeRange;
  final String preferredHeightRange;
  final String preferredEducation;
  final String preferredOccupation;
  final String preferredLocation;
  final String preferredOther;

  // 5. Additional
  final String aboutMe;
  final String hobbies;
  final String otherDetails;
  final String adminRemarks; // Private to Admin

  // Photos (max 3)
  final String? avatarAsset;
  final List<ProfilePhoto> photos;

  const Profile({
    required this.id,
    required this.gender,
    required this.username,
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
    required this.communityDetails,
    required this.motherTongue,
    required this.nativePlace,
    required this.currentLocation,
    required this.contactNumber,
    required this.qualification,
    required this.institution,
    required this.occupation,
    required this.employerOrBusiness,
    required this.workLocation,
    required this.annualIncome,
    required this.fatherNameAndOccupation,
    required this.motherNameAndOccupation,
    required this.brothers,
    required this.sisters,
    required this.familyTypeAndLocation,
    required this.familyNotes,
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

  Profile copyWith({
    AccountStatus? accountStatus,
    SubscriptionStatus? subscriptionStatus,
    DateTime? subscriptionStart,
    DateTime? subscriptionExpiry,
    DateTime? updatedAt,
    String? fullName,
    DateTime? dateOfBirth,
    String? height,
    String? maritalStatus,
    String? communityDetails,
    String? motherTongue,
    String? nativePlace,
    String? currentLocation,
    String? contactNumber,
    String? qualification,
    String? institution,
    String? occupation,
    String? employerOrBusiness,
    String? workLocation,
    String? annualIncome,
    String? fatherNameAndOccupation,
    String? motherNameAndOccupation,
    String? brothers,
    String? sisters,
    String? familyTypeAndLocation,
    String? familyNotes,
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
      gender: gender,
      username: username,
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
      communityDetails: communityDetails ?? this.communityDetails,
      motherTongue: motherTongue ?? this.motherTongue,
      nativePlace: nativePlace ?? this.nativePlace,
      currentLocation: currentLocation ?? this.currentLocation,
      contactNumber: contactNumber ?? this.contactNumber,
      qualification: qualification ?? this.qualification,
      institution: institution ?? this.institution,
      occupation: occupation ?? this.occupation,
      employerOrBusiness: employerOrBusiness ?? this.employerOrBusiness,
      workLocation: workLocation ?? this.workLocation,
      annualIncome: annualIncome ?? this.annualIncome,
      fatherNameAndOccupation:
          fatherNameAndOccupation ?? this.fatherNameAndOccupation,
      motherNameAndOccupation:
          motherNameAndOccupation ?? this.motherNameAndOccupation,
      brothers: brothers ?? this.brothers,
      sisters: sisters ?? this.sisters,
      familyTypeAndLocation:
          familyTypeAndLocation ?? this.familyTypeAndLocation,
      familyNotes: familyNotes ?? this.familyNotes,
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
  });

  PaymentRecord copyWith({
    double? amount,
    DateTime? paymentDate,
    PaymentStatus? status,
    String? adminRemarks,
    String? correctionNote,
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
  final int defaultSubscriptionMonths;
  final int reminderLeadDays;
  final int maxPhotosPerProfile;
  final bool marathiOcrEnabled;

  const AppSettingsData({
    this.defaultSubscriptionMonths = 12,
    this.reminderLeadDays = 7,
    this.maxPhotosPerProfile = 3,
    this.marathiOcrEnabled = true,
  });

  AppSettingsData copyWith({
    int? defaultSubscriptionMonths,
    int? reminderLeadDays,
    int? maxPhotosPerProfile,
    bool? marathiOcrEnabled,
  }) {
    return AppSettingsData(
      defaultSubscriptionMonths:
          defaultSubscriptionMonths ?? this.defaultSubscriptionMonths,
      reminderLeadDays: reminderLeadDays ?? this.reminderLeadDays,
      maxPhotosPerProfile: maxPhotosPerProfile ?? this.maxPhotosPerProfile,
      marathiOcrEnabled: marathiOcrEnabled ?? this.marathiOcrEnabled,
    );
  }
}

class CompanyDetailsData {
  final String companyName;
  final String tagline;
  final String phone;
  final String email;
  final String address;
  final String termsSummary;
  final String privacySummary;

  const CompanyDetailsData({
    required this.companyName,
    required this.tagline,
    required this.phone,
    required this.email,
    required this.address,
    required this.termsSummary,
    required this.privacySummary,
  });

  CompanyDetailsData copyWith({
    String? companyName,
    String? tagline,
    String? phone,
    String? email,
    String? address,
    String? termsSummary,
    String? privacySummary,
  }) {
    return CompanyDetailsData(
      companyName: companyName ?? this.companyName,
      tagline: tagline ?? this.tagline,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      address: address ?? this.address,
      termsSummary: termsSummary ?? this.termsSummary,
      privacySummary: privacySummary ?? this.privacySummary,
    );
  }
}
