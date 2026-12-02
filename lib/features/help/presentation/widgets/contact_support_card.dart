import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/l10n_extension.dart';

/// "Still stuck? Contact support" card at the end of the FAQs.
class ContactSupportCard extends StatelessWidget {
  const ContactSupportCard({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: Icon(
          Icons.support_agent_outlined,
          color: Theme.of(context).colorScheme.secondary,
        ),
        title: Text(l10n.helpFaqsStillStuck),
        subtitle: Text(l10n.helpContactSupport),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      ),
    );
  }
}
