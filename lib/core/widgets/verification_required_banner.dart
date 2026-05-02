import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../l10n/app_locale.dart';
import '../theme/app_colors.dart';
import 'organic_button.dart';
import '../../data/models/user_profile.dart';
import '../../data/services/providers.dart';

/// Whether this user may list crops / place orders / create trips / rate
/// other users. Admins are implicitly verified; everyone else must have
/// `nidVerified == true` (admin has approved their uploaded NID).
bool isFullyVerified(UserProfile? me) {
  if (me == null) return false;
  return me.role == UserRole.admin || me.nidVerified;
}

/// Orange warning card shown at the top of forms that require NID
/// verification (add-crop, sell-crop, crop-detail order, add-trip,
/// rate-order). Renders nothing when the signed-in user is already
/// verified. Taps on "Verify now" deep-link to the NID flow.
///
/// Copy swaps based on whether the user has already uploaded their NID
/// — pending users get a "under review" message instead of being told
/// to upload again.
class VerificationRequiredBanner extends ConsumerWidget {
  const VerificationRequiredBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(currentUserProvider).valueOrNull;
    if (isFullyVerified(me)) return const SizedBox.shrink();

    final status = me?.nidStatus ?? NidStatus.notSubmitted;
    final pending = status == NidStatus.pending;

    return Container(
      padding: const EdgeInsets.all(14),
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3E0),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.orange.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.warning_amber_rounded, color: Colors.orange),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  pending
                      ? tr('NID যাচাইয়ের অপেক্ষায়',
                          'NID verification pending')
                      : tr('যাচাই করা প্রয়োজন',
                          'Verification required'),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            pending
                ? tr(
                    'আপনার NID অ্যাডমিনের পর্যালোচনার জন্য জমা দেওয়া হয়েছে। অনুমোদনের পর আপনি এই কাজটি করতে পারবেন।',
                    'Your NID is under admin review. You will be able to perform this action once it is approved.',
                  )
                : tr(
                    'এই কাজটি করার আগে আপনাকে NID আপলোড করে যাচাই করতে হবে।',
                    'You must upload and verify your NID before you can do this.',
                  ),
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: OrganicButton(
              icon: Icons.verified_user_outlined,
              label: pending
                  ? tr('অবস্থা দেখুন', 'View status')
                  : tr('এখনই যাচাই করুন', 'Verify now'),
              variant: OrganicButtonVariant.secondary,
              size: OrganicButtonSize.medium,
              onPressed: () => context.push('/nid-verification'),
            ),
          ),
        ],
      ),
    );
  }
}
