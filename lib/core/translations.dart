import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

/// Code, and the name people know it by.
const languages = [('en', 'English'), ('hi', 'हिन्दी')];

Locale localeFor(String language) => Locale(language == 'hi' ? 'hi' : 'en');

/// Switches every open screen to [language]. Not Get.updateLocale: that runs
/// a debug reassemble of the whole app.
void showLanguage(String language) {
  Get.locale = localeFor(language);
  void rebuild(Element e) {
    e.markNeedsBuild();
    e.visitChildren(rebuild);
  }

  WidgetsBinding.instance.rootElement?.visitChildren(rebuild);
}

class AppTranslations extends Translations {
  @override
  Map<String, Map<String, String>> get keys => {'en': _en, 'hi': _hi};
}

const _en = {
  // Tabs and products
  'products': 'Products',
  'catalog': 'Catalog',
  'settings': 'Settings',
  'my_shop': 'My shop',
  'add_product': 'Add product',
  'add_first_photo': 'Add your first photo',
  'empty_products': 'Your products will show here',
  'empty_products_hint': 'Take a photo, add a name and a price. That is all a catalog needs.',

  // Add / edit
  'edit_product': 'Edit product',
  'take_photo': 'Take photo',
  'choose_gallery': 'Choose from gallery',
  'no_photo': 'No photo',
  'add_photo': 'Add photo',
  'change_photo': 'Change photo',
  'photo_missing': 'Photo missing',
  'photo_failed': 'Could not open the photo. Please try again.',
  'clean_background': 'Clean background',
  'cleaning': 'Cleaning the photo…',
  'undo_clean': 'Undo clean background',
  'clean_failed': 'Could not clean this photo. Try another photo.',
  'clean_no_product': 'No product found in this photo. Keep the product in the centre.',
  'clean_downloading': 'Connect to the internet once to set up this tool, then try again.',
  'product_name': 'Product name',
  'price': 'Price',
  'more_details': 'More details',
  'mrp': 'MRP (optional)',
  'mrp_help': 'Shows the discount in the catalog',
  'description': 'Description (optional)',
  'description_hint': 'Pure silk, free size',
  'save': 'Save',
  'dont_save': 'Don\'t save',
  'save_failed': 'Could not save. Free up some space on your phone and try again.',
  'save_changes': 'Save your changes?',
  'delete_product': 'Delete product',
  'deleted': 'Deleted: @name',
  'undo': 'Undo',
  'error_name': 'Enter a name',
  'error_price': 'Enter a price, like 899',
  'error_mrp': 'MRP must be more than the price',

  // Shop and onboarding
  'your_shop': 'Your shop',
  'your_shop_hint': 'This is printed on your catalog so customers can reach you.',
  'shop_name': 'Shop name',
  'whatsapp_number': 'WhatsApp number',
  'whatsapp_help': 'Customers tap this to order from you',
  'error_shop_name': 'Enter your shop name',
  'error_phone': 'Enter a 10-digit number, or start with + and the country code',
  'details_title': 'Make it look professional',
  'details_hint': 'You can add these later in Settings.',
  'address': 'Address (optional)',
  'email': 'Email (optional)',
  'error_email': 'Check the email address',
  'add_logo': 'Add logo',
  'change_logo': 'Change logo',
  'remove_logo': 'Remove logo',
  'catalog_colour': 'Catalog colour',
  'continue': 'Continue',
  'finish': 'Finish',
  'skip': 'Skip',

  // Settings
  'shop_profile': 'Shop profile',
  'language': 'Language',
  'rate_app': 'Rate this app',
  'privacy': 'Privacy',
  'ad_choices': 'Ad choices',
  'store_failed': 'Could not open the Play Store.',
  'version': 'Version @version',
  'saved': 'Saved',
  'privacy_text': 'Your shop details, products and photos are kept only on this phone. '
      'We have no server and no login, and we cannot see any of it.\n\n'
      'If you delete the app or lose the phone, your catalog is gone. We cannot bring it back.\n\n'
      'The app shows ads from Google. To do that, Google collects information such as your '
      'phone\'s advertising ID and rough location. Your shop and product details are never sent to them.\n\n'
      'Photo backgrounds are removed on this phone by a Google component, which may send Google '
      'technical information about how it runs. Your photos are not sent.',

  // Catalog
  'share_catalog': 'Share catalog',
  'making_catalog': 'Making your catalog',
  'catalog_empty': 'Add a product to make your catalog',
  'catalog_failed': 'Could not make the catalog.',
  'share_failed': 'Could not share the catalog. Please try again.',
  'try_again': 'Try again',
};

const _hi = {
  'products': 'सामान',
  'catalog': 'कैटलॉग',
  'settings': 'सेटिंग',
  'my_shop': 'मेरी दुकान',
  'add_product': 'सामान जोड़ें',
  'add_first_photo': 'पहली फ़ोटो जोड़ें',
  'empty_products': 'आपका सामान यहाँ दिखेगा',
  'empty_products_hint': 'फ़ोटो लें, नाम और दाम लिखें। कैटलॉग के लिए बस इतना ही चाहिए।',
  'edit_product': 'सामान बदलें',
  'take_photo': 'फ़ोटो खींचें',
  'choose_gallery': 'गैलरी से चुनें',
  'no_photo': 'बिना फ़ोटो',
  'add_photo': 'फ़ोटो जोड़ें',
  'change_photo': 'फ़ोटो बदलें',
  'photo_missing': 'फ़ोटो नहीं मिली',
  'photo_failed': 'फ़ोटो नहीं खुली। फिर से कोशिश करें।',
  'clean_background': 'बैकग्राउंड साफ़ करें',
  'cleaning': 'फ़ोटो साफ़ हो रही है…',
  'undo_clean': 'पहले वाली फ़ोटो वापस लाएँ',
  'clean_failed': 'यह फ़ोटो साफ़ नहीं हो पाई। दूसरी फ़ोटो आज़माएँ।',
  'clean_no_product': 'फ़ोटो में सामान नहीं मिला। सामान को बीच में रखें।',
  'clean_downloading': 'इसे चालू करने के लिए एक बार इंटरनेट चलाएँ, फिर कोशिश करें।',
  'product_name': 'सामान का नाम',
  'price': 'दाम',
  'more_details': 'और जानकारी',
  'mrp': 'MRP (ज़रूरी नहीं)',
  'mrp_help': 'कैटलॉग में छूट दिखेगी',
  'description': 'सामान के बारे में (ज़रूरी नहीं)',
  'description_hint': 'शुद्ध सिल्क, फ़्री साइज़',
  'save': 'सेव करें',
  'dont_save': 'सेव न करें',
  'save_failed': 'सेव नहीं हो पाया। फ़ोन में थोड़ी जगह खाली करें और फिर कोशिश करें।',
  'save_changes': 'बदलाव सेव करें?',
  'delete_product': 'सामान हटाएँ',
  'deleted': 'हटाया गया: @name',
  'undo': 'वापस लाएँ',
  'error_name': 'नाम लिखें',
  'error_price': 'दाम लिखें, जैसे 899',
  'error_mrp': 'MRP दाम से ज़्यादा होना चाहिए',
  'your_shop': 'आपकी दुकान',
  'your_shop_hint': 'यह आपके कैटलॉग पर छपेगा, ताकि ग्राहक आपसे बात कर सकें।',
  'shop_name': 'दुकान का नाम',
  'whatsapp_number': 'WhatsApp नंबर',
  'whatsapp_help': 'ग्राहक इसे दबाकर ऑर्डर कर सकते हैं',
  'error_shop_name': 'दुकान का नाम लिखें',
  'error_phone': '10 अंकों का नंबर लिखें, या + और देश के कोड से शुरू करें',
  'details_title': 'कैटलॉग को और अच्छा बनाएँ',
  'details_hint': 'ये बाद में सेटिंग में भी जोड़ सकते हैं।',
  'address': 'पता (ज़रूरी नहीं)',
  'email': 'ईमेल (ज़रूरी नहीं)',
  'error_email': 'ईमेल फिर से देखें',
  'add_logo': 'लोगो जोड़ें',
  'change_logo': 'लोगो बदलें',
  'remove_logo': 'लोगो हटाएँ',
  'catalog_colour': 'कैटलॉग का रंग',
  'continue': 'आगे बढ़ें',
  'finish': 'पूरा करें',
  'skip': 'अभी नहीं',
  'shop_profile': 'दुकान की जानकारी',
  'language': 'भाषा',
  'rate_app': 'ऐप को रेटिंग दें',
  'privacy': 'प्राइवेसी',
  'ad_choices': 'विज्ञापन की पसंद',
  'store_failed': 'Play Store नहीं खुला।',
  'version': 'वर्शन @version',
  'saved': 'सेव हो गया',
  'privacy_text': 'आपकी दुकान की जानकारी, सामान और फ़ोटो सिर्फ़ इसी फ़ोन में रहते हैं। '
      'हमारा कोई सर्वर या लॉगिन नहीं है, और हम इनमें से कुछ भी नहीं देख सकते।\n\n'
      'अगर आप ऐप हटाते हैं या फ़ोन खो जाता है, तो कैटलॉग भी चला जाएगा। हम उसे वापस नहीं ला सकते।\n\n'
      'ऐप में Google के विज्ञापन दिखते हैं। इसके लिए Google आपके फ़ोन की विज्ञापन ID और '
      'मोटी-मोटी लोकेशन जैसी जानकारी लेता है। आपकी दुकान और सामान की जानकारी उन्हें कभी नहीं भेजी जाती।\n\n'
      'फ़ोटो का बैकग्राउंड इसी फ़ोन में Google के एक टूल से साफ़ होता है। वह टूल अपने काम के बारे में '
      'तकनीकी जानकारी Google को भेज सकता है। आपकी फ़ोटो नहीं भेजी जातीं।',
  'share_catalog': 'कैटलॉग भेजें',
  'making_catalog': 'आपका कैटलॉग बन रहा है',
  'catalog_empty': 'कैटलॉग बनाने के लिए सामान जोड़ें',
  'catalog_failed': 'कैटलॉग नहीं बन पाया।',
  'share_failed': 'कैटलॉग नहीं भेज पाए। फिर से कोशिश करें।',
  'try_again': 'फिर से कोशिश करें',
};
