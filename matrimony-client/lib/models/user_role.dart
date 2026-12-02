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
  pending,
  accepted,
  rejected;

  String get label => switch (this) {
        RequestStatus.pending => 'Pending',
        RequestStatus.accepted => 'Accepted',
        RequestStatus.rejected => 'Rejected',
      };

  Color get color => switch (this) {
        RequestStatus.pending => Colors.orange,
        RequestStatus.accepted => Colors.green,
        RequestStatus.rejected => Colors.red,
      };
}

class ProfileModel {
  const ProfileModel({
    required this.profileCode,
    required this.fullName,
    required this.role,
    required this.age,
    required this.dob,
    required this.height,
    required this.maritalStatus,
    required this.community,
    required this.motherTongue,
    required this.nativePlace,
    required this.currentLocation,
    required this.phone,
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
    required this.sisters,
    required this.familyType,
    required this.familyLocation,
    required this.partnerAgeRange,
    required this.partnerHeightRange,
    required this.partnerEducation,
    required this.partnerLocation,
    required this.aboutMe,
    required this.hobbies,
    required this.avatarColor,
    this.photos = const ['Photo 1', 'Photo 2'],
    this.primaryPhotoIndex = 0,
  });

  final String profileCode;
  final String fullName;
  final UserRole role;
  final int age;
  final String dob;
  final String height;
  final String maritalStatus;
  final String community;
  final String motherTongue;
  final String nativePlace;
  final String currentLocation;
  final String phone;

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
  final String sisters;
  final String familyType;
  final String familyLocation;

  final String partnerAgeRange;
  final String partnerHeightRange;
  final String partnerEducation;
  final String partnerLocation;

  final String aboutMe;
  final String hobbies;
  final Color avatarColor;
  final List<String> photos;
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
    String? occupation,
    String? employer,
    String? workLocation,
    String? annualIncome,
    String? aboutMe,
    String? hobbies,
    List<String>? photos,
    int? primaryPhotoIndex,
  }) {
    return ProfileModel(
      profileCode: profileCode,
      fullName: fullName,
      role: role,
      age: age,
      dob: dob,
      height: height,
      maritalStatus: maritalStatus,
      community: community,
      motherTongue: motherTongue,
      nativePlace: nativePlace,
      currentLocation: currentLocation ?? this.currentLocation,
      phone: phone,
      education: education,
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
      sisters: sisters,
      familyType: familyType,
      familyLocation: familyLocation,
      partnerAgeRange: partnerAgeRange,
      partnerHeightRange: partnerHeightRange,
      partnerEducation: partnerEducation,
      partnerLocation: partnerLocation,
      aboutMe: aboutMe ?? this.aboutMe,
      hobbies: hobbies ?? this.hobbies,
      avatarColor: avatarColor,
      photos: photos ?? this.photos,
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
    required this.receiptNumber,
    required this.amount,
    required this.paymentDate,
    required this.paymentMode,
    required this.transactionRef,
    required this.status,
    required this.periodStart,
    required this.periodExpiry,
  });

  final String receiptNumber;
  final String amount;
  final String paymentDate;
  final String paymentMode;
  final String transactionRef;
  final String status;
  final String periodStart;
  final String periodExpiry;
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
