import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'route_paths.dart';
import '../../logic/dashboard/dashboard_bloc.dart';
import '../../logic/coupons/coupon_bloc.dart';
import '../../logic/banners/banner_bloc.dart';
import '../../logic/orders/order_bloc.dart';
import '../../logic/collections/collection_bloc.dart';
import '../../logic/categories/category_bloc.dart';
import '../../logic/products/product_bloc.dart';
import '../../logic/auth/auth_bloc.dart';
import '../../logic/auth/auth_state.dart';
import '../../models/product_model.dart';
import '../../models/order_model.dart';
import '../../presentation/widgets/app_shell.dart';
import '../../presentation/views/login_view.dart';
import '../../presentation/views/admin_password_reset_view.dart';
import '../../presentation/views/dashboard_view.dart';
import '../../presentation/views/products_view.dart';
import '../../presentation/views/blogs_view.dart';
import '../../presentation/views/product_details_view.dart';
import '../../presentation/views/product_edit_view.dart';
// import '../../presentation/views/categories_view.dart';
// import '../../presentation/views/banners_view.dart';
import '../../presentation/views/coupons_view.dart';
import '../../presentation/views/orders_view.dart';
import '../../presentation/views/customers_view.dart';
import '../../presentation/views/order_details_view.dart';
import '../../presentation/views/pricing_policy_view.dart';
import '../../presentation/views/support_policy_view.dart';
// import '../../presentation/views/customization_view.dart';

class GoRouterRefreshStream extends ChangeNotifier {
  late final StreamSubscription<dynamic> _subscription;

  GoRouterRefreshStream(Stream<dynamic> stream) {
    _subscription = stream.listen((_) => notifyListeners());
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

class AppRouter {
  static GoRouter createRouter(AuthBloc authBloc) {
    final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');
    final shellNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'shell');

    return GoRouter(
      navigatorKey: rootNavigatorKey,
      initialLocation: RoutePaths.login,
      refreshListenable: GoRouterRefreshStream(authBloc.stream),
      redirect: (context, state) {
        final authState = authBloc.state;
        final isLoggingIn = state.matchedLocation == RoutePaths.login;
        final isResettingPassword =
            state.matchedLocation == RoutePaths.resetPassword;
        final isPublicAuthRoute = isLoggingIn || isResettingPassword;

        final isAuthenticated = authState.isAuthenticated;

        if (authState.status == AuthStatus.loading) {
          return isPublicAuthRoute ? null : RoutePaths.login;
        }

        if (!isAuthenticated && !isPublicAuthRoute) {
          return RoutePaths.login;
        }

        if (isAuthenticated && isPublicAuthRoute) {
          return RoutePaths.dashboard;
        }

        return null;
      },
      routes: [
        GoRoute(
          path: RoutePaths.login,
          pageBuilder: (context, state) => const NoTransitionPage(
            child: LoginView(),
          ),
        ),
        GoRoute(
          path: RoutePaths.resetPassword,
          pageBuilder: (context, state) => NoTransitionPage(
            child: AdminPasswordResetView(
              email: state.uri.queryParameters['email'] ?? '',
              token: state.uri.queryParameters['token'] ?? '',
            ),
          ),
        ),
        ShellRoute(
          navigatorKey: shellNavigatorKey,
          builder: (context, state, child) {
            final repository = authBloc.repository;
            return BlocBuilder<AuthBloc, AuthState>(
              bloc: authBloc,
              buildWhen: (previous, current) =>
                  previous.isAuthenticated != current.isAuthenticated,
              builder: (context, auth) {
                if (!auth.isAuthenticated) return const SizedBox.shrink();
                return MultiBlocProvider(
                  providers: [
                    BlocProvider<ProductBloc>(
                        create: (_) => ProductBloc(repository: repository)),
                    BlocProvider<CategoryBloc>(
                        create: (_) => CategoryBloc(repository: repository)),
                    BlocProvider<CollectionBloc>(
                        create: (_) => CollectionBloc(repository: repository)),
                    BlocProvider<OrderBloc>(
                        create: (_) => OrderBloc(
                              repository: repository,
                              refreshSignals: authBloc.resourceChangedStream,
                            )),
                    BlocProvider<BannerBloc>(
                        create: (_) => BannerBloc(repository: repository)),
                    BlocProvider<CouponBloc>(
                        create: (_) => CouponBloc(repository: repository)),
                    BlocProvider<DashboardBloc>(
                        create: (_) => DashboardBloc(
                              repository: repository,
                              refreshSignals: authBloc.resourceChangedStream,
                            )),
                  ],
                  child: AppShell(
                      currentPath: state.matchedLocation, child: child),
                );
              },
            );
          },
          routes: [
            GoRoute(
              path: RoutePaths.dashboard,
              pageBuilder: (context, state) => const NoTransitionPage(
                child: DashboardView(),
              ),
            ),
            GoRoute(
              path: RoutePaths.products,
              pageBuilder: (context, state) {
                final tabStr = state.uri.queryParameters['tab'];
                final tabIndex = int.tryParse(tabStr ?? '') ?? 0;
                return NoTransitionPage(
                  child: ProductsView(
                    key: ValueKey('products_tab_$tabIndex'),
                    initialTabIndex: tabIndex,
                  ),
                );
              },
            ),
            GoRoute(
              path: RoutePaths.categories,
              redirect: (context, state) => '${RoutePaths.products}?tab=1',
            ),
            GoRoute(
              path: '/collections',
              redirect: (context, state) => '${RoutePaths.products}?tab=2',
            ),
            GoRoute(
              path: RoutePaths.banners,
              redirect: (context, state) => '${RoutePaths.products}?tab=3',
            ),
            GoRoute(
              path: RoutePaths.blogs,
              builder: (context, state) => const BlogsView(),
            ),
            GoRoute(
              path: RoutePaths.coupons,
              builder: (context, state) => const CouponsView(),
            ),
            GoRoute(
              path: RoutePaths.customers,
              builder: (context, state) => CustomersView(
                refreshSignals: authBloc.resourceChangedStream,
              ),
            ),
            GoRoute(
              path: RoutePaths.customerDetails,
              builder: (context, state) {
                final id = state.pathParameters['id']!;
                return CustomerDetailsView(key: ValueKey(id), id: id);
              },
            ),
            GoRoute(
              path: RoutePaths.orders,
              pageBuilder: (context, state) => const NoTransitionPage(
                child: OrdersView(),
              ),
            ),
            GoRoute(
              path: RoutePaths.pricingPolicy,
              pageBuilder: (context, state) => const NoTransitionPage(
                child: PricingPolicyView(),
              ),
            ),
            GoRoute(
              path: RoutePaths.supportPolicies,
              pageBuilder: (context, state) => const NoTransitionPage(
                child: SupportPolicyView(),
              ),
            ),
            GoRoute(
              path: RoutePaths.orderDetails,
              pageBuilder: (context, state) {
                final orderId = state.pathParameters['id'] ?? '';
                final orderExtra = state.extra as OrderModel?;
                return NoTransitionPage(
                  child: OrderDetailsView(
                    orderId: orderId,
                    initialOrder: orderExtra,
                  ),
                );
              },
            ),
            GoRoute(
              path: RoutePaths.productNew,
              pageBuilder: (context, state) => const NoTransitionPage(
                child: ProductEditView(),
              ),
            ),
            GoRoute(
              path: RoutePaths.productDetails,
              pageBuilder: (context, state) {
                final productId = state.pathParameters['id'] ?? '';
                final productExtra =
                    ProductModel.fromRouteExtra(state.extra, productId);
                return NoTransitionPage(
                  key: state.pageKey,
                  child: ProductDetailsView(
                    productId: productId,
                    initialProduct: productExtra,
                  ),
                );
              },
            ),
            GoRoute(
              path: RoutePaths.productEdit,
              pageBuilder: (context, state) {
                final productId = state.pathParameters['id'] ?? '';
                final productExtra =
                    ProductModel.fromRouteExtra(state.extra, productId);
                return NoTransitionPage(
                  key: state.pageKey,
                  child: ProductEditView(
                    productId: productId,
                    initialProduct: productExtra,
                  ),
                );
              },
            ),
          ],
        ),
      ],
    );
  }
}
