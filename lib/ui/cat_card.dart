import 'package:flutter/material.dart';

import '../models/cat.dart';

/// Карточка текущего кота: изображение, название породы и свайпы.
class CatCard extends StatelessWidget {
  const CatCard({
    super.key,
    required this.cat,
    required this.onTap,
    required this.onLike,
    required this.onDislike,
  });

  final Cat cat;
  final VoidCallback onTap;
  final VoidCallback onLike;
  final VoidCallback onDislike;

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: ValueKey(cat.id),
      direction: DismissDirection.horizontal,
      onDismissed: (direction) {
        if (direction == DismissDirection.startToEnd) {
          onLike();
        } else {
          onDislike();
        }
      },
      child: Semantics(
        key: const Key('cat_card'),
        identifier: 'cat_card',
        child: Card(
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _image()),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Semantics(
                    key: const Key('cat_breed_name'),
                    identifier: 'cat_breed_name',
                    child: Text(
                      cat.breedName ?? 'Без породы',
                      style: Theme.of(context).textTheme.titleMedium,
                      textAlign: TextAlign.center,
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

  Widget _image() {
    return Image.network(
      cat.url,
      fit: BoxFit.cover,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return const Center(child: CircularProgressIndicator());
      },
      errorBuilder: (context, error, stackTrace) {
        return const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.broken_image, size: 48),
              SizedBox(height: 8),
              Text('Не удалось загрузить изображение'),
            ],
          ),
        );
      },
    );
  }
}
