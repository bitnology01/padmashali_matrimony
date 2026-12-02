import 'package:flutter/material.dart';

import '../models/user_role.dart';

class DemoData {
  static const ProfileModel currentBride = ProfileModel(
    profileCode: 'BRD1001',
    fullName: 'Ananya Padmashali',
    role: UserRole.bride,
    age: 25,
    dob: '14 Aug 2001',
    height: '5\'4"',
    maritalStatus: 'Never Married',
    community: 'Padmashali',
    motherTongue: 'Telugu / Marathi',
    nativePlace: 'Solapur, Maharashtra',
    currentLocation: 'Pune, Maharashtra',
    phone: '+91 98765 43210',
    education: 'B.Tech in Computer Science',
    institution: 'COEP Technological University, Pune',
    occupation: 'Software Engineer',
    employer: 'Infosys Ltd.',
    workLocation: 'Pune',
    annualIncome: '₹10.5 LPA',
    fatherName: 'Ravindra Padmashali',
    fatherOccupation: 'Textile Business',
    motherName: 'Sunita Padmashali',
    motherOccupation: 'Homemaker',
    brothers: '1 Younger Brother (Studying)',
    sisters: 'None',
    familyType: 'Nuclear Family',
    familyLocation: 'Solapur',
    partnerAgeRange: '26 - 30 yrs',
    partnerHeightRange: '5\'7" - 6\'0"',
    partnerEducation: 'Graduate / Post-Graduate',
    partnerLocation: 'Pune, Mumbai, Hyderabad',
    aboutMe:
        'Family-oriented, cheerful, and career-focused. I value mutual respect, simplicity, and a warm family bond.',
    hobbies: 'Reading, Classical Music, Travelling, Cooking',
    avatarColor: Color(0xFF0EA5E9),
    photos: [
      'assets/images/profiles/bride_1.jpg',
    ],
    primaryPhotoIndex: 0,
  );

  static const ProfileModel currentGroom = ProfileModel(
    profileCode: 'GRM1001',
    fullName: 'Rohan Gaddam',
    role: UserRole.groom,
    age: 28,
    dob: '22 Mar 1998',
    height: '5\'10"',
    maritalStatus: 'Never Married',
    community: 'Padmashali',
    motherTongue: 'Telugu',
    nativePlace: 'Karimnagar, Telangana',
    currentLocation: 'Hyderabad, Telangana',
    phone: '+91 98230 11223',
    education: 'M.S. / B.E. in Information Technology',
    institution: 'JNTU Hyderabad',
    occupation: 'Senior Product Analyst',
    employer: 'Deloitte India',
    workLocation: 'Hyderabad',
    annualIncome: '₹18 LPA',
    fatherName: 'Srinivas Gaddam',
    fatherOccupation: 'Retired Bank Manager',
    motherName: 'Lakshmi Gaddam',
    motherOccupation: 'Homemaker',
    brothers: 'None',
    sisters: '1 Elder Sister (Married)',
    familyType: 'Nuclear Family',
    familyLocation: 'Hyderabad',
    partnerAgeRange: '23 - 27 yrs',
    partnerHeightRange: '5\'2" - 5\'7"',
    partnerEducation: 'Graduate',
    partnerLocation: 'Hyderabad, Pune, Bengaluru',
    aboutMe:
        'Calm, grounded, and family-loving person. Enjoy fitness, weekend drives, and spending quality time with family.',
    hobbies: 'Badminton, Photography, Trekking',
    avatarColor: Color(0xFF0284C7),
    photos: [
      'assets/images/profiles/groom_1.jpg',
    ],
    primaryPhotoIndex: 0,
  );

  static const List<ProfileModel> eligibleGrooms = [
    currentGroom,
    ProfileModel(
      profileCode: 'GRM1002',
      fullName: 'Siddharth Yeldi',
      role: UserRole.groom,
      age: 27,
      dob: '05 Nov 1999',
      height: '5\'9"',
      maritalStatus: 'Never Married',
      community: 'Padmashali',
      motherTongue: 'Marathi',
      nativePlace: 'Solapur, Maharashtra',
      currentLocation: 'Pune, Maharashtra',
      phone: '+91 97654 22110',
      education: 'MBA Finance',
      institution: 'Symbiosis Institute, Pune',
      occupation: 'Financial Consultant',
      employer: 'KPMG',
      workLocation: 'Pune',
      annualIncome: '₹15 LPA',
      fatherName: 'Mahesh Yeldi',
      fatherOccupation: 'Textile Merchant',
      motherName: 'Kavita Yeldi',
      motherOccupation: 'Teacher',
      brothers: '1 Younger Brother',
      sisters: 'None',
      familyType: 'Joint Family',
      familyLocation: 'Solapur',
      partnerAgeRange: '23 - 26 yrs',
      partnerHeightRange: '5\'2" - 5\'6"',
      partnerEducation: 'Any Graduate',
      partnerLocation: 'Maharashtra',
      aboutMe:
          'Balanced outlook towards traditional values and modern lifestyle.',
      hobbies: 'Cricket, Chess, Reading',
      avatarColor: Color(0xFF0369A1),
      photos: ['assets/images/profiles/groom_2.jpg'],
    ),
    ProfileModel(
      profileCode: 'GRM1003',
      fullName: 'Aditya Chillal',
      role: UserRole.groom,
      age: 29,
      dob: '18 Jan 1997',
      height: '5\'11"',
      maritalStatus: 'Never Married',
      community: 'Padmashali',
      motherTongue: 'Marathi / Telugu',
      nativePlace: 'Bhiwandi, Maharashtra',
      currentLocation: 'Mumbai, Maharashtra',
      phone: '+91 98111 33445',
      education: 'B.E. Mechanical',
      institution: 'VJTI Mumbai',
      occupation: 'Operations Manager',
      employer: 'Larsen & Toubro',
      workLocation: 'Mumbai',
      annualIncome: '₹16.5 LPA',
      fatherName: 'Prakash Chillal',
      fatherOccupation: 'Business Owner',
      motherName: 'Rekha Chillal',
      motherOccupation: 'Homemaker',
      brothers: '1 Elder Brother (Married)',
      sisters: '1 Younger Sister',
      familyType: 'Joint Family',
      familyLocation: 'Mumbai',
      partnerAgeRange: '24 - 28 yrs',
      partnerHeightRange: '5\'3" - 5\'8"',
      partnerEducation: 'Graduate / Post-Graduate',
      partnerLocation: 'Mumbai / Pune',
      aboutMe:
          'Hardworking and optimistic. Looking for an understanding and supportive life partner.',
      hobbies: 'Cycling, Cooking, Music',
      avatarColor: Color(0xFF0288D1),
      photos: ['assets/images/profiles/groom_3.jpg'],
    ),
  ];

  static const List<ProfileModel> assignedBrides = [
    currentBride,
    ProfileModel(
      profileCode: 'BRD1002',
      fullName: 'Sneha Bomma',
      role: UserRole.bride,
      age: 24,
      dob: '11 Feb 2002',
      height: '5\'3"',
      maritalStatus: 'Never Married',
      community: 'Padmashali',
      motherTongue: 'Telugu',
      nativePlace: 'Nizamabad, Telangana',
      currentLocation: 'Hyderabad, Telangana',
      phone: '+91 98480 65432',
      education: 'M.Sc. Biotechnology',
      institution: 'Osmania University',
      occupation: 'Clinical Research Associate',
      employer: 'Dr. Reddy\'s Labs',
      workLocation: 'Hyderabad',
      annualIncome: '₹8.5 LPA',
      fatherName: 'Venkatesh Bomma',
      fatherOccupation: 'Cloth Merchant',
      motherName: 'Sujatha Bomma',
      motherOccupation: 'Homemaker',
      brothers: '1 Elder Brother',
      sisters: 'None',
      familyType: 'Nuclear Family',
      familyLocation: 'Nizamabad',
      partnerAgeRange: '26 - 30 yrs',
      partnerHeightRange: '5\'7" - 6\'0"',
      partnerEducation: 'Graduate / Post-Graduate',
      partnerLocation: 'Hyderabad / Telangana',
      aboutMe:
          'Soft-spoken, caring, and passionate about science and family traditions.',
      hobbies: 'Painting, Yoga, Cooking',
      avatarColor: Color(0xFF0284C7),
      photos: ['assets/images/profiles/bride_2.jpg'],
    ),
    ProfileModel(
      profileCode: 'BRD1003',
      fullName: 'Priya Konda',
      role: UserRole.bride,
      age: 26,
      dob: '25 Jul 2000',
      height: '5\'5"',
      maritalStatus: 'Never Married',
      community: 'Padmashali',
      motherTongue: 'Marathi / Telugu',
      nativePlace: 'Solapur, Maharashtra',
      currentLocation: 'Mumbai, Maharashtra',
      phone: '+91 98220 99887',
      education: 'MBA HR',
      institution: 'NMIMS Mumbai',
      occupation: 'HR Business Partner',
      employer: 'Mahindra & Mahindra',
      workLocation: 'Mumbai',
      annualIncome: '₹12 LPA',
      fatherName: 'Ramesh Konda',
      fatherOccupation: 'Retired Engineer',
      motherName: 'Vasudha Konda',
      motherOccupation: 'School Principal',
      brothers: 'None',
      sisters: '1 Younger Sister',
      familyType: 'Nuclear Family',
      familyLocation: 'Solapur',
      partnerAgeRange: '27 - 31 yrs',
      partnerHeightRange: '5\'8" - 6\'1"',
      partnerEducation: 'Post-Graduate / Engineer',
      partnerLocation: 'Mumbai / Pune / Hyderabad',
      aboutMe:
          'Independent yet deeply rooted in family values. Enjoy meaningful conversations and travel.',
      hobbies: 'Reading, Classical Dance, Travelling',
      avatarColor: Color(0xFF0369A1),
      photos: ['assets/images/profiles/bride_3.jpg'],
    ),
  ];

  static List<MatchRequestModel> initialBrideRequests() => [
        MatchRequestModel(
          id: 'REQ-201',
          profile: eligibleGrooms[1], // Siddharth Yeldi
          requestDate: '25 Nov 2026',
          status: RequestStatus.pending,
        ),
        MatchRequestModel(
          id: 'REQ-198',
          profile: eligibleGrooms[0], // Rohan Gaddam
          requestDate: '20 Nov 2026',
          status: RequestStatus.accepted,
          responseDate: '22 Nov 2026',
        ),
        MatchRequestModel(
          id: 'REQ-190',
          profile: eligibleGrooms[2], // Aditya Chillal
          requestDate: '12 Nov 2026',
          status: RequestStatus.rejected,
          responseDate: '15 Nov 2026',
        ),
      ];

  static List<MatchRequestModel> initialGroomRequests() => [
        MatchRequestModel(
          id: 'REQ-205',
          profile: assignedBrides[1], // Sneha Bomma
          requestDate: '28 Nov 2026',
          status: RequestStatus.pending,
        ),
        MatchRequestModel(
          id: 'REQ-198',
          profile: assignedBrides[0], // Ananya Padmashali
          requestDate: '20 Nov 2026',
          status: RequestStatus.accepted,
          responseDate: '22 Nov 2026',
        ),
        MatchRequestModel(
          id: 'REQ-185',
          profile: assignedBrides[2], // Priya Konda
          requestDate: '10 Nov 2026',
          status: RequestStatus.rejected,
          responseDate: '13 Nov 2026',
        ),
      ];

  static const List<PaymentModel> demoPayments = [
    PaymentModel(
      receiptNumber: 'PM-RCP-2026-0142',
      amount: '₹2,500',
      paymentDate: '01 Nov 2026',
      paymentMode: 'UPI',
      transactionRef: 'UPI431298765410',
      status: 'Paid',
      periodStart: '01 Nov 2026',
      periodExpiry: '30 Apr 2027',
    ),
    PaymentModel(
      receiptNumber: 'PM-RCP-2026-0048',
      amount: '₹1,500',
      paymentDate: '01 May 2026',
      paymentMode: 'Cash',
      transactionRef: 'OFFICE-CASH-48',
      status: 'Paid',
      periodStart: '01 May 2026',
      periodExpiry: '31 Oct 2026',
    ),
  ];

  static List<NotificationModel> initialNotifications(UserRole role) {
    if (role == UserRole.bride) {
      return const [
        NotificationModel(
          id: 'N1',
          title: 'Request Accepted',
          message:
              'Rohan Gaddam accepted your match request.',
          timeAgo: '2 hours ago',
        ),
        NotificationModel(
          id: 'N2',
          title: 'Request Sent',
          message:
              'Your request to Siddharth Yeldi is pending response.',
          timeAgo: '5 days ago',
          isRead: true,
        ),
        NotificationModel(
          id: 'N3',
          title: 'Subscription Active',
          message:
              'Your 6-month subscription is active until 30 Apr 2027.',
          timeAgo: '4 weeks ago',
          isRead: true,
        ),
      ];
    }
    return const [
      NotificationModel(
        id: 'N1',
        title: 'New Bride Request',
        message:
            'Sneha Bomma sent you a match request. Tap to review.',
        timeAgo: '1 day ago',
      ),
      NotificationModel(
        id: 'N2',
        title: 'Request Accepted',
        message:
            'You accepted the request from Ananya Padmashali.',
        timeAgo: '1 week ago',
        isRead: true,
      ),
      NotificationModel(
        id: 'N3',
        title: 'Subscription Active',
        message:
            'Your 6-month subscription is active until 30 Apr 2027.',
        timeAgo: '4 weeks ago',
        isRead: true,
      ),
    ];
  }
}
