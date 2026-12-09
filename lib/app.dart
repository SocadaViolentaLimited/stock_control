import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/animated_background.dart';
import 'core/widgets/glass_container.dart';
import 'features/access/presentation/access_screen.dart';
import 'features/auth/presentation/login_screen.dart';
import 'features/catalog/presentation/catalog_screen.dart';
import 'features/dashboard/presentation/dashboard_screen.dart';
import 'features/inventory/presentation/inventory_list_screen.dart';
import 'features/purchases/presentation/purchase_list_screen.dart';
import 'features/requests/presentation/request_create_screen.dart';
import 'features/requests/presentation/request_list_screen.dart';
import 'shared/providers/app_providers.dart';

class StockControlApp extends ConsumerWidget {
  const StockControlApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      title: 'StockControl',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      builder: (context, child) {
        return AnimatedBackground(child: child ?? const SizedBox.shrink());
      },
      home: const AuthGate(),
    );
  }
}

class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(currentProfileProvider);

    return profileAsync.when(
      loading: () => const Scaffold(backgroundColor: Colors.transparent, body: Center(child: CircularProgressIndicator())),
      error: (err, stack) => Scaffold(backgroundColor: Colors.transparent, body: Center(child: Text('Ошибка: $err'))),
      data: (profile) {
        if (profile == null) {
          return const LoginScreen();
        }
        return const MainLayout();
      },
    );
  }
}

class MainLayout extends ConsumerStatefulWidget {
  const MainLayout({super.key});

  @override
  ConsumerState<MainLayout> createState() => _MainLayoutState();
}

class _MainLayoutState extends ConsumerState<MainLayout> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(currentProfileProvider);
    final profile = profileAsync.value;

    if (profile == null) {
      return const Scaffold(
        backgroundColor: Colors.transparent,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    // --- СПИСОК ЭКРАНОВ (ВКЛАДОК) ---
    final screens = <Widget>[
      const DashboardScreen(),        // 0
      const CatalogScreen(),          // 1
      const InventoryListScreen(),    // 2
      // Закупки (только для снабженца и руководителя)
      if (profile.role == 'purchaser' || profile.role == 'manager')
        const PurchaseListScreen(),
      const RequestListScreen(),      // Заявки (все)
      // Доступ (только для руководителя)
      if (profile.role == 'manager')
        const AccessScreen(),
      _buildProfileScreen(context, ref, profile), // Профиль (всегда последний)
    ];

    // --- НАВИГАЦИЯ ---
    final destinations = <NavigationRailDestination>[
      const NavigationRailDestination(icon: Icon(Icons.dashboard), label: Text('Дашборд')),
      const NavigationRailDestination(icon: Icon(Icons.list), label: Text('Каталог')),
      const NavigationRailDestination(icon: Icon(Icons.fact_check), label: Text('Инвентаризация')),

      // Закупки
      if (profile.role == 'purchaser' || profile.role == 'manager')
        const NavigationRailDestination(icon: Icon(Icons.shopping_cart), label: Text('Закупки')),

      const NavigationRailDestination(icon: Icon(Icons.request_page), label: Text('Заявки')),

      // Доступ
      if (profile.role == 'manager')
        const NavigationRailDestination(icon: Icon(Icons.group), label: Text('Доступ')),

      const NavigationRailDestination(icon: Icon(Icons.person), label: Text('Профиль')),
    ];

    final isWide = MediaQuery.of(context).size.width > 800;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: isWide
          ? Row(
        children: [
          NavigationRail(
            selectedIndex: _currentIndex,
            onDestinationSelected: (int index) {
              setState(() => _currentIndex = index);
            },
            labelType: NavigationRailLabelType.all,
            backgroundColor: Colors.transparent,
            destinations: destinations,
          ),
          const VerticalDivider(thickness: 1, width: 1, color: Colors.white24),
          Expanded(child: screens[_currentIndex]),
        ],
      )
          : screens[_currentIndex],
      bottomNavigationBar: isWide
          ? null
          : NavigationBar(
        backgroundColor: const Color(0xFF0F172A).withOpacity(0.9),
        indicatorColor: Colors.blueAccent.withOpacity(0.3),
        selectedIndex: _currentIndex,
        onDestinationSelected: (int index) {
          setState(() => _currentIndex = index);
        },
        destinations: destinations.map((d) => NavigationDestination(
            icon: d.icon,
            label: (d.label as Text).data ?? ''
        )).toList(),
      ),
    );
  }

  Widget _buildProfileScreen(BuildContext context, WidgetRef ref, dynamic profile) {
    String getRoleName(String role) {
      switch (role) {
        case 'manager': return 'Руководитель';
        case 'storekeeper': return 'Кладовщик';
        case 'purchaser': return 'Снабженец';
        case 'employee': return 'Сотрудник';
        default: return role;
      }
    }

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: GlassContainer(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: 50,
                  backgroundColor: Colors.blueAccent.withOpacity(0.2),
                  backgroundImage: profile.avatarUrl != null ? NetworkImage(profile.avatarUrl!) : null,
                  child: profile.avatarUrl == null ? const Icon(Icons.person, size: 50, color: Colors.blueAccent) : null,
                ),
                const SizedBox(height: 24),
                Text(profile.fullName, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white), textAlign: TextAlign.center),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  decoration: BoxDecoration(color: Colors.blueAccent.withOpacity(0.2), borderRadius: BorderRadius.circular(20)),
                  child: Text(getRoleName(profile.role), style: const TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.bold)),
                ),
                const SizedBox(height: 40),

                if (profile.role == 'employee' || profile.role == 'manager') ...[
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RequestCreateScreen())),
                      icon: const Icon(Icons.add),
                      label: const Text('Создать заявку'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blueAccent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      await ref.read(authRepositoryProvider).logout();
                      ref.invalidate(currentProfileProvider);
                    },
                    icon: const Icon(Icons.exit_to_app, color: Colors.redAccent),
                    label: const Text('Выйти', style: TextStyle(color: Colors.redAccent)),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.redAccent),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}