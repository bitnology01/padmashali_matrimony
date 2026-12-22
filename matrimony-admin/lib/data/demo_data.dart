import 'package:flutter/foundation.dart';

import '../models/admin_models.dart';
import '../services/api_client.dart';
import '../services/backend_mapper.dart';

class DemoStore extends ChangeNotifier {
  DemoStore._internal();

  static final DemoStore instance = DemoStore._internal();

  final ApiClient _api = ApiClient.instance;

  final List<Profile> _profiles = [];
  final List<PaymentRecord> _payments = [];
  final List<MatchRequest> _requests = [];
  final List<SharedProfileRecord> _sharedProfiles = [];
  final List<AdvertisementItem> _advertisements = [];
  final Set<int> _subscribedUserIds = {};
  final List<AdminNotification> _notifications = [];
  final List<ActivityLogEntry> _activityLogs = [];
  DashboardStats _dashboardStats = const DashboardStats();
  AppSettingsData _settings = const AppSettingsData();
  CompanyDetailsData _companyDetails = const CompanyDetailsData(
    companyName: 'Venkatesh Narayan Donta',
    tagline: 'Namo Matrimony',
    phone: '9028724449',
    email: '',
    address: 'Solapur',
    termsSummary:
        'Accounts are created and verified by Namo Matrimony Admin. '
        'Subscriptions grant matchmaking access for the agreed period. '
        'Profile photos and family details are strictly confidential.',
    privacySummary: '',
  );

  bool _isLoading = false;
  String? _lastError;

  bool get isLoading => _isLoading;
  String? get lastError => _lastError;
  DashboardStats get dashboardStats => _dashboardStats;

  List<Profile> get profiles => List.unmodifiable(_profiles);
  List<Profile> get brides =>
      _profiles.where((p) => p.gender == ProfileGender.bride).toList();
  List<Profile> get grooms =>
      _profiles.where((p) => p.gender == ProfileGender.groom).toList();
  List<PaymentRecord> get payments => List.unmodifiable(_payments);
  List<MatchRequest> get requests => List.unmodifiable(_requests);
  List<SharedProfileRecord> get sharedProfiles =>
      List.unmodifiable(_sharedProfiles);
  List<AdvertisementItem> get advertisements =>
      List.unmodifiable(_advertisements);
  List<AdminNotification> get notifications =>
      List.unmodifiable(_notifications);
  List<ActivityLogEntry> get activityLogs => List.unmodifiable(_activityLogs);
  AppSettingsData get settings => _settings;
  CompanyDetailsData get companyDetails => _companyDetails;

  int get unreadNotificationCount =>
      _notifications.where((n) => !n.isRead).length;

  Profile? getProfileById(String id) {
    for (final p in _profiles) {
      if (p.id == id || p.backendId?.toString() == id) return p;
    }
    return null;
  }

  Profile? getProfileByBackendId(int? backendId) {
    if (backendId == null) return null;
    for (final p in _profiles) {
      if (p.backendId == backendId) return p;
    }
    return null;
  }

  Profile? getProfileByUserId(int? userId) {
    if (userId == null) return null;
    for (final p in _profiles) {
      if (p.userId == userId) return p;
    }
    return null;
  }

  List<PaymentRecord> paymentsForProfile(String profileId) =>
      _payments.where((p) => p.profileId == profileId).toList();

  bool hasSubscriptionForUser(int? userId) =>
      userId != null && _subscribedUserIds.contains(userId);

  List<MatchRequest> requestsForProfile(String profileId) => _requests
      .where((r) => r.brideId == profileId || r.groomId == profileId)
      .toList();

  String nextProfileId(ProfileGender gender) {
    final prefix = gender == ProfileGender.bride ? 'BRD' : 'GRM';
    final count = _profiles.where((p) => p.gender == gender).length + 1001;
    return '$prefix$count';
  }

  String nextReceiptNumber() {
    return 'RCPT-${DateTime.now().year}-${(1 + _payments.length).toString().padLeft(5, '0')}';
  }

  void clearAll() {
    _profiles.clear();
    _payments.clear();
    _requests.clear();
    _sharedProfiles.clear();
    _advertisements.clear();
    _subscribedUserIds.clear();
    _notifications.clear();
    _activityLogs.clear();
    _dashboardStats = const DashboardStats();
    _lastError = null;
    notifyListeners();
  }

  Future<List<dynamic>> _fetchAllPaged(
    String path, {
    int pageSize = 500,
  }) async {
    final all = <dynamic>[];
    final seenIds = <int>{};
    var skip = 0;
    while (true) {
      final resp = await _api.get(
        path,
        query: {'limit': pageSize, 'skip': skip},
      );
      final batch = (resp as List?) ?? const [];
      if (batch.isEmpty) break;
      for (final item in batch) {
        final id = ((item as Map)['id'] as num?)?.toInt();
        if (id != null && !seenIds.add(id)) continue;
        all.add(item);
      }
      if (batch.length < pageSize) break;
      skip += batch.length;
    }
    return all;
  }

  Future<void> loadAllFromBackend() async {
    _isLoading = true;
    _lastError = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _api.get('/api/admin/dashboard'),
        _fetchAllPaged('/api/admin/profiles', pageSize: 500),
        _fetchAllPaged('/api/admin/subscriptions', pageSize: 500),
        Future.value(<dynamic>[]),
        Future.value(<dynamic>[]),
        _api.get('/api/admin/activity-logs', query: {'limit': 200}),
        _api.get('/api/admin/settings'),
        _api.get('/api/company-details'),
        _api.get('/api/notifications', query: {'limit': 100}),
        _api.get('/api/admin/shared-profiles').catchError((_) => <dynamic>[]),
        _api.get('/api/admin/advertisements').catchError((_) => <dynamic>[]),
      ]);

      // 1. Dashboard stats
      final dash = (results[0] as Map).cast<String, dynamic>();
      _dashboardStats = DashboardStats(
        totalBrides: (dash['total_brides'] as num?)?.toInt() ?? 0,
        totalGrooms: (dash['total_grooms'] as num?)?.toInt() ?? 0,
        activeProfiles: (dash['active_profiles'] as num?)?.toInt() ?? 0,
        expiredSubscriptions:
            (dash['expired_subscriptions'] as num?)?.toInt() ?? 0,
        totalRequests: (dash['total_requests'] as num?)?.toInt() ?? 0,
        pendingRequests: (dash['pending_requests'] as num?)?.toInt() ?? 0,
        acceptedRequests: (dash['accepted_requests'] as num?)?.toInt() ?? 0,
        rejectedRequests: (dash['rejected_requests'] as num?)?.toInt() ?? 0,
      );

      // 2. Subscriptions mapped by user_id (latest per user) & by id
      final subsRaw = (results[2] as List?) ?? const [];
      final latestSubByUser = <int, Map<String, dynamic>>{};
      final subById = <int, Map<String, dynamic>>{};
      for (final item in subsRaw) {
        final m = (item as Map).cast<String, dynamic>();
        final subId = (m['id'] as num?)?.toInt();
        final userId = (m['user_id'] as num?)?.toInt();
        if (subId != null) subById[subId] = m;
        if (userId != null) {
          final existing = latestSubByUser[userId];
          if (existing == null ||
              ((m['id'] as num?)?.toInt() ?? 0) >
                  ((existing['id'] as num?)?.toInt() ?? 0)) {
            latestSubByUser[userId] = m;
          }
        }
      }
      _subscribedUserIds
        ..clear()
        ..addAll(latestSubByUser.keys);

      // 3. Profiles
      final profilesRaw = (results[1] as List?) ?? const [];
      _profiles
        ..clear()
        ..addAll(profilesRaw.map((item) {
          final m = (item as Map).cast<String, dynamic>();
          final userId = (m['user_id'] as num?)?.toInt();
          return BackendMapper.profileFromJson(
            m,
            subscriptionJson: userId != null ? latestSubByUser[userId] : null,
          );
        }))
        ..sort((a, b) {
          final na = int.tryParse(a.uniqueId.trim());
          final nb = int.tryParse(b.uniqueId.trim());
          if (na != null && nb != null) return na.compareTo(nb);
          return a.uniqueId
              .trim()
              .toLowerCase()
              .compareTo(b.uniqueId.trim().toLowerCase());
        });

      // 4. Payments
      final paymentsRaw = (results[3] as List?) ?? const [];
      _payments
        ..clear()
        ..addAll(paymentsRaw.map((item) {
          final m = (item as Map).cast<String, dynamic>();
          final userId = (m['user_id'] as num?)?.toInt();
          final subId = (m['subscription_id'] as num?)?.toInt();
          final profile = getProfileByUserId(userId);
          final sub = subId != null ? subById[subId] : null;
          final payDate = BackendMapper.parseDate(m['payment_date']);
          final subStart = sub != null
              ? BackendMapper.parseDate(sub['start_date'], fallback: payDate)
              : payDate;
          final subExpiry = sub != null
              ? BackendMapper.parseDate(sub['expiry_date'],
                  fallback: payDate.add(const Duration(days: 365)))
              : payDate.add(const Duration(days: 365));
          final idInt = (m['id'] as num?)?.toInt() ?? 0;
          final dateTag =
              '${payDate.year}${payDate.month.toString().padLeft(2, '0')}${payDate.day.toString().padLeft(2, '0')}';

          return PaymentRecord(
            id: idInt.toString(),
            receiptNumber: 'RCPT-$dateTag-${idInt.toString().padLeft(5, '0')}',
            profileId: profile?.id ?? 'USR-$userId',
            customerName: profile?.fullName ?? 'User #$userId',
            amount: double.tryParse(m['amount']?.toString() ?? '0') ?? 0,
            paymentDate: payDate,
            paymentMode: BackendMapper.parsePaymentMode(m['payment_mode']),
            transactionReference:
                (m['transaction_reference'] ?? '').toString(),
            subscriptionStart: subStart,
            subscriptionExpiry: subExpiry,
            status: BackendMapper.parsePaymentStatus(m['payment_status']),
            adminRemarks: (m['admin_remarks'] ?? '').toString(),
            billGenerated: m['bill_generated'] as bool? ?? false,
          );
        }));

      // 5. Matchmaking requests
      final reqsRaw = (results[4] as List?) ?? const [];
      _requests
        ..clear()
        ..addAll(reqsRaw.map((item) {
          final m = (item as Map).cast<String, dynamic>();
          final brideBackendId = (m['bride_profile_id'] as num?)?.toInt();
          final groomBackendId = (m['groom_profile_id'] as num?)?.toInt();
          final bride = getProfileByBackendId(brideBackendId);
          final groom = getProfileByBackendId(groomBackendId);
          final reqDate = BackendMapper.parseDate(m['request_date']);
          final respDate = m['response_date'] != null
              ? BackendMapper.parseDate(m['response_date'])
              : null;
          final adminAction = (m['admin_action'] ?? '').toString().trim();
          final adminActionDate = m['admin_action_date'] != null
              ? BackendMapper.parseDate(m['admin_action_date'])
              : null;
          final status = BackendMapper.parseMatchStatus(m['status']);

          return MatchRequest(
            id: m['id'].toString(),
            brideId: bride?.id ?? 'BRD#$brideBackendId',
            brideName: bride?.fullName ?? 'Bride #$brideBackendId',
            groomId: groom?.id ?? 'GRM#$groomBackendId',
            groomName: groom?.fullName ?? 'Groom #$groomBackendId',
            requestDate: reqDate,
            responseDate: respDate,
            adminAction: adminAction.isEmpty ? null : adminAction,
            adminActionDate: adminActionDate,
            status: status,
            interactionTimeline: [
              'Request sent by ${bride?.fullName ?? "Bride"}',
              if (status == MatchRequestStatus.accepted)
                'Accepted by ${groom?.fullName ?? "Groom"}'
              else if (status == MatchRequestStatus.rejected)
                'Rejected by ${groom?.fullName ?? "Groom"}'
              else if (status == MatchRequestStatus.cancelled)
                'Cancelled'
              else
                'Awaiting Groom response',
            ],
          );
        }));

      // 5b. Admin shared profiles
      final sharedRaw = (results.length > 9 ? results[9] as List? : null) ?? const [];
      _sharedProfiles
        ..clear()
        ..addAll(sharedRaw.map((item) {
          final m = (item as Map).cast<String, dynamic>();
          final spId = (m['shared_profile_id'] as num?)?.toInt() ?? 0;
          final rpId = (m['recipient_profile_id'] as num?)?.toInt() ?? 0;
          final spJson = m['shared_profile'] as Map?;
          final rpJson = m['recipient_profile'] as Map?;
          return SharedProfileRecord(
            id: (m['id'] as num?)?.toInt() ?? 0,
            sharedProfileId: spId,
            recipientProfileId: rpId,
            sharedAt: BackendMapper.parseDate(m['shared_at']),
            sharedProfile: getProfileByBackendId(spId) ??
                (spJson != null
                    ? BackendMapper.profileFromJson(spJson.cast<String, dynamic>())
                    : null),
            recipientProfile: getProfileByBackendId(rpId) ??
                (rpJson != null
                    ? BackendMapper.profileFromJson(rpJson.cast<String, dynamic>())
                    : null),
          );
        }));

      // 6. Activity logs
      final logsRaw = (results[5] as List?) ?? const [];
      _activityLogs
        ..clear()
        ..addAll(logsRaw.map((item) {
          final m = (item as Map).cast<String, dynamic>();
          return ActivityLogEntry(
            id: (m['id'] ?? '').toString(),
            adminUser: m['admin_user_id'] != null
                ? 'Admin #${m['admin_user_id']}'
                : 'Admin',
            action: (m['action'] ?? '').toString(),
            target: (m['target'] ?? '').toString(),
            timestamp: BackendMapper.parseDate(m['timestamp']),
          );
        }));

      // 7. Settings
      final sMap = (results[6] as Map).cast<String, dynamic>();
      final defaultDays =
          (sMap['default_subscription_days'] as num?)?.toInt() ?? 365;
      final rawBitnologyUrl =
          (sMap['bitnology_website_url'] ?? '').toString().trim();
      final rawAppDownloadLink =
          (sMap['app_download_link'] ?? '').toString().trim();
      final rawVideoUrl =
          (sMap['application_working_video_url'] ?? '').toString().trim();
      _settings = _settings.copyWith(
        defaultSubscriptionDays: defaultDays,
        defaultSubscriptionMonths: (defaultDays / 30).round().clamp(1, 36),
        reminderLeadDays: 7,
        requireGroomSubscription: sMap['require_groom_subscription'] == true,
        maxPhotosPerProfile: 4,
        bitnologyWebsiteUrl: rawBitnologyUrl.isEmpty
            ? 'https://bitnology.in'
            : rawBitnologyUrl,
        appDownloadLink: rawAppDownloadLink.isEmpty
            ? 'https://padmashalimatrimony.in/app'
            : rawAppDownloadLink,
        applicationWorkingVideoUrl: rawVideoUrl,
      );

      // 8. Company Details
      final cMap = (results[7] as Map).cast<String, dynamic>();
      final rawName = (cMap['company_name'] ?? '').toString().trim();
      final rawPhone = (cMap['contact_phone'] ?? '').toString().trim();
      final rawAddress = (cMap['address'] ?? '').toString().trim();
      final rawTerms = (cMap['terms_and_conditions'] ?? '').toString().trim();
      _companyDetails = _companyDetails.copyWith(
        companyName: rawName.isEmpty ? 'Namo Matrimony' : rawName,
        email: (cMap['contact_email'] ?? '').toString(),
        phone: rawPhone.isEmpty ? '9028724449' : rawPhone,
        address: rawAddress.isEmpty ? 'Solapur' : rawAddress,
        tagline: (cMap['about_text'] ?? _companyDetails.tagline).toString(),
        termsSummary:
            rawTerms.isEmpty ? _companyDetails.termsSummary : rawTerms,
        digitalSignatureUrl:
            (cMap['digital_signature_url'] ?? '').toString(),
      );

      // 9. Notifications
      final notifsRaw = (results[8] as List?) ?? const [];
      _notifications
        ..clear()
        ..addAll(notifsRaw.map((item) {
          final m = (item as Map).cast<String, dynamic>();
          return AdminNotification(
            id: m['id'].toString(),
            title: (m['title'] ?? '').toString(),
            message: (m['message'] ?? '').toString(),
            type: (m['notification_type'] ?? 'Info').toString(),
            timestamp: BackendMapper.parseDate(m['created_at']),
            isRead: m['is_read'] == true,
          );
        }));

      // 10. Advertisements
      final adsRaw = (results[10] as List?) ?? const [];
      _advertisements
        ..clear()
        ..addAll(adsRaw.map((item) {
          final m = (item as Map).cast<String, dynamic>();
          return AdvertisementItem(
            id: (m['id'] as num?)?.toInt() ?? 0,
            title: (m['title'] ?? '').toString(),
            imageUrl: (m['image_url'] ?? '').toString(),
            displayOrder: (m['display_order'] as num?)?.toInt() ?? 0,
            createdAt: BackendMapper.parseDate(m['created_at']),
          );
        }));
    } catch (e) {
      _lastError = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<({Map<String, dynamic> fields, List<String> warnings})>
      extractOcrRemote(String rawText) async {
    final resp = await _api.post('/api/admin/ocr/extract', body: {
      'raw_text': rawText,
    }) as Map<String, dynamic>;
    final fields =
        (resp['extracted_fields'] as Map?)?.cast<String, dynamic>() ?? {};
    final warnings = ((resp['warnings'] as List?) ?? const [])
        .map((e) => e.toString())
        .toList();
    return (fields: fields, warnings: warnings);
  }

  Future<
      ({
        Profile profile,
        PaymentRecord? payment,
        String tempPassword,
        String? receiptNumber,
        List<String> uploadWarnings,
      })> createAccountRemote({
    required Profile profile,
    PaymentRecord? payment,
    int? subscriptionDays,
    DateTime? subscriptionStartDate,
    DateTime? subscriptionExpiryDate,
    List<({Uint8List bytes, String filename})> photoFiles = const [],
    ({Uint8List bytes, String filename})? kundliFile,
  }) async {
    final primaryMobile = profile.contactNumber.trim().isNotEmpty
        ? profile.contactNumber.trim()
        : (profile.contactNumber2.trim().isNotEmpty
            ? profile.contactNumber2.trim()
            : profile.contactNumber3.trim());
    final body = <String, dynamic>{
      'gender': profile.gender == ProfileGender.bride ? 'BRIDE' : 'GROOM',
      'mobile_number': primaryMobile,
      'profile': BackendMapper.profileToPayload(profile),
      'admin_remarks': profile.adminRemarks.trim().isEmpty
          ? null
          : profile.adminRemarks.trim(),
      if (subscriptionDays != null) 'subscription_days': subscriptionDays,
      if (subscriptionStartDate != null)
        'subscription_start_date': BackendMapper.toIsoDate(subscriptionStartDate),
      if (subscriptionExpiryDate != null)
        'subscription_expiry_date': BackendMapper.toIsoDate(subscriptionExpiryDate),
    };

    final resp =
        await _api.post('/api/admin/profiles', body: body) as Map<String, dynamic>;

    final createdProfileId = (resp['profile_id'] as num).toInt();
    final uploadWarnings = <String>[];
    for (int i = 0; i < photoFiles.length; i++) {
      final file = photoFiles[i];
      try {
        await _api.uploadProfilePhoto(
          profileId: createdProfileId,
          bytes: file.bytes,
          filename: file.filename,
        );
      } catch (e) {
        uploadWarnings.add('Photo ${i + 1} (${file.filename}) failed: $e');
      }
    }

    if (kundliFile != null) {
      try {
        await _api.uploadProfilePhoto(
          profileId: createdProfileId,
          bytes: kundliFile.bytes,
          filename: kundliFile.filename,
          photoType: 'kundli',
        );
      } catch (e) {
        uploadWarnings.add('Kundli (${kundliFile.filename}) failed: $e');
      }
    }

    try {
      await loadAllFromBackend();
    } catch (e) {
      uploadWarnings.add('Refresh after creation failed: $e');
    }

    final createdProfile = getProfileByBackendId(createdProfileId) ?? profile;
    return (
      profile: createdProfile,
      payment: payment,
      tempPassword: (resp['temporary_password'] ?? '').toString(),
      receiptNumber: resp['receipt_number']?.toString(),
      uploadWarnings: uploadWarnings,
    );
  }

  Future<void> updateProfileRemote(Profile updated) async {
    if (updated.backendId == null) {
      throw const ApiException('Missing backend profile ID');
    }
    final body = BackendMapper.profileToPayload(updated);
    body['admin_remarks'] = updated.adminRemarks.trim().isEmpty
        ? null
        : updated.adminRemarks.trim();

    await _api.put('/api/admin/profiles/${updated.backendId}', body: body);
    await loadAllFromBackend();
  }

  Future<void> updateAccountStatusRemote(
    String profileId,
    AccountStatus nextStatus,
  ) async {
    final profile = getProfileById(profileId);
    if (profile?.backendId == null) {
      throw const ApiException('Missing backend profile ID');
    }
    await _api.patch(
      '/api/admin/profiles/${profile!.backendId}/status',
      body: {
        'profile_status': BackendMapper.accountStatusToApi(nextStatus),
        'is_active': nextStatus == AccountStatus.active,
      },
    );
    await loadAllFromBackend();
  }

  Future<void> deleteProfileRemote(String profileId) async {
    final profile = getProfileById(profileId);
    if (profile?.backendId == null) {
      throw const ApiException('Missing backend profile ID');
    }
    await _api.delete('/api/admin/profiles/${profile!.backendId}');
    await loadAllFromBackend();
  }

  Future<({String username, String temporaryPassword})>
      resetUserPasswordRemote(int userId, {String? newPassword}) async {
    final resp = await _api.post(
      '/api/admin/users/$userId/reset-password',
      body: newPassword != null ? {'new_password': newPassword} : null,
    ) as Map<String, dynamic>;
    await loadAllFromBackend();
    return (
      username: (resp['username'] ?? '').toString(),
      temporaryPassword: (resp['temporary_password'] ?? '').toString(),
    );
  }

  Future<void> forceLogoutUserRemote(int userId) async {
    await _api.post('/api/admin/users/$userId/force-logout');
    final idx = _profiles.indexWhere((p) => p.userId == userId);
    if (idx != -1) {
      _profiles[idx] = _profiles[idx].copyWith(isLoggedIn: false);
      notifyListeners();
    }
    await loadAllFromBackend();
  }

  Future<void> shareProfileRemote({
    required Profile sharedProfile,
    required Profile recipientProfile,
  }) async {
    if (sharedProfile.backendId == null || recipientProfile.backendId == null) {
      throw const ApiException('Missing backend profile ID');
    }
    await _api.post('/api/admin/shared-profiles', body: {
      'shared_profile_id': sharedProfile.backendId,
      'recipient_profile_id': recipientProfile.backendId,
    });
    await loadAllFromBackend();
  }

  Future<void> deleteSharedProfileRemote(int shareId) async {
    await _api.delete('/api/admin/shared-profiles/$shareId');
    await loadAllFromBackend();
  }

  Future<void> uploadPhotoRemote(
    Profile profile,
    Uint8List bytes,
    String filename, {
    String? photoType,
  }) async {
    if (profile.backendId == null) {
      throw const ApiException('Missing backend profile ID');
    }
    await _api.uploadProfilePhoto(
      profileId: profile.backendId!,
      bytes: bytes,
      filename: filename,
      photoType: photoType,
    );
    await loadAllFromBackend();
  }

  Future<void> replacePhotoRemote(
    Profile profile,
    ProfilePhoto photo,
    Uint8List bytes,
    String filename,
  ) async {
    if (profile.backendId == null || photo.backendId == null) {
      throw const ApiException('Missing backend image ID');
    }
    await _api.replaceProfilePhoto(
      profileId: profile.backendId!,
      imageId: photo.backendId!,
      bytes: bytes,
      filename: filename,
    );
    await loadAllFromBackend();
  }

  Future<void> deletePhotoRemote(Profile profile, ProfilePhoto photo) async {
    if (profile.backendId == null || photo.backendId == null) {
      throw const ApiException('Missing backend image ID');
    }
    await _api.delete(
      '/api/profiles/${profile.backendId}/images/${photo.backendId}',
    );
    await loadAllFromBackend();
  }

  Future<void> setPrimaryPhotoRemote(
      Profile profile, ProfilePhoto photo) async {
    if (profile.backendId == null || photo.backendId == null) {
      throw const ApiException('Missing backend image ID');
    }
    await _api.patch(
      '/api/profiles/${profile.backendId}/images/${photo.backendId}/primary',
    );
    await loadAllFromBackend();
  }

  Future<void> processMatchRequestRemote(MatchRequest req) async {
    if (req.id.trim().isEmpty) {
      throw const ApiException('Missing backend request ID');
    }
    await _api.post('/api/admin/requests/${req.id}/process');
    await loadAllFromBackend();
  }

  Future<void> rejectMatchRequestRemote(MatchRequest req) async {
    if (req.id.trim().isEmpty) {
      throw const ApiException('Missing backend request ID');
    }
    await _api.post('/api/admin/requests/${req.id}/reject');
    await loadAllFromBackend();
  }

  Future<void> recordPaymentRemote({
    required Profile profile,
    required double amount,
    required DateTime paymentDate,
    required PaymentMode paymentMode,
    String transactionReference = '',
    PaymentStatus status = PaymentStatus.paid,
    int? subscriptionDays,
    String adminRemarks = '',
  }) async {
    if (profile.userId == null) {
      throw const ApiException('Missing backend user ID for this profile');
    }
    await _api.post('/api/admin/payments', body: {
      'user_id': profile.userId,
      'amount': amount,
      'payment_date': BackendMapper.toIsoDate(paymentDate),
      'payment_mode': BackendMapper.paymentModeToApi(paymentMode),
      'transaction_reference': transactionReference.trim().isEmpty
          ? null
          : transactionReference.trim(),
      'payment_status': BackendMapper.paymentStatusToApi(status),
      if (subscriptionDays != null) 'subscription_days': subscriptionDays,
      if (adminRemarks.trim().isNotEmpty) 'admin_remarks': adminRemarks.trim(),
    });
    await loadAllFromBackend();
  }

  Future<void> updatePaymentStatusRemote(
      String paymentId, PaymentStatus status) async {
    final idInt = int.tryParse(paymentId);
    if (idInt == null) {
      throw const ApiException('Invalid payment ID');
    }
    await _api.updatePaymentStatus(
      idInt,
      BackendMapper.paymentStatusToApi(status),
    );
    await loadAllFromBackend();
  }

  Future<void> updateSettingsRemote(AppSettingsData next) async {
    await _api.put('/api/admin/settings', body: {
      'default_subscription_days': next.defaultSubscriptionDays,
      'expiry_reminder_days': 7,
      'require_groom_subscription': next.requireGroomSubscription,
      'max_photos_per_profile': next.maxPhotosPerProfile,
      'bitnology_website_url': next.bitnologyWebsiteUrl.trim().isEmpty
          ? 'https://bitnology.in'
          : next.bitnologyWebsiteUrl.trim(),
      'app_download_link': next.appDownloadLink.trim().isEmpty
          ? 'https://padmashalimatrimony.in/app'
          : next.appDownloadLink.trim(),
      'application_working_video_url':
          next.applicationWorkingVideoUrl.trim().isEmpty
              ? null
              : next.applicationWorkingVideoUrl.trim(),
    });
    _settings = next;
    await loadAllFromBackend();
  }

  Future<void> updateCompanyDetailsRemote(CompanyDetailsData next) async {
    await _api.put('/api/admin/company-details', body: {
      'company_name': next.companyName,
      'contact_email': next.email.trim().isEmpty ? null : next.email.trim(),
      'contact_phone': next.phone.trim().isEmpty ? null : next.phone.trim(),
      'address': next.address.trim().isEmpty ? null : next.address.trim(),
      'about_text': next.tagline.trim().isEmpty ? null : next.tagline.trim(),
      'terms_and_conditions': next.termsSummary.trim().isEmpty
          ? null
          : next.termsSummary.trim(),
    });
    _companyDetails = next;
    await loadAllFromBackend();
  }

  Future<void> uploadDigitalSignatureRemote(
      Uint8List bytes, String filename) async {
    final resp = await _api.uploadCompanySignature(
      bytes: bytes,
      filename: filename,
    );
    _companyDetails = _companyDetails.copyWith(
      digitalSignatureUrl: (resp['digital_signature_url'] ?? '').toString(),
    );
    notifyListeners();
  }

  Future<void> markNotificationReadRemote(String id) async {
    await _api.patch('/api/notifications/$id/read');
    final idx = _notifications.indexWhere((n) => n.id == id);
    if (idx != -1) {
      _notifications[idx] = _notifications[idx].copyWith(isRead: true);
      notifyListeners();
    }
  }

  Future<void> markAllNotificationsReadRemote() async {
    final unread = _notifications.where((n) => !n.isRead).toList();
    if (unread.isEmpty) return;
    final succeededIds = <String>{};
    Object? firstError;
    await Future.wait(
      unread.map((n) async {
        try {
          await _api.patch('/api/notifications/${n.id}/read');
          succeededIds.add(n.id);
        } catch (e) {
          firstError ??= e;
        }
      }),
    );
    for (int i = 0; i < _notifications.length; i++) {
      if (succeededIds.contains(_notifications[i].id)) {
        _notifications[i] = _notifications[i].copyWith(isRead: true);
      }
    }
    notifyListeners();
    if (firstError != null) {
      throw firstError!;
    }
  }

  // Legacy synchronous wrappers kept for compatibility where needed
  void toggleRequestFlag(String requestId) {
    final idx = _requests.indexWhere((r) => r.id == requestId);
    if (idx == -1) return;
    _requests[idx] =
        _requests[idx].copyWith(flaggedUnusual: !_requests[idx].flaggedUnusual);
    notifyListeners();
  }

  void addPaymentCorrection(
      String paymentId, String note, PaymentStatus status) {
    final idx = _payments.indexWhere((p) => p.id == paymentId);
    if (idx == -1) return;
    _payments[idx] = _payments[idx].copyWith(
      status: status,
      correctionNote: note,
    );
    notifyListeners();
  }

  Future<void> generateBillRemote(PaymentRecord payment) async {
    final numericId = int.tryParse(payment.id);
    if (numericId == null) {
      throw StateError('Payment ID is missing.');
    }
    await _api.generateBill(numericId);
    final idx = _payments.indexWhere((p) => p.id == payment.id);
    if (idx != -1) {
      _payments[idx] = _payments[idx].copyWith(billGenerated: true);
      notifyListeners();
    }
    await loadAllFromBackend();
  }

  Future<void> deletePaymentRemote(String paymentId) async {
    final numericId = int.tryParse(paymentId);
    if (numericId != null) {
      await _api.deletePayment(numericId);
    }
    _payments.removeWhere((p) => p.id == paymentId);
    notifyListeners();
    if (numericId != null) {
      await loadAllFromBackend();
    }
  }

  Future<void> uploadAdvertisementRemote(
    Uint8List bytes,
    String filename,
  ) async {
    if (_advertisements.length >= 10) {
      throw const ApiException('Maximum 10 advertisement images are allowed.');
    }
    await _api.uploadAdvertisement(bytes: bytes, filename: filename);
    await loadAllFromBackend();
  }

  Future<void> replaceAdvertisementRemote(
    int adId,
    Uint8List bytes,
    String filename,
  ) async {
    await _api.replaceAdvertisement(
      adId: adId,
      bytes: bytes,
      filename: filename,
    );
    await loadAllFromBackend();
  }

  Future<void> deleteAdvertisementRemote(int adId) async {
    await _api.delete('/api/admin/advertisements/$adId');
    _advertisements.removeWhere((a) => a.id == adId);
    notifyListeners();
    await loadAllFromBackend();
  }

  Future<void> updateProfileSubscriptionDatesRemote({
    required Profile profile,
    required DateTime startDate,
    required DateTime expiryDate,
  }) async {
    if (profile.backendId == null) {
      throw const ApiException('Missing backend profile ID.');
    }
    await _api.patch(
      '/api/admin/profiles/${profile.backendId}/subscription',
      body: {
        'start_date': BackendMapper.toIsoDate(startDate),
        'expiry_date': BackendMapper.toIsoDate(expiryDate),
      },
    );
    await loadAllFromBackend();
  }
}
