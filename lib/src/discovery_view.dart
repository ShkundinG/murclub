import 'dart:math' as math;
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import 'cat_data.dart';
import 'club_controller.dart';
import 'club_theme.dart';
import 'status_panel.dart';

class DiscoveryView extends StatelessWidget {
  const DiscoveryView({super.key, required this.club, required this.onOpen});

  final ClubController club;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final cat = club.cat;
    final photo = club.photo;
    final error = club.catError;

    return LayoutBuilder(
      builder: (context, constraints) {
        final reservedHeight = constraints.maxWidth <= 360 ? 225 : 174;
        final cardHeight = (constraints.maxHeight - reservedHeight)
            .clamp(
              240.0,
              math.min(560.0, math.max(240.0, constraints.maxWidth * 1.24)),
            )
            .toDouble();
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 13, 20, 14),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 540),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    child: Text('Знакомства', style: text.displaySmall),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Вправо — лайк, влево — пропуск',
                    style: text.bodyMedium,
                  ),
                  const SizedBox(height: 15),
                  if (cat != null && photo != null) ...[
                    SizedBox(
                      height: error == null
                          ? cardHeight
                          : math.max(185, cardHeight - 75),
                      child: _CatCard(
                        key: ValueKey(cat.id),
                        cat: cat,
                        photo: photo,
                        canReact: club.canReact,
                        loading: club.catLoading,
                        saved: club.savedCard,
                        reaction: club.lastReaction,
                        onOpen: onOpen,
                        onReact: (liked) => club.react(liked: liked),
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (error == null)
                      _ReactionButtons(
                        enabled: club.canReact,
                        onReact: (liked) => club.react(liked: liked),
                      )
                    else
                      _NextCatError(
                        message: error,
                        onRetry: club.loadCat,
                        onSkip: club.canSkipPhoto ? club.skipPhoto : null,
                      ),
                  ] else if (error != null) ...[
                    StatusPanel(
                      icon: Icons.cloud_off_rounded,
                      title: 'Не удалось загрузить кота',
                      message: error,
                      onRetry: club.loadCat,
                    ),
                    if (club.canSkipPhoto)
                      TextButton(
                        onPressed: club.skipPhoto,
                        child: const Text('Загрузить другого кота'),
                      ),
                  ] else
                    SizedBox(height: cardHeight, child: const _CatLoading()),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _NextCatError extends StatelessWidget {
  const _NextCatError({
    required this.message,
    required this.onRetry,
    this.onSkip,
  });

  final String message;
  final VoidCallback onRetry;
  final VoidCallback? onSkip;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: ClubColors.surface,
        border: Border.all(color: ClubColors.line),
        borderRadius: BorderRadius.circular(19),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
        child: Column(
          children: [
            Semantics(
              liveRegion: true,
              child: Text(
                message,
                style: Theme.of(context).textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ),
            Wrap(
              alignment: WrapAlignment.center,
              children: [
                Semantics(
                  identifier: 'retry_button',
                  key: const ValueKey('retry_button'),
                  child: TextButton.icon(
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Повторить'),
                  ),
                ),
                if (onSkip != null)
                  TextButton(
                    onPressed: onSkip,
                    child: const Text('Другой кот'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CatLoading extends StatelessWidget {
  const _CatLoading();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: ClubColors.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: ClubColors.line),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox.square(
              dimension: 27,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
            const SizedBox(height: 15),
            Semantics(
              liveRegion: true,
              child: Text(
                'Ищем кота для знакомства…',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CatCard extends StatefulWidget {
  const _CatCard({
    super.key,
    required this.cat,
    required this.photo,
    required this.canReact,
    required this.loading,
    required this.saved,
    required this.reaction,
    required this.onOpen,
    required this.onReact,
  });

  final CatProfile cat;
  final Uint8List photo;
  final bool canReact;
  final bool loading;
  final bool saved;
  final bool? reaction;
  final VoidCallback onOpen;
  final ValueChanged<bool> onReact;

  @override
  State<_CatCard> createState() => _CatCardState();
}

class _CatCardState extends State<_CatCard> {
  double _drag = 0;
  bool _dragging = false;

  void _finishDrag([double velocity = 0]) {
    final travel = _drag;
    _resetDrag();
    if (travel.abs() >= 54 || (travel.abs() >= 18 && velocity.abs() >= 420)) {
      widget.onReact(travel > 0);
    }
  }

  void _resetDrag() {
    setState(() {
      _drag = 0;
      _dragging = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final breed = widget.cat.breed;
    final origin = breed.origin;
    final reaction = widget.reaction;
    final feedback = reaction ?? (_drag.abs() > 22 ? _drag > 0 : null);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final angle = reduceMotion
        ? 0.0
        : (_drag / 1300).clamp(-0.08, 0.08).toDouble();
    final offset = reduceMotion
        ? 0.0
        : (_drag * 0.26).clamp(-25.0, 25.0).toDouble();

    return Semantics(
      identifier: 'cat_card',
      key: const ValueKey('cat_card'),
      button: true,
      enabled: !widget.loading,
      hint: 'Открыть сведения о породе',
      child: GestureDetector(
        onTap: widget.loading ? null : widget.onOpen,
        onHorizontalDragUpdate: widget.canReact
            ? (details) => setState(() {
                _dragging = true;
                _drag += details.delta.dx;
              })
            : null,
        onHorizontalDragEnd: widget.canReact
            ? (details) => _finishDrag(details.primaryVelocity ?? 0)
            : null,
        onHorizontalDragCancel: widget.canReact ? _resetDrag : null,
        child: AnimatedContainer(
          duration: _dragging || reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 190),
          curve: Curves.easeOutCubic,
          transformAlignment: Alignment.center,
          transform: Matrix4.translationValues(offset, 0, 0)..rotateZ(angle),
          decoration: BoxDecoration(
            color: ClubColors.ink,
            borderRadius: BorderRadius.circular(28),
            boxShadow: const [
              BoxShadow(
                color: Color(0x201B130B),
                blurRadius: 18,
                offset: Offset(0, 7),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              RepaintBoundary(
                child: Image(
                  image: catPhotoProvider(widget.photo),
                  fit: BoxFit.cover,
                  alignment: const Alignment(0, -0.15),
                  excludeFromSemantics: true,
                ),
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x001C1310), Color(0xF018100E)],
                    stops: [0.42, 1],
                  ),
                ),
              ),
              Positioned(
                bottom: 19,
                left: 19,
                right: 17,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (origin != null)
                            Text(
                              origin,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFFFFE6D7),
                                height: 1.2,
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                          Semantics(
                            identifier: 'cat_breed_name',
                            key: const ValueKey('cat_breed_name'),
                            child: Text(
                              breed.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontFamily: 'Lora',
                                fontSize: 31,
                                height: 1.1,
                                letterSpacing: -0.7,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    const ExcludeSemantics(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Color(0x38FFFFFF),
                          shape: BoxShape.circle,
                        ),
                        child: Padding(
                          padding: EdgeInsets.all(11),
                          child: Icon(
                            Icons.arrow_outward_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (feedback != null)
                Align(
                  alignment: const Alignment(0, -0.65),
                  child: _ReactionLabel(liked: feedback),
                ),
              if (widget.saved && feedback == null)
                Positioned(
                  left: 14,
                  top: 14,
                  right: 14,
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: ClubColors.surface,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 6,
                        ),
                        child: Text(
                          'Сохранённая карточка',
                          style: Theme.of(context).textTheme.labelMedium,
                        ),
                      ),
                    ),
                  ),
                ),
              if (widget.loading)
                const Align(
                  alignment: Alignment.bottomCenter,
                  child: LinearProgressIndicator(
                    semanticsLabel: 'Загружается следующий кот',
                    minHeight: 3,
                    color: ClubColors.accentSoft,
                    backgroundColor: Colors.transparent,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReactionLabel extends StatelessWidget {
  const _ReactionLabel({required this.liked});

  final bool liked;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: liked ? ClubColors.green : ClubColors.ink,
          border: Border.all(color: Colors.white, width: 2),
          borderRadius: BorderRadius.circular(32),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                liked ? Icons.favorite_rounded : Icons.close_rounded,
                color: Colors.white,
                size: 20,
              ),
              const SizedBox(width: 6),
              Text(
                liked ? 'Лайк' : 'Пропуск',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReactionButtons extends StatelessWidget {
  const _ReactionButtons({required this.enabled, required this.onReact});

  final bool enabled;
  final ValueChanged<bool> onReact;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(19),
    );
    return Row(
      children: [
        Expanded(
          child: Semantics(
            identifier: 'dislike_button',
            key: const ValueKey('dislike_button'),
            child: OutlinedButton(
              onPressed: enabled ? () => onReact(false) : null,
              style: OutlinedButton.styleFrom(
                foregroundColor: ClubColors.ink,
                backgroundColor: ClubColors.surface,
                disabledForegroundColor: ClubColors.muted,
                side: const BorderSide(color: ClubColors.line),
                minimumSize: const Size(0, 52),
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 11,
                ),
                shape: shape,
              ),
              child: const _ButtonLabel(
                icon: Icons.close_rounded,
                label: 'Пропуск',
              ),
            ),
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Semantics(
            identifier: 'like_button',
            key: const ValueKey('like_button'),
            child: FilledButton(
              onPressed: enabled ? () => onReact(true) : null,
              style: FilledButton.styleFrom(
                disabledBackgroundColor: ClubColors.accentSoft,
                disabledForegroundColor: ClubColors.accent,
                minimumSize: const Size(0, 52),
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 11,
                ),
                shape: shape,
              ),
              child: const _ButtonLabel(
                icon: Icons.favorite_rounded,
                label: 'Лайк',
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ButtonLabel extends StatelessWidget {
  const _ButtonLabel({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 7,
      children: [
        Icon(icon, size: 21),
        Text(label, textAlign: TextAlign.center),
      ],
    );
  }
}
