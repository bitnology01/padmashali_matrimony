import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

String tr(String english) => AppLanguage.instance.tr(english);

String trArgs(String english, Map<String, String> args) =>
    AppLanguage.instance.trArgs(english, args);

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

  String trArgs(String text, Map<String, String> args) {
    var result = tr(text);
    args.forEach((key, value) {
      result = result.replaceAll('{$key}', value);
    });
    return result;
  }

  static const Map<String, String> _mr = {
    // App & Navigation
    'Namo Matrimony': 'नमो मॅट्रिमोनी',
    'Namo Admin': 'नमो ऍडमिन',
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
        'तुम्हाला खरोखर ऍडमिन पोर्टलवरून लॉगआउट करायचे आहे का?',
    'Are you sure you want to sign out from the Admin portal?':
        'तुम्हाला खरोखर ऍडमिन पोर्टलवरून साइन आउट करायचे आहे का?',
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
        'ऍडमिन पोर्टलसाठी इंग्रजी किंवा मराठी भाषा निवडा',
    'App Configuration': 'अॅप सेटिंग्ज',
    'Expiry Reminder': 'मुदत संपण्याची सूचना',
    'Days before expiry to highlight accounts':
        'खाती हायलाइट करण्यासाठी मुदतीपूर्वीचे दिवस',
    'Max Photos Per Profile': 'प्रति प्रोफाइल कमाल फोटो',
    'Limit across Admin and member uploads':
        'ऍडमिन आणि सदस्य अपलोडसाठी मर्यादा',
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
    'Admin Password': 'ऍडमिन पासवर्ड',
    'Change your Admin Portal password': 'तुमचा ऍडमिन पोर्टल पासवर्ड बदला',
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
    'Change Admin Password': 'ऍडमिन पासवर्ड बदला',
    'No activity logs yet.': 'अजून कोणत्याही नोंदी नाहीत.',

    // About Us
    'Namo Matrimony Details': 'नमो मॅट्रिमोनी तपशील',
    'Edit Namo Matrimony Details': 'नमो मॅट्रिमोनी तपशील संपादित करा',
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
    'Private Admin Remarks': 'ऍडमिन खाजगी टीप',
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

    // Common & Navigation
    'Admin Portal': 'ऍडमिन पोर्टल',
    'Retry': 'पुन्हा प्रयत्न करा',
    'Back': 'मागे',
    'yrs': 'वर्षे',
    '0 results': '० निकाल',
    'of': 'पैकी',
    'Select Year': 'वर्ष निवडा',
    'Select Month': 'महिना निवडा',
    'Select Date': 'तारीख निवडा',
    'Days': 'दिवस',
    'photos': 'फोटो',
    'Enter': 'टाका',

    // Login & Password
    'Backend Server URL': 'बॅकएंड सर्व्हर URL',
    'API Base URL': 'API बेस URL',
    'Change Temporary Password': 'तात्पुरता पासवर्ड बदला',
    'You must set a new password (at least 8 characters) before accessing the Admin Portal.':
        'ऍडमिन पोर्टल वापरण्यापूर्वी नवीन पासवर्ड (किमान ८ अक्षरे) सेट करणे आवश्यक आहे.',
    'New Password': 'नवीन पासवर्ड',
    'Confirm Password': 'पासवर्डची पुष्टी करा',
    'Password must be at least 8 characters.':
        'पासवर्ड किमान ८ अक्षरे असावा.',
    'Passwords do not match.': 'पासवर्ड जुळत नाहीत.',
    'Update Password': 'पासवर्ड अपडेट करा',
    'Password change is required to continue.':
        'पुढे जाण्यासाठी पासवर्ड बदलणे आवश्यक आहे.',
    'Current Password': 'सध्याचा पासवर्ड',
    'Confirm New Password': 'नवीन पासवर्डची पुष्टी करा',
    'New password must be at least 8 characters.':
        'नवीन पासवर्ड किमान ८ अक्षरे असावा.',
    'New passwords do not match.': 'नवीन पासवर्ड जुळत नाहीत.',
    'Password updated successfully.': 'पासवर्ड यशस्वीरित्या अपडेट झाला.',
    'Update': 'अपडेट करा',

    // Dashboard & Profiles List
    'Search by Name or Mobile...': 'नाव किंवा मोबाईल नंबरने शोधा...',
    'Search Results': 'शोध निकाल',
    'No matching profiles found.': 'जुळणारी प्रोफाइल सापडली नाही.',
    'Quick Actions': 'त्वरित क्रिया',
    'Search Brides by name or mobile...': 'वधू नाव किंवा मोबाईलने शोधा...',
    'Search Grooms by name or mobile...': 'वर नाव किंवा मोबाईलने शोधा...',
    'No profiles match your search.': 'तुमच्या शोधाशी जुळणारी प्रोफाइल नाही.',

    // Connections / Requests
    'Search Bride or Groom name in connections...':
        'संबंधांमध्ये वधू किंवा वराचे नाव शोधा...',
    'No match requests in this category.':
        'या श्रेणीत कोणत्याही लग्न विनंत्या नाहीत.',
    'Groom Accepted': 'वराने स्वीकारले',
    'Groom Rejected': 'वराने नाकारले',
    'Awaiting response': 'प्रतिसादाची प्रतीक्षा आहे',
    'Request Sent (Bride)': 'विनंती पाठवली (वधू)',

    // Settings & About Us
    'Edit Details': 'तपशील संपादित करा',
    'Failed to save': 'जतन करण्यात अयशस्वी',
    'Digital Bill & Signature': 'डिजिटल बिल आणि स्वाक्षरी',
    'Signature uploaded (shown on digital bills)':
        'स्वाक्षरी अपलोड केली आहे (डिजिटल बिलावर दिसेल)',
    'Required before generating digital bills':
        'डिजिटल बिल तयार करण्यापूर्वी आवश्यक आहे',
    'Signature preview unavailable': 'स्वाक्षरी पूर्वावलोकन उपलब्ध नाही',
    'Digital signature uploaded successfully.':
        'डिजिटल स्वाक्षरी यशस्वीरित्या अपलोड झाली.',
    'Signature upload failed': 'स्वाक्षरी अपलोड अयशस्वी',
    'No recent admin activity recorded.':
        'अलीकडील कोणतीही ऍडमिन नोंद नाही.',
    'Settings saved to server.': 'सेटिंग्ज सर्व्हरवर जतन केल्या.',
    'Failed to update settings': 'सेटिंग्ज अपडेट करण्यात अयशस्वी',

    // Subscriptions & Reports
    'No subscriptions in this category.': 'या श्रेणीत कोणतीही सदस्यता नाही.',
    'Expires today': 'आज संपत आहे',
    '1 day left': '१ दिवस शिल्लक',
    '{days} days left': '{days} दिवस शिल्लक',
    'Start': 'सुरुवात',
    'Expiry': 'समाप्ती',
    'Renew': 'नूतनीकरण',
    'Total Profiles': 'एकूण प्रोफाइल्स',
    'Net Revenue': 'निव्वळ उत्पन्न',
    'Download Excel Reports': 'एक्सेल अहवाल डाउनलोड करा',
    'Export Profiles Table': 'प्रोफाइल्स तक्ता निर्यात करा',
    'Select profile filter': 'प्रोफाइल फिल्टर निवडा',
    'All Profiles': 'सर्व प्रोफाइल्स',
    'Bride Profiles': 'वधू प्रोफाइल्स',
    'Groom Profiles': 'वर प्रोफाइल्स',
    'Download Profiles (.xlsx)': 'प्रोफाइल्स डाउनलोड करा (.xlsx)',
    'Export Payment Report': 'पेमेंट अहवाल निर्यात करा',
    'Download Payment Report (.xlsx)': 'पेमेंट अहवाल डाउनलोड करा (.xlsx)',
    'Net Collected Revenue': 'एकूण जमा उत्पन्न',
    'Save Profiles Excel Report': 'प्रोफाइल्स एक्सेल अहवाल जतन करा',
    'Save Payment Excel Report': 'पेमेंट एक्सेल अहवाल जतन करा',
    'Saved {file} to {path}': '{file} येथे जतन केले: {path}',
    'Exported {count} profile(s) to {file}.':
        '{count} प्रोफाइल {file} मध्ये निर्यात केल्या.',
    'No payment records available to export.':
        'निर्यात करण्यासाठी कोणतेही पेमेंट रेकॉर्ड उपलब्ध नाहीत.',
    'Exported {count} payment(s) to {file}.':
        '{count} पेमेंट {file} मध्ये निर्यात केले.',

    // Payments
    'Payment Status': 'पेमेंट स्थिती',
    'Amount (₹)': 'रक्कम (₹)',
    'Payment Date': 'पेमेंट तारीख',
    'Bill updated.': 'बिल अपडेट केले.',
    'Digital Signature Required': 'डिजिटल स्वाक्षरी आवश्यक',
    'Please upload your digital signature image before generating or downloading a digital bill:\n\n1. Open Settings from the Admin navigation.\n2. Under App Configuration, find Digital Signature.\n3. Click Upload and select your signature image.\n4. Return here to generate or download the digital bill.':
        'डिजिटल बिल तयार किंवा डाउनलोड करण्यापूर्वी कृपया तुमची डिजिटल स्वाक्षरी अपलोड करा:\n\n१. ऍडमिन नेव्हिगेशनमधून सेटिंग्ज उघडा.\n२. डिजिटल बिल आणि स्वाक्षरी अंतर्गत स्वाक्षरी शोधा.\n३. अपलोड वर क्लिक करून स्वाक्षरीची प्रतिमा निवडा.\n४. डिजिटल बिल तयार किंवा डाउनलोड करण्यासाठी येथे परत या.',
    'OK, Got It': 'ठीक आहे, समजले',
    'Change payment status for {receipt} ({name}) to {status}?':
        '{receipt} ({name}) साठी पेमेंट स्थिती "{status}" वर बदलायची का?',
    'Payment status updated to {status}.':
        'पेमेंट स्थिती "{status}" वर अपडेट केली.',
    'Failed to update status': 'स्थिती अपडेट करण्यात अयशस्वी',
    'Record Payment / Renewal': 'पेमेंट / नूतनीकरण नोंदवा',
    'Profile': 'प्रोफाइल',
    'Payment Mode': 'पेमेंट पद्धत',
    'Starting Date': 'सुरुवातीची तारीख',
    'Ending Date': 'शेवटची तारीख',
    'Partial Amount (₹)': 'अंशतः भरलेली रक्कम (₹)',
    'Pending Amount (₹)': 'शिल्लक रक्कम (₹)',
    'Transaction Reference (Optional)': 'व्यवहार संदर्भ (ऐच्छिक)',
    'Admin Remarks (Optional)': 'ऍडमिन टीप (ऐच्छिक)',
    'Confirm Payment': 'पेमेंटची पुष्टी करा',
    'Save payment of ₹{amount} ({status}) for {name}?':
        '{name} साठी ₹{amount} ({status}) चे पेमेंट जतन करायचे का?',
    'Confirm & Save': 'पुष्टी करा आणि जतन करा',
    'Payment saved and digital receipt is ready.':
        'पेमेंट जतन केले आणि डिजिटल पावती तयार आहे.',
    'Failed to record payment': 'पेमेंट नोंदवण्यात अयशस्वी',
    'Save Payment': 'पेमेंट जतन करा',

    // Profile Detail & Statuses
    'Deactivated': 'निष्क्रिय केलेले',
    'Sub Active': 'सदस्यता सक्रिय',
    'Expired': 'संपलेले',
    'Cancelled': 'रद्द केलेले',
    'Changes saved successfully.': 'बदल यशस्वीरित्या जतन झाले.',
    'Failed to save changes': 'बदल जतन करण्यात अयशस्वी',
    'Profile Not Found': 'प्रोफाइल सापडली नाही',
    'We couldn\'t find this profile. It may have been removed.':
        'ही प्रोफाइल सापडली नाही. ती कदाचित हटवली गेली असावी.',
    'photo(s)': 'फोटो',
    'kundli': 'कुंडली',
    'ready to save': 'जतन करण्यासाठी तयार',
    'Discard': 'रद्द करा',
    'Saving...': 'जतन होत आहे...',
    'Primary': 'मुख्य',
    'Set Primary': 'मुख्य करा',
    'At least one primary photo is compulsory and cannot be deleted.':
        'किमान एक मुख्य फोटो अनिवार्य आहे आणि तो हटवता येणार नाही.',
    'Delete Photo?': 'फोटो हटवायचा का?',
    'Are you sure you want to delete this photo?':
        'तुम्हाला खरोखर हा फोटो हटवायचा आहे का?',
    'Are you sure you want to log out {name} from their active session?':
        'तुम्हाला खरोखर {name} यांना त्यांच्या सक्रिय सत्रातून लॉगआउट करायचे आहे का?',
    '{name} logged out.': '{name} लॉगआउट झाले.',
    'Logout failed': 'लॉगआउट अयशस्वी',
    'Male': 'पुरुष',
    'Female': 'स्त्री',
    'Yes': 'होय',
    'No': 'नाही',
    'Never Married': 'अविवाहित',
    'Divorced': 'घटस्फोटित',
    'Widowed': 'विधुर / विधवा',
    'Vegetarian': 'शाकाहारी',
    'Non-Vegetarian': 'मांसाहारी',
    'Eggetarian': 'अंडी खाणारे',

    // Create Profile Flow
    'Extract Biodata Text (Backend OCR)':
        'बायोडाटा मजकूर काढा (बॅकएंड OCR)',
    'Paste biodata text here (Name, DOB, Height, Education, Occupation, Income, Contact...)':
        'येथे बायोडाटा मजकूर पेस्ट करा (नाव, जन्मतारीख, उंची, शिक्षण, व्यवसाय, उत्पन्न, संपर्क...)',
    'Extract': 'माहिती काढा',
    '1. Select Profile Type': '१. प्रोफाइल प्रकार निवडा',
    'Bride Profile': 'वधू प्रोफाइल',
    'Create a new Bride account': 'नवीन वधू खाते तयार करा',
    'Groom Profile': 'वर प्रोफाइल',
    'Create a new Groom account': 'नवीन वर खाते तयार करा',
    'Select Creation Method': 'नोंदणी पद्धत निवडा',
    '2. Select Creation Method': '२. नोंदणी पद्धत निवडा',
    'Manual Entry': 'मॅन्युअल नोंदणी',
    'Fill 5-section form directly': 'थेट फॉर्म भरा',
    'OCR Biodata Scan': 'OCR बायोडाटा स्कॅन',
    'Extract & review from photo': 'फोटोमधून माहिती काढा आणि तपासा',
    'Save & continue': 'जतन करा आणि पुढे जा',
    'Basic details': 'मूलभूत माहिती',
    'Community': 'समुदाय माहिती',
    'Horoscope': 'कुंडली आणि ज्योतिष',
    'Education & career': 'शिक्षण आणि करिअर',
    'Family': 'कुटुंबाची माहिती',
    'Lifestyle & location': 'जीवनशैली आणि पत्ता',
    'Contact & address': 'संपर्क आणि पत्ता',
    'Username copied.': 'युजरनेम कॉपी केले.',
    'Temporary password copied.': 'तात्पुरता पासवर्ड कॉपी केला.',
    'App download link copied.': 'अॅप डाउनलोड लिंक कॉपी केली.',
    'Biodata OCR Scanner': 'बायोडाटा OCR स्कॅनर',
    'Upload or capture biodata image to auto-fill details':
        'माहिती आपोआप भरण्यासाठी बायोडाटा प्रतिमा अपलोड करा किंवा कॅप्चर करा',
    'Extracting biodata details from the photo...':
        'फोटोमधून बायोडाटा माहिती काढली जात आहे...',
    'Upload a biodata image from gallery or capture by camera':
        'गॅलरीमधून बायोडाटा प्रतिमा अपलोड करा किंवा कॅमेऱ्याने फोटो काढा',
    'Upload from Gallery': 'गॅलरीमधून अपलोड करा',
    'Capture by Camera': 'कॅमेऱ्याने फोटो काढा',
    'Please proceed with manual entry, currently OCR extraction is not working.':
        'कृपया मॅन्युअल नोंदणी करा, सध्या OCR द्वारे माहिती काढणे सुरू नाही.',
    'We couldn\'t read the biodata clearly. Please take a sharper photo in good light, or enter the details manually.':
        'बायोडाटा स्पष्ट वाचता आला नाही. कृपया चांगल्या प्रकाशात स्पष्ट फोटो घ्या किंवा माहिती मॅन्युअली भरा.',
    'Mapped Preview (Admin confirmation required before saving)':
        'तयार पूर्वावलोकन (जतन करण्यापूर्वी ऍडमिनची पुष्टी आवश्यक आहे)',
    'Profile Photos': 'प्रोफाइल फोटो',
    'Biodata image is compulsory. You can also upload up to 2 personal photos.':
        'बायोडाटा प्रतिमा अनिवार्य आहे. तुम्ही २ वैयक्तिक फोटो देखील अपलोड करू शकता.',
    'Biodata': 'बायोडाटा',
    'Personal Image': 'वैयक्तिक फोटो',
    'Upload Biodata image (Compulsory)': 'बायोडाटा प्रतिमा अपलोड करा (अनिवार्य)',
    'Tap a photo to set as primary': 'मुख्य करण्यासाठी फोटोवर टॅप करा',
    'Slot 1 is for Biodata, Slots 2 & 3 for personal photos.':
        'स्लॉट १ बायोडाटासाठी, स्लॉट २ आणि ३ वैयक्तिक फोटोंसाठी आहेत.',
    'slot(s) remaining': 'स्लॉट शिल्लक',
    'Upload Biodata Image': 'बायोडाटा प्रतिमा अपलोड करा',
    'Pick Photo': 'फोटो निवडा',
    'Please upload the Biodata image (compulsory) before continuing.':
        'पुढे जाण्यापूर्वी कृपया बायोडाटा प्रतिमा (अनिवार्य) अपलोड करा.',
    'Biodata image and 1st personal photo (profile image) are compulsory. You can also add 1 more personal photo.':
        'बायोडाटा प्रतिमा आणि १ला वैयक्तिक फोटो (प्रोफाइल फोटो) अनिवार्य आहेत. तुम्ही आणखी १ वैयक्तिक फोटो जोडू शकता.',
    'Upload 1st Personal Image (Compulsory)':
        '१ला वैयक्तिक फोटो अपलोड करा (अनिवार्य)',
    '1st Personal Image is set as profile photo':
        '१ला वैयक्तिक फोटो प्रोफाइल फोटो म्हणून सेट केला आहे',
    'Slot 1: Biodata, Slot 2: Main Profile Photo, Slot 3: Optional Photo.':
        'स्लॉट १: बायोडाटा, स्लॉट २: मुख्य प्रोफाइल फोटो, स्लॉट ३: ऐच्छिक फोटो.',
    'Upload Profile Photo': 'प्रोफाइल फोटो अपलोड करा',
    'Please upload the 1st personal photo (compulsory profile image) before continuing.':
        'पुढे जाण्यापूर्वी कृपया १ला वैयक्तिक फोटो (अनिवार्य प्रोफाइल फोटो) अपलोड करा.',
    'Biodata image and 1st personal photo (profile image) are compulsory. You can also add up to 2 more personal photos.':
        'बायोडाटा प्रतिमा आणि १ला वैयक्तिक फोटो (प्रोफाइल फोटो) अनिवार्य आहेत. तुम्ही आणखी २ वैयक्तिक फोटो जोडू शकता.',
    'Send to WhatsApp': 'व्हॉट्सअॅपवर पाठवा',
    'Send to SMS': 'SMS वर पाठवा',

    // Reports & Exports
    'Export data as spreadsheets': 'स्प्रेडशीट म्हणून डेटा निर्यात करा',
    'PROFILES TABLE': 'प्रोफाइल्स तक्ता',
    'Download Profiles': 'प्रोफाइल्स डाउनलोड करा',
    'OTHER REPORTS': 'इतर अहवाल',
    'Payment report': 'पेमेंट अहवाल',
    'All payments and receipts': 'सर्व पेमेंट्स आणि पावत्या',
    'Subscription status report': 'सदस्यता स्थिती अहवाल',
    'Active, expired and pending plans': 'सक्रिय, संपलेले आणि प्रलंबित प्लॅन्स',
    'Connection report': 'संबंध अहवाल',
    'Connections between profiles': 'प्रोफाइल्समधील संबंध',
    'Save Subscription Status Excel Report':
        'सदस्यता स्थिती एक्सेल अहवाल जतन करा',
    'No subscription records available to export.':
        'निर्यात करण्यासाठी कोणतेही सदस्यता रेकॉर्ड उपलब्ध नाहीत.',
    'Exported {count} subscription(s) to {file}.':
        '{count} सदस्यता नोंदी {file} मध्ये निर्यात केल्या.',
    'Save Connection Excel Report': 'संबंध एक्सेल अहवाल जतन करा',
    'No connection records available to export.':
        'निर्यात करण्यासाठी कोणतेही संबंध रेकॉर्ड उपलब्ध नाहीत.',
    'Exported {count} connection(s) to {file}.':
        '{count} संबंध नोंदी {file} मध्ये निर्यात केल्या.',
    'All transactions paid': 'सर्व व्यवहार पूर्ण झाले',
    'Across all dates': 'सर्व तारखांमधील',

    // Settings, Activity Log & Logged-In Users
    'View all admin actions and export the activity log to Excel.':
        'सर्व ऍडमिन कृती पहा आणि क्रियाकलाप लॉग एक्सेलमध्ये निर्यात करा.',
    'See Recent Activity Log': 'अलीकडील क्रियाकलाप लॉग पहा',
    'Recent Activity Log': 'अलीकडील क्रियाकलाप लॉग',
    'Export Excel': 'एक्सेल निर्यात करा',
    'Save Activity Logs Excel Report': 'क्रियाकलाप लॉग एक्सेल अहवाल जतन करा',
    'Exported {count} activity log(s) to {file}.':
        '{count} क्रियाकलाप नोंदी {file} मध्ये निर्यात केल्या.',
    'Target': 'लक्ष्य',
    'Admin': 'ऍडमिन',
    'Bitnology Solution Website Link': 'बिटनॉलॉजी सोल्युशन वेबसाइट लिंक',
    'Application Download Link': 'अॅप्लिकेशन डाउनलोड लिंक',
    'Save Link Changes?': 'लिंकमधील बदल जतन करायचे का?',
    'Are you sure you want to update these links in the database?':
        'तुम्हाला खरोखर हे लिंक्स डेटाबेसमध्ये अपडेट करायचे आहेत का?',
    'Logged-In Users': 'लॉग-इन केलेले वापरकर्ते',
    'View currently logged-in members and force log out active sessions.':
        'सध्या लॉग-इन असलेले सदस्य पहा आणि सक्रिय सत्रे लॉगआउट करा.',
    'See Logged-In Users': 'लॉग-इन वापरकर्ते पहा',
    'Search logged-in users...': 'लॉग-इन वापरकर्ते शोधा...',
    'Online': 'ऑनलाइन',
    'No users are currently logged in.': 'सध्या कोणतेही वापरकर्ते लॉग-इन नाहीत.',
    'No logged-in users match your search.':
        'तुमच्या शोधाशी जुळणारे कोणतेही लॉग-इन वापरकर्ते नाहीत.',
    'Profiles Shared': 'शेअर केलेले प्रोफाइल्स',
    'Search by name only': 'फक्त नावाने शोधा',
    'Prev': 'मागील',
    'Next': 'पुढील',
    'Page {page} of {total}': 'पृष्ठ {page} / {total}',
    'Replace Terms & Conditions': 'अटी व शर्ती बदला',
    'Replacing...': 'बदलत आहे...',
    'Enter Terms & Conditions content...': 'अटी व शर्ती मजकूर लिहा...',
    'Privacy Policy (.txt File)': 'गोपनीयता धोरण (.txt फाइल)',
    'Upload Privacy Policy (.txt)': 'गोपनीयता धोरण (.txt) अपलोड करा',
    'Replace Privacy Policy (.txt)': 'गोपनीयता धोरण (.txt) बदला',
    'Uploading...': 'अपलोड होत आहे...',
    'Advertisements': 'जाहिराती',
    'Advertisement': 'जाहिरात',
    'Upload image {n}': 'प्रतिमा {n} अपलोड करा',
    'A4 or banner': 'A4 किंवा बॅनर',
    'Edit links': 'लिंक्स संपादित करा',
    'Edit terms': 'अटी संपादित करा',
    'Phone 1': 'फोन १',
    'Phone 2': 'फोन २',
    'Phone 3': 'फोन ३',
    'online': 'ऑनलाइन',
    'Add Advertisement Image': 'जाहिरात प्रतिमा जोडा',
    'Maximum 10 Images Reached': 'कमाल १० प्रतिमा झाल्या आहेत',
    'Upload up to 10 advertisement images (A4 or banner) to display on the user dashboard.':
        'वापरकर्त्याच्या डॅशबोर्डवर दाखवण्यासाठी कमाल १० जाहिरात प्रतिमा (A4 किंवा बॅनर) अपलोड करा.',
    'Advertisement image uploaded successfully.':
        'जाहिरात प्रतिमा यशस्वीरित्या अपलोड झाली.',
    'Advertisement replaced successfully.':
        'जाहिरात यशस्वीरित्या बदलली.',
    'Advertisement deleted.': 'जाहिरात हटवली.',
    'Replace': 'बदला',
    'Ad': 'जाहिरात',
    'Tap image to preview': 'प्रीव्ह्यू पाहण्यासाठी प्रतिमेवर टॅप करा',
  };
}
