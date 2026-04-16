/// Centralised Bangla/English strings used throughout the app.
/// Kept in a single file so the supervisor can see all copy in one place.
class S {
  S._();

  // App brand
  static const appName = 'ShuddhoMullo';
  static const appTagline = 'ন্যায্য মূল্য — কৃষকের অধিকার';

  // Roles
  static const roleFarmer = 'কৃষক';
  static const roleBuyer = 'মধ্যস্থতাকারী / ক্রেতা';
  static const roleAdmin = 'অ্যাডমিন';

  // Common actions
  static const signUp = 'নিবন্ধন';
  static const signIn = 'লগইন';
  static const signOut = 'লগ আউট';
  static const save = 'সংরক্ষণ';
  static const cancel = 'বাতিল';
  static const edit = 'সম্পাদনা';
  static const delete = 'মুছুন';
  static const next = 'পরবর্তী';
  static const back = 'পেছনে';
  static const ok = 'ঠিক আছে';
  static const viewAll = 'সব দেখুন';

  // Navigation — farmer
  static const tabHome = 'হোম';
  static const tabPrice = 'মূল্য';
  static const tabOrders = 'অর্ডার';
  static const tabProfile = 'প্রোফাইল';
  static const tabTrips = 'ট্রিপ';
  static const tabMarket = 'বাজার';

  // Dashboards
  static const welcome = 'স্বাগতম';
  static const todaysFairPrice = 'আজকের ন্যায্য মূল্য';
  static const estimatedProfit = 'আনুমানিক লাভ';
  static const waitingOrders = 'অপেক্ষমাণ অর্ডার';
  static const myActiveCrops = 'আমার সক্রিয় ফসল';
  static const activeOrders = 'সক্রিয় অর্ডার';
  static const todaysTasks = 'আজকের কার্যক্রম';
  static const todaysIncome = 'আজকের আয়';
  static const todaysOrders = 'আজকের অর্ডার';
  static const inTransport = 'পরিবহনে';
  static const completed = 'সম্পন্ন হয়েছে';

  // Crop form
  static const addCrop = 'নতুন ফসল যোগ করুন';
  static const cropName = 'ফসলের নাম';
  static const variety = 'জাত';
  static const landSize = 'জমির পরিমাণ (একর)';
  static const expectedYieldKg = 'প্রত্যাশিত ফলন (কেজি)';
  static const quantity = 'পরিমাণ';
  static const location = 'অবস্থান';

  // Cost form
  static const addCost = 'খরচ যোগ করুন';
  static const seedCost = 'বীজের খরচ';
  static const fertilizerCost = 'সারের খরচ';
  static const laborCost = 'শ্রমিক খরচ';
  static const transportCost = 'পরিবহন খরচ';
  static const otherCost = 'অন্যান্য খরচ';
  static const totalCost = 'মোট খরচ';
  static const costPerKg = 'খরচ/কেজি';

  // Pricing
  static const fairPrice = 'ShuddhoMullo ন্যায্য মূল্য';
  static const marketPrice = 'আজকের বাজার মূল্য';
  static const myCostPerKg = 'আমার খরচ প্রতি কেজি';
  static const profitCalc = 'লাভের হিসাব';
  static const sellNow = 'এখনই বিক্রয় করুন';
  static const setPriceAlert = 'মূল্য সতর্কতা সেট করুন';
  static const profitPerKg = 'প্রতি কেজি লাভ';
  static const totalYield = 'মোট ফলন';
  static const totalProfit = 'মোট লাভ';

  // Orders
  static const orderStatusPending = 'অপেক্ষমাণ';
  static const orderStatusDiscussion = 'আলোচনা চলছে';
  static const orderStatusAccepted = 'নিশ্চিত';
  static const orderStatusRejected = 'প্রত্যাখ্যাত';
  static const orderStatusPickup = 'পিক-আপ';
  static const orderStatusTransport = 'পরিবহনে';
  static const orderStatusCompleted = 'সম্পন্ন';
  static const accept = 'গ্রহণ করুন';
  static const reject = 'প্রত্যাখ্যান';
  static const confirmPickup = 'পিক-আপ নিশ্চিত';
  static const confirmDelivery = 'ডেলিভার নিশ্চিত';
  static const myOrders = 'আমার অর্ডার';
  static const orderList = 'অর্ডার তালিকা';
  static const newOffer = 'নতুন অফার তৈরি করুন';
  static const editOffer = 'অফার সম্পাদনা করুন';
  static const viewDetails = 'বিস্তারিত দেখুন';

  // Profile
  static const paymentInfo = 'পেমেন্ট তথ্য';
  static const settings = 'সেটিংস';
  static const farmInfo = 'খামার তথ্য';
  static const village = 'গ্রাম';
  static const union = 'ইউনিয়ন';
  static const totalLand = 'মোট জমি';
  static const nidNumber = 'NID নম্বর';
  static const nidVerified = 'যাচাইকৃত';
  static const addBank = 'ব্যাংক একাউন্ট';
  static const addAccount = 'যোগ করুন';
  static const dailyPriceAlert = 'দৈনিক মূল্য সতর্কতা';
  static const newOfferAlert = 'নতুন অফার সতর্কতা';
  static const newOrderNotification = 'নতুন অর্ডার বিজ্ঞপ্তি';
  static const paymentNotification = 'পেমেন্ট বিজ্ঞপ্তি';
  static const pickupReminder = 'পিক-আপ রিমাইন্ডার';
  static const viewIncomeHistory = 'আয়ের ইতিহাস দেখুন';

  // Payment
  static const paymentMethods = 'পেমেন্ট পদ্ধতি';
  static const payNow = 'এখন পেমেন্ট করুন';
  static const processingPayment = 'পেমেন্ট প্রক্রিয়া চলছে...';
  static const paymentSuccess = 'পেমেন্ট সফল হয়েছে';
  static const paymentFailed = 'পেমেন্ট ব্যর্থ';
  static const transactionId = 'লেনদেন আইডি';

  // Market
  static const marketRates = 'বাজার দর';
  static const todaysRates = 'আজকের বাজার দর';
  static const localMarket = 'স্থানীয় বাজার';
  static const fairRate = 'ন্যায্য দর';
  static const averageMargin = 'গড় মার্জিন';
  static const allCrops = 'সব ফসল';
  static const allAreas = 'সব এলাকা';

  // Trips
  static const todaysTrips = 'আজকের ট্রিপ';
  static const transportPlan = 'পরিবহন পরিকল্পনা';
  static const startTrip = 'ট্রিপ শুরু করুন';
  static const trackTrip = 'ট্র্যাক করুন';
  static const trip = 'ট্রিপ';
  static const running = 'চলমান';
  static const notStarted = 'শুরু হয়নি';

  // Search / filter
  static const searchCrops = 'ফসল, কৃষক বা ক্রেতার নাম খুঁজুন...';
  static const filter = 'ফিল্টার করুন';
  static const all = 'সব';

  // Admin
  static const adminDashboard = 'অ্যাডমিন ড্যাশবোর্ড';
  static const allUsers = 'সকল ব্যবহারকারী';
  static const allListings = 'সকল লিস্টিং';
  static const transactions = 'লেনদেন';
  static const analytics = 'অ্যানালিটিকস';
  static const totalFarmers = 'মোট কৃষক';
  static const totalBuyers = 'মোট ক্রেতা';
  static const totalOrders = 'মোট অর্ডার';
  static const totalCrops = 'মোট ফসল';
  static const blockUser = 'ব্লক করুন';
  static const unblockUser = 'আনব্লক করুন';

  // Notifications
  static const notifications = 'বিজ্ঞপ্তি';
  static const noNotifications = 'এখনো কোনো বিজ্ঞপ্তি নেই';

  // Errors / feedback
  static const somethingWrong = 'কিছু একটা ভুল হয়েছে';
  static const noData = 'কোনো তথ্য নেই';
}
