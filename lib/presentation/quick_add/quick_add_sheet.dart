import 'package:flutter/services.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:treasurer/core/errors/domain_exception.dart';
import 'package:treasurer/core/utils/dates.dart';
import 'package:treasurer/core/utils/money.dart';
import 'package:treasurer/domain/entities/account.dart';
import 'package:treasurer/domain/entities/category.dart';
import 'package:treasurer/domain/entities/operation.dart';
import 'package:treasurer/l10n/generated/app_localizations.dart';

import 'package:treasurer/presentation/providers/catalog_providers.dart';
import 'package:treasurer/presentation/providers/dashboard_provider.dart';
import 'package:treasurer/presentation/providers/history_provider.dart';
import 'package:treasurer/presentation/providers/usecases_providers.dart';
import 'package:treasurer/presentation/widgets/toast.dart';

/// Форма быстрого ввода операции (PRD 7.3): расход / доход / перевод
/// за 2–3 касания. С [initial] — редактирование существующей операции.
/// Валюта на форме не отображается (PRD 6.2).
class QuickAddSheet extends ConsumerStatefulWidget {
    const QuickAddSheet({super.key, this.initial});

    /// Если задана — режим редактирования существующей операции.
    final TxOperation? initial;

    @override
    ConsumerState<QuickAddSheet> createState() => _QuickAddSheetState();
}

class _QuickAddSheetState extends ConsumerState<QuickAddSheet> {
    OperationType _type = OperationType.expense;
    final _amountController = TextEditingController();
    final _noteController = TextEditingController();
    String? _categoryId;
    String? _fromAccountId;
    String? _toAccountId;
    DateTime _date = DateTime.now();
    bool _saving = false;

    /// Редактируем существующую операцию (не начисление).
    bool get _isEditing => widget.initial != null;

    @override
    void initState() {
        super.initState();
        final initial = widget.initial;
        if (initial != null) {
            _type = initial.type;
            _amountController.text = plainAmount(initial.amountMinor);
            _noteController.text = initial.note ?? '';
            _categoryId = initial.categoryId;
            _fromAccountId = initial.accountId;
            _toAccountId = initial.accountToId;
            _date = DateTime.fromMillisecondsSinceEpoch(initial.dateMs);
        }
    }

    @override
    void dispose() {
        _amountController.dispose();
        _noteController.dispose();
        super.dispose();
    }

    void _switchType(OperationType type) {
        setState(() {
            _type = type;
            _categoryId = null;
        });
    }

    /// Счёт по умолчанию для «Счёт»/«Из счёта»:
    /// расход/доход — Основной; перевод — первый не-основной (PRD 5.4).
    String? _defaultFromId(List<Account> accounts) {
        if (accounts.isEmpty) return null;
        if (_type == OperationType.transfer) {
            return accounts
                .where((account) => account.kind != AccountKind.main)
                .firstOrNull
                ?.id;
        }
        return accounts
                .where((account) => account.kind == AccountKind.main)
                .firstOrNull
                ?.id ??
            accounts.first.id;
    }

    /// Счёт по умолчанию для «На счёт» (только перевод): Основной, если
    /// он не выбран источником; иначе первый другой счёт.
    String? _defaultToId(List<Account> accounts) {
        final from = _effectiveFromId(accounts);
        return accounts
                .where((account) => account.id != from)
                .where((account) => account.kind == AccountKind.main)
                .firstOrNull
                ?.id ??
            accounts.where((a) => a.id != from).firstOrNull?.id;
    }

    String? _effectiveFromId(List<Account> accounts) =>
        _fromAccountId ?? _defaultFromId(accounts);

    String? _effectiveToId(List<Account> accounts) =>
        _toAccountId ?? _defaultToId(accounts);

    Future<void> _pickDate() async {
        final picked = await showDatePicker(
            context: context,
            initialDate: _date,
            // Даты в будущем запрещены (PRD 6.1).
            firstDate: kFirstSelectableDate,
            lastDate: DateTime.now(),
        );
        if (picked != null) {
            setState(() => _date = picked);
        }
    }

    void _showSnack(String message) {
        AppToast.show(message, error: true);
    }

    Future<void> _save() async {
        if (_saving) return;
        final l10n = AppLocalizations.of(context)!;

        int amountMinor;
        try {
            amountMinor = parseMinor(_amountController.text);
        } on FormatException {
            _showSnack(l10n.errorAmountInvalid);
            return;
        }

        final accounts =
            ref.read(liveAccountsProvider).value ?? const <Account>[];
        final fromId = _effectiveFromId(accounts);
        final toId = _effectiveToId(accounts);
        if (_type != OperationType.transfer && _categoryId == null) {
            _showSnack(l10n.quickAddCategoryRequired);
            return;
        }
        if (fromId == null) {
            _showSnack(l10n.quickAddSelectAccounts);
            return;
        }
        if (_type == OperationType.transfer && toId == null) {
            _showSnack(l10n.quickAddSelectAccounts);
            return;
        }

        setState(() => _saving = true);
        final navigator = Navigator.of(context);
        try {
            if (_isEditing) {
                final initial = widget.initial!;
                await ref.read(updateOperationProvider)(TxOperation(
                    id: initial.id,
                    type: _type,
                    amountMinor: amountMinor,
                    accountId: fromId,
                    accountToId:
                        _type == OperationType.transfer ? _toAccountId : null,
                    amountToMinor: _type == OperationType.transfer
                        ? initial.amountToMinor
                        : null,
                    categoryId:
                        _type == OperationType.transfer ? null : _categoryId,
                    dateMs: _date.millisecondsSinceEpoch,
                    note: _noteOrNull(),
                ));
            } else {
                switch (_type) {
                    case OperationType.expense:
                        await ref.read(saveExpenseProvider)(
                            amountMinor: amountMinor,
                            accountId: fromId,
                            categoryId: _categoryId!,
                            date: _date,
                            note: _noteOrNull(),
                        );
                    case OperationType.income:
                        await ref.read(saveIncomeProvider)(
                            amountMinor: amountMinor,
                            accountId: fromId,
                            categoryId: _categoryId!,
                            date: _date,
                            note: _noteOrNull(),
                        );
                    case OperationType.transfer:
                        await ref.read(saveTransferProvider)(
                            amountMinor: amountMinor,
                            fromAccountId: fromId,
                            toAccountId: toId!,
                            date: _date,
                            note: _noteOrNull(),
                        );
                    case OperationType.accrual:
                        throw StateError('Начисление нельзя создать вручную');
                }
            }
            ref.invalidate(dashboardProvider);
            ref.invalidate(operationsProvider);
            // Проверка порога сразу после операции (SPEC 4.3).
            await ref.read(checkThresholdAlertProvider)();
            AppToast.show(l10n.snackbarSaved);
            navigator.pop();
        } on DomainException catch (error) {
            // Тост поверх шита (замечание владельца: снекбары были не видны).
            AppToast.show(error.message, error: true);
        } finally {
            if (mounted) setState(() => _saving = false);
        }
    }

    String? _noteOrNull() {
        final text = _noteController.text.trim();
        return text.isEmpty ? null : text;
    }

    @override
    Widget build(BuildContext context) {
        final l10n = AppLocalizations.of(context)!;
        final theme = Theme.of(context);
        // Riverpod 3: .value возвращает данные или null во время загрузки.
        final expenseCategories =
            ref.watch(expenseCategoriesProvider).value ?? const <Category>[];
        final incomeCategories =
            ref.watch(incomeCategoriesProvider).value ?? const <Category>[];
        final accounts = ref.watch(liveAccountsProvider).value ?? const <Account>[];

        final categories = _type == OperationType.expense
            ? expenseCategories
            : incomeCategories;
        final effectiveFrom = _effectiveFromId(accounts);
        final effectiveTo = _effectiveToId(accounts);

        return SafeArea(
            child: Padding(
                padding: EdgeInsets.fromLTRB(
                    16,
                    16,
                    16,
                    16 + MediaQuery.viewInsetsOf(context).bottom,
                ),
                child: SingleChildScrollView(
                    child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                            Text(
                                _isEditing
                                    ? l10n.editOperationTitle
                                    : l10n.quickAddTitle,
                                style: Theme.of(context).textTheme.titleLarge,
                                textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 16),
                            if (!_isEditing)
                                SegmentedButton<OperationType>(
                                    segments: [
                                        ButtonSegment(
                                            value: OperationType.expense,
                                            label: Text(l10n.quickAddTypeExpense),
                                            icon: const Icon(Icons.south),
                                        ),
                                        ButtonSegment(
                                            value: OperationType.income,
                                            label: Text(l10n.quickAddTypeIncome),
                                            icon: const Icon(Icons.north),
                                        ),
                                        ButtonSegment(
                                            value: OperationType.transfer,
                                            label: Text(l10n.quickAddTypeTransfer),
                                            icon: const Icon(Icons.swap_horiz),
                                        ),
                                    ],
                                    selected: {_type},
                                    onSelectionChanged: (selection) =>
                                        _switchType(selection.first),
                                ),
                            const SizedBox(height: 16),
                            TextField(
                                key: const Key('quick-add-amount'),
                                controller: _amountController,
                                autofocus: true,
                                keyboardType: const TextInputType.numberWithOptions(
                                    decimal: true,
                                ),
                                inputFormatters: [
                                    FilteringTextInputFormatter.allow(
                                        RegExp(r'[0-9.,]'),
                                    ),
                                ],
                                decoration: InputDecoration(
                                    labelText: l10n.quickAddAmountLabel,
                                    border: const OutlineInputBorder(),
                                ),
                            ),
                            const SizedBox(height: 16),

                            if (_type == OperationType.transfer) ...[
                                DropdownButtonFormField<String>(
                                    key: ValueKey('from-$effectiveFrom'),
                                    initialValue: effectiveFrom,
                                    decoration: InputDecoration(
                                        labelText: l10n.quickAddTransferFrom,
                                        border: const OutlineInputBorder(),
                                    ),
                                    // Полный список, но Основной заблокирован:
                                    // переводы из основного запрещены (PRD 5.4).
                                    // Краш-ассерт «0 или 2+ item» исключён —
                                    // выбранное значение всегда есть в списке.
                                    items: [
                                        for (final account in accounts)
                                            DropdownMenuItem(
                                                value: account.id,
                                                enabled: account.kind !=
                                                    AccountKind.main,
                                                child: Text(
                                                    account.name,
                                                    style: account.kind ==
                                                            AccountKind.main
                                                        ? theme.textTheme
                                                            .bodyLarge
                                                            ?.copyWith(
                                                            color: theme
                                                                .disabledColor,
                                                        )
                                                        : null,
                                                ),
                                            ),
                                    ],
                                    onChanged: (value) {
                                        if (value == null) return;
                                        setState(() {
                                            _fromAccountId = value;
                                            // «На» не может совпасть с «Из» —
                                            // подбираем другой получатель.
                                            if (_toAccountId == value) {
                                                _toAccountId = accounts
                                                    .where((a) => a.id != value)
                                                    .where((a) =>
                                                        a.kind ==
                                                        AccountKind.main)
                                                    .firstOrNull
                                                    ?.id ??
                                                accounts
                                                    .where((a) => a.id != value)
                                                    .firstOrNull
                                                    ?.id;
                                            }
                                        });
                                    },
                                ),
                                const SizedBox(height: 12),
                                DropdownButtonFormField<String>(
                                    key: ValueKey('to-$effectiveTo'),
                                    initialValue: effectiveTo,
                                    decoration: InputDecoration(
                                        labelText: l10n.quickAddTransferTo,
                                        border: const OutlineInputBorder(),
                                    ),
                                    // Полный список; счёт-источник заблокирован
                                    // («сам в себя» нельзя), значение всегда
                                    // присутствует в списке — краш-ассерта нет.
                                    items: [
                                        for (final account in accounts)
                                            DropdownMenuItem(
                                                value: account.id,
                                                enabled: account.id !=
                                                    _fromAccountId,
                                                child: Text(
                                                    account.name,
                                                    style: account.id ==
                                                            _fromAccountId
                                                        ? theme.textTheme
                                                            .bodyLarge
                                                            ?.copyWith(
                                                            color: theme
                                                                .disabledColor,
                                                        )
                                                        : null,
                                                ),
                                            ),
                                    ],
                                    onChanged: (value) =>
                                        setState(() => _toAccountId = value),
                                ),
                            ] else ...[
                                DropdownButtonFormField<String>(
                                    key: ValueKey('acc-$effectiveFrom'),
                                    initialValue: effectiveFrom,
                                    decoration: InputDecoration(
                                        labelText: l10n.quickAddAccountLabel,
                                        border: const OutlineInputBorder(),
                                    ),
                                    items: accounts
                                        .map(
                                            (account) => DropdownMenuItem(
                                                value: account.id,
                                                child: Text(account.name),
                                            ),
                                        )
                                        .toList(),
                                    onChanged: (value) =>
                                        setState(() => _fromAccountId = value),
                                ),
                            ],
                            const SizedBox(height: 16),

                            if (_type != OperationType.transfer) ...[
                                Text(
                                    l10n.quickAddCategoryLabel,
                                    style: Theme.of(context).textTheme.labelLarge,
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                        for (final category in categories)
                                            ChoiceChip(
                                                label: Text(category.name),
                                                selected: _categoryId == category.id,
                                                onSelected: (_) => setState(
                                                    () => _categoryId = category.id,
                                                ),
                                            ),
                                    ],
                                ),
                                const SizedBox(height: 16),
                            ],

                            Row(
                                children: [
                                    OutlinedButton.icon(
                                        onPressed: _pickDate,
                                        icon: const Icon(Icons.calendar_today),
                                        label: Text(formatDate(_date)),
                                    ),
                                ],
                            ),
                            const SizedBox(height: 16),
                            TextField(
                                controller: _noteController,
                                decoration: InputDecoration(
                                    labelText: l10n.quickAddNoteLabel,
                                    hintText: l10n.quickAddNoteHint,
                                    border: const OutlineInputBorder(),
                                ),
                            ),
                            const SizedBox(height: 20),
                            FilledButton(
                                onPressed: _saving ? null : _save,
                                child: Text(l10n.quickAddSave),
                            ),
                        ],
                    ),
                ),
            ),
        );
    }
}

/// Открывает панель быстрого ввода; с [initial] — редактирование операции.
Future<void> showQuickAddSheet(
    BuildContext context, {
    TxOperation? initial,
}) {
    return showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        // Панель не должна залезать под строку состояния (замечание
        // с тестового запуска).
        useSafeArea: true,
        builder: (_) => QuickAddSheet(initial: initial),
    );
}
