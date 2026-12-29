import 'package:treasurer/domain/entities/balance_snapshot.dart';

/// Расчёт балансов. Реализация (этап 4) берёт данные из БД и считает
/// их через BalanceCalculator (SPEC 4.1, 4.3).
abstract interface class BalanceRepository {
    /// Полный срез: локальный баланс + балансы всех живых счетов.
    Future<BalanceSnapshot> snapshot();
}
