import 'package:material_ui/material_ui.dart';

import 'club_theme.dart';

class StatusPanel extends StatelessWidget {
  const StatusPanel({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.onRetry,
  });

  final IconData icon;
  final String title;
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final retry = onRetry;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 26),
      decoration: BoxDecoration(
        color: ClubColors.surface,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: ClubColors.line),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: DecoratedBox(
              decoration: const BoxDecoration(
                color: ClubColors.accentSoft,
                shape: BoxShape.circle,
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Icon(icon, color: ClubColors.accent, size: 26),
              ),
            ),
          ),
          const SizedBox(height: 15),
          Semantics(
            header: true,
            liveRegion: true,
            child: Text(
              title,
              style: text.headlineSmall,
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 7),
          Text(message, style: text.bodyMedium, textAlign: TextAlign.center),
          if (retry != null) ...[
            const SizedBox(height: 17),
            Semantics(
              identifier: 'retry_button',
              key: const ValueKey('retry_button'),
              child: FilledButton.icon(
                onPressed: retry,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Повторить'),
                style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
