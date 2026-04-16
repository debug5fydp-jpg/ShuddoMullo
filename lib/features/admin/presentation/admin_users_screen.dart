import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../data/models/user_profile.dart';
import '../../../data/services/providers.dart';

/// Admin — list all users. Tapping a row drills into
/// `/admin/users/:uid` where the block / unblock action now lives
/// (confirmed via AlertDialog). The inline block button was removed so the
/// list stays scannable — the "ব্লকড" badge still flags blocked users.
class AdminUsersScreen extends ConsumerWidget {
  const AdminUsersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usersAsync = ref.watch(_users);
    return AppScaffold(
      title: S.allUsers,
      child: usersAsync.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(40),
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (e, _) => Text('ত্রুটি: $e'),
        data: (users) => Column(
          children: users
              .map((u) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _UserTile(user: u),
                  ))
              .toList(),
        ),
      ),
    );
  }
}

final _users = StreamProvider.autoDispose(
  (ref) => ref.watch(userRepositoryProvider).watchAll(),
);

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
        onTap: () => context.go('/admin/users/${user.uid}'),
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
                        child: const Text(
                          'ব্লকড',
                          style: TextStyle(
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
