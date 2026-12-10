# MyKPEFK — Mobile

> Мобільний застосунок інформаційної системи **КПЕФК ЛНТУ** для студентів, викладачів і адміністрації

[![Flutter](https://img.shields.io/badge/Flutter-3-02569B?logo=flutter&logoColor=white)](https://flutter.dev/)
[![Dart](https://img.shields.io/badge/Dart-3-0175C2?logo=dart&logoColor=white)](https://dart.dev/)
[![Android](https://img.shields.io/badge/Android-✓-3DDC84?logo=android&logoColor=white)](#)
[![iOS](https://img.shields.io/badge/iOS-✓-000000?logo=apple&logoColor=white)](#)

---

## Огляд

**MyKPEFK Mobile** — кишенькова частина платформи MyKPEFK для ВСП «Ковельський промислово-економічний фаховий коледж Луцького НТУ». Застосунок не повторює весь вебкабінет: він закриває щоденні сценарії — подивитися розклад і зміни в ньому, оцінки й відвідуваність, відмітити присутність на занятті, пройти опитування — і доставляє push-сповіщення.

Планування, налаштування й документообіг (навчальні плани, навантаження, генерація розкладу, дипломи, вступна кампанія) лишаються у вебверсії.

| Частина системи | Репозиторій | Роль |
|---|---|---|
| Backend | `backend.kpefk.com.ua` | NestJS · Prisma · PostgreSQL · Redis, інтеграція з ЄДЕБО |
| Web | `my.kpefk.com.ua` | Next.js · повний кабінет і адміністрування |
| **Mobile** | `mobile_mykpefk` (цей) | Flutter · Android та iOS |

---

## Функціональність

### Що є в мобільному застосунку

| Роль | v1.0 (MVP) | v1.1 | v1.2 |
|---|---|---|---|
| **Студент** | Розклад із замінами, головна, успішність, відвідуваність, профіль і безпека | Опитування | Вибіркові дисципліни, завдання (Google Classroom) |
| **Викладач** | Власний розклад, головна | Журнал заняття (присутність і оцінка), кураторство, нагадування про журнал | Педагогічне навантаження (перегляд) |
| **Керівництво** (завідувач, заступник, директор) | Розклад, зведена відвідуваність | Рейтинг | — |
| **Диспетчер розкладу** | Перегляд розкладу | — | Оперативна заміна пари |
| **Адміністратор** | Дашборд, список користувачів, створення й редагування користувачів (email, роль, картка викладача) | Скинути пароль або 2FA, деактивувати акаунт | — |

Для всіх ролей: вхід (email + пароль, 2FA, Google), відновлення пароля, реєстрація студента, світла й темна тема, центр сповіщень.

### Що лишається лише у вебі

Навчальні й робочі плани, імпорт планів, генерація педагогічного навантаження, генератор і конструктор розкладу, публікація розкладу, дипломи, вступна кампанія, визнання кредитів, академічна мобільність, конструктор опитувань, адміністрування вибіркових дисциплін, сітка журналу та закриття відомостей, синхронізація з ЄДЕБО, експорти.

---

## Дизайн

Макети та дизайн-система — у Figma: [MyKPEFK Mobile — Style Guide](https://www.figma.com/design/41H4I9R2K7PZ4GJYXtkLmc/MyKPEFK-Mobile-%E2%80%94-Style-Guide).

| Сторінка Figma | Зміст |
|---|---|
| **Style Guide** | Кольорові токени (Light/Dark), примітиви, типографіка, відступи, радіуси, тіні, іконки |
| **Components** | Кнопки, поля, TabBar для ролей, картки пар (`LessonCard` зі станами `Now`, `Changed`, `Cancelled`), сповіщення, перемикачі тощо |
| **App Icon** | Іконка застосунку для iOS і адаптивна іконка Android, налаштування `flutter_launcher_icons` |
| **Screens** | Авторизація, splash, основні екрани студента, викладача й адміністратора, сповіщення |

Основні токени:

- **Шрифт інтерфейсу:** IBM Plex Sans (400 / 500 / 600 / 700). **Цифри та коди:** Fira Code (400 / 500 / 600). Вбудовані в застосунок як assets (`assets/fonts/`, ліцензія SIL OFL 1.1 реєструється в `LicenseRegistry`).
- **Основний колір:** `primary` = `#005EE3` у світлій темі та `#147FFF` у темній. Повний набір семантичних токенів — на сторінці Style Guide, колекція змінних `Color`.
- **Радіуси:** 6 / 8 / 10 / 14 / 18 px (чипи / бейджі / кнопки й поля / картки / шторки).
- **Сітка відступів:** база 4 px; поля екрана 16 px; між секціями 24 px; область натискання ≥ 44 px.
- **Іконки:** Lucide (як `lucide-react` у вебі), stroke 2, 24 px, у полях і кнопках — 20 px.

---

## Технології

Залежності додаються в `pubspec.yaml` разом із відповідною функціональністю.

| Задача | Пакет | Стан |
|---|---|---|
| Стан і DI | `flutter_riverpod` 3 (без кодогенерації: `Provider`, `Notifier`, `AsyncNotifier`) | ✅ |
| Навігація й deep links | `go_router` | ✅ |
| HTTP | `dio` + `cookie_jar` + `dio_cookie_manager` | ✅ |
| Захищене сховище (сесійна cookie) | `flutter_secure_storage` | ✅ |
| Вхід через Google | `google_sign_in` 7 | ✅ (потрібні client ID, див. «Запуск») |
| Іконки та графіка | `lucide_icons_flutter`, `flutter_svg` | ✅ |
| Відкриття посилань (паспорт кабінету PDF) | `url_launcher` | ✅ |
| Локалізація й дати | `flutter_localizations`, `intl` (`uk_UA`) | ✅ |
| Іконка | `flutter_launcher_icons` (splash — нативний, див. «Герб, іконка та splash») | ✅ |
| Кеш для роботи без інтернету (розклад) | `drift` або `hive` | план |
| Push і App Check | `firebase_core` + `firebase_app_check` + `firebase_messaging` 17 + `flutter_local_notifications` 23 | ✅ Android (iOS — див. «Сповіщення») |

### Структура `lib/`

Організація за фічами, як у вебі (`features/{feature}`):

```
lib/
├── main.dart                # перевірка --dart-define, ліцензії шрифтів, дати uk, ProviderScope
├── app/
│   ├── app.dart             # MaterialApp.router, світла/темна тема (themeModeProvider), uk_UA
│   ├── router.dart          # GoRouter + перенаправлення за станом сесії + вкладки (StatefulShellRoute)
│   ├── routes.dart          # шляхи маршрутів, Routes.allows (роль + особистий доступ), backOrHome()
│   ├── navigation.dart      # дзеркало sidebar.tsx вебу: набори ролей, NavItem, видимість, вкладки, меню «Ще»
│   ├── personal_access.dart # особистий доступ: картка викладача, «Моя група», «Мій кабінет»
│   ├── navigation_widgets.dart # openNavItem, швидкі переходи головних (NavQuickLinks)
│   ├── main_shell.dart      # нижня панель за роллю (≤ 5 вкладок, остання — «Ще»), див. «Ролі й маршрути»
│   ├── theme_mode.dart      # вибір теми (світла/темна/системна), зберігається в secure storage
│   └── splash_screen.dart   # перевірка збереженої сесії після нативного splash
├── core/
│   ├── api/                 # Dio, cookie у secure storage, ApiException (формат помилок Nest)
│   ├── config/env.dart      # API_URL, GOOGLE_*_CLIENT_ID
│   ├── theme/               # токени Figma: AppColors (Light/Dark), AppText, AppSpace, AppRadius, AppShadows
│   ├── push/                # PushMessaging (абстракція), FCM + локальні сповіщення, канали Android
│   ├── utils/               # навчальний календар (+ academicNowProvider), формати дат uk, множина, кличний відмінок, clockProvider
│   └── widgets/             # компоненти Figma, один на файл (див. нижче)
└── features/
    ├── auth/                # domain (AppUser) · data (AuthRepository, Google) · application (sessionProvider) · presentation (7 екранів ряду 01)
    ├── dashboard/           # головна студента (ряд 02) і викладача (ряд 04)
    ├── journal/             # журнал заняття викладача: /attendance/lessons, /attendance/sessions*, чернетка з відкатом
    ├── group/               # «Моя група» куратора: /group-leader/*
    ├── schedule/            # GET /schedule/me: модель, репозиторій (404 → зрозуміле повідомлення), екран розкладу
    ├── grades/              # GET /attendance/my-journal: модель, екран «Успішність»
    ├── attendance/          # зведена відвідуваність (з my-journal), екран /attendance
    ├── surveys/             # опитування студента: /surveys/my, POST /surveys/:id/submit
    ├── electives/           # вибіркові дисципліни: /electives/my-blocks, my-selections, selections
    ├── security/            # «Безпека»: 2FA (/auth/2fa/*), зміна пароля й email (/users/profile/*)
    ├── timetable/           # перегляд розкладу групи/викладача (адміністрація, диспетчер)
    ├── groups/              # групи й картка групи (/groups, відвідуваність /group-leader/:id/attendance)
    ├── students/            # довідник студентів (/students)
    ├── classrooms/          # кабінети (/classrooms, /classrooms/my)
    ├── disciplines/         # дисципліни з журналом і зведення (/attendance/grid/options, /attendance/summary)
    ├── teacher_load/        # педнавантаження викладача (/teacher-load/my)
    ├── profile/             # GET /auth/profile (StudentProfileEntity), екран профілю, тема, вихід
    ├── settings/            # повідомлення «доступно у вебі / недоступно» (showWebOnly, showUnavailable)
    ├── admin/               # адміністратор: /admin/dashboard-stats, /admin/users, створення/редагування, дії з акаунтом
    ├── more/                # вкладка «Ще»: розділи ролі, яких немає на панелі
    └── notifications/       # центр і налаштування сповіщень, routeForNotification, push (токен, переходи)
```

Компоненти `core/widgets` (назви — як у Figma): `AppButton`, `AppTextField`, `AppAlert`, `AppCheckbox`, `OtpInput`, `BrandLockup`, `TopBar`/`FormScreen` (AppBar з «назад»), `MainAppBar` (AppBar без «назад» + `AppBarAction`), `AppTabBar` (TabBar), `StatCard`, `QuickLink`, `LessonCard` (Default/Now/Changed/Cancelled), `LessonTypeBadge`, `ChangeBadge`, `DayChip`, `GradeListItem` (ListItem/Grade), `NavListItem` (ListItem/Nav), `SectionHeader`, `ProfileField`, `RoleBadge`, `AppAvatar`, `AppSegmentedControl` і `ThemeSegmentedControl` (SegmentedControl/Theme), `AppCard`, `ProgressRow` (AttendanceRow), `AttendanceMark`, `StudentJournalRow` (StudentRow/Journal), `AppFilterChip` (FilterChip), `UserRow`, `NotificationItem`, `ChangeBanner`, `AppSwitch` (Switch), `SettingRow`, `LoadingView`/`MessageView` (завантаження, порожньо, помилка з повтором). Без макета, зібрані з тих самих токенів: `EntityRow` (рядок довідника в стилі `UserRow`, `leading` — напр. мініатюра фото), `AppSelectField` (поле вибору в стилі `TextField`, відкриває шторку), `CardSliverList` (лінивий список у картці), `showSearchPicker` (шторка вибору з пошуком); `LessonCard.period` (періодичність у тижневому розкладі), `AppTextField.maxLines` (абзац).

### Головні екрани студента (Figma, ряд 02)

| Вкладка / маршрут | Що показує | Джерело даних |
|---|---|---|
| Головна `/home` | Привітання, група/курс/спеціальність, наступна пара, показники (середній бал, оцінені дисципліни, відвідуваність семестру, непройдені опитування), останні оцінки, відвідуваність (3 найнижчі), швидкі переходи | `/auth/profile`, `/schedule/me` (7 днів), `/attendance/my-journal`, `/surveys/my` |
| Розклад `/schedule` | Місяць, стрічка Пн–Сб (свайп — інший тиждень, календар — будь-яка дата), пари дня з картками змін | `/schedule/me` (тиждень) |
| Оцінки `/grades` | Перемикач «1 семестр / 2 семестр / Усі», середній бал, «Залікова книжка» | `/attendance/my-journal` |
| Профіль `/profile` | Шапка з роллю, навчальні дані, тема оформлення, акаунт, вихід | `/auth/profile` |
| `/attendance` | Відвідуваність семестру за дисциплінами (з «Детальніше» і push) | `/attendance/my-journal` |

Примітки:

- Оцінки студента бекенд віддає через `GET /attendance/my-journal?academicYear=YYYY-YYYY` (роль STUDENT); `GET /grades/my-disciplines` — маршрут **викладача**. Семестр у макетах — семестр навчального року (наскрізний непарний → 1, парний → 2). Середній бал рахується за підсумками однієї шкали (12-бальна, інакше 5-бальна), щоб не змішувати шкали.
- `GET /schedule/me` є лише на гілці бекенду `feat/mobile-api`. Поки сервер відповідає 404, розклад показує «Розклад у застосунку поки недоступний…», а решта головної працює.
- Кредитів ЄКТС і номера студентського квитка в API немає — на їхньому місці «Оцінено дисциплін» і «Освітній рівень».
- Вкладка «Завдання» з макета TabBar не показується, швидкий перехід «Завдання» пояснює, що їх видно в Google Classroom: маршрути `/google-classroom/*` бекенд відкриває лише ролям журналу (викладач, керівництво, адміністратор), студентського немає.
- «Опитування» (`/surveys`) і «Вибіркові дисципліни» (`/electives`) — див. розділ «Опитування й вибіркові дисципліни (v1.1–v1.2)».
- Пул-ту-рефреш на всіх екранах; помилки — з кнопкою «Спробувати ще раз».

### Екрани викладача (Figma, ряд 04)

| Вкладка / маршрут | Що показує | Джерело даних |
|---|---|---|
| Головна `/home` | Привітання, посада й кураторство, наступна пара (натискання — журнал), пари сьогодні, незаповнені журнали, студенти групи, заміни, швидкі переходи | `/auth/profile`, `/schedule/me`, `/attendance/lessons?date`, `/group-leader/my-groups` |
| Розклад `/schedule` | «Мій розклад», у картках — група; натискання на пару (сьогодні й раніше) — журнал | `/schedule/me` |
| Журнал `/journal[?date=YYYY-MM-DD]` | Заняття за день (майбутні дні недоступні) | `GET /attendance/lessons?date` |
| `/journal/lesson?entry=<scheduleEntryId>&date=` | Тема, лічильники, відмітки (натискання — наступний статус), оцінка 1…`gradeMax`, «Усі присутні», «Як на попередній парі», «Зберегти журнал» | `POST /attendance/sessions` (відкрити/створити), `PATCH /attendance/sessions/:id` (тема), `PUT …/records`, `POST …/carry-over` |
| «Моя група» `/group` (у «Ще», лише куратору) | Показники групи, пошук, студенти з відвідуваністю; кілька груп — FilterChip | `/group-leader/my-groups`, `/:groupId/students`, `/:groupId/attendance` |
| `/group/attendance` | Відвідуваність групи: студенти з ризиком, за дисциплінами (push куратору) | `/group-leader/:groupId/attendance` |

Примітки:

- Журнал: бекенд дає редагувати лише власні заняття, не далі 30 днів у минуле й у межах поточного семестру; майбутні дати — 403. Без запису статус приходить як `ABSENT`. Оцінка — 1…`gradeMax` (5 або 12 за шкалою дисципліни); відсутнім оцінка знімається. У `PUT …/records` передається наявний `comment` (інакше бекенд його стирає), `madeUp` — ні (не змінюється).
- Збереження оптимістичне: кнопка гасне одразу, при помилці чернетка лишається «незбереженою» з повідомленням. Вихід із незбереженими змінами — діалог «Зберегти / Не зберігати / Скасувати».
- `GET /group-leader/:groupId/students` повертає й контакти батьків (бекенд пише аудит перегляду) — застосунок їх не читає. Середнього балу групи в API немає — замість нього «Занять проведено».
- Push «Журнал не заповнено» має відкривати `/journal?date=<data.date>` (обробник push ще не реалізовано). Розділи іншої ролі перенаправляються на `/home`.
- Швидкі переходи (за правилами сайдбару вебу): «Відвідуваність» → `/journal`, «Журнал групи» → `/disciplines`, «Моя група» (лише куратору), «Мій кабінет» (лише завідувачу кабінету), «Навантаження» → `/teacher-load`, «Завдання» — пояснення (Google Classroom).

| Маршрут | Що показує | Джерело даних |
|---|---|---|
| `/disciplines` | «Журнал групи»: дисципліни × групи з журналом (семестр, пошук, «Лише мої» — викладачу й керівнику з карткою) | `GET /attendance/grid/options?academicYear` |
| `/disciplines/summary?group&term&year&semester` | Середня відвідуваність і бал, студенти: %, пропуски (н/п), запізнення, бал; сортування «Спершу ризик» | `GET /attendance/summary` |
| `/teacher-load` | Години проти ліміту 720 × ставка, кількість дисциплін, дипломи, дисципліни за робочими планами | `GET /teacher-load/my?academicYear` |
| `/classrooms/my` | Кабінет, яким завідує викладач (або «Ви не завідуєте кабінетом») | `GET /classrooms/my` |

### Екрани адміністратора (Figma, ряд 05)

| Вкладка / маршрут | Що показує | Джерело даних |
|---|---|---|
| Головна `/home` | Акаунти, студенти, викладачі, групи; «Потребує уваги»; акаунти за ролями; покриття акаунтами | `GET /admin/dashboard-stats` |
| Користувачі `/users[?filter=all\|students\|teachers\|staff\|inactive\|neverLoggedIn]` | Пошук за ПІБ/email, FilterChip з лічильниками, `UserRow`; кнопка «Створити користувача» на панелі | `GET /admin/users` (усі одним запитом; пошук і фільтри — на клієнті) |
| `/users/new[?role=TEACHER&student=<id>]` | «Новий користувач»: email, роль, для студента — запис ЄДЕБО без акаунта (обов'язково), для інших — картка викладача (для викладача обов'язково). Відкривається з панелі списку, з головної («Новий користувач», «Викладачі без акаунту» → роль «Викладач») і з картки студента без акаунта | `GET /admin/unlinked-students`, `GET /admin/unlinked-teachers`, `POST /admin/users` |
| `/users/:id` | Шапка, обліковий запис, дані профілю, «Редагувати», дії | `GET /admin/users/:id`; дії нижче |
| `/users/:id/edit` | Email, роль (власну — не можна), картка викладача (для ролей `TEACHER_LINKABLE_ROLES`); перед збереженням — діалог з наслідками | `PATCH /admin/users/:id` `{ email?, role? }`, потім `PATCH /admin/users/:id/teacher` `{ teacherId \| null }` |
| Студенти `/students`, `/students/:id` | Довідник: пошук ПІБ/група, стан (Навчаються / Без акаунта / Не навчаються / Усі), шторка фільтрів (курс, група обраних курсів, спеціальність, форма навчання, освітній рівень, фінансування — `personEducationPaymentTypeName` з ЄДЕБО, акаунт, дуальна форма / скорочений строк; у полі — «або», між полями — «і»), чипи активних фільтрів зі «Скинути все», сортування (ПІБ А–Я / Я–А, група, курс, дата вступу). Нічого не зберігається. Картка — перегляд; адміністратору для студента без акаунта — «Створити акаунт» | `GET /students?status=all` (картка — з того ж списку, без `GET /students/:id` з ПДн) |
| Розклад `/schedule` (у «Ще») | Тижневий розклад групи або викладача на поточний семестр (див. «Керівництво й диспетчер») | `/schedule`, `/schedule/by-teacher/:id` |
| `/groups[?filter=active\|noCurator\|archived]`, `/groups/:id` | Групи з куратором і кількістю студентів («Групи без куратора» з головної), картка: дані, відвідуваність, склад | `GET /groups`, `GET /groups/:id`, `GET /group-leader/:id/attendance` |
| `/classrooms`, `/classrooms/:id` | Кабінети (пошук, мініатюра першого фото в рядку), картка: галерея фото (гортання, натискання — повноекранний перегляд із масштабуванням), тип, місткість, завідувач; «Відкрити паспорт (PDF)» — у браузері чи переглядачі PDF (`passportUrl`, інакше публічний проксі) | `GET /classrooms`, `GET /classrooms/:id`, фото — `GET /classrooms/photos/:googleFileId` (див. нижче), паспорт — `GET /classrooms/passport/:googleFileId` (публічний) |

Фото кабінетів: поле `photos` (`[{ url, googleFileId, order }]`, до 4, JSON у `Classroom`) — показуються за `order`. Проксі `GET /classrooms/photos/:googleFileId` — `@Public()` (cookie не потрібна), rate limit 120/хв, `Cache-Control: public, max-age=86400`, перед стрімом перевіряє, що файл належить кабінету. Байти завантажуються через `dio` (`ClassroomsRepository.photo`) і кешуються в `classroomPhotoProvider` за `fileId` (спільно для мініатюр, галереї й повноекранного перегляду; 10 хв після останнього показу; помилка не кешується), показ — `Image.memory` із плейсхолдерами завантаження й помилки.

Дії картки (усі — після діалогу з ім'ям користувача й наслідками; потім картка, список і лічильники перечитуються):

| Дія | Маршрут | Що робить бекенд |
|---|---|---|
| Скинути пароль | `PATCH /users/:id/reset-password` | Генерує тимчасовий пароль, надсилає листом на email користувача, `isFirstLogin = true`. Пароль у відповіді не повертається. Сесії не завершуються |
| Вимкнути 2FA (лише якщо ввімкнено) | `POST /users/:id/2fa/reset` | `twoFactorMethod = NONE`, видаляє TOTP-секрет; на гілці `feat/mobile-api` — подія безпеки `TWO_FACTOR_RESET` |
| Деактивувати (не для власного акаунта) | `DELETE /admin/users/:id` | `isActive = false` — новий вхід заборонено; наявні сесії завершуються на наступному запиті після оновлення сервера (фікс AuthGuard у `feat/mobile-api`, `bcdfae9`) |
| Активувати | `PATCH /admin/users/:id` `{ isActive: true }` | Знову дозволяє вхід |

Створення й редагування користувачів (код бекенду `src/admin`, `src/user`):

| Дія | Що робить бекенд |
|---|---|
| Створити (`POST /admin/users`, лише ADMINISTRATOR) | 409, якщо email уже є, студент чи картка викладача вже прив'язані; генерує тимчасовий пароль (`randomBytes(8)`), створює користувача, прив'язує `Student.userId` / `Teacher.userId`, надсилає лист «Тимчасовий пароль для входу в MyKPEFK». Без транзакції: якщо лист не відправився, акаунт уже створено. Записів у ЄДЕБО немає |
| Змінити email (`PATCH /admin/users/:id`) | Одразу, без підтвердження й без листа; унікальність не перевіряється (дублікат → 500 від Prisma), тому застосунок перевіряє за списком користувачів |
| Змінити роль | Роль діє одразу (AuthGuard читає користувача з БД на кожен запит, сесії не завершуються); при ролі ≠ HEAD_OF_DEPARTMENT видаляються закріплені спеціальності; прив'язки студента й картки викладача не змінюються. Застосунок забороняє змінювати власну роль |
| Картка викладача (`PATCH /admin/users/:id/teacher`) | Лише для `TEACHER_LINKABLE_ROLES` (викладач, завідувач, заступник, директор, адміністратор), інакше 400; попередня картка звільняється (1:1), 409 — картка зайнята іншим акаунтом; `null` — відв'язати |

Закріплені спеціальності завідувача (`PUT /admin/users/:id/specialties`), «Вступна кампанія», «Освітні програми», «Про заклад», «Конструктор розкладу» — лише у вебкабінеті.

### Керівництво й диспетчер розкладу (без макета)

| Вкладка / маршрут | Хто | Що показує | Джерело даних |
|---|---|---|---|
| Головна `/home` | завідувач, заступник, директор, диспетчер | Привітання, роль і семестр; активні групи / без куратора / студенти; відвідуваність груп завідувача (найнижчі першими) і переходи «За групами» / «За дисциплінами» (керівництво); швидкі переходи | `GET /groups`, `GET /group-leader/my-groups` |
| Розклад `/schedule` | ті самі + адміністратор | «Група / Викладач», вибір у шторці з пошуком, дні Пн–Пт(Сб) з кількістю пар, картки з часом дзвінків (для групи), періодичністю й підгрупою; чернетка позначається | `GET /schedule/eligible-groups`, `GET /staff`, `GET /schedule?groupId&academicYear&semesterNumber`, `GET /schedule/by-teacher/:id?academicYear&semesterNumber` |
| Студенти `/students` | керівництво | Як в адміністратора | `GET /students` |
| `/groups`, `/groups/:id` | керівництво, диспетчер | Групи; відвідуваність у картці — заступнику, директору, адміністратору й завідувачу (лише групи його спеціальностей), диспетчеру — ні (`GroupLeaderGuard`) | як вище |
| `/disciplines` | керівництво | Зведена відвідуваність за дисциплінами | як у викладача |

Примітки:

- Семестр розкладу групи — наскрізний номер із `semesterNumbers` робочого плану, що відповідає половині року (непарний — осінь). Для викладача бекенд сам розгортає 1/2 на всі семестри цієї половини.
- Час пар — копія `BELL_TIMES`/`BELL_TIMES_SHIFT_2` бекенду (окремого маршруту немає); у розкладі викладача час не показується (групи різних змін).
- Перегляд розкладу бекенд віддає й для чернеток — над тижнем показується «Розклад ще не опубліковано».
- «Мій розклад» керівника-викладача не окремий режим: його можна обрати у «Викладач».

### Безпека (усі ролі, без макета)

| Маршрут | Що показує | Бекенд |
|---|---|---|
| `/settings/security` (з профілю й push безпеки) | Спосіб 2FA і замаскований email; вимкнено → «Підключити автентифікатор» або «Отримувати код на email»; TOTP → «Вимкнути 2FA» (діалог з кодом); email → пояснення, що вимкнути може адміністратор, і перехід на автентифікатор; «Змінити пароль», «Змінити email» | `GET /auth/2fa/status`, `POST /auth/2fa/email/enable`, `POST /auth/2fa/totp/disable` |
| `/settings/security/totp` | QR (PNG із `qrCodeDataUrl`, декодується без пакетів), ключ групами по 4 з копіюванням, копіювання `otpauth://`, введення 6 цифр | `POST /auth/2fa/totp/setup`, `POST /auth/2fa/totp/verify-setup` |
| `/settings/security/password` | Поточний, новий (≥ 8 символів, як `ChangePasswordDto`), повтор | `PATCH /users/profile/change-password` `{ currentPassword, password, passwordRepeat }` |
| `/settings/security/email` | Новий email і пароль → «Перевірте пошту» (підтвердження за посиланням із листа, воно відкриває вебкабінет) | `POST /users/profile/email` `{ newEmail, password }` |

- Вимкнути email-2FA самостійно не можна: `POST /auth/2fa/email/disable` вимагає код із листа, але окремого маршруту надіслати такий код немає (код приходить лише при вході й там же витрачається) — тому в застосунку пояснення «зверніться до адміністратора» (`POST /users/:id/2fa/reset`).
- Пункту «Google-акаунт» немає ні в профілі, ні в «Безпеці»: прив'язування/відв'язування в бекенді немає, вхід через Google працює за збігом email (кнопка на екрані входу).

### Опитування й вибіркові дисципліни (v1.1–v1.2, студент)

| Маршрут | Що показує | Бекенд |
|---|---|---|
| `/surveys` (швидкий перехід, push `SURVEY_NEW`) | «Потрібно пройти» / «Пройдені» | `GET /surveys/my` |
| `/surveys/:id` | Питання всіх типів бекенду: RATING (зірки 1–5), SCALE (scaleMin…scaleMax з підписами), SINGLE_CHOICE, MULTI_CHOICE, DROPDOWN (шторка), TEXT, PARAGRAPH; обовʼязкові позначені `*`, перевірка як у `validateAnswer`, пропущені необовʼязкові не надсилаються; «Дякуємо!» після відправки; пройдене повторно не відкривається | `POST /surveys/:id/submit` `{ answers: [{ questionId, ratingValue \| selectedOptionIds \| textValue }] }` |
| `/electives` | Поточний і наступний навчальний рік (з березня типово наступний); блоки з семестром і станом вікна, варіанти з ЄКТС/годинами/формою контролю, мій вибір; OPEN — обрати або змінити (скасування + новий вибір), LATE — лише обрати, CLOSED/підтверджено/призначено наказом — перегляд; ВК вищої освіти не обираються (потрібен дозвіл директора) | `GET /electives/my-blocks`, `GET /electives/my-selections`, `POST /electives/selections`, `DELETE /electives/selections/:id` |

- ⚠️ Бекенд у маршрутах `/electives/my-blocks`, `/electives/selections`, `/electives/my-selections` бере `studentId` як `req.user.studentId ?? req.user.id`, а `AuthGuard` кладе в `req.user` лише користувача (без `studentId`) — тож замість id студента передається id користувача: `my-blocks` повертатиме `[]`, а вибір — помилку. Те саме у вебі. Застосунок написано за контрактом; потрібне виправлення в бекенді.

### Ролі й маршрути

Навігація дзеркалить сайдбар вебу (`my.kpefk.com.ua/components/dashboard/sidebar.tsx`): керівництво й адміністратор теж можуть бути викладачами. Модель — `lib/app/navigation.dart` (набори ролей `ATTENDANCE_ROLES`, `PRIVILEGED_ROLES`, `PERSONAL_TEACHER_ROLES`, `CLASSROOM_ROLES` і особистий доступ), стан особистого доступу — `personalAccessProvider`:

- **картка викладача** — роль TEACHER або `teacher != null` у `GET /auth/profile` (`AppUser.hasTeacherProfile`, `Profile.hasTeacherProfile`);
- **«Моя група»** — `GET /group-leader/my-groups` не порожній (запит — якщо є картка викладача або роль завідувача);
- **«Мій кабінет»** — `GET /classrooms/my` повертає кабінет (запит — якщо є картка).

Нижня панель — не більше 5 вкладок: перші — з макетів Figma, останньою — «Ще» (`/more`) з рештою розділів ролі, згрупованих як у вебі (Загальне / Для викладачів / Управління). Розділ-гілка, відкритий із «Ще» (напр. журнал директора-викладача), підсвічує вкладку «Ще».

| Роль | Вкладки | «Ще» |
|---|---|---|
| Студент | Головна, Розклад, Оцінки, Профіль, Ще | Вибіркові дисципліни, Завдання*, Опитування, Сповіщення |
| Викладач | Головна, Розклад, Журнал, Профіль, Ще | Завдання*, Сповіщення; Журнал групи, Моя група (куратор), Мій кабінет (завідувач кабінету), Педагогічне навантаження |
| Завідувач відділення | Головна, Розклад, Студенти, Профіль, Ще | Завдання*, Сповіщення; Журнал заняття (картка), Журнал групи, Моя група (групи спеціальностей), Мій кабінет (картка + кабінет); Навчальні групи, Навчальні кабінети |
| Заступник, директор | Головна, Розклад, Студенти, Профіль, Ще | як у завідувача + Педагогічне навантаження (картка) |
| Адміністратор | Головна, Користувачі, Студенти, Профіль, Ще | Розклад занять, Завдання*, Сповіщення; Журнал заняття, Педагогічне навантаження (картка), Журнал групи, Моя група, Мій кабінет; Навчальні групи, Навчальні кабінети |
| Диспетчер розкладу | Головна, Розклад, Профіль, Ще | Сповіщення; Навчальні групи, Навчальні кабінети |

\* «Завдання» — пояснення (Google Classroom, студентського маршруту бекенд не має).

`sessionRedirect` → `Routes.allows(path, role, access)` — ті самі правила (роль + особистий доступ; поки особистий доступ невідомий, маршрут не блокується): `/grades`, `/attendance`, `/surveys*`, `/electives` — студент; `/journal*` — викладач або ATTENDANCE_ROLES з карткою; `/group*` — PERSONAL_TEACHER_ROLES з групами; `/classrooms/my` — PERSONAL_TEACHER_ROLES із кабінетом; `/teacher-load` — викладач або завідувач/диспетчер/заступник/директор/адміністратор із карткою; `/disciplines*` — ATTENDANCE_ROLES; `/users*` — адміністратор; `/students*` — керівництво й адміністратор; `/groups*`, `/classrooms`, `/classrooms/:id` — керівництво, адміністратор, диспетчер; `/schedule`, `/notifications`, `/settings/*`, `/profile`, `/more` — усі. Інакше — `/home`. Права все одно перевіряє бекенд.

Перевірено в бекенді: маршрути журналу (`/attendance/lessons`, `/attendance/sessions*`) — `@Authorization(...ATTENDANCE_ROLES)`; без `teacherId` керівнику повертаються **власні** заняття за прив'язаною карткою (`resolveTeacherId`), без картки — 400; редагувати заступник, директор і адміністратор можуть будь-яке заняття семестру (ELEVATED_ROLES), завідувач — лише власні, у межах 30 днів.

Відмінності від вебу: «Список користувачів» — лише адміністратору (`/admin/*` бекенд відкриває тільки ADMINISTRATOR, веб показує всім PRIVILEGED_ROLES); «Педагогічне навантаження» — лише власне (`/teacher-load/my`: викладач, а також завідувач, диспетчер, заступник, директор, адміністратор — з карткою викладача, бекенд `62ac19d`; без картки бекенд віддає порожню відповідь, тому в меню пункт лише з карткою; сторінку керування навантаженням веб показує окремо); «Успішність» викладача (оцінкові відомості `/grades/my-disciplines`) і «Опитування» не-студентів (конструктор) — лише у вебі; «Журнал групи» — зведення за дисциплінами (`/disciplines`), не сітка журналу; «Рейтинг успішності» й «Список викладачів» не додано (рейтинг потребує вибору групи/семестру й формули, список викладачів — окремий екран; див. HANDOFF). Не переносяться: Навчальні плани, Конструктор розкладу, Генерація дипломів, Перезарахування кредитів, Академічна мобільність, Вступна кампанія, Індивідуальні плани, ВК — адміністрування, Список ОПП, Атестація викладачів, Про заклад.

Кольори у віджетах — лише `context.colors.<токен>`, текст — `AppText.<стиль>`; назви збігаються зі змінними та стилями Figma.

---

## Інтеграція з бекендом

### Автентифікація

Бекенд використовує **сесію в cookie** (`express-session` + Redis; ім'я cookie задає `SESSION_NAME`, строк дії — `SESSION_MAX_AGE`, типово 30 днів). Застосунок зберігає cookie у `cookie_jar` із захищеним сховищем і надсилає її з кожним запитом. CORS на нативний клієнт не впливає.

| Дія | Метод і шлях |
|---|---|
| Вхід (email, пароль, опційно код 2FA) | `POST /auth/login` |
| Реєстрація студента | `POST /auth/register` |
| Поточний користувач | `GET /auth/profile` |
| Вихід | `POST /auth/logout` |
| Відновлення пароля | `POST /auth/password-recovery/reset`, `POST /auth/password-recovery/new/:token` |
| Стан і керування 2FA | `/auth/2fa/status`, `/auth/2fa/totp/*`, `/auth/2fa/email/*` |
| Профіль, зміна пароля й email | `/users/profile`, `/users/profile/change-password`, `/users/profile/email` |

Вхід через Google у вебі працює через редірект (`/auth/oauth/connect/google`). Для застосунку потрібен окремий маршрут `POST /auth/oauth/google/mobile`, який приймає ID-токен із `google_sign_in` (див. «Зміни в бекенді» нижче).

### Дані за фічами

| Фіча | Маршрути (наявні) |
|---|---|
| Розклад групи | `GET /schedule?groupId&academicYear&semesterNumber` |
| Розклад викладача | `GET /schedule/by-teacher/:teacherId` |
| Експорт у календар | `GET /schedule/export/ics` |
| Успішність студента | `GET /grades/my-disciplines` |
| Відвідуваність | `GET /attendance/summary`, `GET /attendance/student-summary/:studentId`, `GET /attendance/my-journal` |
| Журнал заняття (викладач) | `POST /attendance/sessions`, `PATCH /attendance/sessions/:id`, `PUT /attendance/sessions/:id/records`, `POST /attendance/sessions/:id/carry-over` |
| Кураторство | `GET /group-leader/my-groups`, `/group-leader/:groupId/students`, `/group-leader/:groupId/attendance` |
| Опитування | `GET /surveys/my`, `POST /surveys/:id/submit` |
| Безпека | `GET /auth/2fa/status`, `POST /auth/2fa/totp/setup`, `…/totp/verify-setup`, `…/totp/disable`, `…/email/enable`, `PATCH /users/profile/change-password`, `POST /users/profile/email` |
| Вибіркові дисципліни | `GET /electives/my-blocks`, `GET /electives/my-selections`, `POST /electives/selections` |
| Адміністрування | `GET /admin/…`, `POST /admin/users`, `PATCH /admin/users/:id`, `PATCH /admin/users/:id/teacher`, `GET /admin/unlinked-students`, `GET /admin/unlinked-teachers`, `PATCH /users/:id/reset-password`, `POST /users/:id/2fa/reset` |
| Кабінети | `GET /classrooms`, `/classrooms/:id`, `/classrooms/my`, фото `GET /classrooms/photos/:googleFileId` (публічний) |

### Зміни в бекенді для мобільного

Реалізовані в репозиторії бекенду на гілці `feat/mobile-api` (ще не злиті в `main`; міграцію `20261208120000_notifications` ще не застосовано до жодної бази):

- `GET /schedule/me?from=YYYY-MM-DD&to=YYYY-MM-DD` (до 31 дня) → `{ from, to, days: [{ date, dayOfWeek, lessons }] }`. Пара: `entryId`, `slotNumber`, `startsAt`, `endsAt`, `subjectName`, `lessonType`, `groupName`, `subgroupNumber`, `teacher`, `classroom`, `isSubstitute`, `status` (`SCHEDULED` / `CANCELLED` / `MOVED`) і `change: { type, before, after, reason }`. Чисельник/знаменник, підгрупа, практика й заміни вже враховані. Основне джерело для екрана розкладу та кешу без інтернету.
- Сповіщення: `POST /notifications/devices` `{ token, platform: IOS|ANDROID, appVersion }`, `DELETE /notifications/devices/:token`, `GET /notifications?cursor&limit&category` → `{ items, nextCursor, unreadCount }`, `GET /notifications/unread-count`, `PATCH /notifications/:id/read`, `POST /notifications/read-all`, `GET|PATCH /notifications/preferences`.
- `GET /app/version` (публічний) → `{ minSupported: { ios, android }, latest: { ios, android } }`.
- `POST /auth/oauth/google/mobile` `{ idToken, code? }` → `{ user }` + сесійна cookie; відмови — 401 з `error`: `account_not_found`, `account_inactive`, `oauth_failed`. Для акаунта з 2FA Google — лише перший фактор (бекенд `da08091`): без `code` — 401 `two_factor_required` з полем `method` (`EMAIL` — код уже надіслано на пошту, або `TOTP`). Застосунок відкриває той самий екран коду, що й після пароля, і повторює запит із тим самим `idToken` і `code`; «Надіслати код повторно» — повтор без `code`.

---

## Сповіщення

Push доставляються через **Firebase Cloud Messaging** (на iOS — через APNs усередині FCM). Кожне сповіщення також зберігається в центрі сповіщень застосунку.

| Подія | Кому |
|---|---|
| Пару скасовано, інша аудиторія, заміна викладача, перенесення | Студенти групи (з урахуванням підгрупи), викладач пари |
| Вас призначено на заміну | Викладач, який заміняє |
| Опубліковано розклад | Студенти й викладачі групи |
| Нова оцінка (без значення, якщо користувач цього не дозволив) | Студент |
| Відвідуваність нижче 75% | Студент і куратор групи |
| Журнал не заповнено | Викладач |
| Нове опитування | Цільові групи |
| Вхід з нового пристрою, зміна пароля, 2FA чи email | Сам користувач (вимкнути не можна) |

Правила доставки: push — лише для змін у найближчі 14 днів; кілька правок однієї дати поспіль групуються в одне сповіщення; тихі години 22:00–07:00 (окрім змін на сьогодні та призначень на заміну).

Поле `data` в push (усі значення — рядки) завжди містить `notificationId` і `type`, а також маршрут для переходу через `go_router`:

| Подія | Додаткові поля `data` |
|---|---|
| Зміна в розкладі | `route: "/schedule"`, `date`, `entryId`, `groupId`, `substitutionType` |
| Опубліковано розклад | `route: "/schedule"`, `scheduleId`, `groupId` |
| Нагадування про журнал | `route: "/journal"`, `date` |
| Ризик за відвідуваністю | `route: "/attendance"` (студент) або `"/group/attendance"` (куратор), `studentId` |
| Безпека | `route: "/settings/security"`, `kind` |

Кілька змін однієї дати групуються в одне сповіщення (поле `changes` — кількість).

Файли конфігурації Firebase (`android/app/google-services.json`, `ios/Runner/GoogleService-Info.plist`) у репозиторій **не комітяться**.

### У застосунку (Figma, ряди 06 і 07)

| Що | Маршрут застосунку | Бекенд (`feat/mobile-api`) |
|---|---|---|
| Дзвіночок з бейджем непрочитаних (головні всіх ролей) | — | `GET /notifications/unread-count` |
| Центр сповіщень: фільтри (студент — Розклад/Оцінки/Опитування, викладач — Розклад/Журнал/Група), групи «Сьогодні/Вчора/Раніше», догрузка курсором, «Прочитати всі» | `/notifications` | `GET /notifications?cursor&limit&category`, `PATCH /notifications/:id/read`, `POST /notifications/read-all` |
| Налаштування (оптимістичні перемикачі з відкатом; «Безпека» не вимикається; тихі години, час нагадування про журнал) | `/settings/notifications` (з центру й з Профілю) | `GET`/`PATCH /notifications/preferences` |
| Розклад зі змінами: крапки днів, банер дня, шторка «було → стало» (викладачу — «Вас призначено на заміну» з кнопкою журналу) | `/schedule?date=&entry=` | `GET /schedule/me` (`status`, `change`, `isSubstitute`) |
| Банер змін на головній (студент — найближчі зміни, викладач — спершу власна заміна) | — | `GET /schedule/me` (окремого сигналу бекенд не має) |

На production (`main`) маршрутів `/notifications/*` ще немає: центр і налаштування показують «Сповіщення в застосунку поки недоступні…», бейдж не показується, реєстрація токена мовчки пропускається.

**Перехід зі сповіщення** — одна чиста функція `routeForNotification(data)` (`features/notifications/domain/notification_route.dart`), її використовують і стрічка, і push: `/schedule` + `date`/`entryId` → `/schedule?date=…&entry=…` (відкриває день і шторку заняття), `/journal` + `date` → `/journal?date=…`, `/attendance`, `/group/attendance`, `/settings/security` — як є; `/surveys` + `surveyId` → `/surveys/:id` (без коректного id — `/surveys`); невідомі — `null` (push відкриває центр сповіщень).

### Push на Android

- `firebase_messaging` + `flutter_local_notifications`; ініціалізація — `initPush()` після `initFirebase()` у `main.dart` (лише Android, як App Check). Фоновий обробник — `firebaseMessagingBackgroundHandler` (`@pragma('vm:entry-point')`); коли застосунок у фоні чи закритий, сповіщення (`notification` + `data`) показує система в каналі `mykpefk_default`.
- Канали: `mykpefk_default`, `schedule`, `journal`, `attendance`, `surveys`, `grades`, `electives`, `security` (за категоріями бекенду; у відкритому застосунку push показується локально в каналі своєї категорії).
- Дозвіл (Android 13+) питається **після входу**, не на splash. Після входу — `POST /notifications/devices { token, platform: "ANDROID", appVersion }`, повторно — на `onTokenRefresh`; перед виходом — `DELETE /notifications/devices/:token` (best-effort, до 5 с).
- Натискання (запуск із закритого стану, з фону, на локальне сповіщення) → `routeForNotification` → `go_router`; без сесії перехід відкладається до входу. Push у відкритому застосунку оновлює бейдж, стрічку й розклад.
- Android: `POST_NOTIFICATIONS` і meta-data FCM (канал, іконка `@drawable/ic_stat_notification`, колір `@color/notification_color`) у `AndroidManifest.xml`; `compileSdk` ≥ 37 і core library desugaring у `android/app/build.gradle.kts`; AGP 9.1.1 у `android/settings.gradle.kts` — вимоги `flutter_local_notifications` 23.
- Використовується `FirebaseMessaging.getToken()` (позначений deprecated у 17.x): нові `register()/onRegistered` повертають Firebase Installation ID, а бекенд надсилає за FCM registration token.

**Як перевірити:** debug-збірка на телефоні → увійти → у логах (`flutter logs` / Logcat, фільтр `flutter`) рядок `FCM token: …` → Firebase Console → Messaging → «Send test message» на цей токен. Щоб натискання відкривало екран, додайте в «Additional options → Custom data» `route=/schedule`, `date=2026-12-09` (або інший маршрут із таблиці вище). Бекенд із `FIREBASE_*` надсилатиме push сам після міграції `20261208120000_notifications`.

**iOS (ще не зроблено):** `GoogleService-Info.plist` у `ios/Runner`, APNs Auth Key (.p8) у Firebase Console → Cloud Messaging, capabilities Push Notifications + Background Modes → Remote notifications у Xcode, ініціалізація Firebase на iOS (зараз `initFirebase`/`initPush` пропускають iOS), `platform: "IOS"` при реєстрації токена.

---

## Запуск

### Вимоги

- Flutter SDK, сумісний з `environment.sdk` у `pubspec.yaml`
- Android Studio (Android SDK) і/або Xcode (для iOS, лише macOS)
- Запущений бекенд MyKPEFK — локально або тестовий сервер

### Локальна розробка

```bash
flutter pub get
flutter run --dart-define=API_URL=http://10.0.2.2:4000   # Android-емулятор → localhost хоста
flutter run --dart-define=API_URL=http://localhost:4000  # iOS-симулятор
```

| Змінна (`--dart-define`) | Опис |
|---|---|
| `API_URL` | Базова адреса бекенду, без `/` у кінці. Обов'язкова — без неї застосунок показує помилку конфігурації |
| `GOOGLE_SERVER_CLIENT_ID` | OAuth client ID **веб**-клієнта Google (= `GOOGLE_CLIENT_ID` бекенду). Без нього Android не видає ID-токен |
| `GOOGLE_IOS_CLIENT_ID` | OAuth client ID iOS-клієнта (або `GIDClientID` в `Info.plist`) |

> Для локального бекенду перевірте `SESSION_DOMAIN` і `SESSION_SECURE` у його `.env`: cookie з `Secure` не передається через `http`. Debug-збірка Android дозволяє `http` (`usesCleartextTraffic` лише в `src/debug`).

#### Вхід через Google

- **Android:** debug-збірки підписуються **спільним** `debug.keystore` команди (SHA-1 `E6:50:E7:CE:96:BB:B4:9A:4D:2C:2F:5E:15:AB:18:9D:A9:FB:E2:FE`), щоб підпис збігався з Android OAuth-клієнтом у Google Cloud (проєкт `my-kpefk`). Ключ кладеться в `%USERPROFILE%\.android\debug.keystore`; у репозиторій його не комітять. `GOOGLE_SERVER_CLIENT_ID` типово — Web-клієнт `125921401312-r77bkg08q205tr9ruo6uu3gv46mnv572.apps.googleusercontent.com` (вшитий у `Env`).
  ⚠️ Наявний Android-клієнт і застосунок Firebase (`mykpefk-mobile`) зареєстровані для пакета `ua.com.kpefk.mykpefk`, а застосунок має `ua.com.kpefk.my`. Для `ua.com.kpefk.my` треба створити окремий Android OAuth-клієнт (той самий SHA-1) і застосунок Firebase, а його App ID додати в `FIREBASE_APP_CHECK_APP_IDS` бекенду.
- **iOS:** OAuth-клієнт типу iOS (Bundle ID `ua.com.kpefk.my`); в `ios/Runner/Info.plist` додайте `GIDClientID` і `CFBundleURLTypes` зі схемою «reversed client ID» (`com.googleusercontent.apps.…`).
- Бекенд приймає токени з audience `GOOGLE_CLIENT_ID` і `GOOGLE_MOBILE_CLIENT_IDS`.

#### reCAPTCHA і Firebase App Check

`/auth/login`, `/auth/register` і `/auth/password-recovery/*` захищені reCAPTCHA, якої в застосунку немає. На тірах `development` і `test` бекенд її не вимагає. **У production** мобільний клієнт надсилає заголовок `X-Firebase-AppCheck` (`lib/core/firebase/app_check.dart`, лише для `/auth/*`).

- Firebase-проєкт `mykpefk-mobile`, Android-застосунок `ua.com.kpefk.my`, App ID `1:220928379095:android:8fbfce83b4553729d30892`. `android/app/google-services.json` у git не комітиться.
- Збірки не з Google Play (debug APK) використовують **debug-провайдер** із токеном, зареєстрованим у Firebase → App Check → Manage debug tokens («Dev APK (sideload)»). Токен — секрет, передається лише з локального файлу:
  ```powershell
  flutter build apk --debug --dart-define-from-file=config/dev.local.json
  ```
  Шаблон — `config/dev.example.json`; `config/*.local.json` у `.gitignore`. Без токена використовується Play Integrity (потребує реєстрації провайдера в консолі й SHA-256).
- Бекенд має містити цей App ID у `FIREBASE_APP_CHECK_APP_IDS` (і `FIREBASE_PROJECT_NUMBER=220928379095`).
- iOS: Firebase поки не ініціалізується (немає `GoogleService-Info.plist`).

#### Посилання з листа відновлення пароля

Лист веде на `{ALLOWED_ORIGIN}/reset-password?token=…`; у застосунку є маршрут із тим самим шляхом (екран «Новий пароль»). Щоб посилання відкривало застосунок, потрібні Android App Links і iOS Universal Links для `my.kpefk.com.ua` (`assetlinks.json`, `apple-app-site-association` на вебі) — ще не налаштовано.

### Перевірки

```bash
flutter analyze
flutter test
```

---

## Збірка й випуск

Версія задається в `pubspec.yaml` (`version: 1.0.0+1` → назва версії + номер збірки).

```bash
flutter build appbundle --release --dart-define=API_URL=https://<адреса продакшн-бекенду>   # Google Play
flutter build ipa       --release --dart-define=API_URL=https://<адреса продакшн-бекенду>   # App Store
```

### Герб, іконка та splash

Герб КПЕФК — векторний, з брендбуку «КПЕФК — Редизайн — Брендбук» (фрейм «Emblem — вектор»): `assets/brand/kpefk-emblem.svg` (колір `#062F40`) і `assets/brand/kpefk-emblem-white.svg`. У Figma-файлі мобільного застосунку він підключений через компонент `Brand/Crest`.

**Іконка.** Майстер-файли — в `assets/icon/` (там же `play-store-512.png` для Google Play), налаштування — у `flutter_launcher_icons.yaml`. Перегенерувати ресурси Android та iOS:

```bash
dart run flutter_launcher_icons
```

**Splash** зроблений нативно, без `flutter_native_splash`, за макетом Figma → Screens → Splash:

| Платформа | Що показується | Файли |
|---|---|---|
| Android 5–11 | Градієнт бренду + логотип (герб, «MyKPEFK», підзаголовок); у темній темі — фон `#0A0A0A` | `res/drawable*/launch_background.xml`, `res/drawable-*dpi/splash_lockup.png` |
| Android 12+ | Системний splash: білий герб на кольорі бренду `#1568D8` (у темній темі — `#0A0A0A`) | `res/values-v31/styles.xml`, `res/values-night-v31/styles.xml`, `res/drawable-*dpi/splash_icon.png` |
| iOS | Градієнт бренду + логотип; у темній темі — фон `#0A0A0A` | `ios/Runner/Base.lproj/LaunchScreen.storyboard`, `Assets.xcassets/LaunchBackground`, `Assets.xcassets/LaunchImage` |

> Системний splash Android 12+ вимкнути неможливо — ОС показує його завжди. Тому замість стандартного вигляду (іконка застосунку на фоні теми) він налаштований під бренд. Індикатор завантаження та повний макет splash з Figma можна домалювати вже у Flutter, як перший екран застосунку.

Майстер-файли splash — в `assets/splash/` (`splash-lockup@4x.png`, `android12-icon.png`, `splash-background.png`).

### Ідентифікатори застосунку

| Платформа | Значення | Де задано |
|---|---|---|
| Android `applicationId` / `namespace` | `ua.com.kpefk.my` | `android/app/build.gradle.kts`, пакет `MainActivity` |
| iOS Bundle ID | `ua.com.kpefk.my` (тести — `ua.com.kpefk.my.RunnerTests`) | `ios/Runner.xcodeproj` |

Ідентифікатор — це домен вебверсії `my.kpefk.com.ua` у зворотному порядку. Після першої публікації в Google Play та App Store змінити його вже неможливо.

---

## Правила розробки

- Мова інтерфейсу — українська (`uk_UA`), формати дат і чисел — через `intl`.
- Кольори, шрифти й відступи беруться лише з `core/theme`, що відповідає токенам Figma; жодних «сирих» HEX у віджетах.
- Обидві теми (світла й темна) підтримуються з першої версії.
- Кожна фіча живе у своїй теці `features/{feature}`; спільні віджети — в `core/widgets`.
- Рекомендації щодо коду — у навичці `flutter-best-practices` (`.agents/skills`).
