import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/route.dart';
import '../services/api_service.dart';
import '../services/favorites_service.dart';
import '../services/marker_color_service.dart';
import '../services/theme_service.dart';
import '../widgets/favorite_actions.dart';
import '../widgets/marker_color_dialog.dart';
import 'map_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ApiService _apiService = ApiService();
  final FavoritesService _favoritesService = FavoritesService();
  
  List<TransportRouteGroup> _routes = [];
  List<RouteWay> _favorites = [];
  bool _isLoading = true;
  RouteWay? _selectedRoute;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final routes = await _apiService.getRoutes();
      final favorites = await _favoritesService.getFavorites();
      
      setState(() {
        _routes = routes;
        _favorites = favorites;
        _isLoading = false;
      });
    } catch (e) {
      // Helpful for debugging on desktop / emulator logs.
      // ignore: avoid_print
      print('HomeScreen _loadData error: $e');
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка загрузки данных: $e')),
        );
      }
    }
  }

  Future<void> _openMapScreen(RouteWay route) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MapScreen(selectedRoute: route),
      ),
    );

    // После возврата с экрана карты обновляем избранное/список маршрутов,
    // т.к. пользователь мог изменить избранное на карте.
    if (!mounted) return;
    _loadData();
  }

  Future<void> _toggleFavorite(RouteWay route) async {
    final isFavorite = await _favoritesService.isFavorite(route);
    if (!mounted) return;
    
    if (isFavorite) {
      final confirmed = await confirmRemoveFavorite(context, route);
      if (confirmed != true) return;
      await _favoritesService.removeFavorite(route);
      if (!mounted) return;
      showFavoriteRemovedSnackBar(
        context,
        route: route,
        favoritesService: _favoritesService,
        onChanged: _loadData,
      );
    } else {
      await _favoritesService.addFavorite(route);
    }
    
    _loadData();
  }

  Future<void> _exportFavorites() async {
    try {
      final exported = await _favoritesService.exportToFile();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(exported
              ? 'Избранное экспортировано'
              : 'Экспорт отменён'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ошибка экспорта: $e')),
      );
    }
  }

  Future<void> _pickMarkerColor(BuildContext context, Brightness brightness) async {
    final service = context.read<MarkerColorService>();
    final current =
        brightness == Brightness.dark ? service.darkColor : service.lightColor;
    final color = await showDialog<Color>(
      context: context,
      builder: (context) => MarkerColorDialog(
        title: brightness == Brightness.dark
            ? 'Маркер автобуса: тёмная тема'
            : 'Маркер автобуса: светлая тема',
        initialColor: current,
      ),
    );
    if (color == null) return;
    if (brightness == Brightness.dark) {
      await service.setDarkColor(color);
    } else {
      await service.setLightColor(color);
    }
  }

  Future<void> _importFavorites() async {
    try {
      final count = await _favoritesService.importFromFile();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Импортировано маршрутов: $count')),
      );
      _loadData();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ошибка импорта: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Карта общественного транспорта'),
        backgroundColor: Colors.blue[700],
        foregroundColor: Colors.white,
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Настройки',
            icon: const Icon(Icons.settings),
            onSelected: (value) {
              switch (value) {
                case 'export':
                  _exportFavorites();
                case 'import':
                  _importFavorites();
                case 'markerLight':
                  _pickMarkerColor(context, Brightness.light);
                case 'markerDark':
                  _pickMarkerColor(context, Brightness.dark);
                default:
                  final index = int.tryParse(value);
                  if (index != null) {
                    context
                        .read<ThemeService>()
                        .setMode(AppThemeMode.values[index]);
                  }
              }
            },
            itemBuilder: (context) {
              final themeService = context.watch<ThemeService>();
              final markerColors = context.watch<MarkerColorService>();
              return [
                PopupMenuItem<String>(
                  enabled: false,
                  child: Text(
                    'Тема оформления',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ),
                for (final mode in AppThemeMode.values)
                  PopupMenuItem<String>(
                    value: mode.index.toString(),
                    child: Row(
                      children: [
                        Icon(mode.icon, size: 20),
                        const SizedBox(width: 8),
                        Text(mode.label),
                        if (mode == themeService.mode) ...[
                          const Spacer(),
                          const Icon(Icons.check, size: 20),
                        ],
                      ],
                    ),
                  ),
                PopupMenuItem<String>(
                  enabled: false,
                  child: Text(
                    'Цвет маркера автобуса',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ),
                PopupMenuItem<String>(
                  value: 'markerLight',
                  child: Row(
                    children: [
                      const Icon(Icons.light_mode, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                            'Светлая тема: #${markerColors.lightColorHex}'),
                      ),
                    ],
                  ),
                ),
                PopupMenuItem<String>(
                  value: 'markerDark',
                  child: Row(
                    children: [
                      const Icon(Icons.dark_mode, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text('Тёмная тема: #${markerColors.darkColorHex}'),
                      ),
                    ],
                  ),
                ),
                const PopupMenuDivider(),
                const PopupMenuItem<String>(
                  value: 'export',
                  child: Row(
                    children: [
                      Icon(Icons.file_download, size: 20),
                      SizedBox(width: 8),
                      Text('Экспорт избранного'),
                    ],
                  ),
                ),
                const PopupMenuItem<String>(
                  value: 'import',
                  child: Row(
                    children: [
                      Icon(Icons.file_upload, size: 20),
                      SizedBox(width: 8),
                      Text('Импорт избранного'),
                    ],
                  ),
                ),
              ];
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : (_routes.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Маршруты не загрузились.',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: _loadData,
                          child: const Text('Повторить'),
                        ),
                      ],
                    ),
                  ),
                )
              : Column(
              children: [
                // Route selection dropdown
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    boxShadow: [
                      BoxShadow(
                        color: Theme.of(context).colorScheme.shadow.withValues(alpha: 0.3),
                        spreadRadius: 1,
                        blurRadius: 5,
                      ),
                    ],
                  ),
                  child: _buildRouteDropdown(),
                ),
                
                // Favorites section
                if (_favorites.isNotEmpty)
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            'Избранные маршруты',
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                        ),
                        Expanded(
                          child: ListView.builder(
                            itemCount: _favorites.length,
                            itemBuilder: (context, index) {
                              final favorite = _favorites[index];
                              return _buildRouteCard(favorite, isFavorite: true);
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            )),
    );
  }

  Widget _buildRouteDropdown() {
    return DropdownButtonFormField<RouteWay>(
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Выберите маршрут',
        border: OutlineInputBorder(),
        prefixIcon: Icon(Icons.directions_bus),
      ),
      initialValue: _selectedRoute,
      items: _buildDropdownItems(),
      onChanged: (RouteWay? route) {
        if (route != null) {
          setState(() {
            _selectedRoute = route;
          });
          _openMapScreen(route);
        }
      },
    );
  }

  List<DropdownMenuItem<RouteWay>> _buildDropdownItems() {
    final items = <DropdownMenuItem<RouteWay>>[];
    
    // Add favorites first
    if (_favorites.isNotEmpty) {
      items.add(
        DropdownMenuItem<RouteWay>(
          enabled: false,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: Theme.of(context).dividerColor),
              ),
            ),
            child: Text(
              'Избранные',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
      );
      
      for (var favorite in _favorites) {
        items.add(
          DropdownMenuItem<RouteWay>(
            value: favorite,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.star, color: Colors.amber, size: 20),
                const SizedBox(width: 8),
                Flexible(
                  fit: FlexFit.loose,
                  child: Text(
                    favorite.displayName,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        );
      }
      
      items.add(
        DropdownMenuItem<RouteWay>(
          enabled: false,
          child: Container(
            height: 1,
            color: Theme.of(context).dividerColor,
            margin: const EdgeInsets.symmetric(vertical: 8),
          ),
        ),
      );
    }
    
    // Add routes grouped by type
    for (var route in _routes) {
      items.add(
        DropdownMenuItem<RouteWay>(
          enabled: false,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: Colors.grey[300]!),
              ),
            ),
            child: Text(
              route.transportTypeName,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
      );
      
      for (var way in route.ways) {
        final isFav = _favorites.any((fav) => 
            fav.marsh == way.marsh && fav.type == way.type);
        
        items.add(
          DropdownMenuItem<RouteWay>(
            value: way,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isFav) ...[
                  const Icon(Icons.star, color: Colors.amber, size: 20),
                  const SizedBox(width: 8),
                ] else ...[
                  const SizedBox(width: 28),
                ],
                Flexible(
                  fit: FlexFit.loose,
                  child: Text(
                    way.displayName,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        );
      }
    }
    
    return items;
  }

  Widget _buildRouteCard(RouteWay route, {bool isFavorite = false}) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: _getTransportColor(route.type),
          child: Text(
            route.name,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Text(route.name),
        subtitle: Text('${route.stopb} → ${route.stope}'),
        trailing: IconButton(
          icon: Icon(
            isFavorite ? Icons.star : Icons.star_border,
            color: isFavorite ? Colors.amber : Colors.grey,
          ),
          onPressed: () => _toggleFavorite(route),
        ),
        onTap: () => _openMapScreen(route),
      ),
    );
  }

  Color _getTransportColor(int type) {
    switch (type) {
      case 0:
        return Colors.blue;
      case 1:
        return Colors.green;
      case 2:
        return Colors.red;
      case 7:
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }
}
