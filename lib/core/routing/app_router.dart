import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/user_profile.dart';
import '../../data/services/providers.dart';
import '../../features/marketing/presentation/landing_screen.dart';
import '../../features/marketing/presentation/welcome_screen.dart';
import '../widgets/web_header.dart';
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
import '../../features/buyer/presentation/buyer_dashboard_screen.dart';
import '../../features/buyer/presentation/buyer_market_screen.dart';
import '../../features/buyer/presentation/buyer_orders_screen.dart';
import '../../features/buyer/presentation/buyer_profile_screen.dart';
import '../../features/buyer/presentation/buyer_shell.dart';
import '../../features/buyer/presentation/crop_detail_screen.dart';
import '../../features/buyer/presentation/marketplace_browse_screen.dart';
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
import '../../features/support/presentation/support_chat_screen.dart';
import '../../features/support/presentation/support_inbox_screen.dart';
import '../l10n/app_locale.dart';
import '../widgets/exit_scope.dart';

/// Central go_router setup. The redirect logic keeps unauth users on the
/// auth routes and auth'd users on their role-specific shell.
final appRouterProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authStateProvider);
  // Capture the full AsyncValue once via watch — the redirect
  // closure uses this snapshot instead of calling ref.read at
  // dispatch time. Riverpod throws "Cannot use ref functions after
  // the dependency of a provider changed but before the provider
  // rebuilt" if you ref.read inside a callback that fires during
  // a mid-rebuild notification (which sign-out triggers).
  final profileAsync = ref.watch(currentUserProvider);
  final me = profileAsync.valueOrNull;

  return GoRouter(
    // Web users hit `/` first; native users go through /splash so the
    // splash screen has time to gate on the auth stream's first value.
    initialLocation: kIsWeb ? '/' : '/splash',
    refreshListenable: _AuthRefresh(ref),
    redirect: (context, state) {
      final loc = state.matchedLocation;
      final signedIn = authState.valueOrNull != null;
      final isPublicWebRoute = kIsWeb && (loc == '/' || loc == '/landing');

      // Waiting for auth stream to emit its first value.
      if (authState.isLoading) {
        if (isPublicWebRoute || loc == '/splash') return null;
        return '/splash';
      }

      final isAuthRoute =
          loc == '/splash' ||
          loc == '/login' ||
          loc == '/role' ||
          loc == '/signup' ||
          loc == '/forgot' ||
          loc == '/';
      if (!signedIn) {
        // Web visitors land on the onboarding gate at `/`, then move
        // on to `/landing` if they've already seen it. Deep-linking to
        // either public page stays there. Native apps don't use these
        // routes.
        if (isPublicWebRoute) return null;
        return isAuthRoute && loc != '/splash' && loc != '/'
            ? null
            : (kIsWeb ? '/' : '/role');
      }

      // Signed in but Firestore profile not loaded yet — wait it out
      // on /splash. Only bounce to /complete-profile when the profile
      // stream has both settled AND confirmed-missing (hasValue true,
      // value null, and not still loading). currentUserProvider stays
      // in loading state until the very first emit so we don't fire
      // on the brief gap between auth resolving and watchProfile
      // subscribing — that gap was bouncing every refresh + every
      // Continue-with-Google sign-in to /complete-profile. Reads the
      // captured profileAsync from the provider scope above instead
      // of ref.read'ing here (would crash mid-rebuild on sign-out).
      if (me == null) {
        final settled = !profileAsync.isLoading && profileAsync.hasValue;
        if (settled && profileAsync.value == null) {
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
        '/support',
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
        builder: (context, state, child) {
          final loc = state.matchedLocation;
          // Auth + landing routes never show the WebHeader — there's
          // no signed-in user to surface tabs / a profile menu for.
          const noHeaderRoutes = {
            '/',
            '/landing',
            '/splash',
            '/role',
            '/login',
            '/signup',
            '/forgot',
            '/complete-profile',
          };
          final showHeader = !noHeaderRoutes.contains(loc);
          return ExitScope(
            location: loc,
            child: showHeader && isWebHeaderActive(context)
                ? Column(
                    children: [
                      WebHeader(currentRoute: loc),
                      Expanded(child: child),
                    ],
                  )
                : child,
          );
        },
        routes: [
          GoRoute(path: '/splash', builder: (_, __) => const SplashScreen()),
          GoRoute(
            // Public web entry gate. First-time visitors see the
            // onboarding slideshow; returning visitors jump to /landing.
            path: '/',
            builder: (_, __) => const WelcomeGateScreen(),
          ),
          GoRoute(
            // Existing public marketing landing page stays available as a
            // separate route so the welcome gate can hand off to it.
            path: '/landing',
            builder: (_, __) => const LandingScreen(),
          ),
          GoRoute(path: '/role', builder: (_, __) => const RoleSelectScreen()),
          GoRoute(
            path: '/signup',
            builder: (_, state) =>
                SignupScreen(role: state.extra as UserRole? ?? UserRole.farmer),
          ),
          GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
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
            path: '/support',
            builder: (_, __) => const SupportChatScreen(),
          ),
          GoRoute(
            path: '/rate-order/:orderId',
            builder: (_, state) =>
                RateOrderScreen(orderId: state.pathParameters['orderId']!),
          ),

          // ── Farmer shell ─────────────────────────────────────────────────
          ShellRoute(
            builder: (context, state, child) =>
                FarmerShell(location: state.matchedLocation, child: child),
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
            builder: (_, state) =>
                EditCropScreen(cropId: state.pathParameters['cropId']!),
          ),
          GoRoute(
            path: '/farmer/crop/:cropId/history',
            builder: (_, state) =>
                CropHistoryScreen(cropId: state.pathParameters['cropId']!),
          ),
          GoRoute(
            path: '/farmer/order/:orderId',
            builder: (_, state) =>
                OrderDetailScreen(orderId: state.pathParameters['orderId']!),
          ),

          // ── Buyer shell ──────────────────────────────────────────────────
          ShellRoute(
            builder: (context, state, child) =>
                BuyerShell(location: state.matchedLocation, child: child),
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
            builder: (_, state) =>
                CropDetailScreen(cropId: state.pathParameters['cropId']!),
          ),
          GoRoute(
            path: '/buyer/order/:orderId',
            builder: (_, state) =>
                OrderDetailScreen(orderId: state.pathParameters['orderId']!),
          ),

          // ── Admin ────────────────────────────────────────────────────────
          GoRoute(
            path: '/admin',
            builder: (_, __) => const AdminDashboardScreen(),
          ),
          GoRoute(
            path: '/admin/users',
            builder: (_, state) {
              final raw = state.uri.queryParameters['role'];
              final initialRole = raw == null ? null : roleFromString(raw);
              // roleFromString defaults to farmer on null/unknown — treat the
              // missing param as "no filter" instead of silently farmer-only.
              return AdminUsersScreen(
                initialRoleFilter: raw == null ? null : initialRole,
              );
            },
          ),
          GoRoute(
            path: '/admin/users/:uid',
            builder: (_, state) =>
                AdminUserDetailScreen(uid: state.pathParameters['uid']!),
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
          GoRoute(
            path: '/admin/support',
            builder: (_, __) => const SupportInboxScreen(),
          ),
          GoRoute(
            path: '/admin/support/:uid',
            builder: (_, state) =>
                SupportChatScreen(userId: state.pathParameters['uid']!),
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
