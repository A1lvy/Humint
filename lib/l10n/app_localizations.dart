import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_id.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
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

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('id')];

  /// No description provided for @appName.
  ///
  /// In id, this message translates to:
  /// **'Humint'**
  String get appName;

  /// No description provided for @navToday.
  ///
  /// In id, this message translates to:
  /// **'Hari ini'**
  String get navToday;

  /// No description provided for @navAll.
  ///
  /// In id, this message translates to:
  /// **'Semua'**
  String get navAll;

  /// No description provided for @navStats.
  ///
  /// In id, this message translates to:
  /// **'Statistik'**
  String get navStats;

  /// No description provided for @addTask.
  ///
  /// In id, this message translates to:
  /// **'Tambah tugas'**
  String get addTask;

  /// No description provided for @taskTitle.
  ///
  /// In id, this message translates to:
  /// **'Judul tugas'**
  String get taskTitle;

  /// No description provided for @taskNote.
  ///
  /// In id, this message translates to:
  /// **'Catatan (opsional)'**
  String get taskNote;

  /// No description provided for @taskSubject.
  ///
  /// In id, this message translates to:
  /// **'Mata pelajaran'**
  String get taskSubject;

  /// No description provided for @taskDeadline.
  ///
  /// In id, this message translates to:
  /// **'Tenggat'**
  String get taskDeadline;

  /// No description provided for @taskReminder.
  ///
  /// In id, this message translates to:
  /// **'Pengingat'**
  String get taskReminder;

  /// No description provided for @taskPriority.
  ///
  /// In id, this message translates to:
  /// **'Prioritas'**
  String get taskPriority;

  /// No description provided for @taskSubtasks.
  ///
  /// In id, this message translates to:
  /// **'Sub-tugas'**
  String get taskSubtasks;

  /// No description provided for @priorityNormal.
  ///
  /// In id, this message translates to:
  /// **'Biasa'**
  String get priorityNormal;

  /// No description provided for @priorityImportant.
  ///
  /// In id, this message translates to:
  /// **'Penting'**
  String get priorityImportant;

  /// No description provided for @priorityUrgent.
  ///
  /// In id, this message translates to:
  /// **'Mendesak'**
  String get priorityUrgent;

  /// No description provided for @reminderNone.
  ///
  /// In id, this message translates to:
  /// **'Tidak ada'**
  String get reminderNone;

  /// No description provided for @reminder1Hour.
  ///
  /// In id, this message translates to:
  /// **'1 jam sebelumnya'**
  String get reminder1Hour;

  /// No description provided for @reminder3Hours.
  ///
  /// In id, this message translates to:
  /// **'3 jam sebelumnya'**
  String get reminder3Hours;

  /// No description provided for @reminder1Day.
  ///
  /// In id, this message translates to:
  /// **'1 hari sebelumnya'**
  String get reminder1Day;

  /// No description provided for @reminderCustom.
  ///
  /// In id, this message translates to:
  /// **'Kustom'**
  String get reminderCustom;

  /// No description provided for @deadlineToday.
  ///
  /// In id, this message translates to:
  /// **'Hari ini 23.59'**
  String get deadlineToday;

  /// No description provided for @deadlineTomorrow.
  ///
  /// In id, this message translates to:
  /// **'Besok'**
  String get deadlineTomorrow;

  /// No description provided for @deadlineFriday.
  ///
  /// In id, this message translates to:
  /// **'Jumat'**
  String get deadlineFriday;

  /// No description provided for @deadlineNextWeek.
  ///
  /// In id, this message translates to:
  /// **'Minggu depan'**
  String get deadlineNextWeek;

  /// No description provided for @filterAll.
  ///
  /// In id, this message translates to:
  /// **'Semua'**
  String get filterAll;

  /// No description provided for @filterActive.
  ///
  /// In id, this message translates to:
  /// **'Aktif'**
  String get filterActive;

  /// No description provided for @filterDone.
  ///
  /// In id, this message translates to:
  /// **'Selesai'**
  String get filterDone;

  /// No description provided for @filterEverything.
  ///
  /// In id, this message translates to:
  /// **'Semua'**
  String get filterEverything;

  /// No description provided for @groupOverdue.
  ///
  /// In id, this message translates to:
  /// **'TERLAMBAT'**
  String get groupOverdue;

  /// No description provided for @groupToday.
  ///
  /// In id, this message translates to:
  /// **'HARI INI'**
  String get groupToday;

  /// No description provided for @groupTomorrow.
  ///
  /// In id, this message translates to:
  /// **'BESOK'**
  String get groupTomorrow;

  /// No description provided for @groupThisWeek.
  ///
  /// In id, this message translates to:
  /// **'MINGGU INI'**
  String get groupThisWeek;

  /// No description provided for @groupLater.
  ///
  /// In id, this message translates to:
  /// **'NANTI'**
  String get groupLater;

  /// No description provided for @groupNoDeadline.
  ///
  /// In id, this message translates to:
  /// **'TANPA TENGGAT'**
  String get groupNoDeadline;

  /// No description provided for @groupDone.
  ///
  /// In id, this message translates to:
  /// **'SELESAI'**
  String get groupDone;

  /// No description provided for @markDone.
  ///
  /// In id, this message translates to:
  /// **'Tandai selesai'**
  String get markDone;

  /// No description provided for @markUndone.
  ///
  /// In id, this message translates to:
  /// **'Batalkan'**
  String get markUndone;

  /// No description provided for @deleteTask.
  ///
  /// In id, this message translates to:
  /// **'Hapus tugas'**
  String get deleteTask;

  /// No description provided for @undoDelete.
  ///
  /// In id, this message translates to:
  /// **'Batalkan'**
  String get undoDelete;

  /// No description provided for @taskDeleted.
  ///
  /// In id, this message translates to:
  /// **'Tugas dihapus'**
  String get taskDeleted;

  /// No description provided for @taskDone.
  ///
  /// In id, this message translates to:
  /// **'Tugas selesai'**
  String get taskDone;

  /// No description provided for @subtaskAllDone.
  ///
  /// In id, this message translates to:
  /// **'Semua sub-tugas beres. Tandai selesai?'**
  String get subtaskAllDone;

  /// No description provided for @emptyToday.
  ///
  /// In id, this message translates to:
  /// **'Hari ini bersih — waktu istirahat sejenak.'**
  String get emptyToday;

  /// No description provided for @emptyAll.
  ///
  /// In id, this message translates to:
  /// **'Belum ada tugas yang perlu dikerjakan.'**
  String get emptyAll;

  /// No description provided for @emptyDone.
  ///
  /// In id, this message translates to:
  /// **'Belum ada tugas yang selesai.'**
  String get emptyDone;

  /// No description provided for @emptySubject.
  ///
  /// In id, this message translates to:
  /// **'Belum ada tugas untuk mata pelajaran ini.'**
  String get emptySubject;

  /// No description provided for @searchHint.
  ///
  /// In id, this message translates to:
  /// **'Cari tugas...'**
  String get searchHint;

  /// No description provided for @statsTitle.
  ///
  /// In id, this message translates to:
  /// **'Statistik'**
  String get statsTitle;

  /// No description provided for @statsThisWeek.
  ///
  /// In id, this message translates to:
  /// **'Minggu ini'**
  String get statsThisWeek;

  /// No description provided for @statsThisMonth.
  ///
  /// In id, this message translates to:
  /// **'Bulan ini'**
  String get statsThisMonth;

  /// No description provided for @statsCompleted.
  ///
  /// In id, this message translates to:
  /// **'Selesai'**
  String get statsCompleted;

  /// No description provided for @statsOnTime.
  ///
  /// In id, this message translates to:
  /// **'Tepat waktu'**
  String get statsOnTime;

  /// No description provided for @statsOverdue.
  ///
  /// In id, this message translates to:
  /// **'Terlambat'**
  String get statsOverdue;

  /// No description provided for @statsStreak.
  ///
  /// In id, this message translates to:
  /// **'Hari berturut-turut'**
  String get statsStreak;

  /// No description provided for @settingsTitle.
  ///
  /// In id, this message translates to:
  /// **'Pengaturan'**
  String get settingsTitle;

  /// No description provided for @settingsTheme.
  ///
  /// In id, this message translates to:
  /// **'Tema'**
  String get settingsTheme;

  /// No description provided for @settingsThemeSystem.
  ///
  /// In id, this message translates to:
  /// **'Ikuti sistem'**
  String get settingsThemeSystem;

  /// No description provided for @settingsThemeLight.
  ///
  /// In id, this message translates to:
  /// **'Terang'**
  String get settingsThemeLight;

  /// No description provided for @settingsThemeDark.
  ///
  /// In id, this message translates to:
  /// **'Gelap'**
  String get settingsThemeDark;

  /// No description provided for @settingsReduceGlass.
  ///
  /// In id, this message translates to:
  /// **'Kurangi efek kaca'**
  String get settingsReduceGlass;

  /// No description provided for @settingsDefaultReminder.
  ///
  /// In id, this message translates to:
  /// **'Pengingat default'**
  String get settingsDefaultReminder;

  /// No description provided for @settingsSubjects.
  ///
  /// In id, this message translates to:
  /// **'Kelola mata pelajaran'**
  String get settingsSubjects;

  /// No description provided for @settingsExport.
  ///
  /// In id, this message translates to:
  /// **'Ekspor data (JSON)'**
  String get settingsExport;

  /// No description provided for @settingsAbout.
  ///
  /// In id, this message translates to:
  /// **'Tentang'**
  String get settingsAbout;

  /// No description provided for @onboardingWelcome.
  ///
  /// In id, this message translates to:
  /// **'Selamat datang di'**
  String get onboardingWelcome;

  /// No description provided for @onboardingPickMajor.
  ///
  /// In id, this message translates to:
  /// **'Pilih jurusan kamu untuk mulai'**
  String get onboardingPickMajor;

  /// No description provided for @onboardingSkip.
  ///
  /// In id, this message translates to:
  /// **'Lewati'**
  String get onboardingSkip;

  /// No description provided for @onboardingStart.
  ///
  /// In id, this message translates to:
  /// **'Mulai'**
  String get onboardingStart;

  /// No description provided for @majorTKJ.
  ///
  /// In id, this message translates to:
  /// **'Teknik Komputer Jaringan'**
  String get majorTKJ;

  /// No description provided for @majorRPL.
  ///
  /// In id, this message translates to:
  /// **'Rekayasa Perangkat Lunak'**
  String get majorRPL;

  /// No description provided for @majorDKV.
  ///
  /// In id, this message translates to:
  /// **'Desain Komunikasi Visual'**
  String get majorDKV;

  /// No description provided for @majorAkuntansi.
  ///
  /// In id, this message translates to:
  /// **'Akuntansi'**
  String get majorAkuntansi;

  /// No description provided for @majorPerkantoran.
  ///
  /// In id, this message translates to:
  /// **'Manajemen Perkantoran'**
  String get majorPerkantoran;

  /// No description provided for @majorPemasaran.
  ///
  /// In id, this message translates to:
  /// **'Pemasaran / Bisnis Digital'**
  String get majorPemasaran;

  /// No description provided for @majorOtomotif.
  ///
  /// In id, this message translates to:
  /// **'Teknik Kendaraan Ringan'**
  String get majorOtomotif;

  /// No description provided for @majorTataBoga.
  ///
  /// In id, this message translates to:
  /// **'Tata Boga'**
  String get majorTataBoga;

  /// No description provided for @majorPerhotelan.
  ///
  /// In id, this message translates to:
  /// **'Perhotelan'**
  String get majorPerhotelan;

  /// No description provided for @subjectMatematika.
  ///
  /// In id, this message translates to:
  /// **'Matematika'**
  String get subjectMatematika;

  /// No description provided for @subjectBahasaIndonesia.
  ///
  /// In id, this message translates to:
  /// **'Bahasa Indonesia'**
  String get subjectBahasaIndonesia;

  /// No description provided for @subjectBahasaInggris.
  ///
  /// In id, this message translates to:
  /// **'Bahasa Inggris'**
  String get subjectBahasaInggris;

  /// No description provided for @subjectPAI.
  ///
  /// In id, this message translates to:
  /// **'PAI'**
  String get subjectPAI;

  /// No description provided for @subjectPPKn.
  ///
  /// In id, this message translates to:
  /// **'PPKn'**
  String get subjectPPKn;

  /// No description provided for @subjectSejarah.
  ///
  /// In id, this message translates to:
  /// **'Sejarah'**
  String get subjectSejarah;

  /// No description provided for @subjectPJOK.
  ///
  /// In id, this message translates to:
  /// **'PJOK'**
  String get subjectPJOK;

  /// No description provided for @subjectSeniBudaya.
  ///
  /// In id, this message translates to:
  /// **'Seni Budaya'**
  String get subjectSeniBudaya;

  /// No description provided for @subjectInformatika.
  ///
  /// In id, this message translates to:
  /// **'Informatika'**
  String get subjectInformatika;

  /// No description provided for @subjectIPAS.
  ///
  /// In id, this message translates to:
  /// **'IPAS'**
  String get subjectIPAS;

  /// No description provided for @subjectPKK.
  ///
  /// In id, this message translates to:
  /// **'PKK'**
  String get subjectPKK;

  /// No description provided for @subjectTKJ.
  ///
  /// In id, this message translates to:
  /// **'Komputer Jaringan'**
  String get subjectTKJ;

  /// No description provided for @subjectRPL.
  ///
  /// In id, this message translates to:
  /// **'Pemrograman'**
  String get subjectRPL;

  /// No description provided for @subjectDKV.
  ///
  /// In id, this message translates to:
  /// **'Desain Grafis'**
  String get subjectDKV;

  /// No description provided for @subjectAkuntansi.
  ///
  /// In id, this message translates to:
  /// **'Akuntansi Dasar'**
  String get subjectAkuntansi;

  /// No description provided for @subjectPerkantoran.
  ///
  /// In id, this message translates to:
  /// **'Administrasi Perkantoran'**
  String get subjectPerkantoran;

  /// No description provided for @subjectPemasaran.
  ///
  /// In id, this message translates to:
  /// **'Pemasaran'**
  String get subjectPemasaran;

  /// No description provided for @subjectOtomotif.
  ///
  /// In id, this message translates to:
  /// **'Teknik Kendaraan'**
  String get subjectOtomotif;

  /// No description provided for @subjectTataBoga.
  ///
  /// In id, this message translates to:
  /// **'Pengolahan Makanan'**
  String get subjectTataBoga;

  /// No description provided for @subjectPerhotelan.
  ///
  /// In id, this message translates to:
  /// **'Akomodasi Hotel'**
  String get subjectPerhotelan;

  /// No description provided for @notificationChannelName.
  ///
  /// In id, this message translates to:
  /// **'Pengingat deadline'**
  String get notificationChannelName;

  /// No description provided for @notificationChannelDesc.
  ///
  /// In id, this message translates to:
  /// **'Notifikasi pengingat tugas yang akan segera tenggat'**
  String get notificationChannelDesc;

  /// No description provided for @errorGeneric.
  ///
  /// In id, this message translates to:
  /// **'Terjadi kesalahan. Coba lagi.'**
  String get errorGeneric;

  /// No description provided for @errorNoSubject.
  ///
  /// In id, this message translates to:
  /// **'Pilih mata pelajaran dulu.'**
  String get errorNoSubject;

  /// No description provided for @permissionNotification.
  ///
  /// In id, this message translates to:
  /// **'Izinkan notifikasi agar kamu bisa mendapat pengingat tugas.'**
  String get permissionNotification;

  /// No description provided for @permissionNotificationDeny.
  ///
  /// In id, this message translates to:
  /// **'Nanti saja'**
  String get permissionNotificationDeny;

  /// No description provided for @permissionNotificationAllow.
  ///
  /// In id, this message translates to:
  /// **'Izinkan'**
  String get permissionNotificationAllow;

  /// No description provided for @humanTimeOverduePrefix.
  ///
  /// In id, this message translates to:
  /// **'Terlambat'**
  String get humanTimeOverduePrefix;

  /// No description provided for @humanTimeDays.
  ///
  /// In id, this message translates to:
  /// **'{count} hari'**
  String humanTimeDays(int count);

  /// No description provided for @humanTimeMinutes.
  ///
  /// In id, this message translates to:
  /// **'{count} menit lagi'**
  String humanTimeMinutes(int count);

  /// No description provided for @humanTimeHours.
  ///
  /// In id, this message translates to:
  /// **'{count} jam lagi'**
  String humanTimeHours(int count);

  /// No description provided for @headerStatusSentence.
  ///
  /// In id, this message translates to:
  /// **'{count} tugas lagi sebelum {day}'**
  String headerStatusSentence(int count, String day);

  /// No description provided for @headerStatusAllDone.
  ///
  /// In id, this message translates to:
  /// **'Semua beres untuk hari ini.'**
  String get headerStatusAllDone;

  /// No description provided for @statsInsightBusiest.
  ///
  /// In id, this message translates to:
  /// **'{subject} paling menumpuk: {count} tugas aktif.'**
  String statsInsightBusiest(String subject, int count);

  /// No description provided for @addSubtask.
  ///
  /// In id, this message translates to:
  /// **'Tambah sub-tugas'**
  String get addSubtask;

  /// No description provided for @subtaskHint.
  ///
  /// In id, this message translates to:
  /// **'Sub-tugas baru...'**
  String get subtaskHint;

  /// No description provided for @saveTask.
  ///
  /// In id, this message translates to:
  /// **'Simpan'**
  String get saveTask;

  /// No description provided for @cancelTask.
  ///
  /// In id, this message translates to:
  /// **'Batal'**
  String get cancelTask;

  /// No description provided for @editTask.
  ///
  /// In id, this message translates to:
  /// **'Edit tugas'**
  String get editTask;

  /// No description provided for @deleteSubject.
  ///
  /// In id, this message translates to:
  /// **'Hapus mata pelajaran'**
  String get deleteSubject;

  /// No description provided for @archiveSubject.
  ///
  /// In id, this message translates to:
  /// **'Arsipkan mata pelajaran'**
  String get archiveSubject;

  /// No description provided for @addSubject.
  ///
  /// In id, this message translates to:
  /// **'Tambah mata pelajaran'**
  String get addSubject;

  /// No description provided for @editSubject.
  ///
  /// In id, this message translates to:
  /// **'Edit mata pelajaran'**
  String get editSubject;

  /// No description provided for @subjectName.
  ///
  /// In id, this message translates to:
  /// **'Nama mata pelajaran'**
  String get subjectName;

  /// No description provided for @subjectColor.
  ///
  /// In id, this message translates to:
  /// **'Warna'**
  String get subjectColor;

  /// No description provided for @version.
  ///
  /// In id, this message translates to:
  /// **'Versi'**
  String get version;

  /// No description provided for @today.
  ///
  /// In id, this message translates to:
  /// **'Hari ini'**
  String get today;

  /// No description provided for @tomorrow.
  ///
  /// In id, this message translates to:
  /// **'Besok'**
  String get tomorrow;

  /// No description provided for @yesterday.
  ///
  /// In id, this message translates to:
  /// **'Kemarin'**
  String get yesterday;

  /// No description provided for @friday.
  ///
  /// In id, this message translates to:
  /// **'Jumat'**
  String get friday;

  /// No description provided for @saturday.
  ///
  /// In id, this message translates to:
  /// **'Sabtu'**
  String get saturday;

  /// No description provided for @sunday.
  ///
  /// In id, this message translates to:
  /// **'Minggu'**
  String get sunday;

  /// No description provided for @navFocus.
  ///
  /// In id, this message translates to:
  /// **'Fokus'**
  String get navFocus;

  /// No description provided for @focusModeTitle.
  ///
  /// In id, this message translates to:
  /// **'Mode Fokus'**
  String get focusModeTitle;

  /// No description provided for @focusSchedulesSection.
  ///
  /// In id, this message translates to:
  /// **'JADWAL FOKUS'**
  String get focusSchedulesSection;

  /// No description provided for @focusAddSchedule.
  ///
  /// In id, this message translates to:
  /// **'Tambah Jadwal'**
  String get focusAddSchedule;

  /// No description provided for @focusBlockedApps.
  ///
  /// In id, this message translates to:
  /// **'Aplikasi Diblokir'**
  String get focusBlockedApps;

  /// No description provided for @focusAllowedApps.
  ///
  /// In id, this message translates to:
  /// **'Aplikasi Diizinkan (Pengecualian)'**
  String get focusAllowedApps;

  /// No description provided for @focusQuickStart.
  ///
  /// In id, this message translates to:
  /// **'Mulai Fokus Cepat'**
  String get focusQuickStart;

  /// No description provided for @focusEndSession.
  ///
  /// In id, this message translates to:
  /// **'Akhiri Sesi'**
  String get focusEndSession;

  /// No description provided for @settingsNotificationsSection.
  ///
  /// In id, this message translates to:
  /// **'NOTIFIKASI & PENGINGAT'**
  String get settingsNotificationsSection;

  /// No description provided for @settingsRemindersToggle.
  ///
  /// In id, this message translates to:
  /// **'Pengingat Tugas'**
  String get settingsRemindersToggle;

  /// No description provided for @settingsFocusNotifications.
  ///
  /// In id, this message translates to:
  /// **'Notifikasi Mode Fokus'**
  String get settingsFocusNotifications;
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
      <String>['id'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'id':
      return AppLocalizationsId();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
