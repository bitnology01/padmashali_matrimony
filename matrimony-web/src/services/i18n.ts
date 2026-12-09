import { useEffect, useState } from 'react';

export type LangCode = 'en' | 'mr';

const LANG_KEY = 'client_web_language';

const MR_DICT: Record<string, string> = {
  'Padmashali Matrimony': 'पद्मशाली मॅट्रिमोनी',
  'Dashboard': 'डॅशबोर्ड',
  'Your Profile': 'तुमची प्रोफाइल',
  'My Profile': 'माझी प्रोफाइल',
  'Payment': 'पेमेंट',
  'Payments': 'पेमेंट्स',
  'Info': 'माहिती',
  'Language': 'भाषा',
  'Change Language?': 'भाषा बदलायची का?',
  'Select Language': 'भाषा निवडा',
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
  'Username': 'युजरनेम',
  'Password': 'पासवर्ड',
  'Continue': 'पुढे जा',
  'Confirm Logout': 'लॉगआउटची पुष्टी करा',
  'Are you sure you want to logout from your account?':
    'तुम्हाला खरोखर तुमच्या खात्यातून लॉगआउट करायचे आहे का?',
  'Available Grooms': 'उपलब्ध वर',
  'Requested Grooms': 'विनंती केलेले वर',
  'Pending Requests': 'प्रलंबित विनंत्या',
  'Accepted Connections': 'स्वीकृत संबंध',
  'Waiting for admin approval': 'अॅडमिनच्या मंजुरीची प्रतीक्षा आहे',
  'Search by name, city, occupation...': 'नाव, शहर, व्यवसायानुसार शोधा...',
  'Send Match Request': 'लग्नाची विनंती पाठवा',
  'Send Match Request?': 'लग्नाची विनंती पाठवायची का?',
  'Accept': 'स्वीकारा',
  'Reject': 'नाकारा',
  'Accept Request?': 'विनंती स्वीकारायची का?',
  'Reject Request?': 'विनंती नाकारायची का?',
  'Notifications': 'सूचना',
  'Mark all read': 'सर्व वाचलेले करा',
  'No notifications yet.': 'अजून कोणत्याही सूचना नाहीत.',
  '1. Basic Details': '१. मूलभूत माहिती',
  '2. Community': '२. समुदाय माहिती',
  '3. Horoscope': '३. कुंडली आणि ज्योतिष',
  '4. Education & Career': '४. शिक्षण आणि करिअर',
  '5. Family': '५. कुटुंबाची माहिती',
  '6. Contact & Address': '६. संपर्क आणि पत्ता',
  '7. Social Profiles': '७. सोशल मीडिया',
  'Connection Status': 'संबंध स्थिती',
  'Biodata': 'बायोडेटा',
  'Biodata Document': 'बायोडेटा दस्तऐवज',
  'Photos': 'फोटो',
  'Upload Photo': 'फोटो अपलोड करा',
  'Replace': 'बदला',
  'Upload': 'अपलोड करा',
  'Set Primary': 'मुख्य करा',
  'Primary': 'मुख्य',
  'Delete': 'हटवा',
  'Subscription': 'सदस्यता',
  'Payment History': 'पेमेंट इतिहास',
  'Download Digital Bill': 'डिजिटल बिल डाउनलोड करा',
  'Payment is completed, digital bill is pending':
    'पेमेंट पूर्ण झाले आहे, डिजिटल बिल प्रलंबित आहे',
  'Privacy Policy': 'गोपनीयता धोरण',
  'Terms & Conditions': 'अटी व शर्ती',
  'yrs': 'वर्षे',
  'Membership Plan': 'सदस्यत्व योजना',
  '6-Month Standard': '६-महिन्यांची मानक योजना',
  'days remaining': 'दिवस शिल्लक',
  'Payment history': 'पेमेंट इतिहास',
  'View Bill': 'बिल पहा',
  'No payments recorded yet.': 'अद्याप कोणतेही पेमेंट नोंदवलेले नाही.',
  'Payment is completed. Digital bill is available.':
    'पेमेंट पूर्ण झाले आहे. डिजिटल बिल उपलब्ध आहे.',
  'Payment is completed. Digital bill is not available.':
    'पेमेंट पूर्ण झाले आहे. डिजिटल बिल उपलब्ध नाही.',
  'Payments are recorded offline by Admin. Digital bills are available above.':
    'पेमेंट प्रशासकाद्वारे ऑफलाइन नोंदवले जातात. डिजिटल बिले वर उपलब्ध आहेत.',
};

let currentLang: LangCode =
  (typeof localStorage !== 'undefined' &&
    localStorage.getItem(LANG_KEY) === 'mr'
    ? 'mr'
    : 'en');

const listeners = new Set<() => void>();

export function getLanguage(): LangCode {
  return currentLang;
}

export function setLanguage(code: LangCode): void {
  if (code === currentLang) return;
  currentLang = code;
  if (typeof localStorage !== 'undefined') {
    localStorage.setItem(LANG_KEY, code);
  }
  listeners.forEach((fn) => fn());
}

export function tr(text: string): string {
  if (currentLang !== 'mr') return text;
  return MR_DICT[text] ?? text;
}

export function useLanguage(): {
  lang: LangCode;
  setLang: (code: LangCode) => void;
  tr: (text: string) => string;
} {
  const [lang, setState] = useState<LangCode>(currentLang);
  useEffect(() => {
    const cb = () => setState(currentLang);
    listeners.add(cb);
    return () => {
      listeners.delete(cb);
    };
  }, []);
  return { lang, setLang: setLanguage, tr };
}
