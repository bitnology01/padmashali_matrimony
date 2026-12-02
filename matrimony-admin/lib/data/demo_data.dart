import 'package:flutter/foundation.dart';

import '../models/admin_models.dart';

class DemoStore extends ChangeNotifier {
  DemoStore._internal() {
    _seedData();
  }

  static final DemoStore instance = DemoStore._internal();

  final List<Profile> _profiles = [];
  final List<PaymentRecord> _payments = [];
  final List<MatchRequest> _requests = [];
  final List<AdminNotification> _notifications = [];
  final List<ActivityLogEntry> _activityLogs = [];
  AppSettingsData _settings = const AppSettingsData();
  CompanyDetailsData _companyDetails = const CompanyDetailsData(
    companyName: 'Padmashali Matrimony',
    tagline: 'Trusted Community Matchmaking Service',
    phone: '+91 98220 45123',
    email: 'support@padmashalimatrimony.in',
    address: '142, Sakhar Peth, Solapur, Maharashtra - 413005',
    termsSummary:
        'Accounts are created and verified by Padmashali Matrimony Admin. '
        'Subscriptions grant matchmaking access for the agreed period. '
        'Profile photos and family details are strictly confidential.',
    privacySummary:
        'Personal contact details, payment history, and Admin remarks are '
        'never exposed to unauthorized users. Screenshot protection is '
        'enabled on profile views.',
  );

  List<Profile> get profiles => List.unmodifiable(_profiles);
  List<Profile> get brides =>
      _profiles.where((p) => p.gender == ProfileGender.bride).toList();
  List<Profile> get grooms =>
      _profiles.where((p) => p.gender == ProfileGender.groom).toList();
  List<PaymentRecord> get payments => List.unmodifiable(_payments);
  List<MatchRequest> get requests => List.unmodifiable(_requests);
  List<AdminNotification> get notifications =>
      List.unmodifiable(_notifications);
  List<ActivityLogEntry> get activityLogs => List.unmodifiable(_activityLogs);
  AppSettingsData get settings => _settings;
  CompanyDetailsData get companyDetails => _companyDetails;

  int get unreadNotificationCount =>
      _notifications.where((n) => !n.isRead).length;

  Profile? getProfileById(String id) {
    for (final p in _profiles) {
      if (p.id == id) return p;
    }
    return null;
  }

  List<PaymentRecord> paymentsForProfile(String profileId) =>
      _payments.where((p) => p.profileId == profileId).toList();

  List<MatchRequest> requestsForProfile(String profileId) => _requests
      .where((r) => r.brideId == profileId || r.groomId == profileId)
      .toList();

  String nextProfileId(ProfileGender gender) {
    final prefix = gender == ProfileGender.bride ? 'BRD' : 'GRM';
    final count = _profiles.where((p) => p.gender == gender).length + 1001;
    return '$prefix$count';
  }

  String nextReceiptNumber() {
    return 'RCP-2026-${(101 + _payments.length).toString().padLeft(4, '0')}';
  }

  ({Profile profile, PaymentRecord? payment, String tempPassword})
      createAccount({
    required Profile profile,
    PaymentRecord? payment,
  }) {
    _profiles.insert(0, profile);
    if (payment != null) {
      _payments.insert(0, payment);
    }
    final tempPassword =
        'PM@${profile.id.substring(3)}${DateTime.now().second.toString().padLeft(2, '0')}';
    _notifications.insert(
      0,
      AdminNotification(
        id: 'NTF-${DateTime.now().millisecondsSinceEpoch}',
        title: 'New Account Created',
        message:
            '${profile.fullName} (${profile.id}) registered with ${payment != null ? "₹${payment.amount.toStringAsFixed(0)} payment" : "no payment"}.',
        type: 'Account',
        timestamp: DateTime.now(),
      ),
    );
    _activityLogs.insert(
      0,
      ActivityLogEntry(
        id: 'LOG-${DateTime.now().millisecondsSinceEpoch}',
        adminUser: 'Admin',
        action: 'Created account & profile',
        target: '${profile.id} - ${profile.fullName}',
        timestamp: DateTime.now(),
      ),
    );
    notifyListeners();
    return (profile: profile, payment: payment, tempPassword: tempPassword);
  }

  void updateProfile(Profile updated) {
    final idx = _profiles.indexWhere((p) => p.id == updated.id);
    if (idx != -1) {
      _profiles[idx] = updated.copyWith(updatedAt: DateTime.now());
      _activityLogs.insert(
        0,
        ActivityLogEntry(
          id: 'LOG-${DateTime.now().millisecondsSinceEpoch}',
          adminUser: 'Admin',
          action: 'Edited profile details',
          target: '${updated.id} - ${updated.fullName}',
          timestamp: DateTime.now(),
        ),
      );
      notifyListeners();
    }
  }

  void toggleAccountStatus(String profileId) {
    final idx = _profiles.indexWhere((p) => p.id == profileId);
    if (idx == -1) return;
    final current = _profiles[idx];
    final nextStatus = current.accountStatus == AccountStatus.active
        ? AccountStatus.suspended
        : AccountStatus.active;
    _profiles[idx] = current.copyWith(
      accountStatus: nextStatus,
      updatedAt: DateTime.now(),
    );
    _activityLogs.insert(
      0,
      ActivityLogEntry(
        id: 'LOG-${DateTime.now().millisecondsSinceEpoch}',
        adminUser: 'Admin',
        action: nextStatus == AccountStatus.suspended
            ? 'Suspended account'
            : 'Reactivated account',
        target: '${current.id} - ${current.fullName}',
        timestamp: DateTime.now(),
      ),
    );
    notifyListeners();
  }

  void deleteProfile(String profileId) {
    final idx = _profiles.indexWhere((p) => p.id == profileId);
    if (idx == -1) return;
    final removed = _profiles.removeAt(idx);
    _activityLogs.insert(
      0,
      ActivityLogEntry(
        id: 'LOG-${DateTime.now().millisecondsSinceEpoch}',
        adminUser: 'Admin',
        action: 'Deleted profile',
        target: removed.fullName,
        timestamp: DateTime.now(),
      ),
    );
    notifyListeners();
  }

  void recordPayment(PaymentRecord payment) {
    _payments.insert(0, payment);
    final idx = _profiles.indexWhere((p) => p.id == payment.profileId);
    if (idx != -1) {
      final p = _profiles[idx];
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final expiry = DateTime(payment.subscriptionExpiry.year,
          payment.subscriptionExpiry.month, payment.subscriptionExpiry.day);
      final daysLeft = expiry.difference(today).inDays;
      final nextSubStatus = daysLeft < 0
          ? SubscriptionStatus.expired
          : daysLeft <= 10
              ? SubscriptionStatus.expiringSoon
              : SubscriptionStatus.active;
      _profiles[idx] = p.copyWith(
        subscriptionStart: payment.subscriptionStart,
        subscriptionExpiry: payment.subscriptionExpiry,
        subscriptionStatus: nextSubStatus,
        updatedAt: DateTime.now(),
      );
    }
    _notifications.insert(
      0,
      AdminNotification(
        id: 'NTF-${DateTime.now().millisecondsSinceEpoch}',
        title: 'Payment Recorded',
        message:
            'Receipt ${payment.receiptNumber} (₹${payment.amount.toStringAsFixed(0)}) recorded for ${payment.customerName} (${payment.profileId}).',
        type: 'Payment',
        timestamp: DateTime.now(),
      ),
    );
    _activityLogs.insert(
      0,
      ActivityLogEntry(
        id: 'LOG-${DateTime.now().millisecondsSinceEpoch}',
        adminUser: 'Admin',
        action: 'Recorded payment ${payment.receiptNumber}',
        target: '${payment.profileId} - ₹${payment.amount.toStringAsFixed(0)}',
        timestamp: DateTime.now(),
      ),
    );
    notifyListeners();
  }

  void addPaymentCorrection(String paymentId, String note, PaymentStatus status) {
    final idx = _payments.indexWhere((p) => p.id == paymentId);
    if (idx == -1) return;
    _payments[idx] = _payments[idx].copyWith(
      status: status,
      correctionNote: note,
    );
    _activityLogs.insert(
      0,
      ActivityLogEntry(
        id: 'LOG-${DateTime.now().millisecondsSinceEpoch}',
        adminUser: 'Admin',
        action: 'Added payment correction/refund note',
        target: _payments[idx].receiptNumber,
        timestamp: DateTime.now(),
      ),
    );
    notifyListeners();
  }

  void updatePayment({
    required String paymentId,
    required double amount,
    required DateTime paymentDate,
    required PaymentStatus status,
  }) {
    final idx = _payments.indexWhere((p) => p.id == paymentId);
    if (idx == -1) return;
    _payments[idx] = _payments[idx].copyWith(
      amount: amount,
      paymentDate: paymentDate,
      status: status,
    );
    _activityLogs.insert(
      0,
      ActivityLogEntry(
        id: 'LOG-${DateTime.now().millisecondsSinceEpoch}',
        adminUser: 'Admin',
        action: 'Edited bill ${_payments[idx].receiptNumber}',
        target: '₹${amount.toStringAsFixed(0)} • ${status.name}',
        timestamp: DateTime.now(),
      ),
    );
    notifyListeners();
  }

  void toggleRequestFlag(String requestId) {
    final idx = _requests.indexWhere((r) => r.id == requestId);
    if (idx == -1) return;
    _requests[idx] =
        _requests[idx].copyWith(flaggedUnusual: !_requests[idx].flaggedUnusual);
    notifyListeners();
  }

  void markNotificationRead(String id) {
    final idx = _notifications.indexWhere((n) => n.id == id);
    if (idx != -1) {
      _notifications[idx] = _notifications[idx].copyWith(isRead: true);
      notifyListeners();
    }
  }

  void markAllNotificationsRead() {
    for (int i = 0; i < _notifications.length; i++) {
      _notifications[i] = _notifications[i].copyWith(isRead: true);
    }
    notifyListeners();
  }

  void updateSettings(AppSettingsData next) {
    _settings = next;
    _activityLogs.insert(
      0,
      ActivityLogEntry(
        id: 'LOG-${DateTime.now().millisecondsSinceEpoch}',
        adminUser: 'Admin',
        action: 'Updated app settings',
        target:
            '${next.defaultSubscriptionMonths}m sub, ${next.reminderLeadDays}d lead',
        timestamp: DateTime.now(),
      ),
    );
    notifyListeners();
  }

  void updateCompanyDetails(CompanyDetailsData next) {
    _companyDetails = next;
    _activityLogs.insert(
      0,
      ActivityLogEntry(
        id: 'LOG-${DateTime.now().millisecondsSinceEpoch}',
        adminUser: 'Admin',
        action: 'Updated About Us / Company details',
        target: next.companyName,
        timestamp: DateTime.now(),
      ),
    );
    notifyListeners();
  }

  void _seedData() {
    final now = DateTime(2026, 12, 1);

    _profiles.addAll([
      Profile(
        id: 'BRD1001',
        gender: ProfileGender.bride,
        username: 'ananya.kulkarni',
        accountStatus: AccountStatus.active,
        subscriptionStatus: SubscriptionStatus.active,
        subscriptionStart: DateTime(2026, 6, 1),
        subscriptionExpiry: DateTime(2027, 6, 1),
        createdAt: DateTime(2026, 11, 28),
        updatedAt: DateTime(2026, 11, 29),
        fullName: 'Ananya Rajeshwar Adam',
        dateOfBirth: DateTime(1999, 4, 14),
        height: '5 ft 4 in',
        maritalStatus: 'Never Married',
        communityDetails: 'Padmashali • Markandeya Gotra',
        motherTongue: 'Telugu / Marathi',
        nativePlace: 'Solapur, Maharashtra',
        currentLocation: 'Pune, Maharashtra',
        contactNumber: '+91 98231 11204',
        qualification: 'B.E. Computer Engineering',
        institution: 'COEP Pune',
        occupation: 'Software Engineer',
        employerOrBusiness: 'Infosys Ltd.',
        workLocation: 'Hinjewadi, Pune',
        annualIncome: '₹12 LPA',
        fatherNameAndOccupation: 'Rajeshwar Adam (Textile Business)',
        motherNameAndOccupation: 'Sunita Adam (Homemaker)',
        brothers: '1 (Unmarried, Studying MBA)',
        sisters: '1 (Married)',
        familyTypeAndLocation: 'Nuclear • Solapur',
        familyNotes: 'Well-settled business family in Solapur.',
        preferredAgeRange: '26 - 30 yrs',
        preferredHeightRange: '5 ft 7 in - 6 ft 0 in',
        preferredEducation: 'Graduate / Post Graduate',
        preferredOccupation: 'IT / Engineer / Business',
        preferredLocation: 'Pune, Mumbai, Hyderabad',
        aboutMe: 'Simple, career-oriented, values family traditions.',
        hobbies: 'Reading, Classical Music, Travelling',
        adminRemarks: 'Biodata verified with parents on phone.',
        avatarAsset: 'assets/images/profiles/bride_1.jpg',
        photos: const [
          ProfilePhoto(id: 'P1', label: 'Portrait Photo', isPrimary: true),
          ProfilePhoto(id: 'P2', label: 'Family Event'),
        ],
      ),
      Profile(
        id: 'BRD1002',
        gender: ProfileGender.bride,
        username: 'sneha.gaddam',
        accountStatus: AccountStatus.active,
        subscriptionStatus: SubscriptionStatus.expiringSoon,
        subscriptionStart: DateTime(2025, 12, 6),
        subscriptionExpiry: now.add(const Duration(days: 5)),
        createdAt: DateTime(2026, 11, 20),
        updatedAt: DateTime(2026, 11, 25),
        fullName: 'Sneha Venkatesh Gaddam',
        dateOfBirth: DateTime(2000, 9, 22),
        height: '5 ft 3 in',
        maritalStatus: 'Never Married',
        communityDetails: 'Padmashali • Bhrugu Gotra',
        motherTongue: 'Telugu',
        nativePlace: 'Karimnagar, Telangana',
        currentLocation: 'Hyderabad, Telangana',
        contactNumber: '+91 97014 88321',
        qualification: 'M.Pharm',
        institution: 'Osmania University',
        occupation: 'Clinical Research Associate',
        employerOrBusiness: 'Dr. Reddy\'s Labs',
        workLocation: 'Hyderabad',
        annualIncome: '₹8.5 LPA',
        fatherNameAndOccupation: 'Venkatesh Gaddam (Govt. Teacher)',
        motherNameAndOccupation: 'Lakshmi Gaddam (Homemaker)',
        brothers: 'None',
        sisters: '1 (Younger, Studying)',
        familyTypeAndLocation: 'Nuclear • Hyderabad',
        familyNotes: 'Looking for a well-educated groom settled in Telangana/MH.',
        preferredAgeRange: '25 - 29 yrs',
        preferredHeightRange: '5 ft 6 in+',
        preferredEducation: 'B.Tech / M.Tech / MBA / Pharma',
        preferredLocation: 'Hyderabad, Pune',
        aboutMe: 'Calm natured, enjoys cooking and badminton.',
        hobbies: 'Badminton, Cooking',
        adminRemarks: 'Subscription expires in 5 days — remind father.',
        avatarAsset: 'assets/images/profiles/bride_2.jpg',
        photos: const [
          ProfilePhoto(id: 'P3', label: 'Profile Photo 1', isPrimary: true),
        ],
      ),
      Profile(
        id: 'BRD1003',
        gender: ProfileGender.bride,
        username: 'pooja.nalla',
        accountStatus: AccountStatus.active,
        subscriptionStatus: SubscriptionStatus.expired,
        subscriptionStart: DateTime(2025, 11, 1),
        subscriptionExpiry: DateTime(2026, 11, 1),
        createdAt: DateTime(2026, 10, 10),
        updatedAt: DateTime(2026, 11, 2),
        fullName: 'Pooja Srinivas Nalla',
        dateOfBirth: DateTime(1997, 12, 3),
        height: '5 ft 5 in',
        maritalStatus: 'Never Married',
        communityDetails: 'Padmashali • Kashyapa Gotra',
        motherTongue: 'Marathi / Telugu',
        nativePlace: 'Bhiwandi, Maharashtra',
        currentLocation: 'Thane, Maharashtra',
        contactNumber: '+91 98192 55410',
        qualification: 'CA (Chartered Accountant)',
        institution: 'ICAI',
        occupation: 'Senior Tax Consultant',
        employerOrBusiness: 'Deloitte India',
        workLocation: 'Mumbai',
        annualIncome: '₹16 LPA',
        fatherNameAndOccupation: 'Srinivas Nalla (Powerloom Owner)',
        motherNameAndOccupation: 'Padma Nalla (Homemaker)',
        brothers: '1 (Married)',
        sisters: 'None',
        familyTypeAndLocation: 'Joint • Bhiwandi',
        familyNotes: 'Prefer Mumbai/Thane/Pune based groom.',
        aboutMe: 'Independent and family-loving.',
        adminRemarks: 'Renewal follow-up pending.',
        avatarAsset: 'assets/images/profiles/bride_3.jpg',
        photos: const [
          ProfilePhoto(id: 'P4', label: 'Formal Portrait', isPrimary: true),
          ProfilePhoto(id: 'P5', label: 'Traditional'),
          ProfilePhoto(id: 'P6', label: 'Casual'),
        ],
      ),
      Profile(
        id: 'BRD1004',
        gender: ProfileGender.bride,
        username: 'kavya.bommena',
        accountStatus: AccountStatus.suspended,
        subscriptionStatus: SubscriptionStatus.active,
        subscriptionStart: DateTime(2026, 8, 15),
        subscriptionExpiry: DateTime(2027, 8, 15),
        createdAt: DateTime(2026, 11, 12),
        updatedAt: DateTime(2026, 11, 27),
        fullName: 'Kavya Ramesh Bommena',
        dateOfBirth: DateTime(1998, 7, 19),
        height: '5 ft 2 in',
        maritalStatus: 'Never Married',
        communityDetails: 'Padmashali',
        motherTongue: 'Telugu',
        nativePlace: 'Warangal',
        currentLocation: 'Bengaluru',
        contactNumber: '+91 99450 32198',
        qualification: 'MBA Finance',
        institution: 'Christ University',
        occupation: 'Financial Analyst',
        employerOrBusiness: 'Accenture',
        workLocation: 'Bengaluru',
        annualIncome: '₹11 LPA',
        fatherNameAndOccupation: 'Ramesh Bommena (Retired Bank Manager)',
        motherNameAndOccupation: 'Vani Bommena (Homemaker)',
        brothers: 'None',
        sisters: 'None',
        familyTypeAndLocation: 'Nuclear • Warangal',
        familyNotes: 'Temporarily on hold per family request.',
        adminRemarks: 'Suspended temporarily — family travelling.',
        avatarAsset: 'assets/images/profiles/bride_4.jpg',
      ),
      Profile(
        id: 'BRD1005',
        gender: ProfileGender.bride,
        username: 'divya.yeldi',
        accountStatus: AccountStatus.active,
        subscriptionStatus: SubscriptionStatus.active,
        subscriptionStart: DateTime(2026, 10, 1),
        subscriptionExpiry: DateTime(2027, 10, 1),
        createdAt: DateTime(2026, 11, 30),
        updatedAt: DateTime(2026, 12, 1),
        fullName: 'Divya Mohan Yeldi',
        dateOfBirth: DateTime(2001, 1, 16),
        height: '5 ft 4 in',
        maritalStatus: 'Never Married',
        communityDetails: 'Padmashali • Markandeya Gotra',
        motherTongue: 'Telugu / Marathi',
        nativePlace: 'Solapur, Maharashtra',
        currentLocation: 'Pune, Maharashtra',
        contactNumber: '+91 98234 71209',
        qualification: 'B.Arch',
        institution: 'BNCA Pune',
        occupation: 'Interior Architect',
        employerOrBusiness: 'Studio DesignCraft',
        workLocation: 'Kothrud, Pune',
        annualIncome: '₹9.5 LPA',
        fatherNameAndOccupation: 'Mohan Yeldi (Textile Merchant)',
        motherNameAndOccupation: 'Kavita Yeldi (Homemaker)',
        brothers: '1 (Software Engineer)',
        sisters: 'None',
        familyTypeAndLocation: 'Nuclear • Solapur',
        familyNotes: 'Cultured and modern family.',
        aboutMe: 'Creative, loves architecture and classical dance.',
        hobbies: 'Sketching, Bharatanatyam',
        avatarAsset: 'assets/images/profiles/bride_5.jpg',
        photos: const [
          ProfilePhoto(id: 'P11', label: 'Portrait', isPrimary: true),
        ],
      ),
      Profile(
        id: 'GRM1001',
        gender: ProfileGender.groom,
        username: 'rohit.konda',
        accountStatus: AccountStatus.active,
        subscriptionStatus: SubscriptionStatus.active,
        subscriptionStart: DateTime(2026, 7, 1),
        subscriptionExpiry: DateTime(2027, 7, 1),
        createdAt: DateTime(2026, 11, 29),
        updatedAt: DateTime(2026, 11, 30),
        fullName: 'Rohit Shankar Konda',
        dateOfBirth: DateTime(1996, 8, 11),
        height: '5 ft 10 in',
        maritalStatus: 'Never Married',
        communityDetails: 'Padmashali • Markandeya Gotra',
        motherTongue: 'Marathi / Telugu',
        nativePlace: 'Solapur, Maharashtra',
        currentLocation: 'Pune, Maharashtra',
        contactNumber: '+91 98225 77412',
        qualification: 'M.Tech (Data Science)',
        institution: 'NIT Surathkal',
        occupation: 'Senior Software Engineer',
        employerOrBusiness: 'Microsoft India',
        workLocation: 'Hyderabad / Pune Hybrid',
        annualIncome: '₹28 LPA',
        fatherNameAndOccupation: 'Shankar Konda (Garment Exporter)',
        motherNameAndOccupation: 'Meena Konda (Homemaker)',
        brothers: 'None',
        sisters: '1 (Married, Settled in Pune)',
        familyTypeAndLocation: 'Nuclear • Solapur',
        familyNotes: 'Own house in Solapur and flat in Pune.',
        preferredAgeRange: '24 - 28 yrs',
        preferredHeightRange: '5 ft 3 in - 5 ft 7 in',
        preferredEducation: 'Graduate / Working Professional',
        preferredLocation: 'Maharashtra / Telangana',
        aboutMe: 'Fitness enthusiast, grounded, values mutual respect.',
        hobbies: 'Trekking, Photography, Cricket',
        adminRemarks: 'High-demand profile, OCR-created & verified.',
        avatarAsset: 'assets/images/profiles/groom_1.jpg',
        photos: const [
          ProfilePhoto(id: 'P7', label: 'Headshot', isPrimary: true),
          ProfilePhoto(id: 'P8', label: 'Outdoor'),
        ],
      ),
      Profile(
        id: 'GRM1002',
        gender: ProfileGender.groom,
        username: 'aditya.chilka',
        accountStatus: AccountStatus.active,
        subscriptionStatus: SubscriptionStatus.expiringSoon,
        subscriptionStart: DateTime(2025, 12, 5),
        subscriptionExpiry: now.add(const Duration(days: 4)),
        createdAt: DateTime(2026, 11, 24),
        updatedAt: DateTime(2026, 11, 26),
        fullName: 'Aditya Prakash Chilka',
        dateOfBirth: DateTime(1995, 2, 27),
        height: '5 ft 9 in',
        maritalStatus: 'Never Married',
        communityDetails: 'Padmashali • Vasishta Gotra',
        motherTongue: 'Telugu',
        nativePlace: 'Nizamabad, Telangana',
        currentLocation: 'Hyderabad, Telangana',
        contactNumber: '+91 96661 20488',
        qualification: 'B.Tech + MBA',
        institution: 'IIM Kozhikode',
        occupation: 'Product Manager',
        employerOrBusiness: 'Razorpay',
        workLocation: 'Bengaluru / Hyderabad',
        annualIncome: '₹32 LPA',
        fatherNameAndOccupation: 'Prakash Chilka (Civil Contractor)',
        motherNameAndOccupation: 'Sarita Chilka (Homemaker)',
        brothers: '1 (Younger, Software Developer)',
        sisters: 'None',
        familyTypeAndLocation: 'Nuclear • Nizamabad',
        familyNotes: 'No dowry expectations. Looking for educated bride.',
        aboutMe: 'Calm, analytical, loves travel and reading.',
        hobbies: 'Reading, Cycling',
        adminRemarks: 'Expiring in 4 days.',
        avatarAsset: 'assets/images/profiles/groom_2.jpg',
        photos: const [
          ProfilePhoto(id: 'P9', label: 'Formal Suit', isPrimary: true),
        ],
      ),
      Profile(
        id: 'GRM1003',
        gender: ProfileGender.groom,
        username: 'vikram.dasari',
        accountStatus: AccountStatus.active,
        subscriptionStatus: SubscriptionStatus.active,
        subscriptionStart: DateTime(2026, 9, 10),
        subscriptionExpiry: DateTime(2027, 9, 10),
        createdAt: DateTime(2026, 11, 18),
        updatedAt: DateTime(2026, 11, 19),
        fullName: 'Vikram Narayana Dasari',
        dateOfBirth: DateTime(1997, 11, 5),
        height: '5 ft 8 in',
        maritalStatus: 'Never Married',
        communityDetails: 'Padmashali',
        motherTongue: 'Marathi',
        nativePlace: 'Ichalkaranji, Maharashtra',
        currentLocation: 'Ichalkaranji, Maharashtra',
        contactNumber: '+91 94220 67123',
        qualification: 'B.Com, Textile Management',
        institution: 'DKTE Ichalkaranji',
        occupation: 'Textile Business Owner',
        employerOrBusiness: 'Dasari Weaving Mills',
        workLocation: 'Ichalkaranji',
        annualIncome: '₹22 LPA',
        fatherNameAndOccupation: 'Narayana Dasari (Industrialist)',
        motherNameAndOccupation: 'Asha Dasari (Homemaker)',
        brothers: '1 (Married, Joint Business)',
        sisters: '1 (Married)',
        familyTypeAndLocation: 'Joint • Ichalkaranji',
        familyNotes: 'Well-established textile unit.',
        aboutMe: 'Managing family textile business.',
        adminRemarks: 'Paid via Cash at Solapur office.',
        avatarAsset: 'assets/images/profiles/groom_3.jpg',
        photos: const [
          ProfilePhoto(id: 'P10', label: 'Studio Photo', isPrimary: true),
        ],
      ),
      Profile(
        id: 'GRM1004',
        gender: ProfileGender.groom,
        username: 'nikhil.myana',
        accountStatus: AccountStatus.active,
        subscriptionStatus: SubscriptionStatus.expired,
        subscriptionStart: DateTime(2025, 10, 15),
        subscriptionExpiry: DateTime(2026, 10, 15),
        createdAt: DateTime(2026, 10, 2),
        updatedAt: DateTime(2026, 10, 20),
        fullName: 'Nikhil Suresh Myana',
        dateOfBirth: DateTime(1994, 5, 30),
        height: '5 ft 11 in',
        maritalStatus: 'Never Married',
        communityDetails: 'Padmashali',
        motherTongue: 'Telugu / Marathi',
        nativePlace: 'Latur, Maharashtra',
        currentLocation: 'Mumbai, Maharashtra',
        contactNumber: '+91 98334 90811',
        qualification: 'MBBS, MD (General Medicine)',
        institution: 'KEM Hospital, Mumbai',
        occupation: 'Consultant Physician',
        employerOrBusiness: 'Lilavati Hospital',
        workLocation: 'Mumbai',
        annualIncome: '₹35 LPA',
        fatherNameAndOccupation: 'Dr. Suresh Myana (Physician)',
        motherNameAndOccupation: 'Dr. Rekha Myana (Gynecologist)',
        brothers: 'None',
        sisters: '1 (Dentist, Married)',
        familyTypeAndLocation: 'Nuclear • Latur',
        familyNotes: 'Doctor family.',
        aboutMe: 'Dedicated doctor, prefers medico or working bride.',
        adminRemarks: 'Subscription expired; contact for renewal.',
        avatarAsset: 'assets/images/profiles/groom_4.jpg',
      ),
      Profile(
        id: 'GRM1005',
        gender: ProfileGender.groom,
        username: 'siddharth.yeldi',
        accountStatus: AccountStatus.active,
        subscriptionStatus: SubscriptionStatus.active,
        subscriptionStart: DateTime(2026, 11, 1),
        subscriptionExpiry: DateTime(2027, 11, 1),
        createdAt: DateTime(2026, 12, 1),
        updatedAt: DateTime(2026, 12, 1),
        fullName: 'Siddharth Mahesh Yeldi',
        dateOfBirth: DateTime(1999, 6, 12),
        height: '5 ft 10 in',
        maritalStatus: 'Never Married',
        communityDetails: 'Padmashali • Bhrugu Gotra',
        motherTongue: 'Marathi / Telugu',
        nativePlace: 'Solapur, Maharashtra',
        currentLocation: 'Pune, Maharashtra',
        contactNumber: '+91 98501 44320',
        qualification: 'B.E. Electronics & Telecom',
        institution: 'PICT Pune',
        occupation: 'Lead Systems Engineer',
        employerOrBusiness: 'Nvidia Graphics',
        workLocation: 'Pune',
        annualIncome: '₹26 LPA',
        fatherNameAndOccupation: 'Mahesh Yeldi (Chartered Accountant)',
        motherNameAndOccupation: 'Jyoti Yeldi (Professor)',
        brothers: 'None',
        sisters: '1 (Married, Architect)',
        familyTypeAndLocation: 'Nuclear • Pune',
        familyNotes: 'Well-educated family settled in Pune.',
        aboutMe: 'Simple, ambitious, enjoys fitness and music.',
        hobbies: 'Running, Guitar, Reading',
        avatarAsset: 'assets/images/profiles/groom_5.jpg',
        photos: const [
          ProfilePhoto(id: 'P12', label: 'Headshot', isPrimary: true),
        ],
      ),
    ]);

    _payments.addAll([
      PaymentRecord(
        id: 'PAY-101',
        receiptNumber: 'RCP-2026-0101',
        profileId: 'BRD1001',
        customerName: 'Ananya Rajeshwar Adam',
        amount: 2500,
        paymentDate: DateTime(2026, 11, 28),
        paymentMode: PaymentMode.upi,
        transactionReference: 'UPI/433219881201',
        subscriptionStart: DateTime(2026, 6, 1),
        subscriptionExpiry: DateTime(2027, 6, 1),
        status: PaymentStatus.paid,
        adminRemarks: '12-month standard plan via GPay.',
      ),
      PaymentRecord(
        id: 'PAY-102',
        receiptNumber: 'RCP-2026-0102',
        profileId: 'GRM1001',
        customerName: 'Rohit Shankar Konda',
        amount: 3000,
        paymentDate: DateTime(2026, 11, 29),
        paymentMode: PaymentMode.bankTransfer,
        transactionReference: 'NEFT/HDFC882910',
        subscriptionStart: DateTime(2026, 7, 1),
        subscriptionExpiry: DateTime(2027, 7, 1),
        status: PaymentStatus.paid,
        adminRemarks: 'Annual premium plan.',
      ),
      PaymentRecord(
        id: 'PAY-103',
        receiptNumber: 'RCP-2026-0103',
        profileId: 'GRM1003',
        customerName: 'Vikram Narayana Dasari',
        amount: 2500,
        paymentDate: DateTime(2026, 11, 18),
        paymentMode: PaymentMode.cash,
        subscriptionStart: DateTime(2026, 9, 10),
        subscriptionExpiry: DateTime(2027, 9, 10),
        status: PaymentStatus.paid,
        adminRemarks: 'Collected in person at office.',
      ),
      PaymentRecord(
        id: 'PAY-104',
        receiptNumber: 'RCP-2026-0104',
        profileId: 'BRD1002',
        customerName: 'Sneha Venkatesh Gaddam',
        amount: 1500,
        paymentDate: DateTime(2026, 11, 20),
        paymentMode: PaymentMode.upi,
        transactionReference: 'UPI/432509112233',
        subscriptionStart: DateTime(2025, 12, 6),
        subscriptionExpiry: now.add(const Duration(days: 5)),
        status: PaymentStatus.partial,
        adminRemarks: '₹1000 balance pending for renewal.',
      ),
      PaymentRecord(
        id: 'PAY-105',
        receiptNumber: 'RCP-2026-0105',
        profileId: 'BRD1004',
        customerName: 'Kavya Ramesh Bommena',
        amount: 2500,
        paymentDate: DateTime(2026, 11, 12),
        paymentMode: PaymentMode.bankTransfer,
        transactionReference: 'IMPS/991028371',
        subscriptionStart: DateTime(2026, 8, 15),
        subscriptionExpiry: DateTime(2027, 8, 15),
        status: PaymentStatus.refunded,
        adminRemarks: 'Refunded on hold request.',
        correctionNote: 'Refunded ₹2500 via NEFT on 27 Nov 2026.',
      ),
    ]);

    _requests.addAll([
      MatchRequest(
        id: 'REQ-501',
        brideId: 'BRD1001',
        brideName: 'Ananya Rajeshwar Adam',
        groomId: 'GRM1001',
        groomName: 'Rohit Shankar Konda',
        requestDate: DateTime(2026, 11, 29, 10, 30),
        responseDate: DateTime(2026, 11, 30, 14, 15),
        status: MatchRequestStatus.accepted,
        interactionTimeline: const [
          '29 Nov 2026, 10:30 AM • Bride (BRD1001) sent match request to Groom (GRM1001).',
          '29 Nov 2026, 10:31 AM • Push notification delivered to Groom.',
          '30 Nov 2026, 02:15 PM • Groom (GRM1001) accepted the request.',
          '30 Nov 2026, 02:16 PM • Bride notified of acceptance.',
        ],
      ),
      MatchRequest(
        id: 'REQ-502',
        brideId: 'BRD1001',
        brideName: 'Ananya Rajeshwar Adam',
        groomId: 'GRM1002',
        groomName: 'Aditya Prakash Chilka',
        requestDate: DateTime(2026, 11, 30, 18, 05),
        status: MatchRequestStatus.pending,
        interactionTimeline: const [
          '30 Nov 2026, 06:05 PM • Bride (BRD1001) sent match request to Groom (GRM1002).',
          '30 Nov 2026, 06:06 PM • Push notification delivered to Groom.',
          'Awaiting Groom response.',
        ],
      ),
      MatchRequest(
        id: 'REQ-503',
        brideId: 'BRD1002',
        brideName: 'Sneha Venkatesh Gaddam',
        groomId: 'GRM1002',
        groomName: 'Aditya Prakash Chilka',
        requestDate: DateTime(2026, 11, 25, 11, 20),
        responseDate: DateTime(2026, 11, 27, 09, 45),
        status: MatchRequestStatus.rejected,
        interactionTimeline: const [
          '25 Nov 2026, 11:20 AM • Bride (BRD1002) sent match request to Groom (GRM1002).',
          '27 Nov 2026, 09:45 AM • Groom (GRM1002) declined the request.',
        ],
      ),
      MatchRequest(
        id: 'REQ-504',
        brideId: 'BRD1002',
        brideName: 'Sneha Venkatesh Gaddam',
        groomId: 'GRM1003',
        groomName: 'Vikram Narayana Dasari',
        requestDate: DateTime(2026, 12, 1, 09, 10),
        status: MatchRequestStatus.pending,
        flaggedUnusual: true,
        interactionTimeline: const [
          '01 Dec 2026, 09:10 AM • Bride (BRD1002) sent match request to Groom (GRM1003).',
          'Note: Bride subscription expires in 5 days — monitor renewal.',
        ],
      ),
    ]);

    _notifications.addAll([
      AdminNotification(
        id: 'NTF-1',
        title: 'Groom Accepted Request',
        message: 'Rohit Konda (GRM1001) accepted request from Ananya Adam (BRD1001).',
        type: 'Matchmaking',
        timestamp: DateTime(2026, 11, 30, 14, 16),
      ),
      AdminNotification(
        id: 'NTF-2',
        title: 'Upcoming Subscription Expiry',
        message: 'Aditya Chilka (GRM1002) expires in 4 days. Sneha Gaddam (BRD1002) expires in 5 days.',
        type: 'Expiry',
        timestamp: DateTime(2026, 12, 1, 08, 00),
      ),
      AdminNotification(
        id: 'NTF-3',
        title: 'New Payment Recorded',
        message: 'Receipt RCP-2026-0102 for ₹3,000 recorded for Rohit Konda (GRM1001).',
        type: 'Payment',
        timestamp: DateTime(2026, 11, 29, 17, 45),
        isRead: true,
      ),
      AdminNotification(
        id: 'NTF-4',
        title: 'OCR Review Completed',
        message: 'Ananya Adam (BRD1001) created via Biodata OCR with 1 field corrected.',
        type: 'OCR',
        timestamp: DateTime(2026, 11, 28, 12, 10),
        isRead: true,
      ),
    ]);

    _activityLogs.addAll([
      ActivityLogEntry(
        id: 'LOG-1',
        adminUser: 'Admin',
        action: 'Created account & profile (OCR)',
        target: 'BRD1001 - Ananya Rajeshwar Adam',
        timestamp: DateTime(2026, 11, 28, 12, 10),
      ),
      ActivityLogEntry(
        id: 'LOG-2',
        adminUser: 'Admin',
        action: 'Recorded payment RCP-2026-0102',
        target: 'GRM1001 - ₹3,000',
        timestamp: DateTime(2026, 11, 29, 17, 45),
      ),
      ActivityLogEntry(
        id: 'LOG-3',
        adminUser: 'Admin',
        action: 'Suspended account',
        target: 'BRD1004 - Kavya Ramesh Bommena',
        timestamp: DateTime(2026, 11, 27, 16, 20),
      ),
    ]);
  }
}
