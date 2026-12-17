import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

String tr(String english) => AppLanguage.instance.tr(english);

class AppLanguage extends ChangeNotifier {
  AppLanguage._();

  static final AppLanguage instance = AppLanguage._();
  static const String _prefKey = 'client_app_language';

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
    // Common & Navigation
    'Padmashali Matrimony': 'पद्मशाली मॅट्रिमोनी',
    'Dashboard': 'डॅशबोर्ड',
    'Your Profile': 'तुमची प्रोफाइल',
    'Payment': 'पेमेंट',
    'Info': 'माहिती',
    'Language': 'भाषा',
    'Change Language?': 'भाषा बदलायची का?',
    'Are you sure you want to change the app language to':
        'तुम्हाला खरोखर अॅपची भाषा यावर बदलायची आहे का:',
    'Select Language': 'भाषा निवडा',
    'Choose App Language': 'अॅपची भाषा निवडा',
    'English': 'English',
    'Marathi': 'मराठी',
    'Logout': 'लॉगआउट',
    'Cancel': 'रद्द करा',
    'Save': 'जतन करा',
    'Close': 'बंद करा',
    'Confirm': 'पुष्टी करा',
    'OK': 'ठीक आहे',
    'Retry': 'पुन्हा प्रयत्न करा',
    'Back': 'मागे',
    'Active': 'सक्रिय',
    'Expired': 'कालबाह्य',
    'Expiring Soon': 'लवकरच संपत आहे',
    'Pending': 'प्रलंबित',
    'Accepted': 'स्वीकृत',
    'Rejected': 'नाकारलेले',
    'Paid': 'पूर्ण भरलेले',
    'Partial': 'अंशतः भरलेले',
    'Unpaid': 'न भरलेले',
    'Refunded': 'परत केलेले',
    'Bride': 'वधू',
    'Groom': 'वर',

    // Login & Change Password
    'Username': 'युजरनेम',
    'Phone Number': 'फोन नंबर',
    'Password': 'पासवर्ड',
    'Continue': 'पुढे जा',
    'Need access? Contact support.': 'मदतीसाठी संपर्क साधा.',
    'Server Settings': 'सर्व्हर सेटिंग्ज',
    'Server URL': 'सर्व्हर URL',
    'Backend Base URL': 'बॅकएंड बेस URL',
    'Please enter both username and password.':
        'कृपया युजरनेम आणि पासवर्ड दोन्ही टाका.',
    'This app is for Bride and Groom accounts only.':
        'हे अॅप फक्त वधू आणि वर खात्यांसाठी आहे.',
    'Unable to reach server. Check your network or server URL.':
        'सर्व्हरशी संपर्क होऊ शकला नाही. नेटवर्क किंवा सर्व्हर URL तपासा.',
    'Change Password': 'पासवर्ड बदला',
    'Set New Password': 'नवीन पासवर्ड सेट करा',
    'Create a strong password before continuing.':
        'पुढे जाण्यापूर्वी मजबूत पासवर्ड तयार करा.',
    'Current Password': 'सध्याचा पासवर्ड',
    'New Password': 'नवीन पासवर्ड',
    'Confirm New Password': 'नवीन पासवर्डची पुष्टी करा',
    'Update Password': 'पासवर्ड अपडेट करा',
    'Password updated successfully.': 'पासवर्ड यशस्वीरित्या अपडेट झाला.',
    'Logout & Return to Login': 'लॉगआउट करा आणि लॉगिनवर जा',

    // Logout Confirmation
    'Confirm Logout': 'लॉगआउटची पुष्टी करा',
    'Are you sure you want to logout from your account?':
        'तुम्हाला खरोखर तुमच्या खात्यातून लॉगआउट करायचे आहे का?',

    // Dashboard & Requests
    "Admin suggested Bride's": 'ऍडमिनने सुचवलेल्या वधू',
    'Your connected with': 'तुमचे जोडलेले संबंध',
    'No pending bride requests.': 'कोणत्याही प्रलंबित वधू विनंत्या नाहीत.',
    'No groom profiles added yet.': 'अजून कोणतीही वर प्रोफाइल जोडलेली नाही.',
    'No pending requests sent.': 'पाठवलेल्या कोणत्याही प्रलंबित विनंत्या नाहीत.',
    'Added': 'जोडलेले',
    'All Profiles': 'सर्व प्रोफाइल्स',
    'Matches': 'जुळण्या',
    'Sent Requests': 'पाठवलेल्या विनंत्या',
    'Received Requests': 'आलेल्या विनंत्या',
    'Pending Requests': 'प्रलंबित विनंत्या',
    'Accepted Connections': 'स्वीकृत संबंध',
    'No accepted connections yet.': 'अजून कोणतेही स्वीकृत संबंध नाहीत.',
    'No accepted profiles yet.': 'अजून कोणतीही स्वीकृत प्रोफाइल नाही.',
    'No pending requests.': 'कोणत्याही प्रलंबित विनंत्या नाहीत.',
    'No profiles available right now.': 'सध्या कोणतीही प्रोफाइल उपलब्ध नाही.',
    'Search by name, city, occupation...': 'नाव, शहर, व्यवसायानुसार शोधा...',
    'Send Request': 'विनंती पाठवा',
    'Request Sent': 'विनंती पाठवली',
    'Accept': 'स्वीकारा',
    'Reject': 'नाकारा',
    'Send Match Request?': 'लग्नाची विनंती पाठवायची का?',
    'Accept Request?': 'विनंती स्वीकारायची का?',
    'Reject Request?': 'विनंती नाकारायची का?',
    'View Profile': 'प्रोफाइल पहा',
    'Unable to load data': 'डेटा लोड होऊ शकला नाही',
    'Your Subscription is Expired': 'तुमची सदस्यता कालबाह्य झाली आहे',
    'Please renew your subscription to view full details and send requests.':
        'संपूर्ण माहिती पाहण्यासाठी आणि विनंती पाठवण्यासाठी कृपया सदस्यता नूतनीकरण करा.',

    // Notifications
    'Notifications': 'सूचना',
    'Mark all read': 'सर्व वाचलेले करा',
    'No notifications yet.': 'अजून कोणत्याही सूचना नाहीत.',

    // Profile & Detail Sections
    'Basic Details': 'मूलभूत माहिती',
    'Community Details': 'समुदाय माहिती',
    'Horoscope & Astro': 'कुंडली आणि ज्योतिष',
    'Education & Career': 'शिक्षण आणि करिअर',
    'Family Details': 'कुटुंबाची माहिती',
    'Lifestyle & Location': 'जीवनशैली आणि पत्ता',
    'Contact & Address': 'संपर्क आणि पत्ता',
    '1. Basic Details': '१. मूलभूत माहिती',
    '2. Community': '२. समुदाय माहिती',
    '3. Horoscope': '३. कुंडली आणि ज्योतिष',
    '4. Education & Career': '४. शिक्षण आणि करिअर',
    '5. Family': '५. कुटुंबाची माहिती',
    '6. Lifestyle & Location': '६. जीवनशैली आणि पत्ता',
    '7. Contact & Address': '७. संपर्क आणि पत्ता',
    '1. BASIC': '१. मूलभूत माहिती',
    '2. COMMUNITY': '२. समुदाय माहिती',
    '3. HOROSCOPE': '३. कुंडली आणि ज्योतिष',
    '4. EDUCATION & CAREER': '४. शिक्षण आणि करिअर',
    '5. FAMILY': '५. कुटुंबाची माहिती',
    '6. LIFESTYLE & LOCATION': '६. जीवनशैली आणि पत्ता',
    '7. CONTACT & ADDRESS': '७. संपर्क आणि पत्ता',
    'Connection Status': 'संबंध स्थिती',
    'Full Name': 'पूर्ण नाव',
    'Gender': 'लिंग',
    'Date of Birth': 'जन्मतारीख',
    'Age': 'वय',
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
    'Phone 1': 'फोन १',
    'Phone 2': 'फोन २',
    'Phone 3': 'फोन ३',
    'Email': 'ईमेल',
    'Address': 'पत्ता',
    'Photos': 'फोटो',
    'Upload Photo': 'फोटो अपलोड करा',
    'Delete Photo?': 'फोटो हटवायचा का?',
    'Are you sure you want to delete this photo?':
        'तुम्हाला हा फोटो कायमचा हटवायचा आहे का?',
    'Delete': 'हटवा',
    'Kundli': 'कुंडली',

    // Payment Screen
    'Subscription': 'सदस्यता',
    '6-Month Standard': '६-महिने स्टँडर्ड पॅक',
    'Membership plan': 'सदस्यत्व योजना',
    'days remaining': 'दिवस शिल्लक',
    'Subscription Summary': 'सदस्यता सारांश',
    'Subscription Status': 'सदस्यता स्थिती',
    'Start Date': 'सुरुवात तारीख',
    'Expiry Date': 'समाप्ती तारीख',
    'Days Remaining': 'उरलेले दिवस',
    'Payment History': 'पेमेंट इतिहास',
    'No payment records yet.': 'अजून कोणतीही पेमेंट नोंद नाही.',
    'Download Receipt': 'पावती डाउनलोड करा',
    'Receipt': 'पावती',
    'Payment Mode': 'पेमेंट पद्धत',
    'Payment Date': 'पेमेंट तारीख',
    'Total Amount': 'एकूण रक्कम',
    'Paid Amount': 'भरलेली रक्कम',
    'Remaining Amount': 'उरलेली रक्कम',

    // Info Screen
    'About Padmashali Matrimony': 'पद्मशाली मॅट्रिमोनीबद्दल',
    'Contact & Support': 'संपर्क आणि मदत',
    'Phone': 'फोन',
    'Made with': 'निर्मिती',
    'Visit Website': 'वेबसाइटला भेट द्या',
    'Send Email': 'ईमेल पाठवा',

    // New & Previously Missing Keys
    'Refresh': 'रिफ्रेश करा',
    'Load More': 'अधिक पहा',
    'Loading...': 'लोड होत आहे...',
    'Available Grooms': 'उपलब्ध वर',
    'Waiting for admin approval': 'अॅडमिनच्या मंजुरीची प्रतीक्षा आहे',
    'Sending...': 'पाठवत आहे...',
    'Send Match Request': 'लग्न विनंती पाठवा',
    'Primary': 'मुख्य',
    'Set Primary': 'मुख्य सेट करा',
    'Add Photo': 'फोटो जोडा',
    'My Photo Gallery': 'माझी फोटो गॅलरी',
    'Biodata': 'बायोडाटा',
    'Biodata Document': 'बायोडाटा दस्तऐवज',
    'Tap preview to view full screen': 'पूर्ण स्क्रीनवर पाहण्यासाठी टॅप करा',
    'Upload your biodata card image': 'तुमच्या बायोडाटा कार्डचा फोटो अपलोड करा',
    'Replace': 'बदला',
    'Upload': 'अपलोड करा',
    'Profile Image': 'प्रोफाइल फोटो',
    'Personal Image': 'वैयक्तिक फोटो',
    'Edit': 'संपादित करा',
    'Edit Profile': 'प्रोफाइल संपादित करा',
    'Save Changes': 'बदल जतन करा',
    'Saving...': 'जतन होत आहे...',
    'Privacy Policy': 'गोपनीयता धोरण',
    'Terms & Conditions': 'अटी व शर्ती',
    'Privacy Policy & Terms': 'गोपनीयता धोरण आणि अटी',
    'Open in Browser': 'ब्राउझरमध्ये उघडा',
    'View Bill': 'बिल पहा',
    'View & Download Digital Bill': 'डिजिटल बिल पहा आणि डाउनलोड करा',
    'Payment is completed. Digital bill is pending.':
        'पेमेंट पूर्ण झाले आहे. डिजिटल बिल प्रलंबित आहे.',
    'DD-MM-YYYY': 'दिनांक-महिना-वर्ष',
    'Accept & Continue': 'स्वीकारा आणि पुढे जा',
    'Decline & Logout': 'नाकारा आणि लॉगआउट करा',
  };
}
