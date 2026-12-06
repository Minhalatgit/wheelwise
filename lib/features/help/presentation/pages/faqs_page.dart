import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/theme_extensions.dart';
import '../../../../core/utils/failure_message.dart';
import '../../../../core/utils/l10n_extension.dart';
import '../../../../core/utils/snackbar.dart';
import '../../../../core/widgets/empty_view.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../domain/entities/faq.dart';
import '../bloc/faqs_bloc.dart';
import '../widgets/contact_support_card.dart';
import '../widgets/faq_tile.dart';

class FaqsPage extends StatelessWidget {
  const FaqsPage({super.key});

  void _openSupport(BuildContext context) =>
      context.pushNamed(AppRouteNames.support);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.helpFaqsTitle)),
      body: BlocListener<FaqsBloc, FaqsState>(
        listenWhen: (_, state) => state is FaqsRefreshFailure,
        listener: (context, state) {
          if (state case FaqsRefreshFailure(:final failure)) {
            context.showAppSnackBar(failure.localizedMessage(l10n));
          }
        },
        child: BlocBuilder<FaqsBloc, FaqsState>(
          builder: (context, state) => switch (state) {
            FaqsInitial() || FaqsLoadInProgress() => const LoadingView(),
            FaqsLoadFailure(:final failure) => ErrorView(
              failure: failure,
              onRetry: () =>
                  context.read<FaqsBloc>().add(const FaqsRequested()),
            ),
            FaqsLoaded(:final faqs) when faqs.isEmpty => EmptyView(
              message: l10n.helpFaqsEmpty,
              icon: Icons.help_outline_rounded,
              actionLabel: l10n.helpContactSupport,
              onAction: () => _openSupport(context),
            ),
            FaqsLoaded(:final query, :final results) => _FaqsContent(
              query: query,
              results: results,
              onContactSupport: () => _openSupport(context),
            ),
          },
        ),
      ),
    );
  }
}

class _FaqsContent extends StatelessWidget {
  const _FaqsContent({
    required this.query,
    required this.results,
    required this.onContactSupport,
  });

  final String query;
  final List<Faq> results;
  final VoidCallback onContactSupport;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = context.spacing;

    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            spacing.md,
            spacing.sm,
            spacing.md,
            spacing.sm,
          ),
          child: TextField(
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: l10n.helpFaqsSearchHint,
              prefixIcon: const Icon(Icons.search_rounded),
            ),
            onChanged: (value) =>
                context.read<FaqsBloc>().add(FaqsSearchChanged(value)),
          ),
        ),
        Expanded(
          child: results.isEmpty
              ? EmptyView(
                  message: l10n.helpFaqsNoResults(query.trim()),
                  icon: Icons.search_off_rounded,
                  actionLabel: l10n.helpContactSupport,
                  onAction: onContactSupport,
                )
              : RefreshIndicator.adaptive(
                  onRefresh: () async =>
                      context.read<FaqsBloc>().add(const FaqsRefreshed()),
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: EdgeInsets.all(spacing.md),
                    itemCount: results.length + 1,
                    separatorBuilder: (_, index) => SizedBox(
                      height: index == results.length - 1
                          ? spacing.lg
                          : spacing.sm,
                    ),
                    itemBuilder: (context, index) => index < results.length
                        ? FaqTile(
                            key: ValueKey(results[index].id),
                            faq: results[index],
                          )
                        : ContactSupportCard(onTap: onContactSupport),
                  ),
                ),
        ),
      ],
    );
  }
}
