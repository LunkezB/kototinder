import 'package:flutter/material.dart';

import '../models/cat.dart';

/// Экран деталей кота: то же изображение и полная информация о породе.
class CatDetailsScreen extends StatelessWidget {
  const CatDetailsScreen({super.key, required this.cat});

  final Cat cat;

  @override
  Widget build(BuildContext context) {
    final breed = cat.breed;
    return Scaffold(
      appBar: AppBar(title: const Text('Детали кота')),
      body: ListView(
        children: [
          _image(),
          Padding(
            padding: const EdgeInsets.all(16),
            child: breed == null
                ? const Text('Без породы')
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        breed.name ?? '—',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 16),
                      _Detail(label: 'Описание', value: breed.description),
                      _Detail(label: 'Характер', value: breed.temperament),
                      _Detail(label: 'Происхождение', value: breed.origin),
                      _Detail(
                        label: 'Продолжительность жизни',
                        value: breed.lifeSpan,
                      ),
                      _Detail(label: 'Вес (кг)', value: breed.weightMetric),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _image() {
    return Image.network(
      cat.url,
      fit: BoxFit.cover,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return const SizedBox(
          height: 300,
          child: Center(child: CircularProgressIndicator()),
        );
      },
      errorBuilder: (context, error, stackTrace) {
        return const SizedBox(
          height: 300,
          child: Center(child: Icon(Icons.broken_image, size: 48)),
        );
      },
    );
  }
}

class _Detail extends StatelessWidget {
  const _Detail({required this.label, required this.value});

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 4),
          Text(value ?? '—', style: Theme.of(context).textTheme.bodyLarge),
        ],
      ),
    );
  }
}
