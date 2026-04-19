import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_numerals.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/l10n/app_locale.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/editable_avatar.dart';
import '../../../core/widgets/nid_image_viewer.dart';
import '../../../core/widgets/sign_out_confirm.dart';
import '../../../data/models/user_profile.dart';
import '../../../data/services/providers.dart';
import '../../../data/services/settings_service.dart';
import '../../auth/providers/auth_controller.dart';

/// Farmer profile — big dark-green header card with avatar, village/union
/// chips, then farm info, payment methods, settings toggles, and logout.
class FarmerProfileScreen extends ConsumerStatefulWidget {
  const FarmerProfileScreen({super.key});

  @override
  ConsumerState<FarmerProfileScreen> createState() =>
      _FarmerProfileScreenState();
}

class _FarmerProfileScreenState extends ConsumerState<FarmerProfileScreen> {
  bool _dailyAlert = true;
  bool _offerAlert = true;

  @override
  void initState() {
    super.initState();
    // Hydrate toggles from SharedPreferences once it's ready. We read
    // lazily via `ref.read` so this doesn't re-fire on every rebuild; the
    // FutureProvider caches the service instance for the lifetime of the
    // app, so subsequent reads after the first resolve are synchronous.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final service = await ref.read(settingsServiceProvider.future);
      if (!mounted) return;
      setState(() {
        _dailyAlert = service.getBool(kDailyAlert, defaultValue: true);
        _offerAlert = service.getBool(kOfferAlert, defaultValue: true);
      });
    });
  }

  Future<void> _persistBool(String key, bool value) async {
    final service = await ref.read(settingsServiceProvider.future);
    await service.setBool(key, value);
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(currentUserProvider).valueOrNull;
    if (me == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return AppScaffold(
      title: tr('প্রোফাইল', 'Profile'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Dark-green hero card with avatar + village/union
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    EditableAvatar(
                      uid: me.uid,
                      photoUrl: me.profilePhotoUrl,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            me.name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            me.phone,
                            style: const TextStyle(color: Colors.white70),
                          ),
                          const SizedBox(height: 8),
                          if (me.nidVerified)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: AppColors.accentLight,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.verified,
                                      color: Colors.white, size: 14),
                                  SizedBox(width: 4),
                                  Text(
                                    'NID ${S.nidVerified}',
                                    style: TextStyle(color: Colors.white),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _InfoChip(
                        label: S.village,
                        value: me.village,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _InfoChip(
                        label: S.union,
                        value: me.union,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _Card(
            title: S.farmInfo,
            action: InkWell(
              onTap: () => context.push('/edit-profile'),
              child: Text(S.edit,
                  style: TextStyle(
                      color: AppColors.accent, fontWeight: FontWeight.w700)),
            ),
            children: [
              _Row(
                label: S.totalLand,
                value: me.totalLandAcres != null
                    ? Bn.acres(me.totalLandAcres!)
                    : tr('যোগ করুন', 'Add'),
              ),
              const Divider(),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Expanded(child: Text(S.nidNumber)),
                    if (me.nidImageUrl != null) ...[
                      NidImageThumbnail(imageUrl: me.nidImageUrl!),
                      const SizedBox(width: 10),
                    ],
                    Text(
                      me.nidNumber != null && me.nidNumber!.isNotEmpty
                          ? Bn.d(me.nidNumber!)
                          : tr('যোগ করুন', 'Add'),
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: me.nidNumber != null
                            ? AppColors.textPrimary
                            : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(),
              Row(
                children: [
                  Expanded(child: Text(tr('NID যাচাই', 'NID verification'))),
                  _NidStatusChip(
                    status: me.nidStatus,
                    onTap: () => context.push('/nid-verification'),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          _Card(
            title: S.paymentInfo,
            action: InkWell(
              onTap: () => context.push('/edit-profile'),
              child: Text(S.edit,
                  style: TextStyle(
                      color: AppColors.accent, fontWeight: FontWeight.w700)),
            ),
            children: [
              _PaymentRow(
                icon: Icons.phone_android,
                iconBg: AppColors.bkashBg,
                iconColor: AppColors.bkashPink,
                title: tr('বিকাশ', 'bKash'),
                subtitle: me.bkashNumber != null && me.bkashNumber!.isNotEmpty
                    ? Bn.d(me.bkashNumber!)
                    : tr('যোগ করুন', 'Add'),
                verified: me.bkashNumber != null,
              ),
              const Divider(),
              _PaymentRow(
                icon: Icons.phone_android,
                iconBg: AppColors.nagadBg,
                iconColor: AppColors.nagadOrange,
                title: tr('নগদ', 'Nagad'),
                subtitle: me.nagadNumber != null && me.nagadNumber!.isNotEmpty
                    ? Bn.d(me.nagadNumber!)
                    : tr('যোগ করুন', 'Add'),
                verified: me.nagadNumber != null,
              ),
              const Divider(),
              _PaymentRow(
                icon: Icons.account_balance_outlined,
                iconBg: AppColors.bankBg,
                iconColor: AppColors.bankBlue,
                title: S.addBank,
                subtitle: S.addAccount,
                verified: false,
                addMode: true,
              ),
            ],
          ),
          const SizedBox(height: 16),
          _Card(
            title: S.settings,
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeColor: AppColors.accent,
                secondary: const Icon(Icons.notifications_active_outlined,
                    color: AppColors.accent),
                title: Text(S.dailyPriceAlert),
                value: _dailyAlert,
                onChanged: (v) {
                  setState(() => _dailyAlert = v);
                  _persistBool(kDailyAlert, v);
                },
              ),
              const Divider(),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeColor: AppColors.accent,
                secondary: const Icon(Icons.handshake_outlined,
                    color: AppColors.accent),
                title: Text(S.newOfferAlert),
                value: _offerAlert,
                onChanged: (v) {
                  setState(() => _offerAlert = v);
                  _persistBool(kOfferAlert, v);
                },
              ),
            ],
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => context.push('/income-history'),
            icon: const Icon(Icons.show_chart),
            label: Text(S.viewIncomeHistory),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () async {
              if (!await confirmSignOut(context)) return;
              await ref.read(authControllerProvider.notifier).signOut();
              if (context.mounted) context.go('/role');
            },
            icon: const Icon(Icons.logout, color: AppColors.error),
            label: Text(
              S.signOut,
              style: TextStyle(color: AppColors.error),
            ),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AppColors.error),
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 4),
          Text(
            value.isEmpty ? '—' : value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.title, required this.children, this.action});
  final String title;
  final List<Widget> children;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              if (action != null) action!,
            ],
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

class _PaymentRow extends StatelessWidget {
  const _PaymentRow({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.verified,
    this.addMode = false,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool verified;
  final bool addMode;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: Icon(icon, color: iconColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 15)),
                Text(subtitle,
                    style: const TextStyle(
                        color: AppColors.textSecondary, fontSize: 13)),
              ],
            ),
          ),
          if (addMode)
            const Icon(Icons.add_circle, color: AppColors.accent)
          else if (verified)
            const Icon(Icons.check_circle, color: AppColors.success)
          else
            const SizedBox.shrink(),
        ],
      ),
    );
  }
}

/// Right-aligned chip in the Farm Info card's NID row. Displays the
/// verified ✓ badge when verified, or a clickable
/// "যাচাইকরণ শুরু করুন" / "পর্যালোচনাধীন" button that deep-links into the
/// upload flow.
class _NidStatusChip extends StatelessWidget {
  const _NidStatusChip({required this.status, required this.onTap});
  final NidStatus status;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    if (status == NidStatus.verified) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.accentBg,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          '${S.nidVerified} ✓',
          style: TextStyle(
            color: AppColors.accent,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
    }
    final isPending = status == NidStatus.pending;
    final bg = isPending ? const Color(0xFFFFF4E0) : AppColors.accentBg;
    final fg = isPending ? const Color(0xFFB8780C) : AppColors.accent;
    final label = isPending
        ? tr('পর্যালোচনাধীন', 'Under review')
        : tr('যাচাইকরণ শুরু করুন', 'Start verification');
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(color: fg, fontWeight: FontWeight.w700),
            ),
            const SizedBox(width: 4),
            Icon(Icons.chevron_right, size: 16, color: fg),
          ],
        ),
      ),
    );
  }
}
