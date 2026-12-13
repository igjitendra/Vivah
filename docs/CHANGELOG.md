# Changelog — व्यवहार (Vyavahaar)

> All notable changes to this project are documented in this file in chronological order.  
> Format based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/).

---

## [1.4.41] — Release `v1.0.17` (Build 18) — 2026-12-13

### Added & Updated (In-App Play Store Review Popup, Remote Update System & `vyavahaar.procsctools.in`)
- **Post-Work Google Play Review System (`AppEngagementNotifier` + `VyavahaarReviewBottomSheet` + Android Play Core `review-ktx`):**
  - Tracks meaningful work completed (`entries + events + people + budget` actions) and shows a bilingual rating sheet on Home only after completing `>= 3` actions (with 14-day snooze cooldown and permanent completion when rated or feedback is given).
  - Invokes native Google Play `ReviewManagerFactory` (`requestInAppReview`) with seamless Play Store URL fallback.
- **App Update Popup (`VyavahaarUpdateDialog` + Android Play Core `app-update-ktx` + `website/version.json`):**
  - Checks Google Play `AppUpdateManagerFactory` and remote `https://vyavahaar.procsctools.in/version.json` on launch (non-blocking offline-safe) and manually via **Settings → About → Check for App Updates**.
- **Domain Alignment & Mobile Responsive Website (`vyavahaar.procsctools.in`):**
  - Migrated all legal/support links across app (`legal_content.dart`, `legal_and_support_screens.dart`), Windows installer (`installer.iss`), and Cloudflare Workers (`wrangler.jsonc`, `website/`), fixed horizontal overflow on mobile, and added responsive mobile menu drawer.

---

## [1.4.40] — Release `v1.0.16` (Build 17) — 2026-12-12

### Added & Updated (Play Store Release Readiness & Unified Version `1.0.16+17`)
- **Synchronized Version `1.0.16+17` (`v1.0.16`):** Updated `pubspec.yaml`, `kVyavahaarAppVersion`, `BackupService` backup metadata, `build-desktop.yml`, `website/index.html`, and `website/changelog.html`.
- **Google Play Store Policy & Technical Compliance (`build.gradle.kts`, `configure-android-sdk.py`, `build-apk.yml`):**
  - Updated `targetSdk = 36` (`compileSdk = 36`) and enabled `packaging.jniLibs.useLegacyPackaging = false` for 16 KB page-size native library alignment.
  - Added signed **Android App Bundle (`flutter build appbundle --release`)** build, `jarsigner` verification, artifact upload (`vyavahaar-release-aab`), and unified `Vyavahaar-v1.0.16-playstore.aab` + `Vyavahaar-v1.0.16.apk` + Desktop GitHub Release publishing on tag `v1.0.16`.

---

## [1.4.39] — 2026-12-12

### Added (Desktop Power UI/UX Upgrades)
- **Desktop Top Command Bar (`DesktopCommandBar`):** Added a sleek theme-adaptive toolbar across all desktop & wide-screen (`>= 640dp`) tabs with 1-click `+ Received`, `+ Given`, `+ Event`, `Live Sync`, `Auto-Backup` status pill, `Search (Ctrl+F)`, `Refresh (F5)`, `Fullscreen (F11)`, `Shortcuts (F1)`, and `Settings`.
- **Desktop Bahi DataGrid Table View (`DesktopBahiTable` & `LedgerScreen`):** Added a multi-column sortable Bahi Table mode (`Date`, `Relative & Village`, `Event`, `Direction`, `Cash`, `Gifts`, `Status`) with totals summary strip, 1-click CSV export, and Card/Table view toggle (defaulting to Table on Desktop, with optional side detail pane).
- **PC Auto-Backup Folder (`DesktopAutoBackupNotifier` & `DataBackupSettingsPage`):** Added configurable local/PC auto-backup folder picker, daily automatic backup scheduling on desktop startup, manual `Backup Now to Folder` action, and automatic 10-backup rotation pruning.

---

## [1.4.38] — 2026-12-11

### Added & Fixed (PC Desktop Software: Windows, Linux, macOS)
- **Native Desktop Runners Cleanup (`windows/`, `linux/`, `macos/`):**
  - Removed broken template `../desktop/scenes` CMake install steps from `windows/CMakeLists.txt` and `linux/CMakeLists.txt` and fixed Linux icon bundle path (`assets/brand/vyavahaar-icon-512.png`).
  - Removed unused `video_scene` / `gstreamer-1.0` template bindings from `linux/runner/`, updated window titles & metadata (`Vyavahaar`, `Vyavahaar.exe`, `ProCSC Tools`), aligned `vyavahaar/window` fullscreen channel, and updated `windows/installer.iss`.
- **Desktop Compatibility Layer (`platform_capabilities.dart`, `desktop_share_helper.dart`):**
  - Added Desktop QR/Code & File Importer fallbacks inside `EventQrScannerScreen` and `LiveSyncScreen` (`_QrSyncScannerSheet`) when running on Windows/Linux PC without mobile camera support.
  - Routed all file/text exports (`BackupService`, `CsvService`, `ContactsService`, `ThermalReceiptService`, `ShareReportCard`, `VyavahaarQrShareSheet`, `EventQrSheet`, `ProfileShareActions`, `EntryDetailScreen`, `PeopleOrganizeTab`, `EventDetailScreen`) through `DesktopShareHelper` for native PC `Save As` file dialogs & clipboard copy, and updated `ImageStorageService` to open PC file picker directly.
  - Added desktop keyboard shortcuts `Ctrl/Cmd + R` / `F5` (Refresh Data) and `F11` (Fullscreen Window) plus mouse/trackpad drag scrolling in `VyavahaarApp`.
- **Desktop CI/CD Build Workflow (`.github/workflows/build-desktop.yml`):**
  - Added automated multi-OS GitHub Actions workflow building **Windows x64** (`Vyavahaar-windows-x64-setup.exe` via Inno Setup + `Vyavahaar-windows-x64-portable.zip`), **Linux x64** (`Vyavahaar-linux-x64.tar.gz`), and **macOS** (`Vyavahaar-macos.zip`), publishing binaries to GitHub Releases on version tags (`v*`).

---

## [1.4.37] — 2026-12-10

### Added & Improved
- **Theme-Adaptive Pull-to-Refresh & Shimmer/Reloading Animations (`vyavahaar_loading.dart` + All Major Screens):**
  - Added reusable `VyavahaarShimmer`, `VyavahaarSkeletonList`, `VyavahaarSkeletonRows`, `VyavahaarLoadingIndicator` (organic `ExpressShape.flower` rotating emblem), `VyavahaarReloadSwitcher`, and `VyavahaarRefreshWrapper` (with haptic feedback, top shimmer strip, `AlwaysScrollableScrollPhysics`, and smooth post-refresh settle transition).
  - Wired pull-to-refresh and smooth loading/reloading animations across **Dashboard**, **Bahi Khata (Ledger)**, **Events**, **People & Families**, **More Hub**, **Reminders**, **Reports**, **Budget Hub**, **Archive Hub**, **Family Profile**, **Person Detail**, **Entry Detail**, and **Event Detail**.

---

## [1.4.36] — 2026-12-06

### Restored
- **Classic Home Dashboard, 5-Tab Bottom Navigation Bar, More Hub & Scanner (`DashboardScreen`, `FloatingPillTabBar`, `MoreScreen`, `EventQrScannerScreen`):**
  - Reverted commit `81e4ffc` UI/UX and Center-Scan navigation changes back to the classic `fbc00cd` layout (5-tab `Home`, `Bahi`, `Events`, `People`, `More` bottom navigation bar and classic Home Dashboard with `23fbbd1` Quick Action Tools), while retaining all `[1.4.33]` Legal/Support/Play Store compliance hardening and `[1.4.35]` Android Home Screen Widgets & Launcher Shortcuts direct deep-link fixes.

---

## [1.4.35] — 2026-12-05

### Fixed
- **Android Home Screen Widgets & Launcher Shortcuts Direct Routing (`app_router.dart`, `MainActivity.kt`, `app.dart`):**
  - Fixed `GoException: no routes for location: vyavahaar://quick/mila` (and widget URIs `vyavahaar://widget/<id>?route=...`) when tapping Android Launcher Shortcuts (`+ Received`, `+ Given`, `Scan QR`, `Nauta Lookup`) or any of the 3 Home Screen Widgets (`Quick Actions`, `Bahi Summary`, `Upcoming Event`).
  - Added `resolveVyavahaarDeepLinkUri(Uri)` + global `GoRouter.redirect` and safe `errorBuilder` fallback so both cold-start deep links and warm `onNewIntent` transitions resolve straight to the target screen cleanly, and deduplicated redundant route pushes in `VyavahaarApp`.

---

## [1.4.33] — 2026-12-03

### Added
- **In-App Legal & Support Center (`LegalHubScreen`, `LegalDocumentScreen`, `HelpSupportScreen`):**
  - Added full offline EN/HI/UR readers for **Privacy Policy** (`/legal/privacy`), **Terms & Conditions** (`/legal/terms`), **Disclaimer** (`/legal/disclaimer`), **Permissions & Data Safety Audit** (`/legal/permissions`), **Open-Source Licenses**, and **Help & Support** (`/support`) with FAQ accordion, non-PII diagnostic email/clipboard support, and a guarded **Erase All Local Data** reset tool.
  - Wired Legal & Support shortcuts across **MoreScreen**, **SettingsScreen**, **DataBackupSettingsPage**, and **AboutVyavahaarPage**, and aligned `kVyavahaarAppVersion` to `v1.0.15+16`.

### Fixed & Removed (Play Store Readiness & Dead Code Cleanup)
- **AndroidManifest & Build Hardening:** Removed Play-Store restricted/unused `MANAGE_EXTERNAL_STORAGE`, `WRITE_CONTACTS`, and `CALL_PHONE` permissions (updated `scripts/configure-android-sdk.py` and `website/privacy.html` to match), added `android:allowBackup="false"` and `https` package query, enabled R8 `isMinifyEnabled = true` / `isShrinkResources = true` for release `.aab`/`.apk`, and aligned `ios/Runner/Info.plist`.
- **Dead Template Resource & Unused Code Cleanup:** Removed unused Streak/Focus widget layouts, drawables, preview PNGs, alternate launcher variants, legacy `assets/images`, and unreferenced starter Dart files (`app_exception.dart`, `platform_info.dart`, `result.dart`, `households_table.dart`, `responsive_layout.dart`, and unused Drift enum converters), and scoped `pubspec.yaml` brand assets strictly to used files.

---

## [1.4.32] — 2026-12-03

### Improved
- **Home Page Direct Quick Tools (`DashboardScreen` & `dashboard_quick_tools.dart`):**
  - Updated **Quick Actions (`त्वरित कार्य`)** tiles so every tool executes directly instead of opening generic overview/settings screens:
    - **`Add Person` (`newPerson`):** Opens `AddPersonScreen` directly instead of switching to the People tab.
    - **`PDF / CSV`:** Opens an inline Quick Export tool modal (`Full Bahi PDF`, `Village-wise Bahi PDF`, `CSV / Excel`) directly on the Home screen.
    - **`Backup`:** Opens an inline Quick Backup & Restore modal (`Backup & Share .zip`, `Encrypted Backup`, `Restore`) directly on the Home screen.
    - **`View All` header:** Opens the **Quick Tools** launcher (`Shagun Counter`, `Nauta Lookup`, `Add Entry`, `Add Event`, `Add Person`, `Budget`, `Export`, `Backup`, `Live Sync`, `QR Scan`) instead of the Desktop Keyboard Shortcuts dialog.

---

## [1.4.31] — 2026-12-01

### Added
- **People Organize Tab (`PeopleListScreen` Tab 3 / `/people`):**
  - Added **Roads & Route Folders** (e.g. `Unnao to Hardoi Road`) with searchable multi-select relative picker (plus village filter chips), drag-and-drop + **▲ / ▼ Stop Reordering**, visited/card-distributed tick tracking, 1-tap Call, and **Route PDF / Share Text** export.
  - Added **Relationships** view (`मामा`, `बुआ`, `चाचा`, `ससुराल`, unassigned) with 1-tap `Set Relation` assignment and `Add Group to Route`.
  - Added **Villages & Areas** automatic grouping with 1-tap bulk addition to any Road Route folder.
  - Synced `people_organizer_folders_json` in Multi-Device Live Sync (`SyncRepository`) alongside ZIP/JSON Backup & Restore.

---

## [1.4.30] — 2026-12-01

### Added & Improved
- **Wedding Expense Editing, Search & Transport Shortcut (`BudgetHubScreen` & `BudgetSheets`):**
  - Added in-place **Edit Expense (`editExpenseTitle`)** from the Expense Detail sheet, preserving payment installment histories while recalculating both old and new category spend totals cleanly.
  - Added unified **Search bar (`budgetSearchHint`)** across Overview, Categories, Payees & Borrowed tabs plus **`+ Transport` (`quickTransportBtn`)** quick entry shortcut in Categories.
  - Upgraded `_CategoryCard` to display **Planned Budget**, **Committed Deal (`कुल सौदा`)**, **Paid**, and **Remaining Due (`बाकी शेष`)** side by side.
- **Budget Reminder Deep-Links & Multi-Device Budget Sync:**
  - Auto-reminders for Budget Payees (`rem_budget_<id>`) and Borrowed Funds (`rem_borrow_<id>`) upsert cleanly without duplicates and deep-link notifications directly to `/budget?tab=2` or `/budget?tab=3`.
  - Included all 5 budget tables (`event_budget_categories`, `event_budget_expenses`, `event_expense_payments`, `event_fund_arrangements`, `event_fund_repayments`) in `SyncRepository` + `budgetDashboardProvider` invalidation in `LocalSyncNotifier`.

---

## [1.4.29] — 2026-11-30

### Fixed & Improved
- **Reminder & Notification Deep Linking:** Fixed notification tap routing (`/event/:id` for tomorrow event alerts, `/events/:id` redirect fallback, and `/reminders?id=<id>` to automatically open the exact Reminder Detail sheet) and isolated each Android notification `PendingIntent` action so distinct alerts never collide.
- **Professional Reminders & Time Scheduling:** Upgraded `RemindersScreen` with date + custom time scheduling (`09:00 AM` default or future Today time), filter pills (`All`, `Pending`, `Today`, `Completed`), overdue/today indicators, optional linked Bahi transaction (`entry_id`) picker & 1-tap open, 1-tap `+1 Day` snooze (both in-app and directly from Android notification action with SQLite sync on resume), in-place editing, live alert preview, and automatic cancellation/reconciliation of completed or deleted reminder alarms.

---

## [1.4.28] — 2026-11-30

### Added
- **Offline Multi-Device Live Sync (`/sync` in More tab):** Pair 2+ Android phones and PCs/laptops over local Wi-Fi or Mobile Hotspot using QR code scan or Host IP + 4-digit PIN with bidirectional Last-Write-Wins WebSocket SQLite delta sync.
- **Computer Browser Counter Desk:** Host devices serve an embedded responsive web counter page (`http://<ip>:<port>/?pin=<code>`) allowing PCs/browsers to enter Shagun entries and view the live counter feed without installing software.

---

## [1.4.27] — 2026-11-30

### Added & Changed
- **Event Cover Banners (`EventBannerWidget`) + Schema v13 (`events.banner_image_path`)**:
  - Added optional cover banner upload in `AddEventScreen` and `EventDetailScreen`; when no image is chosen, `EventBannerWidget` renders a celebratory gradient banner displaying the Event Name in bold display typography across `EventsListScreen`, `EventDetailScreen`, and `DashboardScreen`.
- **Streak-Style Big Live Phone Notification & Countdown Timer (Android Native Kotlin Engine)**:
  - Implemented `VyavahaarNotificationHelper` & `VyavahaarNotificationReceiver` (`android/app/src/main/kotlin/com/procsctools/vyavahaar/`) with custom `vyavahaar_notify_live_compact.xml` / `vyavahaar_notify_live_big.xml` layouts featuring live ticking `Chronometer` countdown, remaining days badge, up to 4 ceremony/task items, optional event cover image, deep-link actions (`Event` / `Counter` / `Hide`), and `AlarmManager` + `BOOT_COMPLETED` scheduled reminders wired via `NativePlatformService`.
- **App Lock (`lib/src/features/security/`)**:
  - Added 4-digit salted SHA-256 PIN lock (`FlutterSecureStorage`) + native Android `BiometricPrompt` / device credential unlock (`AppLockNotifier`, `AppLockScreen`, `AppLockSettingsSheet`), lifecycle background re-lock, and Settings integration.
- **Return Shagun Lookup & Shagun Counter Desk Mode (`lib/src/features/tools/`)**:
  - Added `NautaLookupScreen` (`/nauta`) for searching relatives by name/village, viewing separated `Received` vs `Given` history, and 1-tap `Plan Return` creation.
  - Added `ShagunCounterScreen` (`/counter`) with 1-tap amount chips (`₹51`–`₹5,100`), native Hindi/English voice input (`RecognizerIntent`), live session total, and instant thermal slip printing.
- **Gold/Silver Metal Weight, Village-Wise Bahi PDF & Dashboard Countdown**:
  - Added optional `Gold`/`Silver` + `Weight (g)` fields to `EntryItem` (`SchemaMigrations` v13, `AddEntryScreen`, `EntryDetailScreen`, `ThermalReceiptService`).
  - Added `PdfService.generateVillageRegisterPdf` / `buildVillageRegisterPdfBytes` and integrated it into `ReportsScreen`.
  - Added live 1-second ticking Next Event Countdown banner, Smart 7-Day Auto-Backup reminder card, and Counter/Nauta shortcuts to `DashboardScreen` and `MoreScreen`.
  - Added comprehensive unit & widget tests in `test/unit/vyavahaar_suite_upgrade_test.dart`.

---

## [1.4.26] — 2026-11-30

### Added & Fixed
- **Interactive 4-Slide Onboarding (`lib/src/features/onboarding/`)**:
  - Redesigned **Slide 1 (Welcome + Live Language Switcher)** with a festive gradient hero banner, glowing `AppSymbol`, trust/value pills, instant 1-tap language chips (`हिन्दी`, `English`, `اردو`, `मराठी`, `ગુજરાતી`, `ਪੰਜਾਬੀ`, `বাংলা`, `தமிழ்`), and a searchable all-languages bottom sheet (`OnboardingLanguageSheet`) translating the entire onboarding UI immediately.
  - Added **Slide 2 (Family Profile Setup)** collecting Family Name, Head of Family (Mukhiya), Native Village/City, Primary Mobile, plus expandable Current City & Gotra fields, hydrating cleanly from any existing `FamilyProfile`.
  - Added **Slide 3 (Quick Add Family Members)** featuring 1-tap relation chips (`Wife`, `Husband`, `Son`, `Daughter`, `Father`, `Mother`), inline quick-add, 1-tap `"Add Head as Member"`, live member preview/delete/edit, and full `AddEditMemberDialog` launch.
  - Added **Slide 4 (Setup Summary & Offline Privacy)** showing configured language, family profile, and member summary before persisting via `DriftFamilyProfileRepository` and navigating cleanly to `/`.
- **Wife / Husband & Localized Family Member Relationships (`lib/src/features/family_profile/`)**:
  - Added `FamilyRelationHelper` (`lib/src/features/family_profile/domain/family_relation_helper.dart`) with explicit `Wife` (`पत्नी` / `بیوی`) and `Husband` (`पति` / `شوہر`) options, full EN/HI/UR localization for all 16 relationships, backward-compatible normalization (`Spouse`, `Self / Mukhiya`, custom strings), smart gender auto-selection, and localized badge colors/gender chips in `FamilyProfileScreen` and `AddEditMemberDialog`.
  - Added unit & widget tests in `test/unit/onboarding_and_family_relation_test.dart` (verifying 360px responsive layout, live language switching, end-to-end onboarding family creation, and Wife relationship selection).

---

## [1.4.25] — 2026-11-29

### Added
- **58mm / 80mm Thermal Printer, Roll PDF (Print & Save), and Receipt Sharing (`lib/src/features/printing/`)**:
  - Added `ThermalPrinterConfig`, `ReceiptLineItem`, and minimal `ThermalReceiptData` models in `lib/src/features/printing/domain/thermal_printer_config.dart`, persisted via `PrinterSettingsNotifier` (`lib/src/features/printing/data/printer_settings_notifier.dart`).
  - Added `ThermalReceiptService` (`lib/src/features/printing/services/thermal_receipt_service.dart`) with smart zero-fluff receipt builders (`buildShagunReceipt`, `buildExpenseReceipt`, `buildBorrowReceipt`, `buildEventSummaryReceipt`, `buildTestReceipt`), high-contrast monochrome PNG bitmap rendering (`384px` for 58mm / `576px` for 80mm) supporting Devanagari/Urdu/English/`₹`/QR, pure-Dart chunked `GS v 0` ESC/POS encoder (`encodeEscPosRaster`), 58mm/80mm Roll PDF generation, Bluetooth thermal printing via `print_bluetooth_thermal`, system `Print PDF` (`Printing.layoutPdf`), native `Save PDF` (`FilePicker.platform.saveFile`), and `Share Image` / `Share PDF` (`Share.shareXFiles`).
  - Added `ThermalPrintSheet` (`lib/src/features/printing/presentation/thermal_print_sheet.dart`) and `PrinterSettingsPage` (`lib/src/features/printing/presentation/printer_settings_page.dart`) with Bluetooth paired printer picker, paper width toggle, optional greeting/footer, QR/running-balance/auto-print toggles, and Test Print.
  - Integrated Print buttons into `EntryDetailScreen`, `AddEntryScreen` (optional auto-print + rapid-entry SnackBar action), `BudgetHubScreen` (event summary slip), `budget_sheets.dart` (vendor & borrowed slips), and `PreferencesSettingsPage` (`settings_subpages.dart`), plus Bluetooth permissions in `android/app/src/main/AndroidManifest.xml` and `print_bluetooth_thermal` in `pubspec.yaml`.
  - Added unit & widget tests in `test/unit/thermal_receipt_test.dart`.

---

## [1.4.24] — 2026-11-29

### Added & Changed
- **Unified Archive & Data Recovery Hub (`ArchiveHubScreen`, `/archive` via `More`)**:
  - Upgraded database schema to **v12** in `lib/src/data/database/migrations/schema_migrations.dart` adding idempotent `archived_at` soft-delete columns for `reminders`, `event_budget_expenses`, and `event_fund_arrangements`.
  - Switched UI deletes across Events (`EventDetailScreen`, `EventsListScreen`), People (`PersonDetailScreen`, `PeopleListScreen`), Reminders (`RemindersDao`), and Budget / Borrowed funds (`BudgetRepository`) to soft-archive so deleted records and attached proof photos are safely preserved until explicit permanent deletion inside Archive.
  - Added reactive archive streams, restore methods, and permanent-delete methods across `EntriesDao`/`EntriesRepository`, `FamiliesDao`/`FamiliesRepository`, `RemindersDao`, and `BudgetRepository` (including smart linked `Person`/`Event` recovery when restoring an entry, and automatic category spending recalculation).
  - Built `ArchiveHubScreen` (`lib/src/features/archive/presentation/archive_hub_screen.dart`) with live category count filter chips, search, 1-tap Recover, confirmation-guarded Delete Forever, and long-press multi-select bulk actions; wired live total count tile into `MoreScreen`.
- **Relative Bulk Share & Entry/Passbook Sharing**:
  - Added `ProfileShareActions.showBulkRelativesShareSheet` (`lib/src/shared/widgets/profile_share_actions.dart`) and updated `PeopleListScreen` multi-select toolbar with Select All and Share sheet options (`Contacts List Text`, `Shagun Summary Text`, `Export vCard .vcf`, `Export CSV`).
  - Added 1-tap transaction summary Share in `EntryDetailScreen` and `Passbook PDF` share option in `PersonDetailScreen`.
- **Tests**:
  - Added `test/unit/archive_recovery_test.dart` covering v12 soft-delete/restore/permanent-delete across all 6 entity categories, `ArchiveHubScreen`, and `showBulkRelativesShareSheet`.

---

## [1.4.23] — 2026-11-29

### Changed & Improved
- **Scope-Aware Relative Event vs Our Family Event UX (`EventDetailScreen`, `EventsListScreen`, `AddEventScreen`)**:
  - Split `EventDetailScreen` cleanly by `EventScope`: **Our Family Events** retain all 8 full organizer tabs (`Overview`, `Functions`, `People`, `Guests`, `Tasks`, `Budget`, `Notes`, `Reminders`) and vendor/checklist cards, while **Relative Events** now present a focused 4-tab attendee & shagun mode (`Overview`, `Shagun & Gifts`, `Functions`, `Notes & Alerts`).
  - Removed organizer clutter (`+ Guests`, `+ Tasks`, `Checklist`, `Invitations`, vendor/halwai budget categories, `BudgetHubScreen` links, and invite sharing actions) from Relative Event screens.
  - Added prominent `+ Give Shagun / Gift` CTA, `Shagun Given` vs `Planned Shagun` summary cards, and interactive Host Relative `Reciprocal History` (`personHistoryStatsProvider`) directly on Relative Event Overview & Shagun tabs.
  - Updated `EventsListScreen` Relative Event cards to hide task checklists and expose a direct 1-tap `+ Shagun` entry action; collapsed Sub-Events presets by default on `AddEventScreen` when `EventScope.relative` is selected.
  - Removed unused `package:characters` import in `event_detail_screen.dart` and added widget tests in `test/unit/event_scope_ui_test.dart`.

---

## [1.4.22] — 2026-11-29

### Changed & Polished
- **App-Wide Short Labels & Guide Text Cleanup**:
  - Shortened Home quick-action and summary header keys (`reports` -> `Reports` / `रिपोर्ट`, `upcomingEvents` -> `Events` / `आयोजन`, `upcomingReminders` -> `Reminders` / `यादें`) in `lib/src/core/localization/app_localizations.dart` so dashboard tiles never wrap awkwardly or truncate with ellipses.
  - Shortened verbose helper hints, placeholder strings, empty-state messages, search hints, and section titles across Ledger, Events, People, Entries, Contacts Import (`ContactImportSheet`), Duplicate Review (`DuplicateReviewDialog`), Budget (`BudgetHubScreen`), Reports (`ReportsScreen`, `VyavahaarYearHeatmap`), QR Share Sheets (`EventQrSheet`, `VyavahaarQrShareSheet`), and Onboarding (`OnboardingScreen`).
  - Removed redundant headline subtitles and bulky explanatory/privacy guide boxes from `MoreScreen`, `SettingsScreen`, `SettingsSubPages` (`AppearanceSettingsPage`, `PreferencesSettingsPage`, `DataBackupSettingsPage`, `AboutVyavahaarPage`), `ThemeGalleryScreen`, `ReportsScreen`, and `BudgetHubScreen` for a cleaner, scannable UI.

---

## [1.4.21] — 2026-11-29

### Changed & Fixed
- **Budget & Kharch Planner UI/UX Overhaul (`BudgetHubScreen`, `AppLocalizations`)**:
  - Redesigned `_BudgetHeroSummaryCard` in `lib/src/features/budget/presentation/budget_hub_screen.dart` with active event scope label, inline `Set Budget` action pill when `plannedBudgetPaise == 0`, smart utilization/committed deal badge, Paid vs Remaining/Over-by progress captions, frosted 3-column summary tray with vertical dividers (`Total Paid`, `Vendor Balance`, `Return Balance`), and isolated ledger badge.
  - Replaced horizontally scrolling/clipping tab pills in `_BudgetTabBar` with a 4-equal-column segmented icon-and-label bar using `Expanded` + `FittedBox`, eliminating right-edge tab clipping (`Borrowe...`) across narrow mobile screens and localized Hindi/Urdu labels.
  - Upgraded `_OverviewTab` with non-duplicative quick-due action tiles (`Pending to Vendors`, `Borrowed to Return`), green repayment progress bar inside Borrowed overview, interactive category empty-state CTAs, color-coded category progress bars, and `Recent Expenses` preview list.
  - Replaced form/filter labels reused as card captions (`Amount Taken (₹) *`, `Total Deal (₹ Optional)`, `Pending Only`, `Add Borrowed Help`) with dedicated concise display keys in `lib/src/core/localization/app_localizations.dart` (`budgetShortTakenLabel`, `budgetShortDealLabel`, `budgetShortAddBorrowBtn`, `budgetActiveCountSuffix`, `budgetUsedLabel`, `budgetOverByLabel`, `budgetSetupBtn`, `budgetQuickVendorDueTitle`, `budgetQuickBorrowDueTitle`, `budgetRecentExpensesLabel`, and contextual empty-state hints).
  - Elevated bottom quick-entry actions into an opaque pill dock (`ExpressTone.filled` primary `Add Expense` + `ExpressTone.tonal` secondary `Add Borrowed`) with extra `ListView` bottom clearance so scrolled cards never bleed behind floating buttons.
  - Added widget tests in `test/unit/budget_hub_screen_test.dart`.

---

## [1.4.20] — 2026-11-28

### Fixed
- **System Status Bar Icon Contrast Across Hero & AppBar Screens (`AppTheme`, `DashboardScreen`, `SplashScreen`, `EventQrScannerScreen`)**:
  - Enabled `SystemUiMode.edgeToEdge` in `lib/src/app/bootstrap.dart` and added dynamic `AppTheme.overlayStyleFor(topBackground, bottomBackground)` in `lib/src/app/theme/app_theme.dart` using `ThemeData.estimateBrightnessForColor`.
  - Applied dynamic `systemOverlayStyle` inside `AppTheme.appBarTheme`, baseline `AnnotatedRegion<SystemUiOverlayStyle>` in `lib/src/app/app.dart`, and dark-hero-aware `AnnotatedRegion` in `DashboardScreen`, `SplashScreen`, and `EventQrScannerScreen` so status bar clock/battery/network icons automatically render crisp white over dark hero headers and dark over light AppBars across all 25 palettes.

---

## [1.4.19] — 2026-11-28

### Added
- **Streak-Style Advanced Reports & Visual Analytics Hub (`ReportsScreen`, `/reports` via `More`)**:
  - Added `VyavahaarStats` analytics computation engine (`lib/src/features/reports/data/vyavahaar_stats.dart`) with single-pass isolated Mila/Diya aggregation, scope filters (`All`, `Mila`, `Diya`, `Cash`, `Gifts`), event selector filter, year / all-time switcher, hero period ratios (`This Month`, `Quarter`, `Selected Year`, `All Time`), top relatives & top events rankings, monthly/weekday series, and 52-week heatmap counts.
  - Added Streak-inspired Express stat primitives (`lib/src/features/reports/presentation/widgets/express_stat_widgets.dart`): `ExpressPillTabs` (spring wobbling pill tab switcher), `ExpressWaveRing` (animated sinusoidal hero ring), `ExpressYearNavigator`, `ExpressBlobShape` / `ExpressBlob`, `ExpressStatTile`, `ExpressStatRow`, `ExpressStatPanel`, `ExpressLevelBar`, and `ExpressRankingList`.
  - Added interactive data visualization widgets (`lib/src/features/reports/presentation/widgets/report_charts.dart`): `VyavahaarYearHeatmap` (52-week calendar activity grid with day-tap totals), `VyavahaarMonthlyTrendChart` (`fl_chart` dual-line Mila vs Diya curves with gradient area fill and touch tooltips), `VyavahaarInteractiveDonut` (animated tap-to-explode donut breakdown for Event Types and Payment Modes), and `VyavahaarWeekdayBars` (`fl_chart` weekday activity bars).
  - Added `ShareReportSummaryCard` (`lib/src/features/reports/presentation/widgets/share_report_card.dart`) rendering a high-DPI shareable summary PNG card via `RepaintBoundary` and `share_plus`.
  - Extended `PdfService` (`lib/src/features/reports/services/pdf_service.dart`) with `generateEventSummaryPdf` and shared `_loadFonts()` helper; wired filtered PDF & CSV exports in `ReportsScreen` (`lib/src/features/reports/presentation/reports_screen.dart`).
  - Updated `MoreScreen` (`lib/src/features/more/presentation/more_screen.dart`), `app_localizations.dart`, and added comprehensive unit tests in `test/unit/vyavahaar_stats_test.dart`.
  - Eliminated all legacy hardcoded color literals in `reports_screen.dart` in favor of `AppSemanticColors`.

---

## [1.4.18] — 2026-11-26

### Added
- **Offline Event QR Code Invitation & Header Scanner**:
  - Added `EventQrService` (`lib/src/core/services/event_qr_service.dart`) encoding events (title, type, date, venue, city, host family/person, notes, and up to 8 ceremony sub-functions) into compact offline JSON payloads and validating scanned QR data.
  - Added `EventQrSheet` (`lib/src/features/events/presentation/widgets/event_qr_sheet.dart`) rendering a theme-adaptive QR invitation card via `qr_flutter` with high-DPI PNG image capture and native sharing via `share_plus`.
  - Auto-opens QR invitation sheet immediately after saving a new event in `AddEventScreen` (`lib/src/features/events/presentation/add_event_screen.dart`), and added 1-tap QR view/share buttons in `EventDetailScreen` (`lib/src/features/events/presentation/event_detail_screen.dart`) AppBar and menu.
  - Added `EventQrScannerScreen` (`lib/src/features/events/presentation/event_qr_scanner_screen.dart`) using `mobile_scanner` (live camera scan, torch toggle, camera switch, plus gallery QR image analysis via `file_picker`), duplicate detection, scope selection (`EventScope.relative` / `EventScope.ownFamily`), editable host name preview modal, and 1-tap save to local database.
  - Added Header Scanner icon (`Icons.qr_code_scanner_rounded`) in `DashboardScreen` hero header (`lib/src/features/dashboard/presentation/dashboard_screen.dart`) and `EventsListScreen` AppBar (`lib/src/features/events/presentation/events_list_screen.dart`) wired to `/scan-event` in `app_router.dart`.
  - Added `CAMERA` permission in `android/app/src/main/AndroidManifest.xml`, localization keys in `app_localizations.dart`, and unit tests in `test/unit/event_qr_service_test.dart`.

### Fixed
- **Database Extended Schema Self-Healing (`AppDatabase`, `PeopleDao`)**:
  - Enforced unconditional idempotent `SchemaMigrations.ensureAllTablesAndColumns` during `beforeOpen` in `lib/src/data/database/app_database.dart` and added automatic schema-repair retry in `PeopleDao.saveExtendedPerson` (`lib/src/data/database/daos/people_dao.dart`) to guard against missing `people` extended columns on upgraded databases.

---

## [1.4.17] — 2026-11-26

### Added
- **2-Type Event System (`Own Family` vs `Relative / Invited Events`, Schema v9)**:
  - Added `EventScope` (`ownFamily`, `relative`) enum in `lib/src/domain/enums/transaction_enums.dart` and fields `eventScope`, `hostPersonId`, `hostPersonName`, `attendingFamilyNote` to `Event` entity in `lib/src/domain/entities/entities.dart`.
  - Upgraded `AddEventScreen` (`lib/src/features/events/presentation/add_event_screen.dart`) with a 2-type Event Scope selector (`अपना परिवार` vs `रिश्तेदार का आयोजन`), searchable Host Relative picker modal linked to People Directory (`+ नया रिश्तेदार`), Family Members Attending chip selector from `FamilyProfile`, Village/City, Planned Shagun/Budget, and Priority chips.
  - Upgraded `EventsListScreen` (`lib/src/features/events/presentation/events_list_screen.dart`) with a 3-segment Scope Switcher (`सभी`, `अपना परिवार`, `रिश्तेदार का आयोजन`) with live counts, Host/Attending metadata badges, upcoming event countdown pills, single-pass live `Mila`/`Diya` aggregation totals from recorded ledger entries, and 1-tap `+ शगुन` entry shortcuts pre-filling `eventId` and `hostPersonId`.
  - Upgraded `EventDetailScreen` (`lib/src/features/events/presentation/event_detail_screen.dart`):
    - **Overview Command Center**: Added live Budget & Spent progress card and 4 tappable KPI cards (`चेकलिस्ट`, `मेहमान व निमंत्रण`, `कुल मिला`, `कुल दिया / खर्च`) jumping directly to their tabs, plus Event Scope & Quick Shagun Strip Card and full Scope/Host editing in `_showFullEditEventDialog`.
    - **Guests & Invitations Command Center (`_buildGuestsTab`)**: Added 4-stat summary + progress bar (`कुल परिवार`, `निमंत्रण गया`, `निमंत्रण बाकी`, `कुल सदस्य`), **Import from People Directory** multi-select modal (`रिश्तेदारों से जोड़ें`), status filters (`सभी`, `निमंत्रण गया`, `बाकी है`, `आएंगे`, `नहीं आएंगे`), search, 1-tap Invite Sent/Pending toggle, quick RSVP menu, personalized invite copy, and sent-vs-pending guest list export.
    - **A-to-Z Budget, Category Expenses & Payee Breakdown (`_buildBudgetAndLedgerTab`)**: Added Budget vs Spent vs Remaining overview, preset category pills (`टेंट व सजावट`, `खान-पान / हलवाई`, etc.), vendor/payee tracking boxes (`कहाँ / किसको`), 1-tap incremental `+ खर्चा जोड़ें` modal (optionally auto-recording linked `Diya` ledger transactions), and payee-wise expense aggregation (`किसको / कहाँ कितना दिया`).
  - Added localized strings (`ownFamilyEvent`, `relativeEvent`, `selectHostRelative`, `whoWillAttend`, `entireFamily`, etc.) across English, Hindi, and Urdu in `lib/src/core/localization/app_localizations.dart`.
  - Added `test/unit/events_migration_test.dart` covering Own Family & Relative creation, `archived_at = NULL`, `ON CONFLICT` updates preserving sub-entities & linked entries, null FK guests/participants, and Schema v9 migration repair.

### Fixed
- **Events Not Saving / Appearing Bug (`EventsDao.insertExtendedEventRow`)**:
  - Fixed critical root cause where `event.archivedAt == null` wrote empty string `''` into SQLite `archived_at`, causing `watchActiveEvents()` (`WHERE archived_at IS NULL`) to exclude newly created events.
  - Added SQLite Schema v9 migration (`lib/src/data/database/migrations/schema_migrations.dart`) repairing legacy `archived_at = ''` rows to `NULL` across `events`, `people`, and `entries`, and adding `event_scope`, `host_person_id`, `host_person_name`, `attending_family_note` columns and indexes (`idx_events_scope`, `idx_events_host`).
  - Replaced destructive `INSERT OR REPLACE INTO events` with `ON CONFLICT(id) DO UPDATE SET ...` so updating an event preserves all child sub-tables (`event_functions`, `event_guests`, `event_tasks`, etc.) and linked ledger entries.
  - Fixed `insertParticipant` and `insertGuest` to bind SQL `NULL` instead of empty string `''` for nullable foreign keys (`person_id`, `family_id`) under `PRAGMA foreign_keys = ON`.
  - Added `updates: {events}` to all `EventsDao` sub-entity mutations for instant reactive UI refreshes and wrapped `DriftEventsRepository.createEvent` in a database transaction.
  - Fixed `AppBar` `more_vert` action icon contrast (`Colors.white` -> `textPrimary`) in `EventDetailScreen` and prevented controller leaks on dialog dismiss.

---

## [1.4.16] — 2026-11-26

### Added
- **`AppSemanticColors` ThemeExtension (`lib/src/core/theme/app_semantic_colors.dart`)**:
  - Dynamically derives hero gradients, highlights, overlapping card tints, Mila/Diya semantic containers, gift/cash split accents, and shadow tokens from any active `ThemePalette`.
  - Registered inside `AppTheme.fromPalette` with full `lerp` transition support across all 25 light & dark curated palettes.
- **Professional Hero + Bento Home Dashboard (`lib/src/features/dashboard/presentation/dashboard_screen.dart`)**:
  - Theme-adaptive curved hero banner with framed `AppSymbol`, title/tagline, live pending reminder notification bell badge, and settings trigger.
  - Floating overlapping Family Profile banner (`हमारा परिवार`, location/subtitle, live member count, quick view/setup CTA).
  - Side-by-side gradient Mila/Diya hero metric cards with vibrant icon badge, mini trend bars, quick `+` logging trigger, and tinted footer bar.
  - Live Cash vs Gifts (`नकद` & `उपहार`) breakdown strip aggregated from recorded entries.
  - 5-tile Quick Actions card (Entry, Event, People, Reports, Backup) and responsive side-by-side Bento cards for Upcoming Events (`आगामी आयोजन`) & Upcoming Reminders (`आगामी यादें`).
  - Enhanced Recent Transactions card (`हाल के व्यवहार`) with directional pills, relative dates, and cash/gift indicators.

### Changed
- **Bottom Footer Tab Bar Upgrade (`More` / `अधिक` Tab)**:
  - Replaced the 5th bottom navigation tab ("Settings") with a dedicated **"More"** (`अधिक` / `•••`) tab routed to `/more` (`lib/src/features/more/presentation/more_screen.dart`).
  - Added theme-adaptive `MoreScreen` hub providing 1-tap access to Family Profile, Reports & Exports, Reminders (with live pending badge), Theme Gallery, Language Selector, App Tour, Quick Shortcuts, and Full-Screen Settings (`/settings`).
  - Moved `/settings` to a full-screen subroute accessible from the Home Hero gear icon and the More hub.
- **Zero-Hardcoded-Color Compliance**:
  - Eliminated all hardcoded hex/static color literals from `DashboardScreen` and `FloatingPillTabBar`, binding every visual token strictly to `AppSemanticColors` and `ThemeData`.
- **Localized Dashboard Labels (`lib/src/core/localization/app_localizations.dart`)**:
  - Added multilingual English, Hindi, and Urdu strings for all new Home Dashboard sections and countdown labels.

### Fixed
- **People & Contact Import SQLite Schema + UI Stability Fixes (`Schema v8`)**:
  - **Resolved `table people has no column named first_name` Crash**: Bumped `SchemaMigrations.currentSchemaVersion` to `8`, ensured `migrate(from < 8)` runs `ensureAllTablesAndColumns`, and added a `<1ms` schema integrity verification (`_hasMissingExtendedSchema`) in `AppDatabase.beforeOpen` so legacy/restored databases self-heal automatically.
  - **Safe SQLite UPSERT (`PeopleDao.saveExtendedPerson`)**: Replaced `INSERT OR REPLACE INTO people` (which triggered `DELETE` and could fail or cascade on foreign-key-referenced transactions) with `ON CONFLICT(id) DO UPDATE SET ...`, added `updates: {people}` for instant Drift stream updates, and deduplicated secondary phones/emails using deterministic indexed IDs.
  - **`AddPersonScreen` & `ContactImportSheet` Robustness**: Preserved full imported `ContactDraft` properties (`firstName`, `lastName`, `emails`, `secondaryPhones`, `company`, `occupation`, `city`, `state`, `pinCode`), eliminated `setState` in `initState`, disposed dialog controllers cleanly, wrapped all async contact import/merge operations in `try/catch`, and guarded family dropdown values against deleted IDs.
  - **`PeopleListScreen` & `PersonDetailScreen` Hardening**: Replaced overflowing metadata/action `Row`s with responsive `Wrap` layouts, supported `TransactionDirection.mila`/`diya` aliases in totals, enabled clearing nullable fields during person edit, and added `test/unit/people_migration_test.dart`.

---

## [1.4.15] — 2026-11-25

### Added
- **Pro-Level Relative & People Management Architecture**:
  - **Live Financial Ledger Snapshot on Relative Cards**:
    - Aggregates person-wise transactions from ledger streams in real-time.
    - Displays total received (`मिला: ₹...`, Emerald Green) and total given (`दिया: ₹...`, Diya Red) with transaction count badge directly on each relative card.
  - **Pro Smart Multi-Sorting**:
    - Sort relatives by: Alphabetical Name (`A-Z`), Most Transactions (`सर्वाधिक लेन-देन`), Highest Received (`सर्वाधिक मिला`), Highest Given (`सर्वाधिक दिया`), and Recently Added (`हाल ही में जोड़े गए`).
  - **Pro Dynamic Filters**:
    - Smart filter chips: All (`सारे`), Active Ledger (`सक्रिय लेन-देन` with past exchanges), Zero Transactions (`बिना लेन-देन`), Phone Contacts (`फ़ोन से आयातित`), and Manual Entries (`मैन्युअल प्रविष्टि`).
  - **One-Tap Direct Transaction Actions**:
    - Integrated direct `+ व्यवहार जोड़ें` shortcut popup (`+ मिला दर्ज करें` / `+ दिया दर्ज करें`) on every card in the relative directory.
    - Added dual tactile primary action buttons (`+ मिला दर्ज करें` and `+ दिया दर्ज करें`) inside `PersonDetailScreen` ledger passbook section.
    - Pre-selects relative and direction instantly without navigation overhead.

### Changed
- **Modern Minimalist Header Redesign (Streak / Apple Level Polish)**:
  - **Global `AppBarTheme` Overhaul**:
    - Migrated app bar backgrounds across the application from dark navy (`theme.colorScheme.secondary`) to clean surface/white (`palette.surface`).
    - Title text styled with high-contrast `palette.textPrimary`, bold font weight (800), and crisp tracking (-0.2).
    - Applied subtle 1px hairline bottom divider (`palette.cardBorder.withValues(alpha: 0.6)`) and zero elevation for modern flush layout.
  - **Home Dashboard Header Modernization**:
    - Replaced heavy dark navy container and 20px rounded corners with clean flush surface header.
    - Added subtle brand-tinted logo container (`primaryAccent.withValues(alpha: 0.10)`) with `AppSymbol`.
    - Transformed live date indicator into a minimalist calendar capsule pill with calendar icon and high legibility.
    - Modernized tactile circular settings button matching search and filter controls.
  - **Unified Master Screen Headers**:
    - Connected `LedgerScreen`, `EventsListScreen`, and `PeopleListScreen` AppBars seamlessly with their respective search and filter containers, creating unified header blocks.
  - **Detail and Form Screens**:
    - Updated `AddEntryScreen`, `EntryDetailScreen`, `AddEventScreen`, `EventDetailScreen`, `AddPersonScreen`, `PersonDetailScreen`, `ReportsScreen`, `RemindersScreen`, and `LanguageSelectorScreen` with consistent light clean headers and dark crisp icons.
  - **Analyzer Parity**:
    - Eliminated all unused local variables and resolved `AppColors.gold` references. Verified with `flutter analyze` (0 issues).

### Added
- **Record Transaction Architecture Redesign (`AddEntryScreen`)**:
  - **Dedicated Mila vs Diya Workflows**:
    - Distinct entry routes (`/entry/new?direction=received`, `/entry/new?direction=given`) with dedicated color themes: Emerald Green (`#15803D`) for Received (मिला) and Diya Red (`#B91C1C`) for Given (दिया).
    - Top tactile hero switcher allowing instant tab toggling between Mila and Diya.
  - **Dedicated Dual Action Buttons on Dashboard & Ledger**:
    - **+ मिला** (Emerald Green) and **+ दिया** (Diya Red) dedicated action buttons on both Home (`DashboardScreen`) and Bahi Khata (`LedgerScreen`), fulfilling explicit separate button workflows.
  - **100% People-Page Parity for Inline Relative Creation**:
    - "+ नया रिश्तेदार जोड़ें (विस्तृत फॉर्म)" opens the complete `AddPersonScreen` form (phone book contact import, phone numbers, WhatsApp, village/city/address, relationship chips, notes, family group).
    - Returning created `Person` entity automatically selects the new relative into the transaction entry without navigation friction.
  - **Inline Event Creation with Auto-Selection**:
    - "+ नया कार्यक्रम बनाएं" button launches `AddEventScreen` directly inline, creating and immediately auto-selecting the ceremony.
  - **Reciprocal Past Exchange History Peek**:
    - Asynchronous query displaying past reciprocal transactions with the selected relative (*"इन्होंने हमें पूर्व में दिया था: ₹..."* or *"पहला व्यवहार"*).
  - **Rapid Entry / Munshi Mode for Received (मिला)**:
    - "दर्ज करें और अगला जोड़ें" (`saveAndAddNext`) button saves current entry and immediately clears person/amount while keeping event, date, and receiver intact for continuous fast guest logging.
  - **Specialized Fields per Transaction Direction**:
    - Given: Payment Mode (Cash, UPI/Online, Gift only), Handed Over By tracking, and Recorded vs Planned status.
    - Received: Received By tracking, and polite cultural WhatsApp thank-you slip generator.
  - **Multilingual ARB & Localization Parity**:
    - Complete key parity across `app_en.arb`, `app_hi.arb`, and `app_ur.arb` with zero hardcoding and zero emojis.

---

## [1.4.13] — 2026-11-23

### Added
- **Native Multi-Platform Runners Tracked Directly in Repository**:
  - **Android Platform (`android/`)**:
    - Complete native Android project written in **Kotlin** with Gradle Kotlin DSL (`build.gradle.kts`).
    - Configured package namespace `com.procsctools.vyavahaar`, compileSdk 36, targetSdk 35, and minSdk 21.
    - Zero-network offline manifest hardening stripping `INTERNET` and `ACCESS_NETWORK_STATE`.
    - Integrated native Kotlin components (`MainActivity.kt`, widgets, bridges, and storage helpers).
  - **Apple iOS & macOS Platform Projects (`ios/`, `macos/`)**:
    - Complete native Apple runner projects configured with **Swift** (`AppDelegate.swift`, `MainFlutterWindow.swift`).
    - Xcode project definitions, configurations, entitlements, and Podfile specifications matching bundle identifier `com.procsctools.vyavahaar`.
  - **GitHub Linguist Multi-Language Breakdown Parity**:
    - Matches InlitX/streak repository structure: **Dart** (~70%), **Kotlin** (~21%), **Swift** (~4%), **C++** (~3%), **CMake** (~1%), and **Inno Setup** (~0.1%).
  - **CI Workflow Optimization**:
    - Updated `.github/workflows/build-apk.yml` to preserve and build against the committed repository `android/` project rather than recreating it on the fly.

---

## [1.4.12] — 2026-11-23

### Added
- **Dual-Primary Typography Architecture (Poppins & Figtree)**:
  - Bundled authentic **Poppins** font family (`assets/fonts/Poppins-*.ttf`, weights 400 to 800) designed by Indian Type Foundry (ITF) for authentic Devanagari ligature shaping.
  - Bundled **Figtree** font family (`assets/fonts/Figtree-*.ttf`, weights 300 to 900) directly matched from the InlitX/streak aesthetic for geometric sans-serif Latin typography.
  - Wired dynamic, locale-aware font resolution via `AppTheme.fromPalette(palette, locale: activeLocale)` and `ExpressType.theme(onSurface, locale: locale)` with fallback chain `['Poppins', 'Figtree', 'NotoSansDevanagari', 'sans-serif']`.
  - Registered all font weights in `pubspec.yaml`.

### Refactored
- **Complete Elimination of Hard-Coded Strings Across UI Screens**:
  - Replaced hard-coded strings across all screens (`AddEntryScreen`, `AddPersonScreen`, `AddEventScreen`, `OnboardingScreen`, `PeopleListScreen`, `ThemeGalleryScreen`, `ReportsScreen`, `ShortcutsSheet`, `EmptyDetailPane`, and detail screens tooltips).
  - Expanded `AppLocalizations` with type-safe getters and helper collections:
    - `quickTags`: Cultural occasion chips (विवाह शगुन, भात, दिखावा, गृह प्रवेश, etc.).
    - `quickGiftSuggestions`: Common physical gifts (सोने की अंगूठी, चांदी का सिक्का, कपड़े, बर्तन, etc.).
    - `quickRelations`: Traditional kinship chips (मामा, चाचा, ताऊ, बुआ, मौसी, etc.).
    - `quickCustomEvents`: Ceremonies (जन्मदिन, नामकरण, जनेऊ, छठी, गोद भराई, etc.).
    - `unitOptions` & `defaultUnit`: Physical gift units (संख्या, ग्राम, तोला, पीस, आदि).
    - `desktopShortcutsHint`, `shortcutGuide`, `themeGalleryDescription`, `noFamilyMembersYet`, etc.
  - Achieved 100% key parity across `app_en.arb`, `app_hi.arb`, and `app_ur.arb` verified by automated test suites.

---

## [1.4.11] — 2026-11-23

### Fixed
- **Resolved Android 'App not installed' Error (`INSTALL_PARSE_FAILED_NO_CERTIFICATES` & Update Incompatibility)**:
  - **Automated Keystore Generation**: Configured `.github/workflows/build-apk.yml` to automatically generate an RSA-2048 signing keystore and `android/key.properties` during CI.
  - **Dual Scheme v1 + v2 Signing**: Patched `scripts/configure-android-sdk.py` to inject `v1SigningEnabled true` and `v2SigningEnabled true` into `signingConfigs.release`, with safe fallback to debug certificates if keys are missing.
  - **Automated Signature Verification**: Added CI post-build step executing `jarsigner -verify` on both release and debug APKs, actively signing any unsigned release artifact before distribution.
  - **Package Identifier Unification**: Harmonized `--org com.procsctools` in workflow and `scripts/configure-android-sdk.py` (`applicationId = "com.procsctools.vyavahaar"`).
  - **Installation Guidance**: Added comprehensive bilingual installation and signature conflict troubleshooting notes to GitHub Release bodies.

---

## [1.4.10] — 2026-11-22

### Changed
- **Application Package Identifier Alignment (`com.procsctools.vyavahaar`)**:
  - Aligned global package identifier, application ID, and namespace across all platforms to `com.procsctools.vyavahaar`:
    - **Android Build & CI**: Configured `.github/workflows/build-apk.yml` with `--org com.procsctools` and `scripts/configure-android-sdk.py` to enforce `applicationId = "com.procsctools.vyavahaar"` and `namespace = "com.procsctools.vyavahaar"`.
    - **SQLite Dynamic Native Loader**: Added primary extraction paths for `/data/data/com.procsctools.vyavahaar/lib/libsqlite3.so` in `lib/src/data/database/sqlite_loader.dart`.
    - **Windows x64 Desktop**: Updated Inno Setup installer `windows/installer.iss` with `AppUserModelID: "com.procsctools.vyavahaar"`.
    - **Linux GTK+ Desktop**: Updated `linux/CMakeLists.txt` (`APPLICATION_ID`), XDG specification `linux/com.procsctools.vyavahaar.desktop`, and `linux/package.sh`.
    - **Documentation**: Updated `docs/PRIVACY_POLICY.md`, `docs/ROADMAP.md`, `docs/ARCHITECTURE.md`, `docs/ANDROID_BUILD_RELEASE.md`, and `docs/PLATFORM_RELEASE.md`.

---

## [1.4.9] — 2026-11-22

### Added
- **Native Android Platform Project (`android/`)**:
  - Full Flutter Android platform runner configured under `android/`:
    - `namespace = "com.vyavahaar.app"` and `applicationId = "com.vyavahaar.app"`.
    - Android 15 ready: `compileSdk = 35`, `targetSdk = 35`, `minSdk = 26`, Java 11 with core library desugaring.
    - `MainActivity.kt` extending `FlutterFragmentActivity` with `vyavahaar/security` MethodChannel for toggling `FLAG_SECURE` privacy mode.
    - Zero-network manifest hardening: explicitly strips `INTERNET` and `ACCESS_NETWORK_STATE` permissions via `tools:node="remove"`.
    - Cleaned launcher colors, Deep Navy `#1F3352` cold-start splash drawable, and local backup/extraction rules.
- **Form Action Migration to ExpressButton**:
  - Fully migrated save action buttons in `AddEntryScreen`, `AddPersonScreen`, and `AddEventScreen` to `ExpressButton` (`filled` tone with tactile squish, morphing squircle radii, and loading states).
- **Responsive Desktop Dual-Pane Master-Detail View**:
  - Activated responsive dual-pane split view (`splitWidth = 900.0`, `paneWidth = 440.0`) for `LedgerScreen`, `PeopleListScreen`, and `EventsListScreen`.
  - Added tactile active selection indicator on master list cards (highlighted `2.0dp` accent border, elevated tone, and spring squish).
  - Implemented `EmptyDetailPane` (`lib/src/shared/widgets/empty_detail_pane.dart`) with official brand watermark, Devanagari labels, and hardware shortcut cheat sheet.

## [1.4.8] — 2026-11-22

### Added
- **Native PC Desktop Dual-Pane (Split-View) Architecture**:
  - Implemented responsive dual-pane master-detail interface on PC Desktop (`isWideLayout` / `splitWidth >= 900dp`):
    - **Ledger Master-Detail (`LedgerScreen`)**: Left pane (440dp width) with search, direction tabs, filters, and transaction cards. Right pane embeds `EntryDetailScreen` with live transaction breakdown or `EmptyDetailPane` placeholder when no transaction is selected.
    - **People & Family Master-Detail (`PeopleListScreen`)**: Left pane displays relatives and families directory. Right pane embeds `PersonDetailScreen` with balance passbook or `EmptyDetailPane`.
    - **Events Master-Detail (`EventsListScreen`)**: Left pane displays celebration ceremonies. Right pane embeds `EventDetailScreen` with ceremony totals and timeline or `EmptyDetailPane`.
  - Added tactile active selection indicator on master list cards (highlighted accent border, elevated tone, and spring squish).
  - Implemented `EmptyDetailPane` (`lib/src/shared/widgets/empty_detail_pane.dart`) with official brand lockup, keyboard shortcuts hint pill, and CTA button.
  - Added `showBackButton` and `onClose` callback parameters to `EntryDetailScreen`, `PersonDetailScreen`, and `EventDetailScreen` to support seamless embedding and closing in desktop panes.
- **Cross-Platform Package Alignment & Linux / Windows Distribution Cleanup**:
  - Aligned desktop application IDs to official standard `com.vyavahaar.app` across `linux/CMakeLists.txt`, `windows/installer.iss`, and Linux XDG desktop entry `linux/com.vyavahaar.app.desktop`.
  - Updated `linux/package.sh` AppImage packaging script to build `Vyavahaar-x86_64.AppImage`.
  - Configured `scripts/configure-android-sdk.py` to guarantee `namespace = "com.vyavahaar.app"` and `applicationId = "com.vyavahaar.app"`.
- **Google Play Store Data Safety & Privacy Policy Compliance**:
  - Published comprehensive offline-first `docs/PRIVACY_POLICY.md` detailing 100% offline zero-collection policy, permissions audit, AES-256-GCM encryption, COPPA and India DPDP Act 2023 compliance.
  - Aligned `docs/ROADMAP.md` and `docs/PLATFORM_RELEASE.md` to SQLite schema v4 and backup envelope v4.

---

## [1.4.7] — 2026-11-22

### Added
- **InlitX/streak Redesign of 'Add Entry' Screen (नया व्यवहार दर्ज करें)**:
  - **Tactile Mila / Diya Switcher**: Smooth spring animation with positive emerald and terracotta glow, icons, and cultural guidance subtitles.
  - **Searchable Relative Picker Sheet**: Interactive modal bottom sheet with search-as-you-type, avatar badges, and relationship chips.
  - **Inline Quick Relative Creator**: `+ नया व्यक्ति जोड़ें` sheet directly inside the transaction form, instantly creating and selecting a relative without leaving the screen.
  - **Hero Rupee Amount Card with Words Preview**: Large ₹ typography and dynamic real-time amount in words (`CurrencyUtils.formatRupeesInWords`) in Hindi and English.
  - **Quick Shagun Denomination Chips**: Traditional Indian amounts (`₹101`, `₹251`, `₹501`, `₹1,100`, `₹2,100`, `₹5,100`, `₹11,000`) and quick increment pills (`+₹100`, `+₹500`, `+₹1000`).
  - **Tactile 3-Pill Transaction Type Selector**: Cash, Gift, and Cash & Gift modes with instant suggested gift chips (Gold ring, silver coin, clothes, utensils, sweets).
  - **Smart Date Presets**: 1-tap "आज" (Today), "कल" (Yesterday), and custom date picker.
  - **Ceremony Notes & Quick Tags**: 1-tap cultural tags (विवाह शगुन, भात / मायरा, दिखावा / टीका, गृह प्रवेश, मुंडन संस्कार, जन्मदिन).
  - **Zero Hardcoded Strings**: Full key parity across English, Hindi, and Urdu.

---

## [1.4.6] — 2026-11-22

### Added
- **Complete Family & Clan Management System (परिवार एवं कुल प्रबंधन प्रणाली)**:
  - Integrated full UI support for `Families` in `PeopleListScreen` via tab switcher (`लोग` vs `परिवार`).
  - Added "+ नया परिवार जोड़ें" dialog with name, description/village, and notes with reactive SQLite persistence.
  - Added family membership inspection sheet displaying all relatives belonging to a family.
  - Linked family association dropdown in `AddPersonScreen` ensuring every relative can be grouped by clan/family.
  - Added `activeFamiliesListProvider` reactive stream in `app_providers.dart`.
- **Comprehensive Visual Insights & Analytics in Reports (सांख्यिकी एवं विज़ुअल अंतर्दृष्टि)**:
  - Added financial overview cards (*Kul Mila* and *Kul Diya* with counts and strict non-netting).
  - Added Top Shagun Transactions cards displaying the highest received and given transactions.
  - Added Event-wise Activity breakdown showing transactional totals per ceremony.
- **Advanced Ledger Filter & Sorting System (बही उन्नत फ़िल्टर व सॉर्टिंग)**:
  - Integrated modal filter sheet with Event dropdown, Transaction Type chips (*Cash, Item, Both*), Status chips (*Recorded, Planned*), and 4 Sort options (*Newest, Oldest, Amount High-to-Low, Amount Low-to-High*).
  - Added active filter badge counter on filter icon and interactive dismissible filter tags row.
- **Full-Lifecycle Entity Editing & Management (संपूर्ण संपादन एवं प्रबंधन प्रणाली)**:
  - **Person Management (`PersonDetailScreen`)**:
    - Added "Edit Person" dialog allowing updates to Name, Relationship, Village/Address, Phone, Family association, and Notes with atomic SQLite persistence.
    - Added "Delete Person" with relational integrity guard: prevents deletion if recorded transactions exist, or safely soft-archives if clean.
    - Added dynamic family/clan badge displaying the relative's clan (*e.g. शर्मा परिवार*).
  - **Event Management (`EventDetailScreen`)**:
    - Added "Edit Event" dialog allowing updates to Event Title, Ceremony Type, Date (with picker), Venue, and Notes.
  - **Transaction Management (`EntryDetailScreen`)**:
    - Added "Edit Transaction" dialog allowing updates to Amount, Transaction Date, and Notes with atomic multi-item consistency.

---

## [1.4.5] — 2026-11-22

### Added
- **InlitX/streak UI/UX Buttons, Typography Scale & Motion**:
  - Implemented `ExpressButton` (`lib/src/shared/widgets/express_button.dart`):
    - Tones: `filled`, `tonal`, and `ghost`.
    - Dynamic tactile bouncy scale down to `0.94` on tap with `Express.fast` and spring bounce on release with `Express.bouncy`.
    - Morphing corner radius: rests at capsule shape (`height / 2`), morphing smoothly into rounded squircle (`14dp`) on press.
    - Compact (`40dp`) and regular (`52dp`) height modes.
  - Implemented `ExpressIconButton`: 40dp squircle tactile icon button with desktop hover state and spring squish.
  - Implemented `ExpressType` (`lib/src/core/theme/express_type.dart`):
    - Exact typography scale from InlitX/streak (display 57/45/36, headline 32/28/24, title 22/16/14, body 16/14/12, label 14/12/11).
    - Optimized for Noto Sans Devanagari and multilingual Indic scripts.
- **InlitX/streak PC Desktop Software Architecture**:
  - Implemented `responsive.dart` (`lib/src/core/utils/responsive.dart`):
    - Exact streak breakpoints (`phoneWidth = 560.0`, `railWidth = 640.0`, `splitWidth = 900.0`, `wideWidth = 1060.0`, `paneWidth = 480.0`).
    - Helper queries: `hasSideRail(context)`, `isWideLayout(context)`, `isCompactRail(context)`.
  - Implemented `ExpressNavRail` (`lib/src/shared/navigation/express_nav_rail.dart`):
    - Dedicated desktop side navigation rail with brand header, interactive mouse hover highlights, active squircle pills, and tooltips in compact mode.
    - Integrated seamlessly into GoRouter `ShellRoute`: automatically displays `ExpressNavRail` on PC desktop/tablet (`>=640dp`) and `FloatingPillTabBar` on mobile (<640dp).
  - Implemented Hardware Keyboard Shortcuts (`AppShortcuts` & `ShortcutsSheet`):
    - Global keyboard handler: `Ctrl+1..5` tab switching, `Ctrl+N` new transaction, `Ctrl+F` search, `Ctrl+,` settings, `F1` or `Ctrl+/` shortcuts modal, and `Esc` dismiss.
    - Installed at root in `lib/src/app/app.dart`.
- **Native PC Desktop Runners (Windows & Linux)**:
  - Added native Windows x64 C++ runner project (`windows/`):
    - `windows/runner/main.cpp` with single-instance mutex (`VyavahaarSingleInstance`).
    - Per-Monitor V2 DPI scaling manifest (`runner.exe.manifest`).
    - Windows Inno Setup installer script (`windows/installer.iss`) for standalone setup distribution.
  - Added native Linux GTK+ C++ runner project (`linux/`):
    - `linux/runner/main.cc` and `my_application.cc` with window state restoration and header bar.
    - Standard XDG Desktop specification: `linux/com.igjitendra.vyavahaar.desktop`.

---

## [1.4.4] — 2026-11-22

### Added
- **Official Brand Logo & Symbols System (`AppLogo`, `AppSymbol`)**:
  - Implemented `VyavahaarSymbolPainter`: pure Flutter resolution-independent vector rendering of the Open Ledger Bahi + Terracotta Checkmark symbol with zero external dependencies.
  - Implemented `AppSymbol`: standalone brand icon with automatic fallback to high-resolution asset PNGs.
  - Implemented `AppLogo`: full brand lockup with multiple layout variants (`vertical`, `horizontal`, `compactHeader`, `symbolOnly`) and theme support (`darkCanvas`, `lightCanvas`).
  - Integrated `AppSymbol` directly into `DashboardScreen` header, replacing generic icons.
- **Animated Splash Screen (`SplashScreen`)**:
  - Fullscreen Deep Navy (`#1F3352`) background with subtle radial gradient aura.
  - Smooth 1200ms fade-in and spring scale animation of the official Vyavahaar logo lockup.
  - Bottom "100% ऑफ़लाइन और सुरक्षित" trust pill and status indicator.
  - Intelligent first-launch routing: checks SQLite `SettingsRepository` for `'onboarding_completed'`. Routes to `/onboarding` on first launch or directly to `/` (Dashboard) for returning users.
- **3-Stage Cultural Onboarding Walkthrough (`OnboardingScreen`)**:
  - Culturally resonant, beautifully crafted 3-slide interactive walkthrough:
    - *Slide 1 (पारिवारिक उत्सवों का सच्चा साथी)*: Traditional Indian digital bahi khata, strict separation of Mila (Received) & Diya (Given), cash vs physical gift tracking.
    - *Slide 2 (रिश्तों का मान-सम्मान)*: Family goodwill, zero commercial debt mindset, pre-ceremony budget planning.
    - *Slide 3 (पूर्णतः ऑफ़लाइन और निजी)*: 100% offline privacy guarantee, AES-256-GCM encryption, PDF/CSV reports, and direct 1-tap language switch chip.
  - Smooth page dots indicator, skip action ("छोड़ें"), and tactile `ExpressSquish` "आगे बढ़ें" / "शुरू करें" CTA button.
  - Automatically persists `'onboarding_completed' = 'true'` in SQLite on completion or skip.
  - Re-accessible at any time from **Settings ➔ Display & Preferences ➔ ऐप परिचय (ऑनबोर्डिंग)** via `/onboarding?fromSettings=true`.
- **Navigation & Multilingual Integration**:
  - Configured `initialLocation: '/splash'` in `appRouter` (`app_router.dart`).
  - Added new localized strings across `app_en.arb`, `app_hi.arb`, and `app_ur.arb` with complete key parity.
  - Verified with 22/22 multilingual automated tests and 14/14 SQLite architecture stress tests.

---

## [1.4.3] — 2026-11-22

### Added
- **Full Pixel-Perfect Theme Gallery (थीम गैलरी)**:
  - Implemented 3-mode switcher (`Auto (System)`, `Light`, `Dark`) with active purple border and subtle glow.
  - Curated 8 Light Themes: `Porcelain`, `Lavender`, `Sky`, `Sakura`, `Mint`, `Linen`, `Paper`, `Solarized Light`.
  - Curated 17 Dark Themes: `Midnight Aurora`, `Obsidian`, `Graphite`, `Midnight`, `High Contrast`, `Amber Night`, `Mocha`, `Neon City`, `Aurora`, `Nord`, `Dracula`, `Velvet`, `Deep Ocean`, `Ember`, `Forest`, `Sunset`, `Solarized Dark`.
  - Realistic card mockup previews with primary line, accent pill, and 5-swatch palette circles.
  - Star badges on default favorite themes (`Porcelain`, `Midnight Aurora`).
- **Tactile ExpressSquish & ExpressCard Motion (InlitX/streak Design System)**:
  - Added `ExpressSquish` spring bounce animation (`ExpressSpring` curve with stiffness 380, damping 0.58).
  - Added `ExpressCard` with hairline border and smooth 16-24dp rounded corners.
  - Interactive tabs, theme cards, transaction cards, and action buttons wrapped in tactile squish.
- **Complete End-to-End Dynamic Theming**:
  - Eliminated all hardcoded background and surface colors across all screens (`DashboardScreen`, `LedgerScreen`, `AddEntryScreen`, `EntryDetailScreen`, `PeopleListScreen`, `PersonDetailScreen`, `AddPersonScreen`, `EventsListScreen`, `EventDetailScreen`, `AddEventScreen`, `SettingsScreen`, `ThemeGalleryScreen`, `LanguageSelectorScreen`, `ReportsScreen`, `RemindersScreen`, `FloatingPillTabBar`).
  - All screens react dynamically to active light and dark palettes.
- **Persistent Theme Preferences**:
  - `ThemeNotifier` loads and saves `app_theme_mode`, `app_theme_light_palette`, and `app_theme_dark_palette` directly in SQLite `SettingsRepository`.
- **SQLite Isolate Native Binding Fix**:
  - Bound `@pragma('vm:entry-point') _isolateSetup` with `applyWorkaroundToOpenSqlite3OnOldAndroidVersions()` in `app_database.dart` ensuring background Drift isolates load SQLite native `.so` libraries reliably across all Android architectures.

---

## [1.4.2] — 2026-11-22

### Added
- **Dynamic Quick Shagun Amounts (त्वरित शगुन राशि चिप्स)**:
  - Added 1-tap quick Shagun amount chips (`₹101, ₹251, ₹501, ₹1,100, ₹2,100, ₹5,100, ₹11,000`) in `AddEntryScreen` for fast cultural recording.
- **Dynamic Relationship Suggestions (रिश्तेदारी सुझाव)**:
  - Added kinship quick-selection chips (`मामा, चाचा, ताऊ, बुआ, मौसी, फूफा, जीजा, साला, समधी, मित्र, पड़ोसी`) in `AddPersonScreen` with localized support (Hindi, English, Urdu).
- **Dynamic Custom Event Ceremonies (कस्टम कार्यक्रम प्रकार)**:
  - Added custom ceremony input and tags (`जन्मदिन, नामकरण, जनेऊ / उपनयन, छठी, गोद भराई, सत्संग, रिटायरमेंट, श्राद्ध`) in `AddEventScreen` when `EventType.other` is selected.
- **Dynamic Physical Gift Items & Units (भौतिक उपहार व इकाइयाँ)**:
  - Added interactive dialog and list to record physical gifts with custom units (`संख्या, ग्राम, तोला, पीस, थान / मीटर, किलो, डिब्बा`) and isolated estimated values in `AddEntryScreen`.
- **Dynamic Transaction Status & Historical/Future Date Picker**:
  - Unlocked `TransactionStatus` selection (Recorded vs Planned) and dynamic date picker in `AddEntryScreen` allowing entries on any date.
- **Locale-Aware Dynamic Calendar Date Formatting**:
  - Updated `AppDateUtils.formatIsoDate` to dynamically render month names matching the active language (Hindi, English, Urdu) across all screens.

---

## [1.4.1] — 2026-11-22

### Added
- **Mandatory 4-Pillar Documentation Synchronization Rules (अनिवार्य दस्तावेजीकरण नियम)**:
  - Formally established and codified mandatory documentation synchronization rules across `GEMINI.md`, `CLAUDE.md`, `AGENTS.md`, `docs/AI_WORKFLOW.md`, and `docs/README.md`.
  - Mapped all future development modifications into 4 explicit categories with their corresponding `.md` documentation files:
    - **Design (डिज़ाइन)**: `docs/DESIGN_SYSTEM.md`, `docs/UI_UX_GUIDELINES.md`, `docs/NAVIGATION.md`
    - **Working (कार्यप्रणाली / लॉजिक)**: `docs/DOMAIN_RULES.md`, `docs/ARCHITECTURE.md`, `docs/USER_FLOWS.md`
    - **Backend (बैकएंड / डेटाबेस)**: `docs/DATABASE_SCHEMA.md`, `docs/FLUTTER_MIGRATION_ARCHITECTURE.md`, `docs/BACKUP_RESTORE.md`
    - **Features (फ़ीचर्स)**: `docs/FEATURES.md`, `docs/PROJECT_STATUS.md`, `docs/PRODUCT_REQUIREMENTS.md`, `docs/ROADMAP.md`
  - Required that every AI agent and developer update the corresponding `.md` file in the same task before work is deemed complete.

---

## [1.4.0] — 2026-11-21

### Added
- **Complete Expo / React Native Removal & Flutter-Only Migration**:
  - Dedicated migration branch: `migration/flutter-only`.
  - Migrated and created all feature presentation screens in Flutter:
    - `LedgerScreen`: Bahi-Khata ledger list with Mila/Diya direction filtering, live search, and rupee cards.
    - `PeopleListScreen` & `AddPersonScreen`: Contacts directory, search by name/phone/village, and person creation.
    - `PersonDetailScreen`: Relative profile with Mila/Diya stats and chronological transaction history.
    - `EventsListScreen` & `AddEventScreen`: Family ceremonies list and event creation.
    - `EventDetailScreen`: Event ceremony summary, total received/given for the event, and guest transactions list.
    - `AddEntryScreen`: Record transaction form with person & event dropdowns, direction toggle, rupee-to-paise conversion, and atomic save.
    - `EntryDetailScreen`: Transaction detail, edit/cancel/soft-archive actions.
    - `ReportsScreen`: PDF & CSV reports triggers.
    - `SettingsScreen`: Language selection, reports, reminders, encrypted backup, restore picker, and privacy guarantee.
    - `RemindersScreen`: Upcoming ceremonies and planned transactions management with completion toggles.
  - Implemented all export and security services in Flutter:
    - `PdfService`: High-resolution A4 Devanagari PDF reports (Complete Ledger, Received Only, Given Only) with embedded Noto Sans Devanagari fonts via `pdf` and `printing`.
    - `CsvService`: RFC-4180 CSV export with UTF-8 BOM (`\uFEFF`) for Microsoft Excel compatibility.
    - `BackupService`: Authenticated backup & restore using AES-256-GCM + OWASP KDF (PBKDF2-HMAC-SHA256 with 600,000 iterations), unique 128-bit salt and 12-byte nonce, envelope v4, and atomic transaction rollback.
  - Connected declarative routing via GoRouter (`lib/src/app/router/app_router.dart`):
    - 5 navigation tabs (`/` Dashboard, `/bahi` Bahi Khata, `/events` Events, `/people` People, `/settings` Settings).
    - Subroutes: `/entry/new`, `/entry/:id`, `/person/new`, `/person/:id`, `/event/new`, `/event/:id`, `/reports`, `/language`, `/reminders`.

### Removed
- **Obsolete Expo, React Native & TypeScript Mobile Runtime**:
  - Completely deleted `app/` (Expo file-based router pages) and `src/` (old React Native code).
  - Completely deleted `components/`, `constants/`, and `dist/`.
  - Completely removed root JavaScript tooling: `package.json`, `pnpm-lock.yaml`, `tsconfig.json`, `app.json`, `expo-env.d.ts`, and `.expo/`.
  - Removed legacy React Native test scripts; preserved standalone Python SQLite and multilingual test suites.
  - Updated CI workflow (`.github/workflows/ci.yml`): removed `react-native-verify` job; enhanced `flutter-verify` job with Python architecture tests.

## [1.3.0] — 2026-11-21

### Changed
- **Final Technology Stack Validation & Documentation Correction**:
  - Formally approved **Flutter + Dart** as the official target implementation for all 5 platforms (Android, iOS, Linux, macOS, Windows).
  - Explicitly classified the verified **React Native (0.88.1) + Expo SDK 58** codebase as a preserved **Legacy Reference MVP** for functional and schema parity.
  - Updated Flutter target SDK constraint to modern stable (`>=3.27.0`) and Dart (`>=3.6.0 <4.0.0`) in `pubspec.yaml` and `.github/workflows/ci.yml`.
  - Documented exact local environment reality: Termux on Android lacks local Flutter CLI; verification is automated via GitHub Actions CI on Ubuntu runners.
  - Published comprehensive cryptographic architecture in `docs/SECURITY.md`:
    - Authenticated encryption: AES-256-GCM with unique CSPRNG nonce per operation.
    - OWASP password-based key derivation alignment: Argon2id (primary) or PBKDF2-HMAC-SHA256 with 600,000 iterations.
    - Empirical device benchmarks: Native C/Dart PBKDF2 600,000 iterations executes in ~210ms vs pure JavaScript taking 854ms for only 10,000 iterations.
    - Zero hardcoded keys policy and versioned backup envelope format v4.
  - Clarified database benchmarks: distinguished in-memory indexed queries (3.43ms for 10K rows) from physical flash disk write barriers.
  - Updated `AGENTS.md`, `README.md`, `docs/TECH_STACK.md`, `docs/ARCHITECTURE.md`, `docs/PLATFORM_STRATEGY.md`, `docs/DECISIONS.md`, and `docs/PROJECT_STATUS.md`.

## [1.2.5] — 2026-11-21

### Added
- **Complete Indian Multilingual Localization & Internationalization Architecture (Step 2.5)**:
  - Central `LanguageRegistry` covering all 22 Scheduled Indian Languages of the Eighth Schedule of the Constitution of India + English fallback.
  - Extensible language registration API (`LanguageRegistry.instance.registerLanguage()`) to dynamically support regional languages and dialects (Bhojpuri, Rajasthani, Tulu, Khasi, Garo, Mizo, etc.).
  - BCP 47 compliant locale modeling with script distinction (`Deva`, `Beng`, `Guru`, `Gujr`, `Orya`, `Taml`, `Telu`, `Knda`, `Mlym`, `Olck`, `Mtei`, `Arab`).
  - Right-to-Left (RTL) engine supporting Urdu, Kashmiri Arabic, and Sindhi Arabic with mixed-direction numeral and currency isolation.
  - Dedicated documentation suite:
    - `docs/LOCALIZATION_I18N.md`: Complete architecture specification.
    - `docs/LANGUAGE_SUPPORT_MATRIX.md`: 22-language matrix with ISO tags, scripts, direction, fonts, and review statuses.
    - `docs/TRANSLATION_WORKFLOW.md`: 7-stage QA lifecycle and cultural financial terminology guidelines.
    - `docs/FONT_AND_SCRIPT_SUPPORT.md`: Noto font mapping, OpenType Indic shaping, and licensing.
  - Official Flutter localization setup via `l10n.yaml` with template `app_en.arb`, `app_hi.arb`, and `app_ur.arb` featuring ICU pluralization.
  - `LocaleFormatter` for display-only Indian Rupee formatting (`₹1,100`) from pure integer paise and locale-adapted dates.
  - `UnicodeSearchUtils` implementing NFC normalization and matra-safe substring matching across 12 Indic writing systems.
  - `LanguageSelectorScreen` UI displaying native language names, English subtitles, instant search, script badges, active indicators, and zero country flags.
  - Riverpod `localeProvider` for instant runtime language switching with SQLite `app_settings` persistence.
  - Automated test suites: `test/unit/localization_test.dart` and `scripts/test-multilingual-architecture.py` (22/22 tests passing).

## [1.2.0] — 2026-11-21

### Added
- **Complete Database Architecture & SQLite + Drift Implementation (Step 3)**:
  - 7 relational tables in Drift: `Families`, `People`, `Events`, `Entries`, `EntryItems`, `Reminders`, `AppSettings`.
  - Type converters: `TransactionDirectionConverter`, `TransactionTypeConverter`, `TransactionStatusConverter`, `EventTypeConverter`.
  - 7 specialized DAOs: `FamiliesDao`, `PeopleDao`, `EventsDao`, `EntriesDao`, `EntryItemsDao`, `RemindersDao`, `SettingsDao`.
  - Repository layer with MVVM integration: `EntriesRepository`, `PeopleRepository`, `EventsRepository`, `FamiliesRepository`, `SettingsRepository`.
  - Atomic multi-item transaction management: guarantees saving entry and multiple physical gifts atomically with automatic rollback on error.
  - 14 performance indexes covering all foreign keys, status flags, and search columns.
  - Automated SQLite test suite (`scripts/test-database-architecture.py`) testing constraints, cascades, rollbacks, and scale stress test across 31,700 records (10K transactions aggregated in 3.43ms).
  - Version-controlled schema migration engine (`SchemaMigrations`) from v1 through v4 with `PRAGMA foreign_key_check`.

## [1.1.0] — 2026-11-21

### Added
- **Flutter Cross-Platform Architecture Foundation (Step 2)**:
  - Multi-platform setup in `pubspec.yaml` and `analysis_options.yaml` targeting Android, iOS, Linux, macOS, and Windows.
  - Core layer (`lib/src/core/`) including brand colors (`AppColors`), spacing system (`AppSpacing`), strings (`AppStrings`), integer paise utilities (`CurrencyUtils`), Hindi Devanagari calendar formatting (`AppDateUtils`), `Result<T>` monad, and platform detection flags (`PlatformInfo`).
  - Domain layer (`lib/src/domain/`) with strict transaction enums, entities, and pure implementation of the 12 financial rules (`FinancialRules`).
  - Data layer with Drift ORM schemas (`lib/src/data/database/tables/`) mirroring SQLite v3 schema byte-for-byte (`Households`, `Families`, `People`, `Events`, `Entries`, `EntryItems`, `Reminders`, `Attachments`).
  - Reactive DAOs (`EntriesDao`) enforcing strict Mila/Diya separation and cash/gift isolation in SQL queries.
  - Riverpod state management providers (`lib/src/app/app_providers.dart`) for database, repositories, and reactive streams.
  - Presentation layer including Material 3 theme (`AppTheme`), `DirectionBadge`, `FloatingPillTabBar` (expanding terracotta chip), `ResponsiveLayout` (mobile touch / desktop split-screen & sidebar), and redesigned modern `DashboardScreen`.
  - Comprehensive Flutter unit test suite: `currency_utils_test.dart`, `financial_rules_test.dart`, and `date_utils_test.dart`.
  - Unified CI pipeline (`.github/workflows/ci.yml`) automating both React Native and Flutter verification checks.

## [1.0.0] — 2026-11-21

### Added
- **Master Multi-Platform Architecture Specification (`docs/FLUTTER_MIGRATION_ARCHITECTURE.md`)**:
  - Detailed 5-platform blueprint (Android, iOS, Linux, macOS, Windows) with Flutter 3.24+, Riverpod 2.6, and Drift ORM 2.20.
  - Complete feature-first folder organization and Drift table definitions.
  - Migration risk analysis and step-by-step roadmap with zero data loss guarantee.
- **Cross-Platform Strategy & Release Guides**:
  - `docs/PLATFORM_STRATEGY.md`: 5-platform support matrix, desktop keyboard/mouse vs mobile touch UX, and technical feasibility report.
  - `docs/PLATFORM_RELEASE.md`: Packaging specifications for APK, AAB, IPA, AppImage, Flatpak, DMG, and MSIX.
  - ADR 013 and ADR 014 recorded in `docs/DECISIONS.md`.
- **Complete Project Documentation & AI Working Instructions System**:
  - Central instruction manual `AGENTS.md` with enforceable pre-coding and post-coding checklists.
  - Lightweight entry points `CLAUDE.md`, `GEMINI.md`, and `.github/copilot-instructions.md`.
  - Comprehensive 24-document knowledge base in `docs/` covering architecture, schema, domain rules, test evidence, and roadmaps.
- **Redesigned Modern Home Screen (`app/(tabs)/index.tsx`)**:
  - Compact Deep Navy header (`#1F3352`) with white app title and subtle subtitle.
  - Two refined financial cards for *Kul Mila* (`#E2F5EB`) and *Kul Diya* (`#FCE9E7`) with large readable rupee typography.
  - Unified single-bar overview statistics for *Karyakram*, *Vyakti*, and *Vyavahaar*.
  - Clean recent event card with direct navigation to event details.
  - Modern action tiles featuring Terracotta primary button for *Naya Vyavahaar*.
  - Focus auto-refresh (`useFocusEffect`) and pull-to-refresh (`RefreshControl`).
- **Floating Pill-Shaped Bottom Navigation (`src/components/FloatingTabBar.tsx`)**:
  - Capsule-style floating bar with soft elevation.
  - Expanding Terracotta (`#C05A2B`) chip for active tab.
  - Resilient navigation handlers calling `navigateToTab(route.key)` and `router.navigate`.
  - 12dp `hitSlop` on all tabs for responsive touch feedback.
- **Devanagari Hindi PDF Reports Engine (`src/services/PdfService.ts`)**:
  - 6 A4 PDF reports (Complete, Person-wise, Event-wise, Year-wise, Gift-wise, Custom date).
  - Embedded Google Noto Sans Devanagari font with correct ligature shaping.
- **AES-256 Encrypted Offline Backup & Safe Restore (`src/services/BackupService.ts`)**:
  - Password-protected local backup using PBKDF2 (10,000 iterations) + AES-256-GCM.
  - Pre-restore in-memory safety snapshot with atomic database rollback on failure.
  - Plain and encrypted backup envelope specification v3.
- **RFC-4180 CSV Export Engine (`src/services/CsvService.ts`)**:
  - CSV serializer with UTF-8 Byte Order Mark (`\uFEFF`) for Microsoft Excel compatibility.
- **Automated Comprehensive Test Suites (`scripts/`)**:
  - `test-business-logic.ts`: 16 automated tests.
  - `test-phase3-features.ts`: 11 automated tests including 31,500 records stress test.

### Changed
- Replaced all Unicode emojis across the codebase with `@expo/vector-icons` (`Ionicons`).
- Upgraded SQLite database to schema v3 with `status` (`'planned' | 'recorded' | 'cancelled'`) and `expected_date`.
- Set `paddingBottom: 110` across all main scroll views to prevent bottom bar overlap.

### Fixed
- Fixed runtime crash `Cannot read property 'emit' of undefined` in `FloatingTabBar.tsx` by adapting to Expo Router 58's custom tab bar props.
- Fixed `tabBarStyle` clipping on Android by setting `{ position: 'absolute', bottom: 0 }`.

### Deferred
- **Phase 4 Cloud & Family Sharing**: Intentionally frozen and deferred to maintain 100% offline-first privacy.
