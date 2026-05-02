import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_numerals.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/l10n/app_locale.dart';
import '../../../core/widgets/app_drawer.dart';
import '../../../core/widgets/editable_avatar.dart';
import '../../../core/widgets/nid_image_viewer.dart';
import '../../../core/widgets/notification_bell.dart';
import '../../../core/widgets/responsive_body.dart';
import '../../../core/widgets/sign_out_confirm.dart';
import '../../../core/widgets/web_header.dart';
import '../../../data/services/providers.dart';
import '../../../data/services/settings_service.dart';
import '../../auth/providers/auth_controller.dart';

/// Buyer (ব্যবসায়ী) profile — hero card with avatar, name, role label,
/// NID badge, and the three-metric strip (total orders / rating / success
/// %) pulled from the UserProfile demo stats.
class BuyerProfileScreen extends ConsumerStatefulWidget {
  const BuyerProfileScreen({super.key});

  @override
  ConsumerState<BuyerProfileScreen> createState() =>
      _BuyerProfileScreenState();
}

class _BuyerProfileScreenState extends ConsumerState<BuyerProfileScreen> {
  bool _newOrder = true;
  bool _payment = true;
  bool _pickup = true;

  @override
  void initState() {
    super.initState();
    // Hydrate toggles from SharedPreferences once it's ready. The
    // FutureProvider caches the SettingsService after the first resolve,
    // so later `ref.read`s from the onChanged callbacks are near-instant.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final service = await ref.read(settingsServiceProvider.future);
      if (!mounted) return;
      setState(() {
        _newOrder = service.getBool(kNewOrder, defaultValue: true);
        _payment = service.getBool(kPaymentAlert, defaultValue: true);
        _pickup = service.getBool(kPickupReminder, defaultValue: true);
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
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      drawer: const AppDrawer(),
      body: SafeArea(
        child: ResponsiveBody(
          child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (!isWebHeaderActive(context)) ...[
              Row(
                children: [
                  Builder(
                    builder: (ctx) => IconButton(
                      icon: const Icon(Icons.menu),
                      onPressed: () => Scaffold.of(ctx).openDrawer(),
                    ),
                  ),
                  const Spacer(),
                  Column(
                    children: [
                      Text(S.appName,
                          style: TextStyle(
                            color: AppColors.accent,
                            fontWeight: FontWeight.w800,
                          )),
                      Text(S.roleBuyer,
                          style:
                              TextStyle(color: AppColors.textSecondary)),
                    ],
                  ),
                  const Spacer(),
                  const NotificationBell(),
                ],
              ),
              const SizedBox(height: 8),
            ],
            Text(
              tr('প্রোফাইল ও সেটিংস', 'Profile & settings'),
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.accentLight,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      EditableAvatar(
                        uid: me.uid,
                        photoUrl: me.profilePhotoUrl,
                        placeholderColor: AppColors.accent,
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
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              S.roleBuyer,
                              style: TextStyle(color: Colors.white70),
                            ),
                            const SizedBox(height: 8),
                            _BuyerNidBadge(
                              verified: me.nidVerified,
                              onTap: me.nidVerified
                                  ? null
                                  : () => context.push('/nid-verification'),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: S.edit,
                        icon: const Icon(Icons.edit, color: Colors.white),
                        onPressed: () => context.push('/edit-profile'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      // Real values only — the previous hardcoded demo
                      // fallbacks (156 / 4.8 / 95%) were misleading for
                      // a freshly-signed-up buyer and inflated the demo.
                      Expanded(
                        child: _BigStat(
                          value: Bn.d(me.totalOrders),
                          label: tr('মোট অর্ডার', 'Total orders'),
                        ),
                      ),
                      Expanded(
                        child: _BigStat(
                          value: Bn.d(me.rating.toStringAsFixed(1)),
                          label: tr('রেটিং', 'Rating'),
                        ),
                      ),
                      Expanded(
                        child: _BigStat(
                          value: '${Bn.d(me.successRate)}%',
                          label: tr('সফলতা', 'Success'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (me.nidNumber != null || me.nidImageUrl != null) ...[
              const SizedBox(height: 16),
              _Card(
                title: tr('প্রোফাইল তথ্য', 'Profile information'),
                children: [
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
                          Bn.d(me.nidNumber ?? '—'),
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 16),
            _Card(
              title: S.paymentInfo,
              children: [
                _PaymentRow(
                  title: 'bKash',
                  subtitle: Bn.d(me.bkashNumber ?? '+৮৮০১৭১২৩৪৫৬৭৮'),
                  iconBg: AppColors.bkashBg,
                  iconColor: AppColors.bkashPink,
                  onEdit: () => context.push('/edit-profile'),
                ),
                const Divider(),
                _PaymentRow(
                  title: 'Nagad',
                  subtitle: Bn.d(me.nagadNumber ?? '+৮৮০১৮১২৩৪৫৬৭৮'),
                  iconBg: AppColors.nagadBg,
                  iconColor: AppColors.nagadOrange,
                  onEdit: () => context.push('/edit-profile'),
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
                  title: Text(S.newOrderNotification),
                  value: _newOrder,
                  onChanged: (v) {
                    setState(() => _newOrder = v);
                    _persistBool(kNewOrder, v);
                  },
                ),
                const Divider(),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeColor: AppColors.accent,
                  secondary: const SizedBox(
                    width: 24,
                    height: 24,
                    child: Center(
                      child: Text(
                        '৳',
                        style: TextStyle(
                          color: AppColors.accent,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          height: 1,
                        ),
                      ),
                    ),
                  ),
                  title: Text(S.paymentNotification),
                  value: _payment,
                  onChanged: (v) {
                    setState(() => _payment = v);
                    _persistBool(kPaymentAlert, v);
                  },
                ),
                const Divider(),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeColor: AppColors.accent,
                  secondary: const Icon(Icons.access_time,
                      color: AppColors.accent),
                  title: Text(S.pickupReminder),
                  value: _pickup,
                  onChanged: (v) {
                    setState(() => _pickup = v);
                    _persistBool(kPickupReminder, v);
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
        ),
      ),
    );
  }
}

class _BigStat extends StatelessWidget {
  const _BigStat({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 28,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(label, style: const TextStyle(color: Colors.white)),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.title, required this.children});
  final String title;
  final List<Widget> children;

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
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }
}

class _PaymentRow extends StatelessWidget {
  const _PaymentRow({
    required this.title,
    required this.subtitle,
    required this.iconBg,
    required this.iconColor,
    this.onEdit,
  });

  final String title;
  final String subtitle;
  final Color iconBg;
  final Color iconColor;
  final VoidCallback? onEdit;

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
            child: Icon(Icons.phone_android, color: iconColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(subtitle,
                    style: const TextStyle(
                        color: AppColors.textSecondary, fontSize: 13)),
              ],
            ),
          ),
          InkWell(
            onTap: onEdit,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Text(S.edit,
                  style: TextStyle(
                      color: AppColors.accent, fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }
}

/// Small pill shown on the buyer hero card reflecting NID state. When not
/// verified, becomes a tap target that deep-links to the verification
/// screen; when verified, renders as a plain badge.
class _BuyerNidBadge extends StatelessWidget {
  const _BuyerNidBadge({required this.verified, this.onTap});
  final bool verified;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final label = verified
        ? 'NID ${S.nidVerified}'
        : tr('NID অযাচাইকৃত', 'NID not verified');
    final badge = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.verified, color: Colors.white, size: 16),
        const SizedBox(width: 4),
        // Flexible so the longer English label ("NID not verified")
        // can ellipsise inside the tight 144 px constraint imposed
        // by the hero panel instead of overflowing the row.
        Flexible(
          child: Text(
            label,
            style: const TextStyle(color: Colors.white),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            softWrap: false,
          ),
        ),
        if (!verified) ...[
          const SizedBox(width: 4),
          const Icon(Icons.chevron_right, color: Colors.white, size: 16),
        ],
      ],
    );
    if (onTap == null) return badge;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: badge,
      ),
    );
  }
}
