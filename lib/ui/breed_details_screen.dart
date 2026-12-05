import 'package:flutter/material.dart';

import '../models/breed.dart';

/// Экран подробностей породы: доступные поля модели [Breed].
class BreedDetailsScreen extends StatelessWidget {
  const BreedDetailsScreen({super.key, required this.breed});

  final Breed breed;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Порода')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _Detail(label: 'Название', value: breed.name),
          _Detail(label: 'Описание', value: breed.description),
          _Detail(label: 'Темперамент', value: breed.temperament),
          _Detail(label: 'Происхождение', value: breed.origin),
          _Detail(label: 'Продолжительность жизни', value: breed.lifeSpan),
          _Detail(label: 'Вес (кг)', value: breed.weightMetric),
        ],
      ),
    );
  }
}

class _Detail extends StatelessWidget {
  const _Detail({required this.label, required this.value});

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    final v = value;
    final String display;
    if (v == null || v.trim().isEmpty) {
      display = '—';
    } else {
      display = v;
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 4),
          Text(display, style: Theme.of(context).textTheme.bodyLarge),
        ],
      ),
    );
  }
}
