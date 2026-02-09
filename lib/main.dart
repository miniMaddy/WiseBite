import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:wisebite_app/providers/user_provider.dart';
import 'package:wisebite_app/providers/inventory_provider.dart';
import 'package:wisebite_app/providers/recipe_provider.dart';
import 'package:wisebite_app/providers/meal_history_provider.dart';
import 'package:wisebite_app/providers/device_provider.dart';
import 'package:wisebite_app/screens/onboarding/welcome_screen.dart';
import 'package:wisebite_app/screens/onboarding/device_registration_screen.dart';
import 'package:wisebite_app/screens/home_screen.dart';
import 'package:wisebite_app/services/database_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize database
  await DatabaseService.instance.database;
  
  runApp(const WiseBiteApp());
}

class WiseBiteApp extends StatelessWidget {
  const WiseBiteApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => DeviceProvider()),
        ChangeNotifierProvider(create: (_) => UserProvider()),
        ChangeNotifierProvider(create: (_) => InventoryProvider()),
        ChangeNotifierProvider(create: (_) => RecipeProvider()),
        ChangeNotifierProvider(create: (_) => MealHistoryProvider()),
      ],
      child: MaterialApp(
        title: 'WiseBite',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF10B981),
            brightness: Brightness.light,
          ),
          useMaterial3: true,
          typography: Typography.material2021(
            platform: TargetPlatform.android,
          ),
        ),
        darkTheme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF10B981),
            brightness: Brightness.dark,
          ),
          useMaterial3: true,
          typography: Typography.material2021(
            platform: TargetPlatform.android,
          ),
        ),
        themeMode: ThemeMode.system,
        home: Consumer2<DeviceProvider, UserProvider>(
          builder: (context, deviceProvider, userProvider, _) {
            // First check device registration
            return FutureBuilder<void>(
              future: deviceProvider.checkRegistration(),
              builder: (context, regSnapshot) {
                if (regSnapshot.connectionState == ConnectionState.waiting) {
                  return const Scaffold(
                    body: Center(child: CircularProgressIndicator()),
                  );
                }

                // If device not registered, show registration screen
                if (!deviceProvider.isRegistered) {
                  return const DeviceRegistrationScreen();
                }

                // Then check user onboarding
                return FutureBuilder<bool>(
                  future: userProvider.hasCompletedOnboarding(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Scaffold(
                        body: Center(child: CircularProgressIndicator()),
                      );
                    }
                    
                    if (snapshot.data == true) {
                      return const HomeScreen();
                    } else {
                      return const WelcomeScreen();
                    }
                  },
                );
              },
            );
          },
        ),
      ),
    );
  }
}
