import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/auth_models.dart';
import '../../core/models/payment_submission_models.dart';
import '../../features/auth/presentation/forgot_password_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/register_screen.dart';
import '../../features/auth/presentation/welcome_screen.dart';
import '../../features/auth/providers/auth_providers.dart';
import '../../features/lease_link/presentation/lease_link_screen.dart';
import '../../features/notifications/presentation/notifications_screen.dart';
import '../../features/owner/dashboard/presentation/owner_dashboard_screen.dart';
import '../../features/owner/dashboard/presentation/pending_actions_screen.dart';
import '../../features/owner/leases/presentation/owner_leases_screen.dart';
import '../../features/owner/payments/presentation/owner_payments_screen.dart';
import '../../features/owner/profile/presentation/owner_profile_screen.dart';
import '../../features/owner/properties/presentation/add_property_screen.dart';
import '../../features/owner/properties/presentation/owner_properties_screen.dart';
import '../../features/owner/reminders/presentation/owner_reminders_screen.dart';
import '../../features/owner/tenant_search/presentation/tenant_nid_search_screen.dart';
import '../../features/owner/widgets/owner_shell.dart';
import '../../features/tenant/browse_properties/presentation/browse_properties_screen.dart';
import '../../features/tenant/history/presentation/tenant_history_screen.dart';
import '../../features/tenant/lease_review/presentation/lease_review_screen.dart';
import '../../features/tenant/nid_verification/presentation/upload_nid_screen.dart';
import '../../features/tenant/owner_profile/presentation/owner_profile_screen.dart';
import '../../features/tenant/payments/presentation/payment_submission_screen.dart';
import '../../features/tenant/profile/presentation/tenant_profile_screen.dart';
import '../../features/tenant/property_detail/presentation/property_detail_screen.dart';
import '../../features/tenant/tenant_dashboard/presentation/tenant_dashboard_screen.dart';
import '../../features/tenant/widgets/tenant_shell.dart';

class AppRoutes {
  // Shared / Auth
  static const login = '/login';
  static const register = '/register';
  static const welcome = '/welcome';
  static const forgotPassword = '/forgot-password';
  static const uploadNid = '/tenant/upload-nid';
  static const notifications = '/notifications';
  static const leaseLinkPath = '/lease-link/:token';
  static String leaseLink(String token) => '/lease-link/$token';

  // Tenant routes (preserved)
  static const tenantDashboard = '/tenant/dashboard';
  static const browse = '/tenant/browse';
  static const history = '/tenant/history';
  static const payments = '/tenant/payments';
  static const profile = '/tenant/profile';
  // NEW UPDATE (Mini Phase 4.1 - View/Edit Own Verified NID from Quick Action)
  static const myNid = '/tenant/my-nid';
  static const leaseReview = '/tenant/lease-review';
  static const propertyDetailPath = '/tenant/property/:propertyId';
  static const ownerProfilePath = '/tenant/owner/:ownerId';
  static String propertyDetail(String id) => '/tenant/property/$id';
  static String ownerProfile(String id) => '/tenant/owner/$id';

  // Owner routes
  static const ownerDashboard = '/owner/dashboard';
  static const ownerProperties = '/owner/properties';
  static const ownerAddProperty = '/owner/properties/add';
  static const ownerLeases = '/owner/leases';
  static const ownerPayments = '/owner/payments';
  static const ownerAccountProfile = '/owner/profile';
  static const ownerTenantSearch = '/owner/tenant-search';
  static const ownerReminders = '/owner/reminders';
  static const ownerPendingActions = '/owner/pending-actions';
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final authRefresh = ValueNotifier(0);
  ref
    ..listen(authStateProvider, (_, _) => authRefresh.value++)
    ..onDispose(authRefresh.dispose);

  return GoRouter(
    initialLocation: AppRoutes.welcome,
    refreshListenable: authRefresh,
    redirect: (context, state) {
      final auth = ref.read(authStateProvider).value;
      final status = auth?.status ?? AuthStatus.unknown;
      final loc = state.matchedLocation;

      final isAuthRoute = [
        AppRoutes.welcome,
        AppRoutes.login,
        AppRoutes.register,
        AppRoutes.forgotPassword,
      ].contains(loc);
      final isSetupRoute = loc == AppRoutes.uploadNid;

      if (status == AuthStatus.unauthenticated && !isAuthRoute) {
        return AppRoutes.welcome;
      }

      if (status == AuthStatus.authenticated) {
        final user = auth?.user;
        final setupDone = user?.profileSetupComplete ?? false;
        final isOwner = user?.accountType == AccountType.propertyOwner;
        final homeRoute =
            isOwner ? AppRoutes.ownerDashboard : AppRoutes.tenantDashboard;

        // If account is new/unverified -> force shared NID upload screen
        if (!setupDone && !isSetupRoute) {
          return AppRoutes.uploadNid;
        }

        // If setup is complete and on auth or setup route -> route to active role home
        if (setupDone && (isAuthRoute || isSetupRoute)) {
          return homeRoute;
        }

        // Role guards
        if (setupDone && isOwner && loc.startsWith('/tenant/')) {
          return AppRoutes.ownerDashboard;
        }
        if (setupDone && !isOwner && loc.startsWith('/owner/')) {
          return AppRoutes.tenantDashboard;
        }
      }
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.welcome,
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: AppRoutes.uploadNid,
        builder: (context, state) => const UploadNidScreen(),
      ),
      GoRoute(
        path: AppRoutes.notifications,
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: AppRoutes.leaseLinkPath,
        builder: (context, state) => LeaseLinkResolverScreen(
          token: state.pathParameters['token'] ?? '',
        ),
      ),

      // ── Tenant routes (preserved) ──
      GoRoute(
        path: AppRoutes.tenantDashboard,
        builder: (context, state) => const TenantShell(
          currentIndex: 0,
          child: TenantDashboardScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.browse,
        builder: (context, state) => const TenantShell(
          currentIndex: 1,
          child: BrowsePropertiesScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.history,
        builder: (context, state) => const TenantShell(
          currentIndex: 2,
          child: TenantHistoryScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.payments,
        builder: (context, state) => TenantShell(
          currentIndex: 3,
          child: PaymentSubmissionScreen(
            initialMode: state.uri.queryParameters['mode'] == 'cash'
                ? SubmissionMode.cashHandover
                : SubmissionMode.digitalProof,
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.profile,
        builder: (context, state) => const TenantShell(
          currentIndex: 4,
          child: TenantProfileScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.propertyDetailPath,
        builder: (context, state) => PropertyDetailScreen(
          propertyId: state.pathParameters['propertyId']!,
        ),
      ),
      GoRoute(
        path: AppRoutes.ownerProfilePath,
        builder: (context, state) => OwnerProfileScreen(
          ownerId: state.pathParameters['ownerId']!,
        ),
      ),
      GoRoute(
        path: AppRoutes.leaseReview,
        builder: (context, state) => const LeaseReviewScreen(),
      ),
      // NEW UPDATE (Mini Phase 4.1 - View/Edit Own Verified NID from Quick Action)
      GoRoute(
        path: AppRoutes.myNid,
        builder: (context, state) => const UploadNidScreen(viewExisting: true),
      ),

      // ── Owner routes ──
      GoRoute(
        path: AppRoutes.ownerDashboard,
        builder: (context, state) => const OwnerShell(
          currentIndex: 0,
          child: OwnerDashboardScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.ownerProperties,
        builder: (context, state) => const OwnerShell(
          currentIndex: 1,
          child: OwnerPropertiesScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.ownerLeases,
        builder: (context, state) => const OwnerShell(
          currentIndex: 2,
          child: OwnerLeasesScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.ownerPayments,
        builder: (context, state) => const OwnerShell(
          currentIndex: 3,
          child: OwnerPaymentsScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.ownerAccountProfile,
        builder: (context, state) => const OwnerShell(
          currentIndex: 4,
          child: OwnerAccountProfileScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.ownerAddProperty,
        builder: (context, state) => const AddPropertyScreen(),
      ),
      GoRoute(
        path: AppRoutes.ownerTenantSearch,
        builder: (context, state) => const TenantNidSearchScreen(),
      ),
      GoRoute(
        path: AppRoutes.ownerReminders,
        builder: (context, state) => const OwnerRemindersScreen(),
      ),
      GoRoute(
        path: AppRoutes.ownerPendingActions,
        builder: (context, state) => const PendingActionsScreen(),
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(child: Text('Route not found: ${state.uri}')),
    ),
  );
});
