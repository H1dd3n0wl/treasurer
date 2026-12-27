// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get appTitle => 'Treasurer';

  @override
  String get tabDashboard => 'Дашборд';

  @override
  String get tabHistory => 'История';

  @override
  String get tabAnalytics => 'Аналитика';

  @override
  String get tabBudget => 'Бюджет';

  @override
  String get tabSettings => 'Настройки';

  @override
  String get quickAddTitle => 'Быстрый ввод';

  @override
  String get fabTooltipAdd => 'Добавить операцию';

  @override
  String get screenPlaceholder => 'Экран в разработке';

  @override
  String get dashboardLocalBalance => 'Локальный баланс';

  @override
  String get dashboardNormPerDay => 'Норма в день';

  @override
  String get dashboardTodayExpense => 'Расходы сегодня';

  @override
  String get dashboardMonthExpense => 'Расходы за месяц';

  @override
  String get dashboardBufferBalance => 'Баланс буфера';

  @override
  String get dashboardCloseMinus => 'Закрыть минус из буфера';

  @override
  String get dashboardLastOperations => 'Последние операции';

  @override
  String get dashboardEmptyOperations => 'Операций пока нет';

  @override
  String get dashboardSetRateHint => 'Норма не задана — начисления не идут';

  @override
  String get dashboardSetRateAction => 'Установить норму';

  @override
  String get dashboardLoadError => 'Не удалось загрузить данные';

  @override
  String get retry => 'Повторить';

  @override
  String get closeMinusTitle => 'Закрыть минус';

  @override
  String closeMinusInfo(String amount) {
    return 'Перевести $amount из буфера в основной счёт?';
  }

  @override
  String get closeMinusConfirm => 'Перевести';

  @override
  String get cancel => 'Отмена';

  @override
  String get setRateTitle => 'Дневная норма';

  @override
  String get setRateHint => 'Сколько начисляется на основной счёт каждый день';

  @override
  String get setRateSave => 'Сохранить';

  @override
  String get snackbarSaved => 'Сохранено';

  @override
  String get errorAmountInvalid => 'Введите корректную сумму';

  @override
  String get errorRateInvalid => 'Норма должна быть больше нуля';

  @override
  String get quickAddTypeExpense => 'Расход';

  @override
  String get quickAddTypeIncome => 'Доход';

  @override
  String get quickAddTypeTransfer => 'Перевод';

  @override
  String get quickAddAmountLabel => 'Сумма';

  @override
  String get quickAddCategoryLabel => 'Категория';

  @override
  String get quickAddCategoryRequired => 'Выберите категорию';

  @override
  String get quickAddAccountLabel => 'Счёт';

  @override
  String get quickAddTransferFrom => 'Из счёта';

  @override
  String get quickAddTransferTo => 'На счёт';

  @override
  String get quickAddSelectAccounts => 'Выберите оба счёта';

  @override
  String get quickAddDateLabel => 'Дата';

  @override
  String get quickAddNoteLabel => 'Комментарий';

  @override
  String get quickAddNoteHint => 'Необязательно';

  @override
  String get quickAddSave => 'Сохранить';

  @override
  String get opTypeExpense => 'Расход';

  @override
  String get opTypeIncome => 'Доход';

  @override
  String get opTypeTransfer => 'Перевод';

  @override
  String get opTypeAccrual => 'Начисление';

  @override
  String get historyFilters => 'Фильтры';

  @override
  String get historySearchHint => 'Поиск по комментарию';

  @override
  String get historyTypeAll => 'Все';

  @override
  String get historyAllAccounts => 'Все счета';

  @override
  String get historyAllCategories => 'Все категории';

  @override
  String get historyPeriodAll => 'Весь период';

  @override
  String get historyAccrualsSection => 'Начисления';

  @override
  String get historyEmpty => 'Ничего не найдено';

  @override
  String get detailAccount => 'Счёт';

  @override
  String get detailTransferTo => 'На счёт';

  @override
  String get detailCategory => 'Категория';

  @override
  String get detailDate => 'Дата';

  @override
  String get detailNote => 'Комментарий';

  @override
  String get editOperationTitle => 'Редактирование операции';

  @override
  String get edit => 'Изменить';

  @override
  String get delete => 'Удалить';

  @override
  String get deleteOperationTitle => 'Удалить операцию?';

  @override
  String get deleteOperationInfo => 'Операция будет помечена удалённой';

  @override
  String get snackbarDeleted => 'Удалено';

  @override
  String get budgetCurrentNorm => 'Текущая норма';

  @override
  String get budgetNormHistory => 'История нормы';

  @override
  String get budgetChangeNorm => 'Изменить норму';

  @override
  String get budgetThreshold => 'Допустимый минус';

  @override
  String get budgetNoMinusAllowed => 'Минус недопустим';

  @override
  String get budgetRemaining => 'Остаток до порога';

  @override
  String get budgetBelowThreshold => 'Вы ниже допустимого минуса!';

  @override
  String get budgetBalanceChart => 'Баланс за 30 дней';
}
