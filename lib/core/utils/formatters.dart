import 'bn_numerals.dart';

/// Relative-time strings in Bangla, matching mockups like "২ ঘণ্টা আগে", "৫ দিন আগে".
String timeAgoBn(DateTime ts) {
  final diff = DateTime.now().difference(ts);
  if (diff.inMinutes < 1) return 'এইমাত্র';
  if (diff.inMinutes < 60) return '${Bn.d(diff.inMinutes)} মিনিট আগে';
  if (diff.inHours < 24) return '${Bn.d(diff.inHours)} ঘণ্টা আগে';
  if (diff.inDays < 30) return '${Bn.d(diff.inDays)} দিন আগে';
  final months = (diff.inDays / 30).floor();
  return '${Bn.d(months)} মাস আগে';
}

/// Bangla month names used for explicit dates e.g. "৫ জানুয়ারি, ২০২৬".
const _bnMonths = [
  'জানুয়ারি',
  'ফেব্রুয়ারি',
  'মার্চ',
  'এপ্রিল',
  'মে',
  'জুন',
  'জুলাই',
  'আগস্ট',
  'সেপ্টেম্বর',
  'অক্টোবর',
  'নভেম্বর',
  'ডিসেম্বর',
];

String formatDateBn(DateTime d) =>
    '${Bn.d(d.day)} ${_bnMonths[d.month - 1]}, ${Bn.d(d.year)}';

/// 12-hour clock in Latin digits because that matches the mockups exactly
/// (e.g. "11:00 AM", "1:30 PM").
String formatTime12(DateTime d) {
  final h = d.hour == 0 ? 12 : (d.hour > 12 ? d.hour - 12 : d.hour);
  final m = d.minute.toString().padLeft(2, '0');
  final ampm = d.hour >= 12 ? 'PM' : 'AM';
  return '$h:$m $ampm';
}
