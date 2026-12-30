import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:trip_bank/features/auth/presentation/pages/login_view.dart';


import '../features/auth/data/repositories/auth_repository.dart';

import '../features/core/presentation/widgets/scaffold_with_appbar.dart';
import '../features/core/router/app_service.dart';
import '../features/core/services/login_provider.dart';


final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>(
  debugLabel: 'root',
);
final GlobalKey<NavigatorState> _shellNavigatorKey = GlobalKey<NavigatorState>(
  debugLabel: 'shell',
);

class MyApp extends StatefulWidget {
  MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final LoginInfo _loginInfo = LoginInfo();
  late final GoRouter router;

  @override
  void initState() {
    super.initState();

    router = GoRouter(
      navigatorKey: AppService.instance.navigatorKey,
      initialLocation: LoginView.route,
      refreshListenable: AppService.instance,
      debugLogDiagnostics: true,

      /* redirect: (context, state) {
        final isLoggedIn = AppService.instance.isLoggedIn;

        // Debug prints
        debugPrint("🔄 GoRouter redirect called");
        debugPrint("➡️ matchedLocation: ${state.matchedLocation}");
        debugPrint("➡️ isLoggedIn: $isLoggedIn");

        if (state.matchedLocation == SplashView.route) {
          debugPrint("✅ Stay on Splash");
          return null;
        }

        if (!isLoggedIn) {
          if (state.matchedLocation != OnboardingView.route &&
              state.matchedLocation != LoginView.route &&
              state.matchedLocation != SignupView.route &&
              state.matchedLocation != ForgotPasswordView.route &&
              state.matchedLocation != HomeView.route &&
              state.matchedLocation != ChatbotView.route &&
              state.matchedLocation != CoachSuggestionView.route &&
              state.matchedLocation != FeaturesView.route &&
              state.matchedLocation != FaithView.route &&
              state.matchedLocation != WelcomePage.route &&
              state.matchedLocation != PrefaranceSetupPage.route &&
              state.matchedLocation != ProfilePage.route &&
              state.matchedLocation != LanguageSelectionPage.route &&
              state.matchedLocation != LanguageSelectionPage.route &&
              state.matchedLocation != TermsView.route &&
              state.matchedLocation != NotificationPage.route &&
              state.matchedLocation != SettingsPage.route &&
              state.matchedLocation != AccountPage.route &&
              state.matchedLocation != SubscriptionPage.route &&
              state.matchedLocation != JournalPage.route &&
              state.matchedLocation != SessionPrayerView.route &&
              state.matchedLocation != MindToolDetailsView.route &&
              state.matchedLocation != BreathingPage.route &&
              state.matchedLocation != AffirmationPage.route &&
              state.matchedLocation != CreateJournal.route &&
              state.matchedLocation != VisualsPage.route &&
              state.matchedLocation != GroundingView.route &&
              state.matchedLocation != GamificationPage.route &&
              state.matchedLocation != MusicTherapyScreen.route &&
              state.matchedLocation != NowPlayingScreen.route &&
              state.matchedLocation != MirrorTalkPage.route) {
            return OnboardingView.route; // redirect
          }
          return null; // do nothing
        }

        // Logged in but trying to open onboarding → block
        if (isLoggedIn && state.matchedLocation == OnboardingView.route) {
          debugPrint(
            '🔒 Logged in, cannot access Onboarding → redirecting to Home',
          );
          return LoginView.route; // or your dashboard route
        }

        debugPrint('✅ No redirect needed');
        return null;
      },*/
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) =>
              LayoutScaffold(navigationShell: navigationShell),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: LoginView.route,
                  pageBuilder: (context, state) =>
                      MaterialPage(child: LoginView()),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: LoginView.route,
                  pageBuilder: (context, state) =>
                      const MaterialPage(child: LoginView()),
                ),
              ],
            ),

          ],
        ),

        GoRoute(
          path: LoginView.route,
          pageBuilder: (context, state) =>
              const MaterialPage(child: LoginView()),
        ),

        GoRoute(
          path: LoginView.route,
          pageBuilder: (context, state) =>
              const MaterialPage(child: LoginView()),
        ),

      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
       /* BlocProvider(
          create: (context) => AuthBloc(authRepository: AuthRepository()),
        ),*/

      ],
      child: ScreenUtilInit(
        designSize: const Size(375, 844),
        minTextAdapt: true,
        splitScreenMode: true,
        ensureScreenSize: true,
        child: MaterialApp.router(
          debugShowCheckedModeBanner: false,
          //supportedLocales: L10n.all,
          localizationsDelegates: const [FlutterQuillLocalizations.delegate],
          locale: const Locale('en'),
          supportedLocales: const [Locale('en')],
          routerConfig: router,
          themeMode: ThemeMode.system,
          title: 'Trip Bank',
        ),
      ),
    );
  }
}
