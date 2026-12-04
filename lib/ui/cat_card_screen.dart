import 'package:flutter/material.dart';

import '../models/cat.dart';
import '../state/app_controller.dart';
import 'cat_card.dart';
import 'cat_details_screen.dart';
import 'error_view.dart';

/// Экран кототиндера: карточка кота, счётчик и кнопки лайк/дизлайк.
class CatCardScreen extends StatelessWidget {
  const CatCardScreen({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _counter(context),
                const SizedBox(height: 8),
                Expanded(child: _deckArea(context)),
                const SizedBox(height: 16),
                _actionButtons(),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _counter(BuildContext context) {
    return Semantics(
      key: const Key('like_counter'),
      identifier: 'like_counter',
      child: Text(
        'Лайков: ${controller.likeCount}',
        style: Theme.of(context).textTheme.titleLarge,
      ),
    );
  }

  Widget _deckArea(BuildContext context) {
    switch (controller.deckStatus) {
      case DeckStatus.initial:
      case DeckStatus.loading:
        return const Center(child: CircularProgressIndicator());
      case DeckStatus.error:
        return ErrorView(
          message: controller.catError ?? 'Не удалось загрузить кота.',
          onRetry: controller.retryCat,
        );
      case DeckStatus.ready:
        final cat = controller.currentCat;
        if (cat == null) {
          return const Center(child: Text('Кот не загружен'));
        }
        return CatCard(
          cat: cat,
          onTap: () => _openDetails(context, cat),
          onLike: controller.like,
          onDislike: controller.dislike,
        );
    }
  }

  void _openDetails(BuildContext context, Cat cat) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => CatDetailsScreen(cat: cat)));
  }

  Widget _actionButtons() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Semantics(
          key: const Key('dislike_button'),
          identifier: 'dislike_button',
          button: true,
          child: IconButton.filled(
            onPressed: controller.dislike,
            tooltip: 'Дизлайк',
            icon: const Icon(Icons.close),
            iconSize: 32,
          ),
        ),
        const SizedBox(width: 32),
        Semantics(
          key: const Key('like_button'),
          identifier: 'like_button',
          button: true,
          child: IconButton.filled(
            onPressed: controller.like,
            tooltip: 'Лайк',
            icon: const Icon(Icons.favorite),
            iconSize: 32,
          ),
        ),
      ],
    );
  }
}
