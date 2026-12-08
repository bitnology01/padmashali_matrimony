import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/demo_data.dart';
import '../models/admin_models.dart';
import '../services/api_client.dart';
import '../services/app_language.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/image_crop_dialog.dart';

class CreateProfileFlowScreen extends StatefulWidget {
  final ProfileGender? initialGender;
  final bool initialUseOcr;

  const CreateProfileFlowScreen({
    super.key,
    this.initialGender,
    this.initialUseOcr = false,
  });

  @override
  State<CreateProfileFlowScreen> createState() =>
      _CreateProfileFlowScreenState();
}

class _CreateProfileFlowScreenState extends State<CreateProfileFlowScreen> {
  // Step 0: Type & Method, Step 1: OCR Scanner (if OCR), Step 2: 5-Section Form,
  // Step 3: Photo Upload, Step 4: Payment Entry, Step 5: Success & Credentials
  int _step = 0;
  int _formSubStep = 0;
  int _brothersCount = 0;
  int _sistersCount = 0;
  ProfileGender _gender = ProfileGender.bride;
  bool _useOcr = false;

  // OCR state
  bool _ocrScanning = false;
  bool _ocrFailed = false;
  String _ocrErrorMessage = '';
  String _ocrExtractedPreview = '';

  // 1. BASIC
  final _fullName = TextEditingController();
  DateTime _dob = DateTime(1999, 6, 15);
  int _heightFeet = 5;
  int _heightInches = 5;
  final _height = TextEditingController(text: '5 ft 5 in');
  final _weight = TextEditingController();
  String _maritalStatus = 'Never Married';
  final _motherTongue = TextEditingController(text: 'Telugu');
  final _customMotherTongue = TextEditingController();
  final _knownLanguages = TextEditingController();
  final List<String> _selectedKnownLanguages = [];
  String? _languageToAdd;

  static const List<String> _motherTongueOptions = [
    'Telugu',
    'Marathi',
    'Hindi',
    'English',
    'Kannada',
    'Tamil',
    'Malayalam',
    'Gujarati',
    'Bengali',
    'Odia',
    'Urdu',
    'Other',
  ];

  static const List<String> _religionOptions = [
    'Hindu',
    'Jain',
    'Buddhist',
    'Sikh',
    'Christian',
    'Muslim',
    'Parsi',
    'Other',
  ];

  static const Map<String, List<String>> _countryStates = {
    'India': [
      'Maharashtra',
      'Telangana',
      'Andhra Pradesh',
      'Karnataka',
      'Tamil Nadu',
      'Gujarat',
      'Delhi',
      'Rajasthan',
      'Uttar Pradesh',
      'West Bengal',
      'Kerala',
      'Madhya Pradesh',
      'Other',
    ],
    'USA': ['California', 'Texas', 'New York', 'New Jersey', 'Illinois', 'Other'],
    'UK': ['England', 'Scotland', 'Wales', 'Other'],
    'UAE': ['Dubai', 'Abu Dhabi', 'Sharjah', 'Other'],
    'Canada': ['Ontario', 'British Columbia', 'Alberta', 'Other'],
    'Australia': ['New South Wales', 'Victoria', 'Queensland', 'Other'],
    'Singapore': ['Singapore'],
    'Other': ['Other'],
  };

  static const Map<String, List<String>> _stateCities = {
    'Maharashtra': ['Pune', 'Mumbai', 'Solapur', 'Nagpur', 'Nashik', 'Thane', 'Kolhapur', 'Other'],
    'Telangana': ['Hyderabad', 'Warangal', 'Karimnagar', 'Nizamabad', 'Khammam', 'Other'],
    'Andhra Pradesh': ['Visakhapatnam', 'Vijayawada', 'Guntur', 'Tirupati', 'Kurnool', 'Other'],
    'Karnataka': ['Bengaluru', 'Mysuru', 'Hubballi', 'Mangaluru', 'Belagavi', 'Other'],
    'Tamil Nadu': ['Chennai', 'Coimbatore', 'Madurai', 'Tiruchirappalli', 'Salem', 'Other'],
    'Gujarat': ['Ahmedabad', 'Surat', 'Vadodara', 'Rajkot', 'Other'],
    'Delhi': ['New Delhi', 'Delhi', 'Other'],
    'Rajasthan': ['Jaipur', 'Udaipur', 'Jodhpur', 'Other'],
    'Uttar Pradesh': ['Lucknow', 'Noida', 'Kanpur', 'Varanasi', 'Other'],
    'West Bengal': ['Kolkata', 'Howrah', 'Siliguri', 'Other'],
    'Kerala': ['Kochi', 'Thiruvananthapuram', 'Kozhikode', 'Other'],
    'Madhya Pradesh': ['Indore', 'Bhopal', 'Jabalpur', 'Other'],
    'California': ['San Jose', 'San Francisco', 'Los Angeles', 'Other'],
    'Texas': ['Austin', 'Dallas', 'Houston', 'Other'],
    'New York': ['New York City', 'Buffalo', 'Other'],
    'New Jersey': ['Jersey City', 'Edison', 'Newark', 'Other'],
    'Illinois': ['Chicago', 'Other'],
    'England': ['London', 'Manchester', 'Birmingham', 'Other'],
    'Scotland': ['Edinburgh', 'Glasgow', 'Other'],
    'Wales': ['Cardiff', 'Other'],
    'Dubai': ['Dubai', 'Other'],
    'Abu Dhabi': ['Abu Dhabi', 'Other'],
    'Sharjah': ['Sharjah', 'Other'],
    'Ontario': ['Toronto', 'Ottawa', 'Mississauga', 'Other'],
    'British Columbia': ['Vancouver', 'Victoria', 'Other'],
    'Alberta': ['Calgary', 'Edmonton', 'Other'],
    'New South Wales': ['Sydney', 'Other'],
    'Victoria': ['Melbourne', 'Other'],
    'Queensland': ['Brisbane', 'Other'],
    'Singapore': ['Singapore'],
    'Other': ['Other'],
  };

  // 2. COMMUNITY
  final _religion = TextEditingController(text: 'Hindu');
  final _caste = TextEditingController(text: 'Padmashali');
  final _gotra = TextEditingController();
  final _community = TextEditingController(text: 'Padmashali');

  // 3. HOROSCOPE
  final _timeOfBirth = TextEditingController();
  final _birthTimeOnly = TextEditingController();
  String _birthAmPm = 'AM';
  final _placeOfBirth = TextEditingController();
  final _rashi = TextEditingController();
  String _manglik = 'No';
  final _grahaDetails = TextEditingController();
  ({Uint8List bytes, String filename})? _kundliFile;

  // 4. EDUCATION & CAREER
  final _qualification = TextEditingController();
  final _institution = TextEditingController();
  final _educationField = TextEditingController();
  final _occupation = TextEditingController();
  final _employer = TextEditingController();
  final _workLocation = TextEditingController();
  final _annualIncome = TextEditingController();

  // 5. FAMILY
  final _fatherName = TextEditingController();
  final _fatherOccupation = TextEditingController();
  final _father = TextEditingController();
  final _fatherAge = TextEditingController();
  final _motherName = TextEditingController();
  final _motherOccupation = TextEditingController();
  final _mother = TextEditingController();
  final _motherAge = TextEditingController();
  final _brothers = TextEditingController(text: '0');
  final _brotherDetails = TextEditingController();
  final _sisters = TextEditingController(text: '0');
  final _sisterDetails = TextEditingController();
  final _familyTypeLocation = TextEditingController();
  final _familyNotes = TextEditingController();

  // 6. LIFESTYLE & LOCATION
  String _diet = 'Vegetarian';
  String _smoking = 'No';
  String _drinking = 'No';
  final _hobbies = TextEditingController();
  final _city = TextEditingController();
  final _state = TextEditingController();
  final _country = TextEditingController(text: 'India');
  final _currentLocation = TextEditingController();

  // 7. CONTACT & ADDRESS
  final _contactNumber = TextEditingController();
  final _whatsappNumber = TextEditingController();
  final _email = TextEditingController();
  final _addressLine = TextEditingController();

  final _prefAge = TextEditingController();
  final _prefHeight = TextEditingController();
  final _prefEdu = TextEditingController();
  final _prefOcc = TextEditingController();
  final _prefLoc = TextEditingController();
  final _prefOther = TextEditingController();

  final _aboutMe = TextEditingController();
  final _otherDetails = TextEditingController();
  final _adminRemarks = TextEditingController();

  // Photos: Slot 0 = Biodata (compulsory), Slots 1..3 = Personal Images (Slot 1 compulsory, 2..3 optional)
  final List<ProfilePhoto?> _slotPhotos = [null, null, null, null];
  final List<({Uint8List bytes, String filename})?> _slotFiles = [
    null,
    null,
    null,
    null,
  ];
  List<ProfilePhoto> get _photos => _slotPhotos.whereType<ProfilePhoto>().toList();
  List<({Uint8List bytes, String filename})> get _photoFiles =>
      _slotFiles.whereType<({Uint8List bytes, String filename})>().toList();
  final _scrollController = ScrollController();
  bool _submitting = false;

  // Payment
  bool _recordPayment = true;
  final _amount = TextEditingController(text: '2500');
  final _partialAmount = TextEditingController(text: '1500');
  final _pendingAmount = TextEditingController(text: '1000');
  DateTime _startDate = DateTime.now();
  DateTime _endDate = DateTime(
    DateTime.now().year + 1,
    DateTime.now().month,
    DateTime.now().day,
  );
  PaymentMode _paymentMode = PaymentMode.upi;
  final _txRef = TextEditingController();
  PaymentStatus _paymentStatus = PaymentStatus.paid;
  final _paymentRemarks = TextEditingController();

  // Creation result
  Profile? _createdProfile;
  PaymentRecord? _createdPayment;
  String _tempPassword = '';

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final months = DemoStore.instance.settings.defaultSubscriptionMonths;
    _startDate = DateTime(now.year, now.month, now.day);
    _endDate = DateTime(now.year, now.month + months, now.day);
    if (widget.initialGender != null) {
      _gender = widget.initialGender!;
    }
    _useOcr = widget.initialUseOcr;
    if (widget.initialUseOcr) {
      _step = 1;
    } else if (widget.initialGender != null) {
      _step = 0;
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    for (final c in [
      _fullName,
      _height,
      _weight,
      _religion,
      _caste,
      _gotra,
      _community,
      _motherTongue,
      _customMotherTongue,
      _knownLanguages,
      _timeOfBirth,
      _birthTimeOnly,
      _placeOfBirth,
      _rashi,
      _grahaDetails,
      _currentLocation,
      _contactNumber,
      _whatsappNumber,
      _email,
      _addressLine,
      _qualification,
      _institution,
      _educationField,
      _occupation,
      _employer,
      _workLocation,
      _annualIncome,
      _fatherName,
      _fatherOccupation,
      _father,
      _fatherAge,
      _motherName,
      _motherOccupation,
      _mother,
      _motherAge,
      _brothers,
      _brotherDetails,
      _sisters,
      _sisterDetails,
      _familyTypeLocation,
      _familyNotes,
      _city,
      _state,
      _country,
      _prefAge,
      _prefHeight,
      _prefEdu,
      _prefOcc,
      _prefLoc,
      _prefOther,
      _aboutMe,
      _hobbies,
      _otherDetails,
      _adminRemarks,
      _amount,
      _partialAmount,
      _pendingAmount,
      _txRef,
      _paymentRemarks,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _applyHeightFromText(String raw) {
    final text = raw.trim().toLowerCase();
    if (text.isEmpty) return;
    final ftInMatch =
        RegExp(r'(\d+)\s*(?:ft|feet|\x27)\s*(\d+)?').firstMatch(text);
    if (ftInMatch != null) {
      final ft = (int.tryParse(ftInMatch.group(1) ?? '') ?? _heightFeet)
          .clamp(3, 8);
      final inch =
          (int.tryParse(ftInMatch.group(2) ?? '') ?? 0).clamp(0, 11);
      _heightFeet = ft;
      _heightInches = inch;
      _height.text = '$_heightFeet ft $_heightInches in';
      return;
    }
    final cmMatch = RegExp(r'(\d+)\s*cm').firstMatch(text);
    if (cmMatch != null) {
      final cm = int.tryParse(cmMatch.group(1) ?? '');
      if (cm != null && cm > 0) {
        final totalIn = (cm / 2.54).round();
        _heightFeet = (totalIn ~/ 12).clamp(3, 8);
        _heightInches = (totalIn % 12).clamp(0, 11);
        _height.text = '$_heightFeet ft $_heightInches in';
        return;
      }
    }
    _height.text = raw.trim();
  }

  int get _calculatedAge {
    final now = DateTime.now();
    int age = now.year - _dob.year;
    if (now.month < _dob.month ||
        (now.month == _dob.month && now.day < _dob.day)) {
      age--;
    }
    return age;
  }

  Future<void> _scanBiodataWithOcr() async {
    final file = await FilePicker.pickFile(
      type: FileType.image,
    );
    if (file == null) return;
    final rawBytes = await file.xFile.readAsBytes();
    if (rawBytes.isEmpty || !mounted) return;
    final cropped = await showImageCropDialog(
      context,
      bytes: rawBytes,
      filename: file.name,
      title: 'Crop Biodata for OCR',
    );
    if (cropped == null || !mounted) return;

    setState(() {
      _ocrScanning = true;
      _ocrFailed = false;
      _ocrErrorMessage = '';
      _ocrExtractedPreview = '';
    });

    try {
      final data =
          await ApiClient.instance.ocrBiodata(cropped.bytes, cropped.filename);
      if (!mounted) return;

      String s(String key) => (data[key] ?? '').toString().trim();

      if (s('full_name').isNotEmpty) _fullName.text = s('full_name');
      final g = s('gender').toUpperCase();
      if (g == 'BRIDE') {
        _gender = ProfileGender.bride;
      } else if (g == 'GROOM') {
        _gender = ProfileGender.groom;
      }
      final dobStr = s('date_of_birth');
      if (dobStr.isNotEmpty) {
        final parsed = DateTime.tryParse(dobStr);
        if (parsed != null) _dob = parsed;
      }
      if (s('height').isNotEmpty) _applyHeightFromText(s('height'));
      if (s('birth_time').isNotEmpty) {
        final rawBirthTime = s('birth_time');
        final amPmMatch =
            RegExp(r'\b(AM|PM)\b', caseSensitive: false).firstMatch(rawBirthTime);
        if (amPmMatch != null) {
          _birthAmPm = amPmMatch.group(1)!.toUpperCase();
        }
        final stripped = rawBirthTime
            .replaceAll(RegExp(r'\b(AM|PM)\b', caseSensitive: false), '')
            .replaceAll(RegExp(r'\s+'), ' ')
            .trim();
        _birthTimeOnly.text = stripped;
        _timeOfBirth.text = stripped.isNotEmpty
            ? '$stripped $_birthAmPm'
            : rawBirthTime;
      }
      if (s('birth_place').isNotEmpty) _placeOfBirth.text = s('birth_place');
      if (s('religion').isNotEmpty) _religion.text = s('religion');
      if (s('caste').isNotEmpty) _caste.text = s('caste');
      if (s('gotra').isNotEmpty) _gotra.text = s('gotra');
      if (s('rashi').isNotEmpty) _rashi.text = s('rashi');
      if (s('education').isNotEmpty) _qualification.text = s('education');
      if (s('occupation').isNotEmpty) _occupation.text = s('occupation');
      if (s('annual_income').isNotEmpty) _annualIncome.text = s('annual_income');
      if (s('marital_status').isNotEmpty) {
        _maritalStatus = s('marital_status');
      }
      if (s('father_name').isNotEmpty) {
        _fatherName.text = s('father_name');
        final fOcc = s('father_occupation');
        if (fOcc.isNotEmpty) _fatherOccupation.text = fOcc;
        _father.text =
            fOcc.isNotEmpty ? '${s('father_name')} ($fOcc)' : s('father_name');
      } else if (s('father_occupation').isNotEmpty) {
        _fatherOccupation.text = s('father_occupation');
      }
      if (s('father_age').isNotEmpty) _fatherAge.text = s('father_age');
      if (s('mother_name').isNotEmpty) {
        _motherName.text = s('mother_name');
        final mOcc = s('mother_occupation');
        if (mOcc.isNotEmpty) _motherOccupation.text = mOcc;
        _mother.text =
            mOcc.isNotEmpty ? '${s('mother_name')} ($mOcc)' : s('mother_name');
      } else if (s('mother_occupation').isNotEmpty) {
        _motherOccupation.text = s('mother_occupation');
      }
      if (s('mother_age').isNotEmpty) _motherAge.text = s('mother_age');
      if (s('brothers').isNotEmpty) _brothers.text = s('brothers');
      if (s('brother_details').isNotEmpty) {
        _brotherDetails.text = s('brother_details');
      }
      if (s('sisters').isNotEmpty) _sisters.text = s('sisters');
      if (s('sister_details').isNotEmpty) {
        _sisterDetails.text = s('sister_details');
      }
      if (s('family_type_and_location').isNotEmpty) {
        _familyTypeLocation.text = s('family_type_and_location');
      } else if (s('native_place').isNotEmpty) {
        _familyTypeLocation.text = s('native_place');
      }
      final notesParts = <String>[
        if (s('family_notes').isNotEmpty) s('family_notes'),
        if (s('siblings').isNotEmpty &&
            s('brother_details').isEmpty &&
            s('sister_details').isEmpty)
          'Siblings: ${s('siblings')}',
      ];
      if (notesParts.isNotEmpty) {
        _familyNotes.text = notesParts.join('\n');
      }
      if (s('address_line').isNotEmpty) {
        _addressLine.text = s('address_line');
        _currentLocation.text = s('address_line');
      }
      if (s('contact_phone').isNotEmpty) {
        _contactNumber.text = s('contact_phone');
      }
      if (s('about_me').isNotEmpty) _aboutMe.text = s('about_me');

      setState(() {
        _ocrScanning = false;
        _ocrFailed = false;
        _ocrExtractedPreview =
            'Name: ${_fullName.text}\nDOB: ${formatDate(_dob)} | Height: ${_height.text}\n'
            'Education: ${_qualification.text}\n'
            'Occupation: ${_occupation.text}\n'
            'Father: ${_father.text} | Mother: ${_mother.text}\n'
            'Brothers: ${_brothers.text} | Sisters: ${_sisters.text}\n'
            'Contact: ${_contactNumber.text}';
      });
    } catch (e) {
      debugPrint('OCR biodata error: [${ApiClient.instance.baseUrl}] $e');
      if (!mounted) return;
      final friendlyMsg = tr(
          'Please proceed with manual entry, currently OCR extraction is not working.');
      setState(() {
        _ocrScanning = false;
        _ocrFailed = true;
        _ocrErrorMessage = friendlyMsg;
        _ocrExtractedPreview = '';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(friendlyMsg),
        ),
      );
    }
  }

  Future<void> _pickPhotoForSlot(int slotIndex) async {
    final file = await FilePicker.pickFile(
      type: FileType.image,
    );
    if (file == null) return;
    final rawBytes = await file.xFile.readAsBytes();
    if (!mounted) return;
    final cropped = await showImageCropDialog(
      context,
      bytes: rawBytes,
      filename: file.name,
      title: slotIndex == 0 ? 'Crop Biodata' : 'Crop Personal Image',
    );
    if (cropped == null || !mounted) return;
    final hasPersonalPrimary =
        _slotPhotos.skip(1).any((p) => p?.isPrimary ?? false);
    setState(() {
      _slotFiles[slotIndex] = (bytes: cropped.bytes, filename: cropped.filename);
      _slotPhotos[slotIndex] = ProfilePhoto(
        id: 'NEW-${slotIndex + 1}',
        label: slotIndex == 0 ? 'Biodata' : 'Personal Image',
        // Biodata (slot 0) is never the main profile photo; slot 1 is primary by default.
        isPrimary: slotIndex == 0
            ? false
            : (slotIndex == 1
                ? !hasPersonalPrimary || (_slotPhotos[1]?.isPrimary ?? false)
                : (_slotPhotos[slotIndex]?.isPrimary ?? false)),
      );
    });
  }

  Future<void> _completeAccountCreation() async {
    if (_submitting) return;
    setState(() => _submitting = true);
    final store = DemoStore.instance;
    final id = store.nextProfileId(_gender);
    final now = DateTime.now();
    final name = _fullName.text.trim().isEmpty
        ? (_gender == ProfileGender.bride ? 'New Bride Profile' : 'New Groom Profile')
        : _fullName.text.trim();
    final username = name
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '.')
        .replaceAll(RegExp(r'^\.|\.$'), '');
    final subStart = _startDate;
    final subExpiry = _endDate;
    final today = DateTime(now.year, now.month, now.day);
    final daysLeft = DateTime(subExpiry.year, subExpiry.month, subExpiry.day)
        .difference(today)
        .inDays;
    final subStatus = daysLeft < 0
        ? SubscriptionStatus.expired
        : daysLeft <= 10
            ? SubscriptionStatus.expiringSoon
            : SubscriptionStatus.active;

    final profile = Profile(
      id: id,
      gender: _gender,
      username: username.isEmpty ? id.toLowerCase() : username,
      accountStatus: AccountStatus.active,
      subscriptionStatus: subStatus,
      subscriptionStart: subStart,
      subscriptionExpiry: subExpiry,
      createdAt: now,
      updatedAt: now,
      fullName: name,
      dateOfBirth: _dob,
      height: _height.text.trim(),
      weight: _weight.text.trim(),
      maritalStatus: _maritalStatus,
      religion: _religion.text.trim(),
      caste: _caste.text.trim(),
      gotra: _gotra.text.trim(),
      communityDetails: _community.text.trim(),
      motherTongue: _motherTongue.text.trim() == 'Other'
          ? (_customMotherTongue.text.trim().isEmpty
              ? 'Other'
              : _customMotherTongue.text.trim())
          : _motherTongue.text.trim(),
      knownLanguages: _knownLanguages.text.trim(),
      timeOfBirth: _birthTimeOnly.text.trim().isNotEmpty
          ? (RegExp(r'\b(AM|PM)\b', caseSensitive: false)
                  .hasMatch(_birthTimeOnly.text.trim())
              ? _birthTimeOnly.text
                  .trim()
                  .replaceAllMapped(
                    RegExp(r'\b(AM|PM)(?:\s+\1)+\b', caseSensitive: false),
                    (m) => m.group(1)!.toUpperCase(),
                  )
              : '${_birthTimeOnly.text.trim()} $_birthAmPm')
          : _timeOfBirth.text.trim().replaceAllMapped(
                RegExp(r'\b(AM|PM)(?:\s+\1)+\b', caseSensitive: false),
                (m) => m.group(1)!.toUpperCase(),
              ),
      placeOfBirth: _placeOfBirth.text.trim(),
      rashi: _rashi.text.trim(),
      manglik: _manglik,
      grahaDetails: _grahaDetails.text.trim(),
      nativePlace: '',
      currentLocation: [_city.text.trim(), _state.text.trim(), _country.text.trim()]
              .where((e) => e.isNotEmpty)
              .isNotEmpty
          ? [_city.text.trim(), _state.text.trim(), _country.text.trim()]
              .where((e) => e.isNotEmpty)
              .join(', ')
          : _currentLocation.text.trim(),
      contactNumber: _contactNumber.text.trim().isEmpty
          ? '+91 98000 00000'
          : _contactNumber.text.trim(),
      whatsappNumber: _whatsappNumber.text.trim(),
      email: _email.text.trim(),
      addressLine: _addressLine.text.trim(),
      qualification: _qualification.text.trim(),
      institution: _institution.text.trim(),
      educationField: _educationField.text.trim(),
      occupation: _occupation.text.trim(),
      employerOrBusiness: _employer.text.trim(),
      workLocation: _workLocation.text.trim(),
      annualIncome: _annualIncome.text.trim(),
      fatherNameAndOccupation: _fatherName.text.trim().isNotEmpty
          ? (_fatherOccupation.text.trim().isNotEmpty
              ? '${_fatherName.text.trim()} (${_fatherOccupation.text.trim()})'
              : _fatherName.text.trim())
          : _father.text.trim(),
      fatherAge: _fatherAge.text.trim(),
      motherNameAndOccupation: _motherName.text.trim().isNotEmpty
          ? (_motherOccupation.text.trim().isNotEmpty
              ? '${_motherName.text.trim()} (${_motherOccupation.text.trim()})'
              : _motherName.text.trim())
          : _mother.text.trim(),
      motherAge: _motherAge.text.trim(),
      brothers: _brothers.text.trim(),
      brotherDetails: _brotherDetails.text.trim(),
      sisters: _sisters.text.trim(),
      sisterDetails: _sisterDetails.text.trim(),
      familyTypeAndLocation: _familyTypeLocation.text.trim(),
      familyNotes: _familyNotes.text.trim(),
      diet: _diet,
      smoking: _smoking,
      drinking: _drinking,
      city: _city.text.trim(),
      state: _state.text.trim(),
      country: _country.text.trim(),
      preferredAgeRange: _prefAge.text.trim(),
      preferredHeightRange: _prefHeight.text.trim(),
      preferredEducation: _prefEdu.text.trim(),
      preferredOccupation: _prefOcc.text.trim(),
      preferredLocation: _prefLoc.text.trim(),
      preferredOther: _prefOther.text.trim(),
      aboutMe: _aboutMe.text.trim(),
      hobbies: _hobbies.text.trim(),
      otherDetails: _otherDetails.text.trim(),
      adminRemarks: _adminRemarks.text.trim(),
      photos: List.from(_photos),
    );

    PaymentRecord? payment;
    if (_recordPayment) {
      final isPartial = _paymentStatus == PaymentStatus.partial;
      final amt = isPartial
          ? (double.tryParse(_partialAmount.text.trim()) ?? 0)
          : (double.tryParse(_amount.text.trim()) ?? 0);
      final pendingText = _pendingAmount.text.trim();
      final baseRemarks = _paymentRemarks.text.trim();
      final remarks = isPartial && pendingText.isNotEmpty
          ? (baseRemarks.isEmpty
              ? 'Pending: ₹$pendingText'
              : '$baseRemarks • Pending: ₹$pendingText')
          : baseRemarks;
      payment = PaymentRecord(
        id: 'PAY-${DateTime.now().millisecondsSinceEpoch}',
        receiptNumber: store.nextReceiptNumber(),
        profileId: id,
        customerName: name,
        amount: amt,
        paymentDate: now,
        paymentMode: _paymentMode,
        transactionReference: _txRef.text.trim(),
        subscriptionStart: subStart,
        subscriptionExpiry: subExpiry,
        status: _paymentStatus,
        adminRemarks: remarks,
      );
    }

    final subDays = subExpiry.difference(subStart).inDays.clamp(1, 3650);
    try {
      final result = await store.createAccountRemote(
        profile: profile,
        payment: payment,
        subscriptionDays: subDays,
        photoFiles: _photoFiles,
        kundliFile: _kundliFile,
      );
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _createdProfile = result.profile;
        _createdPayment = result.payment;
        _tempPassword = result.tempPassword;
        _step = 5;
      });
      if (result.uploadWarnings.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.warning,
            duration: const Duration(seconds: 6),
            content: Text(
              'Account created, but some uploads failed: ${result.uploadWarnings.join("; ")}',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _submitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Account creation failed: $e')),
        );
      }
    }
  }

  void _scrollToTop() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final int currentStage;
    final String subtitle;
    if (_step == 0) {
      currentStage = 0;
      subtitle = 'Step 1 of 7 · Profile type & method';
    } else if (_step == 1) {
      currentStage = 0;
      subtitle = 'Step 1 of 7 · Biodata OCR scan';
    } else if (_step == 2) {
      currentStage = _formSubStep + 1; // 1..4 -> Step 2..5 of 7
      const formLabels = [
        'Step 2 of 7 · Basic details & community',
        'Step 3 of 7 · Horoscope & career',
        'Step 4 of 7 · Family & lifestyle',
        'Step 5 of 7 · Contact & address',
      ];
      subtitle = formLabels[_formSubStep];
    } else if (_step == 3) {
      currentStage = 5;
      subtitle = 'Step 6 of 7 · Profile photos';
    } else if (_step == 4) {
      currentStage = 6;
      subtitle = 'Step 7 of 7 · Payment & subscription';
    } else {
      currentStage = 6;
      subtitle = 'Account Created';
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          SafeArea(
            child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          InkWell(
                            borderRadius: BorderRadius.circular(999),
                            onTap: () {
                              if (_step == 0 || _step == 5) {
                                Navigator.of(context).pop();
                              } else if (_step == 2 && _formSubStep > 0) {
                                setState(() => _formSubStep--);
                              } else {
                                setState(() {
                                  if (_step == 2 && !_useOcr) {
                                    _step = 0;
                                  } else {
                                    _step = _step - 1;
                                  }
                                });
                              }
                            },
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Icon(
                                _step == 5
                                    ? Icons.close_rounded
                                    : Icons.chevron_left_rounded,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _step == 5
                                      ? 'Profile created'
                                      : 'Create your profile',
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                Text(
                                  subtitle,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (_step < 5) ...[
                        const SizedBox(height: 12),
                        Row(
                          children: List.generate(
                            7,
                            (i) {
                              final active = i <= currentStage;
                              return Expanded(
                                child: Container(
                                  height: 3.5,
                                  margin: EdgeInsets.only(right: i < 6 ? 5 : 0),
                                  decoration: BoxDecoration(
                                    color: active
                                        ? AppColors.primary
                                        : AppColors.border,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                    child: _buildStepBody(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      if (_submitting)
        const SkyBlurLoadingOverlay(
          message: 'Creating account & saving details...\nPlease wait',
        ),
    ],
  ),
    );
  }

  Widget _buildStepBody() {
    switch (_step) {
      case 0:
        return _buildTypeAndMethodStep();
      case 1:
        return _buildOcrScannerStep();
      case 2:
        return _buildProfileFormStep();
      case 3:
        return _buildPhotoUploadStep();
      case 4:
        return _buildPaymentStep();
      case 5:
        return _buildSuccessStep();
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildTypeAndMethodStep() {
    final hasPresetGender = widget.initialGender != null;
    final genderLabel = _gender == ProfileGender.bride ? 'Bride' : 'Groom';
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!hasPresetGender) ...[
              SectionCard(
                title: '1. Select Profile Type',
                child: Row(
                  children: [
                    Expanded(
                      child: _ChoiceTile(
                        icon: Icons.female_rounded,
                        title: 'Bride Profile',
                        subtitle: 'Create a new Bride account',
                        selected: _gender == ProfileGender.bride,
                        color: const Color(0xFF0284C7),
                        onTap: () =>
                            setState(() => _gender = ProfileGender.bride),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _ChoiceTile(
                        icon: Icons.male_rounded,
                        title: 'Groom Profile',
                        subtitle: 'Create a new Groom account',
                        selected: _gender == ProfileGender.groom,
                        color: const Color(0xFF0369A1),
                        onTap: () =>
                            setState(() => _gender = ProfileGender.groom),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: const BorderSide(color: AppColors.border),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            hasPresetGender
                                ? tr('Select Creation Method')
                                : tr('2. Select Creation Method'),
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        if (hasPresetGender)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.primaryContainer,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Text(
                              genderLabel,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _methodOptionCard(
                      icon: Icons.edit_note_rounded,
                      title: 'Manual Entry',
                      subtitle: 'Fill 5-section form directly',
                      selected: !_useOcr,
                      onTap: () => setState(() => _useOcr = false),
                    ),
                    const SizedBox(height: 12),
                    _methodOptionCard(
                      icon: Icons.document_scanner_outlined,
                      title: 'OCR Biodata Scan',
                      subtitle: 'Extract & review from photo',
                      selected: _useOcr,
                      onTap: () => setState(() => _useOcr = true),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            SkyPillActionsRow(
              onNext: () {
                setState(() => _step = _useOcr ? 1 : 2);
                _scrollToTop();
              },
              nextLabel: _useOcr ? 'Open OCR Scanner' : 'Save & continue',
            ),
          ],
        ),
      ),
    );
  }

  Widget _methodOptionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: selected ? AppColors.background : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: selected ? Colors.white : AppColors.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: AppColors.primary, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr(title),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    tr(subtitle),
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected
                      ? AppColors.primary
                      : AppColors.textSecondary.withValues(alpha: 0.6),
                  width: 1.8,
                ),
              ),
              child: selected
                  ? Center(
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.primary,
                        ),
                      ),
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOcrScannerStep() {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: const BorderSide(color: AppColors.border),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                tr('Biodata OCR Scanner'),
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                tr('Upload or capture biodata image to auto-fill details'),
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 24),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppColors.primaryLight.withValues(alpha: 0.7),
                          width: 1.2,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(
                            child: Container(
                              width: 60,
                              height: 60,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Icon(
                                _ocrScanning
                                    ? Icons.hourglass_top_rounded
                                    : Icons.document_scanner_outlined,
                                size: 30,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _ocrScanning
                                ? tr('Extracting biodata details from the photo...')
                                : tr('Upload a biodata image from gallery or capture by camera'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 14,
                              height: 1.4,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          if (_ocrScanning) ...[
                            const SizedBox(height: 16),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                minHeight: 6,
                                backgroundColor: AppColors.primaryContainer,
                                valueColor: const AlwaysStoppedAnimation<Color>(
                                  AppColors.primary,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 20),
                          ElevatedButton.icon(
                            onPressed:
                                _ocrScanning ? null : _scanBiodataWithOcr,
                            icon: const Icon(Icons.photo_library_outlined,
                                size: 18),
                            label: Text(tr('Upload from Gallery')),
                          ),
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              backgroundColor: Colors.white,
                            ),
                            onPressed:
                                _ocrScanning ? null : _scanBiodataWithOcr,
                            icon: const Icon(Icons.camera_alt_outlined,
                                size: 18),
                            label: Text(tr('Capture by Camera')),
                          ),
                        ],
                      ),
                    ),
                    if (_ocrFailed) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.dangerBg,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.error_outline_rounded,
                                color: AppColors.danger),
                            const SizedBox(width: 10),
                            Expanded(
                              child: SelectableText(
                                _ocrErrorMessage.isNotEmpty
                                    ? _ocrErrorMessage
                                    : tr('Please proceed with manual entry, currently OCR extraction is not working.'),
                                style: const TextStyle(color: AppColors.danger),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (_ocrExtractedPreview.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Text(
                        tr('Mapped Preview (Admin confirmation required before saving)'),
                        style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: AppColors.success,
                            fontSize: 13),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.successBg.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                              color: AppColors.success.withValues(alpha: 0.3)),
                        ),
                        child: Text(_ocrExtractedPreview),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            const SizedBox(height: 18),
            SkyPillActionsRow(
              onBack: () {
                setState(() => _step = 0);
                _scrollToTop();
              },
              onNext: () {
                setState(() => _step = 2);
                _scrollToTop();
              },
              nextLabel: 'Save & continue',
            ),
          ],
        ),
      ),
    );
  }

  bool _validateCurrentFormSubStep() {
    final missing = <String>[];
    if (_formSubStep == 0) {
      if (_fullName.text.trim().length < 2) missing.add('Full name');
      if (_maritalStatus.trim().isEmpty) missing.add('Marital status');
      if (_religion.text.trim().isEmpty) missing.add('Religion');
      if (_caste.text.trim().isEmpty) missing.add('Caste');
      if (_motherTongue.text.trim() == 'Other' &&
          _customMotherTongue.text.trim().isEmpty) {
        missing.add('Custom mother tongue');
      }
      final wStr = _weight.text.replaceAll(RegExp(r'[^0-9.]'), '').trim();
      if (wStr.isNotEmpty) {
        final w = double.tryParse(wStr);
        if (w == null || w < 25 || w > 250) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              backgroundColor: AppColors.danger,
              content: Text('Please enter a valid weight (25-250 kg).'),
            ),
          );
          return false;
        }
      }
    } else if (_formSubStep == 1) {
      if (_birthTimeOnly.text.trim().isEmpty) missing.add('Time of birth');
      if (_placeOfBirth.text.trim().isEmpty) missing.add('Place of birth');
      if (_rashi.text.trim().isEmpty) missing.add('Rashi');
    } else if (_formSubStep == 2) {
      if (_fatherName.text.trim().isEmpty) missing.add("Father's name");
      if (_motherName.text.trim().isEmpty) missing.add("Mother's name");
      for (final ageCtrl in [_fatherAge, _motherAge]) {
        final aStr = ageCtrl.text.trim();
        if (aStr.isNotEmpty) {
          final a = int.tryParse(aStr);
          if (a == null || a < 18 || a > 120) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                backgroundColor: AppColors.danger,
                content: Text("Please enter valid parent ages (18-120)."),
              ),
            );
            return false;
          }
        }
      }
    } else if (_formSubStep == 3) {
      final contactDigits = _contactNumber.text.replaceAll(RegExp(r'\D'), '');
      if (contactDigits.length < 10) {
        missing.add('Mobile number (10+ digits)');
      } else {
        final incomingKey = _phoneKey(_contactNumber.text);
        final duplicateExists = incomingKey.isNotEmpty &&
            DemoStore.instance.profiles.any(
              (p) => _phoneKey(p.contactNumber) == incomingKey,
            );
        if (duplicateExists) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              backgroundColor: AppColors.danger,
              content: Text('A user with this mobile number already exists.'),
            ),
          );
          return false;
        }
      }
      final waDigits = _whatsappNumber.text.replaceAll(RegExp(r'\D'), '');
      if (waDigits.length < 10) {
        missing.add('WhatsApp number (10+ digits)');
      }
      final emailText = _email.text.trim();
      if (emailText.isNotEmpty &&
          !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(emailText)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppColors.danger,
            content: Text('Please enter a valid email address.'),
          ),
        );
        return false;
      }
      if (_addressLine.text.trim().isEmpty) missing.add('Address');
    }
    if (missing.isEmpty) return true;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.danger,
        content: Text('Please fill required fields: ${missing.join(", ")}'),
      ),
    );
    return false;
  }

  Widget _buildProfileFormStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_useOcr)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.warningBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: AppColors.warning),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Please check the details filled in from the photo and correct anything before continuing.',
                    style: TextStyle(color: AppColors.warning, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        if (_formSubStep == 0) ...[
        NumberedFormCard(
          number: 1,
          title: 'Basic details',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LabeledField(
                label: 'Full name',
                isRequired: true,
                child: TextField(
                  controller: _fullName,
                  decoration: skyInputDecoration('Enter full name'),
                ),
              ),
              const SizedBox(height: 14),
              LabeledField(
                label: 'Profile for',
                child: SkySegmentedToggle<ProfileGender>(
                  value: _gender,
                  options: const [
                    (value: ProfileGender.groom, label: 'Groom'),
                    (value: ProfileGender.bride, label: 'Bride'),
                  ],
                  onChanged: (v) => setState(() => _gender = v),
                ),
              ),
              const SizedBox(height: 14),
              LabeledField(
                label: 'Date of birth',
                isRequired: true,
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () async {
                    final picked = await showSkyBirthDatePicker(
                      context: context,
                      initialDate: _dob,
                      firstYear: 1970,
                      lastYear: 2008,
                    );
                    if (picked != null) setState(() => _dob = picked);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 11),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.calendar_today_rounded,
                          size: 16,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            formatDate(_dob),
                            style: const TextStyle(
                              fontSize: 14.5,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.primaryContainer,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '$_calculatedAge yrs',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: LabeledField(
                      label: 'Height (Feet)',
                      child: DropdownButtonFormField<int>(
                        value: _heightFeet,
                        isExpanded: true,
                        decoration: skyInputDecoration('Feet'),
                        items: [3, 4, 5, 6, 7, 8]
                            .map((f) => DropdownMenuItem<int>(
                                  value: f,
                                  child: Text('$f ft',
                                      overflow: TextOverflow.ellipsis),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v == null) return;
                          setState(() {
                            _heightFeet = v;
                            _height.text = '$_heightFeet ft $_heightInches in';
                          });
                        },
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: LabeledField(
                      label: 'Height (Inches)',
                      child: DropdownButtonFormField<int>(
                        value: _heightInches,
                        isExpanded: true,
                        decoration: skyInputDecoration('Inches (0-11)'),
                        items: List<int>.generate(12, (i) => i)
                            .map((inch) => DropdownMenuItem<int>(
                                  value: inch,
                                  child: Text('$inch in',
                                      overflow: TextOverflow.ellipsis),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v == null) return;
                          setState(() {
                            _heightInches = v;
                            _height.text = '$_heightFeet ft $_heightInches in';
                          });
                        },
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              LabeledField(
                label: 'Weight (kg)',
                child: TextField(
                  controller: _weight,
                  keyboardType: TextInputType.number,
                  decoration: skyInputDecoration('e.g. 68'),
                ),
              ),
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Converted: ${_height.text}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              LabeledField(
                label: 'Marital status',
                isRequired: true,
                child: SkyChoiceChips(
                  options: const [
                    'Never Married',
                    'Divorced',
                    'Widowed',
                    'Awaiting divorce',
                  ],
                  value: _maritalStatus,
                  onChanged: (v) => setState(() => _maritalStatus = v),
                ),
              ),
              const SizedBox(height: 14),
              LabeledField(
                label: 'Mother tongue',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue:
                          _motherTongueOptions.contains(_motherTongue.text)
                              ? _motherTongue.text
                              : 'Telugu',
                      isExpanded: true,
                      decoration: skyInputDecoration('Select mother tongue'),
                      items: _motherTongueOptions
                          .map((lang) =>
                              DropdownMenuItem(value: lang, child: Text(lang)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) {
                          setState(() => _motherTongue.text = v);
                        }
                      },
                    ),
                    if (_motherTongue.text == 'Other') ...[
                      const SizedBox(height: 10),
                      TextField(
                        controller: _customMotherTongue,
                        decoration:
                            skyInputDecoration('Enter mother tongue manually'),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              LabeledField(
                label: 'Known languages',
                optionalText: '(optional)',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: _languageToAdd,
                            isExpanded: true,
                            decoration: skyInputDecoration('Select language'),
                            items: _motherTongueOptions
                                .where((l) =>
                                    !_selectedKnownLanguages.contains(l))
                                .map((lang) => DropdownMenuItem(
                                    value: lang, child: Text(lang)))
                                .toList(),
                            onChanged: (v) =>
                                setState(() => _languageToAdd = v),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () {
                            final lang = _languageToAdd;
                            if (lang == null ||
                                _selectedKnownLanguages.contains(lang)) {
                              return;
                            }
                            setState(() {
                              _selectedKnownLanguages.add(lang);
                              _languageToAdd = null;
                              _knownLanguages.text =
                                  _selectedKnownLanguages.join(', ');
                            });
                          },
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('Add language'),
                        ),
                      ],
                    ),
                    if (_selectedKnownLanguages.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: _selectedKnownLanguages
                            .map((lang) => Chip(
                                  label: Text(lang),
                                  onDeleted: () {
                                    setState(() {
                                      _selectedKnownLanguages.remove(lang);
                                      _knownLanguages.text =
                                          _selectedKnownLanguages.join(', ');
                                    });
                                  },
                                ))
                            .toList(),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        NumberedFormCard(
          number: 2,
          title: 'Community',
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: LabeledField(
                      label: 'Religion',
                      isRequired: true,
                      child: DropdownButtonFormField<String>(
                        initialValue: _religionOptions.contains(_religion.text)
                            ? _religion.text
                            : 'Hindu',
                        isExpanded: true,
                        decoration: skyInputDecoration('Select religion'),
                        items: _religionOptions
                            .map((rel) =>
                                DropdownMenuItem(value: rel, child: Text(rel)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setState(() => _religion.text = v);
                          }
                        },
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: LabeledField(
                      label: 'Caste',
                      isRequired: true,
                      child: TextField(
                        controller: _caste,
                        decoration: skyInputDecoration('e.g. Padmashali'),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              LabeledField(
                label: 'Gotra',
                optionalText: '(optional)',
                child: TextField(
                  controller: _gotra,
                  decoration: skyInputDecoration('Enter gotra'),
                ),
              ),
            ],
          ),
        ),
        ],
        if (_formSubStep == 1) ...[
        NumberedFormCard(
          number: 3,
          title: 'Horoscope',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: LabeledField(
                      label: 'Time of birth',
                      isRequired: true,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () async {
                          final picked = await showTimePicker(
                            context: context,
                            initialTime: TimeOfDay.now(),
                          );
                          if (picked != null) {
                            final h12 = picked.hourOfPeriod == 0
                                ? 12
                                : picked.hourOfPeriod;
                            final mm =
                                picked.minute.toString().padLeft(2, '0');
                            setState(() {
                              _birthTimeOnly.text =
                                  '${h12.toString().padLeft(2, '0')}:$mm';
                              _birthAmPm =
                                  picked.period == DayPeriod.am ? 'AM' : 'PM';
                            });
                          }
                        },
                        child: IgnorePointer(
                          child: TextField(
                            controller: _birthTimeOnly,
                            readOnly: true,
                            decoration: skyInputDecoration('Tap to pick time')
                                .copyWith(
                              suffixIcon: const Icon(Icons.access_time_rounded),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: LabeledField(
                      label: 'AM / PM',
                      child: SkySegmentedToggle<String>(
                        value: _birthAmPm,
                        options: const [
                          (value: 'AM', label: 'AM'),
                          (value: 'PM', label: 'PM'),
                        ],
                        onChanged: (v) => setState(() => _birthAmPm = v),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              LabeledField(
                label: 'Place of birth',
                isRequired: true,
                child: TextField(
                  controller: _placeOfBirth,
                  decoration: skyInputDecoration('City / Town'),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: LabeledField(
                      label: 'Rashi',
                      isRequired: true,
                      child: DropdownButtonFormField<String>(
                        initialValue: kRashiOptions.contains(_rashi.text)
                            ? _rashi.text
                            : null,
                        isExpanded: true,
                        decoration: skyInputDecoration('Select Rashi'),
                        items: kRashiOptions
                            .map((r) => DropdownMenuItem(
                                value: r,
                                child: Text(r, overflow: TextOverflow.ellipsis)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _rashi.text = v);
                        },
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              LabeledField(
                label: 'Manglik',
                child: SkySegmentedToggle<String>(
                  value: ['Yes', 'No', 'Not sure'].contains(_manglik)
                      ? _manglik
                      : 'No',
                  options: const [
                    (value: 'Yes', label: 'Yes'),
                    (value: 'No', label: 'No'),
                    (value: 'Not sure', label: 'Not sure'),
                  ],
                  onChanged: (v) => setState(() => _manglik = v),
                ),
              ),
              const SizedBox(height: 14),
              LabeledField(
                label: 'Graha details',
                optionalText: '(optional)',
                child: TextField(
                  controller: _grahaDetails,
                  decoration: skyInputDecoration('Enter graha details'),
                ),
              ),
              const SizedBox(height: 14),
              LabeledField(
                label: 'Kundli image',
                optionalText: '(optional)',
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          backgroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          side: const BorderSide(color: AppColors.border),
                        ),
                        onPressed: () async {
                          final file = await FilePicker.pickFile(
                            type: FileType.image,
                          );
                          if (file == null) return;
                          final rawBytes = await file.xFile.readAsBytes();
                          if (!mounted) return;
                          final cropped = await showImageCropDialog(
                            context,
                            bytes: rawBytes,
                            filename: file.name,
                            title: 'Crop Kundli Image',
                          );
                          if (cropped == null || !mounted) return;
                          setState(() {
                            _kundliFile =
                                (bytes: cropped.bytes, filename: cropped.filename);
                          });
                        },
                        icon: const Icon(Icons.upload_file_outlined, size: 18),
                        label: Text(
                          _kundliFile != null
                              ? 'Kundli: ${_kundliFile!.filename}'
                              : 'Upload Kundli Image',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    if (_kundliFile != null) ...[
                      const SizedBox(width: 8),
                      IconButton(
                        tooltip: 'Remove Kundli Image',
                        onPressed: () => setState(() => _kundliFile = null),
                        icon: const Icon(Icons.close_rounded,
                            color: AppColors.danger),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        NumberedFormCard(
          number: 4,
          title: 'Education & career',
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: LabeledField(
                      label: 'Qualification',
                      child: TextField(
                        controller: _qualification,
                        decoration: skyInputDecoration('e.g. B.Tech / MBA'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: LabeledField(
                      label: 'Occupation',
                      child: TextField(
                        controller: _occupation,
                        decoration: skyInputDecoration('e.g. Software Engineer'),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: LabeledField(
                      label: 'Company',
                      child: TextField(
                        controller: _employer,
                        decoration: skyInputDecoration('Company / Business'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: LabeledField(
                      label: 'Annual income',
                      child: TextField(
                        controller: _annualIncome,
                        decoration: skyInputDecoration('e.g. 12 LPA'),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        ],
        if (_formSubStep == 2) ...[
        NumberedFormCard(
          number: 5,
          title: 'Family',
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: LabeledField(
                      label: "Father's name",
                      isRequired: true,
                      child: TextField(
                        controller: _fatherName,
                        decoration: skyInputDecoration('Full name'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: LabeledField(
                      label: 'Occupation',
                      child: TextField(
                        controller: _fatherOccupation,
                        decoration: skyInputDecoration('e.g. Business'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: LabeledField(
                      label: 'Age',
                      child: TextField(
                        controller: _fatherAge,
                        keyboardType: TextInputType.number,
                        decoration: skyInputDecoration('Age'),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: LabeledField(
                      label: "Mother's name",
                      isRequired: true,
                      child: TextField(
                        controller: _motherName,
                        decoration: skyInputDecoration('Full name'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: LabeledField(
                      label: 'Occupation',
                      child: TextField(
                        controller: _motherOccupation,
                        decoration: skyInputDecoration('e.g. Homemaker'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: LabeledField(
                      label: 'Age',
                      child: TextField(
                        controller: _motherAge,
                        keyboardType: TextInputType.number,
                        decoration: skyInputDecoration('Age'),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: LabeledField(
                      label: 'Brothers',
                      child: SkyCounterField(
                        value: _brothersCount,
                        onChanged: (v) {
                          setState(() {
                            _brothersCount = v;
                            _brothers.text = '$v';
                          });
                        },
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: LabeledField(
                      label: 'Sisters',
                      child: SkyCounterField(
                        value: _sistersCount,
                        onChanged: (v) {
                          setState(() {
                            _sistersCount = v;
                            _sisters.text = '$v';
                          });
                        },
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              LabeledField(
                label: "Brothers' details",
                child: TextField(
                  controller: _brotherDetails,
                  decoration: skyInputDecoration('Occupation, married or single'),
                ),
              ),
              const SizedBox(height: 14),
              LabeledField(
                label: "Sisters' details",
                child: TextField(
                  controller: _sisterDetails,
                  decoration: skyInputDecoration('Occupation, married or single'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        NumberedFormCard(
          number: 6,
          title: 'Lifestyle & location',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LabeledField(
                label: 'Diet',
                child: SkySegmentedToggle<String>(
                  value: ['Vegetarian', 'Eggetarian', 'Non-veg'].contains(_diet)
                      ? _diet
                      : 'Vegetarian',
                  options: const [
                    (value: 'Vegetarian', label: 'Vegetarian'),
                    (value: 'Eggetarian', label: 'Eggetarian'),
                    (value: 'Non-veg', label: 'Non-veg'),
                  ],
                  onChanged: (v) => setState(() => _diet = v),
                ),
              ),
              const SizedBox(height: 14),
              LabeledField(
                label: 'Smoking',
                child: SkySegmentedToggle<String>(
                  value: ['No', 'Sometimes', 'Yes'].contains(_smoking)
                      ? _smoking
                      : 'No',
                  options: const [
                    (value: 'No', label: 'No'),
                    (value: 'Sometimes', label: 'Sometimes'),
                    (value: 'Yes', label: 'Yes'),
                  ],
                  onChanged: (v) => setState(() => _smoking = v),
                ),
              ),
              const SizedBox(height: 14),
              LabeledField(
                label: 'Drinking',
                child: SkySegmentedToggle<String>(
                  value: ['No', 'Sometimes', 'Yes'].contains(_drinking)
                      ? _drinking
                      : 'No',
                  options: const [
                    (value: 'No', label: 'No'),
                    (value: 'Sometimes', label: 'Sometimes'),
                    (value: 'Yes', label: 'Yes'),
                  ],
                  onChanged: (v) => setState(() => _drinking = v),
                ),
              ),
              const SizedBox(height: 14),
              LabeledField(
                label: 'Hobbies',
                optionalText: '(optional)',
                child: TextField(
                  controller: _hobbies,
                  decoration: skyInputDecoration('e.g. Reading, Music, Travel'),
                ),
              ),
              const SizedBox(height: 14),
              Builder(
                builder: (context) {
                  final countryVal = _countryStates.containsKey(_country.text)
                      ? _country.text
                      : 'India';
                  final stateOptions =
                      _countryStates[countryVal] ?? const ['Other'];
                  final stateVal = stateOptions.contains(_state.text)
                      ? _state.text
                      : stateOptions.first;
                  final cityOptions = _stateCities[stateVal] ?? const ['Other'];
                  final cityVal = cityOptions.contains(_city.text)
                      ? _city.text
                      : cityOptions.first;

                  if (_country.text.isEmpty) _country.text = countryVal;
                  if (_state.text.isEmpty) _state.text = stateVal;
                  if (_city.text.isEmpty) _city.text = cityVal;

                  return Row(
                    children: [
                      Expanded(
                        child: LabeledField(
                          label: 'City',
                          child: DropdownButtonFormField<String>(
                            initialValue: cityVal,
                            isExpanded: true,
                            decoration: skyInputDecoration('City'),
                            items: cityOptions
                                .map((c) => DropdownMenuItem(
                                    value: c, child: Text(c)))
                                .toList(),
                            onChanged: (v) {
                              if (v != null) {
                                setState(() => _city.text = v);
                              }
                            },
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: LabeledField(
                          label: 'State',
                          child: DropdownButtonFormField<String>(
                            initialValue: stateVal,
                            isExpanded: true,
                            decoration: skyInputDecoration('State'),
                            items: stateOptions
                                .map((s) => DropdownMenuItem(
                                    value: s, child: Text(s)))
                                .toList(),
                            onChanged: (v) {
                              if (v != null) {
                                final nextCities =
                                    _stateCities[v] ?? const ['Other'];
                                setState(() {
                                  _state.text = v;
                                  _city.text = nextCities.first;
                                });
                              }
                            },
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: LabeledField(
                          label: 'Country',
                          child: DropdownButtonFormField<String>(
                            initialValue: countryVal,
                            isExpanded: true,
                            decoration: skyInputDecoration('Country'),
                            items: _countryStates.keys
                                .map((c) => DropdownMenuItem(
                                    value: c, child: Text(c)))
                                .toList(),
                            onChanged: (v) {
                              if (v != null) {
                                final nextStates =
                                    _countryStates[v] ?? const ['Other'];
                                final firstState = nextStates.first;
                                final nextCities =
                                    _stateCities[firstState] ?? const ['Other'];
                                setState(() {
                                  _country.text = v;
                                  _state.text = firstState;
                                  _city.text = nextCities.first;
                                });
                              }
                            },
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
        ],
        if (_formSubStep == 3) ...[
        NumberedFormCard(
          number: 7,
          title: 'Contact & address',
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: LabeledField(
                      label: 'Mobile number',
                      isRequired: true,
                      child: TextField(
                        controller: _contactNumber,
                        keyboardType: TextInputType.phone,
                        decoration: skyInputDecoration('+91 98XXXXXXXX'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: LabeledField(
                      label: 'WhatsApp number',
                      isRequired: true,
                      child: TextField(
                        controller: _whatsappNumber,
                        keyboardType: TextInputType.phone,
                        decoration: skyInputDecoration('+91 98XXXXXXXX'),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              LabeledField(
                label: 'Email',
                child: TextField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: skyInputDecoration('name@example.com'),
                ),
              ),
              const SizedBox(height: 14),
              LabeledField(
                label: 'Address',
                isRequired: true,
                child: TextField(
                  controller: _addressLine,
                  maxLines: 2,
                  decoration: skyInputDecoration('House no, street, area'),
                ),
              ),
              const SizedBox(height: 14),
              LabeledField(
                label: 'Private admin remarks',
                optionalText: '(optional)',
                child: TextField(
                  controller: _adminRemarks,
                  maxLines: 2,
                  decoration: skyInputDecoration('Notes for the admin team'),
                ),
              ),
              const SizedBox(height: 8),
              const Row(
                children: [
                  Icon(Icons.lock_outline_rounded,
                      size: 14, color: AppColors.textSecondary),
                  SizedBox(width: 6),
                  Text(
                    'Only the admin team can see this',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        ],
        const SizedBox(height: 20),
        SkyPillActionsRow(
          onBack: _formSubStep > 0
              ? () {
                  setState(() => _formSubStep--);
                  _scrollToTop();
                }
              : () {
                  setState(() => _step = _useOcr ? 1 : 0);
                  _scrollToTop();
                },
          onNext: () {
            if (!_validateCurrentFormSubStep()) return;
            setState(() {
              if (_formSubStep < 3) {
                _formSubStep++;
              } else {
                _step = 3;
              }
            });
            _scrollToTop();
          },
          nextLabel:
              _formSubStep < 3 ? 'Save & continue' : 'Continue to photos',
        ),
      ],
    );
  }

  Widget _buildPhotoUploadStep() {
    const maxPhotos = 4;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: const BorderSide(color: AppColors.border),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            tr('Profile Photos'),
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.primaryContainer,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Text(
                            '${_photos.length} / $maxPhotos',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      tr('Biodata image and 1st personal photo (profile image) are compulsory. You can also add up to 2 more personal photos.'),
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppColors.primaryLight.withValues(alpha: 0.7),
                          width: 1.2,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: List.generate(4, (i) {
                              final photo = _slotPhotos[i];
                              final fileData = _slotFiles[i];
                              final hasPhoto = photo != null;
                              final isBiodata = i == 0;
                              final isCompulsory = i == 0 || i == 1;
                              return Expanded(
                                child: Padding(
                                  padding: EdgeInsets.only(right: i < 3 ? 8 : 0),
                                  child: Column(
                                    children: [
                                      InkWell(
                                        borderRadius: BorderRadius.circular(14),
                                        onTap: !hasPhoto
                                            ? () => _pickPhotoForSlot(i)
                                            : isBiodata
                                                ? null
                                                : () {
                                                    setState(() {
                                                      for (int j = 1; j < 4; j++) {
                                                        if (_slotPhotos[j] != null) {
                                                          _slotPhotos[j] =
                                                              _slotPhotos[j]!
                                                                  .copyWith(
                                                                      isPrimary:
                                                                          j == i);
                                                        }
                                                      }
                                                    });
                                                  },
                                        child: Container(
                                          height: 88,
                                          decoration: BoxDecoration(
                                            color: hasPhoto
                                                ? AppColors.primaryContainer
                                                : Colors.white,
                                            borderRadius:
                                                BorderRadius.circular(14),
                                            border: Border.all(
                                              color: photo?.isPrimary == true
                                                  ? AppColors.primary
                                                  : isCompulsory && !hasPhoto
                                                      ? AppColors.primary
                                                          .withValues(
                                                              alpha: 0.5)
                                                      : AppColors.border,
                                              width: photo?.isPrimary == true
                                                  ? 1.8
                                                  : 1,
                                            ),
                                          ),
                                          child: hasPhoto
                                              ? Stack(
                                                  fit: StackFit.expand,
                                                  children: [
                                                    if (fileData != null)
                                                      ClipRRect(
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(13),
                                                        child: Image.memory(
                                                          fileData.bytes,
                                                          fit: BoxFit.cover,
                                                        ),
                                                      ),
                                                    if (photo.isPrimary)
                                                      Positioned(
                                                        left: 4,
                                                        bottom: 4,
                                                        child: Container(
                                                          padding:
                                                              const EdgeInsets
                                                                  .symmetric(
                                                                  horizontal: 6,
                                                                  vertical: 2),
                                                          decoration:
                                                              BoxDecoration(
                                                            color: AppColors
                                                                .primary,
                                                            borderRadius:
                                                                BorderRadius
                                                                    .circular(
                                                                        6),
                                                          ),
                                                          child: Text(
                                                            tr('Primary'),
                                                            style:
                                                                const TextStyle(
                                                              color:
                                                                  Colors.white,
                                                              fontSize: 9.5,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w700,
                                                            ),
                                                          ),
                                                        ),
                                                      ),
                                                    Positioned(
                                                      top: 4,
                                                      right: 4,
                                                      child: InkWell(
                                                        onTap: () {
                                                          setState(() {
                                                            _slotPhotos[i] =
                                                                null;
                                                            _slotFiles[i] =
                                                                null;
                                                            final hasPersonalPrimary =
                                                                _slotPhotos
                                                                    .skip(1)
                                                                    .any((p) =>
                                                                        p?.isPrimary ??
                                                                        false);
                                                            if (!hasPersonalPrimary) {
                                                              for (int j = 1;
                                                                  j < 4;
                                                                  j++) {
                                                                if (_slotPhotos[
                                                                        j] !=
                                                                    null) {
                                                                  _slotPhotos[
                                                                          j] =
                                                                      _slotPhotos[
                                                                              j]!
                                                                          .copyWith(
                                                                              isPrimary: true);
                                                                  break;
                                                                }
                                                              }
                                                            }
                                                          });
                                                        },
                                                        child: Container(
                                                          padding:
                                                              const EdgeInsets
                                                                  .all(2),
                                                          decoration:
                                                              const BoxDecoration(
                                                            color: Colors.white,
                                                            shape:
                                                                BoxShape.circle,
                                                          ),
                                                          child: const Icon(
                                                            Icons.close_rounded,
                                                            size: 14,
                                                            color: AppColors
                                                                .danger,
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                )
                                              : Center(
                                                  child: Icon(
                                                    isBiodata
                                                        ? Icons
                                                            .description_outlined
                                                        : Icons
                                                            .add_a_photo_outlined,
                                                    size: 26,
                                                    color: isCompulsory
                                                        ? AppColors.primary
                                                        : AppColors
                                                            .textSecondary,
                                                  ),
                                                ),
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text.rich(
                                        TextSpan(
                                          text: isBiodata
                                              ? tr('Biodata')
                                              : tr('Personal Image'),
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: isCompulsory
                                                ? FontWeight.w700
                                                : FontWeight.w600,
                                            color: isCompulsory
                                                ? AppColors.textPrimary
                                                : AppColors.textSecondary,
                                          ),
                                          children: [
                                            if (isCompulsory)
                                              const TextSpan(
                                                text: ' *',
                                                style: TextStyle(
                                                  color: AppColors.danger,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                          ],
                                        ),
                                        textAlign: TextAlign.center,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _slotPhotos[0] == null
                                ? tr('Upload Biodata image (Compulsory)')
                                : _slotPhotos[1] == null
                                    ? tr('Upload 1st Personal Image (Compulsory)')
                                    : tr('1st Personal Image is set as profile photo'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _photos.isEmpty
                                ? tr('Biodata + Main Profile Photo + up to 2 Personal Photos.')
                                : '${4 - _photos.length} ${tr('slot(s) remaining')}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            height: 48,
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                shape: const StadiumBorder(),
                                elevation: 0,
                              ),
                              onPressed: _photos.length >= 4
                                  ? null
                                  : () async {
                                      final nextSlot = _slotPhotos
                                          .indexWhere((p) => p == null);
                                      if (nextSlot != -1) {
                                        await _pickPhotoForSlot(nextSlot);
                                      }
                                    },
                              icon: const Icon(Icons.add_a_photo_outlined,
                                  size: 18),
                              label: Text(
                                _slotPhotos[0] == null
                                    ? tr('Upload Biodata Image')
                                    : _slotPhotos[1] == null
                                        ? tr('Upload Profile Photo')
                                        : tr('Pick Photo'),
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            SkyPillActionsRow(
              onBack: () {
                setState(() => _step = 2);
                _scrollToTop();
              },
              onNext: () {
                if (_slotPhotos[0] == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        tr('Please upload the Biodata image (compulsory) before continuing.'),
                      ),
                    ),
                  );
                  return;
                }
                if (_slotPhotos[1] == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        tr('Please upload the 1st personal photo (compulsory profile image) before continuing.'),
                      ),
                    ),
                  );
                  return;
                }
                setState(() => _step = 4);
                _scrollToTop();
              },
              nextLabel: 'Save & continue',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentStep() {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: const BorderSide(color: AppColors.border),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Payment & Subscription\nEntry',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            height: 1.25,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Offline Collection',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    ...[
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _aboveLabel('Amount (₹) ', requiredMark: true),
                                const SizedBox(height: 6),
                                TextField(
                                  controller: _amount,
                                  keyboardType: TextInputType.number,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _aboveLabel('Payment Mode'),
                                const SizedBox(height: 6),
                                DropdownButtonFormField<PaymentMode>(
                                  initialValue: _paymentMode,
                                  isExpanded: true,
                                  items: PaymentMode.values
                                      .map((m) => DropdownMenuItem(
                                            value: m,
                                            child: Text(paymentModeLabel(m)),
                                          ))
                                      .toList(),
                                  onChanged: (v) {
                                    if (v != null) {
                                      setState(() => _paymentMode = v);
                                    }
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _aboveLabel('Starting Date'),
                                const SizedBox(height: 6),
                                InkWell(
                                  onTap: () async {
                                    final picked = await showDatePicker(
                                      context: context,
                                      initialDate: _startDate,
                                      firstDate: DateTime(2020),
                                      lastDate: DateTime(2035),
                                    );
                                    if (picked != null) {
                                      setState(() => _startDate = picked);
                                    }
                                  },
                                  child: InputDecorator(
                                    decoration: const InputDecoration(
                                      contentPadding: EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 12),
                                      suffixIcon: Icon(
                                        Icons.calendar_today_outlined,
                                        size: 16,
                                      ),
                                    ),
                                    child: Text(
                                      formatDate(_startDate),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _aboveLabel('Ending Date'),
                                const SizedBox(height: 6),
                                InkWell(
                                  onTap: () async {
                                    final picked = await showDatePicker(
                                      context: context,
                                      initialDate: _endDate.isBefore(_startDate)
                                          ? _startDate
                                          : _endDate,
                                      firstDate: _startDate,
                                      lastDate: DateTime(2035),
                                    );
                                    if (picked != null) {
                                      setState(() => _endDate = picked);
                                    }
                                  },
                                  child: InputDecorator(
                                    decoration: const InputDecoration(
                                      contentPadding: EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 12),
                                      suffixIcon: Icon(
                                        Icons.calendar_today_outlined,
                                        size: 16,
                                      ),
                                    ),
                                    child: Text(
                                      formatDate(_endDate),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      _aboveLabel('Payment Status'),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<PaymentStatus>(
                        initialValue: _paymentStatus,
                        isExpanded: true,
                        items: [
                          DropdownMenuItem(
                              value: PaymentStatus.paid,
                              child: Text(tr('Paid'))),
                          DropdownMenuItem(
                              value: PaymentStatus.partial,
                              child: Text(tr('Partial'))),
                          DropdownMenuItem(
                              value: PaymentStatus.unpaid,
                              child: Text(tr('Unpaid'))),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _paymentStatus = v);
                        },
                      ),
                      if (_paymentStatus == PaymentStatus.partial) ...[
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _aboveLabel('Partial Paid (₹) ',
                                      requiredMark: true),
                                  const SizedBox(height: 6),
                                  TextField(
                                    controller: _partialAmount,
                                    keyboardType: TextInputType.number,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _aboveLabel('Pending (₹) ',
                                      requiredMark: true),
                                  const SizedBox(height: 6),
                                  TextField(
                                    controller: _pendingAmount,
                                    keyboardType: TextInputType.number,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 14),
                      _aboveLabel('Transaction Reference ',
                          optionalLabel: '(Optional)'),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _txRef,
                        decoration: const InputDecoration(
                          hintText: 'Enter reference number',
                        ),
                      ),
                      const SizedBox(height: 14),
                      _aboveLabel('Admin Payment Remarks ',
                          optionalLabel: '(Optional)'),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _paymentRemarks,
                        decoration: const InputDecoration(
                          hintText: 'Add a note for this payment',
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.calendar_today_outlined,
                                size: 20, color: AppColors.primary),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'SUBSCRIPTION PERIOD',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.6,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${formatDate(_startDate)} → ${formatDate(_endDate)}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            SkyPillActionsRow(
              onBack: _submitting
                  ? null
                  : () {
                      setState(() => _step = 3);
                      _scrollToTop();
                    },
              onNext: _submitting ? null : _completeAccountCreation,
              nextLabel: _submitting ? 'Creating...' : 'Create Account',
              nextIcon: Icons.check_circle_outline_rounded,
            ),
          ],
        ),
      ),
    );
  }

  Widget _aboveLabel(
    String text, {
    bool requiredMark = false,
    String? optionalLabel,
  }) {
    return Text.rich(
      TextSpan(
        text: tr(text),
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.textSecondary,
        ),
        children: [
          if (requiredMark)
            const TextSpan(
              text: '*',
              style: TextStyle(color: AppColors.primary),
            ),
          if (optionalLabel != null)
            TextSpan(
              text: tr(optionalLabel),
              style: TextStyle(
                fontWeight: FontWeight.w400,
                color: AppColors.textSecondary.withValues(alpha: 0.8),
              ),
            ),
        ],
      ),
    );
  }

  String _phoneKey(String raw) {
    var digits = raw.replaceAll(RegExp(r'\D'), '').replaceFirst(RegExp(r'^0+'), '');
    if (digits.length > 10 && digits.startsWith('91')) {
      digits = digits.substring(digits.length - 10);
    }
    return digits;
  }

  String _normalizePhone(String raw, {bool includePlus = true}) {
    final digitsOnly = raw.replaceAll(RegExp(r'\D'), '');
    final trimmed = digitsOnly.replaceFirst(RegExp(r'^0+'), '');
    if (trimmed.isEmpty) return '';
    final withCountry = trimmed.length == 10 ? '91$trimmed' : trimmed;
    return includePlus ? '+$withCountry' : withCountry;
  }

  Widget _buildSuccessStep() {
    final p = _createdProfile!;
    final pay = _createdPayment;
    final displayUsername =
        p.contactNumber.isNotEmpty ? p.contactNumber : p.username;
    final appDownloadLink = DemoStore.instance.settings.appDownloadLink.trim().isEmpty
        ? 'https://padmashalimatrimony.in/app'
        : DemoStore.instance.settings.appDownloadLink.trim();
    final credentialsMessage =
        'Namaste ${p.fullName},\n'
        'Welcome to Padmashali Matrimony! Your account has been created successfully.\n\n'
        'Profile ID: ${p.id}\n'
        'Username: $displayUsername\n'
        'Password: $_tempPassword\n\n'
        'You can download the application\n'
        'Here is the application link $appDownloadLink\n\n'
        'Warm regards,\n'
        'Padmashali Matrimony';

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: AppColors.border),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: CircleAvatar(
                    radius: 34,
                    backgroundColor: AppColors.successBg.withValues(alpha: 0.65),
                    child: const CircleAvatar(
                      radius: 24,
                      backgroundColor: AppColors.successBg,
                      child: Icon(Icons.check_rounded,
                          size: 28, color: AppColors.success),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Account Created\nSuccessfully!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Temporary password is shown once below.\nShare credentials with the member.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: AppColors.textSecondary,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      _copyBoxRow(
                        label: 'USERNAME',
                        value: displayUsername,
                        onCopy: () {
                          Clipboard.setData(
                              ClipboardData(text: displayUsername));
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(tr('Username copied.'))),
                          );
                        },
                      ),
                      const Divider(height: 20, color: AppColors.border),
                      _copyBoxRow(
                        label: 'TEMPORARY PASSWORD',
                        value: _tempPassword,
                        isBold: true,
                        onCopy: () {
                          Clipboard.setData(ClipboardData(text: _tempPassword));
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                                content: Text(tr('Temporary password copied.'))),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                _detailRow('Full Name', p.fullName),
                const Divider(height: 20, color: AppColors.border),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Account Type',
                      style: TextStyle(
                          color: AppColors.textSecondary, fontSize: 13.5),
                    ),
                    StatusBadge(
                      label: p.gender == ProfileGender.bride ? 'Bride' : 'Groom',
                      color: AppColors.success,
                      backgroundColor: AppColors.successBg,
                    ),
                  ],
                ),
                const Divider(height: 20, color: AppColors.border),
                _detailRow(
                    'Subscription Expiry', formatDate(p.subscriptionExpiry)),
                if (pay != null) ...[
                  const Divider(height: 20, color: AppColors.border),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Digital Receipt',
                        style: TextStyle(
                            color: AppColors.textSecondary, fontSize: 13.5),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            pay.receiptNumber,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            '₹${pay.amount.toStringAsFixed(0)}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
                const Divider(height: 20, color: AppColors.border),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'App Download Link',
                      style: TextStyle(
                          color: AppColors.textSecondary, fontSize: 13.5),
                    ),
                    const SizedBox(height: 4),
                    InkWell(
                      onTap: () {
                        Clipboard.setData(ClipboardData(text: appDownloadLink));
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                              content: Text(tr('App download link copied.'))),
                        );
                      },
                      child: Text(
                        appDownloadLink,
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                SizedBox(
                  height: 50,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: const StadiumBorder(),
                      elevation: 0,
                    ),
                    onPressed: () async {
                      final rawWhatsapp = p.whatsappNumber.trim().isNotEmpty
                          ? p.whatsappNumber
                          : p.contactNumber;
                      final waPhone =
                          _normalizePhone(rawWhatsapp, includePlus: false);
                      if (waPhone.isEmpty) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('No WhatsApp number available.'),
                            ),
                          );
                        }
                        return;
                      }
                      final waUri = Uri.https(
                        'wa.me',
                        '/$waPhone',
                        {'text': credentialsMessage},
                      );
                      final launched = await launchUrl(
                        waUri,
                        mode: LaunchMode.externalApplication,
                      );
                      if (!launched && context.mounted) {
                        await Clipboard.setData(
                            ClipboardData(text: credentialsMessage));
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'WhatsApp unavailable on this device. Message copied for +$waPhone.',
                              ),
                            ),
                          );
                        }
                      }
                    },
                    icon: const Icon(Icons.chat_rounded, size: 18),
                    label: const Text(
                      'Send to WhatsApp',
                      style: TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 50,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.border),
                      shape: const StadiumBorder(),
                    ),
                    onPressed: () async {
                      final phone =
                          _normalizePhone(p.contactNumber, includePlus: true);
                      if (phone.isEmpty) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('No mobile number available.'),
                            ),
                          );
                        }
                        return;
                      }
                      final smsUri = Uri(
                        scheme: 'sms',
                        path: phone,
                        queryParameters: {'body': credentialsMessage},
                      );
                      final launched = await launchUrl(
                        smsUri,
                        mode: LaunchMode.externalApplication,
                      );
                      if (!launched && context.mounted) {
                        await Clipboard.setData(
                            ClipboardData(text: credentialsMessage));
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'SMS app unavailable on this device. Message copied for $phone.',
                              ),
                            ),
                          );
                        }
                      }
                    },
                    icon: const Icon(Icons.sms_outlined, size: 18),
                    label: const Text(
                      'Send to SMS',
                      style: TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 46,
                  child: TextButton(
                    style: TextButton.styleFrom(shape: const StadiumBorder()),
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text(
                      'Done',
                      style: TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _copyBoxRow({
    required String label,
    required String value,
    required VoidCallback onCopy,
    bool isBold = false,
  }) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.7,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 3),
              SelectableText(
                value,
                style: TextStyle(
                  fontSize: isBold ? 17 : 14.5,
                  fontWeight: isBold ? FontWeight.w700 : FontWeight.w600,
                  fontFamily: 'monospace',
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.border),
          ),
          child: IconButton(
            tooltip: 'Copy',
            onPressed: onCopy,
            icon: const Icon(Icons.copy_rounded,
                size: 18, color: AppColors.primary),
          ),
        ),
      ],
    );
  }

  Widget _detailRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style:
              const TextStyle(color: AppColors.textSecondary, fontSize: 13.5),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

class _ChoiceTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _ChoiceTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.08) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? color : AppColors.border,
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(icon, size: 32, color: color),
            const SizedBox(height: 8),
            Text(
              tr(title),
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
            const SizedBox(height: 2),
            Text(
              tr(subtitle),
              textAlign: TextAlign.center,
              style:
                  const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
