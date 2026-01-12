import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'services/auth_service.dart';
import 'services/rules_service.dart';
import 'services/connectivity_service.dart';
import 'screens/splash_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/sign_in_screen.dart';
import 'controllers/sign_in_controller.dart';
import 'controllers/dashboard_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens/courier_insights_screen.dart';
import 'screens/courier_companies_screen.dart';
import 'screens/add_courier_company_screen.dart';
import 'screens/notification_screen.dart';
import 'screens/add_notification_screen.dart';
import 'screens/menu.dart';
import 'screens/help_videos_screen.dart';
import 'screens/order_list_screen.dart';
import 'screens/report.dart';
import 'screens/profile_screen.dart';
import 'controllers/help_video_controller.dart';
import 'screens/courier_performance_screen.dart';
import 'screens/picklist_screen.dart';
import 'screens/general_settings_screen.dart';
import 'screens/onboarding_screen.dart';

void main() {
  
  Get.put(ConnectivityService(), permanent: true);
  runApp(const MyApp());
}

class InitialScreenSelector extends StatefulWidget {
  const InitialScreenSelector({Key? key}) : super(key: key);

  @override
  State<InitialScreenSelector> createState() => _InitialScreenSelectorState();
}

class _InitialScreenSelectorState extends State<InitialScreenSelector> {
  @override
  void initState() {
    super.initState();
    _determineInitialScreen();
  }

 Future<void> _determineInitialScreen() async {
    try {
      await Future.delayed(const Duration(seconds: 2));
      final prefs = await SharedPreferences.getInstance();
      final onboardingComplete = prefs.getBool('onboarding_complete') ?? false;
      if (!onboardingComplete) {
        Get.offAllNamed('/onboarding');
        return;
      }
      final rememberMe = prefs.getBool('remember_me') ?? false;
      final savedEmail = prefs.getString('remember_email') ?? '';
      final savedPassword = prefs.getString('remember_password') ?? '';
      if (rememberMe && savedEmail.isNotEmpty && savedPassword.isNotEmpty) {
        final authService = Get.find<AuthService>();
        final loginSuccess = await authService.login(savedEmail, savedPassword);
        if (loginSuccess) {
          await prefs.setBool('is_logged_in', true);
          Get.offAll(() => DashboardScreen());
          return;
        } else {
          await prefs.remove('remember_email');
          await prefs.remove('remember_password');
          await prefs.setBool('remember_me', false);
          await prefs.setBool('is_logged_in', false);
        }
      }
      Get.offAll(() => SignInScreen());
    } catch (e) {
      Get.offAll(() => SignInScreen());
    }
  }



  @override
  Widget build(BuildContext context) {
    return const SplashScreen();
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  
  @override
  Widget build(BuildContext context) {
    return MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(
            textScaler: TextScaler.noScaling, 
            boldText: false,
            devicePixelRatio: MediaQuery.of(context).devicePixelRatio * 0.5,
          ),
      child: GetMaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Orio',
      initialBinding: BindingsBuilder(() {
        Get.put(AuthService(), permanent: true);
        Get.put(RulesService(Get.find<AuthService>()), permanent: true);
        Get.put(ConnectivityService(), permanent: true);
        Get.put(SignInController());
        Get.put(DashboardController(), permanent: true);
        Get.put(HelpVideoController());
      }),
      getPages: [
        GetPage(name: '/dashboard', page: () => DashboardScreen()),
        GetPage(name: '/order-list', page: () => OrderListScreen()),
        GetPage(name: '/reports', page: () => ReportsScreen()),
        GetPage(name: '/courier-companies', page: () => CourierCompaniesScreen()),
        GetPage(name: '/add-courier', page: () => AddCourierCompanyScreen()),
        GetPage(name: '/notifications', page: () => NotificationScreen()),
        GetPage(name: '/add-notification', page: () => AddNotificationScreen()),
        GetPage(name: '/edit-notification', page: () {
          final args = Get.arguments;
          return AddNotificationScreen(isEdit: true, notification: args);
        }),
        GetPage(name: '/courier-insights', page: () => CourierInsightsScreen()),
        GetPage(name: '/menu', page: () => MenuScreen()),
        GetPage(name: '/help-videos', page: () => HelpVideosScreen()),
        GetPage(name: '/profile', page: () => ProfileScreen()),
        GetPage(name: '/sign-in', page: () => SignInScreen()),
        GetPage(name: '/courier-performance', page: () => CourierPerformanceScreen()),
        GetPage(name: '/picklist', page: () => PicklistScreen()),
        GetPage(name: '/general-settings', page: () => GeneralSettingsScreen()),
        GetPage(name: '/onboarding', page: () => OnboardingScreen()),
      ],
      unknownRoute: GetPage(
        name: '/notfound',
        page: () => Scaffold(
          body: Center(child: Text('Page not found or failed to build', style: TextStyle(fontSize: 20))),
        ),
      ),
      theme: ThemeData(
        
        
        
        
        
        
        
        
        
        
        
        
        
        
        
        colorScheme: ColorScheme.fromSeed(seedColor: Color(0xFF007AFF)),
        useMaterial3: true,
      ),
      home: const InitialScreenSelector(),
      ),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  
  
  

  
  
  
  

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  int _counter = 0;

  void _incrementCounter() {
    setState(() {
      
      
      
      
      
      _counter++;
    });
  }

  @override
  Widget build(BuildContext context) {
    
    
    
    
    
    
    return Scaffold(
      appBar: AppBar(
        
        
        
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        
        
        title: Text(widget.title),
      ),
      body: Center(
        
        
        child: Column(
          
          
          
          
          
          
          
          
          
          
          
          
          
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            const Text('You have pushed the button this many times:'),
            Text(
              '$_counter',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _incrementCounter,
        tooltip: 'Increment',
        child: const Icon(Icons.add),
      ), 
    );
  }
}
