import 'package:drift/drift.dart';

/// Описание таблиц базы данных (SPEC 3.2).
///
/// Общие принципы:
/// - все первичные ключи — TEXT UUID (без автоприращений), задел под синхронизацию;
/// - деньги хранятся в INTEGER копейках;
/// - время — epoch ms (UTC); границы суток для начислений считаются
///   в локальной таймзоне (см. SPEC 4.2);
/// - у сущностей есть createdAt/updatedAt и nullable deletedAt:
///   NULL = запись живая, иначе — «мягко удалённая».

/// Счёт (кошелёк): основной, буферный или обычный.
@TableIndex(name: 'idx_accounts_kind', columns: {#kind})
@DataClassName('AccountRow')
class Accounts extends Table {
    TextColumn get id => text()();
    TextColumn get name => text()();
    TextColumn get kind => text()(); // 'main' | 'buffer' | 'regular'
    TextColumn get icon => text()(); // имя иконки Material
    IntColumn get color => integer()(); // ARGB
    IntColumn get initialBalance =>
        integer().withDefault(const Constant(0))(); // только для 'regular'
    TextColumn get currencyCode =>
        text().withDefault(const Constant('BYN'))(); // базовая валюта; скрыто в UI (PRD 6.2)
    IntColumn get sortOrder => integer().withDefault(const Constant(0))();
    BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
    IntColumn get createdAt => integer()();
    IntColumn get updatedAt => integer()();
    IntColumn get deletedAt => integer().nullable()();

    @override
    Set<Column> get primaryKey => {id};
}

/// Категория расхода или дохода.
@TableIndex(name: 'idx_categories_kind', columns: {#kind, #isHidden})
@DataClassName('CategoryRow')
class Categories extends Table {
    TextColumn get id => text()();
    TextColumn get name => text()();
    TextColumn get kind => text()(); // 'expense' | 'income'
    TextColumn get icon => text()();
    IntColumn get color => integer()(); // ARGB
    BoolColumn get isBuiltIn =>
        boolean().withDefault(const Constant(false))(); // встроенные не удаляются
    IntColumn get sortOrder => integer().withDefault(const Constant(0))();
    BoolColumn get isHidden =>
        boolean().withDefault(const Constant(false))(); // «скрыть» вместо удаления
    IntColumn get createdAt => integer()();
    IntColumn get updatedAt => integer()();
    IntColumn get deletedAt => integer().nullable()();

    @override
    Set<Column> get primaryKey => {id};
}

/// Единый журнал операций (ledger): расход, доход, перевод, начисление.
@TableIndex(name: 'idx_transactions_date', columns: {#date})
@TableIndex(name: 'idx_transactions_type', columns: {#type})
@TableIndex(name: 'idx_transactions_account', columns: {#accountId})
@TableIndex(name: 'idx_transactions_category', columns: {#categoryId})
@TableIndex(name: 'idx_transactions_accrual_date', columns: {#accrualDate})
@DataClassName('TransactionRow')
class Transactions extends Table {
    TextColumn get id => text()();
    TextColumn get type => text()(); // 'expense' | 'income' | 'transfer' | 'accrual'
    IntColumn get amount => integer()(); // копейки, > 0
    TextColumn get accountId =>
        text().references(Accounts, #id)(); // счёт списания / зачисления
    @ReferenceName('transfersIn')
    TextColumn get accountToId =>
        text().nullable().references(Accounts, #id)(); // только transfer
    IntColumn get amountTo => integer().nullable()(); // сумма на счёте назначения
    TextColumn get categoryId => text().nullable().references(Categories, #id)();
    IntColumn get date => integer()(); // epoch ms, дата операции
    IntColumn get accrualDate => integer().nullable()(); // только accrual: за какой день
    TextColumn get note => text().nullable()();
    IntColumn get createdAt => integer()();
    IntColumn get updatedAt => integer()();
    IntColumn get deletedAt => integer().nullable()();

    @override
    Set<Column> get primaryKey => {id};
}

/// История дневной нормы: текущая норма = запись с максимальным
/// effectiveFrom, не превышающим текущий день (SPEC 3.2).
@DataClassName('DailyRateRow')
class DailyRateHistory extends Table {
    TextColumn get id => text()();
    IntColumn get rate => integer()(); // копейки в сутки
    IntColumn get effectiveFrom => integer()(); // epoch ms, локальная полночь дня начала
    IntColumn get createdAt => integer()();
    IntColumn get updatedAt => integer()();
    // deletedAt нет: история нормы не удаляется (SPEC 3.2).

    @override
    Set<Column> get primaryKey => {id};
}

/// Настройки приложения в формате key-value (SPEC 3.2).
@DataClassName('AppSettingRow')
class AppSettings extends Table {
    TextColumn get key => text()(); // например 'negativeThreshold'
    TextColumn get value => text()(); // значения сериализуются в строку

    @override
    Set<Column> get primaryKey => {key};
}
