import 'package:flutter/material.dart';

/// ShuddhoMullo brand palette — extracted from the thesis presentation and UI mockups.
/// Dark-green primary with cream surface and accent green used for CTAs.
class AppColors {
  AppColors._();

  // Brand
  static const primary = Color(0xFF1B4332);        // dark forest green (AppBars, headers)
  static const primaryDark = Color(0xFF0F2F22);    // bottom of gradient cards
  static const accent = Color(0xFF2E7D5B);         // primary CTA / "sell now"
  static const accentLight = Color(0xFF30A46C);    // bright green (sell buttons)
  static const accentBg = Color(0xFFE8F5EE);       // mint-green card background

  // Surfaces
  static const background = Color(0xFFF9F9F5);     // cream screen background
  static const surface = Colors.white;
  static const divider = Color(0xFFE5E5E0);
  static const border = Color(0xFFE0E0D8);

  // Status (from mockup order cards: yellow = pending, orange = discussion/pickup,
  // blue = in transport, green = confirmed/done, red = reject)
  static const statusPending = Color(0xFFF4CF6A);
  static const statusPendingBg = Color(0xFFFFF5D8);
  static const statusDiscussion = Color(0xFFE8A54D);
  static const statusDiscussionBg = Color(0xFFFFEFD6);
  static const statusPickup = Color(0xFFFFA94D);
  static const statusPickupBg = Color(0xFFFFE3C7);
  static const statusTransport = Color(0xFF4F9DF7);
  static const statusTransportBg = Color(0xFFDDE9FB);
  static const statusCompleted = Color(0xFF2F9E44);
  static const statusCompletedBg = Color(0xFFD3F0DB);
  static const statusRejected = Color(0xFFF55C47);
  static const statusRejectedBg = Color(0xFFFCDDD7);

  // Info accents for stat cards
  static const statBlue = Color(0xFF4F9DF7);
  static const statBlueBg = Color(0xFFDDE9FB);
  static const statOrange = Color(0xFFFF8A3D);
  static const statOrangeBg = Color(0xFFFFE3C7);
  static const statPurple = Color(0xFF9A6BE8);
  static const statPurpleBg = Color(0xFFEFE4FB);
  static const statGreen = Color(0xFF2F9E44);
  static const statGreenBg = Color(0xFFD3F0DB);

  // Payment branding
  static const bkashPink = Color(0xFFE2146C);
  static const bkashBg = Color(0xFFFDE3EE);
  static const nagadOrange = Color(0xFFF57C1F);
  static const nagadBg = Color(0xFFFFE7D1);
  static const bankBlue = Color(0xFF2E63B8);
  static const bankBg = Color(0xFFDCE8FA);

  // Text
  static const textPrimary = Color(0xFF1B2A22);
  static const textSecondary = Color(0xFF6B7A72);
  static const textMuted = Color(0xFF9AA69F);
  static const textOnPrimary = Colors.white;

  // Semantic
  static const success = Color(0xFF2F9E44);
  static const warning = Color(0xFFE8A54D);
  static const error = Color(0xFFF55C47);
  static const info = Color(0xFF4F9DF7);
}
