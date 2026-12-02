import 'package:flutter/material.dart';
import '../models/route.dart';
import '../services/favorites_service.dart';

Future<bool?> confirmRemoveFavorite(
  BuildContext context,
  RouteWay route,
) {
  return showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Удалить из избранного?'),
      content: Text(
        '${route.transportTypeName} маршрута ${route.name} '
        '(${route.stopb} - ${route.stope}) будет удалён из избранного.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Отмена'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Удалить'),
        ),
      ],
    ),
  );
}

void showFavoriteRemovedSnackBar(
  BuildContext context, {
  required RouteWay route,
  required FavoritesService favoritesService,
  required VoidCallback onChanged,
}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          '${route.transportTypeName} маршрута ${route.name} '
          'удалён из избранного',
        ),
        duration: const Duration(seconds: 5),
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(
          label: 'Отменить',
          onPressed: () async {
            await favoritesService.addFavorite(route);
            onChanged();
          },
        ),
      ),
    );
}
