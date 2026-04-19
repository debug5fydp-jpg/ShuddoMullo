import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_locale.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/verification_required_banner.dart';
import '../../../data/models/order.dart';
import '../../../data/models/rating.dart';
import '../../../data/services/providers.dart';
import '../providers/rating_providers.dart';

/// Post-order rating entry point. The signed-in user rates the *other*
/// party on the order — farmer rates buyer, buyer rates farmer. The
/// rating flow is one-shot per (orderId, raterId) and is gated by
/// [RatingRepository.hasRated] on mount so re-navigations surface a
/// disabled "already-rated" state instead of a fresh form.
class RateOrderScreen extends ConsumerStatefulWidget {
  const RateOrderScreen({super.key, required this.orderId});

  final String orderId;

  @override
  ConsumerState<RateOrderScreen> createState() => _RateOrderScreenState();
}

class _RateOrderScreenState extends ConsumerState<RateOrderScreen> {
  final _commentCtrl = TextEditingController();
  int _stars = 0;
  bool _saving = false;

  bool _loading = true;
  String? _loadError;
  PurchaseOrder? _order;
  bool _alreadyRated = false;
  Rating? _existingRating;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  /// Fetches the order + any existing rating left by this user. Kept in
  /// one call so the screen can render a single loading spinner instead
  /// of two cascading ones.
  Future<void> _bootstrap() async {
    try {
      final me = ref.read(currentUserProvider).valueOrNull;
      if (me == null) {
        setState(() {
          _loading = false;
          _loadError = tr('আপনি সাইন-ইন করেননি', 'You are not signed in');
        });
        return;
      }

      final order =
          await ref.read(orderRepositoryProvider).fetch(widget.orderId);
      if (order == null) {
        setState(() {
          _loading = false;
          _loadError = tr('অর্ডার পাওয়া যায়নি', 'Order not found');
        });
        return;
      }

      // Pull every rating on this order in one shot so we can both decide
      // whether *I* have already rated and surface the prior stars if so.
      final ratings = await ref
          .read(ratingRepositoryProvider)
          .getByOrder(widget.orderId);
      Rating? mine;
      for (final r in ratings) {
        if (r.raterId == me.uid) {
          mine = r;
          break;
        }
      }

      if (!mounted) return;
      setState(() {
        _order = order;
        _alreadyRated = mine != null;
        _existingRating = mine;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = tr('ত্রুটি: $e', 'Error: $e');
      });
    }
  }

  Future<void> _submit() async {
    if (_stars < 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr(
            'অনুগ্রহ করে ১-৫ তারকা নির্বাচন করুন',
            'Please select 1-5 stars',
          )),
        ),
      );
      return;
    }
    final order = _order;
    if (order == null) return;
    final me = ref.read(currentUserProvider).valueOrNull;
    if (me == null) return;
    if (!isFullyVerified(me)) return;

    final rateeId = me.uid == order.buyerId ? order.farmerId : order.buyerId;

    setState(() => _saving = true);
    try {
      await ref.read(ratingRepositoryProvider).create(
            Rating(
              id: '',
              orderId: order.id,
              raterId: me.uid,
              rateeId: rateeId,
              stars: _stars,
              comment: _commentCtrl.text.trim().isEmpty
                  ? null
                  : _commentCtrl.text.trim(),
              createdAt: DateTime.now(),
            ),
          );
      // Refresh the hasRated cache so the order-detail CTA flips state.
      ref.invalidate(hasRatedProvider(
        (orderId: order.id, raterId: me.uid),
      ));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('রেটিং জমা হয়েছে', 'Rating submitted'))),
      );
      context.pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('ত্রুটি: $e', 'Error: $e'))),
      );
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: tr('রেটিং দিন', 'Rate'),
      child: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 80),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_loadError != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 80),
        child: Center(
          child: Text(
            _loadError!,
            style: const TextStyle(color: AppColors.error),
          ),
        ),
      );
    }

    final order = _order!;
    final me = ref.watch(currentUserProvider).valueOrNull;
    if (me == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 80),
        child: Center(
          child: Text(tr('আপনি সাইন-ইন করেননি', 'You are not signed in')),
        ),
      );
    }

    final iAmBuyer = me.uid == order.buyerId;
    final otherName = iAmBuyer ? order.farmerName : order.buyerName;
    final otherRoleLabel = iAmBuyer
        ? tr('কৃষক', 'Farmer')
        : tr('ব্যবসায়ী / ক্রেতা', 'Trader / Buyer');

    final verified = isFullyVerified(me);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const VerificationRequiredBanner(),
        _PartyCard(name: otherName, roleLabel: otherRoleLabel),
        const SizedBox(height: 20),

        if (_alreadyRated && _existingRating != null) ...[
          _AlreadyRatedPanel(rating: _existingRating!),
        ] else ...[
          Text(
            tr('তারকা নির্বাচন করুন', 'Select stars'),
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          _StarSelector(
            value: _stars,
            onChanged: (v) => setState(() => _stars = v),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _commentCtrl,
            maxLines: 4,
            maxLength: 300,
            decoration: InputDecoration(
              labelText: tr('মতামত (ঐচ্ছিক)', 'Comment (optional)'),
              border: const OutlineInputBorder(),
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: (!verified || _saving) ? null : _submit,
            icon: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.send),
            label: Text(tr('জমা দিন', 'Submit')),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accent,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ],
      ],
    );
  }
}

// ── Party card ─────────────────────────────────────────────────────────────

class _PartyCard extends StatelessWidget {
  const _PartyCard({required this.name, required this.roleLabel});
  final String name;
  final String roleLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.accentBg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 28,
            backgroundColor: AppColors.accent,
            child: Icon(Icons.person, color: Colors.white, size: 30),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  roleLabel,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  name.isEmpty ? '—' : name,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Star selector ─────────────────────────────────────────────────────────

class _StarSelector extends StatelessWidget {
  const _StarSelector({required this.value, required this.onChanged});

  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        for (var i = 1; i <= 5; i++)
          IconButton(
            iconSize: 40,
            onPressed: () => onChanged(i),
            icon: Icon(
              i <= value ? Icons.star : Icons.star_border,
              color:
                  i <= value ? const Color(0xFFF6B93B) : AppColors.textMuted,
            ),
          ),
      ],
    );
  }
}

// ── Already-rated state ───────────────────────────────────────────────────

class _AlreadyRatedPanel extends StatelessWidget {
  const _AlreadyRatedPanel({required this.rating});
  final Rating rating;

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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('আপনি ইতিমধ্যে রেটিং দিয়েছেন', 'You have already rated'),
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (var i = 1; i <= 5; i++)
                Icon(
                  i <= rating.stars ? Icons.star : Icons.star_border,
                  color: i <= rating.stars
                      ? const Color(0xFFF6B93B)
                      : AppColors.textMuted,
                  size: 28,
                ),
            ],
          ),
          if ((rating.comment ?? '').isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              rating.comment!,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ],
        ],
      ),
    );
  }
}
