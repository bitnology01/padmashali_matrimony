import 'package:flutter/material.dart';

enum UserRole {
  bride,
  groom;

  String get label => switch (this) {
        UserRole.bride => 'Bride',
        UserRole.groom => 'Groom',
      };
}

enum RequestStatus {
  adminPending,
  pending,
  accepted,
  rejected;

  String get label => switch (this) {
        RequestStatus.adminPending => 'Admin Review',
        RequestStatus.pending => 'Pending',
        RequestStatus.accepted => 'Accepted',
        RequestStatus.rejected => 'Rejected',
      };

  Color get color => switch (this) {
        RequestStatus.adminPending => Colors.blue,
        RequestStatus.pending => Colors.orange,
        RequestStatus.accepted => Colors.green,
        RequestStatus.rejected => Colors.red,
      };
}

class ProfileModel {
  const ProfileModel({
    this.backendId,
    required this.profileCode,
    required this.fullName,
    required this.role,
    required this.age,
    required this.dob,
    required this.height,
    this.weight = '',
    required this.maritalStatus,
    this.religion = '',
    this.caste = '',
    this.gotra = '',
    required this.community,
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
    required this.currentLocation,
    required this.phone,
    this.whatsappNumber = '',
    this.email = '',
    this.addressLine = '',
    this.city = '',
    this.state = '',
    this.country = '',
    required this.education,
    required this.institution,
    required this.occupation,
    required this.employer,
    required this.workLocation,
    required this.annualIncome,
    required this.fatherName,
    required this.fatherOccupation,
    required this.motherName,
    required this.motherOccupation,
    required this.brothers,
    this.brotherDetails = '',
    required this.sisters,
    this.sisterDetails = '',
    required this.familyType,
    required this.familyLocation,
    this.diet = '',
    this.smoking = '',
    this.drinking = '',
    this.willingToRelocate = '',
    this.instagramUrl = '',
    this.facebookUrl = '',
    required this.partnerAgeRange,
    required this.partnerHeightRange,
    required this.partnerEducation,
    required this.partnerLocation,
    required this.aboutMe,
    required this.hobbies,
    required this.avatarColor,
    this.photos = const ['Photo 1', 'Photo 2'],
    this.photoIds = const [],
    this.primaryPhotoIndex = 0,
  });

  final int? backendId;
  final String profileCode;
  final String fullName;
  final UserRole role;
  final int age;
  final String dob;
  final String height;
  final String maritalStatus;
  final String religion;
  final String caste;
  final String gotra;
  final String community;
  final String motherTongue;
  final String knownLanguages;
  final String timeOfBirth;
  final String placeOfBirth;
  final String rashi;
  final String nakshatra;
  final String pada;
  final String manglik;
  final String grahaDetails;
  final String kundliImageUrl;
  final String weight;
  final String nativePlace;
  final String currentLocation;
  final String phone;
  final String whatsappNumber;
  final String email;
  final String addressLine;
  final String city;
  final String state;
  final String country;
  final String diet;
  final String smoking;
  final String drinking;
  final String willingToRelocate;

  final String education;
  final String institution;
  final String occupation;
  final String employer;
  final String workLocation;
  final String annualIncome;

  final String fatherName;
  final String fatherOccupation;
  final String motherName;
  final String motherOccupation;
  final String brothers;
  final String brotherDetails;
  final String sisters;
  final String sisterDetails;
  final String familyType;
  final String familyLocation;

  final String partnerAgeRange;
  final String partnerHeightRange;
  final String partnerEducation;
  final String partnerLocation;

  final String aboutMe;
  final String hobbies;
  final String instagramUrl;
  final String facebookUrl;
  final Color avatarColor;
  final List<String> photos;
  final List<int?> photoIds;
  final int primaryPhotoIndex;

  String? get primaryPhoto {
    if (photos.isEmpty) return null;
    return photos[primaryPhotoIndex.clamp(0, photos.length - 1)];
  }

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  ProfileModel copyWith({
    String? currentLocation,
    String? education,
    String? occupation,
    String? employer,
    String? workLocation,
    String? annualIncome,
    String? aboutMe,
    String? hobbies,
    List<String>? photos,
    List<int?>? photoIds,
    int? primaryPhotoIndex,
  }) {
    return ProfileModel(
      backendId: backendId,
      profileCode: profileCode,
      fullName: fullName,
      role: role,
      age: age,
      dob: dob,
      height: height,
      weight: weight,
      maritalStatus: maritalStatus,
      religion: religion,
      caste: caste,
      gotra: gotra,
      community: community,
      motherTongue: motherTongue,
      knownLanguages: knownLanguages,
      timeOfBirth: timeOfBirth,
      placeOfBirth: placeOfBirth,
      rashi: rashi,
      nakshatra: nakshatra,
      pada: pada,
      manglik: manglik,
      grahaDetails: grahaDetails,
      kundliImageUrl: kundliImageUrl,
      nativePlace: nativePlace,
      currentLocation: currentLocation ?? this.currentLocation,
      phone: phone,
      whatsappNumber: whatsappNumber,
      email: email,
      addressLine: addressLine,
      city: city,
      state: state,
      country: country,
      education: education ?? this.education,
      institution: institution,
      occupation: occupation ?? this.occupation,
      employer: employer ?? this.employer,
      workLocation: workLocation ?? this.workLocation,
      annualIncome: annualIncome ?? this.annualIncome,
      fatherName: fatherName,
      fatherOccupation: fatherOccupation,
      motherName: motherName,
      motherOccupation: motherOccupation,
      brothers: brothers,
      brotherDetails: brotherDetails,
      sisters: sisters,
      sisterDetails: sisterDetails,
      familyType: familyType,
      familyLocation: familyLocation,
      diet: diet,
      smoking: smoking,
      drinking: drinking,
      willingToRelocate: willingToRelocate,
      partnerAgeRange: partnerAgeRange,
      partnerHeightRange: partnerHeightRange,
      partnerEducation: partnerEducation,
      partnerLocation: partnerLocation,
      aboutMe: aboutMe ?? this.aboutMe,
      hobbies: hobbies ?? this.hobbies,
      avatarColor: avatarColor,
      photos: photos ?? this.photos,
      photoIds: photoIds ?? this.photoIds,
      primaryPhotoIndex: primaryPhotoIndex ?? this.primaryPhotoIndex,
    );
  }
}

class MatchRequestModel {
  const MatchRequestModel({
    required this.id,
    required this.profile,
    required this.requestDate,
    required this.status,
    this.responseDate,
  });

  final String id;
  final ProfileModel profile;
  final String requestDate;
  final RequestStatus status;
  final String? responseDate;

  MatchRequestModel copyWith({
    RequestStatus? status,
    String? responseDate,
  }) {
    return MatchRequestModel(
      id: id,
      profile: profile,
      requestDate: requestDate,
      status: status ?? this.status,
      responseDate: responseDate ?? this.responseDate,
    );
  }
}

class PaymentModel {
  const PaymentModel({
    this.backendId,
    required this.receiptNumber,
    required this.amount,
    required this.paymentDate,
    required this.paymentMode,
    required this.transactionRef,
    required this.status,
    required this.periodStart,
    required this.periodExpiry,
    this.adminRemarks = '',
    this.billGenerated = false,
  });

  final int? backendId;
  final String receiptNumber;
  final String amount;
  final String paymentDate;
  final String paymentMode;
  final String transactionRef;
  final String status;
  final String periodStart;
  final String periodExpiry;
  final String adminRemarks;
  final bool billGenerated;
}

class NotificationModel {
  const NotificationModel({
    required this.id,
    required this.title,
    required this.message,
    required this.timeAgo,
    this.isRead = false,
  });

  final String id;
  final String title;
  final String message;
  final String timeAgo;
  final bool isRead;

  NotificationModel copyWith({bool? isRead}) {
    return NotificationModel(
      id: id,
      title: title,
      message: message,
      timeAgo: timeAgo,
      isRead: isRead ?? this.isRead,
    );
  }
}
