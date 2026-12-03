/// Offline localized UI strings for KhataOne (English, Hindi, Marathi, Tamil).
class AppStrings {
  final String langCode;
  const AppStrings(this.langCode);

  static const List<({String code, String label})> supportedLanguages = [
    (code: 'en', label: 'English'),
    (code: 'hi', label: 'हिन्दी (Hindi)'),
    (code: 'mr', label: 'मराठी (Marathi)'),
    (code: 'ta', label: 'தமிழ் (Tamil)'),
  ];

  bool get isHi => langCode == 'hi';
  bool get isMr => langCode == 'mr';
  bool get isTa => langCode == 'ta';

  String _pick(String en, String hi, [String? mr, String? ta]) {
    switch (langCode) {
      case 'hi':
        return hi;
      case 'mr':
        return mr ?? hi;
      case 'ta':
        return ta ?? en;
      default:
        return en;
    }
  }

  String get appName => 'KhataOne';
  String get offlineBadge =>
      _pick('100% Offline', '100% ऑफ़लाइन', '100% ऑफलाइन', '100% ஆஃப்லைன்');

  // Navigation Tabs
  String get tabPos => _pick('POS', 'बिलिंग', 'बिलिंग', 'பில்லிங்');
  String get tabHome => _pick('Home', 'होम', 'होम', 'முகப்பு');
  String get tabScan => _pick('Scan', 'स्कैन', 'स्कॅन', 'ஸ்கேன்');
  String get tabSales => _pick('Sales', 'बिक्री', 'विक्री', 'விற்பனை');
  String get tabProducts =>
      _pick('Products', 'प्रोडक्ट्स', 'उत्पादने', 'பொருட்கள்');
  String get tabKhata => _pick('Khata', 'खाता', 'खाते', 'கணக்கு');
  String get tabMore => _pick('More', 'और', 'अधिक', 'மேலும்');
  String get tabManage => _pick('Manage', 'मैनेज', 'व्यवस्थापन', 'நிர்வாகம்');

  // POS & Cart
  String get searchProductsHint => _pick(
    'Search name, SKU or barcode...',
    'नाम, SKU या बारकोड से खोजें...',
    'नाव, SKU किंवा बारकोड शोधा...',
    'பெயர், SKU அல்லது பார்கோடு தேடு...',
  );
  String get allCategories => _pick('All', 'सभी', 'सर्व', 'அனைத்தும்');
  String get cart => _pick('Cart', 'कार्ट', 'कार्ट', 'கார்ட்');
  String get emptyCart => _pick(
    'Cart is empty — tap items to bill',
    'कार्ट खाली है — प्रोडक्ट चुनें',
    'कार्ट रिकामे आहे — वस्तू निवडा',
    'கார்ட் காலியாக உள்ளது',
  );
  String get checkout =>
      _pick('Checkout', 'बिल बनाएँ', 'बिल बनवा', 'பில் செய்');
  String get walkInCustomer => _pick(
    'Walk-in Customer',
    'नकद ग्राहक',
    'रोख ग्राहक',
    'நேரடி வாடிக்கையாளர்',
  );
  String get subtotal =>
      _pick('Subtotal', 'सबटोटल', 'एकूण रक्कम', 'கூட்டுத்தொகை');
  String get discount => _pick('Discount', 'छूट', 'सूट', 'தள்ளுபடி');
  String get tax => _pick('Tax', 'टैक्स', 'कर', 'வரி');
  String get roundOff =>
      _pick('Round off', 'राउंड ऑफ', 'राउंड ऑफ', 'ரவுண்ட் ஆஃப்');
  String get grandTotal =>
      _pick('Grand Total', 'कुल राशि', 'अंतिम एकूण', 'மொத்த தொகை');
  String get saveBill =>
      _pick('Save Bill', 'बिल सेव करें', 'बिल जतन करा', 'பில் சேமி');
  String get saveAndPrint => _pick(
    'Save & Print',
    'सेव व प्रिंट करें',
    'जतन आणि प्रिंट',
    'சேமி & பிரிண்ட்',
  );
  String get cash => _pick('Cash', 'नकद', 'रोख', 'ரொக்கம்');
  String get upi => 'UPI QR';
  String get card => _pick('Card', 'कार्ड', 'कार्ड', 'கார்டு');
  String get creditDue =>
      _pick('Due (Udhar)', 'उधार / बाकी', 'उधार / बाकी', 'கடன் / பாக்கி');

  // Products
  String get addProduct => _pick(
    'Add Product',
    'नया प्रोडक्ट जोड़ें',
    'नवीन उत्पादन जोडा',
    'பொருள் சேர்',
  );
  String get editProduct => _pick(
    'Edit Product',
    'प्रोडक्ट बदलें',
    'उत्पादन बदला',
    'பொருள் திருத்து',
  );
  String get inStock =>
      _pick('In Stock', 'स्टॉक में', 'स्टॉकमध्ये', 'கையிருப்பில்');
  String get lowStock =>
      _pick('Low Stock', 'कम स्टॉक', 'कमी स्टॉक', 'குறைந்த கையிருப்பு');
  String get outOfStock =>
      _pick('Out of Stock', 'स्टॉक खत्म', 'स्टॉक संपला', 'கையிருப்பு இல்லை');

  // Khata
  String get customers => _pick(
    'Customers (You Get)',
    'ग्राहक (लेना है)',
    'ग्राहक (येणे बाकी)',
    'வாடிக்கையாளர்',
  );
  String get suppliers => _pick(
    'Suppliers (You Give)',
    'सप्लायर (देना है)',
    'पुरवठादार (देणे बाकी)',
    'சப்ளையர்',
  );
  String get paymentIn =>
      _pick('Payment In', 'पेमेंट मिला', 'पेमेंट मिळाले', 'பணம் பெற்றது');
  String get paymentOut =>
      _pick('Payment Out', 'पेमेंट दिया', 'पेमेंट दिले', 'பணம் செலுத்தியது');

  // Books, PrintKit & Settings
  String get books => _pick(
    'Books & Expenses',
    'खाताबही व खर्च',
    'खातेवही व खर्च',
    'கணக்கு & செலவு',
  );
  String get printKit => _pick(
    'PrintKit & Labels',
    'प्रिंटकिट व लेबल',
    'प्रिंटकिट व लेबल',
    'பிரிண்ட்கிட் & லேபிள்',
  );
  String get hardware => _pick(
    'Printers & Scanners',
    'प्रिंटर व स्कैनर',
    'प्रिंटर व स्कॅनर',
    'பிரிண்டர் & ஸ்கேனர்',
  );
  String get settings => _pick(
    'Settings & Backup',
    'सेटिंग्स व बैकअप',
    'सेटिंग्ज व बॅकअप',
    'அமைப்புகள் & காப்பு',
  );
  String get closeDay => _pick(
    'Close Day',
    'दिन बंद करें (Close Day)',
    'दिवस बंद करा',
    'நாள் முடிவு',
  );
  String get backupRestore => _pick(
    'Local Backup & Restore',
    'लोकल बैकअप / रीस्टोर',
    'लोकल बॅकअप / रिस्टोअर',
    'உள்ளூர் காப்பு',
  );
  String get shopSetupTitle => _pick(
    'Quick Shop Setup (Optional)',
    'अपनी दुकान सेट करें (वैकल्पिक)',
    'तुमचे दुकान सेट करा (ऐच्छिक)',
    'கடை அமைப்பு (விருப்பமானது)',
  );
  String get skipForNow =>
      _pick('Skip for now', 'अभी छोड़ें', 'आत्ता वगळा', 'இப்போது தவிர்');
}
