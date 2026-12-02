import 'package:material_ui/material_ui.dart';

import 'breed_page.dart';
import 'catalog_view.dart';
import 'club_controller.dart';
import 'club_theme.dart';
import 'discovery_view.dart';

class MurclubApp extends StatelessWidget {
  const MurclubApp({super.key, required this.controller});

  final ClubController controller;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Мурклуб',
      debugShowCheckedModeBanner: false,
      theme: clubTheme(),
      locale: const Locale('ru'),
      supportedLocales: const [Locale('ru')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: _ClubHome(club: controller),
    );
  }
}

class _ClubHome extends StatefulWidget {
  const _ClubHome({required this.club});

  final ClubController club;

  @override
  State<_ClubHome> createState() => _ClubHomeState();
}

class _ClubHomeState extends State<_ClubHome>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  ClubController get _club => widget.club;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this)..addListener(_loadCatalog);
    _club.loadCat();
  }

  void _loadCatalog() {
    if (_tabs.index == 1 && _club.breeds == null && _club.breedsError == null) {
      _club.loadBreeds();
    }
  }

  void _openCat() {
    final cat = _club.cat;
    final photo = _club.photo;
    if (cat == null || photo == null || _club.catLoading) return;

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            BreedPage(breed: cat.breed, photo: photo, fullDetails: true),
      ),
    );
  }

  @override
  void dispose() {
    _tabs.dispose();
    _club.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: Listenable.merge([_tabs, _club]),
          builder: (context, _) => Column(
            children: [
              _ClubHeader(likes: _club.likes),
              Expanded(
                child: IndexedStack(
                  index: _tabs.index,
                  sizing: StackFit.expand,
                  children: [
                    TickerMode(
                      enabled: _tabs.index == 0,
                      child: DiscoveryView(club: _club, onOpen: _openCat),
                    ),
                    TickerMode(
                      enabled: _tabs.index == 1,
                      child: CatalogView(
                        breeds: _club.breeds,
                        loading: _club.breedsLoading,
                        error: _club.breedsError,
                        saved: _club.savedBreeds,
                        onRetry: _club.loadBreeds,
                        onOpen: (breed) => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => BreedPage(breed: breed),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _ClubTabs(controller: _tabs),
    );
  }
}

class _ClubHeader extends StatelessWidget {
  const _ClubHeader({required this.likes});

  final int likes;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 7, 20, 7),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Row(
            children: [
              const ExcludeSemantics(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: ClubColors.accent,
                    borderRadius: BorderRadius.all(Radius.circular(13)),
                  ),
                  child: SizedBox.square(
                    dimension: 38,
                    child: Icon(
                      Icons.pets_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Мурклуб',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              const SizedBox(width: 10),
              Semantics(
                identifier: 'like_counter',
                key: const ValueKey('like_counter'),
                label: 'Лайки, $likes',
                excludeSemantics: true,
                child: Tooltip(
                  message: 'Лайки',
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: ClubColors.surface,
                      border: Border.all(color: ClubColors.line),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.favorite_rounded,
                            color: ClubColors.accent,
                            size: 17,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '$likes',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: ClubColors.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ClubTabs extends StatelessWidget {
  const _ClubTabs({required this.controller});

  final TabController controller;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: ClubColors.surface,
        border: Border(top: BorderSide(color: ClubColors.line)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: TabBar(
                controller: controller,
                onTap: (_) => FocusManager.instance.primaryFocus?.unfocus(),
                splashBorderRadius: BorderRadius.circular(18),
                indicatorSize: TabBarIndicatorSize.tab,
                indicatorPadding: const EdgeInsets.symmetric(
                  horizontal: 4,
                  vertical: 2,
                ),
                indicator: BoxDecoration(
                  color: ClubColors.accentSoft,
                  borderRadius: BorderRadius.circular(18),
                ),
                dividerHeight: 0,
                labelColor: ClubColors.accent,
                unselectedLabelColor: ClubColors.muted,
                labelStyle: const TextStyle(fontWeight: FontWeight.w700),
                labelPadding: const EdgeInsets.symmetric(horizontal: 5),
                tabs: [
                  const _ClubTab(
                    icon: Icons.auto_awesome_rounded,
                    title: 'Знакомства',
                  ),
                  Semantics(
                    identifier: 'breeds_tab',
                    key: const ValueKey('breeds_tab'),
                    child: const _ClubTab(
                      icon: Icons.menu_book_rounded,
                      title: 'Породы',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ClubTab extends StatelessWidget {
  const _ClubTab({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Tab(
      height: 52,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 19),
          const SizedBox(width: 7),
          Flexible(
            child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }
}
