/// Отправка уведомлений — абстракция над системными уведомлениями
/// (PRD 6.4, SPEC 9). Домен не знает о плагинах.
abstract interface class ThresholdAlertSender {
    /// Уведомление «локальный баланс ниже допустимого минуса».
    Future<void> sendBalanceAlert(int balanceMinor);
}
