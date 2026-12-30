# SPEC — Treasurer (техническая спецификация)

> Реализует требования из `PRD.md` v1.0.
> Для агента: сверяться с этим файлом перед каждой задачей; не добавлять фичи,
> которых нет в PRD/SPEC. После каждого изменения кода — `flutter analyze` и
> `flutter test`, все предупреждения и ошибки исправляются до завершения задачи.

---

## 1. Технологический стек

| Компонент | Выбор | Обоснование |
|---|---|---|
| Фреймворк | Flutter (последняя стабильная), Dart 3, sound null safety | задано в AGENTS.md |
| БД | `drift` (+ `drift_flutter`, `sqlite3_flutter_libs`) | типобезопасные запросы, миграции, потокобезопасность |
| Состояние | `flutter_riverpod` | выбран единый вариант; без альтернативных стейт-менеджеров |
| Графики | `fl_chart` | лёгкая, де-факто стандарт; внешний вид решим позже |
| Дата/числа | `intl` + `flutter_localizations` (sdk) | формат ru-локали, строки в ARB |
| UUID | `uuid` | генерация ключей записей |
| Уведомления | `flutter_local_notifications`, `timezone`, `flutter_timezone` | локальные уведомления |
| Файлы/пути | `path_provider`, `file_picker` | каталоги экспорта; выбор файла бэкапа при восстановлении |
| UI-обёртки | `material_ui`, `cupertino_ui` | пере-экспорт Flutter material/cupertino без deprecated-типов локализаций (`GlobalMaterialLocalizations` и пр.); весь presentation импортирует material через `material_ui` |
| Codegen (dev) | `drift_dev`, `build_runner`, `flutter_lints` | генерация кода drift, линты |

Запрещено: тяжёлые библиотеки (BLoC, GetX,/firebase, dio и пр.), если задача решается
стандартными средствами Flutter или уже выбранным стеком.

## 2. Архитектура

Clean Architecture, три слоя; зависимости направлены строго внутрь
(presentation → domain ← data).

```
lib/
├── main.dart                  # точка входа, инициализация БД, ProviderScope
├── core/
│   ├── constants/             # имена настроек, лимиты
│   ├── errors/                # типы ошибок домена
│   └── utils/                 # money.dart (копейки ↔ строки), dates.dart (границы суток)
├── domain/                    # ЧИСТЫЙ Dart, без Flutter и drift
│   ├── entities/              # Account, Category, TxOperation, DailyRate, BalanceSnapshot
│   ├── repositories/          # абстрактные интерфейсы (AccountsRepository, ...)
│   └── usecases/              # RunDailyAccruals, SaveExpense, GetDashboardData, ...
├── data/
│   ├── database/              # app_database.dart, tables.dart, DAO-классы
│   ├── repositories/          # реализации domain-интерфейсов поверх drift
│   ├── export/                # csv_export.dart, json_backup.dart
│   └── notifications/         # обёртка над flutter_local_notifications
└── presentation/
    ├── providers/             # Riverpod-провайдеры (репозитории, usecases, состояние экранов)
    ├── screens/               # dashboard/, history/, quick_add/, budget/, analytics/, settings/
    ├── widgets/               # переиспользуемые виджеты
    └── app.dart               # MaterialApp, тема, роутинг, l10n
```

**Правила слоёв**
- `domain` не импортирует `package:flutter` и `package:drift` — только чистый Dart.
- Сущности домена — иммутабельные классы; мапперы между строками БД и сущностями
  живут в `data/repositories`.
- Экраны не обращаются к БД напрямую — только через Riverpod-провайдеры и usecases.
- Интерфейсы репозиториев абстрактны, чтобы в v2 добавить облачные реализации
  (`data/remote/`) без изменения домена и UI.

**Локализация**: `flutter gen-l10n`, файлы `lib/l10n/app_ru.arb` (базовый) — все строки
экранов только из сгенерированных классов. Сгенерированные файлы в
`lib/l10n/generated/` коммитятся; `flutter gen-l10n` воспроизводит их
детерминированно (включая импорт `material_ui` для
`GlobalMaterialLocalizations`) — ручных правок там нет. После изменения
ARB — перегенерация и коммит.

**Навигация**: `Navigator` 2.0 не нужен; `NavigationBar` + именованные роуты через
`go_router` НЕ подключаем — используем штатный `Navigator.push` (минимум зависимостей).

## 3. Схема БД (drift)

### 3.1 Общие принципы
- Все PK — **TEXT UUID v4** (без автоинкремента): требование будущей синхронизации.
- Каждая таблица несёт `createdAt`, `updatedAt` (epoch ms, UTC) и `deletedAt`
  (NULL = живая запись; мягкое удаление).
- **Деньги — INTEGER в копейках** (minor units). Никаких double для сумм.
- Времена — epoch ms; границы суток считаются в **локальной** таймзоне устройства
  (см. 4.2), для синхронизации в v2 это будет зафиксировано отдельно.
- `schemaVersion` = 2; все изменения схемы — только через миграции
  (v2 от 30.12: удалена неиспользуемая колонка `accounts.isArchived`).

### 3.2 Таблицы

**accounts**
| Поле | Тип | Примечание |
|---|---|---|
| id | TEXT PK | UUID |
| name | TEXT NOT NULL | |
| kind | TEXT NOT NULL | `main` \| `buffer` \| `regular`; ровно один main и один buffer |
| icon | TEXT NOT NULL | имя иконки Material |
| color | INT NOT NULL | ARGB |
| initialBalance | INT NOT NULL DEFAULT 0 | только для `regular`; в локальный баланс не входит |
| currencyCode | TEXT NOT NULL DEFAULT 'BYN' | базовая валюта — белорусский рубль; в UI скрыт (задел v2) |
| sortOrder | INT NOT NULL DEFAULT 0 | |
| createdAt / updatedAt / deletedAt | INT NULL | epoch ms |

**categories**
| Поле | Тип | Примечание |
|---|---|---|
| id | TEXT PK | UUID |
| name | TEXT NOT NULL | |
| kind | TEXT NOT NULL | `expense` \| `income` |
| icon | TEXT NOT NULL | |
| color | INT NOT NULL | |
| isBuiltIn | INT (bool) NOT NULL | встроенные нельзя удалять физически |
| sortOrder | INT NOT NULL DEFAULT 0 | |
| isHidden | INT (bool) NOT NULL DEFAULT 0 | «скрыть» вместо удаления |
| createdAt / updatedAt / deletedAt | INT NULL | |

**transactions** — единый журнал операций (ledger)
| Поле | Тип | Примечание |
|---|---|---|
| id | TEXT PK | UUID |
| type | TEXT NOT NULL | `expense` \| `income` \| `transfer` \| `accrual` |
| amount | INT NOT NULL | копейки, > 0 |
| accountId | TEXT NOT NULL FK→accounts | expense: счёт оплаты; income/accrual: счёт зачисления; transfer: счёт-источник |
| accountToId | TEXT NULL FK→accounts | только transfer |
| amountTo | INT NULL | transfer: сумма на счёте назначения |
| categoryId | TEXT NULL FK→categories | обязателен для expense/income, NULL для transfer/accrual |
| date | INT NOT NULL | epoch ms, дата операции |
| accrualDate | INT NULL | только accrual: локальная полночь начисленного дня |
| note | TEXT NULL | комментарий |
| createdAt / updatedAt / deletedAt | INT NULL | |

**daily_rate_history**
| Поле | Тип | Примечание |
|---|---|---|
| id | TEXT PK | UUID |
| rate | INT NOT NULL | норма в копейках |
| effectiveFrom | INT NOT NULL | epoch ms, локальная полночь дня начала действия |
| createdAt / updatedAt | INT NOT NULL | deletedAt не используется (история не удаляется) |

**app_settings** (key-value)
| Поле | Тип |
|---|---|
| key | TEXT PK (`negativeThreshold`, `notificationsEnabled`, …) |
| value | TEXT NOT NULL (значения сериализуются в строку) |

Дневная норма хранится НЕ здесь, а в `daily_rate_history` (текущая норма = запись с
максимальным `effectiveFrom` ≤ сегодня).

### 3.3 Индексы
```
transactions: (date), (type), (accountId), (categoryId), (accrualDate)
categories:   (kind, isHidden)
accounts:     (kind)
```

### 3.4 Первичные ограничения (проверяются доменом, не только UI)
- expense: `categoryId` обязателен; `amount > 0`; `accountId` — любой живой счёт.
- income: `categoryId` (категория `income`) обязателен.
- transfer: `accountId != accountToId`; **переводы из основного запрещены
  полностью** (решение владельца от 28.12, PRD 5.4): разрешены пары
  `buffer→main`, `buffer↔regular`, `regular↔regular`. Дата операции —
  не в будущем (все типы, проверяется в usecases).
- accrual: создаётся только системой; `accountId` = main; `accrualDate` уникален
  в рамках живых записей (индекс/проверка при генерации).
- удаление/правка операции блокируются, если итоговое сальдо любого не-основного
  счёта уходит в минус (`rules/ledger_integrity.dart`, решение владельца от 29.12:
  «нельзя удалять операции, от которых зависят последующие» — например, доход,
  на котором держится последующий перевод; сначала удаляются зависимые операции).
  Инвариант тот же, что при создании (итоговое сальдо, не поминутное); основной
  счёт — исключение (модель дневной нормы).

## 4. Ключевые алгоритмы домена

### 4.1 Балансы
- Баланс обычного счёта = `initialBalance` + Σ(поступления на счёт) − Σ(списания со счёта)
  по живым записям журнала.
- **Локальный баланс** (по PRD 5.6; переводы из основного запрещены — 28.12):
  ```
  + Σ accrual (все)
  + Σ income (accountId = main)
  + Σ transfer (buffer → main)
  − Σ expense (любой счёт)
  ```
  Начальные балансы обычных счетов и поступления income на них локальный баланс не меняют.
- Баланс буфера = Σ(поступления: income на buffer, transfer …→buffer)
  − Σ(transfer buffer→…).

### 4.2 Начисление дневной нормы (`RunDailyAccruals`)
1. Точка вызова: при запуске приложения (до расчёта дашборда), перед каждой операцией
   записи в журнал и **сразу после смены даты начала начислений или дневной нормы**
   (решение владельца от 29.12 — история и дашборд обновляются без ожидания).
   Фонового планировщика нет — «догоняем» при открытии.
2. Окно начислений — от **даты начала начислений** (настройка; по умолчанию — день
   первого запуска = дата создания main-счёта) до **сегодня (локальная полночь)**.
3. Норма каждого дня = запись `daily_rate_history` с максимальным `effectiveFrom` ≤ этот
   день; дни от даты начала до появления первой нормы начисляются по первой известной
   норме (ретроактивно, решение владельца от 28.12); день без нормы (≤ 0) не получает
   начисления.
4. **Дни группируются по календарным месяцам** (решение владельца от 29.12): одна запись
   `transactions(type: accrual)` = один месяц или его часть (обрезка по дате начала и по
   сегодня). Сумма = нормы всех дней периода; `accrualDate` — первый день периода,
   `date` — последний; note — «Норма за N дн.». UI показывает явный диапазон периода
   («28.12 – 03.01 · 300/день») — в истории и на дашборде. На графике баланса
   (`BalanceCalculator.localBalanceByDay`) многодневная запись разворачивается в
   дневные приращения — рост линейный по всем дням периода (решение владельца
   от 29.12).
5. Границы суток — строго в локальной таймзоне устройства; храним epoch ms локальной
   полуночи. В v2 при синхронизации таймзона устройства будет частью контекста.
6. Генерация — **полная регенерация**: все живые начисления физически удаляются и
   создаются заново; алгоритм детерминированный, повторный вызов идемпотентен
   (уникальность `accrualDate` = первый день периода).

### 4.3 Уведомление о пороге
- Проверка после: генерации начислений, сохранения/удаления/правки операции.
- Если локальный баланс < порога и уведомление за сегодня ещё не показано
  (факт хранится в `app_settings`, ключ `lastNegativeAlertDay`) — показать
  локальное уведомление и запомнить дату.

## 5. Domain: репозитории и usecases

**Интерфейсы репозиториев** (абстрактные классы в `domain/repositories`):
- `AccountsRepository` — CRUD, гарантия ровно одного main/buffer;
- `CategoriesRepository` — CRUD, скрытие;
- `TransactionsRepository` — создание/правка/мягкое удаление, запросы по фильтрам,
  агрегаты для аналитики (возвращают доменные модели, не drift-строки);
- `DailyRateRepository` — текущая норма, история, добавление новой нормы;
- `SettingsRepository` — типизированный доступ к `app_settings`;
- `BalanceRepository` — локальный баланс, балансы счетов, `BalanceSnapshot`.

**UseCases** (по одному классу на действие, один публичный метод `call`,
один файл на класс; файл = `lib/domain/usecases/<имя_класса>.dart`):
`RunDailyAccruals`, `SaveExpense`, `SaveIncome`, `SaveTransfer`,
`UpdateOperation`, `DeleteOperation`, `CloseMinusFromBuffer`,
`GetDashboardData`, `GetHistoryPage`, `GetAnalytics`, `ExportCsv`,
`BackupJson`, `RestoreJson`, `SetDailyRate`, `SetNegativeThreshold`,
а также добавленные по ходу разработки: `SaveCategory`, `DeleteCategory`,
`CheckThresholdAlert` (порог уведомлений, SPEC 4.3), `ResetAllData`
(полный сброс, SPEC 8.3). Чистые расчёты (GetHistoryPage, GetAnalytics)
не обращаются к репозиториям и принимают данные параметрами.

## 6. Presentation (Riverpod)

- Репозитории и usecases — обычные провайдеры; БД — `Provider<AppDatabase>` с
  `overrideFor`-подменой в тестах.
- Состояние экранов — `Notifier`/`AsyncNotifier`; мутирующие действия через ref в
  usecases.
- После каждой мутации журналa инвалидировать провайдеры дашборда/истории/аналитики
  (`ref.invalidate`).
- Формат денег на экранах — только через `core/utils/money.dart` (формат «1 234,56»).

## 7. Сид-данные (первый запуск)

**Счета**: `Основной` (main), `Буфер` (buffer), `Наличные` (regular).
Даты создания = момент первого запуска (точка старта начислений).

**Категории расходов** (иконка/цвет — ориентировочные, Material Icons):
Продукты (shopping_cart), Кафе и рестораны (restaurant), Транспорт (directions_bus),
Жильё и коммуналка (home), Здоровье (medical_services), Одежда (checkroom),
Развлечения (sports_esports), Связь и интернет (wifi), Подписки (subscriptions),
Подарки (card_giftcard), Образование (school), Спорт (fitness_center),
Путешествия (flight), Хозтовары (cleaning_services), Прочее (category).

**Категории доходов**: Зарплата (payments), Подработка (work), Подарки (redeem),
Прочее (savings).

**Настройки по умолчанию**: `negativeThreshold = 0`, `notificationsEnabled = true`,
нормы по умолчанию нет (0) — на дашборде подсказка «Установите дневную норму» со
ссылкой в настройки.

## 8. Экспорт и бэкап

### 8.1 CSV
- Каталог: внешнее хранилище приложения (`getExternalStorageDirectories()`;
  на Android — `Android/data/<applicationId>/files/exports`, видно в файловом
  менеджере), на других платформах — documents; имя
  `treasurer_YYYY-MM-DD_HHmm.csv`; путь показывается на экране настроек
  (диалог с копированием пути).
- Разделитель `;`, десятичная запятая, UTF-8 **с BOM** (совместимость с Excel).
- Только живые операции. Столбцы:
  `Дата;Тип;Сумма;Счёт;Категория;Комментарий`.
- Типы словами: расход / доход / перевод / начисление; для перевода счёт = `из → в`.

### 8.2 JSON-бэкап и восстановление
```json
{
  "app": "treasurer",
  "schemaVersion": 1,
  "exportedAt": "2026-12-27T12:00:00",
  "accounts": [],
  "categories": [],
  "transactions": [],
  "dailyRateHistory": [],
  "settings": {}
}
```
- Имя: `treasurer_backup_YYYY-MM-DD_HHmm.json`, тот же каталог.
- Восстановление: диалог подтверждения («все текущие данные будут заменены»),
  полная замена таблиц в одной транзакции, затем повторный `RunDailyAccruals`.
- Восстановление более новой `schemaVersion` запрещено.

### 8.3 Полный сброс (`BackupRepository.resetToSeed`, usecase `ResetAllData`)
Решение владельца от 29.12. Кнопка в «Настройках приложения» с диалогом
подтверждения («Действие необратимо»). Одной транзакцией в data-слое:
- удаляются ВСЕ операции (включая мягко удалённые), все счета, все категории,
  вся история дневной нормы, все ключи `app_settings`;
- засеваются стартовые счета («Основной», «Буфер», «Наличные») и встроенные
  категории (SPEC 7) — те же конструкторы, что и при первом запуске
  (`seed.dart: seedAccountRows/seedCategoryRows`), с новыми UUID и `createdAt = now`
  (новая точка старта начислений);
- настройки: `negativeThreshold = 0`, дата начала начислений не задана
  (окно начнётся от нового дня создания счетов), `lastNegativeAlertDay` сброшен;
  `notificationsEnabled` сохраняется — предпочтение пользователя, а не данные учёта.
После сброса инвалидируются провайдеры настроек, дашборда и журнала.

## 9. Локальные уведомления

- Инициализация: `flutter_local_notifications` + `timezone` (локальное время через
  `flutter_timezone`).
- При первом запуске — запрос разрешения `POST_NOTIFICATIONS` (Android 13+); отказ не
  блокирует работу приложения.
- Канал `threshold_alerts` (важность по умолчанию).
- Показ: только сценарий 4.3 (пересечение порога, не чаще раза в сутки).

## 10. Задел под облачную синхронизацию (v2)

Уже обеспечено схемой: UUID-ключи, `updatedAt`/`deletedAt` на всех сущностях,
отсутствие автоприращений, идемпотентные начисления (уникальный `accrualDate`).
В v2 добавляется:
- `domain/repositories/sync_repository.dart` — абстрактный интерфейс синхронизации
  (push/pull по `updatedAt`, разрешение конфликтов last-writer-wins);
- заглушка `NoopSyncRepository` в `data/` — приложение зависит только от интерфейса;
- обработка очередей изменений при появлении backend (REST API за пределами MVP).

## 11. Конвертер валют и курсы — фундамент (v2)

Сценарий владельца: оплата в одной валюте (например USD на сайте) автоматически
списывается с карты в BYN. В MVP пользователь вводит сумму в BYN — сколько
реально списалось. Фундамент под честный учёт конвертации:

- **Основной источник курсов — НБРБ**: публичный API `api.nbrb.by/exrates/rates`
  (без регистрации). «Популярные курсы» — виджет на дашборде или отдельный
  экран (решение при проектировании v2); обновление — по действию пользователя.
- Банковские курсы — позже, как дополнительные реализации (список банков
  определит владелец проекта).
- Абстрактный интерфейс `ExchangeRatesSource` (domain) + реализация
  `NbrbRatesSource` (data/remote); приложение зависит только от интерфейса.
- Таблица `exchange_rates` (v2): `id` UUID, `baseCurrency` TEXT, `quoteCurrency`
  TEXT, `rate` INTEGER (курс с масштабом 10⁻⁶ — без дробей), `source` TEXT
  (`'nbrb'` | `'bank:<имя>'`), `fetchedAt` INT (epoch ms).
- Резервные поля в `transactions` (v2): `originalCurrency` TEXT NULL,
  `originalAmount` INT NULL — исходная валюта и сумма оплаты до конвертации.
- Символ валюты в UI не используется: белорусский рубль не назначен в Unicode
  (U+20C5 не существует); при необходимости — текст «BYN».

## 12. Тестирование

- **Unit (domain)**: `RunDailyAccruals` (догоняние дней, смена нормы на границе,
  идемпотентность), формулы балансов и локального баланса, ограничения переводов.
- **Repository (data)**: на `NativeDatabase.memory()` — CRUD, мягкое удаление,
  агрегаты аналитики.
- **Экспорт**: round-trip CSV/JSON (экспорт → восстановление → сравнение данных).
- **Widget (presentation)**: smoke-тесты пяти экранов и быстрого ввода.
- Каждая задача завершается зелёными `flutter analyze` и `flutter test`.

## 13. Производительность (этап 9)

Замечания владельца от 28.12 (после первого запуска на телефоне):
подтормаживания в debug-режиме и 108 МБ «данных приложения» при пустой
истории. Статус работ (решения от 30.12):

**Выполнено**
1. `VACUUM` после массовых замен данных: восстановление из бэкапа и
   полный сброс сжимают файл БД (`AppDatabase.vacuum()`). Точка высокой
   частоты — регенерация начислений при каждом запуске — сознательно
   НЕ вызывает VACUUM: объём удаляемого мал, операция тяжёлая.
2. Дашборд без полной выгрузки журнала (было: два полных скана таблицы
   на каждую загрузку дашборда): последние 5 операций — SQL LIMIT
   (`getRecentLive`), расходы за сегодня/месяц — SQL SUM
   (`sumExpenses`).

**Перенесено (решение владельца не требуется, но отмечено)**
3. Ленивое построение вкладок IndexedStack: правка смещает «тихий
   перескок» цикличной карусели дашборда (зависимость от таймингов
   первой сборки). Вернуться к ней после упрощения карусели или
   проверки на устройстве.

**Отложено до профилирования на устройстве**
4. История постранично и SQL-агрегаты аналитики (GROUP BY): журнал
   читается одним кэшированным запросом (`operationsProvider`),
   in-memory фильтрация при MVP-объёмах (тысячи записей) дёшева;
   SQL-версии имеют смысл от ~10⁴ записей.
5. Профильный прогон: `flutter run --profile` + DevTools (нужен
   подключённый телефон).
6. Замер места (БД vs кэш vs APK) — по запросу владельца. Размер файлов
   БД на DEBUG-сборке: `adb shell run-as io.github.h1dd3nw0wl.treasurer
   ls -lh databases/`.

## 14. Этапы разработки

| # | Этап | Результат |
|---|---|---|
| 1 | Каркас | зависимости pubspec, структура каталогов, тёмная тема, l10n, нижняя навигация с 5 пустыми экранами + FAB |
| 2 | БД | таблицы drift, миграции v1, сид-данные, DAO |
| 3 | Domain | сущности, интерфейсы репозиториев, `RunDailyAccruals`, формулы балансов |
| 4 | Data | реализации репозиториев, настройки, DI-провайдеры |
| 5 | Экраны | дашборд → быстрый ввод → история → аналитика → настройки (экран «Бюджет» удалён 28.12: порог — на дашборде, график — в аналитике) |
| 6 | Экспорт | CSV, JSON-бэкап/восстановление |
| 7 | Уведомления | разрешение, канал, проверка порога |
| 8 | Полировка | тесты на все usecases, чистые analyze/test, README |

Каждый этап — отдельная задача с проверкой `flutter analyze` + `flutter test`.
