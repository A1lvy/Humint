# Humint — Architecture & Design Decisions

## Application Identity
- **Application ID**: `com.humint.app`
  > ⚠️ Change this before the first Play Store release to match your developer account's namespace.
- **App name**: Humint (capital H always)
- **Version**: 0.1.0+1

## Icons
- **phosphoricons_flutter** (v1.1.1): Updated from the unmaintained `phosphor_flutter` because modern Flutter (v3.27+) declared `IconData` as a `final class`. `phosphoricons_flutter` is the official Dart 3 / Flutter 3.27+ compatible package for Phosphor icons.

## Fonts
- **Inter static files** chosen over variable fonts for reliability in Android RemoteViews (home widget).
- **SF Pro is NOT used** — its license forbids use outside Apple platforms. Inter is the chosen substitute.
- **Inter Display** family name registered separately as `InterDisplay` in pubspec.yaml because Flutter does not support optical size axes in static font selection.
- **Widget fonts**: Inter bundled in `res/font/` where the Android RemoteViews API allows it. Falls back to `sans-serif-medium` system font if RemoteViews cannot access bundled assets — documented here as a known trade-off.

## Glass UI
- **BackdropFilter** is the primary blur implementation.
- **liquid_glass_renderer** is a planned enhancement for the floating nav and add button, but a BackdropFilter fallback is mandatory. It is NOT a hard dependency.
- **Kurangi efek kaca**: replaces BackdropFilter with solid tinted containers. Auto-enabled on slow devices (< 4GB RAM detection via system info) or when system animations are off (`MediaQuery.disableAnimations`).

## State Management
- **flutter_riverpod** with code generation (`riverpod_annotation`). All providers in `*.g.dart` files (excluded from analysis).

## Database
- **Drift** with SQLite. Migrations versioned from day one (`schemaVersion = 2` adds `focus_schedules`, `focus_app_rules`, and `focus_sessions` tables).
- **Soft delete**: tasks and focus schedules use `deletedAt` nullable column. Never hard-delete user data.
- **Sync-ready columns**: UUID text IDs, `updatedAt`, `deletedAt`, `syncState` (int, default 0) on tasks and focus schedules tables for future Supabase/Firebase sync without schema migration.
- Timestamps stored in UTC, displayed in device local time.

## Focus Mode & App Blocking
- **Cross-platform policy engine**: `FocusBlockPolicy` enforces precedence (`system-safe apps > explicit allowed exceptions > blocked packages`) so Humint, dialer/emergency, and system settings are never locked out.
- **Android**: `MethodChannel("com.humint.app/focus_blocker")` bridges to `FocusConfigStore` (`SharedPreferences`), `FocusScheduleAlarmReceiver` (`AlarmManager` exact/inexact + `BOOT_COMPLETED` / `TIMEZONE_CHANGED` rescheduling), `FocusMonitorService` (`FOREGROUND_SERVICE_SPECIAL_USE` polling `UsageStatsManager` only while a session is active), and `FocusShieldActivity` overlay. Permissions (`PACKAGE_USAGE_STATS`, `SYSTEM_ALERT_WINDOW`) are requested contextually in the Mode Fokus dashboard.
- **iOS**: `AppDelegate.swift` exposes the same `com.humint.app/focus_blocker` channel with `platformMode: "ios_guided"` (synced session state in `UserDefaults`, scheduled local notifications, curated + custom app rule lists, and in-app `FocusShieldOverlay`). Restricted `FamilyControls` entitlements are intentionally omitted until Apple developer approval is configured, preserving clean iOS builds.

## Notifications
- Use `zonedSchedule` for all reminders.
- **Exact alarms**: request `SCHEDULE_EXACT_ALARM` permission contextually (first time user picks a reminder). Fall back to `inexactAllowWhileIdle` if not granted.
- **Boot receiver**: reschedule all pending notifications on `BOOT_COMPLETED` and `MY_PACKAGE_REPLACED`.
- **POST_NOTIFICATIONS** (Android 13+): requested contextually, never on app launch.

## Timezone
- Always use device's current timezone for scheduling and display.
- Indonesia spans WIB (UTC+7), WITA (UTC+8), WIT (UTC+9) — do not hardcode a zone.
- Reschedule notifications if timezone changes (detected on app resume).

## Navigation
- **go_router** with deep links for notification and widget taps.
- Deep link scheme: `humint://task/{id}` opens task detail.

## Home Screen Widget
- **home_widget** package + Kotlin `AppWidgetProvider` + XML layouts.
- Two sizes: small (2×1) and medium (4×2).
- Real blur impossible in RemoteViews — use semi-transparent drawable with rounded corners and 1dp light stroke to imitate glass.
- `values-night/` variant for dark mode.

## Subject Colors
Muted palette with uniform chroma/lightness:
- Sage #8DB8A0, Clay #D99A82, Sky #8FB4D6, Sand #D8C38B
- Rose #D79AAB, Mint #86C9C0, Slate #9AA7B8, Moss #A7B97F
- Apricot #E3AE7D, Lilac #B3A5D6

## Performance
- At most 3 active BackdropFilter layers per screen.
- Task rows: translucent tint only (no BackdropFilter) — performance.
- `RepaintBoundary` around every glass layer.
- Ambient blobs disabled when: `reduceGlass` setting ON, `MediaQuery.disableAnimations` true, or battery saver mode.

## Testing
- Unit tests: date grouping, human time formatting, repository CRUD, notification ID mapping, stats calculations.
- Widget tests: task row (done/undo), filter pills.
- Golden tests: key screens in light/dark/reduced-glass at scale 1.0 and 1.3.

## Font Download Status (Phase 0)
- Fonts were downloaded via PowerShell `Invoke-WebRequest` from official OFL-licensed sources.
- If any placeholder TTFs were used (copied from Windows system fonts), they are marked below and MUST be replaced before release.
- OFL license placeholder at `assets/fonts/licenses/OFL.txt` covers Inter, Inter Display, Geist Mono, and Instrument Serif.
