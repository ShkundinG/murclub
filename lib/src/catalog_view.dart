import 'package:material_ui/material_ui.dart';

import 'cat_data.dart';
import 'club_theme.dart';
import 'status_panel.dart';

class CatalogView extends StatefulWidget {
  const CatalogView({
    super.key,
    required this.breeds,
    required this.loading,
    required this.error,
    required this.saved,
    required this.onRetry,
    required this.onOpen,
  });

  final List<Breed>? breeds;
  final bool loading;
  final String? error;
  final bool saved;
  final VoidCallback onRetry;
  final ValueChanged<Breed> onOpen;

  @override
  State<CatalogView> createState() => _CatalogViewState();
}

class _CatalogViewState extends State<CatalogView> {
  final _search = TextEditingController();
  String _query = '';

  void _searchChanged(String value) {
    setState(() => _query = value.trim().toLowerCase());
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final breeds = widget.breeds;
    final visibleBreeds = breeds?.where((breed) {
      return breed.name.toLowerCase().contains(_query) ||
          (breed.origin?.toLowerCase().contains(_query) ?? false);
    }).toList()?..sort((first, second) => first.name.compareTo(second.name));
    final theme = Theme.of(context);

    final content = CustomScrollView(
      key: const PageStorageKey<String>('breed_catalog'),
      primary: false,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text('Породы', style: theme.textTheme.displaySmall),
                ),
                if (visibleBreeds != null) ...[
                  const SizedBox(height: 16),
                  TextField(
                    controller: _search,
                    onChanged: _searchChanged,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      labelText: 'Название или страна',
                      filled: true,
                      fillColor: ClubColors.surface,
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Очистить поиск',
                              onPressed: () {
                                _search.clear();
                                _searchChanged('');
                              },
                              icon: const Icon(Icons.close_rounded),
                            ),
                      enabledBorder: const OutlineInputBorder(
                        borderSide: BorderSide(color: ClubColors.line),
                        borderRadius: BorderRadius.all(Radius.circular(16)),
                      ),
                      focusedBorder: const OutlineInputBorder(
                        borderSide: BorderSide(
                          color: ClubColors.accent,
                          width: 2,
                        ),
                        borderRadius: BorderRadius.all(Radius.circular(16)),
                      ),
                    ),
                  ),
                  if (widget.saved) ...[
                    const SizedBox(height: 12),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: ClubColors.accentSoft,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                        child: Wrap(
                          spacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            const Icon(
                              Icons.bookmark_outline_rounded,
                              size: 20,
                            ),
                            const Text('Сохранённый каталог'),
                            if (widget.loading)
                              const SizedBox.square(
                                dimension: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            if (widget.error != null)
                              Semantics(
                                identifier: 'retry_button',
                                key: const ValueKey('retry_button'),
                                child: TextButton(
                                  onPressed: widget.onRetry,
                                  child: const Text('Обновить'),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Text(
                    _query.isEmpty
                        ? 'В каталоге · ${visibleBreeds.length}'
                        : 'Найдено · ${visibleBreeds.length}',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: ClubColors.muted,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        if (visibleBreeds == null || visibleBreeds.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                child: _CatalogStatus(
                  loading:
                      widget.loading ||
                      (breeds == null && widget.error == null),
                  error: widget.error,
                  onRetry: widget.onRetry,
                ),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            sliver: SliverList.separated(
              itemCount: visibleBreeds.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final breed = visibleBreeds[index];
                return _BreedRow(
                  key: ValueKey(breed.id),
                  breed: breed,
                  onTap: () {
                    FocusScope.of(context).unfocus();
                    widget.onOpen(breed);
                  },
                );
              },
            ),
          ),
      ],
    );
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: content,
      ),
    );
  }
}

class _BreedRow extends StatelessWidget {
  const _BreedRow({super.key, required this.breed, required this.onTap});

  final Breed breed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final origin = breed.origin;
    final initial = breed.name.characters.first.toUpperCase();

    return Material(
      color: ClubColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: ClubColors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                ExcludeSemantics(
                  child: Container(
                    width: 42,
                    height: 42,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: ClubColors.accentSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      initial,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: ClubColors.accent,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(breed.name, style: theme.textTheme.titleMedium),
                      if (origin != null)
                        Text(
                          origin,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: ClubColors.muted,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: ClubColors.muted,
                  size: 15,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CatalogStatus extends StatelessWidget {
  const _CatalogStatus({
    required this.loading,
    required this.error,
    required this.onRetry,
  });

  final bool loading;
  final String? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final message = error;
    if (loading) {
      return Semantics(
        liveRegion: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: ClubColors.accent),
            const SizedBox(height: 16),
            Text(
              'Загружаем породы',
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    if (message != null) {
      return StatusPanel(
        icon: Icons.cloud_off_rounded,
        title: 'Каталог недоступен',
        message: message,
        onRetry: onRetry,
      );
    }

    return const StatusPanel(
      icon: Icons.search_off_rounded,
      title: 'Ничего не найдено',
      message: 'Проверьте название или попробуйте другой запрос.',
    );
  }
}
