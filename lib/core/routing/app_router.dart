import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/trip.dart';
import '../../data/models/user_profile.dart';
import '../../data/services/providers.dart';
import '../../features/admin/presentation/admin_dashboard_screen.dart';
import '../../features/admin/presentation/admin_listing_detail_screen.dart';
import '../../features/admin/presentation/admin_listings_screen.dart';
import '../../features/admin/presentation/admin_transaction_detail_screen.dart';
import '../../features/admin/presentation/admin_transactions_screen.dart';
import '../../features/admin/presentation/admin_user_detail_screen.dart';
import '../../features/admin/presentation/admin_users_screen.dart';
import '../../features/auth/presentation/complete_profile_screen.dart';
import '../../features/auth/presentation/edit_profile_screen.dart';
import '../../features/auth/presentation/forgot_password_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/nid_verification_screen.dart';
import '../../features/auth/presentation/password_change_screen.dart';
import '../../features/auth/presentation/role_select_screen.dart';
import '../../features/auth/presentation/signup_screen.dart';
import '../../features/auth/presentation/splash_screen.dart';
import '../../features/buyer/presentation/add_trip_screen.dart';
import '../../features/buyer/presentation/buyer_dashboard_screen.dart';
import '../../features/buyer/presentation/buyer_market_screen.dart';
import '../../features/buyer/presentation/buyer_orders_screen.dart';
import '../../features/buyer/presentation/buyer_profile_screen.dart';
import '../../features/buyer/presentation/buyer_shell.dart';
import '../../features/buyer/presentation/buyer_trips_screen.dart';
import '../../features/buyer/presentation/crop_detail_screen.dart';
import '../../features/buyer/presentation/marketplace_browse_screen.dart';
import '../../features/buyer/providers/trip_providers.dart';
import '../../features/farmer/presentation/add_cost_screen.dart';
import '../../features/farmer/presentation/add_crop_screen.dart';
import '../../features/farmer/presentation/crop_history_screen.dart';
import '../../features/farmer/presentation/edit_crop_screen.dart';
import '../../features/farmer/presentation/farmer_crops_screen.dart';
import '../../features/farmer/presentation/farmer_dashboard_screen.dart';
import '../../features/farmer/presentation/farmer_orders_screen.dart';
import '../../features/farmer/presentation/farmer_price_screen.dart';
import '../../features/farmer/presentation/farmer_profile_screen.dart';
import '../../features/farmer/presentation/farmer_shell.dart';
import '../../features/farmer/presentation/sell_crop_screen.dart';
import '../../features/notifications/presentation/notification_inbox_screen.dart';
import '../../features/orders/presentation/order_detail_screen.dart';
import '../../features/orders/presentation/rate_order_screen.dart';
import '../../features/shared/presentation/income_history_screen.dart';
import '../l10n/app_locale.dart';
import '../widgets/exit_scope.dart';

/// Central go_router setup. The redirect logic keeps unauth users on the
/// auth routes and auth'd users on their role-specific shell.
final appRouterProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authStateProvider);
  final me = ref.watch(currentUserProvider).valueOrNull;

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: _AuthRefresh(ref),
    redirect: (context, state) {
      final loc = state.matchedLocation;
      final signedIn = authState.valueOrNull != null;

      // Waiting for auth stream to emit its first value.
      if (authState.isLoading) return loc == '/splash' ? null : '/splash';

      final isAuthRoute = loc == '/splash' ||
          loc == '/login' ||
          loc == '/role' ||
          loc == '/signup' ||
          loc == '/forgot';

      if (!signedIn) {
        // Keep the user on one of the auth routes.
        return isAuthRoute && loc != '/splash' ? null : '/role';
      }

      // Signed in via Google but no Firestore profile yet — send the user
      // to the complete-profile flow. currentUserProvider returns null in
      // two scenarios: (a) profile doc is still loading, (b) it genuinely
      // doesn't exist. We disambiguate by peeking at the async value: if
      // it has settled with null, route to /complete-profile.
      final profileAsync = ref.read(currentUserProvider);
      if (me == null) {
        if (profileAsync.hasValue && profileAsync.value == null) {
          return loc == '/complete-profile' ? null : '/complete-profile';
        }
        return '/splash';
      }

      if (isAuthRoute) {
        return switch (me.role) {
          UserRole.farmer => '/farmer',
          UserRole.buyer => '/buyer',
          UserRole.admin => '/admin',
        };
      }

      // Routes every signed-in role can visit — profile edit, in-app
      // notifications, income history, NID verification, password
      // change, and post-order rating. Skip the role-prefix check for
      // these so a buyer or admin can open `/edit-profile` without
      // being bounced back to their shell.
      const sharedAuthedRoutes = {
        '/edit-profile',
        '/notifications',
        '/income-history',
        '/nid-verification',
        '/change-password',
      };
      if (sharedAuthedRoutes.contains(loc)) return null;
      // Rating uses a path parameter so it needs a prefix check.
      if (loc.startsWith('/rate-order/')) return null;

      // Defensive — prevent a farmer from deep-linking into /admin etc.
      if (me.role == UserRole.farmer && !loc.startsWith('/farmer')) {
        return '/farmer';
      }
      if (me.role == UserRole.buyer && !loc.startsWith('/buyer')) {
        return '/buyer';
      }
      if (me.role == UserRole.admin && !loc.startsWith('/admin')) {
        return '/admin';
      }

      return null;
    },
    routes: [
      // Top-level shell: wraps EVERY screen with ExitScope so pressing
      // the Android back button from any root entry point (splash,
      // login, dashboards, etc.) prompts the user before closing the
      // app. Deep pushes still pop normally via GoRouter.canPop.
      ShellRoute(
        builder: (context, state, child) => ExitScope(
          location: state.matchedLocation,
          child: child,
        ),
        routes: [
      GoRoute(
        path: '/splash',
        builder: (_, __) => const SplashScreen(),
      ),
      GoRoute(
        path: '/role',
        builder: (_, __) => const RoleSelectScreen(),
      ),
      GoRoute(
        path: '/signup',
        builder: (_, state) =>
            SignupScreen(role: state.extra as UserRole? ?? UserRole.farmer),
      ),
      GoRoute(
        path: '/login',
        builder: (_, __) => const LoginScreen(),
      ),
      GoRoute(
        path: '/forgot',
        builder: (_, __) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/complete-profile',
        builder: (_, __) => const CompleteProfileScreen(),
      ),

      // ── Shared (any signed-in role) ──────────────────────────────────
      GoRoute(
        path: '/edit-profile',
        builder: (_, __) => const EditProfileScreen(),
      ),
      GoRoute(
        path: '/notifications',
        builder: (_, __) => const NotificationInboxScreen(),
      ),
      GoRoute(
        path: '/income-history',
        builder: (_, __) => const IncomeHistoryScreen(),
      ),
      GoRoute(
        path: '/nid-verification',
        builder: (_, __) => const NidVerificationScreen(),
      ),
      GoRoute(
        path: '/change-password',
        builder: (_, __) => const PasswordChangeScreen(),
      ),
      GoRoute(
        path: '/rate-order/:orderId',
        builder: (_, state) => RateOrderScreen(
          orderId: state.pathParameters['orderId']!,
        ),
      ),

      // ── Farmer shell ─────────────────────────────────────────────────
      ShellRoute(
        builder: (context, state, child) => FarmerShell(
          location: state.matchedLocation,
          child: child,
        ),
        routes: [
          GoRoute(
            path: '/farmer',
            builder: (_, __) => const FarmerDashboardScreen(),
          ),
          GoRoute(
            path: '/farmer/price',
            builder: (_, state) => FarmerPriceScreen(
              cropId: state.uri.queryParameters['cropId'],
            ),
          ),
          GoRoute(
            path: '/farmer/orders',
            builder: (_, __) => const FarmerOrdersScreen(),
          ),
          GoRoute(
            path: '/farmer/profile',
            builder: (_, __) => const FarmerProfileScreen(),
          ),
        ],
      ),
      // Farmer detail routes (outside the shell so they can have their own
      // back-AppBar rather than the bottom nav).
      GoRoute(
        path: '/farmer/crops',
        builder: (_, __) => const FarmerCropsScreen(),
      ),
      GoRoute(
        path: '/farmer/add-crop',
        builder: (_, __) => const AddCropScreen(),
      ),
      GoRoute(
        path: '/farmer/add-cost',
        builder: (_, state) => AddCostScreen(
          cropId: state.uri.queryParameters['cropId'] ?? '',
        ),
      ),
      GoRoute(
        path: '/farmer/sell',
        builder: (_, state) => SellCropScreen(
          cropId: state.uri.queryParameters['cropId'] ?? '',
        ),
      ),
      GoRoute(
        path: '/farmer/crop/:cropId/edit',
        builder: (_, state) => EditCropScreen(
          cropId: state.pathParameters['cropId']!,
        ),
      ),
      GoRoute(
        path: '/farmer/crop/:cropId/history',
        builder: (_, state) => CropHistoryScreen(
          cropId: state.pathParameters['cropId']!,
        ),
      ),
      GoRoute(
        path: '/farmer/order/:orderId',
        builder: (_, state) => OrderDetailScreen(
          orderId: state.pathParameters['orderId']!,
        ),
      ),

      // ── Buyer shell ──────────────────────────────────────────────────
      ShellRoute(
        builder: (context, state, child) => BuyerShell(
          location: state.matchedLocation,
          child: child,
        ),
        routes: [
          GoRoute(
            path: '/buyer',
            builder: (_, __) => const BuyerDashboardScreen(),
          ),
          GoRoute(
            path: '/buyer/orders',
            builder: (_, __) => const BuyerOrdersScreen(),
          ),
          GoRoute(
            path: '/buyer/trips',
            builder: (_, __) => const BuyerTripsScreen(),
          ),
          GoRoute(
            path: '/buyer/market',
            builder: (_, __) => const BuyerMarketScreen(),
          ),
          GoRoute(
            path: '/buyer/profile',
            builder: (_, __) => const BuyerProfileScreen(),
          ),
        ],
      ),
      GoRoute(
        path: '/buyer/marketplace',
        builder: (_, state) => MarketplaceBrowseScreen(
          initialCropFilter: state.uri.queryParameters['crop'],
        ),
      ),
      GoRoute(
        path: '/buyer/crop/:cropId',
        builder: (_, state) => CropDetailScreen(
          cropId: state.pathParameters['cropId']!,
        ),
      ),
      GoRoute(
        path: '/buyer/trips/add',
        builder: (_, __) => const AddTripScreen(),
      ),
      GoRoute(
        path: '/buyer/order/:orderId',
        builder: (_, state) => OrderDetailScreen(
          orderId: state.pathParameters['orderId']!,
        ),
      ),
      GoRoute(
        // Edit flow — wrap in a small consumer that fetches the trip so
        // the screen receives a full Trip, not just an id. Mirrors how
        // crop_detail_screen.dart does its one-shot fetch.
        path: '/buyer/trips/edit/:tripId',
        builder: (_, state) => _EditTripRoute(
          tripId: state.pathParameters['tripId']!,
        ),
      ),

      // ── Admin ────────────────────────────────────────────────────────
      GoRoute(
        path: '/admin',
        builder: (_, __) => const AdminDashboardScreen(),
      ),
      GoRoute(
        path: '/admin/users',
        builder: (_, __) => const AdminUsersScreen(),
      ),
      GoRoute(
        path: '/admin/users/:uid',
        builder: (_, state) => AdminUserDetailScreen(
          uid: state.pathParameters['uid']!,
        ),
      ),
      GoRoute(
        path: '/admin/listings',
        builder: (_, __) => const AdminListingsScreen(),
      ),
      GoRoute(
        path: '/admin/listings/:cropId',
        builder: (_, state) => AdminListingDetailScreen(
          cropId: state.pathParameters['cropId']!,
        ),
      ),
      GoRoute(
        path: '/admin/transactions',
        builder: (_, __) => const AdminTransactionsScreen(),
      ),
      GoRoute(
        path: '/admin/transactions/:transactionId',
        builder: (_, state) => AdminTransactionDetailScreen(
          transactionId: state.pathParameters['transactionId']!,
        ),
      ),
        ],
      ),
    ],
    errorBuilder: (_, state) => Scaffold(
      appBar: AppBar(title: Text(tr('পাওয়া যায়নি', 'Not found'))),
      body: Center(
        child: Text(
          tr(
            'পথ পাওয়া যায়নি: ${state.matchedLocation}',
            'Route not found: ${state.matchedLocation}',
          ),
        ),
      ),
    ),
  );
});

/// Adapter that tells go_router to re-evaluate its redirect whenever the
/// Riverpod auth stream produces a new value.
class _AuthRefresh extends ChangeNotifier {
  _AuthRefresh(Ref ref) {
    ref.listen(authStateProvider, (_, __) => notifyListeners());
    ref.listen(currentUserProvider, (_, __) => notifyListeners());
  }
}

/// Resolves a tripId path parameter into a [Trip] before handing off to
/// [AddTripScreen]. Kept private to the router so the edit screen can
/// accept the full domain object rather than doing its own fetch.
class _EditTripRoute extends ConsumerWidget {
  const _EditTripRoute({required this.tripId});
  final String tripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FutureBuilder<Trip?>(
      future: ref.read(tripRepositoryProvider).fetch(tripId),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final trip = snap.data;
        if (trip == null) {
          return Scaffold(
            appBar: AppBar(title: Text(tr('ট্রিপ', 'Trip'))),
            body: Center(
              child: Text(tr('ট্রিপ পাওয়া যায়নি', 'Trip not found')),
            ),
          );
        }
        return AddTripScreen(existing: trip);
      },
    );
  }
}
