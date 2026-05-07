import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_locale.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_numerals.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/phone_launcher.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/organic_button.dart';
import '../../../core/widgets/status_chip.dart';
import '../../../data/models/crop.dart';
import '../../../data/models/notification_item.dart';
import '../../../data/models/order.dart';
import '../../../data/models/user_profile.dart';
import '../../../data/models/rating.dart';
import '../../../data/services/providers.dart';
import '../../payment/presentation/payment_sheet.dart';
import '../providers/rating_providers.dart';

/// Shared purchase-order detail screen for both buyer and farmer.
///
/// Used by `/buyer/order/:orderId` and `/farmer/order/:orderId`. The screen
/// is a one-shot fetch (no live updates) because the key actions already
/// run off the watchXxx streams in the orders list — here we just show the
/// full record with call buttons + a timeline.
class OrderDetailScreen extends ConsumerWidget {
  const OrderDetailScreen({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppScaffold(
      title: tr('অর্ডার বিস্তারিত', 'Order Details'),
      // StreamBuilder over `watchOne` so the detail view stays live —
      // flipping paid: true via the payment sheet, or status changes
      // from the other party, refresh this screen without a pop/push.
      child: StreamBuilder<PurchaseOrder?>(
        stream: ref.watch(orderRepositoryProvider).watchOne(orderId),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting &&
              !snap.hasData) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 80),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          if (snap.hasError) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 80),
              child: Center(
                child: Text(
                  tr('ত্রুটি: ${snap.error}', 'Error: ${snap.error}'),
                  style: const TextStyle(color: AppColors.error),
                ),
              ),
            );
          }
          final order = snap.data;
          if (order == null) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 80),
              child: Center(
                child: Text(
                  tr('অর্ডার পাওয়া যায়নি', 'Order not found'),
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              ),
            );
          }
          return _OrderDetailBody(order: order);
        },
      ),
    );
  }
}

class _OrderDetailBody extends ConsumerWidget {
  const _OrderDetailBody({required this.order});

  final PurchaseOrder order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FutureBuilder<Crop?>(
      future: ref.read(cropRepositoryProvider).fetch(order.cropId),
      builder: (context, cropSnap) {
        final crop = cropSnap.data;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Status chip + created timestamp
            Row(
              children: [
                StatusChip(status: order.status),
                const Spacer(),
                Text(
                  '${formatDateBn(order.createdAt)} • ${formatTime12(order.createdAt)}',
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Role-aware order actions — accept/reject while pending,
            // farmer trip-control buttons later on, buyer's "received"
            // on transport. Mirrors the buttons on the list tiles so
            // deep-linking from a notification doesn't dead-end.
            _OrderActions(order: order),
            const SizedBox(height: 4),

            // Crop image (if any)
            if (crop?.imageUrl != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  height: 200,
                  color: AppColors.accentBg,
                  child: CachedNetworkImage(
                    imageUrl: crop!.imageUrl!,
                    fit: BoxFit.contain,
                    placeholder: (_, __) => Container(
                      color: AppColors.border,
                      alignment: Alignment.center,
                      child: const CircularProgressIndicator(),
                    ),
                    errorWidget: (_, __, ___) => const SizedBox.shrink(),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],

            // Crop header — name + variety
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.accentBg,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    order.cropName,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if ((crop?.variety ?? '').isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        crop!.variety,
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                  const SizedBox(height: 8),
                  Text(
                    tr(
                      '${Bn.kg(order.quantityKg)}  •  ${Bn.d(order.offeredPricePerKg.round())} টাকা/কেজি',
                      '${Bn.kg(order.quantityKg)}  •  ${Bn.d(order.offeredPricePerKg.round())} Taka/kg',
                    ),
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Farmer panel
            _PersonCard(
              roleLabel: tr('কৃষক', 'Farmer'),
              name: order.farmerName,
              phone: order.farmerPhone,
              location: order.farmerLocation,
            ),
            const SizedBox(height: 12),

            // Buyer panel
            _PersonCard(
              roleLabel: tr('ব্যবসায়ী / ক্রেতা', 'Trader / Buyer'),
              name: order.buyerName,
              phone: order.buyerPhone,
              location: order.buyerLocation,
            ),
            const SizedBox(height: 12),

            // Price summary: quantity × price = total
            _PriceSummary(order: order),
            const SizedBox(height: 12),

            // Delivery info
            _DeliveryCard(order: order),

            // Payment status (only if marked paid)
            if (order.paid) ...[
              const SizedBox(height: 12),
              _PaymentBadge(),
            ] else if (_canPay(order)) ...[
              const SizedBox(height: 12),
              _PayNowCta(order: order),
            ],

            // Admin settlement CTA — visible only to admins on a
            // completed + paid order whose farmer hasn't been paid
            // out yet. Tapping marks `farmerSettled: true` and
            // notifies the farmer that the platform has released
            // their share. Non-admin viewers never see this slot.
            if (order.status == OrderStatus.completed) ...[
              const SizedBox(height: 12),
              _AdminSettlementCta(order: order),
            ],

            // Rating CTA — only once the order reaches completed. The
            // widget itself decides whether to show the "Rate" button or
            // the "you've rated" line based on a cached hasRated lookup.
            if (order.status == OrderStatus.completed) ...[
              const SizedBox(height: 12),
              _RatingCta(order: order),
            ],

            const SizedBox(height: 20),

            // Timeline
            _StatusTimeline(status: order.status),
          ],
        );
      },
    );
  }
}

/// Payment is unlocked once the order leaves the negotiation stages. A
/// buyer typically settles at pickup, transport, or on completion — any
/// earlier and there's no goods to pay for; rejected orders never pay.
bool _canPay(PurchaseOrder order) {
  return !order.paid &&
      (order.status == OrderStatus.accepted ||
          order.status == OrderStatus.pickup ||
          order.status == OrderStatus.transport ||
          order.status == OrderStatus.completed);
}

// ── Pay-now CTA ────────────────────────────────────────────────────────────

/// Gated to the buyer side only — the farmer is the payee, not the payer.
/// Tap opens the bottom-sheet payment simulator; success writes a real
/// transaction doc to Firestore (visible on the income-history screen for
/// both parties) and flips `order.paid = true`.
class _PayNowCta extends ConsumerWidget {
  const _PayNowCta({required this.order});
  final PurchaseOrder order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(currentUserProvider).valueOrNull;
    if (me == null || me.uid != order.buyerId) {
      // Only the buyer pays. Farmers see the order without this button.
      return const SizedBox.shrink();
    }
    return OrganicButton(
      label:
          '${tr('এখন পেমেন্ট করুন', 'Pay now')} · ${Bn.taka(order.totalAmount)}',
      icon: Icons.payments_outlined,
      size: OrganicButtonSize.large,
      fullWidth: true,
      onPressed: () async {
        final tx = await showPaymentSheet(
          context,
          orderId: order.id,
          payerId: order.buyerId,
          payeeId: order.farmerId,
          amount: order.totalAmount,
        );
        if (tx == null) return;

        // Ping the farmer so they see the payment landed without
        // refreshing. Wrapped so a transient FCM blip doesn't hide
        // the payment success snackbar.
        try {
          await ref
              .read(notificationServiceProvider)
              .push(
                userId: order.farmerId,
                title: tr('পেমেন্ট গ্রহণ — পণ্য পাঠান',
                    'Payment received — ship the order'),
                body: tr(
                  '${order.buyerName} ${Bn.taka(order.totalAmount)} পরিশোধ করেছেন। '
                      'এখন পণ্য লোড করে পাঠান।',
                  '${order.buyerName} paid ${Bn.taka(order.totalAmount)}. '
                      'You can now load and ship the order.',
                ),
                type: AppNotificationType.paymentReceived,
                route: '/farmer/order/${order.id}',
              );
        } on Object catch (e) {
          debugPrint('[pay_now] farmer notify failed: $e');
        }

        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'পেমেন্ট সফল — কৃষক এখন পণ্য পাঠাবেন।',
                'Payment successful — the farmer will now ship your order.',
              ),
            ),
          ),
        );
      },
    );
  }
}

// ── Rating CTA ─────────────────────────────────────────────────────────────

/// Admin-only "Settle farmer" panel shown on a completed + paid
/// order where `farmerSettled` is still false. The platform has
/// already collected the buyer's payment (paid: true); this CTA is
/// the admin's record of releasing the farmer's share. Tapping
/// writes `farmerSettled: true` + `farmerSettledAt` and pushes a
/// "you've been paid" notification to the farmer with the exact
/// amount.
///
/// Shows a green confirmation badge once settlement is done so admin
/// can see the order is fully closed out at a glance.
class _AdminSettlementCta extends ConsumerStatefulWidget {
  const _AdminSettlementCta({required this.order});
  final PurchaseOrder order;

  @override
  ConsumerState<_AdminSettlementCta> createState() =>
      _AdminSettlementCtaState();
}

class _AdminSettlementCtaState
    extends ConsumerState<_AdminSettlementCta> {
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(currentUserProvider).valueOrNull;
    if (me?.role != UserRole.admin) return const SizedBox.shrink();

    final order = widget.order;

    // Already settled — show a "Paid out on …" confirmation strip.
    if (order.farmerSettled) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.statusCompletedBg,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            const Icon(Icons.verified, color: AppColors.success),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('কৃষককে পরিশোধ করা হয়েছে',
                        'Farmer settled'),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppColors.success,
                    ),
                  ),
                  Text(
                    tr(
                      'পরিমাণ: ${Bn.taka(order.farmerEarnings)}',
                      'Amount: ${Bn.taka(order.farmerEarnings)}',
                    ),
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    // Pending settlement — only show the action when buyer has
    // actually paid; if the order completed without payment for
    // some reason, surface that as a warning instead of letting
    // admin pay the farmer money the platform never collected.
    if (!order.paid) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.statusRejectedBg,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            const Icon(Icons.error_outline, color: AppColors.error),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                tr(
                  'এই অর্ডারে ক্রেতার পেমেন্ট রেকর্ড নেই — সেটেলমেন্টের আগে যাচাই করুন।',
                  "This order has no buyer payment on record — verify before settling.",
                ),
                style: const TextStyle(
                  color: AppColors.error,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.accentBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.accentLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.payments, color: AppColors.accent),
              const SizedBox(width: 8),
              Text(
                tr('সেটেলমেন্ট অপেক্ষায়', 'Settlement pending'),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            tr(
              'কৃষক ${order.farmerName} কে ${Bn.taka(order.farmerEarnings)} '
                  'পরিশোধ করুন। প্ল্যাটফর্ম ফি ${Bn.taka(order.platformProfit)} '
                  'প্ল্যাটফর্মের কাছে থাকবে।',
              'Pay farmer ${order.farmerName} ${Bn.taka(order.farmerEarnings)}. '
                  'Platform fee ${Bn.taka(order.platformProfit)} stays with the platform.',
            ),
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          OrganicButton(
            label: tr('কৃষককে পরিশোধ চিহ্নিত করুন',
                'Mark farmer settled'),
            icon: Icons.check_circle_outline,
            size: OrganicButtonSize.large,
            fullWidth: true,
            loading: _saving,
            onPressed: () async {
              setState(() => _saving = true);
              try {
                await ref
                    .read(orderRepositoryProvider)
                    .settleFarmer(order);
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(tr(
                      'সেটেলমেন্ট সম্পন্ন',
                      'Settlement recorded',
                    )),
                  ),
                );
              } on Object catch (e) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                      content: Text(tr('ত্রুটি: $e', 'Error: $e'))),
                );
              } finally {
                if (mounted) setState(() => _saving = false);
              }
            },
          ),
        ],
      ),
    );
  }
}

class _RatingCta extends ConsumerWidget {
  const _RatingCta({required this.order});
  final PurchaseOrder order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(currentUserProvider).valueOrNull;
    if (me == null) return const SizedBox.shrink();
    // Only the two transacting parties should see this CTA. Admins
    // peeking at the order have no business rating anybody.
    if (me.uid != order.buyerId && me.uid != order.farmerId) {
      return const SizedBox.shrink();
    }

    final ratedAsync = ref.watch(
      hasRatedProvider((orderId: order.id, raterId: me.uid)),
    );
    return ratedAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (hasRated) {
        if (hasRated) {
          return FutureBuilder<List<Rating>>(
            future: ref.read(ratingRepositoryProvider).getByOrder(order.id),
            builder: (context, snap) {
              final ratings = snap.data ?? const <Rating>[];
              int stars = 0;
              for (final r in ratings) {
                if (r.raterId == me.uid) {
                  stars = r.stars;
                  break;
                }
              }
              final filled = '★' * stars;
              final empty = '☆' * (5 - stars);
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.check_circle,
                      size: 18,
                      color: AppColors.success,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        tr(
                          'আপনি রেটিং দিয়েছেন $filled$empty',
                          'You rated $filled$empty',
                        ),
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        }
        return OrganicButton(
          label: tr('রেটিং দিন', 'Rate'),
          icon: Icons.star,
          size: OrganicButtonSize.large,
          fullWidth: true,
          onPressed: () => context.push('/rate-order/${order.id}'),
        );
      },
    );
  }
}

// ── Person (buyer / farmer) panel ──────────────────────────────────────────

class _PersonCard extends StatelessWidget {
  const _PersonCard({
    required this.roleLabel,
    required this.name,
    required this.phone,
    required this.location,
  });

  final String roleLabel;
  final String name;
  final String phone;
  final String location;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 22,
            backgroundColor: AppColors.accentBg,
            child: Icon(Icons.person, color: AppColors.accent, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  roleLabel,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  name.isEmpty ? '—' : name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (phone.isNotEmpty)
                  Text(
                    tr('মোবাইল: ${Bn.d(phone)}', 'Mobile: ${Bn.d(phone)}'),
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                if (location.isNotEmpty)
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 14,
                        color: AppColors.textMuted,
                      ),
                      const SizedBox(width: 2),
                      Expanded(
                        child: Text(
                          location,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          if (phone.isNotEmpty) _CallButton(phone: phone),
        ],
      ),
    );
  }
}

class _CallButton extends StatelessWidget {
  const _CallButton({required this.phone});
  final String phone;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.accentBg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => launchDial(context, phone),
        child: const SizedBox(
          width: 44,
          height: 44,
          child: Icon(Icons.phone, color: AppColors.accent),
        ),
      ),
    );
  }
}

// ── Price summary ─────────────────────────────────────────────────────────

/// Role-aware price summary:
///   • buyer    → "you pay" total only
///   • farmer   → "you receive" + platform fee + buyer-paid total
///   • admin    → full split (buyer paid / farmer earns / platform keeps)
///
/// Legacy orders persisted before `farmerPricePerKg` was introduced
/// fall back to the simple total — there's nothing meaningful to
/// split for those rows.
class _PriceSummary extends ConsumerWidget {
  const _PriceSummary({required this.order});
  final PurchaseOrder order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(currentUserProvider).valueOrNull;
    final hasSplit = order.farmerPricePerKg > 0 &&
        order.farmerPricePerKg != order.offeredPricePerKg;

    final isFarmer = me?.uid == order.farmerId;
    final isBuyer = me?.uid == order.buyerId;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.accentBg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          _Row(label: tr('পরিমাণ', 'Quantity'), value: Bn.kg(order.quantityKg)),
          const SizedBox(height: 4),
          _Row(
            label: tr('প্রতি কেজি', 'Per kg'),
            value:
                '৳${Bn.d(order.offeredPricePerKg.round())}/${tr('কেজি', 'kg')}',
          ),
          const Divider(height: 20),
          if (hasSplit && isFarmer) ...[
            _SplitRow(
              label: tr('আপনি পাবেন', 'You receive'),
              amount: order.farmerEarnings,
              accent: AppColors.accent,
              big: true,
            ),
            const SizedBox(height: 8),
            _SplitRow(
              label: tr('প্ল্যাটফর্ম ফি', 'Platform fee'),
              amount: order.platformProfit,
              accent: AppColors.textSecondary,
            ),
            const SizedBox(height: 8),
            _SplitRow(
              label: tr('ক্রেতা মোট প্রদান করবেন', 'Buyer pays in total'),
              amount: order.totalAmount,
              accent: AppColors.textPrimary,
            ),
          ] else if (hasSplit && me?.role == UserRole.admin) ...[
            _SplitRow(
              label: tr('ক্রেতা প্রদান করেন', 'Buyer pays'),
              amount: order.totalAmount,
              accent: AppColors.textPrimary,
              big: true,
            ),
            const SizedBox(height: 8),
            _SplitRow(
              label: tr('কৃষককে দিতে হবে', 'Pay farmer'),
              amount: order.farmerEarnings,
              accent: AppColors.accent,
            ),
            const SizedBox(height: 8),
            _SplitRow(
              label: tr('প্ল্যাটফর্ম মুনাফা', 'Platform profit'),
              amount: order.platformProfit,
              accent: AppColors.statPurple,
            ),
          ] else ...[
            // Buyer view + legacy orders — just the bottom line.
            _SplitRow(
              label: isBuyer
                  ? tr('আপনি প্রদান করবেন', 'You pay')
                  : tr('মোট মূল্য', 'Total Price'),
              amount: order.totalAmount,
              accent: AppColors.accentLight,
              big: true,
            ),
          ],
        ],
      ),
    );
  }
}

class _SplitRow extends StatelessWidget {
  const _SplitRow({
    required this.label,
    required this.amount,
    required this.accent,
    this.big = false,
  });

  final String label;
  final double amount;
  final Color accent;
  final bool big;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontWeight: big ? FontWeight.w800 : FontWeight.w700,
              fontSize: big ? 15 : 13,
              color: big ? AppColors.textPrimary : AppColors.textSecondary,
            ),
          ),
        ),
        Text(
          Bn.taka(amount),
          style: TextStyle(
            color: accent,
            fontSize: big ? 20 : 15,
            fontWeight: big ? FontWeight.w900 : FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: AppColors.textSecondary),
          ),
        ),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
      ],
    );
  }
}

// ── Delivery card ─────────────────────────────────────────────────────────

class _DeliveryCard extends StatelessWidget {
  const _DeliveryCard({required this.order});
  final PurchaseOrder order;

  @override
  Widget build(BuildContext context) {
    final modeLabel = switch (order.deliveryMode) {
      DeliveryMode.buyerPickup => tr(
        'ব্যবসায়ী পিকআপ করবে',
        'Buyer will pick up',
      ),
      DeliveryMode.farmerDeliver => tr(
        'কৃষক পৌঁছে দেবে',
        'Farmer will deliver',
      ),
    };
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('ডেলিভারি', 'Delivery'),
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(
                Icons.local_shipping_outlined,
                size: 18,
                color: AppColors.accent,
              ),
              const SizedBox(width: 6),
              Expanded(child: Text(modeLabel)),
            ],
          ),
          if (order.pickupAt != null) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(
                  Icons.access_time,
                  size: 16,
                  color: AppColors.textMuted,
                ),
                const SizedBox(width: 6),
                Text(
                  tr(
                    'পিক-আপ: ${formatDateBn(order.pickupAt!)} ${formatTime12(order.pickupAt!)}',
                    'Pickup: ${formatDateBn(order.pickupAt!)} ${formatTime12(order.pickupAt!)}',
                  ),
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              ],
            ),
          ],
          if (order.deliverAt != null) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(
                  Icons.flag_outlined,
                  size: 16,
                  color: AppColors.textMuted,
                ),
                const SizedBox(width: 6),
                Text(
                  tr(
                    'পৌঁছাবে: ${formatDateBn(order.deliverAt!)} ${formatTime12(order.deliverAt!)}',
                    'Arrives: ${formatDateBn(order.deliverAt!)} ${formatTime12(order.deliverAt!)}',
                  ),
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _PaymentBadge extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.statusCompletedBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.check_circle, color: AppColors.success),
          const SizedBox(width: 8),
          Text(
            tr('পেমেন্ট স্ট্যাটাস: প্রাপ্ত', 'Payment Status: Received'),
            style: const TextStyle(
              color: AppColors.success,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Status timeline ───────────────────────────────────────────────────────

class _StatusTimeline extends StatelessWidget {
  const _StatusTimeline({required this.status});
  final OrderStatus status;

  /// Linear order of the happy-path statuses (rejection is terminal and
  /// handled separately — the timeline collapses to a single red dot).
  static const _steps = <OrderStatus>[
    OrderStatus.pending,
    OrderStatus.discussion,
    OrderStatus.accepted,
    OrderStatus.pickup,
    OrderStatus.transport,
    OrderStatus.completed,
  ];

  static Map<OrderStatus, String> get _labels => <OrderStatus, String>{
    OrderStatus.pending: tr('অপেক্ষমাণ', 'Pending'),
    OrderStatus.discussion: tr('আলোচনা', 'Discussion'),
    OrderStatus.accepted: tr('নিশ্চিত', 'Accepted'),
    OrderStatus.pickup: tr('পিক-আপ', 'Pickup'),
    OrderStatus.transport: tr('পরিবহনে', 'In Transit'),
    OrderStatus.completed: tr('সম্পন্ন', 'Completed'),
  };

  @override
  Widget build(BuildContext context) {
    if (status == OrderStatus.rejected) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.statusRejectedBg,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            const Icon(Icons.cancel, color: AppColors.statusRejected),
            const SizedBox(width: 8),
            Text(
              tr('অর্ডার প্রত্যাখ্যাত হয়েছে', 'Order has been rejected'),
              style: const TextStyle(
                color: AppColors.statusRejected,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      );
    }

    final currentIndex = _steps.indexOf(status);
    final labels = _labels;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('অগ্রগতি', 'Progress'),
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < _steps.length; i++)
            _TimelineRow(
              label: labels[_steps[i]]!,
              done: i <= currentIndex,
              isLast: i == _steps.length - 1,
            ),
        ],
      ),
    );
  }
}

/// Role-aware action panel shown right below the status chip. Renders
/// nothing when the signed-in user isn't a party to this order (e.g. an
/// admin peeking) or when there's no action appropriate for the current
/// status (rejected / completed terminal states, or the opposite party
/// waiting on the other).
class _OrderActions extends ConsumerWidget {
  const _OrderActions({required this.order});
  final PurchaseOrder order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(currentUserProvider).valueOrNull;
    if (me == null) return const SizedBox.shrink();
    if (me.uid != order.farmerId && me.uid != order.buyerId) {
      return const SizedBox.shrink();
    }
    final iAmFarmer = me.uid == order.farmerId;

    Future<void> updateStatus(OrderStatus s) async {
      await ref.read(orderRepositoryProvider).updateStatus(order, s);
    }

    switch (order.status) {
      case OrderStatus.pending:
      case OrderStatus.discussion:
        if (!iAmFarmer) return const SizedBox.shrink();
        // Farmer decides whether to accept the buyer's offer.
        return Row(
          children: [
            Expanded(
              child: OrganicButton(
                label: tr('প্রত্যাখ্যান', 'Reject'),
                icon: Icons.close,
                variant: OrganicButtonVariant.destructive,
                size: OrganicButtonSize.medium,
                fullWidth: true,
                onPressed: () => updateStatus(OrderStatus.rejected),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OrganicButton(
                label: tr('গ্রহণ করুন', 'Accept'),
                icon: Icons.check,
                size: OrganicButtonSize.medium,
                fullWidth: true,
                onPressed: () => updateStatus(OrderStatus.accepted),
              ),
            ),
          ],
        );
      case OrderStatus.accepted:
      case OrderStatus.pickup:
      case OrderStatus.transport:
        // Buyer's close-out: can confirm receipt either because the
        // farmer has flipped the trip to transport (original trigger),
        // or because payment has landed and the buyer has the goods in
        // hand — either path completes the order end-to-end.
        if (!iAmFarmer &&
            (order.paid || order.status == OrderStatus.transport)) {
          return OrganicButton(
            label: tr('পণ্য পেয়েছি', 'Received'),
            icon: Icons.check_circle_outline,
            size: OrganicButtonSize.large,
            fullWidth: true,
            onPressed: () => updateStatus(OrderStatus.completed),
          );
        }
        if (iAmFarmer) {
          switch (order.status) {
            case OrderStatus.accepted:
              // Hold the farmer's "Loaded" action until the buyer
              // has paid. The whole flow only works if the platform
              // is holding the buyer's funds before the goods leave
              // the farm — shipping early would let an unpaid order
              // ship and put the farmer at risk.
              if (!order.paid) {
                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.statusPendingBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.hourglass_top,
                          color: AppColors.statusPending, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          tr(
                            'ক্রেতার পেমেন্টের অপেক্ষায় — পেমেন্ট পেলে পণ্য লোড করতে পারবেন।',
                            "Waiting for buyer's payment — you can load the order once payment lands.",
                          ),
                          style: const TextStyle(
                            color: AppColors.statusPending,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }
              return OrganicButton(
                label: tr('লোড করা হয়েছে', 'Loaded'),
                icon: Icons.inventory_2_outlined,
                size: OrganicButtonSize.large,
                fullWidth: true,
                onPressed: () => updateStatus(OrderStatus.pickup),
              );
            case OrderStatus.pickup:
              return OrganicButton(
                label: tr('ট্রিপ শুরু করুন', 'Start trip'),
                icon: Icons.local_shipping_outlined,
                size: OrganicButtonSize.large,
                fullWidth: true,
                onPressed: () => updateStatus(OrderStatus.transport),
              );
            case OrderStatus.transport:
              // Farmer is done — buyer owns the next move.
              return const SizedBox.shrink();
            default:
              return const SizedBox.shrink();
          }
        }
        // Buyer on unpaid order before transport — nothing to do yet.
        return const SizedBox.shrink();
      case OrderStatus.rejected:
      case OrderStatus.completed:
        return const SizedBox.shrink();
    }
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({
    required this.label,
    required this.done,
    required this.isLast,
  });

  final String label;
  final bool done;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final color = done ? AppColors.accentLight : AppColors.border;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              if (!isLast) Expanded(child: Container(width: 2, color: color)),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
              child: Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: done ? AppColors.textPrimary : AppColors.textMuted,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
