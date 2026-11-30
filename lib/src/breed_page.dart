import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import 'cat_data.dart';
import 'club_theme.dart';

class BreedPage extends StatelessWidget {
  const BreedPage({
    super.key,
    required this.breed,
    this.photo,
    this.fullDetails = false,
  });

  final Breed breed;
  final Uint8List? photo;
  final bool fullDetails;

  static final _yearRange = RegExp(r'^\d+(?:\s*[-–—]\s*\d+)?$');

  List<_Fact> _facts() {
    final facts = [
      if (breed.origin case final String origin)
        _Fact('Происхождение', origin, Icons.public_rounded),
      if (breed.lifeSpan case final String lifeSpan)
        _Fact(
          'Продолжительность жизни',
          _yearRange.hasMatch(lifeSpan) ? '$lifeSpan лет' : lifeSpan,
          Icons.timelapse_rounded,
        ),
      if (breed.weight case final String weight)
        _Fact('Вес', weight, Icons.monitor_weight_outlined),
      if (breed.temperament case final String temperament)
        _Fact('Характер', temperament, Icons.favorite_border_rounded),
    ];
    if (breed.breedGroup case final String group
        when fullDetails || facts.length < 4) {
      facts.add(_Fact('Группа', group, Icons.category_outlined));
    }
    if (fullDetails) {
      facts.addAll([
        if (breed.alternativeNames case final String names)
          _Fact('Другие названия', names, Icons.label_outline_rounded),
        if (breed.bredFor case final String purpose)
          _Fact('Назначение породы', purpose, Icons.history_edu_rounded),
        if (breed.perfectFor case final String match)
          _Fact('Кому подойдёт', match, Icons.home_outlined),
      ]);
    }
    if (!fullDetails && facts.length < 4) {
      facts.addAll(
        breed.traits.entries.take(4 - facts.length).map((entry) {
          return _Fact(
            entry.key,
            '${entry.value} из 5',
            Icons.bar_chart_rounded,
          );
        }),
      );
    }
    return facts;
  }

  @override
  Widget build(BuildContext context) {
    final image = photo;
    final facts = _facts();
    final features = breed.attributes.entries
        .where((entry) => entry.value)
        .map((entry) => entry.key);
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: ClubColors.paper,
      appBar: AppBar(
        titleSpacing: 0,
        backgroundColor: ClubColors.paper,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          tooltip: 'Назад',
          onPressed: () => Navigator.maybePop(context),
          icon: const BackButtonIcon(),
        ),
        title: Text(fullDetails ? 'Карточка кота' : 'Каталог пород'),
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                if (image != null) ...[
                  _ProfilePhoto(bytes: image, breedName: breed.name),
                  const SizedBox(height: 18),
                ],
                Semantics(
                  header: true,
                  child: Text(breed.name, style: theme.textTheme.displaySmall),
                ),
                const SizedBox(height: 16),
                Text(
                  breed.description ?? 'Описание породы пока недоступно.',
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: ClubColors.muted,
                    height: 1.55,
                  ),
                ),
                const SizedBox(height: 24),
                _SectionTitle('Характеристики'),
                const SizedBox(height: 12),
                if (facts.isEmpty)
                  Text(
                    'Характеристики этой породы пока недоступны.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: ClubColors.muted,
                    ),
                  )
                else
                  _FactsGrid(facts: facts),
                if (breed.history case final String history
                    when fullDetails) ...[
                  const SizedBox(height: 24),
                  _SectionTitle('История породы'),
                  const SizedBox(height: 12),
                  Text(
                    history,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: ClubColors.muted,
                      height: 1.55,
                    ),
                  ),
                ],
                if (fullDetails && features.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  _SectionTitle('Особенности'),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final feature in features)
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: ClubColors.accentSoft,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            child: Text(
                              feature,
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: ClubColors.ink,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
                if (fullDetails && breed.traits.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  _SectionTitle('Оценки TheCatAPI'),
                  const SizedBox(height: 12),
                  _TraitsList(traits: breed.traits),
                ],
                if (fullDetails && breed.links.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  _SectionTitle('Подробнее о породе'),
                  const SizedBox(height: 12),
                  for (final link in breed.links.entries)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(link.key, style: theme.textTheme.titleMedium),
                          const SizedBox(height: 3),
                          SelectableText(
                            link.value.toString(),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: ClubColors.accent,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(title, style: Theme.of(context).textTheme.headlineSmall),
    );
  }
}

class _ProfilePhoto extends StatelessWidget {
  const _ProfilePhoto({required this.bytes, required this.breedName});

  final Uint8List bytes;
  final String breedName;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: ColoredBox(
        color: ClubColors.accentSoft,
        child: AspectRatio(
          aspectRatio: 1.3,
          child: Image.memory(
            bytes,
            cacheWidth: catPhotoCacheWidth,
            fit: BoxFit.contain,
            semanticLabel: 'Фото кота породы $breedName',
            errorBuilder: (context, error, stackTrace) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'Не удалось показать фото',
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Fact {
  const _Fact(this.label, this.value, this.icon);

  final String label;
  final String value;
  final IconData icon;
}

class _FactsGrid extends StatelessWidget {
  const _FactsGrid({required this.facts});

  final List<_Fact> facts;

  @override
  Widget build(BuildContext context) {
    const spacing = 8.0;
    final theme = Theme.of(context);
    final largeText = MediaQuery.textScalerOf(context).scale(14) > 18;

    return LayoutBuilder(
      builder: (context, constraints) {
        final fullWidth = constraints.maxWidth;
        final columnWidth = (fullWidth - spacing) / 2;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final fact in facts)
              SizedBox(
                width: largeText || fullWidth < 270 || fact.value.length > 25
                    ? fullWidth
                    : columnWidth,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: ClubColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: ClubColors.line),
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 110),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(fact.icon, color: ClubColors.accent, size: 21),
                          const SizedBox(height: 8),
                          Text(
                            fact.label,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: ClubColors.muted,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(fact.value, style: theme.textTheme.titleSmall),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _TraitsList extends StatelessWidget {
  const _TraitsList({required this.traits});

  final Map<String, int> traits;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: ClubColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ClubColors.line),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Column(
          children: [
            for (final entry in traits.entries)
              Semantics(
                label: '${entry.key}, ${entry.value} из 5',
                excludeSemantics: true,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    border: entry.key == traits.keys.last
                        ? null
                        : const Border(
                            bottom: BorderSide(color: ClubColors.line),
                          ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          entry.key,
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                      const SizedBox(width: 8),
                      for (var dot = 1; dot <= 5; dot++)
                        Padding(
                          padding: const EdgeInsets.only(left: 3),
                          child: Icon(
                            dot <= entry.value
                                ? Icons.circle
                                : Icons.circle_outlined,
                            color: dot <= entry.value
                                ? ClubColors.green
                                : ClubColors.muted,
                            size: 10,
                          ),
                        ),
                      const SizedBox(width: 8),
                      Text(
                        '${entry.value}/5',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: ClubColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
