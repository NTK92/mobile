import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../facade/coffee_shop_facade.dart';
import '../models/cart.dart';
import 'about_screen.dart';
import 'cart_tab.dart';
import 'menu_tab.dart';
import 'orders_tab.dart';

/// Главный экран: AppBar + три вкладки (Меню / Корзина / Заказы) + нижняя навигация.
///
/// StatefulWidget, потому что хранит изменяемое состояние — номер открытой вкладки.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.facade});

  final CoffeeShopFacade facade;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tabIndex = 0;

  static const _titles = ['Кофейня «КофеКофе»', 'Корзина', 'Мои заказы'];

  /// setState сообщает Flutter, что состояние изменилось и нужно перерисовать экран.
  void _openTab(int index) => setState(() => _tabIndex = index);

  void _toggleOffline(bool offline) {
    AppConfig.offlineMode.value = !offline;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(!offline
            ? 'Режим «нет сети» включён: сервер недоступен'
            : 'Сеть снова доступна'),
      ));
  }

  @override
  Widget build(BuildContext context) {
    final facade = widget.facade; // `widget` — ссылка на сам StatefulWidget с параметрами

    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_tabIndex]),
        actions: [
          // Кнопка-переключатель «нет сети» (для демонстрации обработки ошибок).
          // ValueListenableBuilder перестраивает только эту кнопку при смене значения.
          ValueListenableBuilder<bool>(
            valueListenable: AppConfig.offlineMode,
            builder: (context, offline, _) => IconButton(
              tooltip: offline ? 'Включить сеть' : 'Имитировать отсутствие сети',
              icon: Icon(
                offline ? Icons.wifi_off : Icons.wifi,
                color: offline ? Colors.red : null,
              ),
              onPressed: () => _toggleOffline(offline),
            ),
          ),
          IconButton(
            tooltip: 'О приложении',
            icon: const Icon(Icons.info_outline),
            // Навигация «вперёд»: кладём новый экран в стек Navigator.
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AboutScreen()),
            ),
          ),
        ],
      ),
      // IndexedStack держит все три вкладки «живыми» и показывает одну из них,
      // поэтому при переключении не теряются выбранная категория, прокрутка
      // и загруженные данные.
      body: IndexedStack(
        index: _tabIndex,
        children: [
          MenuTab(facade: facade, onOpenCart: () => _openTab(1)),
          CartTab(facade: facade, onShowOrders: () => _openTab(2)),
          OrdersTab(facade: facade, onOpenCart: () => _openTab(1)),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: _openTab,
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.local_cafe_outlined),
            selectedIcon: Icon(Icons.local_cafe),
            label: 'Меню',
          ),
          NavigationDestination(
            // Значок с количеством товаров. Обновляется сам при изменении корзины.
            icon: ValueListenableBuilder<Cart>(
              valueListenable: facade.cart,
              builder: (context, cart, _) => Badge(
                isLabelVisible: cart.itemCount > 0,
                label: Text('${cart.itemCount}'),
                child: const Icon(Icons.shopping_bag_outlined),
              ),
            ),
            label: 'Корзина',
          ),
          const NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Заказы',
          ),
        ],
      ),
    );
  }
}
