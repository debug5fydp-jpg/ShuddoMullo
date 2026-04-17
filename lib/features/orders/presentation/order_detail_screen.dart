import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_numerals.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/phone_launcher.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/status_chip.dart';
import '../../../data/models/crop.dart';
import '../../../data/models/order.dart';
import '../../../data/models/rating.dart';
import '../../../data/services/providers.dart';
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
      title: 'অর্ডার বিস্তারিত',
      child: FutureBuilder<PurchaseOrder?>(
        future: ref.watch(orderRepositoryProvider).fetch(orderId),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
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
                  'ত্রুটি: ${snap.error}',
                  style: const TextStyle(color: AppColors.error),
                ),
              ),
            );
          }
          final order = snap.data;
          if (order == null) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 80),
              child: Center(
                child: Text(
                  'অর্ডার পাওয়া যায়নি',
                  style: TextStyle(color: AppColors.textSecondary),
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
            const SizedBox(height: 16),

            // Crop image (if any)
            if (crop?.imageUrl != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: CachedNetworkImage(
                  imageUrl: crop!.imageUrl!,
                  height: 200,
                  fit: BoxFit.cover,
                  placeholder: (_, __) => Container(
                    height: 200,
                    color: AppColors.border,
                    alignment: Alignment.center,
                    child: const CircularProgressIndicator(),
                  ),
                  errorWidget: (_, __, ___) => const SizedBox.shrink(),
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
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  const SizedBox(height: 8),
                  Text(
                    '${Bn.kg(order.quantityKg)}  •  ${Bn.d(order.offeredPricePerKg.round())} টাকা/কেজি',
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
              roleLabel: 'কৃষক',
              name: order.farmerName,
              phone: order.farmerPhone,
              location: order.farmerLocation,
            ),
            const SizedBox(height: 12),

            // Buyer panel
            _PersonCard(
              roleLabel: 'মধ্যস্থতাকারী / ক্রেতা',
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

// ── Rating CTA ─────────────────────────────────────────────────────────────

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
            future: ref
                .read(ratingRepositoryProvider)
                .getByOrder(order.id),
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
                    const Icon(Icons.check_circle,
                        size: 18, color: AppColors.success),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'আপনি রেটিং দিয়েছেন $filled$empty',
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
        return ElevatedButton.icon(
          onPressed: () => context.push('/rate-order/${order.id}'),
          icon: const Icon(Icons.star),
          label: const Text('রেটিং দিন'),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.accent,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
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
                    'মোবাইল: ${Bn.d(phone)}',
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

class _PriceSummary extends StatelessWidget {
  const _PriceSummary({required this.order});
  final PurchaseOrder order;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.accentBg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          _Row(
            label: 'পরিমাণ',
            value: Bn.kg(order.quantityKg),
          ),
          const SizedBox(height: 4),
          _Row(
            label: 'প্রস্তাবিত মূল্য',
            value: '${Bn.d(order.offeredPricePerKg.round())} টাকা/কেজি',
          ),
          const Divider(height: 20),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'মোট মূল্য',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                ),
              ),
              Text(
                Bn.taka(order.totalAmount),
                style: const TextStyle(
                  color: AppColors.accentLight,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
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
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: AppColors.textSecondary),
          ),
        ),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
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
      DeliveryMode.buyerPickup => 'মধ্যস্থতাকারী পিকআপ করবে',
      DeliveryMode.farmerDeliver => 'কৃষক পৌঁছে দেবে',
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
          const Text(
            'ডেলিভারি',
            style: TextStyle(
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
                  'পিক-আপ: ${formatDateBn(order.pickupAt!)} ${formatTime12(order.pickupAt!)}',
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
                  'পৌঁছাবে: ${formatDateBn(order.deliverAt!)} ${formatTime12(order.deliverAt!)}',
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
        children: const [
          Icon(Icons.check_circle, color: AppColors.success),
          SizedBox(width: 8),
          Text(
            'পেমেন্ট স্ট্যাটাস: প্রাপ্ত',
            style: TextStyle(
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

  static const _labels = <OrderStatus, String>{
    OrderStatus.pending: 'অপেক্ষমাণ',
    OrderStatus.discussion: 'আলোচনা',
    OrderStatus.accepted: 'নিশ্চিত',
    OrderStatus.pickup: 'পিক-আপ',
    OrderStatus.transport: 'পরিবহনে',
    OrderStatus.completed: 'সম্পন্ন',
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
          children: const [
            Icon(Icons.cancel, color: AppColors.statusRejected),
            SizedBox(width: 8),
            Text(
              'অর্ডার প্রত্যাখ্যাত হয়েছে',
              style: TextStyle(
                color: AppColors.statusRejected,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      );
    }

    final currentIndex = _steps.indexOf(status);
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
          const Text(
            'অগ্রগতি',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < _steps.length; i++)
            _TimelineRow(
              label: _labels[_steps[i]]!,
              done: i <= currentIndex,
              isLast: i == _steps.length - 1,
            ),
        ],
      ),
    );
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
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    color: color,
                  ),
                ),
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
