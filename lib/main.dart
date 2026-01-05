import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_prevent_screenshot/disablescreenshot.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';
import 'package:spyda_music/core/unit/app_preferences.dart';
import 'package:spyda_music/core/widgets/player/player_controller.dart';
import 'package:spyda_music/core/widgets/subscription_widget.dart';
import 'package:spyda_music/features/album/album_screen.dart';
import 'package:spyda_music/features/artists/featured_artists_screen.dart';
import 'package:spyda_music/features/auth/forgot_password/forgot_password_screen.dart';
import 'package:spyda_music/features/auth/login/login_screen.dart';
import 'package:spyda_music/features/auth/register/register_screen.dart';
import 'package:spyda_music/features/cart/cart_screen.dart';
import 'package:spyda_music/features/create_playlist/add_playlist_screen.dart';
import 'package:spyda_music/features/create_playlist/playlist_screen.dart';
import 'package:spyda_music/features/dashboard/dashboard_screen.dart';
import 'package:spyda_music/features/downloads/downloads_screen.dart';
import 'package:spyda_music/features/merchandise/apparel_detail_screen.dart';
import 'package:spyda_music/features/merchandise/apparel_list_screen.dart';
import 'package:spyda_music/features/merchandise/promotional_detail_screen.dart';
import 'package:spyda_music/features/merchandise/promotional_list_screen.dart';
import 'package:spyda_music/features/merchandise/vinyl_detail_screen.dart';
import 'package:spyda_music/features/merchandise/vinyl_list_screen.dart';
import 'package:spyda_music/features/nft/nfts_screen.dart';
import 'package:spyda_music/features/payment/package_list_screen.dart';
import 'package:spyda_music/features/screens/videos_screen.dart';
import 'package:spyda_music/onboarding/onboarding_screen.dart';
import 'package:spyda_music/services/api_service.dart';
import 'package:spyda_music/services/app_state.dart';
import 'package:spyda_music/services/cart_provider.dart';
import 'package:spyda_music/providers/download_provider.dart';
import 'package:spyda_music/services/user_provider.dart';
import 'package:spyda_music/splash/splash_screen.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:spyda_music/onboarding/terms_screen.dart';
import 'package:spyda_music/services/app_update_service.dart';

// Create an instance of FlutterPreventScreenshot
final _flutterPreventScreenshot = FlutterPreventScreenshot.instance;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 🔒 ✅ LOCK ENTIRE APP TO PORTRAIT ONLY
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);

  // ✅ OPTIONAL: helps reduce first-frame flashes on some devices
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    systemNavigationBarColor: Colors.black,
    systemNavigationBarIconBrightness: Brightness.light,
    statusBarIconBrightness: Brightness.light,
  ));

  // Set up Stripe
  Stripe.publishableKey = 'your_publishable_key_here';

  // Block screenshots when app starts
  await _blockScreenshots();

  // Check both onboarding and terms status
  final results = await Future.wait([
    AppPreferences.isFirstLaunch(),
    AppPreferences.isTermsAccepted(),
  ]);
  final isFirstLaunch = results[0];
  final isTermsAccepted = results[1];

  final appState = AppState();
  await appState.initializeApp();

  // Create navigator key
  final navigatorKey = GlobalKey<NavigatorState>();

  runApp(
    MultiProvider(
      providers: [
        Provider(create: (_) => ApiService()),
        ChangeNotifierProvider(
          create: (_) => PlayerController(navigatorKey: navigatorKey),
        ),
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProvider.value(value: appState),
        ChangeNotifierProvider(create: (_) => UserProvider()),
        ChangeNotifierProvider(create: (_) => DownloadProvider()),
      ],
      child: MyApp(
        navigatorKey: navigatorKey,
        showOnboarding: isFirstLaunch,
        showTerms: !isTermsAccepted && !isFirstLaunch,
      ),
    ),
  );

  // Request notification permissions
  WidgetsBinding.instance.addPostFrameCallback((_) async {
    await _initializeNotificationPermissions();
  });
}

Future<void> _blockScreenshots() async {
  try {
    final result = await _flutterPreventScreenshot.screenshotOff();
    debugPrint('Screenshot blocking result: $result');
  } catch (e) {
    debugPrint('Failed to block screenshots: $e');
  }
}

Future<void> _unblockScreenshots() async {
  try {
    final result = await _flutterPreventScreenshot.screenshotOn();
    debugPrint('Screenshot unblocking result: $result');
  } catch (e) {
    debugPrint('Failed to unblock screenshots: $e');
  }
}

Future<void> _initializeNotificationPermissions() async {
  try {
    if (Platform.isAndroid || Platform.isIOS) {
      final status = await Permission.notification.status;
      if (!status.isGranted) {
        await Permission.notification.request();
      }
    }
  } catch (e) {
    debugPrint('Permission error: $e');
  }
}

class MyApp extends StatefulWidget {
  final GlobalKey<NavigatorState> navigatorKey;
  final bool showOnboarding;
  final bool showTerms;

  const MyApp({
    Key? key,
    required this.navigatorKey,
    required this.showOnboarding,
    required this.showTerms,
  }) : super(key: key);

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  late Timer _subscriptionCheckTimer;
  late Timer _updateCheckTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _setupSubscriptionChecks();
    _setupUpdateChecks();
  }

  @override
  void dispose() {
    _subscriptionCheckTimer.cancel();
    _updateCheckTimer.cancel();
    _unblockScreenshots();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        _blockScreenshots();
        _checkForUpdate();
        break;
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
        break;
      case AppLifecycleState.detached:
        _unblockScreenshots();
        break;
      case AppLifecycleState.hidden:
        break;
    }
  }

  void _setupSubscriptionChecks() {
    const checkInterval = Duration(hours: 1);
    _subscriptionCheckTimer = Timer.periodic(checkInterval, (timer) async {
      final context = widget.navigatorKey.currentContext;
      if (context == null) return;

      final appState = Provider.of<AppState>(context, listen: false);
      await appState.checkSubscriptionStatus();

      if (!appState.isSubscribed && mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const PackageListScreen()),
              (route) => false,
        );
      }
    });
  }

  void _setupUpdateChecks() {
    const updateCheckInterval = Duration(hours: 24);
    _updateCheckTimer = Timer.periodic(updateCheckInterval, (timer) {
      _checkForUpdate();
    });

    Future.delayed(const Duration(seconds: 5), () {
      _checkForUpdate();
    });
  }

  void _checkForUpdate() {
    final context = widget.navigatorKey.currentContext;
    if (context != null && mounted) {
      AppUpdateService.checkForUpdate(context: context);
    }
  }

  Future<void> _blockScreenshots() async {
    try {
      final result = await _flutterPreventScreenshot.screenshotOff();
      debugPrint('Screenshot blocking result: $result');
    } catch (e) {
      debugPrint('Failed to block screenshots: $e');
    }
  }

  Future<void> _unblockScreenshots() async {
    try {
      final result = await _flutterPreventScreenshot.screenshotOn();
      debugPrint('Screenshot unblocking result: $result');
    } catch (e) {
      debugPrint('Failed to unblock screenshots: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(450, 850),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (_, child) {
        return MaterialApp(
          title: 'Spy-da Music',
          debugShowCheckedModeBanner: false,
          navigatorKey: widget.navigatorKey,

          // ✅ KEY CHANGES TO STOP WHITE FLASH
          theme: ThemeData(
            brightness: Brightness.dark,

            // Your existing colors
            primaryColor: Colors.red,

            // Already had this:
            scaffoldBackgroundColor: Colors.black,

            // ✅ ADD THESE (fixes route/background flashes)
            canvasColor: Colors.black,
            dialogBackgroundColor: Colors.black,

            // ✅ Material 3 surface defaults can be light unless explicitly dark
            colorScheme: const ColorScheme.dark(
              primary: Colors.red,
              surface: Colors.black,
              background: Colors.black,
            ),

            appBarTheme: const AppBarTheme(
              backgroundColor: Colors.black,
              elevation: 0,
              iconTheme: IconThemeData(color: Colors.white),
              foregroundColor: Colors.white,
            ),

            textTheme: const TextTheme(
              bodyLarge: TextStyle(color: Colors.white),
              bodyMedium: TextStyle(color: Colors.white),
            ),
          ),

          home: widget.showOnboarding
              ? const OnboardingScreen()
              : widget.showTerms
              ? const TermsScreen()
              : const SplashScreen(),
          routes: {
            '/login': (context) => const LoginScreen(),
            '/register': (context) => const RegisterScreen(),
            '/forgot-password': (context) => const ForgotPasswordScreen(),
            '/dashboard': (context) => SubscriptionGuard(
              child: DashboardScreen(
                loginResponse: Provider.of<AppState>(context).authState,
              ),
            ),
            '/nfts': (context) => SubscriptionGuard(child: const NFTsScreen()),
            '/featured-artists': (context) =>
                SubscriptionGuard(child: const FeaturedArtistsScreen()),
            '/albums': (context) => SubscriptionGuard(child: const AlbumScreen()),
            '/playlist': (context) =>
                SubscriptionGuard(child: const PlaylistScreen()),
            '/create_playlist': (context) =>
                SubscriptionGuard(child: const CreatePlaylistScreen()),
            '/videos': (context) =>
                SubscriptionGuard(child: const VideosScreen()),
            '/downloads': (context) =>
                SubscriptionGuard(child: const DownloadsScreen()),
            '/apparel': (context) =>
                SubscriptionGuard(child: const ApparelListScreen()),
            '/apparel/detail': (context) {
              final args = ModalRoute.of(context)!.settings.arguments as Map;
              return SubscriptionGuard(
                child: ApparelDetailScreen(productId: args['productId']),
              );
            },
            '/vinyl': (context) =>
                SubscriptionGuard(child: const VinylListScreen()),
            '/vinyl/detail': (context) {
              final args = ModalRoute.of(context)!.settings.arguments as Map;
              return SubscriptionGuard(
                child: VinylDetailScreen(productId: args['productId']),
              );
            },
            '/promotional': (context) =>
                SubscriptionGuard(child: const PromotionalListScreen()),
            '/promotional/detail': (context) {
              final args = ModalRoute.of(context)!.settings.arguments as Map;
              return SubscriptionGuard(
                child: PromotionalDetailScreen(productId: args['productId']),
              );
            },
            '/cart': (context) => const CartScreen(),
            '/packages': (context) => const PackageListScreen(),
            '/terms': (context) => const TermsScreen(),
          },
        );
      },
    );
  }
}
