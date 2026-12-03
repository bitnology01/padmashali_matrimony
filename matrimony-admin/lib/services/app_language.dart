import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

String tr(String english) => AppLanguage.instance.tr(english);

class AppLanguage extends ChangeNotifier {
  AppLanguage._();

  static final AppLanguage instance = AppLanguage._();
  static const String _prefKey = 'admin_app_language';

  String _code = 'en';

  String get code => _code;
  bool get isMarathi => _code == 'mr';
  String get displayName => isMarathi ? 'मराठी' : 'English';

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_prefKey);
    if (saved == 'mr' || saved == 'en') {
      _code = saved!;
    }
  }

  Future<void> setLanguage(String code) async {
    if (code != 'en' && code != 'mr') return;
    if (_code == code) return;
    _code = code;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKey, code);
  }

  String tr(String text) {
    if (!isMarathi) return text;
    return _mr[text] ?? text;
  }

  static const Map<String, String> _mr = {
    // App & Navigation
    'Padmashali Matrimony': 'पद्मशाली मॅट्रिमोनी',
    'Padmashali Admin': 'पद्मशाली अॅडमिन',
    'Dashboard': 'डॅशबोर्ड',
    'Connections': 'संबंध',
    'Subscriptions': 'सदस्यता',
    'Profiles': 'प्रोफाइल्स',
    'Requests': 'विनंत्या',
    'Payments': 'पेमेंट्स',
    'Reports': 'अहवाल',
    'About Us': 'आमच्याबद्दल',
    'Settings': 'सेटिंग्ज',
    'Notifications': 'सूचना',
    'Mark all read': 'सर्व वाचलेले करा',
    'No notifications yet.': 'अजून कोणत्याही सूचना नाहीत.',
    'Logout': 'लॉगआउट',
    'Sign Out': 'साइन आउट',
    'Confirm Logout': 'लॉगआउटची पुष्टी करा',
    'Confirm Sign Out': 'साइन आउटची पुष्टी करा',
    'Are you sure you want to logout from the Admin portal?':
        'तुम्हाला खरोखर अॅडमिन पोर्टलवरून लॉगआउट करायचे आहे का?',
    'Are you sure you want to sign out from the Admin portal?':
        'तुम्हाला खरोखर अॅडमिन पोर्टलवरून साइन आउट करायचे आहे का?',
    'Cancel': 'रद्द करा',
    'Save': 'जतन करा',
    'Save Changes': 'बदल जतन करा',
    'Close': 'बंद करा',
    'Delete': 'हटवा',
    'Edit': 'संपादन',
    'Add': 'जोडा',
    'Search': 'शोधा',
    'Refresh': 'रिफ्रेश करा',

    // Login
    'Username': 'युजरनेम',
    'Password': 'पासवर्ड',
    'Sign In': 'साइन इन करा',
    'Please enter a valid username and password.':
        'कृपया वैध युजरनेम आणि पासवर्ड टाका.',

    // Settings & Language
    'App Language': 'अॅपची भाषा',
    'Change Language?': 'भाषा बदलायची का?',
    'Are you sure you want to change the app language to':
        'तुम्हाला खरोखर अॅपची भाषा यावर बदलायची आहे का:',
    'Confirm': 'पुष्टी करा',
    'Choose between English and Marathi for the Admin portal':
        'अॅडमिन पोर्टलसाठी इंग्रजी किंवा मराठी भाषा निवडा',
    'App Configuration': 'अॅप सेटिंग्ज',
    'Expiry Reminder': 'मुदत संपण्याची सूचना',
    'Days before expiry to highlight accounts':
        'खाती हायलाइट करण्यासाठी मुदतीपूर्वीचे दिवस',
    'Max Photos Per Profile': 'प्रति प्रोफाइल कमाल फोटो',
    'Limit across Admin and member uploads':
        'अॅडमिन आणि सदस्य अपलोडसाठी मर्यादा',
    'Default Subscription': 'डिफॉल्ट सदस्यता',
    'Validity duration for new paid entries':
        'नवीन पेड नोंदींसाठी वैधता कालावधी',
    'Groom must have active plan to respond':
        'प्रतिसाद देण्यासाठी वराकडे सक्रिय प्लॅन असणे आवश्यक आहे',
    'Digital Signature': 'डिजिटल स्वाक्षरी',
    'Active Signature (shown on receipts)': 'सक्रिय स्वाक्षरी (पावतीवर दिसेल)',
    'Missing': 'उपलब्ध नाही',
    'Added': 'जोडलेली',
    'Change Signature': 'स्वाक्षरी बदला',
    'Security & Session': 'सुरक्षा आणि सत्र',
    'Admin Password': 'अॅडमिन पासवर्ड',
    'Change your Admin Portal password': 'तुमचा अॅडमिन पोर्टल पासवर्ड बदला',
    'Change': 'बदला',
    'Organization contact details & developer info.':
        'संस्थेचा संपर्क तपशील आणि डेव्हलपर माहिती.',
    'Manage app preferences, organization details, signature, and security.':
        'अॅप प्राधान्ये, संस्थेचा तपशील, स्वाक्षरी आणि सुरक्षा व्यवस्थापित करा.',
    'Registrations, revenue, matches & Excel exports.':
        'नोंदणी, उत्पन्न, जुळण्या आणि एक्सेल निर्यात.',
    'Registrations Summary': 'नोंदणी सारांश',
    'Payments & Revenue': 'पेमेंट्स आणि उत्पन्न',
    'Matchmaking Activity': 'जुळणी उपक्रम',
    'Brides Registered': 'नोंदणीकृत वधू',
    'Grooms Registered': 'नोंदणीकृत वर',
    'Paid Receipts': 'पूर्ण भरलेल्या पावत्या',
    'Total Transactions': 'एकूण व्यवहार',
    'All Dates': 'सर्व तारखा',
    'Paid payments shown': 'पूर्ण भरलेले पेमेंट्स',
    'Unpaid payments shown': 'न भरलेले पेमेंट्स',
    'Partial payments shown': 'अंशतः भरलेले पेमेंट्स',
    'Matching payments shown': 'जुळणारे पेमेंट्स',
    'receipts': 'पावत्या',
    'Search name or receipt no.': 'नाव किंवा पावती क्र. शोधा',
    'Add payment': 'पेमेंट जोडा',
    'Today': 'आज',
    'Yesterday': 'काल',
    'Valid till': 'वैधता',
    'No payments in this category.': 'या श्रेणीत कोणतेही पेमेंट नाहीत.',
    'Payment Details': 'पेमेंट तपशील',
    'Digital Bill': 'डिजिटल बिल',
    'Edit Bill': 'बिल संपादन',
    'Mark Paid': 'पूर्ण भरले करा',
    'Mark Unpaid': 'न भरलेले करा',
    'Confirm Payment Change': 'पेमेंट बदल पुष्टी',
    'Cash': 'रोख (Cash)',
    'UPI': 'UPI',
    'Bank Transfer': 'बँक ट्रान्सफर',
    'Cheque': 'धनादेश (Cheque)',
    'English': 'English',
    'Marathi (मराठी)': 'मराठी (Marathi)',
    'Matchmaking & Subscriptions': 'जुळणी आणि सदस्यता',
    'Account & Security': 'खाते आणि सुरक्षा',
    'Recent Activity': 'अलीकडील क्रियाकलाप',
    'Require Groom Subscription': 'वर सदस्यता आवश्यक',
    'Only grooms with an active paid subscription can respond to requests':
        'फक्त सक्रिय पेड सदस्यता असलेले वरच विनंत्यांना प्रतिसाद देऊ शकतात',
    'Subscription Expiry Alert (Days)': 'सदस्यता समाप्ती सूचना (दिवस)',
    'Default Subscription Period (Days)': 'डिफॉल्ट सदस्यता कालावधी (दिवस)',
    'Change Admin Password': 'अॅडमिन पासवर्ड बदला',
    'No activity logs yet.': 'अजून कोणत्याही नोंदी नाहीत.',

    // About Us
    'Padmashali Matrimony Details': 'पद्मशाली मॅट्रिमोनी तपशील',
    'Edit Padmashali Matrimony Details': 'पद्मशाली मॅट्रिमोनी तपशील संपादित करा',
    'Digital Signature (for Receipts)': 'डिजिटल स्वाक्षरी (पावतीसाठी)',
    'Upload Signature': 'स्वाक्षरी अपलोड करा',
    'Replace Signature': 'स्वाक्षरी बदला',
    'No signature uploaded yet': 'अजून कोणतीही स्वाक्षरी अपलोड केलेली नाही',
    'Made with': 'निर्मिती',
    'Name': 'नाव',
    'Phone': 'फोन',
    'Address': 'पत्ता',

    // Dashboard
    'Add Bride': 'वधू जोडा',
    'Add Groom': 'वर जोडा',
    'Total Users': 'एकूण सदस्य',
    'Total Brides': 'एकूण वधू',
    'Total Grooms': 'एकूण वर',
    'Active Subscriptions': 'सक्रिय सदस्यता',
    'Expiring Soon': 'लवकरच संपत आहे',
    'Pending Requests': 'प्रलंबित विनंत्या',
    'Accepted Matches': 'स्वीकृत जुळण्या',
    'Total Revenue': 'एकूण उत्पन्न',
    'Create Profile': 'प्रोफाइल तयार करा',
    'Record Payment': 'पेमेंट नोंदवा',
    'Add Payment': 'पेमेंट जोडा',

    // Profiles & Detail
    'Search profiles...': 'प्रोफाइल्स शोधा...',
    'All': 'सर्व',
    'Brides': 'वधू',
    'Grooms': 'वर',
    'Bride': 'वधू',
    'Groom': 'वर',
    'Active': 'सक्रिय',
    'Suspended': 'निलंबित',
    'Inactive': 'निष्क्रिय',
    'Role': 'भूमिका',
    'Age': 'वय',
    'Status': 'स्थिती',
    'Work': 'व्यवसाय',
    'Location': 'ठिकाण',
    'Photos': 'फोटो',
    'Add Photo': 'फोटो जोडा',
    '1. BASIC': '१. मूलभूत माहिती',
    '2. COMMUNITY': '२. समुदाय माहिती',
    '3. HOROSCOPE': '३. कुंडली आणि ज्योतिष',
    '4. EDUCATION & CAREER': '४. शिक्षण आणि करिअर',
    '5. FAMILY': '५. कुटुंबाची माहिती',
    '6. LIFESTYLE & LOCATION': '६. जीवनशैली आणि पत्ता',
    '7. CONTACT & ADDRESS': '७. संपर्क आणि पत्ता',
    'Gender': 'लिंग',
    'Date of Birth': 'जन्मतारीख',
    'Height': 'उंची',
    'Weight': 'वजन',
    'Marital Status': 'वैवाहिक स्थिती',
    'Mother Tongue': 'मातृभाषा',
    'Known Languages': 'अवगत भाषा',
    'Religion': 'धर्म',
    'Caste': 'जात',
    'Gotra': 'गोत्र',
    'Time of Birth': 'जन्म वेळ',
    'Place of Birth': 'जन्म ठिकाण',
    'Rashi': 'राशी',
    'Nakshatra': 'नक्षत्र',
    'Pada': 'चरण',
    'Manglik': 'मांगलिक',
    'Graha Details': 'ग्रह माहिती',
    'Qualification': 'शिक्षण',
    'Occupation': 'व्यवसाय',
    'Company': 'कंपनी / व्यवसाय',
    'Annual Income': 'वार्षिक उत्पन्न',
    'Father': 'वडील',
    "Father's Age": 'वडिलांचे वय',
    'Mother': 'आई',
    "Mother's Age": 'आईचे वय',
    'Brothers': 'भाऊ',
    'Brother Details': 'भावाची माहिती',
    'Sisters': 'बहिणी',
    'Sister Details': 'बहिणीची माहिती',
    'Native Place': 'मूळ गाव',
    'Diet': 'आहार',
    'Smoking': 'धूम्रपान',
    'Drinking': 'मद्यपान',
    'Hobbies': 'छंद',
    'City': 'शहर',
    'State': 'राज्य',
    'Country': 'देश',
    'Willing to Relocate': 'स्थलांतर करण्यास तयार',
    'Mobile Number': 'मोबाईल नंबर',
    'WhatsApp Number': 'व्हॉट्सअॅप नंबर',
    'Email': 'ईमेल',
    'Private Admin Remarks': 'अॅडमिन खाजगी टीप',
    'Account Actions': 'खाते क्रिया',
    'Edit Account': 'खाते संपादन',
    'Reset Password': 'पासवर्ड रीसेट',
    'Logout Account': 'खाते लॉगआउट',
    'Delete Account': 'खाते हटवा',
    'Force Logout Account?': 'खाते जबरदस्ती लॉगआउट करायचे का?',
    'Delete Profile?': 'प्रोफाइल हटवायची का?',
    'Logged In': 'लॉगिन आहे',
    'Logged Out': 'लॉगआउट आहे',
    'Payment History': 'पेमेंट इतिहास',
    'No payments recorded.': 'कोणतीही पेमेंट नोंद नाही.',

    // Requests, Payments & Reports
    'Pending': 'प्रलंबित',
    'Accepted': 'स्वीकृत',
    'Rejected': 'नाकारलेले',
    'Paid': 'पूर्ण भरलेले',
    'Partial': 'अंशतः भरलेले',
    'Unpaid': 'न भरलेले',
    'Refunded': 'परत केलेले',
    'Export Excel Reports': 'एक्सेल अहवाल निर्यात करा',
    'Profiles Report': 'प्रोफाइल्स अहवाल',
    'Payments Report': 'पेमेंट्स अहवाल',
    'Match Requests Report': 'लग्न विनंत्या अहवाल',
    'Subscriptions Report': 'सदस्यता अहवाल',
    'Download Excel': 'एक्सेल डाउनलोड करा',
  };
}
