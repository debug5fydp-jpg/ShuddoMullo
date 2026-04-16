import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/user_profile.dart';
import '../../data/services/providers.dart';
import '../../features/admin/presentation/admin_dashboard_screen.dart';
import '../../features/admin/presentation/admin_listings_screen.dart';
import '../../features/admin/presentation/admin_transactions_screen.dart';
import '../../features/admin/presentation/admin_users_screen.dart';
import '../../features/auth/presentation/complete_profile_screen.dart';
import '../../features/auth/presentation/forgot_password_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/role_select_screen.dart';
import '../../features/auth/presentation/signup_screen.dart';
import '../../features/auth/presentation/splash_screen.dart';
import '../../features/buyer/presentation/buyer_dashboard_screen.dart';
import '../../features/buyer/presentation/buyer_market_screen.dart';
import '../../features/buyer/presentation/buyer_orders_screen.dart';
import '../../features/buyer/presentation/buyer_profile_screen.dart';
import '../../features/buyer/presentation/buyer_shell.dart';
import '../../features/buyer/presentation/buyer_trips_screen.dart';
import '../../features/buyer/presentation/crop_detail_screen.dart';
import '../../features/buyer/presentation/marketplace_browse_screen.dart';
import '../../features/farmer/presentation/add_cost_screen.dart';
import '../../features/farmer/presentation/add_crop_screen.dart';
import '../../features/farmer/presentation/farmer_crops_screen.dart';
import '../../features/farmer/presentation/farmer_dashboard_screen.dart';
import '../../features/farmer/presentation/farmer_orders_screen.dart';
import '../../features/farmer/presentation/farmer_price_screen.dart';
import '../../features/farmer/presentation/farmer_profile_screen.dart';
import '../../features/farmer/presentation/farmer_shell.dart';
import '../../features/farmer/presentation/sell_crop_screen.dart';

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
        builder: (_, __) => const MarketplaceBrowseScreen(),
      ),
      GoRoute(
        path: '/buyer/crop/:cropId',
        builder: (_, state) => CropDetailScreen(
          cropId: state.pathParameters['cropId']!,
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
        path: '/admin/listings',
        builder: (_, __) => const AdminListingsScreen(),
      ),
      GoRoute(
        path: '/admin/transactions',
        builder: (_, __) => const AdminTransactionsScreen(),
      ),
    ],
    errorBuilder: (_, state) => Scaffold(
      appBar: AppBar(title: const Text('Not found')),
      body: Center(child: Text('পথ পাওয়া যায়নি: ${state.matchedLocation}')),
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
