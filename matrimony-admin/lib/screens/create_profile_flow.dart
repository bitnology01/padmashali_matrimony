import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/demo_data.dart';
import '../models/admin_models.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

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
  ProfileGender _gender = ProfileGender.bride;
  bool _useOcr = false;

  // OCR state
  bool _ocrScanning = false;
  bool _ocrFailed = false;
  String _ocrLanguage = 'English';
  String _ocrExtractedPreview = '';

  // Form controllers
  final _fullName = TextEditingController();
  DateTime _dob = DateTime(1999, 6, 15);
  final _height = TextEditingController(text: '5 ft 5 in');
  String _maritalStatus = 'Never Married';
  final _community = TextEditingController(text: 'Padmashali');
  final _motherTongue = TextEditingController(text: 'Telugu / Marathi');
  final _nativePlace = TextEditingController();
  final _currentLocation = TextEditingController();
  final _contactNumber = TextEditingController();

  final _qualification = TextEditingController();
  final _institution = TextEditingController();
  final _occupation = TextEditingController();
  final _employer = TextEditingController();
  final _workLocation = TextEditingController();
  final _annualIncome = TextEditingController();

  final _father = TextEditingController();
  final _mother = TextEditingController();
  final _brothers = TextEditingController(text: '1 (Unmarried)');
  final _sisters = TextEditingController(text: 'None');
  final _familyTypeLocation = TextEditingController();
  final _familyNotes = TextEditingController();

  final _prefAge = TextEditingController(text: '24 - 29 yrs');
  final _prefHeight = TextEditingController(text: '5 ft 4 in - 5 ft 11 in');
  final _prefEdu = TextEditingController();
  final _prefOcc = TextEditingController();
  final _prefLoc = TextEditingController();
  final _prefOther = TextEditingController();

  final _aboutMe = TextEditingController();
  final _hobbies = TextEditingController();
  final _otherDetails = TextEditingController();
  final _adminRemarks = TextEditingController();

  // Photos (max 3)
  final List<ProfilePhoto> _photos = [];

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
    for (final c in [
      _fullName,
      _height,
      _community,
      _motherTongue,
      _nativePlace,
      _currentLocation,
      _contactNumber,
      _qualification,
      _institution,
      _occupation,
      _employer,
      _workLocation,
      _annualIncome,
      _father,
      _mother,
      _brothers,
      _sisters,
      _familyTypeLocation,
      _familyNotes,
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

  int get _calculatedAge {
    final now = DateTime.now();
    int age = now.year - _dob.year;
    if (now.month < _dob.month ||
        (now.month == _dob.month && now.day < _dob.day)) {
      age--;
    }
    return age;
  }

  Future<void> _simulateOcrScan({required bool fail}) async {
    setState(() {
      _ocrScanning = true;
      _ocrFailed = false;
    });
    await Future.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    if (fail) {
      setState(() {
        _ocrScanning = false;
        _ocrFailed = true;
        _ocrExtractedPreview = '';
      });
      return;
    }

    final isBride = _gender == ProfileGender.bride;
    _fullName.text =
        isBride ? 'MeeraPrakash Yellam' : 'Sanket Vijaykumar Gundeti';
    _dob = isBride ? DateTime(2000, 3, 18) : DateTime(1996, 10, 8);
    _height.text = isBride ? '5 ft 4 in' : '5 ft 10 in';
    _nativePlace.text = 'Solapur, Maharashtra';
    _currentLocation.text = isBride ? 'Pune, Maharashtra' : 'Mumbai, Maharashtra';
    _contactNumber.text = '+91 98230 65432';
    _qualification.text = isBride ? 'B.Tech IT' : 'M.E. Mechanical';
    _institution.text = isBride ? 'VIT Pune' : 'VJTI Mumbai';
    _occupation.text = isBride ? 'UI/UX Designer' : 'Design Lead';
    _employer.text = isBride ? 'Persistent Systems' : 'Tata Technologies';
    _workLocation.text = isBride ? 'Pune' : 'Mumbai';
    _annualIncome.text = isBride ? '₹11 LPA' : '₹21 LPA';
    _father.text = isBride
        ? 'Prakash Yellam (Textile Trader)'
        : 'Vijaykumar Gundeti (Accountant)';
    _mother.text = 'Vaishali (Homemaker)';
    _familyTypeLocation.text = 'Nuclear • Solapur';

    setState(() {
      _ocrScanning = false;
      _ocrFailed = false;
      _ocrExtractedPreview =
          'Name: ${_fullName.text}\nDOB: ${formatDate(_dob)} | Height: ${_height.text}\n'
          'Education: ${_qualification.text} (${_institution.text})\n'
          'Occupation: ${_occupation.text} at ${_employer.text}\n'
          'Income: ${_annualIncome.text}\nContact: ${_contactNumber.text}';
    });
  }

  void _completeAccountCreation() {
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
      maritalStatus: _maritalStatus,
      communityDetails: _community.text.trim(),
      motherTongue: _motherTongue.text.trim(),
      nativePlace: _nativePlace.text.trim(),
      currentLocation: _currentLocation.text.trim(),
      contactNumber: _contactNumber.text.trim().isEmpty
          ? '+91 98000 00000'
          : _contactNumber.text.trim(),
      qualification: _qualification.text.trim(),
      institution: _institution.text.trim(),
      occupation: _occupation.text.trim(),
      employerOrBusiness: _employer.text.trim(),
      workLocation: _workLocation.text.trim(),
      annualIncome: _annualIncome.text.trim(),
      fatherNameAndOccupation: _father.text.trim(),
      motherNameAndOccupation: _mother.text.trim(),
      brothers: _brothers.text.trim(),
      sisters: _sisters.text.trim(),
      familyTypeAndLocation: _familyTypeLocation.text.trim(),
      familyNotes: _familyNotes.text.trim(),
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
          : (double.tryParse(_amount.text.trim()) ?? 2500);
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

    final result = store.createAccount(profile: profile, payment: payment);
    setState(() {
      _createdProfile = result.profile;
      _createdPayment = result.payment;
      _tempPassword = result.tempPassword;
      _step = 5;
    });
  }

  @override
  Widget build(BuildContext context) {
    final titles = [
      'Profile Type & Method',
      'OCR Biodata Scanner',
      _useOcr ? 'OCR Review & Confirm' : 'Manual Profile Entry',
      'Profile Photo Upload (Max 3)',
      'Payment & Subscription',
      'Account Created',
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_step]),
        leading: _step == 5
            ? IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: () => Navigator.of(context).pop(),
              )
            : null,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Column(
            children: [
              if (_step < 5)
                LinearProgressIndicator(
                  value: (_step + 1) / 5,
                  minHeight: 4,
                  backgroundColor: AppColors.border,
                  color: AppColors.primary,
                ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: _buildStepBody(),
                ),
              ),
            ],
          ),
        ),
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
                                ? 'Select Creation Method'
                                : '2. Select Creation Method',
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
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => setState(() => _step = _useOcr ? 1 : 2),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _useOcr ? 'Open OCR Scanner' : 'Continue to Form',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.arrow_forward_rounded, size: 18),
                ],
              ),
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
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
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
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Biodata OCR Scanner',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'On-Device + Field Mapping',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: _ocrLanguage,
                              isDense: true,
                              items: const [
                                DropdownMenuItem(
                                    value: 'English', child: Text('English')),
                                DropdownMenuItem(
                                    value: 'Marathi',
                                    child: Text('Marathi (Beta)')),
                              ],
                              onChanged: (v) {
                                if (v != null) setState(() => _ocrLanguage = v);
                              },
                            ),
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
                                ? 'Reading biodata details from the photo...'
                                : 'Capture a biodata photo or pick\nfrom gallery',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 14,
                              height: 1.4,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 20),
                          ElevatedButton.icon(
                            onPressed: _ocrScanning
                                ? null
                                : () => _simulateOcrScan(fail: false),
                            icon: const Icon(Icons.camera_alt_outlined,
                                size: 18),
                            label: const Text('Capture Photo (Demo)'),
                          ),
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              backgroundColor: Colors.white,
                            ),
                            onPressed: _ocrScanning
                                ? null
                                : () => _simulateOcrScan(fail: false),
                            icon: const Icon(Icons.photo_library_outlined,
                                size: 18),
                            label: const Text('Pick from Gallery'),
                          ),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: _ocrScanning
                                ? null
                                : () => _simulateOcrScan(fail: true),
                            child: const Text('Simulate Scan Error'),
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
                        child: const Row(
                          children: [
                            Icon(Icons.error_outline_rounded,
                                color: AppColors.danger),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'We couldn\'t read the biodata clearly. Please take a sharper photo in good light, or enter the details manually.',
                                style: TextStyle(color: AppColors.danger),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (_ocrExtractedPreview.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      const Text(
                        'Mapped Preview (Admin confirmation required before saving)',
                        style: TextStyle(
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
            Row(
              children: [
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                  ),
                  onPressed: () => setState(() => _step = 0),
                  child: const Text('Back'),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => setState(() => _step = 2),
                    icon: const Icon(Icons.check_box_outlined, size: 18),
                    label: const Text('Review & Correct Fields'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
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
        SectionCard(
          title: '1. Personal Details',
          child: Column(
            children: [
              _field(_fullName, 'Full Name *'),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _dob,
                          firstDate: DateTime(1975),
                          lastDate: DateTime(2008),
                        );
                        if (picked != null) setState(() => _dob = picked);
                      },
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Date of Birth (Auto-Age)',
                        ),
                        child: Text(
                          '${formatDate(_dob)}  ($_calculatedAge yrs)',
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: _field(_height, 'Height')),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _maritalStatus,
                      isExpanded: true,
                      decoration:
                          const InputDecoration(labelText: 'Marital Status'),
                      items: const [
                        DropdownMenuItem(
                            value: 'Never Married',
                            child: Text('Never Married')),
                        DropdownMenuItem(
                            value: 'Divorced', child: Text('Divorced')),
                        DropdownMenuItem(
                            value: 'Widowed', child: Text('Widowed')),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _maritalStatus = v);
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: _field(_motherTongue, 'Mother Tongue')),
                ],
              ),
              const SizedBox(height: 10),
              _field(_community, 'Community / Gotra Details'),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: _field(_nativePlace, 'Native Place')),
                  const SizedBox(width: 10),
                  Expanded(child: _field(_currentLocation, 'Current Location')),
                ],
              ),
              const SizedBox(height: 10),
              _field(_contactNumber, 'Contact Number *'),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SectionCard(
          title: '2. Education & Occupation',
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(child: _field(_qualification, 'Qualification')),
                  const SizedBox(width: 10),
                  Expanded(child: _field(_institution, 'Institution')),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: _field(_occupation, 'Occupation')),
                  const SizedBox(width: 10),
                  Expanded(child: _field(_employer, 'Employer / Business')),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: _field(_workLocation, 'Work Location')),
                  const SizedBox(width: 10),
                  Expanded(child: _field(_annualIncome, 'Annual Income')),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SectionCard(
          title: '3. Family Details',
          child: Column(
            children: [
              _field(_father, 'Father\'s Name & Occupation'),
              const SizedBox(height: 10),
              _field(_mother, 'Mother\'s Name & Occupation'),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: _field(_brothers, 'Brothers')),
                  const SizedBox(width: 10),
                  Expanded(child: _field(_sisters, 'Sisters')),
                ],
              ),
              const SizedBox(height: 10),
              _field(_familyTypeLocation, 'Family Type & Location'),
              const SizedBox(height: 10),
              _field(_familyNotes, 'Additional Family Notes (Optional)',
                  maxLines: 2),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SectionCard(
          title: '4. Partner Preferences (Optional)',
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(child: _field(_prefAge, 'Preferred Age Range')),
                  const SizedBox(width: 10),
                  Expanded(child: _field(_prefHeight, 'Preferred Height Range')),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: _field(_prefEdu, 'Preferred Education')),
                  const SizedBox(width: 10),
                  Expanded(child: _field(_prefOcc, 'Preferred Occupation')),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: _field(_prefLoc, 'Preferred Location')),
                  const SizedBox(width: 10),
                  Expanded(child: _field(_prefOther, 'Other Preferences')),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SectionCard(
          title: '5. Additional Details & Private Admin Remarks',
          child: Column(
            children: [
              _field(_aboutMe, 'About Me (Optional)', maxLines: 2),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: _field(_hobbies, 'Hobbies (Optional)')),
                  const SizedBox(width: 10),
                  Expanded(
                      child: _field(_otherDetails, 'Other Details (Optional)')),
                ],
              ),
              const SizedBox(height: 10),
              _field(
                _adminRemarks,
                'Private Admin Remarks (Never visible to users)',
                maxLines: 2,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            OutlinedButton(
              onPressed: () => setState(() => _step = _useOcr ? 1 : 0),
              child: const Text('Back'),
            ),
            ElevatedButton.icon(
              onPressed: () => setState(() => _step = 3),
              icon: const Icon(Icons.arrow_forward_rounded),
              label: const Text('Continue to Photos'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPhotoUploadStep() {
    final maxPhotos = DemoStore.instance.settings.maxPhotosPerProfile;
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
                        const Expanded(
                          child: Text(
                            'Profile Photos',
                            style: TextStyle(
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
                    const Text(
                      'Each profile can hold at most 3 photos total (Admin + User combined). Mark one photo as primary.',
                      style: TextStyle(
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
                            children: List.generate(maxPhotos, (i) {
                              final hasPhoto = i < _photos.length;
                              final photo = hasPhoto ? _photos[i] : null;
                              return Expanded(
                                child: Padding(
                                  padding: EdgeInsets.only(
                                      right: i < maxPhotos - 1 ? 10 : 0),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(14),
                                    onTap: !hasPhoto
                                        ? null
                                        : () {
                                            setState(() {
                                              for (int j = 0;
                                                  j < _photos.length;
                                                  j++) {
                                                _photos[j] = _photos[j]
                                                    .copyWith(isPrimary: j == i);
                                              }
                                            });
                                          },
                                    child: Container(
                                      height: 88,
                                      decoration: BoxDecoration(
                                        color: hasPhoto
                                            ? AppColors.primaryContainer
                                            : Colors.white,
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: photo?.isPrimary == true
                                              ? AppColors.primary
                                              : AppColors.border,
                                          width: photo?.isPrimary == true
                                              ? 1.8
                                              : 1,
                                        ),
                                      ),
                                      child: hasPhoto
                                          ? Stack(
                                              children: [
                                                Center(
                                                  child: Column(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      const Icon(
                                                        Icons.person_rounded,
                                                        size: 34,
                                                        color:
                                                            AppColors.primary,
                                                      ),
                                                      Text(
                                                        photo!.isPrimary
                                                            ? 'Primary'
                                                            : photo.label,
                                                        style: TextStyle(
                                                          fontSize: 10.5,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          color: photo.isPrimary
                                                              ? AppColors
                                                                  .primary
                                                              : AppColors
                                                                  .textSecondary,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                Positioned(
                                                  top: 4,
                                                  right: 4,
                                                  child: InkWell(
                                                    onTap: () {
                                                      setState(() {
                                                        _photos.removeAt(i);
                                                        if (_photos
                                                                .isNotEmpty &&
                                                            !_photos.any((p) =>
                                                                p.isPrimary)) {
                                                          _photos[0] =
                                                              _photos[0]
                                                                  .copyWith(
                                                                      isPrimary:
                                                                          true);
                                                        }
                                                      });
                                                    },
                                                    child: Container(
                                                      padding:
                                                          const EdgeInsets.all(
                                                              2),
                                                      decoration:
                                                          const BoxDecoration(
                                                        color: Colors.white,
                                                        shape: BoxShape.circle,
                                                      ),
                                                      child: const Icon(
                                                        Icons.close_rounded,
                                                        size: 14,
                                                        color: AppColors.danger,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            )
                                          : (i == 0
                                              ? const Icon(
                                                  Icons.photo_outlined,
                                                  size: 28,
                                                  color:
                                                      AppColors.textSecondary,
                                                )
                                              : const SizedBox.shrink()),
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _photos.isEmpty
                                ? 'No photos added yet'
                                : 'Tap a photo to set as primary',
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
                                ? 'You can add up to $maxPhotos photos.'
                                : '${maxPhotos - _photos.length} slot(s) remaining',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            onPressed: _photos.length >= maxPhotos
                                ? null
                                : () {
                                    setState(() {
                                      final idx = _photos.length + 1;
                                      _photos.add(
                                        ProfilePhoto(
                                          id: 'NEW-$idx',
                                          label: 'Photo $idx',
                                          isPrimary: _photos.isEmpty,
                                        ),
                                      );
                                    });
                                  },
                            icon: const Icon(Icons.add_a_photo_outlined,
                                size: 18),
                            label: const Text('Add Demo Photo'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                  ),
                  onPressed: () => setState(() => _step = 2),
                  child: const Text('Back'),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => setState(() => _step = 4),
                    icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                    label: const Text('Continue to Payment'),
                  ),
                ),
              ],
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
                        items: const [
                          DropdownMenuItem(
                              value: PaymentStatus.paid, child: Text('Paid')),
                          DropdownMenuItem(
                              value: PaymentStatus.partial,
                              child: Text('Partial')),
                          DropdownMenuItem(
                              value: PaymentStatus.unpaid,
                              child: Text('Unpaid')),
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
            Row(
              children: [
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                  ),
                  onPressed: () => setState(() => _step = 3),
                  child: const Text('Back'),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _completeAccountCreation,
                    icon: const Icon(Icons.check_circle_outline_rounded,
                        size: 18),
                    label: const Text('Create Account'),
                  ),
                ),
              ],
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
        text: text,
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
              text: optionalLabel,
              style: TextStyle(
                fontWeight: FontWeight.w400,
                color: AppColors.textSecondary.withValues(alpha: 0.8),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSuccessStep() {
    final p = _createdProfile!;
    final pay = _createdPayment;
    final credentialsText = 'Welcome to Padmashali Matrimony!\n'
        'Username: ${p.username}\n'
        'Temporary Password: $_tempPassword\n'
        'Subscription Expiry: ${formatDate(p.subscriptionExpiry)}\n'
        'App Link: https://padmashalimatrimony.in/app';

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
                        value: p.username,
                        onCopy: () {
                          Clipboard.setData(ClipboardData(text: p.username));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Username copied.')),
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
                            const SnackBar(
                                content: Text('Temporary password copied.')),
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
                        Clipboard.setData(const ClipboardData(
                            text: 'https://padmashalimatrimony.in/app'));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text('App download link copied.')),
                        );
                      },
                      child: const Text(
                        'https://padmashalimatrimony.in/app',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                ElevatedButton.icon(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: credentialsText));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                            'Login details copied. You can now paste and share them.'),
                      ),
                    );
                  },
                  icon: const Icon(Icons.share_rounded, size: 18),
                  label: const Text('Share Credentials'),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Ready to send SMS to ${p.contactNumber}.',
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.sms_outlined, size: 18),
                  label: const Text('Send SMS'),
                ),
                const SizedBox(height: 6),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Done'),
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

  Widget _field(
    TextEditingController controller,
    String label, {
    int maxLines = 1,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      decoration: InputDecoration(labelText: label),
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
              title,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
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
