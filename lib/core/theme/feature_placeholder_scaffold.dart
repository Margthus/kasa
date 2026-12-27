import 'package:material_ui/material_ui.dart';

/// Faz 1–5 arasında inşa edilecek sistemler için ortak iskelet ekranı.
class FeaturePlaceholderScaffold extends StatelessWidget {
  const FeaturePlaceholderScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.phaseLabel,
    required this.plannedCapabilities,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final String phaseLabel;
  final List<String> plannedCapabilities;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: colorScheme.primary.withValues(alpha: 0.16),
                        child: Icon(icon, color: colorScheme.primary),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(title, style: textTheme.titleLarge),
                            const SizedBox(height: 2),
                            Text(
                              phaseLabel,
                              style: textTheme.labelMedium?.copyWith(
                                color: colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(subtitle, style: textTheme.bodyMedium),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Planlanan Yetenekler',
            style: textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          ...plannedCapabilities.map(
            (item) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: Icon(
                  Icons.check_circle_outline,
                  color: colorScheme.secondary,
                ),
                title: Text(item),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
