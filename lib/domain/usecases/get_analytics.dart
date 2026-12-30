import 'package:treasurer/core/utils/dates.dart';
import 'package:treasurer/domain/entities/account.dart';
import 'package:treasurer/domain/entities/category.dart';
import 'package:treasurer/domain/entities/operation.dart';
import 'package:treasurer/domain/services/balance_calculator.dart';

/// Фильтры аналитики: период null = текущий месяц (PRD 7.5).
class AnalyticsFilters {
    const AnalyticsFilters({this.periodStart, this.periodEnd});

    /// Границы периода (включительно); null — текущий месяц.
    final DateTime? periodStart;
    final DateTime? periodEnd;
}

/// Доля категории в расходах периода.
class CategoryShare {
    const CategoryShare({
        required this.name,
        required this.color,
        required this.amountMinor,
        required this.share,
    });

    final String name;
    final int color; // ARGB
    final int amountMinor;

    /// Доля 0..1 от суммы расходов за период.
    final double share;
}

/// Данные аналитики одним срезом.
class AnalyticsData {
    const AnalyticsData({
        required this.periodStart,
        required this.periodEnd,
        required this.totalExpenseMinor,
        required this.categoryShares,
        required this.monthlyExpensesMinor,
        required this.monthLabels,
        required this.thisMonthExpenseMinor,
        required this.prevMonthExpenseMinor,
        required this.topOperations,
        required this.balanceByDayMinor,
    });

    /// Эффективный период расчёта (выбранный или текущий месяц).
    final DateTime periodStart;
    final DateTime periodEnd;
    final int totalExpenseMinor;

    /// Расходы по категориям, по убыванию суммы.
    final List<CategoryShare> categoryShares;

    /// Суммы расходов за последние 6 месяцев, от старых к новым.
    final List<int> monthlyExpensesMinor;

    /// Подписи месяцев для столбцов диаграммы, от старых к новым.
    final List<String> monthLabels;

    /// Для сравнения периодов (PRD 7.5).
    final int thisMonthExpenseMinor;
    final int prevMonthExpenseMinor;

    /// До 5 крупнейших расходов периода.
    final List<TxOperation> topOperations;

    /// Локальный баланс на конец каждого из последних 30 дней — график
    /// перенесён сюда из удалённого экрана «Бюджет» (PRD 7.5).
    final List<int> balanceByDayMinor;

    /// Изменение к прошлому месяцу в процентах; null — сравнение невозможно.
    double? get changePercent {
        if (prevMonthExpenseMinor == 0) return null;
        return (thisMonthExpenseMinor - prevMonthExpenseMinor) /
            prevMonthExpenseMinor *
            100;
    }
}

const List<String> _monthNames = [
    'янв',
    'фев',
    'мар',
    'апр',
    'май',
    'июн',
    'июл',
    'авг',
    'сен',
    'окт',
    'ноя',
    'дек',
];

DateTime _monthShift(DateTime now, int monthsBack) {
    var year = now.year;
    var month = now.month - monthsBack;
    while (month <= 0) {
        month += 12;
        year--;
    }
    return DateTime(year, month, 1);
}

/// Расчёт аналитики (PRD 7.5) — чистая функция: доли категорий,
/// динамика по месяцам, сравнение периодов, топ операций и график
/// локального баланса.
class GetAnalytics {
    const GetAnalytics();

    AnalyticsData call({
        required List<TxOperation> operations,
        required List<Category> categories,
        required List<Account> accounts,
        AnalyticsFilters filters = const AnalyticsFilters(),
        required DateTime now,
    }) {
        final periodStart = filters.periodStart ?? DateTime(now.year, now.month, 1);
        final periodEnd =
            filters.periodEnd ?? DateTime(now.year, now.month + 1, 0);
        final startMs = localMidnight(periodStart).millisecondsSinceEpoch;
        final endMs =
            nextDay(localMidnight(periodEnd)).millisecondsSinceEpoch;

        final expenses = operations
            .where((op) =>
                op.type == OperationType.expense &&
                op.dateMs >= startMs &&
                op.dateMs < endMs)
            .toList();

        final total =
            expenses.fold(0, (sum, op) => sum + op.amountMinor);

        // Суммы по категориям.
        final byCategory = <String, int>{};
        for (final op in expenses) {
            final id = op.categoryId ?? '';
            byCategory[id] = (byCategory[id] ?? 0) + op.amountMinor;
        }
        final categoryById = {for (final c in categories) c.id: c};

        // Группировка по ИМЕНИ (решение владельца от 28.12): пересозданная
        // категория с тем же именем — один сектор с суммой. Цвет берётся
        // у крупнейшей категории имени (entries отсортированы по убыванию).
        final nameAmount = <String, int>{};
        final nameColor = <String, int>{};
        final categoryEntries = byCategory.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));
        for (final entry in categoryEntries) {
            final category = categoryById[entry.key];
            final name = category?.name ?? 'Прочее';
            final color = category?.color ?? 0xFF90A4AE;
            nameAmount[name] = (nameAmount[name] ?? 0) + entry.value;
            nameColor.putIfAbsent(name, () => color);
        }

        final shares = nameAmount.entries.map((entry) {
            return CategoryShare(
                name: entry.key,
                color: nameColor[entry.key] ?? 0xFF90A4AE,
                amountMinor: entry.value,
                share: total == 0 ? 0 : entry.value / total,
            );
        }).toList()
          ..sort((a, b) => b.amountMinor.compareTo(a.amountMinor));

        // Динамика за 6 месяцев.
        final monthly = <int>[];
        final labels = <String>[];
        for (var back = 5; back >= 0; back--) {
            final monthStart = _monthShift(now, back);
            final sum = operations
                .where((op) =>
                    op.type == OperationType.expense &&
                    DateTime.fromMillisecondsSinceEpoch(op.dateMs).year ==
                        monthStart.year &&
                    DateTime.fromMillisecondsSinceEpoch(op.dateMs).month ==
                        monthStart.month)
                .fold(0, (sum, op) => sum + op.amountMinor);
            monthly.add(sum);
            labels.add(_monthNames[monthStart.month - 1]);
        }

        final thisMonth = monthly.last;
        final prevMonth = monthly.length >= 2 ? monthly[monthly.length - 2] : 0;

        final top = [...expenses]..sort(
            (a, b) => b.amountMinor.compareTo(a.amountMinor),
        );

        // График локального баланса за 30 дней (PRD 7.5, перенесён из «Бюджета»).
        final kinds = {for (final account in accounts) account.id: account.kind};
        final balanceByDay = BalanceCalculator.localBalanceByDay(
            accountKinds: kinds,
            operations: operations,
            today: now,
            days: 30,
        );

        return AnalyticsData(
            periodStart: periodStart,
            periodEnd: periodEnd,
            totalExpenseMinor: total,
            categoryShares: shares,
            monthlyExpensesMinor: monthly,
            monthLabels: labels,
            thisMonthExpenseMinor: thisMonth,
            prevMonthExpenseMinor: prevMonth,
            topOperations: top.take(5).toList(),
            balanceByDayMinor: balanceByDay,
        );
    }
}
