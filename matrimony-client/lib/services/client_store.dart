import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../models/user_role.dart';
import 'api_client.dart';
import 'push_notification_service.dart';

class ClientStore extends ChangeNotifier {
  ClientStore._internal();

  static final ClientStore instance = ClientStore._internal();

  final ClientApiClient _api = ClientApiClient.instance;

  bool isLoading = false;
  String? lastError;

  UserRole? role;
  ProfileModel? currentUser;
  List<ProfileModel> grooms = [];
  List<MatchRequestModel> requests = [];
  List<PaymentModel> payments = [];
  List<NotificationModel> notifications = [];

  String subscriptionStatus = 'ACTIVE';
  String subscriptionStart = '';
  String subscriptionExpiry = '';
  int subscriptionDaysRemaining = 0;

  bool hasMoreGrooms = false;
  bool isLoadingMoreGrooms = false;
  bool hasMoreNotifications = false;
  bool isLoadingMoreNotifications = false;

  String companyName = 'Padmashali Matrimony';
  String companyPhone = '9028724449';
  String companyAddress = 'Solapur';
  String companyEmail = '';
  String companyAbout = '';
  String companySignatureUrl = '';
  String bitnologyWebsiteUrl = 'https://bitnology.in';
  String companyTerms =
      'Accounts are created and verified by Padmashali Matrimony Admin. '
      'Subscriptions grant matchmaking access for the agreed period. '
      'Profile photos and family details are strictly confidential.';
  String companyPrivacyPolicy =
      'Padmashali Matrimony collects profile, family, contact, and photo details solely for community matchmaking. '
      'When an administrator scans a biodata card using OCR/AI extraction, the image is processed only to fill profile fields and is reviewed before saving. '
      'We never sell your personal data. Contact support to update or delete your account.';

  void clearAll() {
    role = null;
    currentUser = null;
    grooms = [];
    requests = [];
    payments = [];
    notifications = [];
    subscriptionStatus = 'ACTIVE';
    subscriptionStart = '';
    subscriptionExpiry = '';
    subscriptionDaysRemaining = 0;
    lastError = null;
    notifyListeners();
  }

  Future<void> loadAll(UserRole userRole) async {
    role = userRole;
    isLoading = true;
    lastError = null;
    notifyListeners();

    try {
      final futures = <Future<dynamic>>[
        _api.get('/api/profiles/me'),
        _api.get('/api/subscriptions/me'),
        _api.get('/api/payments/my-payments'),
        _api.get('/api/notifications', query: {'limit': 50}),
        _api.get('/api/company-details'),
      ];

      if (userRole == UserRole.bride) {
        futures.add(_api.get('/api/bride/grooms', query: {'limit': 50}));
        futures.add(_api.get('/api/requests/my-requests'));
      } else {
        futures.add(_api.get('/api/groom/assigned-brides'));
      }

      final results = await Future.wait(futures);
      PushNotificationService.instance.registerTokenWithBackend();

      currentUser = profileFromJson(
        (results[0] as Map).cast<String, dynamic>(),
      );

      // Subscriptions
      final subsRaw = (results[1] as List?) ?? const [];
      final subById = <int, Map<String, dynamic>>{};
      for (final s in subsRaw) {
        final m = (s as Map).cast<String, dynamic>();
        final id = (m['id'] as num?)?.toInt();
        if (id != null) subById[id] = m;
      }
      if (subsRaw.isNotEmpty) {
        final latest = (subsRaw.first as Map).cast<String, dynamic>();
        subscriptionStatus =
            (latest['subscription_status'] ?? 'ACTIVE').toString();
        final startDt = DateTime.tryParse('${latest['start_date']}');
        final expDt = DateTime.tryParse('${latest['expiry_date']}');
        subscriptionStart = startDt != null ? _formatDate(startDt) : '';
        subscriptionExpiry = expDt != null ? _formatDate(expDt) : '';
        if (expDt != null) {
          final now = DateTime.now();
          final today = DateTime(now.year, now.month, now.day);
          subscriptionDaysRemaining =
              DateTime(expDt.year, expDt.month, expDt.day)
                  .difference(today)
                  .inDays;
        }
      }

      // Payments
      final payRaw = (results[2] as List?) ?? const [];
      payments = payRaw.map((item) {
        final m = (item as Map).cast<String, dynamic>();
        final idInt = (m['id'] as num?)?.toInt() ?? 0;
        final payDt =
            DateTime.tryParse('${m['payment_date']}') ?? DateTime.now();
        final subId = (m['subscription_id'] as num?)?.toInt();
        final sub = subId != null ? subById[subId] : null;
        final subStartDt = sub != null
            ? (DateTime.tryParse('${sub['start_date']}') ?? payDt)
            : payDt;
        final subExpDt = sub != null
            ? (DateTime.tryParse('${sub['expiry_date']}') ?? payDt)
            : payDt;
        final dateTag =
            '${payDt.year}${payDt.month.toString().padLeft(2, '0')}${payDt.day.toString().padLeft(2, '0')}';

        return PaymentModel(
          backendId: idInt,
          receiptNumber: 'RCPT-$dateTag-${idInt.toString().padLeft(5, '0')}',
          amount: '₹${m['amount'] ?? 0}',
          paymentDate: _formatDate(payDt),
          paymentMode: (m['payment_mode'] ?? 'Cash').toString(),
          transactionRef: (m['transaction_reference'] ?? '—').toString(),
          status: (m['payment_status'] ?? 'Paid').toString(),
          periodStart: _formatDate(subStartDt),
          periodExpiry: _formatDate(subExpDt),
          adminRemarks: (m['admin_remarks'] ?? '').toString(),
          billGenerated: m['bill_generated'] as bool? ?? false,
        );
      }).toList();

      // Notifications
      final notifsRaw = (results[3] as List?) ?? const [];
      notifications = notifsRaw.map((item) {
        final m = (item as Map).cast<String, dynamic>();
        final createdAt =
            DateTime.tryParse('${m['created_at']}') ?? DateTime.now();
        return NotificationModel(
          id: m['id'].toString(),
          title: (m['title'] ?? '').toString(),
          message: (m['message'] ?? '').toString(),
          timeAgo: _timeAgo(createdAt),
          isRead: m['is_read'] == true,
        );
      }).toList();

      // Company details
      final comp = (results[4] as Map).cast<String, dynamic>();
      final rawName = (comp['company_name'] ?? '').toString().trim();
      final rawPhone = (comp['contact_phone'] ?? '').toString().trim();
      final rawAddress = (comp['address'] ?? '').toString().trim();
      final rawTerms = (comp['terms_and_conditions'] ?? '').toString().trim();
      final rawPrivacy = (comp['privacy_policy'] ?? '').toString().trim();
      companyName = rawName.isEmpty ? 'Padmashali Matrimony' : rawName;
      companyEmail = (comp['contact_email'] ?? '').toString();
      companyPhone = rawPhone.isEmpty ? '9028724449' : rawPhone;
      companyAddress = rawAddress.isEmpty ? 'Solapur' : rawAddress;
      companyAbout = (comp['about_text'] ?? '').toString();
      companySignatureUrl = (comp['digital_signature_url'] ?? '').toString();
      final rawBitnologyUrl =
          (comp['bitnology_website_url'] ?? '').toString().trim();
      bitnologyWebsiteUrl =
          rawBitnologyUrl.isEmpty ? 'https://bitnology.in' : rawBitnologyUrl;
      if (rawTerms.isNotEmpty) {
        companyTerms = rawTerms;
      }
      if (rawPrivacy.isNotEmpty) {
        companyPrivacyPolicy = rawPrivacy;
      }

      hasMoreNotifications =
          ((results[3] as List?) ?? const []).length >= 50;

      // Role-specific data
      if (userRole == UserRole.bride) {
        final groomsRaw = (results[5] as List?) ?? const [];
        hasMoreGrooms = groomsRaw.length >= 50;
        grooms = groomsRaw
            .map((e) => profileFromJson((e as Map).cast<String, dynamic>()))
            .toList();

        final groomById = <int, ProfileModel>{};
        for (final g in grooms) {
          if (g.backendId != null) groomById[g.backendId!] = g;
        }

        final reqsRaw = (results[6] as List?) ?? const [];
        final reqMaps = reqsRaw
            .map((item) => (item as Map).cast<String, dynamic>())
            .toList();
        final missingGroomIds = reqMaps
            .map((m) => (m['groom_profile_id'] as num?)?.toInt())
            .whereType<int>()
            .where((id) => !groomById.containsKey(id))
            .toSet()
            .toList();

        if (missingGroomIds.isNotEmpty) {
          await Future.wait(
            missingGroomIds.map((groomId) async {
              try {
                final detail = await _api.get('/api/bride/grooms/$groomId');
                groomById[groomId] =
                    profileFromJson((detail as Map).cast<String, dynamic>());
              } catch (_) {}
            }),
          );
        }

        final builtReqs = <MatchRequestModel>[];
        for (final m in reqMaps) {
          final groomId = (m['groom_profile_id'] as num?)?.toInt();
          final target = groomId != null ? groomById[groomId] : null;
          if (target != null) {
            builtReqs.add(_requestFromJson(m, target));
          }
        }
        requests = builtReqs;
      } else {
        final reqsRaw = (results[5] as List?) ?? const [];
        final reqMaps = reqsRaw
            .map((item) => (item as Map).cast<String, dynamic>())
            .toList();
        final fetched = await Future.wait(
          reqMaps.map((m) async {
            final brideId = (m['bride_profile_id'] as num?)?.toInt();
            if (brideId == null) return null;
            try {
              final detail =
                  await _api.get('/api/groom/assigned-brides/$brideId');
              final brideProfile =
                  profileFromJson((detail as Map).cast<String, dynamic>());
              return _requestFromJson(m, brideProfile);
            } catch (_) {
              return null;
            }
          }),
        );
        requests = fetched.whereType<MatchRequestModel>().toList();
      }
    } catch (e) {
      lastError = e.toString();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> sendMatchRequest(ProfileModel groom) async {
    if (groom.backendId == null) {
      throw const ApiException('Missing groom profile ID');
    }
    await _api.post('/api/requests', body: {
      'groom_profile_id': groom.backendId,
    });
    if (role != null) await loadAll(role!);
  }

  Future<void> respondToRequest(String requestId, RequestStatus status) async {
    final action = status == RequestStatus.accepted ? 'ACCEPT' : 'REJECT';
    await _api.patch('/api/requests/$requestId/respond', body: {
      'action': action,
    });
    if (role != null) await loadAll(role!);
  }

  Future<void> updateMyProfile(ProfileModel updated) async {
    final body = <String, dynamic>{
      'current_location': updated.currentLocation.trim().isEmpty
          ? null
          : updated.currentLocation.trim(),
      'education':
          updated.education.trim().isEmpty ? null : updated.education.trim(),
      'occupation':
          updated.occupation.trim().isEmpty ? null : updated.occupation.trim(),
      'employer_or_business':
          updated.employer.trim().isEmpty ? null : updated.employer.trim(),
      'work_location': updated.workLocation.trim().isEmpty
          ? null
          : updated.workLocation.trim(),
      'income': _parseIncome(updated.annualIncome),
      'about_me':
          updated.aboutMe.trim().isEmpty ? null : updated.aboutMe.trim(),
      'hobbies':
          updated.hobbies.trim().isEmpty ? null : updated.hobbies.trim(),
      'partner_preferences': {
        'age_range': updated.partnerAgeRange.trim(),
        'height_range': updated.partnerHeightRange.trim(),
        'education': updated.partnerEducation.trim(),
        'location': updated.partnerLocation.trim(),
      },
    };
    final resp = await _api.patch('/api/profiles/me', body: body)
        as Map<String, dynamic>;
    currentUser = profileFromJson(resp);
    notifyListeners();
  }

  Future<void> uploadPhoto(Uint8List bytes, String filename) async {
    final profileId = currentUser?.backendId;
    if (profileId == null) return;
    await _api.uploadProfilePhoto(
      profileId: profileId,
      bytes: bytes,
      filename: filename,
    );
    final resp = await _api.get('/api/profiles/me') as Map<String, dynamic>;
    currentUser = profileFromJson(resp);
    notifyListeners();
  }

  Future<void> replacePhoto(int index, Uint8List bytes, String filename) async {
    final u = currentUser;
    if (u?.backendId == null || index < 0 || index >= u!.photoIds.length) {
      return;
    }
    final imageId = u.photoIds[index];
    if (imageId == null) return;
    await _api.replaceProfilePhoto(
      profileId: u.backendId!,
      imageId: imageId,
      bytes: bytes,
      filename: filename,
    );
    final resp = await _api.get('/api/profiles/me') as Map<String, dynamic>;
    currentUser = profileFromJson(resp);
    notifyListeners();
  }

  Future<ProfileModel?> patchMyProfile(Map<String, dynamic> payload) async {
    final resp =
        await _api.patch('/api/profiles/me', body: payload) as Map<String, dynamic>;
    currentUser = profileFromJson(resp);
    notifyListeners();
    return currentUser;
  }

  Future<void> deletePhoto(int index) async {
    final u = currentUser;
    if (u?.backendId == null || index < 0 || index >= u!.photoIds.length) {
      return;
    }
    final imageId = u.photoIds[index];
    if (imageId == null) return;
    await _api.delete('/api/profiles/${u.backendId}/images/$imageId');
    final resp = await _api.get('/api/profiles/me') as Map<String, dynamic>;
    currentUser = profileFromJson(resp);
    notifyListeners();
  }

  Future<void> setPrimaryPhoto(int index) async {
    final u = currentUser;
    if (u?.backendId == null || index < 0 || index >= u!.photoIds.length) {
      return;
    }
    final imageId = u.photoIds[index];
    if (imageId == null) return;
    await _api.patch('/api/profiles/${u.backendId}/images/$imageId/primary');
    final resp = await _api.get('/api/profiles/me') as Map<String, dynamic>;
    currentUser = profileFromJson(resp);
    notifyListeners();
  }

  Future<void> loadMoreGrooms() async {
    if (isLoadingMoreGrooms || !hasMoreGrooms) return;
    isLoadingMoreGrooms = true;
    notifyListeners();
    try {
      final raw = await _api.get(
        '/api/bride/grooms',
        query: {'skip': grooms.length, 'limit': 50},
      );
      final list = (raw as List?) ?? const [];
      hasMoreGrooms = list.length >= 50;
      final existingIds =
          grooms.map((g) => g.backendId).whereType<int>().toSet();
      final next = list
          .map((e) => profileFromJson((e as Map).cast<String, dynamic>()))
          .where((p) => p.backendId == null || !existingIds.contains(p.backendId))
          .toList();
      grooms = [...grooms, ...next];
    } catch (_) {
    } finally {
      isLoadingMoreGrooms = false;
      notifyListeners();
    }
  }

  Future<void> loadMoreNotifications() async {
    if (isLoadingMoreNotifications || !hasMoreNotifications) return;
    isLoadingMoreNotifications = true;
    notifyListeners();
    try {
      final raw = await _api.get(
        '/api/notifications',
        query: {'skip': notifications.length, 'limit': 50},
      );
      final list = (raw as List?) ?? const [];
      hasMoreNotifications = list.length >= 50;
      final existingIds = notifications.map((n) => n.id).toSet();
      final next = list.map((item) {
        final m = (item as Map).cast<String, dynamic>();
        final dt = DateTime.tryParse('${m['created_at']}') ?? DateTime.now();
        return NotificationModel(
          id: '${m['id']}',
          title: (m['title'] ?? '').toString(),
          message: (m['message'] ?? '').toString(),
          timeAgo: _timeAgo(dt),
          isRead: m['is_read'] == true,
        );
      }).where((n) => !existingIds.contains(n.id));
      notifications = [...notifications, ...next];
    } catch (_) {
    } finally {
      isLoadingMoreNotifications = false;
      notifyListeners();
    }
  }

  Future<void> markNotificationRead(String id) async {
    await _api.patch('/api/notifications/$id/read');
    notifications = notifications
        .map((n) => n.id == id ? n.copyWith(isRead: true) : n)
        .toList();
    notifyListeners();
  }

  Future<void> markAllNotificationsRead() async {
    final unread = notifications.where((e) => !e.isRead).toList();
    if (unread.isNotEmpty) {
      await Future.wait(
        unread.map((n) async {
          try {
            await _api.patch('/api/notifications/${n.id}/read');
          } catch (_) {}
        }),
      );
    }
    notifications = notifications.map((n) => n.copyWith(isRead: true)).toList();
    notifyListeners();
  }

  MatchRequestModel _requestFromJson(
    Map<String, dynamic> m,
    ProfileModel target,
  ) {
    final statusStr = (m['status'] ?? 'PENDING').toString().toUpperCase();
    final status = switch (statusStr) {
      'ADMIN_PENDING' => RequestStatus.adminPending,
      'ACCEPTED' => RequestStatus.accepted,
      'REJECTED' => RequestStatus.rejected,
      _ => RequestStatus.pending,
    };
    final reqDt = DateTime.tryParse('${m['request_date']}') ?? DateTime.now();
    final respDt = m['response_date'] != null
        ? DateTime.tryParse('${m['response_date']}')
        : null;
    return MatchRequestModel(
      id: m['id'].toString(),
      profile: target,
      requestDate: _formatDate(reqDt),
      status: status,
      responseDate: respDt != null ? _formatDate(respDt) : null,
    );
  }

  static ProfileModel profileFromJson(Map<String, dynamic> json) {
    final genderStr = (json['gender'] ?? 'BRIDE').toString().toUpperCase();
    final role = genderStr == 'GROOM' ? UserRole.groom : UserRole.bride;
    final dobDt = DateTime.tryParse('${json['date_of_birth']}');
    int age = 25;
    if (dobDt != null) {
      final now = DateTime.now();
      age = now.year - dobDt.year;
      if (now.month < dobDt.month ||
          (now.month == dobDt.month && now.day < dobDt.day)) {
        age--;
      }
    }

    final family =
        (json['family_details'] as Map?)?.cast<String, dynamic>() ?? {};
    final prefs =
        (json['partner_preferences'] as Map?)?.cast<String, dynamic>() ?? {};
    final address = (json['address'] as Map?)?.cast<String, dynamic>() ?? {};
    final horoscope =
        (json['horoscope_details'] as Map?)?.cast<String, dynamic>() ?? {};
    final lifestyle =
        (json['lifestyle_details'] as Map?)?.cast<String, dynamic>() ?? {};

    final imagesRaw = (json['images'] as List?) ?? const [];
    final photoUrls = <String>[];
    final photoIds = <int?>[];
    int primaryIdx = 0;
    for (int i = 0; i < imagesRaw.length; i++) {
      final img = (imagesRaw[i] as Map).cast<String, dynamic>();
      final url = (img['image_url'] ?? '').toString();
      if (url.isNotEmpty) {
        photoUrls.add(url);
        photoIds.add((img['id'] as num?)?.toInt());
        if (img['is_primary'] == true) primaryIdx = photoUrls.length - 1;
      }
    }

    final heightCm = (json['height_cm'] as num?)?.toInt();
    String heightStr = '';
    if (heightCm != null && heightCm > 0) {
      final totalInches = (heightCm / 2.54).round();
      heightStr = "${totalInches ~/ 12}'${totalInches % 12}\"";
    }

    final incomeVal = double.tryParse('${json['income']}');
    String incomeStr = '';
    if (incomeVal != null && incomeVal > 0) {
      if (incomeVal >= 100000) {
        final lpa = incomeVal / 100000;
        incomeStr =
            '₹${lpa % 1 == 0 ? lpa.toStringAsFixed(0) : lpa.toStringAsFixed(1)} LPA';
      } else {
        incomeStr = '₹${incomeVal.toStringAsFixed(0)}';
      }
    }

    return ProfileModel(
      backendId: (json['id'] as num?)?.toInt(),
      profileCode: (json['profile_code'] ?? '').toString(),
      fullName: (json['full_name'] ?? '').toString(),
      role: role,
      age: age,
      dob: dobDt != null ? _formatDate(dobDt) : '',
      height: heightStr,
      weight: json['weight_kg'] != null ? '${json['weight_kg']} kg' : '',
      maritalStatus: (json['marital_status'] ?? '').toString(),
      religion: (json['religion'] ?? '').toString(),
      caste: (json['caste'] ?? '').toString(),
      gotra: (json['gotra'] ?? '').toString(),
      community: (json['community_details'] ?? '').toString(),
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
      manglik: (horoscope['manglik'] ?? '').toString(),
      grahaDetails: (horoscope['graha_details'] ?? '').toString(),
      kundliImageUrl: (horoscope['kundli_image_url'] ?? '').toString(),
      nativePlace: (json['native_place'] ?? '').toString(),
      currentLocation:
          (json['current_location'] ?? address['city'] ?? '').toString(),
      phone: (json['contact_number'] ?? '').toString(),
      whatsappNumber: (json['whatsapp_number'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      addressLine: (address['full_address'] ?? '').toString(),
      city: (address['city'] ?? '').toString(),
      state: (address['state'] ?? '').toString(),
      country: (address['country'] ?? '').toString(),
      education: (json['education'] ?? '').toString(),
      institution: (json['institution'] ?? '').toString(),
      occupation: (json['occupation'] ?? '').toString(),
      employer: (json['employer_or_business'] ?? '').toString(),
      workLocation: (json['work_location'] ?? '').toString(),
      annualIncome: incomeStr,
      fatherName: (family['father'] ?? '').toString(),
      fatherAge: (family['father_age'] ?? '').toString(),
      motherName: (family['mother'] ?? '').toString(),
      motherAge: (family['mother_age'] ?? '').toString(),
      brothers: (family['brothers'] ?? '').toString(),
      brotherDetails: (family['brother_details'] ?? '').toString(),
      sisters: (family['sisters'] ?? '').toString(),
      sisterDetails: (family['sister_details'] ?? '').toString(),
      familyType: (family['family_type_and_location'] ?? '').toString(),
      familyLocation: (family['family_notes'] ?? '').toString(),
      diet: (lifestyle['diet'] ?? '').toString(),
      smoking: (lifestyle['smoking'] ?? '').toString(),
      drinking: (lifestyle['drinking'] ?? '').toString(),
      instagramUrl: (lifestyle['instagram_url'] ?? '').toString(),
      facebookUrl: (lifestyle['facebook_url'] ?? '').toString(),
      partnerAgeRange: (prefs['age_range'] ?? '').toString(),
      partnerHeightRange: (prefs['height_range'] ?? '').toString(),
      partnerEducation: (prefs['education'] ?? '').toString(),
      partnerLocation: (prefs['location'] ?? '').toString(),
      aboutMe: (json['about_me'] ?? '').toString(),
      hobbies: (json['hobbies'] ?? '').toString(),
      avatarColor: role == UserRole.bride
          ? const Color(0xFF0EA5E9)
          : const Color(0xFF0284C7),
      photos: photoUrls,
      photoIds: photoIds,
      primaryPhotoIndex: primaryIdx,
    );
  }

  static double? _parseIncome(String incomeStr) {
    final cleaned = incomeStr.replaceAll(',', '').trim();
    final match = RegExp(r'(\d+(?:\.\d+)?)').firstMatch(cleaned);
    if (match == null) return null;
    final val = double.tryParse(match.group(1) ?? '');
    if (val == null) return null;
    if (cleaned.toLowerCase().contains('lpa') ||
        cleaned.toLowerCase().contains('lakh')) {
      return val * 100000;
    }
    return val;
  }

  static String _formatDate(DateTime dt) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${dt.day.toString().padLeft(2, '0')} ${months[dt.month - 1]} ${dt.year}';
  }

  static String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}
