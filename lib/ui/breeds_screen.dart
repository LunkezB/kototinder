import 'package:flutter/material.dart';

import '../models/breed.dart';
import '../state/app_controller.dart';
import 'breed_details_screen.dart';
import 'error_view.dart';

/// Вкладка «Породы»: список пород, загрузка, ошибка и пустое состояние.
class BreedsScreen extends StatelessWidget {
  const BreedsScreen({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (controller.breedsLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    final error = controller.breedsError;
    if (error != null) {
      return ErrorView(message: error, onRetry: controller.retryBreeds);
    }
    if (controller.breeds.isEmpty) {
      return const Center(child: Text('Пород не найдено'));
    }
    return _BreedsList(
      breeds: controller.breeds,
      onTap: (breed) => _openDetails(context, breed),
    );
  }

  void _openDetails(BuildContext context, Breed breed) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => BreedDetailsScreen(breed: breed)),
    );
  }
}

class _BreedsList extends StatelessWidget {
  const _BreedsList({required this.breeds, required this.onTap});

  final List<Breed> breeds;
  final ValueChanged<Breed> onTap;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      itemCount: breeds.length,
      separatorBuilder: (context, index) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final breed = breeds[index];
        return ListTile(
          title: Text(breed.name ?? '—'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => onTap(breed),
        );
      },
    );
  }
}
