import 'dart:async';

import 'package:flutter/material.dart';

import '../facade/coffee_shop_facade.dart';
import '../models/category.dart';
import '../models/product.dart';
import '../models/promo.dart';
import '../widgets/common.dart';
import '../widgets/product_card.dart';
import '../widgets/promo_banner_card.dart';
import 'product_screen.dart';

/// Вкладка «Меню»: поиск, категории, акции и список товаров.
/// Все данные приходят по сети (через фасад → CoffeeApi → Fake-сервер).
class MenuTab extends StatefulWidget {
  const MenuTab({super.key, required this.facade, required this.onOpenCart});

  final CoffeeShopFacade facade;

  /// Колбэк «перейти в корзину» — передан родителем (HomeScreen).
  final VoidCallback onOpenCart;

  @override
  State<MenuTab> createState() => _MenuTabState();
}

class _MenuTabState extends State<MenuTab> {
  final _searchController = TextEditingController();

  List<MenuCategory> _categories = [];
  String? _selectedCategoryId; // null — «Все»
  String _query = '';

  // `late` — значение присвоим в initState, до первого build.
  late Future<List<Product>> _menuFuture;
  late Future<List<PromoBanner>> _promosFuture;

  /// Таймер «debounce»: ищем не на каждую букву, а через 400 мс после последней.
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  @override
  void dispose() {
    // Ресурсы, которые создал State, нужно освобождать.
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _loadAll() {
    _loadCategories();
    // Акции не обязательны: при ошибке сети просто не показываем их.
    // catchError обрабатывает ошибку сразу. Иначе, если меню тоже не загрузилось,
    // секция акций не строится, её FutureBuilder не подписан на этот Future,
    // и ошибка осталась бы необработанной.
    _promosFuture = widget.facade.getPromos().catchError((Object _) => <PromoBanner>[]);
    _menuFuture = _requestMenu();
  }

  Future<List<Product>> _requestMenu() => widget.facade.getMenu(
        categoryId: _selectedCategoryId,
        query: _query,
      );

  Future<void> _loadCategories() async {
    try {
      final categories = await widget.facade.getCategories();
      // После await экран мог уже закрыться — проверяем `mounted`.
      if (!mounted) return;
      setState(() => _categories = categories);
    } catch (_) {
      // Ошибку покажет список товаров — здесь молча оставляем чипы пустыми.
    }
  }

  // Тело в фигурных скобках, а не `() => _menuFuture = ...`: стрелочная функция
  // вернула бы результат присваивания, то есть Future. А setState запрещает
  // колбэку возвращать Future (в debug-режиме это ошибка).
  void _reloadMenu() => setState(() {
        _menuFuture = _requestMenu();
      });

  void _retry() => setState(_loadAll);

  void _onSearchChanged(String text) {
    setState(() {}); // перерисовать крестик «очистить» в поле поиска
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      _query = text;
      _reloadMenu();
    });
  }

  void _selectCategory(String? id) {
    _selectedCategoryId = id;
    _reloadMenu();
  }

  /// Навигация «вперёд» с передачей данных (товара) и получение результата «назад».
  Future<void> _openProduct(Product product) async {
    // push возвращает Future, который завершится, когда экран товара закроется.
    // В нём будет то, что экран передал в Navigator.pop(context, результат).
    final added = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ProductScreen(facade: widget.facade, product: product),
      ),
    );

    if (!mounted) return;
    // added может быть null (пользователь нажал «назад»), поэтому сравниваем с true.
    if (added == true) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text('«${product.title}» добавлен в корзину'),
          action: SnackBarAction(label: 'Корзина', onPressed: widget.onOpenCart),
        ));
    }
  }

  /// Нажатие на баннер: применить промокод или открыть товар.
  Future<void> _onPromoTap(PromoBanner banner) async {
    final messenger = ScaffoldMessenger.of(context);
    final code = banner.promoCode;
    final productId = banner.productId;

    try {
      if (code != null) {
        final promo = await widget.facade.applyPromoCode(code);
        messenger.showSnackBar(SnackBar(
          content: Text('Промокод ${promo.code} применён: ${promo.description}'),
        ));
      } else if (productId != null) {
        final product = await widget.facade.getProduct(productId);
        if (!mounted) return;
        await _openProduct(product);
      }
    } on Exception catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // ---- Поиск ----
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: TextField(
            controller: _searchController,
            onChanged: _onSearchChanged,
            decoration: InputDecoration(
              hintText: 'Найти напиток или десерт',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchController.text.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                        _onSearchChanged('');
                      },
                    ),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(28)),
              isDense: true,
            ),
          ),
        ),

        // ---- Категории: горизонтальный ListView ----
        SizedBox(
          height: 52,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            children: [
              _CategoryChip(
                label: 'Все',
                icon: Icons.apps,
                selected: _selectedCategoryId == null,
                onTap: () => _selectCategory(null),
              ),
              for (final c in _categories)
                _CategoryChip(
                  label: c.title,
                  icon: categoryIcon(c.icon),
                  selected: _selectedCategoryId == c.id,
                  onTap: () => _selectCategory(c.id),
                ),
            ],
          ),
        ),

        // ---- Список товаров ----
        // Expanded: список занимает всё оставшееся по высоте место в Column.
        Expanded(
          child: FutureBuilder<List<Product>>(
            future: _menuFuture,
            builder: (context, snapshot) {
              // При смене фильтра FutureBuilder сохраняет ПРЕДЫДУЩИЕ данные
              // в snapshot.data, пока грузятся новые. Поэтому большой спиннер
              // показываем только при самой первой загрузке.
              final loading = snapshot.connectionState != ConnectionState.done;
              if (loading && !snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              if (!loading && snapshot.hasError) {
                return EmptyState(
                  icon: Icons.cloud_off,
                  title: 'Не удалось загрузить меню',
                  message: '${snapshot.error}\n\nКорзина и история заказов доступны без сети.',
                  actionLabel: 'Повторить',
                  onAction: _retry,
                );
              }

              final products = snapshot.data ?? const <Product>[];
              final showPromos = _selectedCategoryId == null && _query.isEmpty;

              return RefreshIndicator(
                onRefresh: () async {
                  _retry();
                  try {
                    await _menuFuture;
                  } catch (_) {/* ошибку покажет FutureBuilder */}
                },
                child: ListView(
                  // Чтобы «потянуть для обновления» работало даже в коротком списке
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.only(bottom: 16),
                  children: [
                    // Тонкая полоска загрузки поверх старого списка
                    if (loading) const LinearProgressIndicator(minHeight: 2),
                    if (showPromos) _PromosSection(future: _promosFuture, onTap: _onPromoTap),
                    if (products.isEmpty)
                      const Padding(
                        padding: EdgeInsets.only(top: 48),
                        child: EmptyState(
                          icon: Icons.search_off,
                          title: 'Ничего не найдено',
                          message: 'Попробуйте изменить запрос или категорию',
                        ),
                      )
                    else
                      for (final p in products)
                        ProductCard(product: p, onTap: () => _openProduct(p)),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Чип категории.
class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: ChoiceChip(
        avatar: Icon(icon, size: 18),
        label: Text(label),
        selected: selected,
        showCheckmark: false,
        onSelected: (_) => onTap(),
      ),
    );
  }
}

/// Горизонтальная лента баннеров акций.
class _PromosSection extends StatelessWidget {
  const _PromosSection({required this.future, required this.onTap});

  final Future<List<PromoBanner>> future;
  final ValueChanged<PromoBanner> onTap;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<PromoBanner>>(
      future: future,
      builder: (context, snapshot) {
        final promos = snapshot.data;
        // Пока грузится или ошибка — просто ничего не показываем.
        if (promos == null || promos.isEmpty) return const SizedBox.shrink();

        return SizedBox(
          height: 160,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            itemCount: promos.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, i) => PromoBannerCard(
              banner: promos[i],
              onTap: () => onTap(promos[i]),
            ),
          ),
        );
      },
    );
  }
}
