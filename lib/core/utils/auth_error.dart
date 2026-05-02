import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../l10n/app_locale.dart';

/// Maps a thrown [error] (typically from a FirebaseAuth call) to a clear
/// bilingual message the user can act on. Unknown codes fall through to a
/// generic message so we never silently swallow a new Firebase error.
///
/// The raw code + message are always echoed to `debugPrint` so the dev
/// console has the exact payload for triage even when the user snackbar
/// is high-level.
String authErrorMessage(Object error) {
  if (error is FirebaseAuthException) {
    debugPrint('[auth] code=${error.code} message=${error.message}');
    switch (error.code) {
      case 'invalid-credential':
      case 'invalid-login-credentials':
      case 'wrong-password':
      case 'user-not-found':
        return tr(
          'ভুল ইমেইল অথবা পাসওয়ার্ড',
          'Wrong email or password',
        );
      case 'invalid-email':
        return tr(
          'ইমেইল ঠিকানাটি সঠিক নয়',
          'The email address is not valid',
        );
      case 'missing-email':
        return tr(
          'দয়া করে ইমেইল ঠিকানা দিন',
          'Please enter an email address',
        );
      case 'user-disabled':
        return tr(
          'এই একাউন্টটি ব্লক করা হয়েছে। অ্যাডমিনের সাথে যোগাযোগ করুন।',
          'This account has been blocked. Please contact an admin.',
        );
      case 'too-many-requests':
        return tr(
          'একাধিক চেষ্টা করা হয়েছে। কিছুক্ষণ পর আবার চেষ্টা করুন।',
          'Too many attempts. Please try again in a moment.',
        );
      case 'network-request-failed':
        return tr(
          'ইন্টারনেট সংযোগে সমস্যা হচ্ছে। সংযোগ দেখে আবার চেষ্টা করুন।',
          'Internet connection problem. Check your connection and try again.',
        );
      case 'email-already-in-use':
        return tr(
          'এই ইমেইলে আগে থেকেই একাউন্ট আছে। সরাসরি সাইন ইন করুন।',
          'This email is already registered. Please sign in instead.',
        );
      case 'weak-password':
        return tr(
          'পাসওয়ার্ড খুব দুর্বল। কমপক্ষে ৬টি অক্ষর ব্যবহার করুন।',
          'Password is too weak. Use at least 6 characters.',
        );
      case 'operation-not-allowed':
        return tr(
          'এই সাইন ইন পদ্ধতি চালু নেই। অ্যাডমিনের সাথে যোগাযোগ করুন।',
          'This sign-in method is not enabled. Please contact an admin.',
        );
      case 'requires-recent-login':
        return tr(
          'নিরাপত্তার জন্য আবার সাইন ইন করুন।',
          'For security, please sign in again.',
        );
      case 'cancelled':
        // Google sign-in cancelled — caller usually suppresses this.
        return tr('সাইন ইন বাতিল করা হয়েছে', 'Sign-in cancelled');
      default:
        return error.message ??
            tr(
              'কিছু একটা ভুল হয়েছে। আবার চেষ্টা করুন।',
              'Something went wrong. Please try again.',
            );
    }
  }
  debugPrint('[auth] non-firebase error: $error');
  return tr(
    'কিছু একটা ভুল হয়েছে। আবার চেষ্টা করুন।',
    'Something went wrong. Please try again.',
  );
}
