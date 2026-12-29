import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:treasurer/domain/entities/category.dart';

import 'package:treasurer/l10n/generated/app_localizations.dart';

import 'package:treasurer/presentation/providers/catalog_providers.dart';
import 'package:treasurer/presentation/settings/settings_dialogs.dart';

/// Подэкран «Категории»: список, добавление с выбором типа и цвета,
/// правка и удаление своих; встроенные — правка/скрытие (PRD 6.3).
/// Расходные и доходные показываются отдельными секциями
/// (замечание владельца от 28.12).
class CategoriesScreen extends ConsumerWidget {
    const CategoriesScreen({super.key});

    Widget _sectionTitle(BuildContext context, String text) {
        return Padding(
            padding: const EdgeInsets.fromLTRB(0, 16, 0, 4),
            child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                    text,
                    style: Theme.of(context).textTheme.titleMedium,
                ),
            ),
        );
    }

    @override
    Widget build(BuildContext context, WidgetRef ref) {
        final l10n = AppLocalizations.of(context)!;
        final theme = Theme.of(context);
        final categories = ref.watch(allCategoriesProvider);

        return Scaffold(
            // Клавиатура не сжимает подэкран: диалог с вводом всегда
            // поверх (замечание владельца от 28.12).
            resizeToAvoidBottomInset: false,
            appBar: AppBar(title: Text(l10n.settingsCategoriesSection)),
            body: categories.when(
                loading: () =>
                    const Center(child: CircularProgressIndicator()),
                error: (error, _) => Center(
                    child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                            Text(l10n.dashboardLoadError),
                            const SizedBox(height: 8),
                            FilledButton(
                                onPressed: () =>
                                    ref.invalidate(allCategoriesProvider),
                                child: Text(l10n.retry),
                            ),
                        ],
                    ),
                ),
                data: (list) => ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                    children: [
                        Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                            child: Text(
                                l10n.categoriesDeleteHint,
                                style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                ),
                            ),
                        ),
                        // Секция РАСХОДНЫХ
                        _sectionTitle(context, l10n.categoryKindExpense),
                        for (final category
                            in list.where((c) => c.kind == CategoryKind.expense))
                            ListTile(
                                leading: Container(
                                    width: 22,
                                    height: 22,
                                    decoration: BoxDecoration(
                                        color: Color(category.color),
                                        shape: BoxShape.circle,
                                    ),
                                ),
                                title: Text(
                                    category.isHidden
                                        ? '${category.name} (${l10n.categoryHiddenMark})'
                                        : category.name,
                                ),
                                onTap: () => showCategoryDialog(
                                    context,
                                    ref,
                                    category: category,
                                ),
                            ),
                        ListTile(
                            leading: const Icon(Icons.add),
                            title: Text(l10n.settingsAddExpenseCategory),
                            onTap: () => showCategoryDialog(
                                context,
                                ref,
                                createKind: CategoryKind.expense,
                            ),
                        ),
                        // Секция ДОХОДНЫХ
                        _sectionTitle(context, l10n.categoryKindIncome),
                        for (final category
                            in list.where((c) => c.kind == CategoryKind.income))
                            ListTile(
                                leading: Container(
                                    width: 22,
                                    height: 22,
                                    decoration: BoxDecoration(
                                        color: Color(category.color),
                                        shape: BoxShape.circle,
                                    ),
                                ),
                                title: Text(
                                    category.isHidden
                                        ? '${category.name} (${l10n.categoryHiddenMark})'
                                        : category.name,
                                ),
                                onTap: () => showCategoryDialog(
                                    context,
                                    ref,
                                    category: category,
                                ),
                            ),
                        ListTile(
                            leading: const Icon(Icons.add),
                            title: Text(l10n.settingsAddIncomeCategory),
                            onTap: () => showCategoryDialog(
                                context,
                                ref,
                                createKind: CategoryKind.income,
                            ),
                        ),
                    ],
                ),
            ),
        );
    }
}
