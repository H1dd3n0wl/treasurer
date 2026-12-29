import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ru.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('ru')];

  /// No description provided for @appTitle.
  ///
  /// In ru, this message translates to:
  /// **'Treasurer'**
  String get appTitle;

  /// No description provided for @tabDashboard.
  ///
  /// In ru, this message translates to:
  /// **'Дашборд'**
  String get tabDashboard;

  /// No description provided for @tabHistory.
  ///
  /// In ru, this message translates to:
  /// **'История'**
  String get tabHistory;

  /// No description provided for @tabAnalytics.
  ///
  /// In ru, this message translates to:
  /// **'Аналитика'**
  String get tabAnalytics;

  /// No description provided for @tabBudget.
  ///
  /// In ru, this message translates to:
  /// **'Бюджет'**
  String get tabBudget;

  /// No description provided for @tabSettings.
  ///
  /// In ru, this message translates to:
  /// **'Настройки'**
  String get tabSettings;

  /// No description provided for @quickAddTitle.
  ///
  /// In ru, this message translates to:
  /// **'Быстрый ввод'**
  String get quickAddTitle;

  /// No description provided for @fabTooltipAdd.
  ///
  /// In ru, this message translates to:
  /// **'Добавить операцию'**
  String get fabTooltipAdd;

  /// No description provided for @screenPlaceholder.
  ///
  /// In ru, this message translates to:
  /// **'Экран в разработке'**
  String get screenPlaceholder;

  /// No description provided for @dashboardLocalBalance.
  ///
  /// In ru, this message translates to:
  /// **'Локальный баланс'**
  String get dashboardLocalBalance;

  /// No description provided for @dashboardNormPerDay.
  ///
  /// In ru, this message translates to:
  /// **'Норма в день'**
  String get dashboardNormPerDay;

  /// No description provided for @dashboardTodayExpense.
  ///
  /// In ru, this message translates to:
  /// **'Расходы сегодня'**
  String get dashboardTodayExpense;

  /// No description provided for @dashboardMonthExpense.
  ///
  /// In ru, this message translates to:
  /// **'Расходы за месяц'**
  String get dashboardMonthExpense;

  /// No description provided for @dashboardBufferBalance.
  ///
  /// In ru, this message translates to:
  /// **'Баланс буфера'**
  String get dashboardBufferBalance;

  /// No description provided for @dashboardCloseMinus.
  ///
  /// In ru, this message translates to:
  /// **'Закрыть минус из буфера'**
  String get dashboardCloseMinus;

  /// No description provided for @dashboardLastOperations.
  ///
  /// In ru, this message translates to:
  /// **'Последние операции'**
  String get dashboardLastOperations;

  /// No description provided for @dashboardEmptyOperations.
  ///
  /// In ru, this message translates to:
  /// **'Операций пока нет'**
  String get dashboardEmptyOperations;

  /// No description provided for @dashboardSetRateHint.
  ///
  /// In ru, this message translates to:
  /// **'Норма не задана — начисления не идут'**
  String get dashboardSetRateHint;

  /// No description provided for @dashboardSetRateAction.
  ///
  /// In ru, this message translates to:
  /// **'Установить норму'**
  String get dashboardSetRateAction;

  /// No description provided for @dashboardLoadError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить данные'**
  String get dashboardLoadError;

  /// No description provided for @retry.
  ///
  /// In ru, this message translates to:
  /// **'Повторить'**
  String get retry;

  /// No description provided for @closeMinusTitle.
  ///
  /// In ru, this message translates to:
  /// **'Закрыть минус'**
  String get closeMinusTitle;

  /// No description provided for @closeMinusInfo.
  ///
  /// In ru, this message translates to:
  /// **'Перевести {amount} из буфера в основной счёт?'**
  String closeMinusInfo(String amount);

  /// No description provided for @closeMinusConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Перевести'**
  String get closeMinusConfirm;

  /// No description provided for @cancel.
  ///
  /// In ru, this message translates to:
  /// **'Отмена'**
  String get cancel;

  /// No description provided for @setRateTitle.
  ///
  /// In ru, this message translates to:
  /// **'Дневная норма'**
  String get setRateTitle;

  /// No description provided for @setRateHint.
  ///
  /// In ru, this message translates to:
  /// **'Сколько начисляется на основной счёт каждый день'**
  String get setRateHint;

  /// No description provided for @setRateSave.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить'**
  String get setRateSave;

  /// No description provided for @snackbarSaved.
  ///
  /// In ru, this message translates to:
  /// **'Сохранено'**
  String get snackbarSaved;

  /// No description provided for @errorAmountInvalid.
  ///
  /// In ru, this message translates to:
  /// **'Введите корректную сумму'**
  String get errorAmountInvalid;

  /// No description provided for @errorRateInvalid.
  ///
  /// In ru, this message translates to:
  /// **'Норма должна быть больше нуля'**
  String get errorRateInvalid;

  /// No description provided for @quickAddTypeExpense.
  ///
  /// In ru, this message translates to:
  /// **'Расход'**
  String get quickAddTypeExpense;

  /// No description provided for @quickAddTypeIncome.
  ///
  /// In ru, this message translates to:
  /// **'Доход'**
  String get quickAddTypeIncome;

  /// No description provided for @quickAddTypeTransfer.
  ///
  /// In ru, this message translates to:
  /// **'Перевод'**
  String get quickAddTypeTransfer;

  /// No description provided for @quickAddAmountLabel.
  ///
  /// In ru, this message translates to:
  /// **'Сумма'**
  String get quickAddAmountLabel;

  /// No description provided for @quickAddCategoryLabel.
  ///
  /// In ru, this message translates to:
  /// **'Категория'**
  String get quickAddCategoryLabel;

  /// No description provided for @quickAddCategoryRequired.
  ///
  /// In ru, this message translates to:
  /// **'Выберите категорию'**
  String get quickAddCategoryRequired;

  /// No description provided for @quickAddAccountLabel.
  ///
  /// In ru, this message translates to:
  /// **'Счёт'**
  String get quickAddAccountLabel;

  /// No description provided for @quickAddTransferFrom.
  ///
  /// In ru, this message translates to:
  /// **'Из счёта'**
  String get quickAddTransferFrom;

  /// No description provided for @quickAddTransferTo.
  ///
  /// In ru, this message translates to:
  /// **'На счёт'**
  String get quickAddTransferTo;

  /// No description provided for @quickAddSelectAccounts.
  ///
  /// In ru, this message translates to:
  /// **'Выберите оба счёта'**
  String get quickAddSelectAccounts;

  /// No description provided for @quickAddDateLabel.
  ///
  /// In ru, this message translates to:
  /// **'Дата'**
  String get quickAddDateLabel;

  /// No description provided for @quickAddNoteLabel.
  ///
  /// In ru, this message translates to:
  /// **'Комментарий'**
  String get quickAddNoteLabel;

  /// No description provided for @quickAddNoteHint.
  ///
  /// In ru, this message translates to:
  /// **'Необязательно'**
  String get quickAddNoteHint;

  /// No description provided for @quickAddSave.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить'**
  String get quickAddSave;

  /// No description provided for @opTypeExpense.
  ///
  /// In ru, this message translates to:
  /// **'Расход'**
  String get opTypeExpense;

  /// No description provided for @opTypeIncome.
  ///
  /// In ru, this message translates to:
  /// **'Доход'**
  String get opTypeIncome;

  /// No description provided for @opTypeTransfer.
  ///
  /// In ru, this message translates to:
  /// **'Перевод'**
  String get opTypeTransfer;

  /// No description provided for @opTypeAccrual.
  ///
  /// In ru, this message translates to:
  /// **'Начисление'**
  String get opTypeAccrual;

  /// No description provided for @accrualPerDay.
  ///
  /// In ru, this message translates to:
  /// **'{amount}/день'**
  String accrualPerDay(String amount);

  /// No description provided for @historyFilters.
  ///
  /// In ru, this message translates to:
  /// **'Фильтры'**
  String get historyFilters;

  /// No description provided for @historySearchHint.
  ///
  /// In ru, this message translates to:
  /// **'Поиск по комментарию'**
  String get historySearchHint;

  /// No description provided for @historyTypeAll.
  ///
  /// In ru, this message translates to:
  /// **'Все'**
  String get historyTypeAll;

  /// No description provided for @historyAllAccounts.
  ///
  /// In ru, this message translates to:
  /// **'Все счета'**
  String get historyAllAccounts;

  /// No description provided for @historyAllCategories.
  ///
  /// In ru, this message translates to:
  /// **'Все категории'**
  String get historyAllCategories;

  /// No description provided for @historyPeriodAll.
  ///
  /// In ru, this message translates to:
  /// **'Весь период'**
  String get historyPeriodAll;

  /// No description provided for @historyAccrualsSection.
  ///
  /// In ru, this message translates to:
  /// **'Начисления'**
  String get historyAccrualsSection;

  /// No description provided for @historyEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Ничего не найдено'**
  String get historyEmpty;

  /// No description provided for @detailAccount.
  ///
  /// In ru, this message translates to:
  /// **'Счёт'**
  String get detailAccount;

  /// No description provided for @detailTransferTo.
  ///
  /// In ru, this message translates to:
  /// **'На счёт'**
  String get detailTransferTo;

  /// No description provided for @detailCategory.
  ///
  /// In ru, this message translates to:
  /// **'Категория'**
  String get detailCategory;

  /// No description provided for @detailDate.
  ///
  /// In ru, this message translates to:
  /// **'Дата'**
  String get detailDate;

  /// No description provided for @detailNote.
  ///
  /// In ru, this message translates to:
  /// **'Комментарий'**
  String get detailNote;

  /// No description provided for @editOperationTitle.
  ///
  /// In ru, this message translates to:
  /// **'Редактирование операции'**
  String get editOperationTitle;

  /// No description provided for @edit.
  ///
  /// In ru, this message translates to:
  /// **'Изменить'**
  String get edit;

  /// No description provided for @delete.
  ///
  /// In ru, this message translates to:
  /// **'Удалить'**
  String get delete;

  /// No description provided for @deleteOperationTitle.
  ///
  /// In ru, this message translates to:
  /// **'Удалить операцию?'**
  String get deleteOperationTitle;

  /// No description provided for @deleteOperationInfo.
  ///
  /// In ru, this message translates to:
  /// **'Операция будет помечена удалённой'**
  String get deleteOperationInfo;

  /// No description provided for @snackbarDeleted.
  ///
  /// In ru, this message translates to:
  /// **'Удалено'**
  String get snackbarDeleted;

  /// No description provided for @budgetCurrentNorm.
  ///
  /// In ru, this message translates to:
  /// **'Текущая норма'**
  String get budgetCurrentNorm;

  /// No description provided for @budgetNormHistory.
  ///
  /// In ru, this message translates to:
  /// **'История нормы'**
  String get budgetNormHistory;

  /// No description provided for @budgetChangeNorm.
  ///
  /// In ru, this message translates to:
  /// **'Изменить норму'**
  String get budgetChangeNorm;

  /// No description provided for @budgetThreshold.
  ///
  /// In ru, this message translates to:
  /// **'Допустимый минус'**
  String get budgetThreshold;

  /// No description provided for @budgetNoMinusAllowed.
  ///
  /// In ru, this message translates to:
  /// **'Минус недопустим'**
  String get budgetNoMinusAllowed;

  /// No description provided for @budgetRemaining.
  ///
  /// In ru, this message translates to:
  /// **'Остаток до порога'**
  String get budgetRemaining;

  /// No description provided for @budgetBelowThreshold.
  ///
  /// In ru, this message translates to:
  /// **'Вы ниже допустимого минуса!'**
  String get budgetBelowThreshold;

  /// No description provided for @budgetBalanceChart.
  ///
  /// In ru, this message translates to:
  /// **'Баланс за 30 дней'**
  String get budgetBalanceChart;

  /// No description provided for @analyticsPeriodCurrentMonth.
  ///
  /// In ru, this message translates to:
  /// **'Текущий месяц'**
  String get analyticsPeriodCurrentMonth;

  /// No description provided for @analyticsPeriodCustom.
  ///
  /// In ru, this message translates to:
  /// **'Свой период'**
  String get analyticsPeriodCustom;

  /// No description provided for @analyticsTotalExpense.
  ///
  /// In ru, this message translates to:
  /// **'Расходы за период'**
  String get analyticsTotalExpense;

  /// No description provided for @analyticsByCategory.
  ///
  /// In ru, this message translates to:
  /// **'По категориям'**
  String get analyticsByCategory;

  /// No description provided for @analyticsMonthly.
  ///
  /// In ru, this message translates to:
  /// **'Динамика по месяцам'**
  String get analyticsMonthly;

  /// No description provided for @analyticsComparison.
  ///
  /// In ru, this message translates to:
  /// **'Сравнение периодов'**
  String get analyticsComparison;

  /// No description provided for @analyticsThisMonth.
  ///
  /// In ru, this message translates to:
  /// **'Этот месяц'**
  String get analyticsThisMonth;

  /// No description provided for @analyticsPrevMonth.
  ///
  /// In ru, this message translates to:
  /// **'Прошлый месяц'**
  String get analyticsPrevMonth;

  /// No description provided for @analyticsTopOperations.
  ///
  /// In ru, this message translates to:
  /// **'Топ операций'**
  String get analyticsTopOperations;

  /// No description provided for @analyticsNoData.
  ///
  /// In ru, this message translates to:
  /// **'Нет расходов за период'**
  String get analyticsNoData;

  /// No description provided for @analyticsNoComparison.
  ///
  /// In ru, this message translates to:
  /// **'В прошлом месяце нет данных'**
  String get analyticsNoComparison;

  /// No description provided for @analyticsGrowth.
  ///
  /// In ru, this message translates to:
  /// **'больше, чем в прошлом месяце'**
  String get analyticsGrowth;

  /// No description provided for @analyticsDecline.
  ///
  /// In ru, this message translates to:
  /// **'меньше, чем в прошлом месяце'**
  String get analyticsDecline;

  /// No description provided for @settingsNormSection.
  ///
  /// In ru, this message translates to:
  /// **'Норма и порог'**
  String get settingsNormSection;

  /// No description provided for @settingsAppSection.
  ///
  /// In ru, this message translates to:
  /// **'Настройки приложения'**
  String get settingsAppSection;

  /// No description provided for @settingsAccrualStart.
  ///
  /// In ru, this message translates to:
  /// **'Дата начала начислений'**
  String get settingsAccrualStart;

  /// No description provided for @settingsTheme.
  ///
  /// In ru, this message translates to:
  /// **'Тема'**
  String get settingsTheme;

  /// No description provided for @themeDark.
  ///
  /// In ru, this message translates to:
  /// **'Тёмная'**
  String get themeDark;

  /// No description provided for @themeLight.
  ///
  /// In ru, this message translates to:
  /// **'Светлая'**
  String get themeLight;

  /// No description provided for @exportBackupSection.
  ///
  /// In ru, this message translates to:
  /// **'Экспорт и бэкап'**
  String get exportBackupSection;

  /// No description provided for @exportHint.
  ///
  /// In ru, this message translates to:
  /// **'Файлы сохраняются в папку приложения (exports).'**
  String get exportHint;

  /// No description provided for @exportCsvTile.
  ///
  /// In ru, this message translates to:
  /// **'Экспорт CSV (таблица)'**
  String get exportCsvTile;

  /// No description provided for @createBackupTile.
  ///
  /// In ru, this message translates to:
  /// **'Создать бэкап (JSON)'**
  String get createBackupTile;

  /// No description provided for @restoreBackupTile.
  ///
  /// In ru, this message translates to:
  /// **'Восстановить из бэкапа'**
  String get restoreBackupTile;

  /// No description provided for @restoreConfirmTitle.
  ///
  /// In ru, this message translates to:
  /// **'Восстановить из бэкапа?'**
  String get restoreConfirmTitle;

  /// No description provided for @restoreConfirmInfo.
  ///
  /// In ru, this message translates to:
  /// **'Все текущие данные будут заменены данными из файла. Продолжить?'**
  String get restoreConfirmInfo;

  /// No description provided for @exportReadyTitle.
  ///
  /// In ru, this message translates to:
  /// **'Экспорт готов'**
  String get exportReadyTitle;

  /// No description provided for @backupReadyTitle.
  ///
  /// In ru, this message translates to:
  /// **'Бэкап создан'**
  String get backupReadyTitle;

  /// No description provided for @copyPath.
  ///
  /// In ru, this message translates to:
  /// **'Скопировать путь'**
  String get copyPath;

  /// No description provided for @shareFile.
  ///
  /// In ru, this message translates to:
  /// **'Поделиться'**
  String get shareFile;

  /// No description provided for @pathCopied.
  ///
  /// In ru, this message translates to:
  /// **'Путь скопирован'**
  String get pathCopied;

  /// No description provided for @restoreDone.
  ///
  /// In ru, this message translates to:
  /// **'Данные восстановлены'**
  String get restoreDone;

  /// No description provided for @settingsFullReset.
  ///
  /// In ru, this message translates to:
  /// **'Полный сброс'**
  String get settingsFullReset;

  /// No description provided for @settingsFullResetHint.
  ///
  /// In ru, this message translates to:
  /// **'Удалить все операции, добавленные счета и категории, сбросить норму, порог и дату начала'**
  String get settingsFullResetHint;

  /// No description provided for @resetConfirmTitle.
  ///
  /// In ru, this message translates to:
  /// **'Полный сброс данных?'**
  String get resetConfirmTitle;

  /// No description provided for @resetConfirmInfo.
  ///
  /// In ru, this message translates to:
  /// **'Будут удалены: все операции, добавленные счета и категории, история дневной нормы. Допустимый минус и дата начала начислений сбросятся к значениям по умолчанию. Действие необратимо.'**
  String get resetConfirmInfo;

  /// No description provided for @resetConfirmButton.
  ///
  /// In ru, this message translates to:
  /// **'Сбросить'**
  String get resetConfirmButton;

  /// No description provided for @resetDone.
  ///
  /// In ru, this message translates to:
  /// **'Данные сброшены'**
  String get resetDone;

  /// No description provided for @restoreError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось восстановить: файл повреждён'**
  String get restoreError;

  /// No description provided for @done.
  ///
  /// In ru, this message translates to:
  /// **'Готово'**
  String get done;

  /// No description provided for @settingsDailyNorm.
  ///
  /// In ru, this message translates to:
  /// **'Дневная норма'**
  String get settingsDailyNorm;

  /// No description provided for @settingsThreshold.
  ///
  /// In ru, this message translates to:
  /// **'Допустимый минус'**
  String get settingsThreshold;

  /// No description provided for @settingsNotifications.
  ///
  /// In ru, this message translates to:
  /// **'Уведомления'**
  String get settingsNotifications;

  /// No description provided for @settingsAccountsSection.
  ///
  /// In ru, this message translates to:
  /// **'Счета'**
  String get settingsAccountsSection;

  /// No description provided for @settingsCategoriesSection.
  ///
  /// In ru, this message translates to:
  /// **'Категории'**
  String get settingsCategoriesSection;

  /// No description provided for @settingsAddAccount.
  ///
  /// In ru, this message translates to:
  /// **'Добавить счёт'**
  String get settingsAddAccount;

  /// No description provided for @settingsAddExpenseCategory.
  ///
  /// In ru, this message translates to:
  /// **'Добавить расходную категорию'**
  String get settingsAddExpenseCategory;

  /// No description provided for @settingsAddIncomeCategory.
  ///
  /// In ru, this message translates to:
  /// **'Добавить доходную категорию'**
  String get settingsAddIncomeCategory;

  /// No description provided for @accountKindMain.
  ///
  /// In ru, this message translates to:
  /// **'Основной'**
  String get accountKindMain;

  /// No description provided for @accountKindBuffer.
  ///
  /// In ru, this message translates to:
  /// **'Буфер'**
  String get accountKindBuffer;

  /// No description provided for @accountKindRegular.
  ///
  /// In ru, this message translates to:
  /// **'Обычный'**
  String get accountKindRegular;

  /// No description provided for @archivedMark.
  ///
  /// In ru, this message translates to:
  /// **'в архиве'**
  String get archivedMark;

  /// No description provided for @categoryHiddenMark.
  ///
  /// In ru, this message translates to:
  /// **'скрыта'**
  String get categoryHiddenMark;

  /// No description provided for @accountNameLabel.
  ///
  /// In ru, this message translates to:
  /// **'Название счёта'**
  String get accountNameLabel;

  /// No description provided for @categoryNameLabel.
  ///
  /// In ru, this message translates to:
  /// **'Название категории'**
  String get categoryNameLabel;

  /// No description provided for @categoryColorLabel.
  ///
  /// In ru, this message translates to:
  /// **'Цвет'**
  String get categoryColorLabel;

  /// No description provided for @accountsDeleteHint.
  ///
  /// In ru, this message translates to:
  /// **'Нажмите на счёт, чтобы изменить его или удалить. Удалить можно только счёт, по которому нет операций; основной и буферный счёт удалить нельзя.'**
  String get accountsDeleteHint;

  /// No description provided for @categoriesDeleteHint.
  ///
  /// In ru, this message translates to:
  /// **'Нажмите на категорию, чтобы изменить её или удалить. Удалённая категория продолжит отображаться в старых операциях.'**
  String get categoriesDeleteHint;

  /// No description provided for @categoryKindExpense.
  ///
  /// In ru, this message translates to:
  /// **'Расходная'**
  String get categoryKindExpense;

  /// No description provided for @categoryKindIncome.
  ///
  /// In ru, this message translates to:
  /// **'Доходная'**
  String get categoryKindIncome;

  /// No description provided for @accountTitle.
  ///
  /// In ru, this message translates to:
  /// **'Счёт'**
  String get accountTitle;

  /// No description provided for @categoryTitle.
  ///
  /// In ru, this message translates to:
  /// **'Категория'**
  String get categoryTitle;

  /// No description provided for @save.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить'**
  String get save;

  /// No description provided for @errorNameEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Введите название'**
  String get errorNameEmpty;

  /// No description provided for @errorAccountHasOperations.
  ///
  /// In ru, this message translates to:
  /// **'Нельзя удалить: по этому счёту есть операции'**
  String get errorAccountHasOperations;

  /// No description provided for @errorAccountNameExists.
  ///
  /// In ru, this message translates to:
  /// **'Счёт с таким названием уже есть'**
  String get errorAccountNameExists;

  /// No description provided for @thresholdDialogTitle.
  ///
  /// In ru, this message translates to:
  /// **'Допустимый минус'**
  String get thresholdDialogTitle;

  /// No description provided for @thresholdDialogHint.
  ///
  /// In ru, this message translates to:
  /// **'Сколько можно уйти в минус (0 — нельзя)'**
  String get thresholdDialogHint;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ru'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ru':
      return AppLocalizationsRu();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
