import '../l10n/app_locale.dart';

/// Centralised app copy in Bangla + English. Every constant is a getter
/// so the picked language flips across the whole app when the user
/// toggles the language switcher in the drawer. Each getter returns the
/// active-locale string by reading [AppLocale.current] — no BuildContext
/// needed at call sites.
///
/// Inline hardcoded Bangla strings elsewhere in the codebase will stay
/// Bangla-only until migrated here. The supervisor can scan the file to
/// see every piece of user-facing copy at a glance in both languages.
class S {
  S._();

  static bool get _en => AppLocale.current == AppLocale.en;

  /// Shorthand — returns [bn] when the app is in Bangla, [en] in English.
  static String _t(String bn, String en) => _en ? en : bn;

  // App brand
  static const String appName = 'ShuddhoMullo';
  static String get appTagline =>
      _t('ন্যায্য মূল্য — কৃষকের অধিকার', 'Fair price — the farmer\'s right');

  // Roles
  static String get roleFarmer => _t('কৃষক', 'Farmer');
  static String get roleBuyer => _t('ব্যবসায়ী / ক্রেতা', 'Trader / Buyer');
  static String get roleAdmin => _t('অ্যাডমিন', 'Admin');

  // Common actions
  static String get signUp => _t('নিবন্ধন', 'Sign up');
  static String get signIn => _t('সাইন ইন', 'Sign in');
  static String get signOut => _t('সাইন আউট', 'Sign out');
  static String get save => _t('সংরক্ষণ', 'Save');
  static String get cancel => _t('বাতিল', 'Cancel');
  static String get edit => _t('সম্পাদনা', 'Edit');
  static String get delete => _t('মুছুন', 'Delete');
  static String get next => _t('পরবর্তী', 'Next');
  static String get back => _t('পেছনে', 'Back');
  static String get ok => _t('ঠিক আছে', 'OK');
  static String get viewAll => _t('সব দেখুন', 'View all');

  // Navigation — farmer
  static String get tabHome => _t('হোম', 'Home');
  static String get tabPrice => _t('মূল্য', 'Price');
  static String get tabOrders => _t('অর্ডার', 'Orders');
  static String get tabProfile => _t('প্রোফাইল', 'Profile');
  static String get tabTrips => _t('ট্রিপ', 'Trips');
  static String get tabMarket => _t('বাজার', 'Market');

  // Dashboards
  static String get welcome => _t('স্বাগতম', 'Welcome');
  static String get todaysFairPrice =>
      _t('আজকের ন্যায্য মূল্য', "Today's fair price");
  static String get estimatedProfit => _t('আনুমানিক লাভ', 'Estimated profit');
  static String get waitingOrders => _t('অপেক্ষমাণ অর্ডার', 'Pending orders');
  static String get myActiveCrops => _t('আমার সক্রিয় ফসল', 'My active crops');
  static String get activeOrders => _t('সক্রিয় অর্ডার', 'Active orders');
  static String get todaysTasks => _t('আজকের কার্যক্রম', "Today's tasks");
  static String get todaysIncome => _t('আজকের আয়', "Today's income");
  static String get todaysOrders => _t('আজকের অর্ডার', "Today's orders");
  static String get inTransport => _t('পরিবহনে', 'In transit');
  static String get completed => _t('সম্পন্ন হয়েছে', 'Completed');

  // Crop form
  static String get addCrop => _t('নতুন ফসল যোগ করুন', 'Add new crop');
  static String get cropName => _t('ফসলের নাম', 'Crop name');
  static String get variety => _t('জাত', 'Variety');
  static String get landSize => _t('জমির পরিমাণ', 'Land size');
  static String get expectedYieldKg =>
      _t('প্রত্যাশিত ফলন (কেজি)', 'Expected yield (kg)');
  static String get quantity => _t('পরিমাণ', 'Quantity');
  static String get location => _t('অবস্থান', 'Location');

  // Cost form
  static String get addCost => _t('খরচ যোগ করুন', 'Add cost');
  static String get seedCost => _t('বীজের খরচ', 'Seed cost');
  static String get fertilizerCost => _t('সারের খরচ', 'Fertilizer cost');
  static String get laborCost => _t('শ্রমিক খরচ', 'Labour cost');
  static String get transportCost => _t('পরিবহন খরচ', 'Transport cost');
  static String get otherCost => _t('অন্যান্য খরচ', 'Other cost');
  static String get totalCost => _t('মোট খরচ', 'Total cost');
  static String get costPerKg => _t('খরচ/কেজি', 'Cost/kg');

  // Pricing
  static String get fairPrice =>
      _t('ShuddhoMullo ন্যায্য মূল্য', 'ShuddhoMullo fair price');
  static String get marketPrice =>
      _t('আজকের বাজার মূল্য', "Today's market price");
  static String get myCostPerKg => _t('আমার খরচ প্রতি কেজি', 'My cost per kg');
  static String get profitCalc => _t('লাভের হিসাব', 'Profit breakdown');
  static String get sellNow => _t('এখনই বিক্রয় করুন', 'Sell now');
  static String get setPriceAlert =>
      _t('মূল্য সতর্কতা সেট করুন', 'Set price alert');
  static String get cancelPriceAlert =>
      _t('মূল্য সতর্কতা বাতিল করুন', 'Cancel price alert');
  static String get profitPerKg => _t('প্রতি কেজি লাভ', 'Profit per kg');
  static String get totalYield => _t('মোট ফলন', 'Total yield');
  static String get totalProfit => _t('মোট লাভ', 'Total profit');

  // Orders
  static String get orderStatusPending => _t('অপেক্ষমাণ', 'Pending');
  static String get orderStatusDiscussion => _t('আলোচনা চলছে', 'In discussion');
  static String get orderStatusAccepted => _t('নিশ্চিত', 'Confirmed');
  static String get orderStatusRejected => _t('প্রত্যাখ্যাত', 'Rejected');
  static String get orderStatusPickup => _t('পিক-আপ', 'Pickup');
  static String get orderStatusTransport => _t('পরিবহনে', 'In transit');
  static String get orderStatusCompleted => _t('সম্পন্ন', 'Completed');
  static String get accept => _t('গ্রহণ করুন', 'Accept');
  static String get reject => _t('প্রত্যাখ্যান', 'Reject');
  static String get confirmPickup => _t('পিক-আপ নিশ্চিত', 'Confirm pickup');
  static String get confirmDelivery =>
      _t('ডেলিভার নিশ্চিত', 'Confirm delivery');
  static String get myOrders => _t('আমার অর্ডার', 'My orders');
  static String get orderList => _t('অর্ডার তালিকা', 'Orders');
  static String get newOffer => _t('নতুন অফার তৈরি করুন', 'Create new offer');
  static String get editOffer => _t('অফার সম্পাদনা করুন', 'Edit offer');
  static String get viewDetails => _t('বিস্তারিত দেখুন', 'View details');

  // Profile
  static String get paymentInfo => _t('পেমেন্ট তথ্য', 'Payment info');
  static String get settings => _t('সেটিংস', 'Settings');
  static String get farmInfo => _t('খামার তথ্য', 'Farm info');
  static String get village => _t('গ্রাম', 'Village');
  static String get union => _t('ইউনিয়ন', 'Union');
  static String get totalLand => _t('মোট জমি', 'Total land');
  static String get nidNumber => _t('NID নম্বর', 'NID number');
  static String get nidVerified => _t('যাচাইকৃত', 'Verified');
  static String get addBank => _t('ব্যাংক একাউন্ট', 'Bank account');
  static String get addAccount => _t('যোগ করুন', 'Add');
  static String get dailyPriceAlert =>
      _t('দৈনিক মূল্য সতর্কতা', 'Daily price alert');
  static String get newOfferAlert => _t('নতুন অফার সতর্কতা', 'New offer alert');
  static String get newOrderNotification =>
      _t('নতুন অর্ডার বিজ্ঞপ্তি', 'New order notification');
  static String get paymentNotification =>
      _t('পেমেন্ট বিজ্ঞপ্তি', 'Payment notification');
  static String get pickupReminder =>
      _t('পিক-আপ রিমাইন্ডার', 'Pickup reminder');
  static String get viewIncomeHistory =>
      _t('আয়ের ইতিহাস দেখুন', 'View income history');

  // Payment
  static String get paymentMethods => _t('পেমেন্ট পদ্ধতি', 'Payment methods');
  static String get payNow => _t('এখন পেমেন্ট করুন', 'Pay now');
  static String get processingPayment =>
      _t('পেমেন্ট প্রক্রিয়া চলছে...', 'Processing payment…');
  static String get paymentSuccess =>
      _t('পেমেন্ট সফল হয়েছে', 'Payment successful');
  static String get paymentFailed => _t('পেমেন্ট ব্যর্থ', 'Payment failed');
  static String get transactionId => _t('লেনদেন আইডি', 'Transaction ID');

  // Market
  static String get marketRates => _t('বাজার দর', 'Market rates');
  static String get todaysRates => _t('আজকের বাজার দর', "Today's rates");
  static String get localMarket => _t('স্থানীয় বাজার', 'Local market');
  static String get fairRate => _t('ন্যায্য দর', 'Fair rate');
  static String get averageMargin => _t('গড় মার্জিন', 'Average margin');
  static String get allCrops => _t('সব ফসল', 'All crops');
  static String get allAreas => _t('সব এলাকা', 'All areas');

  // Trips
  static String get todaysTrips => _t('আজকের ট্রিপ', "Today's trips");
  static String get transportPlan => _t('পরিবহন পরিকল্পনা', 'Transport plan');
  static String get startTrip => _t('ট্রিপ শুরু করুন', 'Start trip');
  static String get trackTrip => _t('ট্র্যাক করুন', 'Track');
  static String get trip => _t('ট্রিপ', 'Trip');
  static String get running => _t('চলমান', 'Running');
  static String get notStarted => _t('শুরু হয়নি', 'Not started');

  // Search / filter
  static String get searchCrops => _t(
    'ফসল, কৃষক বা ক্রেতার নাম খুঁজুন...',
    'Search crops, farmers, buyers…',
  );
  static String get filter => _t('ফিল্টার করুন', 'Filter');
  static String get all => _t('সব', 'All');

  // Admin
  static String get adminDashboard =>
      _t('অ্যাডমিন ড্যাশবোর্ড', 'Admin dashboard');
  static String get allUsers => _t('সকল ব্যবহারকারী', 'All users');
  static String get allListings => _t('সকল লিস্টিং', 'All listings');
  static String get transactions => _t('লেনদেন', 'Transactions');
  static String get analytics => _t('অ্যানালিটিকস', 'Analytics');
  static String get totalFarmers => _t('মোট কৃষক', 'Total farmers');
  static String get totalBuyers => _t('মোট ক্রেতা', 'Total buyers');
  static String get totalOrders => _t('মোট অর্ডার', 'Total orders');
  static String get totalCrops => _t('মোট ফসল', 'Total crops');
  static String get blockUser => _t('ব্লক করুন', 'Block');
  static String get unblockUser => _t('আনব্লক করুন', 'Unblock');

  // Notifications
  static String get notifications => _t('বিজ্ঞপ্তি', 'Notifications');
  static String get noNotifications =>
      _t('এখনো কোনো বিজ্ঞপ্তি নেই', 'No notifications yet');

  // Errors / feedback
  static String get somethingWrong =>
      _t('কিছু একটা ভুল হয়েছে', 'Something went wrong');
  static String get noData => _t('কোনো তথ্য নেই', 'No data');

  // Language switcher
  static String get language => _t('ভাষা', 'Language');
  static String get chooseLanguage => _t('ভাষা বাছাই করুন', 'Choose language');
}
