import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_locale.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../data/models/user_profile.dart';
import '../../../data/services/providers.dart';

/// Admin — list all users. Tapping a row drills into
/// `/admin/users/:uid` where the block / unblock action now lives
/// (confirmed via AlertDialog). The inline block button was removed so the
/// list stays scannable — the "ব্লকড" badge still flags blocked users.
///
/// An in-memory search bar filters the already-loaded list by name, phone,
/// village, union, or email — cheap because `UserRepository.watchAll` is
/// capped at 200 docs.
class AdminUsersScreen extends ConsumerStatefulWidget {
  const AdminUsersScreen({super.key, this.initialRoleFilter});

  /// Optional role to pre-select on entry. Set by the admin dashboard's
  /// "মোট কৃষক" / "মোট ক্রেতা" stat tiles so tapping a tile lands on the
  /// list already filtered to that role. The pill row still lets the
  /// admin widen the filter once they're on the screen.
  final UserRole? initialRoleFilter;

  @override
  ConsumerState<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends ConsumerState<AdminUsersScreen> {
  final _search = TextEditingController();
  UserRole? _roleFilter;

  @override
  void initState() {
    super.initState();
    _roleFilter = widget.initialRoleFilter;
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final usersAsync = ref.watch(_users);
    final q = _search.text.trim().toLowerCase();
    return AppScaffold(
      title: S.allUsers,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _search,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: tr('নাম, ফোন বা গ্রাম', 'Name, phone or village'),
              prefixIcon: const Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _RolePill(
                  label: S.all,
                  selected: _roleFilter == null,
                  onTap: () => setState(() => _roleFilter = null),
                ),
                _RolePill(
                  label: S.roleFarmer,
                  selected: _roleFilter == UserRole.farmer,
                  onTap: () =>
                      setState(() => _roleFilter = UserRole.farmer),
                ),
                _RolePill(
                  label: S.roleBuyer,
                  selected: _roleFilter == UserRole.buyer,
                  onTap: () =>
                      setState(() => _roleFilter = UserRole.buyer),
                ),
                _RolePill(
                  label: S.roleAdmin,
                  selected: _roleFilter == UserRole.admin,
                  onTap: () =>
                      setState(() => _roleFilter = UserRole.admin),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          usersAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(40),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Text(tr('ত্রুটি: $e', 'Error: $e')),
            data: (users) {
              final byRole = _roleFilter == null
                  ? users
                  : users.where((u) => u.role == _roleFilter).toList();
              final filtered = q.isEmpty
                  ? byRole
                  : byRole.where((u) {
                      return u.name.toLowerCase().contains(q) ||
                          u.phone.toLowerCase().contains(q) ||
                          u.village.toLowerCase().contains(q) ||
                          u.union.toLowerCase().contains(q) ||
                          (u.email ?? '').toLowerCase().contains(q);
                    }).toList();
              if (filtered.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 60),
                  child: Center(
                    child: Text(
                      tr('কোনো ইউজার পাওয়া যায়নি', 'No users found'),
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                );
              }
              return Column(
                children: filtered
                    .map((u) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _UserTile(user: u),
                        ))
                    .toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

final _users = StreamProvider.autoDispose(
  (ref) => ref.watch(userRepositoryProvider).watchAll(),
);

class _RolePill extends StatelessWidget {
  const _RolePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? AppColors.accent : AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? AppColors.accent : AppColors.border,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : AppColors.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }
}

class _UserTile extends StatelessWidget {
  const _UserTile({required this.user});
  final UserProfile user;

  @override
  Widget build(BuildContext context) {
    final roleLabel = switch (user.role) {
      UserRole.farmer => S.roleFarmer,
      UserRole.buyer => S.roleBuyer,
      UserRole.admin => S.roleAdmin,
    };
    final photo = user.profilePhotoUrl;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => context.push('/admin/users/${user.uid}'),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              ClipOval(
                child: SizedBox(
                  width: 44,
                  height: 44,
                  child: (photo != null && photo.isNotEmpty)
                      ? CachedNetworkImage(
                          imageUrl: photo,
                          fit: BoxFit.cover,
                          placeholder: (_, __) =>
                              Container(color: AppColors.accentBg),
                          errorWidget: (_, __, ___) => Container(
                            color: AppColors.accentBg,
                            alignment: Alignment.center,
                            child: const Icon(Icons.person,
                                color: AppColors.accent),
                          ),
                        )
                      : Container(
                          color: AppColors.accentBg,
                          alignment: Alignment.center,
                          child: const Icon(Icons.person,
                              color: AppColors.accent),
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user.name,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 15)),
                    Text(
                      '$roleLabel  •  ${user.phone}',
                      style: const TextStyle(
                          color: AppColors.textSecondary, fontSize: 13),
                    ),
                    if (user.blocked)
                      Container(
                        margin: const EdgeInsets.only(top: 4),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.statusRejectedBg,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          tr('ব্লকড', 'Blocked'),
                          style: const TextStyle(
                            color: AppColors.error,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right,
                  color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}
