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
  String accrualPerDay(String amount) {
    return '$amount/день';
  }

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

  @override
  String get analyticsPeriodCurrentMonth => 'Текущий месяц';

  @override
  String get analyticsPeriodCustom => 'Свой период';

  @override
  String get analyticsTotalExpense => 'Расходы за период';

  @override
  String get analyticsByCategory => 'По категориям';

  @override
  String get analyticsMonthly => 'Динамика по месяцам';

  @override
  String get analyticsComparison => 'Сравнение периодов';

  @override
  String get analyticsThisMonth => 'Этот месяц';

  @override
  String get analyticsPrevMonth => 'Прошлый месяц';

  @override
  String get analyticsTopOperations => 'Топ операций';

  @override
  String get analyticsNoData => 'Нет расходов за период';

  @override
  String get analyticsNoComparison => 'В прошлом месяце нет данных';

  @override
  String get analyticsGrowth => 'больше, чем в прошлом месяце';

  @override
  String get analyticsDecline => 'меньше, чем в прошлом месяце';

  @override
  String get settingsNormSection => 'Норма и порог';

  @override
  String get settingsAppSection => 'Настройки приложения';

  @override
  String get settingsAccrualStart => 'Дата начала начислений';

  @override
  String get settingsTheme => 'Тема';

  @override
  String get themeDark => 'Тёмная';

  @override
  String get themeLight => 'Светлая';

  @override
  String get exportBackupSection => 'Экспорт и бэкап';

  @override
  String get exportHint => 'Файлы сохраняются в папку приложения (exports).';

  @override
  String get exportCsvTile => 'Экспорт CSV (таблица)';

  @override
  String get createBackupTile => 'Создать бэкап (JSON)';

  @override
  String get restoreBackupTile => 'Восстановить из бэкапа';

  @override
  String get restoreConfirmTitle => 'Восстановить из бэкапа?';

  @override
  String get restoreConfirmInfo =>
      'Все текущие данные будут заменены данными из файла. Продолжить?';

  @override
  String get exportReadyTitle => 'Экспорт готов';

  @override
  String get backupReadyTitle => 'Бэкап создан';

  @override
  String get copyPath => 'Скопировать путь';

  @override
  String get shareFile => 'Поделиться';

  @override
  String get pathCopied => 'Путь скопирован';

  @override
  String get restoreDone => 'Данные восстановлены';

  @override
  String get settingsFullReset => 'Полный сброс';

  @override
  String get settingsFullResetHint =>
      'Удалить все операции, добавленные счета и категории, сбросить норму, порог и дату начала';

  @override
  String get resetConfirmTitle => 'Полный сброс данных?';

  @override
  String get resetConfirmInfo =>
      'Будут удалены: все операции, добавленные счета и категории, история дневной нормы. Допустимый минус и дата начала начислений сбросятся к значениям по умолчанию. Действие необратимо.';

  @override
  String get resetConfirmButton => 'Сбросить';

  @override
  String get resetDone => 'Данные сброшены';

  @override
  String get restoreError => 'Не удалось восстановить: файл повреждён';

  @override
  String get done => 'Готово';

  @override
  String get settingsDailyNorm => 'Дневная норма';

  @override
  String get settingsThreshold => 'Допустимый минус';

  @override
  String get settingsNotifications => 'Уведомления';

  @override
  String get settingsAccountsSection => 'Счета';

  @override
  String get settingsCategoriesSection => 'Категории';

  @override
  String get settingsAddAccount => 'Добавить счёт';

  @override
  String get settingsAddExpenseCategory => 'Добавить расходную категорию';

  @override
  String get settingsAddIncomeCategory => 'Добавить доходную категорию';

  @override
  String get accountKindMain => 'Основной';

  @override
  String get accountKindBuffer => 'Буфер';

  @override
  String get accountKindRegular => 'Обычный';

  @override
  String get archivedMark => 'в архиве';

  @override
  String get categoryHiddenMark => 'скрыта';

  @override
  String get accountNameLabel => 'Название счёта';

  @override
  String get categoryNameLabel => 'Название категории';

  @override
  String get categoryColorLabel => 'Цвет';

  @override
  String get accountsDeleteHint =>
      'Нажмите на счёт, чтобы изменить его или удалить. Удалить можно только счёт, по которому нет операций; основной и буферный счёт удалить нельзя.';

  @override
  String get categoriesDeleteHint =>
      'Нажмите на категорию, чтобы изменить её или удалить. Удалённая категория продолжит отображаться в старых операциях.';

  @override
  String get categoryKindExpense => 'Расходная';

  @override
  String get categoryKindIncome => 'Доходная';

  @override
  String get accountTitle => 'Счёт';

  @override
  String get categoryTitle => 'Категория';

  @override
  String get save => 'Сохранить';

  @override
  String get errorNameEmpty => 'Введите название';

  @override
  String get errorAccountHasOperations =>
      'Нельзя удалить: по этому счёту есть операции';

  @override
  String get errorAccountNameExists => 'Счёт с таким названием уже есть';

  @override
  String get thresholdDialogTitle => 'Допустимый минус';

  @override
  String get thresholdDialogHint => 'Сколько можно уйти в минус (0 — нельзя)';
}
