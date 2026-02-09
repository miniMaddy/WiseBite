import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:wisebite_app/providers/inventory_provider.dart';
import 'package:wisebite_app/providers/meal_history_provider.dart';
import 'package:wisebite_app/screens/tabs/home_tab.dart';
import 'package:wisebite_app/screens/tabs/inventory_tab.dart';
import 'package:wisebite_app/screens/tabs/meal_history_tab.dart';
import 'package:wisebite_app/screens/tabs/settings_tab.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final inventoryProvider = context.read<InventoryProvider>();
    final mealHistoryProvider = context.read<MealHistoryProvider>();

    await Future.wait([
      inventoryProvider.loadIngredients(),
      mealHistoryProvider.loadMeals(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final tabs = [
      const HomeTab(),
      const InventoryTab(),
      const MealHistoryTab(),
      const SettingsTab(),
    ];

    return Scaffold(
      body: tabs[_selectedIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.shopping_cart),
            label: 'Inventory',
          ),
          NavigationDestination(
            icon: Icon(Icons.history),
            label: 'History',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
