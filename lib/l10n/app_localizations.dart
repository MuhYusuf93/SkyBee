import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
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

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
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
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('id'),
  ];

  /// No description provided for @attendanceAdministration.
  ///
  /// In en, this message translates to:
  /// **'Leave and overtime decisions'**
  String get attendanceAdministration;

  /// No description provided for @attendanceVerify.
  ///
  /// In en, this message translates to:
  /// **'Verify identity'**
  String get attendanceVerify;

  /// No description provided for @attendanceRecorded.
  ///
  /// In en, this message translates to:
  /// **'Attendance recorded'**
  String get attendanceRecorded;

  /// No description provided for @attendanceVerificationSucceeded.
  ///
  /// In en, this message translates to:
  /// **'Identity verified'**
  String get attendanceVerificationSucceeded;

  /// No description provided for @attendanceVerificationExpired.
  ///
  /// In en, this message translates to:
  /// **'Verification expired. Verify your identity again.'**
  String get attendanceVerificationExpired;

  /// No description provided for @attendanceVerificationRemaining.
  ///
  /// In en, this message translates to:
  /// **'{seconds, plural, one{Valid for 1 more second} other{Valid for {seconds} more seconds}}'**
  String attendanceVerificationRemaining(int seconds);

  /// No description provided for @attendanceArrivalRecorded.
  ///
  /// In en, this message translates to:
  /// **'Clock-in recorded'**
  String get attendanceArrivalRecorded;

  /// No description provided for @attendanceDepartureRecorded.
  ///
  /// In en, this message translates to:
  /// **'Clock-out recorded'**
  String get attendanceDepartureRecorded;

  /// No description provided for @attendanceBreakStartRecorded.
  ///
  /// In en, this message translates to:
  /// **'Break start recorded'**
  String get attendanceBreakStartRecorded;

  /// No description provided for @attendanceBreakEndRecorded.
  ///
  /// In en, this message translates to:
  /// **'Break end recorded'**
  String get attendanceBreakEndRecorded;

  /// No description provided for @attendanceSwapRequestedBy.
  ///
  /// In en, this message translates to:
  /// **'Requested by'**
  String get attendanceSwapRequestedBy;

  /// No description provided for @attendanceSwapOwnerInitiative.
  ///
  /// In en, this message translates to:
  /// **'Owner initiative'**
  String get attendanceSwapOwnerInitiative;

  /// No description provided for @attendanceSwapUnknownRequester.
  ///
  /// In en, this message translates to:
  /// **'Requester unknown'**
  String get attendanceSwapUnknownRequester;

  /// No description provided for @attendanceOvertimeOverlap.
  ///
  /// In en, this message translates to:
  /// **'This overtime may cover the same activity as an existing approval. Review the source and enter a separate time interval if appropriate.'**
  String get attendanceOvertimeOverlap;

  /// No description provided for @attendancePartialAbsent.
  ///
  /// In en, this message translates to:
  /// **'Partially absent'**
  String get attendancePartialAbsent;

  /// No description provided for @attendanceLegacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Historical attendance policy unavailable'**
  String get attendanceLegacyPolicy;

  /// No description provided for @attendanceScheduledDays.
  ///
  /// In en, this message translates to:
  /// **'Scheduled employee-days'**
  String get attendanceScheduledDays;

  /// No description provided for @attendanceLeaveDays.
  ///
  /// In en, this message translates to:
  /// **'Days'**
  String get attendanceLeaveDays;

  /// No description provided for @attendanceApprovedRequests.
  ///
  /// In en, this message translates to:
  /// **'approved requests'**
  String get attendanceApprovedRequests;

  /// No description provided for @attendanceSource.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get attendanceSource;

  /// No description provided for @attendanceSourceRevision.
  ///
  /// In en, this message translates to:
  /// **'Source revision'**
  String get attendanceSourceRevision;

  /// No description provided for @attendanceManualDuration.
  ///
  /// In en, this message translates to:
  /// **'Manual duration'**
  String get attendanceManualDuration;

  /// No description provided for @attendanceManualIntervalLabel.
  ///
  /// In en, this message translates to:
  /// **'Separate manual interval'**
  String get attendanceManualIntervalLabel;

  /// No description provided for @attendancePrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous page'**
  String get attendancePrevious;

  /// No description provided for @attendanceFindShift.
  ///
  /// In en, this message translates to:
  /// **'Find a shift template'**
  String get attendanceFindShift;

  /// No description provided for @attendanceFindLeaveType.
  ///
  /// In en, this message translates to:
  /// **'Find a leave type'**
  String get attendanceFindLeaveType;

  /// No description provided for @attendanceAllStates.
  ///
  /// In en, this message translates to:
  /// **'All request statuses'**
  String get attendanceAllStates;

  /// No description provided for @attendanceFilterRequests.
  ///
  /// In en, this message translates to:
  /// **'Filter requests by the selected dates'**
  String get attendanceFilterRequests;

  /// No description provided for @attendanceIntervalStart.
  ///
  /// In en, this message translates to:
  /// **'Separate overtime starts (HH:mm)'**
  String get attendanceIntervalStart;

  /// No description provided for @attendanceIntervalEnd.
  ///
  /// In en, this message translates to:
  /// **'Separate overtime ends (HH:mm)'**
  String get attendanceIntervalEnd;

  /// No description provided for @attendanceReplaceWeek.
  ///
  /// In en, this message translates to:
  /// **'Confirm the full-week copy. Each row shows the current target plan and its replacement, including empty days.'**
  String get attendanceReplaceWeek;

  /// No description provided for @attendancePaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get attendancePaid;

  /// No description provided for @attendanceUnpaid.
  ///
  /// In en, this message translates to:
  /// **'Unpaid'**
  String get attendanceUnpaid;

  /// No description provided for @attendanceManualInterval.
  ///
  /// In en, this message translates to:
  /// **'Record a completed attendance interval'**
  String get attendanceManualInterval;

  /// No description provided for @attendanceCardUseAttendance.
  ///
  /// In en, this message translates to:
  /// **'Scan this employee card on the Attendance screen.'**
  String get attendanceCardUseAttendance;

  /// No description provided for @attendanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Attendance'**
  String get attendanceTitle;

  /// No description provided for @attendanceToday.
  ///
  /// In en, this message translates to:
  /// **'Daily attendance'**
  String get attendanceToday;

  /// No description provided for @attendanceFirstEvent.
  ///
  /// In en, this message translates to:
  /// **'First event'**
  String get attendanceFirstEvent;

  /// No description provided for @attendanceLastEvent.
  ///
  /// In en, this message translates to:
  /// **'Latest event'**
  String get attendanceLastEvent;

  /// No description provided for @attendanceHistory.
  ///
  /// In en, this message translates to:
  /// **'Attendance history and reports'**
  String get attendanceHistory;

  /// No description provided for @attendanceSettings.
  ///
  /// In en, this message translates to:
  /// **'Attendance settings'**
  String get attendanceSettings;

  /// No description provided for @attendanceMode.
  ///
  /// In en, this message translates to:
  /// **'Work mode'**
  String get attendanceMode;

  /// No description provided for @attendanceSchedules.
  ///
  /// In en, this message translates to:
  /// **'Work schedules'**
  String get attendanceSchedules;

  /// No description provided for @attendanceShifts.
  ///
  /// In en, this message translates to:
  /// **'Work shifts'**
  String get attendanceShifts;

  /// No description provided for @attendanceBreaks.
  ///
  /// In en, this message translates to:
  /// **'Breaks'**
  String get attendanceBreaks;

  /// No description provided for @attendanceLeaveRequests.
  ///
  /// In en, this message translates to:
  /// **'Leave and absences'**
  String get attendanceLeaveRequests;

  /// No description provided for @attendanceOvertime.
  ///
  /// In en, this message translates to:
  /// **'Overtime'**
  String get attendanceOvertime;

  /// No description provided for @attendanceMode_free.
  ///
  /// In en, this message translates to:
  /// **'Flexible'**
  String get attendanceMode_free;

  /// No description provided for @attendanceMode_fixed.
  ///
  /// In en, this message translates to:
  /// **'Fixed schedule'**
  String get attendanceMode_fixed;

  /// No description provided for @attendanceMode_shift.
  ///
  /// In en, this message translates to:
  /// **'Shift work'**
  String get attendanceMode_shift;

  /// No description provided for @attendanceArrive.
  ///
  /// In en, this message translates to:
  /// **'Clock in'**
  String get attendanceArrive;

  /// No description provided for @attendanceLeave.
  ///
  /// In en, this message translates to:
  /// **'Clock out'**
  String get attendanceLeave;

  /// No description provided for @attendanceBreakStart.
  ///
  /// In en, this message translates to:
  /// **'Start break'**
  String get attendanceBreakStart;

  /// No description provided for @attendanceBreakEnd.
  ///
  /// In en, this message translates to:
  /// **'End break'**
  String get attendanceBreakEnd;

  /// No description provided for @attendanceAsOwner.
  ///
  /// In en, this message translates to:
  /// **'Use linked Owner account'**
  String get attendanceAsOwner;

  /// No description provided for @attendanceCodeOrCard.
  ///
  /// In en, this message translates to:
  /// **'Employee code or scan card'**
  String get attendanceCodeOrCard;

  /// No description provided for @attendancePin.
  ///
  /// In en, this message translates to:
  /// **'Attendance PIN'**
  String get attendancePin;

  /// No description provided for @attendanceCardPin.
  ///
  /// In en, this message translates to:
  /// **'Require PIN after a card scan'**
  String get attendanceCardPin;

  /// No description provided for @attendanceCardHelp.
  ///
  /// In en, this message translates to:
  /// **'A card identifies a profile. The PIN verifies attendance access.'**
  String get attendanceCardHelp;

  /// No description provided for @attendanceState_working.
  ///
  /// In en, this message translates to:
  /// **'Working'**
  String get attendanceState_working;

  /// No description provided for @attendanceState_resting.
  ///
  /// In en, this message translates to:
  /// **'On a break'**
  String get attendanceState_resting;

  /// No description provided for @attendanceState_closed.
  ///
  /// In en, this message translates to:
  /// **'Session complete'**
  String get attendanceState_closed;

  /// No description provided for @attendanceState_reversed.
  ///
  /// In en, this message translates to:
  /// **'Session reversed'**
  String get attendanceState_reversed;

  /// No description provided for @attendanceStateLabel.
  ///
  /// In en, this message translates to:
  /// **'Session status'**
  String get attendanceStateLabel;

  /// No description provided for @attendanceShowActions.
  ///
  /// In en, this message translates to:
  /// **'Show all actions'**
  String get attendanceShowActions;

  /// No description provided for @attendanceEmployeeRequired.
  ///
  /// In en, this message translates to:
  /// **'Enable Employee Management first.'**
  String get attendanceEmployeeRequired;

  /// No description provided for @attendanceDisabled.
  ///
  /// In en, this message translates to:
  /// **'This feature is disabled.'**
  String get attendanceDisabled;

  /// No description provided for @attendanceInvalidPolicy.
  ///
  /// In en, this message translates to:
  /// **'The selected mode and features require other settings.'**
  String get attendanceInvalidPolicy;

  /// No description provided for @attendanceChanged.
  ///
  /// In en, this message translates to:
  /// **'Data or access changed. Refresh and try again.'**
  String get attendanceChanged;

  /// No description provided for @attendanceEmployeeIneligible.
  ///
  /// In en, this message translates to:
  /// **'The employee is ineligible on that work date.'**
  String get attendanceEmployeeIneligible;

  /// No description provided for @attendanceFinishOpenSessions.
  ///
  /// In en, this message translates to:
  /// **'Resolve active attendance sessions before disabling attendance.'**
  String get attendanceFinishOpenSessions;

  /// No description provided for @attendanceResolveRequests.
  ///
  /// In en, this message translates to:
  /// **'Resolve open requests before disabling this feature.'**
  String get attendanceResolveRequests;

  /// No description provided for @attendanceCredentialInvalid.
  ///
  /// In en, this message translates to:
  /// **'The code, card, or PIN did not match. Wait if attempts are limited.'**
  String get attendanceCredentialInvalid;

  /// No description provided for @attendancePinFormat.
  ///
  /// In en, this message translates to:
  /// **'Use a 6–10 digit attendance PIN.'**
  String get attendancePinFormat;

  /// No description provided for @attendanceReasonRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a reason of 1–500 characters.'**
  String get attendanceReasonRequired;

  /// No description provided for @attendanceOwnerReview.
  ///
  /// In en, this message translates to:
  /// **'Owner review required'**
  String get attendanceOwnerReview;

  /// No description provided for @attendanceEventOrder.
  ///
  /// In en, this message translates to:
  /// **'Attendance times are out of order. Check the clock or ask the Owner to correct them.'**
  String get attendanceEventOrder;

  /// No description provided for @attendanceEventState.
  ///
  /// In en, this message translates to:
  /// **'This action is unavailable in the current state. End the break before clocking out.'**
  String get attendanceEventState;

  /// No description provided for @attendanceSessionOverlap.
  ///
  /// In en, this message translates to:
  /// **'Attendance sessions overlap.'**
  String get attendanceSessionOverlap;

  /// No description provided for @attendanceScheduleOverlap.
  ///
  /// In en, this message translates to:
  /// **'Work schedules overlap, including across days.'**
  String get attendanceScheduleOverlap;

  /// No description provided for @attendanceInvalidShift.
  ///
  /// In en, this message translates to:
  /// **'Check the shift name, hours, and policy.'**
  String get attendanceInvalidShift;

  /// No description provided for @attendanceInvalidSchedule.
  ///
  /// In en, this message translates to:
  /// **'Check the selected period, employees, and shifts.'**
  String get attendanceInvalidSchedule;

  /// No description provided for @attendanceInvalidTime.
  ///
  /// In en, this message translates to:
  /// **'This action requires a valid date and time.'**
  String get attendanceInvalidTime;

  /// No description provided for @attendanceInvalidLeave.
  ///
  /// In en, this message translates to:
  /// **'Check the leave type, date range, and portion.'**
  String get attendanceInvalidLeave;

  /// No description provided for @attendanceLeaveOverlap.
  ///
  /// In en, this message translates to:
  /// **'Approved leave intervals overlap.'**
  String get attendanceLeaveOverlap;

  /// No description provided for @attendanceInvalidQuota.
  ///
  /// In en, this message translates to:
  /// **'The leave allowance is insufficient or invalid.'**
  String get attendanceInvalidQuota;

  /// No description provided for @attendanceCashierOpen.
  ///
  /// In en, this message translates to:
  /// **'A cashier session is open. Manage it in Cash Recording.'**
  String get attendanceCashierOpen;

  /// No description provided for @attendanceCashierMissing.
  ///
  /// In en, this message translates to:
  /// **'The linked Owner has no active attendance session.'**
  String get attendanceCashierMissing;

  /// No description provided for @attendanceCashierRequired.
  ///
  /// In en, this message translates to:
  /// **'Require attendance before opening a cashier session'**
  String get attendanceCashierRequired;

  /// No description provided for @attendanceCashierWarning.
  ///
  /// In en, this message translates to:
  /// **'Warn when attendance is missing'**
  String get attendanceCashierWarning;

  /// No description provided for @attendanceCashierShortcut.
  ///
  /// In en, this message translates to:
  /// **'Attendance shortcut when opening a cashier session'**
  String get attendanceCashierShortcut;

  /// No description provided for @attendanceCashierOverride.
  ///
  /// In en, this message translates to:
  /// **'Reason for Owner override'**
  String get attendanceCashierOverride;

  /// No description provided for @attendanceSharedRole.
  ///
  /// In en, this message translates to:
  /// **'Shared accounts do not identify individual employees. Individual checks apply to the linked Owner.'**
  String get attendanceSharedRole;

  /// No description provided for @attendanceFrom.
  ///
  /// In en, this message translates to:
  /// **'From date'**
  String get attendanceFrom;

  /// No description provided for @attendanceTo.
  ///
  /// In en, this message translates to:
  /// **'To date'**
  String get attendanceTo;

  /// No description provided for @attendanceAllEmployees.
  ///
  /// In en, this message translates to:
  /// **'All employees'**
  String get attendanceAllEmployees;

  /// No description provided for @attendanceChooseEmployee.
  ///
  /// In en, this message translates to:
  /// **'Select employee'**
  String get attendanceChooseEmployee;

  /// No description provided for @attendanceNoData.
  ///
  /// In en, this message translates to:
  /// **'No records match this selection.'**
  String get attendanceNoData;

  /// No description provided for @attendanceMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get attendanceMore;

  /// No description provided for @attendanceManual.
  ///
  /// In en, this message translates to:
  /// **'Manual attendance'**
  String get attendanceManual;

  /// No description provided for @attendanceAction.
  ///
  /// In en, this message translates to:
  /// **'Attendance action'**
  String get attendanceAction;

  /// No description provided for @attendanceActualDate.
  ///
  /// In en, this message translates to:
  /// **'Event date'**
  String get attendanceActualDate;

  /// No description provided for @attendanceActualTime.
  ///
  /// In en, this message translates to:
  /// **'Event time'**
  String get attendanceActualTime;

  /// No description provided for @attendanceReason.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get attendanceReason;

  /// No description provided for @attendanceCorrectEvent.
  ///
  /// In en, this message translates to:
  /// **'Select an event to correct'**
  String get attendanceCorrectEvent;

  /// No description provided for @attendanceReverse.
  ///
  /// In en, this message translates to:
  /// **'Reverse session with reason'**
  String get attendanceReverse;

  /// No description provided for @attendanceMethod_pin.
  ///
  /// In en, this message translates to:
  /// **'Attendance PIN'**
  String get attendanceMethod_pin;

  /// No description provided for @attendanceMethod_card.
  ///
  /// In en, this message translates to:
  /// **'Attendance card'**
  String get attendanceMethod_card;

  /// No description provided for @attendanceMethod_ownerAccount.
  ///
  /// In en, this message translates to:
  /// **'Owner account'**
  String get attendanceMethod_ownerAccount;

  /// No description provided for @attendanceMethod_manual.
  ///
  /// In en, this message translates to:
  /// **'Manual entry by Owner'**
  String get attendanceMethod_manual;

  /// No description provided for @attendanceCredentials.
  ///
  /// In en, this message translates to:
  /// **'Attendance PINs and cards'**
  String get attendanceCredentials;

  /// No description provided for @attendanceCredentialSaved.
  ///
  /// In en, this message translates to:
  /// **'Employee attendance credentials saved.'**
  String get attendanceCredentialSaved;

  /// No description provided for @attendanceSavePin.
  ///
  /// In en, this message translates to:
  /// **'Save attendance PIN'**
  String get attendanceSavePin;

  /// No description provided for @attendanceRevokePin.
  ///
  /// In en, this message translates to:
  /// **'Revoke attendance PIN'**
  String get attendanceRevokePin;

  /// No description provided for @attendanceRotateCard.
  ///
  /// In en, this message translates to:
  /// **'Issue a new card'**
  String get attendanceRotateCard;

  /// No description provided for @attendanceRevokeCard.
  ///
  /// In en, this message translates to:
  /// **'Revoke card'**
  String get attendanceRevokeCard;

  /// No description provided for @attendanceSaveCard.
  ///
  /// In en, this message translates to:
  /// **'Export card PDF'**
  String get attendanceSaveCard;

  /// No description provided for @attendanceAssignment.
  ///
  /// In en, this message translates to:
  /// **'Pattern, extra shift, or override'**
  String get attendanceAssignment;

  /// No description provided for @attendanceAssign_pattern.
  ///
  /// In en, this message translates to:
  /// **'Weekly pattern'**
  String get attendanceAssign_pattern;

  /// No description provided for @attendanceAssign_extra.
  ///
  /// In en, this message translates to:
  /// **'Extra shift'**
  String get attendanceAssign_extra;

  /// No description provided for @attendanceAssign_override.
  ///
  /// In en, this message translates to:
  /// **'Single-date override'**
  String get attendanceAssign_override;

  /// No description provided for @attendanceAssign_holiday.
  ///
  /// In en, this message translates to:
  /// **'Day off'**
  String get attendanceAssign_holiday;

  /// No description provided for @attendanceNewShift.
  ///
  /// In en, this message translates to:
  /// **'Add shift template'**
  String get attendanceNewShift;

  /// No description provided for @attendanceShiftName.
  ///
  /// In en, this message translates to:
  /// **'Shift name'**
  String get attendanceShiftName;

  /// No description provided for @attendanceRetireAssignment.
  ///
  /// In en, this message translates to:
  /// **'End assignment'**
  String get attendanceRetireAssignment;

  /// No description provided for @attendanceOvernight.
  ///
  /// In en, this message translates to:
  /// **'The shift ends on the following day.'**
  String get attendanceOvernight;

  /// No description provided for @attendanceBreak_none.
  ///
  /// In en, this message translates to:
  /// **'No deduction'**
  String get attendanceBreak_none;

  /// No description provided for @attendanceBreak_fixed.
  ///
  /// In en, this message translates to:
  /// **'Fixed duration'**
  String get attendanceBreak_fixed;

  /// No description provided for @attendanceBreak_actual.
  ///
  /// In en, this message translates to:
  /// **'Record actual breaks'**
  String get attendanceBreak_actual;

  /// No description provided for @attendanceBreakMinutes.
  ///
  /// In en, this message translates to:
  /// **'Break duration (minutes)'**
  String get attendanceBreakMinutes;

  /// No description provided for @attendanceLateGrace.
  ///
  /// In en, this message translates to:
  /// **'Late arrival grace (minutes)'**
  String get attendanceLateGrace;

  /// No description provided for @attendanceEarlyGrace.
  ///
  /// In en, this message translates to:
  /// **'Early departure grace (minutes)'**
  String get attendanceEarlyGrace;

  /// No description provided for @attendanceWeek.
  ///
  /// In en, this message translates to:
  /// **'View seven days'**
  String get attendanceWeek;

  /// No description provided for @attendanceCopyWeek.
  ///
  /// In en, this message translates to:
  /// **'Copy source week'**
  String get attendanceCopyWeek;

  /// No description provided for @attendanceSwap.
  ///
  /// In en, this message translates to:
  /// **'Approve shift swap'**
  String get attendanceSwap;

  /// No description provided for @attendancePresence.
  ///
  /// In en, this message translates to:
  /// **'Attendance duration'**
  String get attendancePresence;

  /// No description provided for @attendancePresent.
  ///
  /// In en, this message translates to:
  /// **'Present'**
  String get attendancePresent;

  /// No description provided for @attendanceNotYet.
  ///
  /// In en, this message translates to:
  /// **'Not yet present'**
  String get attendanceNotYet;

  /// No description provided for @attendanceAbsent.
  ///
  /// In en, this message translates to:
  /// **'Absent'**
  String get attendanceAbsent;

  /// No description provided for @attendanceIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Incomplete attendance'**
  String get attendanceIncomplete;

  /// No description provided for @attendanceOutsideSchedule.
  ///
  /// In en, this message translates to:
  /// **'Outside planned schedule'**
  String get attendanceOutsideSchedule;

  /// No description provided for @attendanceLate.
  ///
  /// In en, this message translates to:
  /// **'Late arrival'**
  String get attendanceLate;

  /// No description provided for @attendanceEarly.
  ///
  /// In en, this message translates to:
  /// **'Early departure'**
  String get attendanceEarly;

  /// No description provided for @attendanceNet.
  ///
  /// In en, this message translates to:
  /// **'Net work duration'**
  String get attendanceNet;

  /// No description provided for @attendanceOvertimeApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved overtime'**
  String get attendanceOvertimeApproved;

  /// No description provided for @attendanceOvertimeCandidate.
  ///
  /// In en, this message translates to:
  /// **'Overtime candidate'**
  String get attendanceOvertimeCandidate;

  /// No description provided for @attendanceReviewLabel.
  ///
  /// In en, this message translates to:
  /// **'Review flags'**
  String get attendanceReviewLabel;

  /// No description provided for @attendanceTotal.
  ///
  /// In en, this message translates to:
  /// **'Total effective sessions'**
  String get attendanceTotal;

  /// No description provided for @attendanceMinutes.
  ///
  /// In en, this message translates to:
  /// **'Duration (minutes)'**
  String get attendanceMinutes;

  /// No description provided for @attendanceUseSession.
  ///
  /// In en, this message translates to:
  /// **'Use attendance session'**
  String get attendanceUseSession;

  /// No description provided for @attendanceRequest.
  ///
  /// In en, this message translates to:
  /// **'Save request'**
  String get attendanceRequest;

  /// No description provided for @attendanceLeavePortion.
  ///
  /// In en, this message translates to:
  /// **'Day portion'**
  String get attendanceLeavePortion;

  /// No description provided for @attendancePortion_full.
  ///
  /// In en, this message translates to:
  /// **'Full day'**
  String get attendancePortion_full;

  /// No description provided for @attendancePortion_morning.
  ///
  /// In en, this message translates to:
  /// **'First half'**
  String get attendancePortion_morning;

  /// No description provided for @attendancePortion_afternoon.
  ///
  /// In en, this message translates to:
  /// **'Second half'**
  String get attendancePortion_afternoon;

  /// No description provided for @attendanceLeaveType.
  ///
  /// In en, this message translates to:
  /// **'Leave type'**
  String get attendanceLeaveType;

  /// No description provided for @attendanceLeavePolicy.
  ///
  /// In en, this message translates to:
  /// **'Leave types and allowances'**
  String get attendanceLeavePolicy;

  /// No description provided for @attendanceLeavePaid.
  ///
  /// In en, this message translates to:
  /// **'Paid leave metadata'**
  String get attendanceLeavePaid;

  /// No description provided for @attendanceQuota.
  ///
  /// In en, this message translates to:
  /// **'Leave allowance'**
  String get attendanceQuota;

  /// No description provided for @attendanceSaveType.
  ///
  /// In en, this message translates to:
  /// **'Save leave type'**
  String get attendanceSaveType;

  /// No description provided for @attendanceYear.
  ///
  /// In en, this message translates to:
  /// **'Allowance year'**
  String get attendanceYear;

  /// No description provided for @attendanceHalfDays.
  ///
  /// In en, this message translates to:
  /// **'Allowance in half-days'**
  String get attendanceHalfDays;

  /// No description provided for @attendanceCategory_permission.
  ///
  /// In en, this message translates to:
  /// **'Authorized absence'**
  String get attendanceCategory_permission;

  /// No description provided for @attendanceCategory_sick.
  ///
  /// In en, this message translates to:
  /// **'Sick leave'**
  String get attendanceCategory_sick;

  /// No description provided for @attendanceCategory_leave.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get attendanceCategory_leave;

  /// No description provided for @attendanceCategory_fieldWork.
  ///
  /// In en, this message translates to:
  /// **'Field work'**
  String get attendanceCategory_fieldWork;

  /// No description provided for @attendanceCategory_holiday.
  ///
  /// In en, this message translates to:
  /// **'Holiday'**
  String get attendanceCategory_holiday;

  /// No description provided for @attendanceDecision_draft.
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get attendanceDecision_draft;

  /// No description provided for @attendanceDecision_pending.
  ///
  /// In en, this message translates to:
  /// **'Pending approval'**
  String get attendanceDecision_pending;

  /// No description provided for @attendanceDecision_approved.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get attendanceDecision_approved;

  /// No description provided for @attendanceDecision_rejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get attendanceDecision_rejected;

  /// No description provided for @attendanceDecision_cancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get attendanceDecision_cancelled;

  /// No description provided for @backupAttendanceHistoryInvalid.
  ///
  /// In en, this message translates to:
  /// **'Attendance history in the backup is inconsistent.'**
  String get backupAttendanceHistoryInvalid;

  /// No description provided for @employeeManagement.
  ///
  /// In en, this message translates to:
  /// **'Employee Management'**
  String get employeeManagement;

  /// No description provided for @employeeSettingsHelp.
  ///
  /// In en, this message translates to:
  /// **'Enable the employee directory in Management. Profiles and history are retained when the feature is turned off.'**
  String get employeeSettingsHelp;

  /// No description provided for @employeeActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get employeeActive;

  /// No description provided for @employeeInactive.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get employeeInactive;

  /// No description provided for @employeeEnded.
  ///
  /// In en, this message translates to:
  /// **'Employment ended'**
  String get employeeEnded;

  /// No description provided for @employeeArchived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get employeeArchived;

  /// No description provided for @employeeAll.
  ///
  /// In en, this message translates to:
  /// **'All statuses'**
  String get employeeAll;

  /// No description provided for @employeePermanent.
  ///
  /// In en, this message translates to:
  /// **'Permanent'**
  String get employeePermanent;

  /// No description provided for @employeeContract.
  ///
  /// In en, this message translates to:
  /// **'Contract'**
  String get employeeContract;

  /// No description provided for @employeeDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get employeeDaily;

  /// No description provided for @employeePartTime.
  ///
  /// In en, this message translates to:
  /// **'Part-time'**
  String get employeePartTime;

  /// No description provided for @employeeAllTypes.
  ///
  /// In en, this message translates to:
  /// **'All work types'**
  String get employeeAllTypes;

  /// No description provided for @employeeSearch.
  ///
  /// In en, this message translates to:
  /// **'Search name, code or job title'**
  String get employeeSearch;

  /// No description provided for @employeeJobFilter.
  ///
  /// In en, this message translates to:
  /// **'Filter by job title'**
  String get employeeJobFilter;

  /// No description provided for @employeeAdd.
  ///
  /// In en, this message translates to:
  /// **'Add employee'**
  String get employeeAdd;

  /// No description provided for @employeeRefresh.
  ///
  /// In en, this message translates to:
  /// **'Reload'**
  String get employeeRefresh;

  /// No description provided for @employeeEmpty.
  ///
  /// In en, this message translates to:
  /// **'No matching employees.'**
  String get employeeEmpty;

  /// No description provided for @employeeMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get employeeMore;

  /// No description provided for @employeeOwnerLinked.
  ///
  /// In en, this message translates to:
  /// **'Linked to the Owner account'**
  String get employeeOwnerLinked;

  /// No description provided for @employeeEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get employeeEdit;

  /// No description provided for @employeeName.
  ///
  /// In en, this message translates to:
  /// **'Employee name'**
  String get employeeName;

  /// No description provided for @employeeOptionalDetails.
  ///
  /// In en, this message translates to:
  /// **'Optional details'**
  String get employeeOptionalDetails;

  /// No description provided for @employeeCodeOptional.
  ///
  /// In en, this message translates to:
  /// **'Code (leave blank to generate)'**
  String get employeeCodeOptional;

  /// No description provided for @employeeCode.
  ///
  /// In en, this message translates to:
  /// **'Employee code'**
  String get employeeCode;

  /// No description provided for @employeeStartDate.
  ///
  /// In en, this message translates to:
  /// **'Employment start date'**
  String get employeeStartDate;

  /// No description provided for @employeeEndDate.
  ///
  /// In en, this message translates to:
  /// **'First day of ended employment'**
  String get employeeEndDate;

  /// No description provided for @employeeProfileEffectiveDate.
  ///
  /// In en, this message translates to:
  /// **'Effective date for profile edits'**
  String get employeeProfileEffectiveDate;

  /// No description provided for @employeeDateDefaultToday.
  ///
  /// In en, this message translates to:
  /// **'Today at the store'**
  String get employeeDateDefaultToday;

  /// No description provided for @employeeHistoryStartCorrection.
  ///
  /// In en, this message translates to:
  /// **'Corrected employment start date'**
  String get employeeHistoryStartCorrection;

  /// No description provided for @employeeDateCorrectionHelp.
  ///
  /// In en, this message translates to:
  /// **'Date corrections update the work period. Earlier revisions stay visible in Employment History.'**
  String get employeeDateCorrectionHelp;

  /// No description provided for @employeeCorrectionOwnDate.
  ///
  /// In en, this message translates to:
  /// **'Clear the profile effective date when correcting only the employment start date.'**
  String get employeeCorrectionOwnDate;

  /// No description provided for @employeePhone.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get employeePhone;

  /// No description provided for @employeeJob.
  ///
  /// In en, this message translates to:
  /// **'Job title'**
  String get employeeJob;

  /// No description provided for @employeeJobExamples.
  ///
  /// In en, this message translates to:
  /// **'Examples: Cashier, Warehouse, Administration'**
  String get employeeJobExamples;

  /// No description provided for @employeeWorkType.
  ///
  /// In en, this message translates to:
  /// **'Work type'**
  String get employeeWorkType;

  /// No description provided for @employeeUnspecified.
  ///
  /// In en, this message translates to:
  /// **'Unspecified'**
  String get employeeUnspecified;

  /// No description provided for @employeeNotes.
  ///
  /// In en, this message translates to:
  /// **'Administrative notes'**
  String get employeeNotes;

  /// No description provided for @employeeDateCorrectionReason.
  ///
  /// In en, this message translates to:
  /// **'Reason for changing an employment date or backdating an edit'**
  String get employeeDateCorrectionReason;

  /// No description provided for @employeeSaved.
  ///
  /// In en, this message translates to:
  /// **'Employee changes saved.'**
  String get employeeSaved;

  /// No description provided for @employeeSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get employeeSaving;

  /// No description provided for @employeeDetail.
  ///
  /// In en, this message translates to:
  /// **'Employee Details'**
  String get employeeDetail;

  /// No description provided for @employeeUnarchive.
  ///
  /// In en, this message translates to:
  /// **'Restore from archive'**
  String get employeeUnarchive;

  /// No description provided for @employeeDeactivate.
  ///
  /// In en, this message translates to:
  /// **'Deactivate'**
  String get employeeDeactivate;

  /// No description provided for @employeeReactivate.
  ///
  /// In en, this message translates to:
  /// **'Reactivate'**
  String get employeeReactivate;

  /// No description provided for @employeeEnd.
  ///
  /// In en, this message translates to:
  /// **'End employment'**
  String get employeeEnd;

  /// No description provided for @employeeCorrectEnd.
  ///
  /// In en, this message translates to:
  /// **'Correct employment end date'**
  String get employeeCorrectEnd;

  /// No description provided for @employeeArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get employeeArchive;

  /// No description provided for @employeeRehire.
  ///
  /// In en, this message translates to:
  /// **'Rehire'**
  String get employeeRehire;

  /// No description provided for @employeeAccount.
  ///
  /// In en, this message translates to:
  /// **'User account link'**
  String get employeeAccount;

  /// No description provided for @employeeNoAccount.
  ///
  /// In en, this message translates to:
  /// **'No linked account'**
  String get employeeNoAccount;

  /// No description provided for @employeeAccountHelp.
  ///
  /// In en, this message translates to:
  /// **'You can link the Owner account if one person uses it. Shared cashier and warehouse access is ineligible. Manage app access in Store Settings and Security.'**
  String get employeeAccountHelp;

  /// No description provided for @employeeLink.
  ///
  /// In en, this message translates to:
  /// **'Link Owner account'**
  String get employeeLink;

  /// No description provided for @employeeUnlink.
  ///
  /// In en, this message translates to:
  /// **'Unlink account'**
  String get employeeUnlink;

  /// No description provided for @employeeHistory.
  ///
  /// In en, this message translates to:
  /// **'Employment History'**
  String get employeeHistory;

  /// No description provided for @employeeHistoryCreated.
  ///
  /// In en, this message translates to:
  /// **'Profile created'**
  String get employeeHistoryCreated;

  /// No description provided for @employeeHistoryStatus.
  ///
  /// In en, this message translates to:
  /// **'Status or period changed'**
  String get employeeHistoryStatus;

  /// No description provided for @employeeHistoryArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive status changed'**
  String get employeeHistoryArchive;

  /// No description provided for @employeeEffectiveDate.
  ///
  /// In en, this message translates to:
  /// **'Effective date'**
  String get employeeEffectiveDate;

  /// No description provided for @employeeRecordedAt.
  ///
  /// In en, this message translates to:
  /// **'Recorded (UTC)'**
  String get employeeRecordedAt;

  /// No description provided for @employeeRecordedBy.
  ///
  /// In en, this message translates to:
  /// **'Recorded by'**
  String get employeeRecordedBy;

  /// No description provided for @employeeReason.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get employeeReason;

  /// No description provided for @employeeAccessWarning.
  ///
  /// In en, this message translates to:
  /// **'This profile is linked to the Owner account, which still has access. This action ends the profile link. Owner access and credentials remain valid.'**
  String get employeeAccessWarning;

  /// No description provided for @employeeDrawerWarning.
  ///
  /// In en, this message translates to:
  /// **'A store cash drawer session is open. Review it in Cash History and follow the cashier procedure.'**
  String get employeeDrawerWarning;

  /// No description provided for @employeeKeepOwnerAccess.
  ///
  /// In en, this message translates to:
  /// **'Keep Owner access and end the profile link'**
  String get employeeKeepOwnerAccess;

  /// No description provided for @employeeDisabled.
  ///
  /// In en, this message translates to:
  /// **'Employee Management is off. Enable it in Store Settings.'**
  String get employeeDisabled;

  /// No description provided for @employeeNameInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter an employee name with 1–120 characters.'**
  String get employeeNameInvalid;

  /// No description provided for @employeeChanged.
  ///
  /// In en, this message translates to:
  /// **'Employee data changed. Reopen the profile before trying again.'**
  String get employeeChanged;

  /// No description provided for @employeeDateInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid calendar date and check employment period order. Use YYYY-MM-DD through today.'**
  String get employeeDateInvalid;

  /// No description provided for @employeeLifecycleInvalid.
  ///
  /// In en, this message translates to:
  /// **'This status change is unavailable for the current profile.'**
  String get employeeLifecycleInvalid;

  /// No description provided for @employeeConfirmAccess.
  ///
  /// In en, this message translates to:
  /// **'Confirm how to handle the Owner account link before saving.'**
  String get employeeConfirmAccess;

  /// No description provided for @employeeLinkIneligible.
  ///
  /// In en, this message translates to:
  /// **'An account can only be linked to an active employee.'**
  String get employeeLinkIneligible;

  /// No description provided for @employeeOwnerAlreadyLinked.
  ///
  /// In en, this message translates to:
  /// **'The Owner account is linked to another profile. Unlink it there first.'**
  String get employeeOwnerAlreadyLinked;

  /// No description provided for @employeeEffectiveOrder.
  ///
  /// In en, this message translates to:
  /// **'The effective date precedes the latest change. Check Employment History.'**
  String get employeeEffectiveOrder;

  /// No description provided for @employeeMissing.
  ///
  /// In en, this message translates to:
  /// **'Employee profile was not found.'**
  String get employeeMissing;

  /// No description provided for @employeeCodeInvalid.
  ///
  /// In en, this message translates to:
  /// **'Use 1–32 letters A–Z, digits, underscores or hyphens for the code.'**
  String get employeeCodeInvalid;

  /// No description provided for @employeeCodeDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Another employee uses this code or has used it in the past.'**
  String get employeeCodeDuplicate;

  /// No description provided for @employeePhoneInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid phone number or leave the field blank.'**
  String get employeePhoneInvalid;

  /// No description provided for @employeeDetailsInvalid.
  ///
  /// In en, this message translates to:
  /// **'Job titles can be up to 80 characters and notes up to 1,000 characters.'**
  String get employeeDetailsInvalid;

  /// No description provided for @employeeReasonInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a clear reason of up to 500 characters.'**
  String get employeeReasonInvalid;

  /// No description provided for @backupEmployeeHistoryInvalid.
  ///
  /// In en, this message translates to:
  /// **'Employee history in the backup is inconsistent.'**
  String get backupEmployeeHistoryInvalid;

  /// No description provided for @investorTitle.
  ///
  /// In en, this message translates to:
  /// **'Investors & Partnerships'**
  String get investorTitle;

  /// No description provided for @investorStart.
  ///
  /// In en, this message translates to:
  /// **'Period start date'**
  String get investorStart;

  /// No description provided for @investorEnd.
  ///
  /// In en, this message translates to:
  /// **'Period end date'**
  String get investorEnd;

  /// No description provided for @investorState_determined.
  ///
  /// In en, this message translates to:
  /// **'Determined'**
  String get investorState_determined;

  /// No description provided for @investorState_partial.
  ///
  /// In en, this message translates to:
  /// **'Partially paid'**
  String get investorState_partial;

  /// No description provided for @investorState_paid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get investorState_paid;

  /// No description provided for @investorState_reversed.
  ///
  /// In en, this message translates to:
  /// **'Reversed'**
  String get investorState_reversed;

  /// No description provided for @investorSettings.
  ///
  /// In en, this message translates to:
  /// **'Investor & Partnership Settings'**
  String get investorSettings;

  /// No description provided for @investorUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Investors & Partnerships requires finance activation and the appropriate store option.'**
  String get investorUnavailable;

  /// No description provided for @investorHistoricalUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Use a documented agreement for a period that ended before the recorded archive or role change. Review the agreement and dates before continuing.'**
  String get investorHistoricalUnsupported;

  /// No description provided for @investorHistoricalConfirm.
  ///
  /// In en, this message translates to:
  /// **'I confirm these participants are included only to settle rights under the selected agreement for this historical period.'**
  String get investorHistoricalConfirm;

  /// No description provided for @investorUnpaidProfileWarning.
  ///
  /// In en, this message translates to:
  /// **'This participant has unpaid distributions. They can still be settled after archiving or changing the role.'**
  String get investorUnpaidProfileWarning;

  /// No description provided for @investorCurrentAgreementWarning.
  ///
  /// In en, this message translates to:
  /// **'A current agreement still records rights for this participant. Review or supersede that agreement separately. Undetermined rights are not yet payable.'**
  String get investorCurrentAgreementWarning;

  /// No description provided for @investorProfileRightsWarning.
  ///
  /// In en, this message translates to:
  /// **'Review unpaid decisions and applicable agreements before saving. Archiving or changing roles leaves recorded obligations and unsuperseded agreements in place. An undetermined share is not yet payable.'**
  String get investorProfileRightsWarning;

  /// No description provided for @investorDetailStatus.
  ///
  /// In en, this message translates to:
  /// **'Detail rows by current participant status'**
  String get investorDetailStatus;

  /// No description provided for @investorWholeBusinessTotals.
  ///
  /// In en, this message translates to:
  /// **'Whole-business totals and any charts include all participants at the selected cutoff.'**
  String get investorWholeBusinessTotals;

  /// No description provided for @investorIndividualTotals.
  ///
  /// In en, this message translates to:
  /// **'Totals and details are for the selected participant at the report cutoff.'**
  String get investorIndividualTotals;

  /// No description provided for @investorDependency.
  ///
  /// In en, this message translates to:
  /// **'Review the evidence, balances, dates, or linked records before continuing.'**
  String get investorDependency;

  /// No description provided for @investorAgreementCoverage.
  ///
  /// In en, this message translates to:
  /// **'Choose a period covered by one agreement version, or use a confirmed manual allocation.'**
  String get investorAgreementCoverage;

  /// No description provided for @reportAmountOutOfRange.
  ///
  /// In en, this message translates to:
  /// **'A report total is too large to show. For a total based on dates, try a shorter period.'**
  String get reportAmountOutOfRange;

  /// No description provided for @stocktakeCauseAllocation.
  ///
  /// In en, this message translates to:
  /// **'Enter whole quantities that add up to the confirmed difference for each classified product.'**
  String get stocktakeCauseAllocation;

  /// No description provided for @stocktakeCauseHelp.
  ///
  /// In en, this message translates to:
  /// **'Expand a changed product to assign quantities by cause. Confirmed shortages use their recorded cost and do not move funds. Leave the causes blank if they are unresolved.'**
  String get stocktakeCauseHelp;

  /// No description provided for @stocktakeCauseTitle.
  ///
  /// In en, this message translates to:
  /// **'Reason for stock change'**
  String get stocktakeCauseTitle;

  /// No description provided for @stocktakeCauseApplySelected.
  ///
  /// In en, this message translates to:
  /// **'Apply cause to selected shortages'**
  String get stocktakeCauseApplySelected;

  /// No description provided for @stocktakeCause_damaged.
  ///
  /// In en, this message translates to:
  /// **'Damaged and unusable'**
  String get stocktakeCause_damaged;

  /// No description provided for @stocktakeCause_expired.
  ///
  /// In en, this message translates to:
  /// **'Expired and removed'**
  String get stocktakeCause_expired;

  /// No description provided for @stocktakeCause_missing.
  ///
  /// In en, this message translates to:
  /// **'Confirmed missing'**
  String get stocktakeCause_missing;

  /// No description provided for @stocktakeCause_shortage.
  ///
  /// In en, this message translates to:
  /// **'Confirmed shortage, cause unknown'**
  String get stocktakeCause_shortage;

  /// No description provided for @stocktakeCause_found.
  ///
  /// In en, this message translates to:
  /// **'Goods found'**
  String get stocktakeCause_found;

  /// No description provided for @stocktakeCause_unclassified.
  ///
  /// In en, this message translates to:
  /// **'Unclassified'**
  String get stocktakeCause_unclassified;

  /// No description provided for @stockCauseReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Review stock change cause'**
  String get stockCauseReviewTitle;

  /// No description provided for @stockEvidenceTitle.
  ///
  /// In en, this message translates to:
  /// **'Link evidence for a stock change'**
  String get stockEvidenceTitle;

  /// No description provided for @stockEvidenceOrigin.
  ///
  /// In en, this message translates to:
  /// **'Prior stock operation'**
  String get stockEvidenceOrigin;

  /// No description provided for @stockEvidenceOpening.
  ///
  /// In en, this message translates to:
  /// **'Opening stock entry'**
  String get stockEvidenceOpening;

  /// No description provided for @stockEvidenceEarlierQty.
  ///
  /// In en, this message translates to:
  /// **'Earlier quantity adjustment'**
  String get stockEvidenceEarlierQty;

  /// No description provided for @stockEvidenceCorrection.
  ///
  /// In en, this message translates to:
  /// **'Choose an earlier entry that explains an input or count error. Only the evidenced quantity is reclassified.'**
  String get stockEvidenceCorrection;

  /// No description provided for @stockEvidenceFound.
  ///
  /// In en, this message translates to:
  /// **'Link the found quantity to an earlier reduction for this product. An unverified origin remains unresolved.'**
  String get stockEvidenceFound;

  /// No description provided for @stockCauseReviewHelp.
  ///
  /// In en, this message translates to:
  /// **'This review applies to the entire confirmed difference. It updates current reports from the recorded cost. Stock, funds, and closed reports stay as recorded.'**
  String get stockCauseReviewHelp;

  /// No description provided for @stockCauseReviewReason.
  ///
  /// In en, this message translates to:
  /// **'Reason for changing the classification'**
  String get stockCauseReviewReason;

  /// No description provided for @stockCauseReviewInvalid.
  ///
  /// In en, this message translates to:
  /// **'Choose an applicable cause and enter a reason. Reopen the stock history if the change was already reviewed.'**
  String get stockCauseReviewInvalid;

  /// No description provided for @businessReportMetric_stockLoss.
  ///
  /// In en, this message translates to:
  /// **'Recorded stock loss'**
  String get businessReportMetric_stockLoss;

  /// No description provided for @businessReportMetric_unclassifiedStock.
  ///
  /// In en, this message translates to:
  /// **'Unclassified stock changes'**
  String get businessReportMetric_unclassifiedStock;

  /// No description provided for @businessPeriodClose.
  ///
  /// In en, this message translates to:
  /// **'Close period'**
  String get businessPeriodClose;

  /// No description provided for @businessPeriodAtClose.
  ///
  /// In en, this message translates to:
  /// **'Reported at close'**
  String get businessPeriodAtClose;

  /// No description provided for @businessPeriodCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current report'**
  String get businessPeriodCurrent;

  /// No description provided for @businessReportFeePending.
  ///
  /// In en, this message translates to:
  /// **'Some provider fees are unresolved. The reported result uses only fees that have been recorded.'**
  String get businessReportFeePending;

  /// Help for freezing a business period report snapshot.
  ///
  /// In en, this message translates to:
  /// **'Save the reported amounts and coverage for this period. Transactions and authorized corrections can continue.'**
  String get businessPeriodCloseHelp;

  /// No description provided for @businessPeriodCloseInvalid.
  ///
  /// In en, this message translates to:
  /// **'Refresh the report and choose a completed period that does not overlap an existing close.'**
  String get businessPeriodCloseInvalid;

  /// No description provided for @financeTaxSettlementTitle.
  ///
  /// In en, this message translates to:
  /// **'Recorded tax payments'**
  String get financeTaxSettlementTitle;

  /// No description provided for @financeTaxBatchTitle.
  ///
  /// In en, this message translates to:
  /// **'Collective tax payment'**
  String get financeTaxBatchTitle;

  /// No description provided for @financeTaxBatchHistory.
  ///
  /// In en, this message translates to:
  /// **'Collective payment history'**
  String get financeTaxBatchHistory;

  /// No description provided for @financeTaxBatchIdentity.
  ///
  /// In en, this message translates to:
  /// **'Tax identity and scope'**
  String get financeTaxBatchIdentity;

  /// No description provided for @financeTaxBatchPeriod.
  ///
  /// In en, this message translates to:
  /// **'Choose period of sales'**
  String get financeTaxBatchPeriod;

  /// No description provided for @financeTaxBatchHelp.
  ///
  /// In en, this message translates to:
  /// **'Uses eligible recorded amounts, oldest sale first. Unverified opening tax is excluded. Use individual payments for the cash drawer.'**
  String get financeTaxBatchHelp;

  /// No description provided for @financeTaxBatchPreview.
  ///
  /// In en, this message translates to:
  /// **'Preview eligible amounts'**
  String get financeTaxBatchPreview;

  /// No description provided for @financeTaxBatchEligible.
  ///
  /// In en, this message translates to:
  /// **'Eligible: {amount} across {count} components. {excluded} recorded balances cannot be allocated on this date.'**
  String financeTaxBatchEligible(String amount, int count, int excluded);

  /// Unresolved recorded tax overpayment. Amount is preformatted money.
  ///
  /// In en, this message translates to:
  /// **'Recorded overpayment or unresolved recovery: {amount}. Review the source before recording a correction.'**
  String financeTaxOverpayment(String amount);

  /// No description provided for @businessReportMetric_taxOverpaid.
  ///
  /// In en, this message translates to:
  /// **'Recorded tax overpayment or unresolved recovery'**
  String get businessReportMetric_taxOverpaid;

  /// No description provided for @financeTaxSettlementHelp.
  ///
  /// In en, this message translates to:
  /// **'Record actual payments against recognized tax from a sale. Amounts shown exclude any unverified opening obligations.'**
  String get financeTaxSettlementHelp;

  /// No description provided for @financeTaxSettlementHistory.
  ///
  /// In en, this message translates to:
  /// **'Show payment history'**
  String get financeTaxSettlementHistory;

  /// No description provided for @financeTaxSettlementReverse.
  ///
  /// In en, this message translates to:
  /// **'Reverse payment'**
  String get financeTaxSettlementReverse;

  /// No description provided for @financeTaxSettlementReference.
  ///
  /// In en, this message translates to:
  /// **'Payment or correction reference'**
  String get financeTaxSettlementReference;

  /// No description provided for @financeTaxSettlementInvalid.
  ///
  /// In en, this message translates to:
  /// **'Check the recorded tax balance, dates, amount and funding account.'**
  String get financeTaxSettlementInvalid;

  /// No description provided for @financeName_taxSettlement.
  ///
  /// In en, this message translates to:
  /// **'Recorded tax payment'**
  String get financeName_taxSettlement;

  /// No description provided for @financeName_taxSettlementReversal.
  ///
  /// In en, this message translates to:
  /// **'Tax payment reversal'**
  String get financeName_taxSettlementReversal;

  /// No description provided for @receiptFundingTitle.
  ///
  /// In en, this message translates to:
  /// **'Receipt funding'**
  String get receiptFundingTitle;

  /// No description provided for @receiptFundingAdd.
  ///
  /// In en, this message translates to:
  /// **'Add funding allocation'**
  String get receiptFundingAdd;

  /// No description provided for @receiptFundingUnknown.
  ///
  /// In en, this message translates to:
  /// **'Record stock only · funding unresolved'**
  String get receiptFundingUnknown;

  /// No description provided for @receiptFundingPaid.
  ///
  /// In en, this message translates to:
  /// **'Purchase · paid now'**
  String get receiptFundingPaid;

  /// No description provided for @receiptFundingPrior.
  ///
  /// In en, this message translates to:
  /// **'Link payment already recorded as an expense'**
  String get receiptFundingPrior;

  /// No description provided for @receiptFundingCapital.
  ///
  /// In en, this message translates to:
  /// **'Contribution of goods as capital'**
  String get receiptFundingCapital;

  /// Help for selecting a previously recorded payment as receipt funding.
  ///
  /// In en, this message translates to:
  /// **'Choose the recorded payment and enter its evidenced allocation. Linking it corrects the recorded expense and creates no second payment.'**
  String get receiptFundingReclassify;

  /// No description provided for @receiptFundingInvalid.
  ///
  /// In en, this message translates to:
  /// **'Check the receipt value, linked evidence, amount and funding account. Reverse linked funding before reversing the receipt.'**
  String get receiptFundingInvalid;

  /// No description provided for @financeName_receiptFunding.
  ///
  /// In en, this message translates to:
  /// **'Receipt funding'**
  String get financeName_receiptFunding;

  /// No description provided for @financeName_receiptFundingReversal.
  ///
  /// In en, this message translates to:
  /// **'Receipt funding reversal'**
  String get financeName_receiptFundingReversal;

  /// No description provided for @businessReportMetric_unresolvedReceiptFunding.
  ///
  /// In en, this message translates to:
  /// **'Receipts with unresolved funding'**
  String get businessReportMetric_unresolvedReceiptFunding;

  /// No description provided for @investorPriorClose.
  ///
  /// In en, this message translates to:
  /// **'Result at the preceding recorded close'**
  String get investorPriorClose;

  /// No description provided for @investorLiquidityWarning.
  ///
  /// In en, this message translates to:
  /// **'This allocation exceeds recorded available funds. Review the obligations and funding before paying it.'**
  String get investorLiquidityWarning;

  /// No description provided for @investorOptional.
  ///
  /// In en, this message translates to:
  /// **'Set up only what you need. Capital, ownership, and profit rights are recorded separately.'**
  String get investorOptional;

  /// No description provided for @investorOff.
  ///
  /// In en, this message translates to:
  /// **'New entries are disabled. History and settlement of existing records are available.'**
  String get investorOff;

  /// No description provided for @investorDefault.
  ///
  /// In en, this message translates to:
  /// **'Use store profile default'**
  String get investorDefault;

  /// No description provided for @investorOn.
  ///
  /// In en, this message translates to:
  /// **'Enable option'**
  String get investorOn;

  /// No description provided for @investorDisable.
  ///
  /// In en, this message translates to:
  /// **'Disable option'**
  String get investorDisable;

  /// No description provided for @investorParticipants.
  ///
  /// In en, this message translates to:
  /// **'Investors and partners'**
  String get investorParticipants;

  /// No description provided for @investorCapital.
  ///
  /// In en, this message translates to:
  /// **'Capital & ownership'**
  String get investorCapital;

  /// No description provided for @investorDecisions.
  ///
  /// In en, this message translates to:
  /// **'Profit distribution'**
  String get investorDecisions;

  /// No description provided for @investorPayments.
  ///
  /// In en, this message translates to:
  /// **'Payment and history'**
  String get investorPayments;

  /// No description provided for @investorReports.
  ///
  /// In en, this message translates to:
  /// **'Investor reports'**
  String get investorReports;

  /// No description provided for @investorAddProfile.
  ///
  /// In en, this message translates to:
  /// **'Add investor or partner'**
  String get investorAddProfile;

  /// No description provided for @investorEditProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get investorEditProfile;

  /// No description provided for @investorRole_owner.
  ///
  /// In en, this message translates to:
  /// **'Business owner'**
  String get investorRole_owner;

  /// No description provided for @investorRole_capitalPartner.
  ///
  /// In en, this message translates to:
  /// **'Capital partner'**
  String get investorRole_capitalPartner;

  /// No description provided for @investorRole_managingPartner.
  ///
  /// In en, this message translates to:
  /// **'Managing partner'**
  String get investorRole_managingPartner;

  /// No description provided for @investorRole_lender.
  ///
  /// In en, this message translates to:
  /// **'Lender'**
  String get investorRole_lender;

  /// No description provided for @investorJoined.
  ///
  /// In en, this message translates to:
  /// **'Joining date'**
  String get investorJoined;

  /// No description provided for @investorName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get investorName;

  /// No description provided for @investorPhone.
  ///
  /// In en, this message translates to:
  /// **'Optional phone'**
  String get investorPhone;

  /// No description provided for @investorEmail.
  ///
  /// In en, this message translates to:
  /// **'Optional email'**
  String get investorEmail;

  /// No description provided for @investorNote.
  ///
  /// In en, this message translates to:
  /// **'Optional note'**
  String get investorNote;

  /// No description provided for @investorArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive profile'**
  String get investorArchive;

  /// No description provided for @investorDuplicateHint.
  ///
  /// In en, this message translates to:
  /// **'Identical names are allowed. Check identity to avoid duplicates.'**
  String get investorDuplicateHint;

  /// No description provided for @investorSelectPerson.
  ///
  /// In en, this message translates to:
  /// **'Select participant'**
  String get investorSelectPerson;

  /// No description provided for @investorSearch.
  ///
  /// In en, this message translates to:
  /// **'Search participant names'**
  String get investorSearch;

  /// No description provided for @investorStatusAll.
  ///
  /// In en, this message translates to:
  /// **'All statuses'**
  String get investorStatusAll;

  /// No description provided for @investorStatusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get investorStatusActive;

  /// No description provided for @investorStatusArchived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get investorStatusArchived;

  /// No description provided for @investorAttribution.
  ///
  /// In en, this message translates to:
  /// **'Attribute Existing Capital'**
  String get investorAttribution;

  /// No description provided for @investorAttributionHelp.
  ///
  /// In en, this message translates to:
  /// **'Select an actual capital source. Attribution creates no funds movement.'**
  String get investorAttributionHelp;

  /// No description provided for @investorLoans.
  ///
  /// In en, this message translates to:
  /// **'Open loans and principal in Finance'**
  String get investorLoans;

  /// No description provided for @investorAgreement.
  ///
  /// In en, this message translates to:
  /// **'Confirm percentages'**
  String get investorAgreement;

  /// No description provided for @investorAgreementSelect.
  ///
  /// In en, this message translates to:
  /// **'Select the applicable agreement version'**
  String get investorAgreementSelect;

  /// No description provided for @investorProposal.
  ///
  /// In en, this message translates to:
  /// **'Propose from recorded capital'**
  String get investorProposal;

  /// No description provided for @investorPercent.
  ///
  /// In en, this message translates to:
  /// **'Percentage in basis points (10000 = 100%)'**
  String get investorPercent;

  /// No description provided for @investorAddAllocation.
  ///
  /// In en, this message translates to:
  /// **'Add participant allocation'**
  String get investorAddAllocation;

  /// No description provided for @investorDecision.
  ///
  /// In en, this message translates to:
  /// **'Simulation and determination'**
  String get investorDecision;

  /// No description provided for @investorPreview.
  ///
  /// In en, this message translates to:
  /// **'Review simulation'**
  String get investorPreview;

  /// No description provided for @investorDraft.
  ///
  /// In en, this message translates to:
  /// **'Simulation creates no obligation or funds movement.'**
  String get investorDraft;

  /// No description provided for @investorConfirm.
  ///
  /// In en, this message translates to:
  /// **'Determine distribution'**
  String get investorConfirm;

  /// No description provided for @investorPool.
  ///
  /// In en, this message translates to:
  /// **'Decision / allocation pool reference'**
  String get investorPool;

  /// No description provided for @investorEvidence.
  ///
  /// In en, this message translates to:
  /// **'Reason and evidence'**
  String get investorEvidence;

  /// No description provided for @investorAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get investorAmount;

  /// No description provided for @investorDate.
  ///
  /// In en, this message translates to:
  /// **'Effective date'**
  String get investorDate;

  /// No description provided for @investorAvailable.
  ///
  /// In en, this message translates to:
  /// **'Recorded available funds'**
  String get investorAvailable;

  /// No description provided for @investorBasis_recorded.
  ///
  /// In en, this message translates to:
  /// **'Based on recorded business result'**
  String get investorBasis_recorded;

  /// No description provided for @investorBasis_external.
  ///
  /// In en, this message translates to:
  /// **'Documented external decision'**
  String get investorBasis_external;

  /// No description provided for @investorExternal.
  ///
  /// In en, this message translates to:
  /// **'Use a documented external basis when business-result coverage is incomplete.'**
  String get investorExternal;

  /// No description provided for @investorMethod_ownership.
  ///
  /// In en, this message translates to:
  /// **'By agreed ownership'**
  String get investorMethod_ownership;

  /// No description provided for @investorMethod_profit.
  ///
  /// In en, this message translates to:
  /// **'By profit-sharing agreement'**
  String get investorMethod_profit;

  /// No description provided for @investorMethod_manual.
  ///
  /// In en, this message translates to:
  /// **'Manual allocation'**
  String get investorMethod_manual;

  /// No description provided for @investorCorrection.
  ///
  /// In en, this message translates to:
  /// **'Linked correction'**
  String get investorCorrection;

  /// No description provided for @investorReverse.
  ///
  /// In en, this message translates to:
  /// **'Record reversal'**
  String get investorReverse;

  /// No description provided for @investorActual.
  ///
  /// In en, this message translates to:
  /// **'The actual funds movement took place and supporting evidence has been checked'**
  String get investorActual;

  /// No description provided for @investorReturned.
  ///
  /// In en, this message translates to:
  /// **'Record a reversal only when funds actually moved back.'**
  String get investorReturned;

  /// No description provided for @investorConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Confirm this record reflects an actual decision or event.'**
  String get investorConfirmed;

  /// No description provided for @investorUnknownOpening.
  ///
  /// In en, this message translates to:
  /// **'Individual opening capital is unknown. Amounts cover supported facts only.'**
  String get investorUnknownOpening;

  /// No description provided for @investorCoverage.
  ///
  /// In en, this message translates to:
  /// **'Capital totals use supported contributions and attribution. Unverified opening capital is not estimated.'**
  String get investorCoverage;

  /// No description provided for @investorPreCutover.
  ///
  /// In en, this message translates to:
  /// **'This period ends before the finance journal was active. Balances are unavailable.'**
  String get investorPreCutover;

  /// No description provided for @investorActiveCount.
  ///
  /// In en, this message translates to:
  /// **'Active participants at cutoff'**
  String get investorActiveCount;

  /// No description provided for @investorReport_summary.
  ///
  /// In en, this message translates to:
  /// **'Partnership summary'**
  String get investorReport_summary;

  /// No description provided for @investorReport_capital.
  ///
  /// In en, this message translates to:
  /// **'Capital history'**
  String get investorReport_capital;

  /// No description provided for @investorReport_ownership.
  ///
  /// In en, this message translates to:
  /// **'Ownership and rights history'**
  String get investorReport_ownership;

  /// No description provided for @investorReport_distributions.
  ///
  /// In en, this message translates to:
  /// **'Profit distributions'**
  String get investorReport_distributions;

  /// No description provided for @investorReport_unpaid.
  ///
  /// In en, this message translates to:
  /// **'Unpaid distributions'**
  String get investorReport_unpaid;

  /// No description provided for @investorReport_individual.
  ///
  /// In en, this message translates to:
  /// **'Individual investor statement'**
  String get investorReport_individual;

  /// No description provided for @investorMetric_capital.
  ///
  /// In en, this message translates to:
  /// **'Net attributed recorded capital'**
  String get investorMetric_capital;

  /// No description provided for @investorMetric_initial.
  ///
  /// In en, this message translates to:
  /// **'Recorded initial contribution'**
  String get investorMetric_initial;

  /// No description provided for @investorMetric_additional.
  ///
  /// In en, this message translates to:
  /// **'Recorded additional contribution'**
  String get investorMetric_additional;

  /// No description provided for @investorMetric_capitalReturn.
  ///
  /// In en, this message translates to:
  /// **'Signed net capital returns'**
  String get investorMetric_capitalReturn;

  /// No description provided for @investorMetric_attributed.
  ///
  /// In en, this message translates to:
  /// **'Net historical attribution'**
  String get investorMetric_attributed;

  /// No description provided for @investorMetric_unallocated.
  ///
  /// In en, this message translates to:
  /// **'Unallocated legacy capital'**
  String get investorMetric_unallocated;

  /// No description provided for @investorMetric_determined.
  ///
  /// In en, this message translates to:
  /// **'Determined amount at cutoff'**
  String get investorMetric_determined;

  /// No description provided for @investorMetric_paid.
  ///
  /// In en, this message translates to:
  /// **'Paid at cutoff'**
  String get investorMetric_paid;

  /// No description provided for @investorMetric_unpaid.
  ///
  /// In en, this message translates to:
  /// **'Unpaid at cutoff'**
  String get investorMetric_unpaid;

  /// No description provided for @investorMetric_approved.
  ///
  /// In en, this message translates to:
  /// **'Approved allocation pool'**
  String get investorMetric_approved;

  /// No description provided for @investorMetric_retained.
  ///
  /// In en, this message translates to:
  /// **'Retained in the business'**
  String get investorMetric_retained;

  /// No description provided for @investorCommitted.
  ///
  /// In en, this message translates to:
  /// **'Already determined within the related scope'**
  String get investorCommitted;

  /// No description provided for @investorRow_share_ownership.
  ///
  /// In en, this message translates to:
  /// **'Agreed ownership'**
  String get investorRow_share_ownership;

  /// No description provided for @investorRow_share_profit.
  ///
  /// In en, this message translates to:
  /// **'Profit-sharing rights'**
  String get investorRow_share_profit;

  /// No description provided for @investorRow_capital_initial.
  ///
  /// In en, this message translates to:
  /// **'Initial capital contribution'**
  String get investorRow_capital_initial;

  /// No description provided for @investorRow_capital_additional.
  ///
  /// In en, this message translates to:
  /// **'Additional capital contribution'**
  String get investorRow_capital_additional;

  /// No description provided for @investorRow_capital_capitalReturn.
  ///
  /// In en, this message translates to:
  /// **'Return of capital'**
  String get investorRow_capital_capitalReturn;

  /// No description provided for @investorRow_capital_attribution.
  ///
  /// In en, this message translates to:
  /// **'Capital attribution without funds movement'**
  String get investorRow_capital_attribution;

  /// No description provided for @investorRow_payment.
  ///
  /// In en, this message translates to:
  /// **'Distribution payment'**
  String get investorRow_payment;

  /// No description provided for @investorRow_determination.
  ///
  /// In en, this message translates to:
  /// **'Determined allocation'**
  String get investorRow_determination;

  /// No description provided for @investorRow_participant.
  ///
  /// In en, this message translates to:
  /// **'Participant capital at cutoff'**
  String get investorRow_participant;

  /// No description provided for @businessReportMetric_investorDistributionPayable.
  ///
  /// In en, this message translates to:
  /// **'Profit distribution payable'**
  String get businessReportMetric_investorDistributionPayable;

  /// No description provided for @financeName_investorDistributionPayable.
  ///
  /// In en, this message translates to:
  /// **'Profit distribution payable'**
  String get financeName_investorDistributionPayable;

  /// No description provided for @financeName_investorEquityDistribution.
  ///
  /// In en, this message translates to:
  /// **'Equity distribution'**
  String get financeName_investorEquityDistribution;

  /// No description provided for @financeName_investorCapital.
  ///
  /// In en, this message translates to:
  /// **'Participant capital contribution'**
  String get financeName_investorCapital;

  /// No description provided for @financeName_investorCapitalReturn.
  ///
  /// In en, this message translates to:
  /// **'Return of participant capital'**
  String get financeName_investorCapitalReturn;

  /// No description provided for @financeName_investorPayment.
  ///
  /// In en, this message translates to:
  /// **'Profit distribution payment'**
  String get financeName_investorPayment;

  /// No description provided for @financeName_investorDetermination.
  ///
  /// In en, this message translates to:
  /// **'Profit distribution determination'**
  String get financeName_investorDetermination;

  /// No description provided for @financeName_investorDecisionReversal.
  ///
  /// In en, this message translates to:
  /// **'Reversal of a distribution decision'**
  String get financeName_investorDecisionReversal;

  /// No description provided for @analyticsProfitSummaryScope.
  ///
  /// In en, this message translates to:
  /// **'Totals cover the whole period. View selections provide context. Filtered breakdown rows are omitted.'**
  String get analyticsProfitSummaryScope;

  /// No description provided for @analyticsProfitSearch.
  ///
  /// In en, this message translates to:
  /// **'View search'**
  String get analyticsProfitSearch;

  /// No description provided for @analyticsProfitRank.
  ///
  /// In en, this message translates to:
  /// **'View ranking'**
  String get analyticsProfitRank;

  /// No description provided for @analyticsProfitGrouping.
  ///
  /// In en, this message translates to:
  /// **'View grouping'**
  String get analyticsProfitGrouping;

  /// No description provided for @analyticsCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current period'**
  String get analyticsCurrent;

  /// No description provided for @analyticsFeeExcluded.
  ///
  /// In en, this message translates to:
  /// **'Payouts excluded from the ratio basis'**
  String get analyticsFeeExcluded;

  /// No description provided for @analyticsFeeDenominator.
  ///
  /// In en, this message translates to:
  /// **'Confirmed payout basis in the ratio'**
  String get analyticsFeeDenominator;

  /// No description provided for @analyticsFeeNumerator.
  ///
  /// In en, this message translates to:
  /// **'Confirmed fees in the ratio'**
  String get analyticsFeeNumerator;

  /// No description provided for @analyticsFeeRecorded.
  ///
  /// In en, this message translates to:
  /// **'Recorded payout fees'**
  String get analyticsFeeRecorded;

  /// No description provided for @analyticsCreditBasis.
  ///
  /// In en, this message translates to:
  /// **'The net gross basis or credit share is unsuitable'**
  String get analyticsCreditBasis;

  /// No description provided for @analyticsCreditUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Tender or reversal evidence for this period is incomplete'**
  String get analyticsCreditUnsupported;

  /// No description provided for @analyticsCreditReturns.
  ///
  /// In en, this message translates to:
  /// **'Returns in this period cannot be allocated to the original credit share'**
  String get analyticsCreditReturns;

  /// No description provided for @analyticsCreditCutover.
  ///
  /// In en, this message translates to:
  /// **'The finance journal does not cover the full period'**
  String get analyticsCreditCutover;

  /// No description provided for @analyticsCreditDenominator.
  ///
  /// In en, this message translates to:
  /// **'Supported gross checkout sales'**
  String get analyticsCreditDenominator;

  /// No description provided for @analyticsCreditNumerator.
  ///
  /// In en, this message translates to:
  /// **'Net credit on supported checkouts'**
  String get analyticsCreditNumerator;

  /// No description provided for @analyticsTitle.
  ///
  /// In en, this message translates to:
  /// **'Business Financial Analytics'**
  String get analyticsTitle;

  /// No description provided for @analyticsSettings.
  ///
  /// In en, this message translates to:
  /// **'Financial Analytics Settings'**
  String get analyticsSettings;

  /// No description provided for @analyticsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Analytics is unavailable. Check finance activation and store options.'**
  String get analyticsUnavailable;

  /// No description provided for @analyticsOverview.
  ///
  /// In en, this message translates to:
  /// **'Overview & comparison'**
  String get analyticsOverview;

  /// No description provided for @analyticsProfitability.
  ///
  /// In en, this message translates to:
  /// **'Profitability'**
  String get analyticsProfitability;

  /// No description provided for @analyticsExpenses.
  ///
  /// In en, this message translates to:
  /// **'Expenses & efficiency'**
  String get analyticsExpenses;

  /// No description provided for @analyticsCash.
  ///
  /// In en, this message translates to:
  /// **'Cash flow'**
  String get analyticsCash;

  /// No description provided for @analyticsObligations.
  ///
  /// In en, this message translates to:
  /// **'Receivables, obligations & settlements'**
  String get analyticsObligations;

  /// No description provided for @analyticsTargets.
  ///
  /// In en, this message translates to:
  /// **'Targets & projection'**
  String get analyticsTargets;

  /// No description provided for @analyticsDetailsOption.
  ///
  /// In en, this message translates to:
  /// **'Detailed analyses and trends'**
  String get analyticsDetailsOption;

  /// No description provided for @analyticsTargetsOption.
  ///
  /// In en, this message translates to:
  /// **'Monthly business targets'**
  String get analyticsTargetsOption;

  /// No description provided for @analyticsBudgetOption.
  ///
  /// In en, this message translates to:
  /// **'Monthly operating expense limit'**
  String get analyticsBudgetOption;

  /// No description provided for @analyticsProjectionOption.
  ///
  /// In en, this message translates to:
  /// **'Simple monthly sales projection'**
  String get analyticsProjectionOption;

  /// No description provided for @analyticsHiddenOption.
  ///
  /// In en, this message translates to:
  /// **'Turn off financial analytics'**
  String get analyticsHiddenOption;

  /// No description provided for @analyticsPrior.
  ///
  /// In en, this message translates to:
  /// **'Comparison period'**
  String get analyticsPrior;

  /// No description provided for @analyticsPriorYear.
  ///
  /// In en, this message translates to:
  /// **'Compare with the prior year'**
  String get analyticsPriorYear;

  /// No description provided for @analyticsCompletedDays.
  ///
  /// In en, this message translates to:
  /// **'Comparison uses completed local calendar days.'**
  String get analyticsCompletedDays;

  /// No description provided for @analyticsNoComparison.
  ///
  /// In en, this message translates to:
  /// **'A comparison with equivalent coverage is unavailable.'**
  String get analyticsNoComparison;

  /// No description provided for @analyticsUnequalCalendarPeriods.
  ///
  /// In en, this message translates to:
  /// **'These full calendar months have different lengths.'**
  String get analyticsUnequalCalendarPeriods;

  /// No description provided for @analyticsChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get analyticsChange;

  /// No description provided for @analyticsZeroBase.
  ///
  /// In en, this message translates to:
  /// **'Previous base is zero'**
  String get analyticsZeroBase;

  /// No description provided for @analyticsSigned.
  ///
  /// In en, this message translates to:
  /// **'Signed amount change'**
  String get analyticsSigned;

  /// No description provided for @analyticsGrossMargin.
  ///
  /// In en, this message translates to:
  /// **'Gross margin'**
  String get analyticsGrossMargin;

  /// No description provided for @analyticsPartialGrossMargin.
  ///
  /// In en, this message translates to:
  /// **'Gross margin on sales with known costs'**
  String get analyticsPartialGrossMargin;

  /// No description provided for @analyticsMarginPoints.
  ///
  /// In en, this message translates to:
  /// **'Percentage-point change'**
  String get analyticsMarginPoints;

  /// No description provided for @analyticsExpenseRatio.
  ///
  /// In en, this message translates to:
  /// **'Operating expense ratio, excluding provider fees'**
  String get analyticsExpenseRatio;

  /// No description provided for @analyticsResultRatio.
  ///
  /// In en, this message translates to:
  /// **'Recorded business result margin'**
  String get analyticsResultRatio;

  /// No description provided for @analyticsFeeRatio.
  ///
  /// In en, this message translates to:
  /// **'Confirmed fee ratio on supported payouts'**
  String get analyticsFeeRatio;

  /// No description provided for @analyticsFeeUnsupported.
  ///
  /// In en, this message translates to:
  /// **'The ratio uses confirmed payout fees and their linked allocations. Confirmed zero fees count. Unknown fees and refund fee revisions are separate.'**
  String get analyticsFeeUnsupported;

  /// No description provided for @analyticsCosts.
  ///
  /// In en, this message translates to:
  /// **'Recorded operating expenses and provider fees'**
  String get analyticsCosts;

  /// No description provided for @analyticsTrend.
  ///
  /// In en, this message translates to:
  /// **'Period trend'**
  String get analyticsTrend;

  /// No description provided for @analyticsChartAmount.
  ///
  /// In en, this message translates to:
  /// **'Bars show magnitude from zero. Exact values are listed below.'**
  String get analyticsChartAmount;

  /// No description provided for @analyticsCurrentClassification.
  ///
  /// In en, this message translates to:
  /// **'Categories and groups use the current catalog classification.'**
  String get analyticsCurrentClassification;

  /// No description provided for @analyticsFilteredProfit.
  ///
  /// In en, this message translates to:
  /// **'Gross profit contribution'**
  String get analyticsFilteredProfit;

  /// No description provided for @analyticsQuantity.
  ///
  /// In en, this message translates to:
  /// **'Net quantity in base units'**
  String get analyticsQuantity;

  /// No description provided for @analyticsUnitFilter.
  ///
  /// In en, this message translates to:
  /// **'Base unit for quantity ranking'**
  String get analyticsUnitFilter;

  /// No description provided for @analyticsProduct.
  ///
  /// In en, this message translates to:
  /// **'Product'**
  String get analyticsProduct;

  /// No description provided for @analyticsCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get analyticsCategory;

  /// No description provided for @analyticsProductGroup.
  ///
  /// In en, this message translates to:
  /// **'Product group'**
  String get analyticsProductGroup;

  /// No description provided for @analyticsSalesRank.
  ///
  /// In en, this message translates to:
  /// **'Sales'**
  String get analyticsSalesRank;

  /// No description provided for @analyticsQuantityRank.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get analyticsQuantityRank;

  /// No description provided for @analyticsGrossRank.
  ///
  /// In en, this message translates to:
  /// **'Gross profit contribution'**
  String get analyticsGrossRank;

  /// No description provided for @analyticsMarginRank.
  ///
  /// In en, this message translates to:
  /// **'Margin'**
  String get analyticsMarginRank;

  /// No description provided for @analyticsLossRank.
  ///
  /// In en, this message translates to:
  /// **'Negative gross result'**
  String get analyticsLossRank;

  /// No description provided for @analyticsCashIn.
  ///
  /// In en, this message translates to:
  /// **'Recorded cash inflow'**
  String get analyticsCashIn;

  /// No description provided for @analyticsCashOut.
  ///
  /// In en, this message translates to:
  /// **'Recorded cash outflow'**
  String get analyticsCashOut;

  /// No description provided for @analyticsCashNet.
  ///
  /// In en, this message translates to:
  /// **'Recorded net cash movement'**
  String get analyticsCashNet;

  /// No description provided for @analyticsCreditSales.
  ///
  /// In en, this message translates to:
  /// **'New receivables from sales'**
  String get analyticsCreditSales;

  /// No description provided for @analyticsCollections.
  ///
  /// In en, this message translates to:
  /// **'Net receivable collections'**
  String get analyticsCollections;

  /// No description provided for @analyticsReceivableAdjustments.
  ///
  /// In en, this message translates to:
  /// **'Receivable corrections and returns'**
  String get analyticsReceivableAdjustments;

  /// No description provided for @analyticsSupplierPaid.
  ///
  /// In en, this message translates to:
  /// **'Net supplier payments'**
  String get analyticsSupplierPaid;

  /// No description provided for @analyticsCreditShare.
  ///
  /// In en, this message translates to:
  /// **'Credit share of gross checkout sales'**
  String get analyticsCreditShare;

  /// No description provided for @analyticsCreditShareNote.
  ///
  /// In en, this message translates to:
  /// **'Gross checkout totals include tax and administration. Credit comes from the same sales. Debt collections are excluded.'**
  String get analyticsCreditShareNote;

  /// No description provided for @analyticsSupplierAging.
  ///
  /// In en, this message translates to:
  /// **'Supplier bill aging by recorded due date'**
  String get analyticsSupplierAging;

  /// No description provided for @analyticsFuture.
  ///
  /// In en, this message translates to:
  /// **'Due in more than 7 days'**
  String get analyticsFuture;

  /// No description provided for @analyticsDueWithinWeek.
  ///
  /// In en, this message translates to:
  /// **'Due in 1–7 days'**
  String get analyticsDueWithinWeek;

  /// No description provided for @analyticsDueToday.
  ///
  /// In en, this message translates to:
  /// **'Due on the cutoff date'**
  String get analyticsDueToday;

  /// No description provided for @analyticsLateWeek.
  ///
  /// In en, this message translates to:
  /// **'Overdue 1–7 days'**
  String get analyticsLateWeek;

  /// No description provided for @analyticsLateMonth.
  ///
  /// In en, this message translates to:
  /// **'Overdue 8–30 days'**
  String get analyticsLateMonth;

  /// No description provided for @analyticsLateOlder.
  ///
  /// In en, this message translates to:
  /// **'Overdue more than 30 days'**
  String get analyticsLateOlder;

  /// No description provided for @analyticsMissing.
  ///
  /// In en, this message translates to:
  /// **'No due date'**
  String get analyticsMissing;

  /// No description provided for @analyticsReceivableAgeNote.
  ///
  /// In en, this message translates to:
  /// **'The remaining customer receivable balance has no verified due-date allocation.'**
  String get analyticsReceivableAgeNote;

  /// No description provided for @analyticsDelay.
  ///
  /// In en, this message translates to:
  /// **'Average days for linked payouts'**
  String get analyticsDelay;

  /// No description provided for @analyticsPendingWithoutDate.
  ///
  /// In en, this message translates to:
  /// **'Pending funds without a supported expected payout date'**
  String get analyticsPendingWithoutDate;

  /// No description provided for @analyticsTargetSales.
  ///
  /// In en, this message translates to:
  /// **'Monthly net sales target'**
  String get analyticsTargetSales;

  /// No description provided for @analyticsTargetGross.
  ///
  /// In en, this message translates to:
  /// **'Monthly gross profit target'**
  String get analyticsTargetGross;

  /// No description provided for @analyticsTargetExpenses.
  ///
  /// In en, this message translates to:
  /// **'Monthly operating expense limit'**
  String get analyticsTargetExpenses;

  /// No description provided for @analyticsTargetFunds.
  ///
  /// In en, this message translates to:
  /// **'Minimum available-funds target'**
  String get analyticsTargetFunds;

  /// No description provided for @analyticsTargetRemaining.
  ///
  /// In en, this message translates to:
  /// **'Remaining to target or limit'**
  String get analyticsTargetRemaining;

  /// No description provided for @analyticsTargetExceeded.
  ///
  /// In en, this message translates to:
  /// **'Above target or limit'**
  String get analyticsTargetExceeded;

  /// No description provided for @analyticsSetTarget.
  ///
  /// In en, this message translates to:
  /// **'Set monthly amount'**
  String get analyticsSetTarget;

  /// No description provided for @analyticsTargetUnset.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get analyticsTargetUnset;

  /// No description provided for @analyticsTargetMonthOnly.
  ///
  /// In en, this message translates to:
  /// **'Choose a full calendar month or this month to see targets.'**
  String get analyticsTargetMonthOnly;

  /// No description provided for @analyticsProjectionNote.
  ///
  /// In en, this message translates to:
  /// **'If average sales stay the same.'**
  String get analyticsProjectionNote;

  /// No description provided for @analyticsProjectionUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Projection requires at least seven fully covered days of the current month.'**
  String get analyticsProjectionUnavailable;

  /// No description provided for @analyticsProjectionDays.
  ///
  /// In en, this message translates to:
  /// **'Completed days / days in month'**
  String get analyticsProjectionDays;

  /// No description provided for @analyticsInsights.
  ///
  /// In en, this message translates to:
  /// **'Business Insights'**
  String get analyticsInsights;

  /// No description provided for @analyticsRisingSalesFallingResult.
  ///
  /// In en, this message translates to:
  /// **'Sales rose as recorded result or margin fell'**
  String get analyticsRisingSalesFallingResult;

  /// No description provided for @analyticsSalesChange.
  ///
  /// In en, this message translates to:
  /// **'Recorded sales changed'**
  String get analyticsSalesChange;

  /// No description provided for @analyticsMarginDecline.
  ///
  /// In en, this message translates to:
  /// **'Gross margin fell'**
  String get analyticsMarginDecline;

  /// No description provided for @analyticsExpenseIncrease.
  ///
  /// In en, this message translates to:
  /// **'Recorded operating expenses rose'**
  String get analyticsExpenseIncrease;

  /// No description provided for @analyticsOperatingCash.
  ///
  /// In en, this message translates to:
  /// **'Recorded operating cash flow was negative'**
  String get analyticsOperatingCash;

  /// No description provided for @analyticsOverdueSuppliers.
  ///
  /// In en, this message translates to:
  /// **'Supplier bills are overdue'**
  String get analyticsOverdueSuppliers;

  /// No description provided for @analyticsDiscrepancy.
  ///
  /// In en, this message translates to:
  /// **'A settlement discrepancy is supported by recorded evidence'**
  String get analyticsDiscrepancy;

  /// No description provided for @analyticsCoverage.
  ///
  /// In en, this message translates to:
  /// **'Some results have limited coverage'**
  String get analyticsCoverage;

  /// No description provided for @analyticsScopeNotes.
  ///
  /// In en, this message translates to:
  /// **'Coverage and sources'**
  String get analyticsScopeNotes;

  /// No description provided for @analyticsBudget.
  ///
  /// In en, this message translates to:
  /// **'Expenses exceeded the configured limit'**
  String get analyticsBudget;

  /// No description provided for @analyticsSourceUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Store report options limit access to this source detail.'**
  String get analyticsSourceUnavailable;

  /// No description provided for @analyticsExportSummary.
  ///
  /// In en, this message translates to:
  /// **'Export analytics summary'**
  String get analyticsExportSummary;

  /// No description provided for @businessReportFundsBreakdown.
  ///
  /// In en, this message translates to:
  /// **'Available funds breakdown'**
  String get businessReportFundsBreakdown;

  /// No description provided for @businessReportPeriodMovement.
  ///
  /// In en, this message translates to:
  /// **'Recorded change in the selected period'**
  String get businessReportPeriodMovement;

  /// No description provided for @businessReportFundsCoverageHelp.
  ///
  /// In en, this message translates to:
  /// **'Balance subtotals include only known balances. Recorded change in the selected period can still be shown when a balance is unknown.'**
  String get businessReportFundsCoverageHelp;

  /// No description provided for @businessReportMetric_payout.
  ///
  /// In en, this message translates to:
  /// **'Net payouts received'**
  String get businessReportMetric_payout;

  /// No description provided for @businessReportTitle.
  ///
  /// In en, this message translates to:
  /// **'Business Financial Reports'**
  String get businessReportTitle;

  /// No description provided for @businessReportShortcut.
  ///
  /// In en, this message translates to:
  /// **'Open Financial Reports'**
  String get businessReportShortcut;

  /// No description provided for @businessReportSettings.
  ///
  /// In en, this message translates to:
  /// **'Financial Report Settings'**
  String get businessReportSettings;

  /// No description provided for @businessReportSettingsHint.
  ///
  /// In en, this message translates to:
  /// **'Report options follow the store profile until you save your own choices. Finance activation is separate.'**
  String get businessReportSettingsHint;

  /// No description provided for @businessReportOption_details.
  ///
  /// In en, this message translates to:
  /// **'Detailed financial reports'**
  String get businessReportOption_details;

  /// No description provided for @businessReportOption_position.
  ///
  /// In en, this message translates to:
  /// **'Financial Position'**
  String get businessReportOption_position;

  /// No description provided for @businessReportOption_export.
  ///
  /// In en, this message translates to:
  /// **'PDF and CSV financial report export'**
  String get businessReportOption_export;

  /// No description provided for @businessReportUsePreset.
  ///
  /// In en, this message translates to:
  /// **'Use store profile defaults'**
  String get businessReportUsePreset;

  /// No description provided for @businessReport_overview.
  ///
  /// In en, this message translates to:
  /// **'Business Financial Overview'**
  String get businessReport_overview;

  /// No description provided for @businessReport_profit.
  ///
  /// In en, this message translates to:
  /// **'Profit and Loss'**
  String get businessReport_profit;

  /// No description provided for @businessReport_cash.
  ///
  /// In en, this message translates to:
  /// **'Cash Flow'**
  String get businessReport_cash;

  /// No description provided for @businessReport_position.
  ///
  /// In en, this message translates to:
  /// **'Financial Position'**
  String get businessReport_position;

  /// No description provided for @businessReport_income.
  ///
  /// In en, this message translates to:
  /// **'Income & Expenses'**
  String get businessReport_income;

  /// No description provided for @businessReport_obligations.
  ///
  /// In en, this message translates to:
  /// **'Receivables, Obligations & Settlement'**
  String get businessReport_obligations;

  /// No description provided for @businessReportDisabled.
  ///
  /// In en, this message translates to:
  /// **'This report is disabled in store settings.'**
  String get businessReportDisabled;

  /// No description provided for @businessReportChanged.
  ///
  /// In en, this message translates to:
  /// **'The data or session changed. Refresh the report to continue.'**
  String get businessReportChanged;

  /// No description provided for @businessReportInactive.
  ///
  /// In en, this message translates to:
  /// **'The finance journal has no coverage at this date. Activate finance from its own menu.'**
  String get businessReportInactive;

  /// No description provided for @businessReportCutover.
  ///
  /// In en, this message translates to:
  /// **'Journal coverage begins'**
  String get businessReportCutover;

  /// No description provided for @businessReportCutoverGap.
  ///
  /// In en, this message translates to:
  /// **'This period includes time before activation. Operational sales are shown separately.'**
  String get businessReportCutoverGap;

  /// No description provided for @businessReportCostHelp.
  ///
  /// In en, this message translates to:
  /// **'COGS is the cost of goods sold. Partial gross profit uses only sales with known costs. Coverage uses absolute activity, including returns and reversals.'**
  String get businessReportCostHelp;

  /// No description provided for @businessReportCoverage.
  ///
  /// In en, this message translates to:
  /// **'COGS coverage'**
  String get businessReportCoverage;

  /// No description provided for @businessReportFundsHelp.
  ///
  /// In en, this message translates to:
  /// **'Recorded funds cover mapped drawers, reserves, banks and wallets. Actual balances may differ from the records. Pending funds are separate.'**
  String get businessReportFundsHelp;

  /// No description provided for @businessReportPositionHelp.
  ///
  /// In en, this message translates to:
  /// **'Recorded net position uses supported subtotals. Inventory uses the journal at the cutoff. Assets use recorded acquisition cost. Tax collected and provider clearing are separate because their records do not establish all outstanding liabilities.'**
  String get businessReportPositionHelp;

  /// No description provided for @businessReportCashHelp.
  ///
  /// In en, this message translates to:
  /// **'Cash flow uses the actual funds account legs. Payouts enter at net deposit. Internal transfers are visible per account and neutral in the aggregate. Confirmed starting balances appear as opening adjustments.'**
  String get businessReportCashHelp;

  /// No description provided for @businessReportObligationHelp.
  ///
  /// In en, this message translates to:
  /// **'Opening and closing balances use journal coverage. Supported differences, external gross claims and reconciliation observations are listed separately from movements.'**
  String get businessReportObligationHelp;

  /// No description provided for @businessReportIncomeHelp.
  ///
  /// In en, this message translates to:
  /// **'Groups use historical categories and corrections effective at the cutoff. Filters apply to Income & Expenses.'**
  String get businessReportIncomeHelp;

  /// No description provided for @businessReportProfitHelp.
  ///
  /// In en, this message translates to:
  /// **'The result uses recorded sales, COGS, income, expenses and actual provider fees. Estimated fees, capital, withdrawals, loans and transfers are excluded.'**
  String get businessReportProfitHelp;

  /// No description provided for @businessReportExact.
  ///
  /// In en, this message translates to:
  /// **'Amounts show up to one millionth of a minor unit. This report is for internal use.'**
  String get businessReportExact;

  /// No description provided for @businessReportPeriod.
  ///
  /// In en, this message translates to:
  /// **'Period activity'**
  String get businessReportPeriod;

  /// No description provided for @businessReportAsOf.
  ///
  /// In en, this message translates to:
  /// **'Position as of'**
  String get businessReportAsOf;

  /// No description provided for @businessReportEndExclusive.
  ///
  /// In en, this message translates to:
  /// **'Exclusive end'**
  String get businessReportEndExclusive;

  /// No description provided for @businessReportGenerated.
  ///
  /// In en, this message translates to:
  /// **'Generated'**
  String get businessReportGenerated;

  /// No description provided for @businessReportTimeZone.
  ///
  /// In en, this message translates to:
  /// **'Store time zone'**
  String get businessReportTimeZone;

  /// No description provided for @businessReportDate_today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get businessReportDate_today;

  /// No description provided for @businessReportDate_yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get businessReportDate_yesterday;

  /// No description provided for @businessReportDate_week.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get businessReportDate_week;

  /// No description provided for @businessReportDate_month.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get businessReportDate_month;

  /// No description provided for @businessReportDate_previousMonth.
  ///
  /// In en, this message translates to:
  /// **'Last month'**
  String get businessReportDate_previousMonth;

  /// No description provided for @businessReportDate_year.
  ///
  /// In en, this message translates to:
  /// **'This year'**
  String get businessReportDate_year;

  /// No description provided for @businessReportDate_custom.
  ///
  /// In en, this message translates to:
  /// **'Custom range'**
  String get businessReportDate_custom;

  /// No description provided for @businessReportDate_asOf.
  ///
  /// In en, this message translates to:
  /// **'Choose position date'**
  String get businessReportDate_asOf;

  /// No description provided for @businessReportState_empty.
  ///
  /// In en, this message translates to:
  /// **'No records'**
  String get businessReportState_empty;

  /// No description provided for @businessReportState_partial.
  ///
  /// In en, this message translates to:
  /// **'Partial coverage'**
  String get businessReportState_partial;

  /// No description provided for @businessReportState_unknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get businessReportState_unknown;

  /// No description provided for @businessReportState_recorded.
  ///
  /// In en, this message translates to:
  /// **'Recorded'**
  String get businessReportState_recorded;

  /// No description provided for @businessReportKnownMovement.
  ///
  /// In en, this message translates to:
  /// **'Recorded change'**
  String get businessReportKnownMovement;

  /// No description provided for @businessReportOpening.
  ///
  /// In en, this message translates to:
  /// **'Opening balance'**
  String get businessReportOpening;

  /// No description provided for @businessReportClosing.
  ///
  /// In en, this message translates to:
  /// **'Closing balance'**
  String get businessReportClosing;

  /// No description provided for @businessReportIncrease.
  ///
  /// In en, this message translates to:
  /// **'Increases'**
  String get businessReportIncrease;

  /// No description provided for @businessReportDecrease.
  ///
  /// In en, this message translates to:
  /// **'Decreases'**
  String get businessReportDecrease;

  /// No description provided for @businessReportCount.
  ///
  /// In en, this message translates to:
  /// **'Record count'**
  String get businessReportCount;

  /// No description provided for @businessReportSource.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get businessReportSource;

  /// No description provided for @businessReportRelated.
  ///
  /// In en, this message translates to:
  /// **'Original or correction reference'**
  String get businessReportRelated;

  /// No description provided for @businessReportFilters.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get businessReportFilters;

  /// No description provided for @businessReportClear.
  ///
  /// In en, this message translates to:
  /// **'Reset filters'**
  String get businessReportClear;

  /// No description provided for @businessReportAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get businessReportAll;

  /// No description provided for @businessReportType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get businessReportType;

  /// No description provided for @businessReportStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get businessReportStatus;

  /// No description provided for @businessReportAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get businessReportAccount;

  /// No description provided for @businessReportCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get businessReportCategory;

  /// No description provided for @businessReportMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get businessReportMore;

  /// No description provided for @businessReportSourceOpen.
  ///
  /// In en, this message translates to:
  /// **'Open source'**
  String get businessReportSourceOpen;

  /// No description provided for @businessReportExportPdf.
  ///
  /// In en, this message translates to:
  /// **'Export PDF'**
  String get businessReportExportPdf;

  /// No description provided for @businessReportExportCsv.
  ///
  /// In en, this message translates to:
  /// **'Export CSV'**
  String get businessReportExportCsv;

  /// No description provided for @businessReportSaveFile.
  ///
  /// In en, this message translates to:
  /// **'Save report'**
  String get businessReportSaveFile;

  /// No description provided for @businessReportExportFailed.
  ///
  /// In en, this message translates to:
  /// **'The report could not be exported. Refresh and try again.'**
  String get businessReportExportFailed;

  /// No description provided for @businessReportOpeningAdjustment.
  ///
  /// In en, this message translates to:
  /// **'Opening adjustment'**
  String get businessReportOpeningAdjustment;

  /// No description provided for @businessReportMetric_operationalSales.
  ///
  /// In en, this message translates to:
  /// **'Net operational sales'**
  String get businessReportMetric_operationalSales;

  /// No description provided for @businessReportMetric_sales.
  ///
  /// In en, this message translates to:
  /// **'Recorded net sales'**
  String get businessReportMetric_sales;

  /// No description provided for @businessReportMetric_knownSales.
  ///
  /// In en, this message translates to:
  /// **'Sales with known COGS'**
  String get businessReportMetric_knownSales;

  /// No description provided for @businessReportMetric_unknownSales.
  ///
  /// In en, this message translates to:
  /// **'Sales with unknown COGS'**
  String get businessReportMetric_unknownSales;

  /// No description provided for @businessReportMetric_cost.
  ///
  /// In en, this message translates to:
  /// **'Recorded COGS'**
  String get businessReportMetric_cost;

  /// No description provided for @businessReportMetric_writeDown.
  ///
  /// In en, this message translates to:
  /// **'Returned inventory loss'**
  String get businessReportMetric_writeDown;

  /// No description provided for @businessReportMetric_gross.
  ///
  /// In en, this message translates to:
  /// **'Gross Profit'**
  String get businessReportMetric_gross;

  /// No description provided for @businessReportPartialGross.
  ///
  /// In en, this message translates to:
  /// **'Partial Gross Profit'**
  String get businessReportPartialGross;

  /// No description provided for @businessReportMetric_administration.
  ///
  /// In en, this message translates to:
  /// **'Administration charge income'**
  String get businessReportMetric_administration;

  /// No description provided for @businessReportMetric_income.
  ///
  /// In en, this message translates to:
  /// **'Other operating income'**
  String get businessReportMetric_income;

  /// No description provided for @businessReportMetric_expense.
  ///
  /// In en, this message translates to:
  /// **'Operating expenses'**
  String get businessReportMetric_expense;

  /// No description provided for @businessReportMetric_fee.
  ///
  /// In en, this message translates to:
  /// **'Actual provider fees'**
  String get businessReportMetric_fee;

  /// No description provided for @businessReportMetric_result.
  ///
  /// In en, this message translates to:
  /// **'Business Result After Recorded Costs'**
  String get businessReportMetric_result;

  /// No description provided for @businessReportMetric_funds.
  ///
  /// In en, this message translates to:
  /// **'Recorded available funds'**
  String get businessReportMetric_funds;

  /// No description provided for @businessReportMetric_operating.
  ///
  /// In en, this message translates to:
  /// **'Operating cash flow'**
  String get businessReportMetric_operating;

  /// No description provided for @businessReportMetric_investing.
  ///
  /// In en, this message translates to:
  /// **'Investing cash flow'**
  String get businessReportMetric_investing;

  /// No description provided for @businessReportMetric_financing.
  ///
  /// In en, this message translates to:
  /// **'Financing cash flow'**
  String get businessReportMetric_financing;

  /// No description provided for @businessReportMetric_transfer.
  ///
  /// In en, this message translates to:
  /// **'Internal transfers'**
  String get businessReportMetric_transfer;

  /// No description provided for @businessReportMetric_boundaryTransfer.
  ///
  /// In en, this message translates to:
  /// **'Transfers across the available funds boundary'**
  String get businessReportMetric_boundaryTransfer;

  /// No description provided for @businessReportMetric_adjustment.
  ///
  /// In en, this message translates to:
  /// **'Other funds adjustments'**
  String get businessReportMetric_adjustment;

  /// No description provided for @businessReportMetric_netMovement.
  ///
  /// In en, this message translates to:
  /// **'Net change in funds'**
  String get businessReportMetric_netMovement;

  /// No description provided for @businessReportMetric_receivable.
  ///
  /// In en, this message translates to:
  /// **'Customer receivables'**
  String get businessReportMetric_receivable;

  /// No description provided for @businessReportMetric_supplierPayable.
  ///
  /// In en, this message translates to:
  /// **'Supplier bills'**
  String get businessReportMetric_supplierPayable;

  /// No description provided for @businessReportMetric_pending.
  ///
  /// In en, this message translates to:
  /// **'Funds awaiting settlement'**
  String get businessReportMetric_pending;

  /// No description provided for @businessReportMetric_supplierCredit.
  ///
  /// In en, this message translates to:
  /// **'Recorded supplier credits'**
  String get businessReportMetric_supplierCredit;

  /// No description provided for @businessReportMetric_loan.
  ///
  /// In en, this message translates to:
  /// **'Recorded loan principal'**
  String get businessReportMetric_loan;

  /// No description provided for @businessReportMetric_refundPayable.
  ///
  /// In en, this message translates to:
  /// **'Recorded refund obligations'**
  String get businessReportMetric_refundPayable;

  /// No description provided for @businessReportMetric_providerClearing.
  ///
  /// In en, this message translates to:
  /// **'Recorded provider fee clearing'**
  String get businessReportMetric_providerClearing;

  /// No description provided for @businessReportMetric_businessAsset.
  ///
  /// In en, this message translates to:
  /// **'Recorded business asset acquisitions'**
  String get businessReportMetric_businessAsset;

  /// No description provided for @businessReportMetric_tax.
  ///
  /// In en, this message translates to:
  /// **'Recorded tax collected'**
  String get businessReportMetric_tax;

  /// No description provided for @businessReportMetric_inventory.
  ///
  /// In en, this message translates to:
  /// **'Recorded inventory value'**
  String get businessReportMetric_inventory;

  /// No description provided for @businessReportMetric_unassigned.
  ///
  /// In en, this message translates to:
  /// **'Unassigned movements'**
  String get businessReportMetric_unassigned;

  /// No description provided for @businessReportMetric_recordedResources.
  ///
  /// In en, this message translates to:
  /// **'Recorded resources subtotal'**
  String get businessReportMetric_recordedResources;

  /// No description provided for @businessReportMetric_recordedObligations.
  ///
  /// In en, this message translates to:
  /// **'Recorded obligations subtotal'**
  String get businessReportMetric_recordedObligations;

  /// No description provided for @businessReportMetric_recordedPosition.
  ///
  /// In en, this message translates to:
  /// **'Net Position Based on Records'**
  String get businessReportMetric_recordedPosition;

  /// No description provided for @businessReportMetric_supportedDifference.
  ///
  /// In en, this message translates to:
  /// **'Supported principal difference'**
  String get businessReportMetric_supportedDifference;

  /// No description provided for @businessReportMetric_unsupportedGross.
  ///
  /// In en, this message translates to:
  /// **'Unsupported external gross'**
  String get businessReportMetric_unsupportedGross;

  /// No description provided for @businessReportMetric_observed.
  ///
  /// In en, this message translates to:
  /// **'Reconciliation observations'**
  String get businessReportMetric_observed;

  /// No description provided for @m511Units.
  ///
  /// In en, this message translates to:
  /// **'Multiple units'**
  String get m511Units;

  /// No description provided for @m511UnitsHelp.
  ///
  /// In en, this message translates to:
  /// **'Set purchase and sale units per product. Stock is counted in the base unit.'**
  String get m511UnitsHelp;

  /// No description provided for @m511UnitFilter.
  ///
  /// In en, this message translates to:
  /// **'Unit name or alias'**
  String get m511UnitFilter;

  /// No description provided for @m511PriceFilter.
  ///
  /// In en, this message translates to:
  /// **'Filter by normal price of this unit'**
  String get m511PriceFilter;

  /// No description provided for @m511UnitsDisabled.
  ///
  /// In en, this message translates to:
  /// **'Multiple units are disabled in store settings.'**
  String get m511UnitsDisabled;

  /// No description provided for @m511UnitInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a unit name, a positive whole conversion factor and at least one use.'**
  String get m511UnitInvalid;

  /// No description provided for @m511UnitDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Give active units distinct names, such as Case 20 and Case 24.'**
  String get m511UnitDuplicate;

  /// No description provided for @m511BaseUnit.
  ///
  /// In en, this message translates to:
  /// **'Base unit'**
  String get m511BaseUnit;

  /// No description provided for @m511AddUnit.
  ///
  /// In en, this message translates to:
  /// **'Add unit'**
  String get m511AddUnit;

  /// No description provided for @m511AddCount.
  ///
  /// In en, this message translates to:
  /// **'Add counting unit'**
  String get m511AddCount;

  /// No description provided for @m511ApplyUnits.
  ///
  /// In en, this message translates to:
  /// **'Apply units to selected candidates'**
  String get m511ApplyUnits;

  /// No description provided for @m511EditUnit.
  ///
  /// In en, this message translates to:
  /// **'Edit unit'**
  String get m511EditUnit;

  /// No description provided for @m511UnitName.
  ///
  /// In en, this message translates to:
  /// **'Unit name'**
  String get m511UnitName;

  /// No description provided for @m511UnitAlias.
  ///
  /// In en, this message translates to:
  /// **'Unit alias'**
  String get m511UnitAlias;

  /// No description provided for @m511Factor.
  ///
  /// In en, this message translates to:
  /// **'Base units per unit'**
  String get m511Factor;

  /// No description provided for @m511UnitPrice.
  ///
  /// In en, this message translates to:
  /// **'Special selling price per unit'**
  String get m511UnitPrice;

  /// No description provided for @m511PurchaseUnit.
  ///
  /// In en, this message translates to:
  /// **'Use for purchases'**
  String get m511PurchaseUnit;

  /// No description provided for @m511SaleUnit.
  ///
  /// In en, this message translates to:
  /// **'Use for sales'**
  String get m511SaleUnit;

  /// No description provided for @m511ActiveUnit.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get m511ActiveUnit;

  /// No description provided for @m511InactiveUnit.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get m511InactiveUnit;

  /// No description provided for @m511UnitUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This unit is inactive or unavailable for this operation.'**
  String get m511UnitUnavailable;

  /// No description provided for @m511UnitChanged.
  ///
  /// In en, this message translates to:
  /// **'The unit changed. Review the current unit, quantity and price before saving.'**
  String get m511UnitChanged;

  /// No description provided for @m572Province.
  ///
  /// In en, this message translates to:
  /// **'Province'**
  String get m572Province;

  /// No description provided for @m572Regency.
  ///
  /// In en, this message translates to:
  /// **'Regency or city'**
  String get m572Regency;

  /// No description provided for @m572District.
  ///
  /// In en, this message translates to:
  /// **'District'**
  String get m572District;

  /// No description provided for @m572Village.
  ///
  /// In en, this message translates to:
  /// **'Village or urban village'**
  String get m572Village;

  /// No description provided for @m572PostalCode.
  ///
  /// In en, this message translates to:
  /// **'Postal code'**
  String get m572PostalCode;

  /// No description provided for @m572AddressDetail.
  ///
  /// In en, this message translates to:
  /// **'Address details'**
  String get m572AddressDetail;

  /// No description provided for @m572SelectProvinceFirst.
  ///
  /// In en, this message translates to:
  /// **'Select a province first'**
  String get m572SelectProvinceFirst;

  /// No description provided for @m572SelectRegencyFirst.
  ///
  /// In en, this message translates to:
  /// **'Select a regency or city first'**
  String get m572SelectRegencyFirst;

  /// No description provided for @m572SelectDistrictFirst.
  ///
  /// In en, this message translates to:
  /// **'Select a district first'**
  String get m572SelectDistrictFirst;

  /// No description provided for @m572SearchRegion.
  ///
  /// In en, this message translates to:
  /// **'Search regions'**
  String get m572SearchRegion;

  /// No description provided for @m572ClearRegion.
  ///
  /// In en, this message translates to:
  /// **'Clear region selection'**
  String get m572ClearRegion;

  /// No description provided for @m572NoRegionResults.
  ///
  /// In en, this message translates to:
  /// **'No matching regions'**
  String get m572NoRegionResults;

  /// No description provided for @m572ChoosePostalDistrict.
  ///
  /// In en, this message translates to:
  /// **'Choose a district for this postal code'**
  String get m572ChoosePostalDistrict;

  /// No description provided for @m572ChoosePostalCode.
  ///
  /// In en, this message translates to:
  /// **'Choose the matching postal code'**
  String get m572ChoosePostalCode;

  /// No description provided for @m572PostalMissing.
  ///
  /// In en, this message translates to:
  /// **'This postal code is missing from the reference. Check it or continue with a manual address.'**
  String get m572PostalMissing;

  /// No description provided for @m572VillagePostalMissing.
  ///
  /// In en, this message translates to:
  /// **'The reference has no postal code for this village. You can enter one manually.'**
  String get m572VillagePostalMissing;

  /// No description provided for @m572PostalConflict.
  ///
  /// In en, this message translates to:
  /// **'The postal code and village do not match. Review the address selections.'**
  String get m572PostalConflict;

  /// No description provided for @m572PostalChanged.
  ///
  /// In en, this message translates to:
  /// **'The postal code was updated to match the selected village.'**
  String get m572PostalChanged;

  /// No description provided for @m572AddressUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The regional reference could not be opened. You can enter the address manually.'**
  String get m572AddressUnavailable;

  /// No description provided for @m572AddressManualHelp.
  ///
  /// In en, this message translates to:
  /// **'Enter the address here if the region is missing. Postal code suggestions come from a community reference.'**
  String get m572AddressManualHelp;

  /// No description provided for @m572PostalIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Enter a five-digit postal code or leave it blank.'**
  String get m572PostalIncomplete;

  /// No description provided for @m572AddressInvalid.
  ///
  /// In en, this message translates to:
  /// **'Review the address details and region selections.'**
  String get m572AddressInvalid;

  /// No description provided for @m572PinKeypadHint.
  ///
  /// In en, this message translates to:
  /// **'Use the on-screen PIN keypad'**
  String get m572PinKeypadHint;

  /// No description provided for @m572PinDeleteDigit.
  ///
  /// In en, this message translates to:
  /// **'Delete one digit'**
  String get m572PinDeleteDigit;

  /// No description provided for @m572SafeBackupCode.
  ///
  /// In en, this message translates to:
  /// **'Safe Backup recovery code'**
  String get m572SafeBackupCode;

  /// No description provided for @m572BackupCodeInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid Safe Backup recovery code.'**
  String get m572BackupCodeInvalid;

  /// No description provided for @archiveCannotBeValidated.
  ///
  /// In en, this message translates to:
  /// **'Could not restore the archive. Check the backup file or recovery code and try again.'**
  String get archiveCannotBeValidated;

  /// No description provided for @m572LoadSelectedArchive.
  ///
  /// In en, this message translates to:
  /// **'Open selected archive'**
  String get m572LoadSelectedArchive;

  /// No description provided for @m572PreviewRestore.
  ///
  /// In en, this message translates to:
  /// **'Preview restore'**
  String get m572PreviewRestore;

  /// No description provided for @m572SetupNew.
  ///
  /// In en, this message translates to:
  /// **'Create a New Store'**
  String get m572SetupNew;

  /// No description provided for @m572SetupNewHelp.
  ///
  /// In en, this message translates to:
  /// **'Start bookkeeping and checkout from scratch.'**
  String get m572SetupNewHelp;

  /// No description provided for @m572SetupExisting.
  ///
  /// In en, this message translates to:
  /// **'Continue an Existing Store'**
  String get m572SetupExisting;

  /// No description provided for @m572SetupExistingHelp.
  ///
  /// In en, this message translates to:
  /// **'Restore data from a previous backup.'**
  String get m572SetupExistingHelp;

  /// No description provided for @m572SetupRestoreSource.
  ///
  /// In en, this message translates to:
  /// **'Choose a backup source'**
  String get m572SetupRestoreSource;

  /// No description provided for @m572SetupRestoreUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Restore during setup is available on Android and Web.'**
  String get m572SetupRestoreUnavailable;

  /// No description provided for @m572SetupChooseMode.
  ///
  /// In en, this message translates to:
  /// **'Choose an operating mode'**
  String get m572SetupChooseMode;

  /// No description provided for @m572SetupSaved.
  ///
  /// In en, this message translates to:
  /// **'Progress saved'**
  String get m572SetupSaved;

  /// No description provided for @m572SetupUnset.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get m572SetupUnset;

  /// No description provided for @m572SetupOn.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get m572SetupOn;

  /// No description provided for @m572SetupOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get m572SetupOff;

  /// No description provided for @m572SetupPinReady.
  ///
  /// In en, this message translates to:
  /// **'Owner PIN is set up.'**
  String get m572SetupPinReady;

  /// No description provided for @m572SetupBothPinsReady.
  ///
  /// In en, this message translates to:
  /// **'Owner and Warehouse PINs are set up.'**
  String get m572SetupBothPinsReady;

  /// No description provided for @m572SetupPinDeferred.
  ///
  /// In en, this message translates to:
  /// **'No Owner PIN. You can set one up later in Management.'**
  String get m572SetupPinDeferred;

  /// No description provided for @m572SetupPrinterOpened.
  ///
  /// In en, this message translates to:
  /// **'Printer settings opened.'**
  String get m572SetupPrinterOpened;

  /// No description provided for @m572ModeCompare.
  ///
  /// In en, this message translates to:
  /// **'Compare operating modes'**
  String get m572ModeCompare;

  /// No description provided for @m5164ModePdfNoViewer.
  ///
  /// In en, this message translates to:
  /// **'No PDF viewer is available. You can save a local copy of the comparison.'**
  String get m5164ModePdfNoViewer;

  /// No description provided for @m5164ModePdfSave.
  ///
  /// In en, this message translates to:
  /// **'Save PDF'**
  String get m5164ModePdfSave;

  /// No description provided for @m5164ModePdfSaved.
  ///
  /// In en, this message translates to:
  /// **'Comparison PDF saved.'**
  String get m5164ModePdfSaved;

  /// No description provided for @m5164ModePdfUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Could not open or save the comparison PDF. Try again.'**
  String get m5164ModePdfUnavailable;

  /// No description provided for @m572ModeWebsite.
  ///
  /// In en, this message translates to:
  /// **'Learn more on the SkyBee website'**
  String get m572ModeWebsite;

  /// No description provided for @m572ModeWebsitePending.
  ///
  /// In en, this message translates to:
  /// **'The website link is unavailable in this version.'**
  String get m572ModeWebsitePending;

  /// No description provided for @m572ModeSimpleExample.
  ///
  /// In en, this message translates to:
  /// **'For stores getting started with checkout and basic bookkeeping.'**
  String get m572ModeSimpleExample;

  /// No description provided for @m572ModeGrowingExample.
  ///
  /// In en, this message translates to:
  /// **'For stores with a broader catalog that track selected stock.'**
  String get m572ModeGrowingExample;

  /// No description provided for @m572ModeAdvancedExample.
  ///
  /// In en, this message translates to:
  /// **'For stores that track all stock and separate warehouse duties.'**
  String get m572ModeAdvancedExample;

  /// No description provided for @m572ModeCustomExample.
  ///
  /// In en, this message translates to:
  /// **'For stores that want to choose which features to use.'**
  String get m572ModeCustomExample;

  /// No description provided for @m572ModeChanging.
  ///
  /// In en, this message translates to:
  /// **'Change modes under Store settings → Catalog, Stock & Features → Operating modes. Review the impact before applying. Products, balances, and transaction history are retained.'**
  String get m572ModeChanging;

  /// No description provided for @m572PrimaryShortcutHelp.
  ///
  /// In en, this message translates to:
  /// **'These options control shortcuts on the main Cashier screen. The receivables list and Sales Returns are always in More. Credit payments are configured separately.'**
  String get m572PrimaryShortcutHelp;

  /// No description provided for @m572PrinterUnregistered.
  ///
  /// In en, this message translates to:
  /// **'No printer registered'**
  String get m572PrinterUnregistered;

  /// No description provided for @m572PrinterUnselected.
  ///
  /// In en, this message translates to:
  /// **'Printer registered, none selected'**
  String get m572PrinterUnselected;

  /// No description provided for @m572PrinterUnknown.
  ///
  /// In en, this message translates to:
  /// **'Printer connection status could not be confirmed'**
  String get m572PrinterUnknown;

  /// No description provided for @m572FavoritesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No favorite products yet'**
  String get m572FavoritesEmpty;

  /// No description provided for @m572FavoritesEmptyHelp.
  ///
  /// In en, this message translates to:
  /// **'Start making sales. Frequently sold products will appear here automatically.'**
  String get m572FavoritesEmptyHelp;

  /// No description provided for @m572FavoritesUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Favorite products are currently unavailable for sale'**
  String get m572FavoritesUnavailable;

  /// No description provided for @m572FavoritesFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load favorite products'**
  String get m572FavoritesFailed;

  /// No description provided for @m572ModePolicies.
  ///
  /// In en, this message translates to:
  /// **'Features and policies'**
  String get m572ModePolicies;

  /// No description provided for @m572ModeCreditShortcut.
  ///
  /// In en, this message translates to:
  /// **'Receivables shortcut on the main Cashier screen'**
  String get m572ModeCreditShortcut;

  /// No description provided for @m572ModeReturnsShortcut.
  ///
  /// In en, this message translates to:
  /// **'Sales Returns shortcut on the main Cashier screen'**
  String get m572ModeReturnsShortcut;

  /// No description provided for @m572OwnerRecoveryTitle.
  ///
  /// In en, this message translates to:
  /// **'PIN Recovery Code'**
  String get m572OwnerRecoveryTitle;

  /// No description provided for @m572OwnerRecoveryDocument.
  ///
  /// In en, this message translates to:
  /// **'SkyBee POS — Access Recovery Information'**
  String get m572OwnerRecoveryDocument;

  /// No description provided for @m572OwnerRecoveryDate.
  ///
  /// In en, this message translates to:
  /// **'Created'**
  String get m572OwnerRecoveryDate;

  /// No description provided for @m572OwnerRecoveryInstructions.
  ///
  /// In en, this message translates to:
  /// **'Recovery instructions'**
  String get m572OwnerRecoveryInstructions;

  /// No description provided for @m572OwnerRecoveryImportant.
  ///
  /// In en, this message translates to:
  /// **'Important'**
  String get m572OwnerRecoveryImportant;

  /// No description provided for @m572OwnerRecoveryPurpose.
  ///
  /// In en, this message translates to:
  /// **'Use this recovery code to regain Owner access if you forget your SkyBee POS security PIN.'**
  String get m572OwnerRecoveryPurpose;

  /// No description provided for @m572OwnerRecoverySteps.
  ///
  /// In en, this message translates to:
  /// **'1. Open SkyBee POS.\n2. On the PIN authentication screen, select Forgot PIN.\n3. Enter the saved recovery code.\n4. Create a new PIN.'**
  String get m572OwnerRecoverySteps;

  /// No description provided for @m572OwnerRecoverySafety.
  ///
  /// In en, this message translates to:
  /// **'Keep the recovery sheet somewhere safe.\nDo not forward this email to anyone.\nThe PIN recovery code differs from the Secure Backup recovery code.\nSkyBee developers will never ask for your recovery code.'**
  String get m572OwnerRecoverySafety;

  /// No description provided for @m572OwnerRecoveryWarning.
  ///
  /// In en, this message translates to:
  /// **'Anyone with this code can recover Owner access. Continue only to a location or recipient you trust.'**
  String get m572OwnerRecoveryWarning;

  /// No description provided for @m572OwnerRecoveryPrivate.
  ///
  /// In en, this message translates to:
  /// **'Confidential · keep this sheet somewhere safe.'**
  String get m572OwnerRecoveryPrivate;

  /// No description provided for @m572OwnerRecoveryCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get m572OwnerRecoveryCopy;

  /// No description provided for @m572OwnerRecoveryShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get m572OwnerRecoveryShare;

  /// No description provided for @m572OwnerRecoveryPrint.
  ///
  /// In en, this message translates to:
  /// **'Print'**
  String get m572OwnerRecoveryPrint;

  /// No description provided for @m572OwnerRecoveryEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get m572OwnerRecoveryEmail;

  /// No description provided for @m572OwnerRecoveryDownload.
  ///
  /// In en, this message translates to:
  /// **'Download PDF'**
  String get m572OwnerRecoveryDownload;

  /// No description provided for @m572OwnerRecoverySavePdf.
  ///
  /// In en, this message translates to:
  /// **'Save PDF to the selected location'**
  String get m572OwnerRecoverySavePdf;

  /// No description provided for @m572OwnerRecoveryWebShare.
  ///
  /// In en, this message translates to:
  /// **'When sharing is unavailable in this browser, download the PDF and share it yourself.'**
  String get m572OwnerRecoveryWebShare;

  /// No description provided for @m572OwnerRecoveryCopied.
  ///
  /// In en, this message translates to:
  /// **'Code copied to the clipboard.'**
  String get m572OwnerRecoveryCopied;

  /// No description provided for @m572OwnerRecoveryClipboardNotice.
  ///
  /// In en, this message translates to:
  /// **'Clear the clipboard copy and its history after use.'**
  String get m572OwnerRecoveryClipboardNotice;

  /// No description provided for @m572OwnerRecoveryEmailNotice.
  ///
  /// In en, this message translates to:
  /// **'SkyBee opens an email draft. Download the PDF and select the file to attach. Check the recipient before sending.'**
  String get m572OwnerRecoveryEmailNotice;

  /// No description provided for @m572OwnerRecoveryEmailAttachment.
  ///
  /// In en, this message translates to:
  /// **'The recovery code is in the recovery sheet you choose to attach.'**
  String get m572OwnerRecoveryEmailAttachment;

  /// No description provided for @m572OwnerRecoveryEmailClose.
  ///
  /// In en, this message translates to:
  /// **'This email was prepared at the user\'s request through SkyBee POS.'**
  String get m572OwnerRecoveryEmailClose;

  /// No description provided for @m572OwnerRecoveryUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This device or browser could not open that action. Use Download PDF if available.'**
  String get m572OwnerRecoveryUnavailable;

  /// No description provided for @m572OwnerRecoveryFileWarning.
  ///
  /// In en, this message translates to:
  /// **'The PDF and system preview contain the code. Control access and delete copies when you no longer need them.'**
  String get m572OwnerRecoveryFileWarning;

  /// No description provided for @m572ReceiptContent.
  ///
  /// In en, this message translates to:
  /// **'Receipt content'**
  String get m572ReceiptContent;

  /// No description provided for @m572ReceiptShowAddress.
  ///
  /// In en, this message translates to:
  /// **'Show store address'**
  String get m572ReceiptShowAddress;

  /// No description provided for @m572ReceiptShowPostal.
  ///
  /// In en, this message translates to:
  /// **'Include postal code'**
  String get m572ReceiptShowPostal;

  /// No description provided for @m572ReceiptShowContact.
  ///
  /// In en, this message translates to:
  /// **'Show store phone number'**
  String get m572ReceiptShowContact;

  /// No description provided for @m572ReceiptShowFooter.
  ///
  /// In en, this message translates to:
  /// **'Show receipt footer'**
  String get m572ReceiptShowFooter;

  /// No description provided for @m572ReceiptLivePreview.
  ///
  /// In en, this message translates to:
  /// **'Live receipt content preview'**
  String get m572ReceiptLivePreview;

  /// No description provided for @m572ReceiptLegacyAddress.
  ///
  /// In en, this message translates to:
  /// **'This address was saved as free text. Any postal code in that text stays on the receipt to preserve the original address.'**
  String get m572ReceiptLegacyAddress;

  /// No description provided for @m572ReceiptExampleNumber.
  ///
  /// In en, this message translates to:
  /// **'SAMPLE RECEIPT'**
  String get m572ReceiptExampleNumber;

  /// No description provided for @m572ReceiptExampleItem.
  ///
  /// In en, this message translates to:
  /// **'Sample item'**
  String get m572ReceiptExampleItem;

  /// No description provided for @m572ReceiptContentChanged.
  ///
  /// In en, this message translates to:
  /// **'Receipt content settings have changed. Reopen this page to load the latest settings.'**
  String get m572ReceiptContentChanged;

  /// No description provided for @m572ReceiptContentUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Receipt content settings are unavailable for this store schema.'**
  String get m572ReceiptContentUnavailable;

  /// No description provided for @m572DeferPinHelp.
  ///
  /// In en, this message translates to:
  /// **'You can set up your PIN now or later in Management Security.'**
  String get m572DeferPinHelp;

  /// No description provided for @m571Feedback.
  ///
  /// In en, this message translates to:
  /// **'Sound & vibration'**
  String get m571Feedback;

  /// No description provided for @m571OperationSound.
  ///
  /// In en, this message translates to:
  /// **'Operational sound'**
  String get m571OperationSound;

  /// No description provided for @m571Vibration.
  ///
  /// In en, this message translates to:
  /// **'Vibration'**
  String get m571Vibration;

  /// No description provided for @m571RequireMember.
  ///
  /// In en, this message translates to:
  /// **'Require a linked member'**
  String get m571RequireMember;

  /// No description provided for @m571ReceivablesShortcut.
  ///
  /// In en, this message translates to:
  /// **'Receivables list shortcut'**
  String get m571ReceivablesShortcut;

  /// No description provided for @m571CreditOption.
  ///
  /// In en, this message translates to:
  /// **'Entirely on credit'**
  String get m571CreditOption;

  /// No description provided for @m571MemberLocked.
  ///
  /// In en, this message translates to:
  /// **'The store requires a member for every sale.'**
  String get m571MemberLocked;

  /// No description provided for @m571CashRecording.
  ///
  /// In en, this message translates to:
  /// **'Cash recording'**
  String get m571CashRecording;

  /// No description provided for @m571CashLocked.
  ///
  /// In en, this message translates to:
  /// **'A current or scheduled cash audit requires this shortcut.'**
  String get m571CashLocked;

  /// No description provided for @m571SelectMember.
  ///
  /// In en, this message translates to:
  /// **'Select a member or prepare a new member.'**
  String get m571SelectMember;

  /// No description provided for @m571MemberPrepared.
  ///
  /// In en, this message translates to:
  /// **'New member prepared. The profile is saved when the sale succeeds.'**
  String get m571MemberPrepared;

  /// No description provided for @m571ChangeMember.
  ///
  /// In en, this message translates to:
  /// **'Change member'**
  String get m571ChangeMember;

  /// No description provided for @m571CreateMember.
  ///
  /// In en, this message translates to:
  /// **'Create new member'**
  String get m571CreateMember;

  /// No description provided for @m571PrepareMember.
  ///
  /// In en, this message translates to:
  /// **'Use new member'**
  String get m571PrepareMember;

  /// No description provided for @m571RetainedQris.
  ///
  /// In en, this message translates to:
  /// **'QRIS is confirmed for this draft. Clear the confirmation to change the method or amount.'**
  String get m571RetainedQris;

  /// No description provided for @m571TotalCredit.
  ///
  /// In en, this message translates to:
  /// **'Total credit recorded'**
  String get m571TotalCredit;

  /// No description provided for @m571TotalRepayments.
  ///
  /// In en, this message translates to:
  /// **'Total repayments'**
  String get m571TotalRepayments;

  /// No description provided for @m571CreditReturns.
  ///
  /// In en, this message translates to:
  /// **'Credit reductions from returns'**
  String get m571CreditReturns;

  /// No description provided for @m571CreditVoids.
  ///
  /// In en, this message translates to:
  /// **'Credit sale reversals'**
  String get m571CreditVoids;

  /// No description provided for @m571CreditCorrections.
  ///
  /// In en, this message translates to:
  /// **'Repayment corrections'**
  String get m571CreditCorrections;

  /// No description provided for @m571PayCredit.
  ///
  /// In en, this message translates to:
  /// **'Repay credit'**
  String get m571PayCredit;

  /// No description provided for @m571CreditEvent.
  ///
  /// In en, this message translates to:
  /// **'Credit recorded'**
  String get m571CreditEvent;

  /// User-facing Management access
  ///
  /// In en, this message translates to:
  /// **'Management access'**
  String get managementAccess;

  /// User-facing Address (optional)
  ///
  /// In en, this message translates to:
  /// **'Address (optional)'**
  String get addressOptional;

  /// User-facing Correction reason
  ///
  /// In en, this message translates to:
  /// **'Correction reason'**
  String get correctionReason;

  /// User-facing Archive
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get archive;

  /// User-facing Archive product?
  ///
  /// In en, this message translates to:
  /// **'Archive product?'**
  String get archiveProduct;

  /// User-facing Archive record?
  ///
  /// In en, this message translates to:
  /// **'Archive record?'**
  String get archiveRecord;

  /// User-facing Products
  ///
  /// In en, this message translates to:
  /// **'Products'**
  String get products;

  /// User-facing Receive stock
  ///
  /// In en, this message translates to:
  /// **'Receive stock'**
  String get receiveStock;

  /// User-facing Stock cannot be sold from its expiry date in the store time zone. Enable tracking to record dates; undated stock is marked as unrecorded.
  ///
  /// In en, this message translates to:
  /// **'Stock cannot be sold from its expiry date in the store time zone. Enable tracking to record dates; undated stock is marked as unrecorded.'**
  String get stockCannotBeSoldFromItsExpiry;

  /// User-facing Barcode (optional)
  ///
  /// In en, this message translates to:
  /// **'Barcode (optional)'**
  String get barcodeOptional;

  /// User-facing Cancel
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// User-facing Reverse latest receipt
  ///
  /// In en, this message translates to:
  /// **'Reverse latest receipt'**
  String get reverseLatestReceipt;

  /// User-facing Pay
  ///
  /// In en, this message translates to:
  /// **'Pay'**
  String get pay;

  /// User-facing No products yet.
  ///
  /// In en, this message translates to:
  /// **'No products yet.'**
  String get noProductsYet;

  /// Empty archived product list.
  ///
  /// In en, this message translates to:
  /// **'No archived products.'**
  String get warehouseNoArchivedProducts;

  /// Status of a warehouse item with stock tracking off.
  ///
  /// In en, this message translates to:
  /// **'Stock is not tracked'**
  String get warehouseStockUntracked;

  /// User-facing No records yet.
  ///
  /// In en, this message translates to:
  /// **'No records yet.'**
  String get noRecordsYet;

  /// Status atau tindakan dalam penyempurnaan antarmuka M5.6.1.
  ///
  /// In en, this message translates to:
  /// **'No transactions match these filters.'**
  String get saleHistoryFilteredEmpty;

  /// Empty member activity list for a selected date range.
  ///
  /// In en, this message translates to:
  /// **'No member activity in this period.'**
  String get memberHistoryPeriodEmpty;

  /// Status atau tindakan dalam penyempurnaan antarmuka M5.6.1.
  ///
  /// In en, this message translates to:
  /// **'No journal entries match these filters.'**
  String get financeJournalFilteredEmpty;

  /// Status atau tindakan dalam penyempurnaan antarmuka M5.6.1.
  ///
  /// In en, this message translates to:
  /// **'This employee advance could not be found.'**
  String get payrollAdvanceMissing;

  /// Status atau tindakan dalam penyempurnaan antarmuka M5.6.1.
  ///
  /// In en, this message translates to:
  /// **'Go back'**
  String get goBack;

  /// Visible risk of the active Simple Backup mode.
  ///
  /// In en, this message translates to:
  /// **'Anyone with a new Simple Backup file can open its store data.'**
  String get backupSimpleFileAccess;

  /// Status atau tindakan dalam penyempurnaan antarmuka M5.6.1.
  ///
  /// In en, this message translates to:
  /// **'Cancelling the payment reverses its records and updates the outstanding balance. The original payment remains in history.'**
  String get salePaymentUndoNotice;

  /// Status atau tindakan dalam penyempurnaan antarmuka M5.6.1.
  ///
  /// In en, this message translates to:
  /// **'This invoice will be cancelled and removed from the outstanding balance. The original invoice stays in history.'**
  String get supplierInvoiceVoidNotice;

  /// Status atau tindakan dalam penyempurnaan antarmuka M5.6.1.
  ///
  /// In en, this message translates to:
  /// **'This reversal corrects the payment and updates the outstanding invoice balance. The original payment stays in history.'**
  String get supplierPaymentUndoNotice;

  /// Status atau tindakan dalam penyempurnaan antarmuka M5.6.1.
  ///
  /// In en, this message translates to:
  /// **'Cancel draft payslip'**
  String get payrollCancelDraftAction;

  /// Status atau tindakan dalam penyempurnaan antarmuka M5.6.1.
  ///
  /// In en, this message translates to:
  /// **'Reverse wage payment'**
  String get payrollReversePaymentAction;

  /// Status atau tindakan dalam penyempurnaan antarmuka M5.6.1.
  ///
  /// In en, this message translates to:
  /// **'This draft will be cancelled. Its history will be kept.'**
  String get payrollCancelDraftNotice;

  /// Status atau tindakan dalam penyempurnaan antarmuka M5.6.1.
  ///
  /// In en, this message translates to:
  /// **'SkyBee records the reversal and keeps the original in history.'**
  String get payrollReverseNotice;

  /// Status atau tindakan dalam penyempurnaan antarmuka M5.6.1.
  ///
  /// In en, this message translates to:
  /// **'Deleting the store does not change Google accounts, device biometrics, or other apps.'**
  String get resetDeviceScopeHelp;

  /// Help title for the scope of shop deletion.
  ///
  /// In en, this message translates to:
  /// **'What stays on this device'**
  String get resetDeviceScopeTitle;

  /// User-facing No history yet.
  ///
  /// In en, this message translates to:
  /// **'No history yet.'**
  String get noHistoryYet;

  /// User-facing Uncategorized
  ///
  /// In en, this message translates to:
  /// **'Uncategorized'**
  String get uncategorized;

  /// User-facing Create a PIN for inventory and settings. Keep the recovery code outside this device.
  ///
  /// In en, this message translates to:
  /// **'Create a PIN for inventory and settings. Keep the recovery code outside this device.'**
  String get createAPinForInventoryAndSettings;

  /// User-facing Create management PIN
  ///
  /// In en, this message translates to:
  /// **'Create management PIN'**
  String get createManagementPin;

  /// User-facing Generate code
  ///
  /// In en, this message translates to:
  /// **'Generate code'**
  String get generateCode;

  /// User-facing Open management
  ///
  /// In en, this message translates to:
  /// **'Open management'**
  String get openManagement;

  /// User-facing Search or add category
  ///
  /// In en, this message translates to:
  /// **'Search or add category'**
  String get searchOrAddCategory;

  /// User-facing Search or add supplier
  ///
  /// In en, this message translates to:
  /// **'Search or add supplier'**
  String get searchOrAddSupplier;

  /// User-facing Search products
  ///
  /// In en, this message translates to:
  /// **'Search products'**
  String get searchProducts;

  /// User-facing Search name prefix
  ///
  /// In en, this message translates to:
  /// **'Search name prefix'**
  String get searchNamePrefix;

  /// User-facing Search product name prefix
  ///
  /// In en, this message translates to:
  /// **'Search product name prefix'**
  String get searchProductNamePrefix;

  /// User-facing Write this code down and store it outside this device. It is shown only once. If both PIN and code are lost, management access requires a valid recovery procedure.
  ///
  /// In en, this message translates to:
  /// **'Write this code down and store it outside this device. It is shown only once. If both PIN and code are lost, management access requires a valid recovery procedure.'**
  String get writeThisCodeDownAndStoreIt;

  /// User-facing Record damaged or expired stock
  ///
  /// In en, this message translates to:
  /// **'Record damaged or expired stock'**
  String get recordDamagedOrExpiredStock;

  /// User-facing Try again
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// User-facing Shopping list
  ///
  /// In en, this message translates to:
  /// **'Shopping list'**
  String get shoppingList;

  /// User-facing Product details
  ///
  /// In en, this message translates to:
  /// **'Product details'**
  String get productDetails;

  /// User-facing Inventory
  ///
  /// In en, this message translates to:
  /// **'Inventory'**
  String get inventory;

  /// User-facing Use recovery code
  ///
  /// In en, this message translates to:
  /// **'Use recovery code'**
  String get useRecoveryCode;

  /// User-facing Price
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get price;

  /// User-facing Purchase price when stock is empty
  ///
  /// In en, this message translates to:
  /// **'Purchase price when stock is empty'**
  String get purchasePriceWhenStockIsEmpty;

  /// User-facing Purchase price per unit
  ///
  /// In en, this message translates to:
  /// **'Purchase price per pcs'**
  String get purchasePricePerUnit;

  /// User-facing Price saved.
  ///
  /// In en, this message translates to:
  /// **'Price saved.'**
  String get priceSaved;

  /// User-facing Selling price
  ///
  /// In en, this message translates to:
  /// **'Selling price'**
  String get sellingPrice;

  /// User-facing Debts
  ///
  /// In en, this message translates to:
  /// **'Debts'**
  String get debts;

  /// User-facing Initial quantity
  ///
  /// In en, this message translates to:
  /// **'Initial quantity'**
  String get initialQuantity;

  /// User-facing Current physical quantity
  ///
  /// In en, this message translates to:
  /// **'Current physical quantity'**
  String get currentPhysicalQuantity;

  /// User-facing Unit quantity
  ///
  /// In en, this message translates to:
  /// **'Unit quantity'**
  String get unitQuantity;

  /// User-facing Cashier
  ///
  /// In en, this message translates to:
  /// **'Cashier'**
  String get cashier;

  /// User-facing Checkout, receivables, reports, printing and backups will be added in later stages.
  ///
  /// In en, this message translates to:
  /// **'Checkout, receivables, reports, printing and backups will be added in later stages.'**
  String get checkoutReceivablesReportsPrintingAndBackupsWill;

  /// User-facing Categories
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get categories;

  /// User-facing Category (optional)
  ///
  /// In en, this message translates to:
  /// **'Category (optional)'**
  String get categoryOptional;

  /// User-facing Saved category
  ///
  /// In en, this message translates to:
  /// **'Saved category'**
  String get savedCategory;

  /// User-facing Expiry yyyy-MM-dd (optional)
  ///
  /// In en, this message translates to:
  /// **'Expiry yyyy-MM-dd (optional)'**
  String get expiryYyyyMmDdOptional;

  /// User-facing Manage
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get manage;

  /// User-facing Type a name prefix, then select
  ///
  /// In en, this message translates to:
  /// **'Type a name prefix, then select'**
  String get typeANamePrefixThenSelect;

  /// User-facing Recovery code
  ///
  /// In en, this message translates to:
  /// **'Recovery code'**
  String get recoveryCode;

  /// User-facing Store code (automatic if empty)
  ///
  /// In en, this message translates to:
  /// **'Store code (automatic if empty)'**
  String get storeCodeAutomaticIfEmpty;

  /// User-facing Code, barcode and category
  ///
  /// In en, this message translates to:
  /// **'Code, barcode and category'**
  String get codeBarcodeAndCategory;

  /// User-facing Confirm new PIN
  ///
  /// In en, this message translates to:
  /// **'Confirm new PIN'**
  String get confirmNewPin;

  /// User-facing Correct latest receipt
  ///
  /// In en, this message translates to:
  /// **'Correct latest receipt'**
  String get correctLatestReceipt;

  /// User-facing Clear selection
  ///
  /// In en, this message translates to:
  /// **'Clear selection'**
  String get clearSelection;

  /// User-facing Lock
  ///
  /// In en, this message translates to:
  /// **'Lock'**
  String get lock;

  /// User-facing Continue
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueAction;

  /// User-facing Enter a valid amount, quantity and yyyy-MM-dd date.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid amount, quantity and yyyy-MM-dd date.'**
  String get enterAValidAmountQuantityAndYyyy;

  /// User-facing Forgot PIN or change recovery code
  ///
  /// In en, this message translates to:
  /// **'Forgot PIN or change recovery code'**
  String get forgotPinOrChangeRecoveryCode;

  /// User-facing Enter PIN again
  ///
  /// In en, this message translates to:
  /// **'Enter PIN again'**
  String get enterPinAgain;

  /// User-facing Checking…
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get checking;

  /// User-facing Expiring soon
  ///
  /// In en, this message translates to:
  /// **'Expiring soon'**
  String get expiringSoon;

  /// User-facing Preparing storage…
  ///
  /// In en, this message translates to:
  /// **'Preparing storage…'**
  String get preparingStorage;

  /// User-facing Saving…
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get saving;

  /// User-facing Load more
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get loadMore;

  /// User-facing Reload
  ///
  /// In en, this message translates to:
  /// **'Reload'**
  String get reload;

  /// User-facing Reload details
  ///
  /// In en, this message translates to:
  /// **'Reload details'**
  String get reloadDetails;

  /// User-facing Name
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get name;

  /// User-facing Product name
  ///
  /// In en, this message translates to:
  /// **'Product name'**
  String get productName;

  /// User-facing Search aliases, separated by commas
  ///
  /// In en, this message translates to:
  /// **'Search aliases, separated by commas'**
  String get searchAliasesSeparatedByCommas;

  /// User-facing Store name
  ///
  /// In en, this message translates to:
  /// **'Store name'**
  String get storeName;

  /// User-facing Name, code or barcode
  ///
  /// In en, this message translates to:
  /// **'Name, code or barcode'**
  String get nameCodeOrBarcode;

  /// User-facing Contact number (optional)
  ///
  /// In en, this message translates to:
  /// **'Contact number (optional)'**
  String get contactNumberOptional;

  /// User-facing Operation failed. Try again or check device storage.
  ///
  /// In en, this message translates to:
  /// **'Operation failed. Try again or check device storage.'**
  String get operationFailedTryAgainOrCheckDevice;

  /// User-facing PIN
  ///
  /// In en, this message translates to:
  /// **'PIN'**
  String get pin;

  /// User-facing New PIN
  ///
  /// In en, this message translates to:
  /// **'New PIN'**
  String get newPin;

  /// User-facing The four-digit PIN restricts access within the app; it does not encrypt the database or device. Keep the recovery code private.
  ///
  /// In en, this message translates to:
  /// **'The four-digit PIN restricts access within the app; it does not encrypt the database or device. Keep the recovery code private.'**
  String get theFourDigitPinRestrictsAccessWithin;

  /// User-facing Old PIN
  ///
  /// In en, this message translates to:
  /// **'Old PIN'**
  String get oldPin;

  /// User-facing Track expiry
  ///
  /// In en, this message translates to:
  /// **'Track expiry'**
  String get trackExpiry;

  /// User-facing Cashier search, cart and payments are not available yet. Open inventory using Manage.
  ///
  /// In en, this message translates to:
  /// **'Cashier search, cart and payments are not available yet. Open inventory using Manage.'**
  String get cashierSearchCartAndPaymentsAreNot;

  /// User-facing Next receipts
  ///
  /// In en, this message translates to:
  /// **'Next receipts'**
  String get nextReceipts;

  /// User-facing A receipt can be reversed only if no subsequent stock movement depends on it. Original records are retained.
  ///
  /// In en, this message translates to:
  /// **'A receipt can be reversed only if no subsequent stock movement depends on it. Original records are retained.'**
  String get aReceiptCanBeReversedOnlyIf;

  /// User-facing Settings saved.
  ///
  /// In en, this message translates to:
  /// **'Settings saved.'**
  String get settingsSaved;

  /// User-facing Store settings
  ///
  /// In en, this message translates to:
  /// **'Store settings'**
  String get storeSettings;

  /// User-facing Management
  ///
  /// In en, this message translates to:
  /// **'Management'**
  String get management;

  /// User-facing Cannot open management. Try again.
  ///
  /// In en, this message translates to:
  /// **'Cannot open management. Try again.'**
  String get cannotOpenManagementTryAgain;

  /// User-facing Management locked
  ///
  /// In en, this message translates to:
  /// **'Management locked'**
  String get managementLocked;

  /// User-facing Remove stock
  ///
  /// In en, this message translates to:
  /// **'Remove stock'**
  String get removeStock;

  /// Database open or archive restore rejected because the schema objects do not match the released version.
  ///
  /// In en, this message translates to:
  /// **'This database uses an incompatible SkyBee schema. The existing store data was kept.'**
  String get storeSchemaLineageMismatch;

  /// User-facing Cannot open storage.
  ///
  /// In en, this message translates to:
  /// **'Cannot open storage.'**
  String get cannotOpenStorage;

  /// Status penyerahan toko saat verifikasi cadangan masih menunggu.
  ///
  /// In en, this message translates to:
  /// **'The backup is ready. Waiting for the recovery copy to be verified.'**
  String get standaloneRecoveryVerification;

  /// User-facing Cannot open storage. Try again or check free device space.
  ///
  /// In en, this message translates to:
  /// **'Cannot open storage. Try again or check free device space.'**
  String get cannotOpenStorageTryAgainOrCheck;

  /// User-facing Local storage ready.
  ///
  /// In en, this message translates to:
  /// **'Local storage ready.'**
  String get localStorageReady;

  /// User-facing Check quantity, amount and date. Use whole units and a valid yyyy-MM-dd date.
  ///
  /// In en, this message translates to:
  /// **'Check quantity, amount and date. Use whole units and a valid yyyy-MM-dd date.'**
  String get checkQuantityAmountAndDateUseWhole;

  /// User-facing Stock and expiry warnings
  ///
  /// In en, this message translates to:
  /// **'Stock and expiry warnings'**
  String get stockAndExpiryWarnings;

  /// User-facing Low stock warning
  ///
  /// In en, this message translates to:
  /// **'Low stock warning'**
  String get lowStockWarning;

  /// User-facing Select category
  ///
  /// In en, this message translates to:
  /// **'Select category'**
  String get selectCategory;

  /// User-facing Select supplier
  ///
  /// In en, this message translates to:
  /// **'Select supplier'**
  String get selectSupplier;

  /// User-facing Restore
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restore;

  /// User-facing Restore product?
  ///
  /// In en, this message translates to:
  /// **'Restore product?'**
  String get restoreProduct;

  /// User-facing Restore record?
  ///
  /// In en, this message translates to:
  /// **'Restore record?'**
  String get restoreRecord;

  /// User-facing Product history
  ///
  /// In en, this message translates to:
  /// **'Product history'**
  String get productHistory;

  /// User-facing Stock and price history
  ///
  /// In en, this message translates to:
  /// **'Stock and price history'**
  String get stockAndPriceHistory;

  /// User-facing Session locked
  ///
  /// In en, this message translates to:
  /// **'Session locked'**
  String get sessionLocked;

  /// User-facing Save
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// User-facing Save product
  ///
  /// In en, this message translates to:
  /// **'Save product'**
  String get saveProduct;

  /// User-facing Save recovery code
  ///
  /// In en, this message translates to:
  /// **'Save recovery code'**
  String get saveRecoveryCode;

  /// User-facing Save settings
  ///
  /// In en, this message translates to:
  /// **'Save settings'**
  String get saveSettings;

  /// User-facing Product status updated.
  ///
  /// In en, this message translates to:
  /// **'Product status updated.'**
  String get productStatusUpdated;

  /// User-facing Stock
  ///
  /// In en, this message translates to:
  /// **'Stock'**
  String get stock;

  /// User-facing Initial stock and purchase price
  ///
  /// In en, this message translates to:
  /// **'Initial stock and purchase price'**
  String get initialStockAndPurchasePrice;

  /// User-facing Initial stock
  ///
  /// In en, this message translates to:
  /// **'Initial stock'**
  String get initialStock;

  /// User-facing Minimum stock
  ///
  /// In en, this message translates to:
  /// **'Minimum stock'**
  String get minimumStock;

  /// User-facing Stock count
  ///
  /// In en, this message translates to:
  /// **'Stock count'**
  String get stockCount;

  /// User-facing Stock by receipt
  ///
  /// In en, this message translates to:
  /// **'Stock by receipt'**
  String get stockByReceipt;

  /// User-facing Low stock
  ///
  /// In en, this message translates to:
  /// **'Low stock'**
  String get lowStock;

  /// User-facing I have saved it
  ///
  /// In en, this message translates to:
  /// **'I have saved it'**
  String get iHaveSavedIt;

  /// User-facing Suppliers
  ///
  /// In en, this message translates to:
  /// **'Suppliers'**
  String get suppliers;

  /// User-facing Supplier (optional)
  ///
  /// In en, this message translates to:
  /// **'Supplier (optional)'**
  String get supplierOptional;

  /// User-facing Add product
  ///
  /// In en, this message translates to:
  /// **'Add product'**
  String get addProduct;

  /// User-facing Show PIN
  ///
  /// In en, this message translates to:
  /// **'Show PIN'**
  String get showPin;

  /// User-facing Show archived
  ///
  /// In en, this message translates to:
  /// **'Show archived'**
  String get showArchived;

  /// User-facing Date not recorded
  ///
  /// In en, this message translates to:
  /// **'Date not recorded'**
  String get dateNotRecorded;

  /// User-facing Some stock has no recorded expiry date.
  ///
  /// In en, this message translates to:
  /// **'Some stock has no recorded expiry date.'**
  String get someStockHasNoRecordedExpiryDate;

  /// User-facing Expiry date yyyy-MM-dd (optional)
  ///
  /// In en, this message translates to:
  /// **'Expiry date yyyy-MM-dd (optional)'**
  String get expiryDateYyyyMmDdOptional;

  /// User-facing No supplier
  ///
  /// In en, this message translates to:
  /// **'No supplier'**
  String get noSupplier;

  /// User-facing Cannot undo.
  ///
  /// In en, this message translates to:
  /// **'Cannot undo.'**
  String get cannotUndo;

  /// User-facing My store
  ///
  /// In en, this message translates to:
  /// **'My store'**
  String get myStore;

  /// User-facing Total
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get total;

  /// User-facing Close
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// User-facing Close this dialog and enter your PIN again.
  ///
  /// In en, this message translates to:
  /// **'Close this dialog and enter your PIN again.'**
  String get closeThisDialogAndEnterYourPin;

  /// User-facing Change PIN or recovery
  ///
  /// In en, this message translates to:
  /// **'Change PIN or recovery'**
  String get changePinOrRecovery;

  /// User-facing Change PIN or renew recovery code
  ///
  /// In en, this message translates to:
  /// **'Change PIN or renew recovery code'**
  String get changePinOrRenewRecoveryCode;

  /// User-facing Edit product
  ///
  /// In en, this message translates to:
  /// **'Edit product'**
  String get editProduct;

  /// User-facing Edit record
  ///
  /// In en, this message translates to:
  /// **'Edit record'**
  String get editRecord;

  /// User-facing Receipt footer (optional)
  ///
  /// In en, this message translates to:
  /// **'Receipt footer (optional)'**
  String get receiptFooterOptional;

  /// User-facing Undo
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// User-facing WhatsApp or phone (optional)
  ///
  /// In en, this message translates to:
  /// **'WhatsApp or phone (optional)'**
  String get whatsappOrPhoneOptional;

  /// User-facing Store time zone, e.g. Asia/Jakarta
  ///
  /// In en, this message translates to:
  /// **'Store time zone, e.g. Asia/Jakarta'**
  String get storeTimeZoneEGAsiaJakarta;

  /// User-facing Product not found.
  ///
  /// In en, this message translates to:
  /// **'Product not found.'**
  String get productNotFound;

  /// User-facing Product is archived. Restore it first.
  ///
  /// In en, this message translates to:
  /// **'Product is archived. Restore it first.'**
  String get productIsArchivedRestoreItFirst;

  /// User-facing Category or supplier unavailable. Select again.
  ///
  /// In en, this message translates to:
  /// **'Category or supplier unavailable. Select again.'**
  String get categoryOrSupplierUnavailableSelectAgain;

  /// User-facing Product name is required.
  ///
  /// In en, this message translates to:
  /// **'Product name is required.'**
  String get productNameIsRequired;

  /// User-facing Code or barcode belongs to an archived product. Restore it or use a different code.
  ///
  /// In en, this message translates to:
  /// **'Code or barcode belongs to an archived product. Restore it or use a different code.'**
  String get codeOrBarcodeBelongsToAnArchived;

  /// User-facing Code or barcode is already used by another product.
  ///
  /// In en, this message translates to:
  /// **'Code or barcode is already used by another product.'**
  String get codeOrBarcodeIsAlreadyUsedBy;

  /// User-facing Purchase price is required for initial stock.
  ///
  /// In en, this message translates to:
  /// **'Purchase price is required for initial stock.'**
  String get purchasePriceIsRequiredForInitialStock;

  /// User-facing Dated stock remains. Handle it before disabling expiry tracking.
  ///
  /// In en, this message translates to:
  /// **'Dated stock remains. Handle it before disabling expiry tracking.'**
  String get datedStockRemainsHandleItBeforeDisabling;

  /// User-facing Product changed. Reload before saving.
  ///
  /// In en, this message translates to:
  /// **'Product changed. Reload before saving.'**
  String get productChangedReloadBeforeSaving;

  /// User-facing Product changed. Reload first.
  ///
  /// In en, this message translates to:
  /// **'Product changed. Reload first.'**
  String get productChangedReloadFirst;

  /// User-facing Cannot undo: the time limit passed or another change occurred.
  ///
  /// In en, this message translates to:
  /// **'Cannot undo: the time limit passed or another change occurred.'**
  String get cannotUndoTheTimeLimitPassedOr;

  /// User-facing Stock remains. Archiving is refused.
  ///
  /// In en, this message translates to:
  /// **'Stock remains. Archiving is refused.'**
  String get stockRemainsArchivingIsRefused;

  /// User-facing Invalid operation identifier.
  ///
  /// In en, this message translates to:
  /// **'Invalid operation identifier.'**
  String get invalidOperationIdentifier;

  /// User-facing Operation identifier already used for different data.
  ///
  /// In en, this message translates to:
  /// **'Operation identifier already used for different data.'**
  String get operationIdentifierAlreadyUsedForDifferentData;

  /// User-facing Enable expiry tracking before recording dates.
  ///
  /// In en, this message translates to:
  /// **'Enable expiry tracking before recording dates.'**
  String get enableExpiryTrackingBeforeRecordingDates;

  /// User-facing Stock changed. Retry with current data.
  ///
  /// In en, this message translates to:
  /// **'Stock changed. Retry with current data.'**
  String get stockChangedRetryWithCurrentData;

  /// User-facing Correction reason is required.
  ///
  /// In en, this message translates to:
  /// **'Correction reason is required.'**
  String get correctionReasonIsRequired;

  /// User-facing Receipt cannot be reversed through this flow.
  ///
  /// In en, this message translates to:
  /// **'Receipt cannot be reversed through this flow.'**
  String get receiptCannotBeReversedThroughThisFlow;

  /// User-facing Receipt already reversed.
  ///
  /// In en, this message translates to:
  /// **'Receipt already reversed.'**
  String get receiptAlreadyReversed;

  /// User-facing Stock count reason is required.
  ///
  /// In en, this message translates to:
  /// **'Stock count reason is required.'**
  String get stockCountReasonIsRequired;

  /// User-facing Physical quantity already matches the record.
  ///
  /// In en, this message translates to:
  /// **'Physical quantity already matches the record.'**
  String get physicalQuantityAlreadyMatchesTheRecord;

  /// User-facing Purchase price is required when adding to empty stock.
  ///
  /// In en, this message translates to:
  /// **'Purchase price is required when adding to empty stock.'**
  String get purchasePriceIsRequiredWhenAddingTo;

  /// User-facing Stock removal reason is required.
  ///
  /// In en, this message translates to:
  /// **'Stock removal reason is required.'**
  String get stockRemovalReasonIsRequired;

  /// User-facing Insufficient batch quantity.
  ///
  /// In en, this message translates to:
  /// **'Insufficient batch quantity.'**
  String get insufficientBatchQuantity;

  /// User-facing Batch list changed. Reload.
  ///
  /// In en, this message translates to:
  /// **'Batch list changed. Reload.'**
  String get batchListChangedReload;

  /// User-facing Name is required.
  ///
  /// In en, this message translates to:
  /// **'Name is required.'**
  String get nameIsRequired;

  /// User-facing Record unavailable. Reload.
  ///
  /// In en, this message translates to:
  /// **'Record unavailable. Reload.'**
  String get recordUnavailableReload;

  /// User-facing Record not found.
  ///
  /// In en, this message translates to:
  /// **'Record not found.'**
  String get recordNotFound;

  /// User-facing History filter changed. Reload.
  ///
  /// In en, this message translates to:
  /// **'History filter changed. Reload.'**
  String get historyFilterChangedReload;

  /// User-facing Filter changed. Reload list.
  ///
  /// In en, this message translates to:
  /// **'Filter changed. Reload list.'**
  String get filterChangedReloadList;

  /// User-facing Management session locked. Enter PIN again.
  ///
  /// In en, this message translates to:
  /// **'Management session locked. Enter PIN again.'**
  String get managementSessionLockedEnterPinAgain;

  /// User-facing PIN must contain four digits.
  ///
  /// In en, this message translates to:
  /// **'PIN must contain four digits.'**
  String get pinMustContainFourDigits;

  /// User-facing PIN confirmation does not match.
  ///
  /// In en, this message translates to:
  /// **'PIN confirmation does not match.'**
  String get pinConfirmationDoesNotMatch;

  /// User-facing Store name is required.
  ///
  /// In en, this message translates to:
  /// **'Store name is required.'**
  String get storeNameIsRequired;

  /// User-facing Create a management PIN first.
  ///
  /// In en, this message translates to:
  /// **'Create a management PIN first.'**
  String get createAManagementPinFirst;

  /// User-facing Unsupported PIN configuration.
  ///
  /// In en, this message translates to:
  /// **'Unsupported PIN configuration.'**
  String get unsupportedPinConfiguration;

  /// User-facing PIN or recovery code does not match.
  ///
  /// In en, this message translates to:
  /// **'PIN or recovery code does not match.'**
  String get pinOrRecoveryCodeDoesNotMatch;

  /// User-facing Session locked. Enter PIN again.
  ///
  /// In en, this message translates to:
  /// **'Session locked. Enter PIN again.'**
  String get sessionLockedEnterPinAgain;

  /// User-facing PIN change is in progress.
  ///
  /// In en, this message translates to:
  /// **'PIN change is in progress.'**
  String get pinChangeIsInProgress;

  /// User-facing Unknown time zone. Example: Asia/Jakarta.
  ///
  /// In en, this message translates to:
  /// **'Unknown time zone. Example: Asia/Jakarta.'**
  String get unknownTimeZoneExampleAsiaJakarta;

  /// User-facing Price change
  ///
  /// In en, this message translates to:
  /// **'Price change'**
  String get priceChange;

  /// User-facing Undo price
  ///
  /// In en, this message translates to:
  /// **'Undo price'**
  String get undoPrice;

  /// Language
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// Operation failed. Try again or check device storage.
  ///
  /// In en, this message translates to:
  /// **'Operation failed. Try again or check device storage.'**
  String get operationFailed;

  /// Currency cannot be changed because financial data already exists. A dedicated migration or conversion is required.
  ///
  /// In en, this message translates to:
  /// **'Currency cannot be changed because financial data already exists. A dedicated migration or conversion is required.'**
  String get currencyConversionRequired;

  /// Currency
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get currency;

  /// Amount currency differs from the store currency.
  ///
  /// In en, this message translates to:
  /// **'Amount currency differs from the store currency.'**
  String get currencyMismatch;

  /// IDR uses whole rupiah. USD, MYR and EUR use two decimals. Language does not change currency.
  ///
  /// In en, this message translates to:
  /// **'IDR uses whole rupiah. USD, MYR and EUR use two decimals. Language does not change currency.'**
  String get currencyScaleHelp;

  /// Indonesian rupiah · IDR
  ///
  /// In en, this message translates to:
  /// **'IDR · Indonesian rupiah'**
  String get rupiahCurrency;

  /// US dollar · USD
  ///
  /// In en, this message translates to:
  /// **'USD · US dollar'**
  String get dollarCurrency;

  /// Malaysian ringgit · MYR
  ///
  /// In en, this message translates to:
  /// **'MYR · Malaysian ringgit'**
  String get ringgitCurrency;

  /// Euro · EUR
  ///
  /// In en, this message translates to:
  /// **'EUR · Euro'**
  String get euroCurrency;

  /// User-facing Try again in {count, plural, =1{1 second} other{{count} seconds}}.
  ///
  /// In en, this message translates to:
  /// **'Try again in {count, plural, =1{1 second} other{{count} seconds}}.'**
  String retryAfterSeconds(int count);

  /// User-facing {count, plural, =1{1 expired unit} other{{count} expired units}}
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 expired unit} other{{count} expired units}}'**
  String expiredUnits(int count);

  /// User-facing Physical stock {physical} • Saleable {saleable} • Expired {expired}
  ///
  /// In en, this message translates to:
  /// **'Physical stock {physical} • Saleable {saleable} • Expired {expired}'**
  String stockSummary(int physical, int saleable, int expired);

  /// User-facing {price} • Stock {physical} • Saleable {saleable}
  ///
  /// In en, this message translates to:
  /// **'{price} • Stock {physical} • Saleable {saleable}'**
  String productSummary(String price, int physical, int saleable);

  /// User-facing Selling price {amount}
  ///
  /// In en, this message translates to:
  /// **'Selling price {amount}'**
  String sellingPriceAmount(String amount);

  /// User-facing Average purchase price {amount}
  ///
  /// In en, this message translates to:
  /// **'Average purchase price {amount}'**
  String averageCostAmount(String amount);

  /// User-facing Code {code}
  ///
  /// In en, this message translates to:
  /// **'Code {code}'**
  String storeCodeValue(String code);

  /// User-facing Barcode {code}
  ///
  /// In en, this message translates to:
  /// **'Barcode {code}'**
  String barcodeValue(String code);

  /// User-facing {count, plural, =1{1 unit} other{{count} units}} • {date}
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 unit} other{{count} units}} • {date}'**
  String batchUnits(int count, String date);

  /// User-facing {count} units • {amount}
  ///
  /// In en, this message translates to:
  /// **'{count} units • {amount}'**
  String stockChange(int count, String amount);

  /// User-facing Stock remains. Record removal or a stock count before archiving.
  ///
  /// In en, this message translates to:
  /// **'Stock remains. Record removal or a stock count before archiving.'**
  String get stockRemainsHandleBeforeArchive;

  /// User-facing Subsequent stock movements exist. Use a stock count or the appropriate removal.
  ///
  /// In en, this message translates to:
  /// **'Subsequent stock movements exist. Use a stock count or the appropriate removal.'**
  String get stockDependencyBlocksReversal;

  /// User-facing Batch stock does not match. Check the records.
  ///
  /// In en, this message translates to:
  /// **'Batch stock does not match. Check the records.'**
  String get batchReconciliationRequired;

  /// User-facing Category still in use. Move products to another category first.
  ///
  /// In en, this message translates to:
  /// **'Category still in use. Move products to another category first.'**
  String get categoryStillUsed;

  /// User-facing PIN already configured. Use PIN change or recovery code.
  ///
  /// In en, this message translates to:
  /// **'PIN already configured. Use PIN change or recovery code.'**
  String get pinAlreadyConfigured;

  /// User-facing Cannot load list. Try again.
  ///
  /// In en, this message translates to:
  /// **'Cannot load list. Try again.'**
  String get listLoadFailed;

  /// User-facing Loading…
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get loading;

  /// Add category
  ///
  /// In en, this message translates to:
  /// **'Add category'**
  String get addCategory;

  /// Add supplier
  ///
  /// In en, this message translates to:
  /// **'Add supplier'**
  String get addSupplier;

  /// Insufficient stock quantity.
  ///
  /// In en, this message translates to:
  /// **'Insufficient stock quantity.'**
  String get insufficientStock;

  /// Insufficient saleable stock.
  ///
  /// In en, this message translates to:
  /// **'Insufficient saleable stock.'**
  String get insufficientSaleableStock;

  /// Native name and indicator for Indonesian language
  ///
  /// In en, this message translates to:
  /// **'ID · Bahasa Indonesia'**
  String get indonesianLanguage;

  /// Native name and indicator for English language
  ///
  /// In en, this message translates to:
  /// **'EN · English'**
  String get englishLanguage;

  /// M3 cashier/debt message: m3DraftUnavailable
  ///
  /// In en, this message translates to:
  /// **'The basket draft is unavailable or already completed.'**
  String get m3DraftUnavailable;

  /// M3 cashier/debt message: m3DraftChanged
  ///
  /// In en, this message translates to:
  /// **'The basket changed. Review it before continuing.'**
  String get m3DraftChanged;

  /// M3 cashier/debt message: m3UndoExpired
  ///
  /// In en, this message translates to:
  /// **'Cannot undo: the time limit passed or the basket changed.'**
  String get m3UndoExpired;

  /// M3 cashier/debt message: m3SaleUnavailable
  ///
  /// In en, this message translates to:
  /// **'The sale is unavailable.'**
  String get m3SaleUnavailable;

  /// M3 cashier/debt message: m3AttemptChanged
  ///
  /// In en, this message translates to:
  /// **'This attempt is already saved with different details. Open the saved result.'**
  String get m3AttemptChanged;

  /// M3 cashier/debt message: m3AmbiguousCode
  ///
  /// In en, this message translates to:
  /// **'This code matches more than one product. Choose a search result.'**
  String get m3AmbiguousCode;

  /// No description provided for @checkoutBeforeCashRounding.
  ///
  /// In en, this message translates to:
  /// **'Totals before cash rounding'**
  String get checkoutBeforeCashRounding;

  /// No description provided for @checkoutPreviousTotal.
  ///
  /// In en, this message translates to:
  /// **'Previous total'**
  String get checkoutPreviousTotal;

  /// No description provided for @checkoutUpdatedTotal.
  ///
  /// In en, this message translates to:
  /// **'New total'**
  String get checkoutUpdatedTotal;

  /// No description provided for @checkoutPriceDifference.
  ///
  /// In en, this message translates to:
  /// **'Difference'**
  String get checkoutPriceDifference;

  /// No description provided for @checkoutReviewReceivedPayment.
  ///
  /// In en, this message translates to:
  /// **'Reconcile the amount actually received against the new total before completing the sale.'**
  String get checkoutReviewReceivedPayment;

  /// No description provided for @returnDebtBefore.
  ///
  /// In en, this message translates to:
  /// **'Outstanding debt before return'**
  String get returnDebtBefore;

  /// No description provided for @returnDebtAfter.
  ///
  /// In en, this message translates to:
  /// **'Outstanding debt after return'**
  String get returnDebtAfter;

  /// No description provided for @returnRefundAfterSave.
  ///
  /// In en, this message translates to:
  /// **'Refund owed after saving'**
  String get returnRefundAfterSave;

  /// Checkout status before a queued database or payment activity lease is acquired
  ///
  /// In en, this message translates to:
  /// **'Waiting for another task to finish…'**
  String get checkoutWaitingDatabase;

  /// Checkout status while saving recoverable payment input to the original draft
  ///
  /// In en, this message translates to:
  /// **'Saving payment input…'**
  String get checkoutSavingTender;

  /// Checkout status while earlier cashier changes finish and payment preparation continues
  ///
  /// In en, this message translates to:
  /// **'Preparing basket for payment…'**
  String get checkoutPreparingBasket;

  /// No description provided for @checkoutValidating.
  ///
  /// In en, this message translates to:
  /// **'Checking basket and payment…'**
  String get checkoutValidating;

  /// No description provided for @checkoutSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving sale…'**
  String get checkoutSaving;

  /// No description provided for @checkoutCheckingResult.
  ///
  /// In en, this message translates to:
  /// **'Checking the original sale…'**
  String get checkoutCheckingResult;

  /// No description provided for @checkoutCheckResult.
  ///
  /// In en, this message translates to:
  /// **'Check sale status'**
  String get checkoutCheckResult;

  /// No description provided for @checkoutResultUnknown.
  ///
  /// In en, this message translates to:
  /// **'Sale status is unclear. Check the original sale before taking another payment.'**
  String get checkoutResultUnknown;

  /// No description provided for @checkoutExternalEntered.
  ///
  /// In en, this message translates to:
  /// **'Entered noncash payment'**
  String get checkoutExternalEntered;

  /// No description provided for @checkoutExternalExcess.
  ///
  /// In en, this message translates to:
  /// **'Amount above the bill'**
  String get checkoutExternalExcess;

  /// Warning for a recorded noncash amount that exceeds the bill.
  ///
  /// In en, this message translates to:
  /// **'Reconcile the extra amount before saving. SkyBee has not refunded it. Enter the amount actually applied to this sale.'**
  String get checkoutExternalDiscrepancy;

  /// No description provided for @checkoutNotRecorded.
  ///
  /// In en, this message translates to:
  /// **'No sale was saved. Verify any money already received before continuing with this basket.'**
  String get checkoutNotRecorded;

  /// M3 cashier/debt message: m3OperationFailed
  ///
  /// In en, this message translates to:
  /// **'The operation failed. Try again; your basket remains saved.'**
  String get m3OperationFailed;

  /// M3 cashier/debt message: m3SearchFailed
  ///
  /// In en, this message translates to:
  /// **'Search failed. Try typing again.'**
  String get m3SearchFailed;

  /// M3 cashier/debt message: m3StockChanged
  ///
  /// In en, this message translates to:
  /// **'Stock changed. Review the basket.'**
  String get m3StockChanged;

  /// M3 cashier/debt message: m3EmptyCart
  ///
  /// In en, this message translates to:
  /// **'Add products before paying.'**
  String get m3EmptyCart;

  /// M3 cashier/debt message: m3InvalidPayment
  ///
  /// In en, this message translates to:
  /// **'Check the payment amount. A partial payment must be above zero and below the total.'**
  String get m3InvalidPayment;

  /// M3 cashier/debt message: m3PricesChanged
  ///
  /// In en, this message translates to:
  /// **'Product prices changed.'**
  String get m3PricesChanged;

  /// M3 cashier/debt message: m3CustomerUnavailable
  ///
  /// In en, this message translates to:
  /// **'The customer is unavailable. Select again.'**
  String get m3CustomerUnavailable;

  /// M3 cashier/debt message: m3CustomerRequired
  ///
  /// In en, this message translates to:
  /// **'A customer name is required to record debt.'**
  String get m3CustomerRequired;

  /// M3 cashier/debt message: m3SaleMovement
  ///
  /// In en, this message translates to:
  /// **'Sale'**
  String get m3SaleMovement;

  /// M3 cashier/debt message: m3PaymentTooLarge
  ///
  /// In en, this message translates to:
  /// **'Payment cannot exceed the outstanding debt.'**
  String get m3PaymentTooLarge;

  /// M3 cashier/debt message: m3PaymentPlanChanged
  ///
  /// In en, this message translates to:
  /// **'Debt changed since the preview. Review a new payment allocation.'**
  String get m3PaymentPlanChanged;

  /// M3 cashier/debt message: m3RecoveredSale
  ///
  /// In en, this message translates to:
  /// **'Saved sale recovered. This basket is already completed.'**
  String get m3RecoveredSale;

  /// M3 cashier/debt message: m3SaleSaved
  ///
  /// In en, this message translates to:
  /// **'Sale saved.'**
  String get m3SaleSaved;

  /// M3 cashier/debt message: m3ReceiptNumber
  ///
  /// In en, this message translates to:
  /// **'Sale number'**
  String get m3ReceiptNumber;

  /// M3 cashier/debt message: m3Customer
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get m3Customer;

  /// M3 cashier/debt message: m3Paid
  ///
  /// In en, this message translates to:
  /// **'Recorded payment'**
  String get m3Paid;

  /// M3 cashier/debt message: m3RemainingDebt
  ///
  /// In en, this message translates to:
  /// **'Outstanding debt'**
  String get m3RemainingDebt;

  /// M3 cashier/debt message: m3PrintingLater
  ///
  /// In en, this message translates to:
  /// **'Sale saved. Receipt printing is not available yet.'**
  String get m3PrintingLater;

  /// M3 cashier/debt message: m3NextSale
  ///
  /// In en, this message translates to:
  /// **'Next basket'**
  String get m3NextSale;

  /// M3 cashier/debt message: m3PaidFull
  ///
  /// In en, this message translates to:
  /// **'Paid in full'**
  String get m3PaidFull;

  /// M3 cashier/debt message: m3PartialDebt
  ///
  /// In en, this message translates to:
  /// **'Partly on credit'**
  String get m3PartialDebt;

  /// M3 cashier/debt message: m3AllDebt
  ///
  /// In en, this message translates to:
  /// **'Entirely on credit'**
  String get m3AllDebt;

  /// M3 cashier/debt message: m3PaidExplanation
  ///
  /// In en, this message translates to:
  /// **'Payment is recorded for the total. Handle physical money in the store.'**
  String get m3PaidExplanation;

  /// M3 cashier/debt message: m3PaidAmount
  ///
  /// In en, this message translates to:
  /// **'Amount paid'**
  String get m3PaidAmount;

  /// M3 cashier/debt message: m3CustomerName
  ///
  /// In en, this message translates to:
  /// **'Customer name'**
  String get m3CustomerName;

  /// M3 cashier/debt message: m3PhoneOptional
  ///
  /// In en, this message translates to:
  /// **'Customer phone (optional)'**
  String get m3PhoneOptional;

  /// M3 cashier/debt message: m3SelectedCustomer
  ///
  /// In en, this message translates to:
  /// **'The selected customer will be used.'**
  String get m3SelectedCustomer;

  /// M3 cashier/debt message: m3ChooseCustomer
  ///
  /// In en, this message translates to:
  /// **'Select an existing customer if appropriate.'**
  String get m3ChooseCustomer;

  /// M3 cashier/debt message: m3NoPhone
  ///
  /// In en, this message translates to:
  /// **'No phone recorded'**
  String get m3NoPhone;

  /// M3 cashier/debt message: m3CreateSeparateCustomer
  ///
  /// In en, this message translates to:
  /// **'Create a new customer, even with the same name'**
  String get m3CreateSeparateCustomer;

  /// M3 cashier/debt message: m3ConfirmSale
  ///
  /// In en, this message translates to:
  /// **'Save sale'**
  String get m3ConfirmSale;

  /// M3 cashier/debt message: m3AcceptPricesExplanation
  ///
  /// In en, this message translates to:
  /// **'The basket still shows the accepted prices. Accept the latest prices to continue payment.'**
  String get m3AcceptPricesExplanation;

  /// M3 cashier/debt message: m3AcceptPrices
  ///
  /// In en, this message translates to:
  /// **'Accept latest prices'**
  String get m3AcceptPrices;

  /// M3 cashier/debt message: m3ClearSearch
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get m3ClearSearch;

  /// M3 cashier/debt message: m3Available
  ///
  /// In en, this message translates to:
  /// **'Saleable stock'**
  String get m3Available;

  /// M3 cashier/debt message: m3ClearCart
  ///
  /// In en, this message translates to:
  /// **'Clear basket'**
  String get m3ClearCart;

  /// M3 cashier/debt message: m3ClearCartExplanation
  ///
  /// In en, this message translates to:
  /// **'Remove all products from the basket? Undo is available for five seconds if the basket has not changed.'**
  String get m3ClearCartExplanation;

  /// M3 cashier/debt message: m3CartRemoved
  ///
  /// In en, this message translates to:
  /// **'Basket updated.'**
  String get m3CartRemoved;

  /// M3 cashier/debt message: m3Decrease
  ///
  /// In en, this message translates to:
  /// **'Decrease quantity'**
  String get m3Decrease;

  /// M3 cashier/debt message: m3Increase
  ///
  /// In en, this message translates to:
  /// **'Increase quantity'**
  String get m3Increase;

  /// M3 cashier/debt message: m3RemoveItem
  ///
  /// In en, this message translates to:
  /// **'Remove basket item'**
  String get m3RemoveItem;

  /// M3 cashier/debt message: m3Quantity
  ///
  /// In en, this message translates to:
  /// **'Product quantity'**
  String get m3Quantity;

  /// M3 cashier/debt message: m3SearchCustomers
  ///
  /// In en, this message translates to:
  /// **'Search customer name (Enter)'**
  String get m3SearchCustomers;

  /// M3 cashier/debt message: m3NoDebt
  ///
  /// In en, this message translates to:
  /// **'No outstanding debts.'**
  String get m3NoDebt;

  /// M3 cashier/debt message: m3LoadMore
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get m3LoadMore;

  /// M3 cashier/debt message: m3PaymentPreview
  ///
  /// In en, this message translates to:
  /// **'Debt payment details'**
  String get m3PaymentPreview;

  /// M3 cashier/debt message: m3OldestFirst
  ///
  /// In en, this message translates to:
  /// **'Payment is allocated to the oldest sales first.'**
  String get m3OldestFirst;

  /// M3 cashier/debt message: m3ConfirmPayment
  ///
  /// In en, this message translates to:
  /// **'Record this payment'**
  String get m3ConfirmPayment;

  /// M3 cashier/debt message: m3RepaymentAmount
  ///
  /// In en, this message translates to:
  /// **'Repayment amount'**
  String get m3RepaymentAmount;

  /// M3 cashier/debt message: m3RecordPayment
  ///
  /// In en, this message translates to:
  /// **'Record payment'**
  String get m3RecordPayment;

  /// M3 cashier/debt message: m3SaleHistory
  ///
  /// In en, this message translates to:
  /// **'Sale history'**
  String get m3SaleHistory;

  /// M3 cashier/debt message: m3CostSnapshot
  ///
  /// In en, this message translates to:
  /// **'Stored cost of goods sold'**
  String get m3CostSnapshot;

  /// M3 cashier/debt message: m3LaterFeatures
  ///
  /// In en, this message translates to:
  /// **'Full reports, sale corrections, printing and backups are not available yet.'**
  String get m3LaterFeatures;

  /// M3.1 wholesale/packaging: m31WholeQuantity
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number using digits 0–9.'**
  String get m31WholeQuantity;

  /// M3.1 wholesale/packaging: m31PackRequired
  ///
  /// In en, this message translates to:
  /// **'Fill in the box label and pcs per box, or leave both empty.'**
  String get m31PackRequired;

  /// M3.1 wholesale/packaging: m31WholesalePositive
  ///
  /// In en, this message translates to:
  /// **'Wholesale price must be greater than zero. Leave empty if unavailable.'**
  String get m31WholesalePositive;

  /// M3.1 wholesale/packaging: m31ConflictingInput
  ///
  /// In en, this message translates to:
  /// **'Use one input unit for this receipt.'**
  String get m31ConflictingInput;

  /// M3.1 wholesale/packaging: m31WholesaleChange
  ///
  /// In en, this message translates to:
  /// **'Wholesale price change'**
  String get m31WholesaleChange;

  /// M3.1 wholesale/packaging: m31WholesaleUnavailable
  ///
  /// In en, this message translates to:
  /// **'Wholesale price is no longer available. Choose retail or remove this line before paying.'**
  String get m31WholesaleUnavailable;

  /// M3.1 wholesale/packaging: m31Wholesale
  ///
  /// In en, this message translates to:
  /// **'Wholesale'**
  String get m31Wholesale;

  /// M3.1 wholesale/packaging: m31WholesalePerBase
  ///
  /// In en, this message translates to:
  /// **'Price per pcs, applies to the entire quantity on this line.'**
  String get m31WholesalePerBase;

  /// M3.1 wholesale/packaging: m31UseRetail
  ///
  /// In en, this message translates to:
  /// **'Use retail price'**
  String get m31UseRetail;

  /// M3.1 wholesale/packaging: m31WholesaleOptional
  ///
  /// In en, this message translates to:
  /// **'Wholesale price — optional'**
  String get m31WholesaleOptional;

  /// M3.1 wholesale/packaging: m31WholesalePrice
  ///
  /// In en, this message translates to:
  /// **'Wholesale price per pcs'**
  String get m31WholesalePrice;

  /// M3.1 wholesale/packaging: m31WholesaleHelp
  ///
  /// In en, this message translates to:
  /// **'Empty means unavailable. The cashier selects Wholesale manually; this is not a price per box.'**
  String get m31WholesaleHelp;

  /// M3.1 wholesale/packaging: m31PackOptional
  ///
  /// In en, this message translates to:
  /// **'Box packaging — optional'**
  String get m31PackOptional;

  /// M3.1 wholesale/packaging: m31PackLabel
  ///
  /// In en, this message translates to:
  /// **'Box label'**
  String get m31PackLabel;

  /// M3.1 wholesale/packaging: m31PackSize
  ///
  /// In en, this message translates to:
  /// **'Pcs per box'**
  String get m31PackSize;

  /// M3.1 wholesale/packaging: m31PackConfigHelp
  ///
  /// In en, this message translates to:
  /// **'Packaging helps warehouse input. Changing its size does not change stock or old receipts. Sales remain in pcs.'**
  String get m31PackConfigHelp;

  /// M3.1 wholesale/packaging: m31InputUnit
  ///
  /// In en, this message translates to:
  /// **'Input unit'**
  String get m31InputUnit;

  /// M3.1 wholesale/packaging: m31BaseUnit
  ///
  /// In en, this message translates to:
  /// **'Base unit (pcs)'**
  String get m31BaseUnit;

  /// M3.1 wholesale/packaging: m31PackUnit
  ///
  /// In en, this message translates to:
  /// **'Box'**
  String get m31PackUnit;

  /// M3.1 wholesale/packaging: m31PackCount
  ///
  /// In en, this message translates to:
  /// **'Number of boxes'**
  String get m31PackCount;

  /// M3.1 wholesale/packaging: m31DigitsHelp
  ///
  /// In en, this message translates to:
  /// **'Use digits 0–9; signs, fractions and scientific notation are not accepted.'**
  String get m31DigitsHelp;

  /// M3.1 wholesale/packaging: m31ReceiptOverride
  ///
  /// In en, this message translates to:
  /// **'May differ for this receipt/count; the product configuration stays unchanged.'**
  String get m31ReceiptOverride;

  /// M3.1 wholesale/packaging: m31PreviewInvalid
  ///
  /// In en, this message translates to:
  /// **'Enter a valid quantity and pack size to preview pcs.'**
  String get m31PreviewInvalid;

  /// M3.1 wholesale/packaging: m31PurchasePerPack
  ///
  /// In en, this message translates to:
  /// **'Purchase price per box'**
  String get m31PurchasePerPack;

  /// M3.1 wholesale/packaging: m31PriceWarning
  ///
  /// In en, this message translates to:
  /// **'Check wholesale price'**
  String get m31PriceWarning;

  /// M3.1 wholesale/packaging: m31AboveRetail
  ///
  /// In en, this message translates to:
  /// **'Wholesale price exceeds retail. Continue only if this is intentional.'**
  String get m31AboveRetail;

  /// M3.1 wholesale/packaging: m31BelowCost
  ///
  /// In en, this message translates to:
  /// **'Wholesale price is below average cost. A sale may make a loss.'**
  String get m31BelowCost;

  /// M3.1 wholesale/packaging: m31BaseStock
  ///
  /// In en, this message translates to:
  /// **'Base-unit stock'**
  String get m31BaseStock;

  /// M3.1 wholesale/packaging: m31Unavailable
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get m31Unavailable;

  /// M3.1 wholesale/packaging: m31Retail
  ///
  /// In en, this message translates to:
  /// **'Retail'**
  String get m31Retail;

  /// M3.1 wholesale/packaging: m31ReceiptInput
  ///
  /// In en, this message translates to:
  /// **'Receipt input'**
  String get m31ReceiptInput;

  /// M3.1 wholesale/packaging: m31InputPrice
  ///
  /// In en, this message translates to:
  /// **'Purchase cost per input unit'**
  String get m31InputPrice;

  /// M3.1 wholesale/packaging: m31ReceiptValue
  ///
  /// In en, this message translates to:
  /// **'Total receipt value'**
  String get m31ReceiptValue;

  /// M3.1 wholesale/packaging: m31LegacyInput
  ///
  /// In en, this message translates to:
  /// **'The original receipt input unit was not recorded. Stock quantity remains in base units.'**
  String get m31LegacyInput;

  /// M3.1 wholesale/packaging: m31ConversionPreview
  ///
  /// In en, this message translates to:
  /// **'{count} boxes × {size} pcs = {total} pcs'**
  String m31ConversionPreview(String count, String size, String total);

  /// M4 reports/corrections: Reports
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get m4Reports;

  /// M4 reports/corrections: Net sales
  ///
  /// In en, this message translates to:
  /// **'Net sales'**
  String get m4NetSales;

  /// M4 reports/corrections: Gross profit
  ///
  /// In en, this message translates to:
  /// **'Gross profit'**
  String get m4GrossProfit;

  /// M4 reports/corrections: Net payments in period
  ///
  /// In en, this message translates to:
  /// **'Net payments in period'**
  String get m4NetPayments;

  /// M4 reports/corrections: Payments at checkout
  ///
  /// In en, this message translates to:
  /// **'Payments at checkout'**
  String get m4CheckoutPayments;

  /// M4 reports/corrections: Receivable repayments
  ///
  /// In en, this message translates to:
  /// **'Receivable repayments'**
  String get m4Repayments;

  /// M4 reports/corrections: Payments with unknown origin
  ///
  /// In en, this message translates to:
  /// **'Payments with unknown origin'**
  String get m4UnknownPayments;

  /// M4 reports/corrections: Current receivables balance
  ///
  /// In en, this message translates to:
  /// **'Current receivables balance'**
  String get m4CurrentReceivables;

  /// M4 reports/corrections: Current inventory value
  ///
  /// In en, this message translates to:
  /// **'Current inventory value'**
  String get m4InventoryValue;

  /// M4 reports/corrections: Current physical stock quantity
  ///
  /// In en, this message translates to:
  /// **'Current physical stock quantity'**
  String get m4PhysicalStock;

  /// M4 reports/corrections: Current expired quantity
  ///
  /// In en, this message translates to:
  /// **'Current expired quantity'**
  String get m4ExpiredStock;

  /// M4 reports/corrections: Sales recorded in period
  ///
  /// In en, this message translates to:
  /// **'Sales recorded in period'**
  String get m4SalesCount;

  /// M4 reports/corrections: Sales cancelled in period
  ///
  /// In en, this message translates to:
  /// **'Sales cancelled in period'**
  String get m4ReturnsCount;

  /// M4 reports/corrections: Choose period
  ///
  /// In en, this message translates to:
  /// **'Choose period'**
  String get m4SelectPeriod;

  /// M4 reports/corrections: This month
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get m4ThisMonth;

  /// M4 reports/corrections: All time
  ///
  /// In en, this message translates to:
  /// **'All time'**
  String get m4AllTime;

  /// M4 reports/corrections: All statuses
  ///
  /// In en, this message translates to:
  /// **'All statuses'**
  String get m4AllStatuses;

  /// M4 reports/corrections: Active
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get m4Active;

  /// M4 reports/corrections: Cancelled
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get m4Cancelled;

  /// M4 reports/corrections: Reversal
  ///
  /// In en, this message translates to:
  /// **'Reversal'**
  String get m4Reversal;

  /// M4 reports/corrections: Sale
  ///
  /// In en, this message translates to:
  /// **'Sale'**
  String get m4SaleEvent;

  /// M4 reports/corrections: Sales details
  ///
  /// In en, this message translates to:
  /// **'Sales details'**
  String get m4SalesEvents;

  /// M4 reports/corrections: Payment ledger
  ///
  /// In en, this message translates to:
  /// **'Payment ledger'**
  String get m4PaymentLedger;

  /// M4 reports/corrections: All customers
  ///
  /// In en, this message translates to:
  /// **'All customers'**
  String get m4AllCustomers;

  /// M4 reports/corrections: Customer filter
  ///
  /// In en, this message translates to:
  /// **'Customer filter'**
  String get m4CustomerFilter;

  /// M4 reports/corrections: No customer
  ///
  /// In en, this message translates to:
  /// **'No customer'**
  String get m4NoCustomer;

  /// M4 reports/corrections: Cancellations reduce amounts on the reversal date. Repayments are not new sales. Gross profit excludes operating expenses.
  ///
  /// In en, this message translates to:
  /// **'Cancellations reduce amounts on the reversal date. Repayments are not new sales. Gross profit excludes operating expenses.'**
  String get m4PeriodPolicy;

  /// M4 reports/corrections: Receivables show current balances for the selected customers. Inventory shows the current whole-store position, separate from the report period.
  ///
  /// In en, this message translates to:
  /// **'Receivables show current balances for the selected customers. Inventory shows the current whole-store position, separate from the report period.'**
  String get m4CurrentSnapshot;

  /// M4 reports/corrections: Reload from the start
  ///
  /// In en, this message translates to:
  /// **'Reload from the start'**
  String get m4ReloadStart;

  /// M4 reports/corrections: Check records agree
  ///
  /// In en, this message translates to:
  /// **'Check records agree'**
  String get m4Reconcile;

  /// M4 reports/corrections: The checked records agree.
  ///
  /// In en, this message translates to:
  /// **'The checked records agree.'**
  String get m4Consistent;

  /// M4 reports/corrections: Some records disagree. Do not correct them by deleting history.
  ///
  /// In en, this message translates to:
  /// **'Some records disagree. Do not correct them by deleting history.'**
  String get m4Inconsistent;

  /// M4 reports/corrections: Stock quantities
  ///
  /// In en, this message translates to:
  /// **'Stock quantities'**
  String get m4StockCheck;

  /// M4 reports/corrections: Inventory values
  ///
  /// In en, this message translates to:
  /// **'Inventory values'**
  String get m4ValueCheck;

  /// M4 reports/corrections: Sales items
  ///
  /// In en, this message translates to:
  /// **'Sales items'**
  String get m4SaleCheck;

  /// M4 reports/corrections: Batch allocations
  ///
  /// In en, this message translates to:
  /// **'Batch allocations'**
  String get m4BatchCheck;

  /// M4 reports/corrections: Payment allocations
  ///
  /// In en, this message translates to:
  /// **'Payment allocations'**
  String get m4PaymentCheck;

  /// M4 reports/corrections: Receivables balances
  ///
  /// In en, this message translates to:
  /// **'Receivables balances'**
  String get m4DebtCheck;

  /// M4 reports/corrections: Returned-goods records
  ///
  /// In en, this message translates to:
  /// **'Returned-goods records'**
  String get m4ReturnCheck;

  /// M4 reports/corrections: Record relationships
  ///
  /// In en, this message translates to:
  /// **'Record relationships'**
  String get m4RelationsCheck;

  /// M4 reports/corrections: Cancel sale
  ///
  /// In en, this message translates to:
  /// **'Cancel sale'**
  String get m4CancelSale;

  /// M4 reports/corrections: Cancel payment
  ///
  /// In en, this message translates to:
  /// **'Cancel payment'**
  String get m4CancelPayment;

  /// M4 reports/corrections: Correction reason
  ///
  /// In en, this message translates to:
  /// **'Correction reason'**
  String get m4Reason;

  /// M4 reports/corrections: All goods have actually been returned to the store.
  ///
  /// In en, this message translates to:
  /// **'All goods have actually been returned to the store.'**
  String get m4GoodsReturned;

  /// M4 reports/corrections: Any relevant refund or money adjustment is handled in the store; the app only reverses the records.
  ///
  /// In en, this message translates to:
  /// **'Any relevant refund or money adjustment is handled in the store; the app only reverses the records.'**
  String get m4MoneyHandled;

  /// M4 reports/corrections: A correction adds reversal records and keeps the original transaction. Full sale cancellation is refused while a later repayment remains active.
  ///
  /// In en, this message translates to:
  /// **'Cancelling this sale reverses its records and keeps the original in history. Cancel any later repayments for this sale first.'**
  String get m4CorrectionNotice;

  /// M4 reports/corrections: Confirm cancellation
  ///
  /// In en, this message translates to:
  /// **'Confirm cancellation'**
  String get m4ConfirmCancellation;

  /// M4 reports/corrections: Enter a correction reason.
  ///
  /// In en, this message translates to:
  /// **'Enter a correction reason.'**
  String get m4ReasonRequired;

  /// M4 reports/corrections: The reason may contain up to 500 characters.
  ///
  /// In en, this message translates to:
  /// **'The reason may contain up to 500 characters.'**
  String get m4ReasonTooLong;

  /// M4 reports/corrections: Confirm how the money is handled in the store first.
  ///
  /// In en, this message translates to:
  /// **'Confirm how the money is handled in the store first.'**
  String get m4ConfirmMoney;

  /// M4 reports/corrections: A full cancellation requires all goods to have actually been returned.
  ///
  /// In en, this message translates to:
  /// **'A full cancellation requires all goods to have actually been returned.'**
  String get m4ConfirmGoods;

  /// M4 reports/corrections: This record has already been cancelled. Reload to see the result.
  ///
  /// In en, this message translates to:
  /// **'This record has already been cancelled. Reload to see the result.'**
  String get m4AlreadyCancelled;

  /// M4 reports/corrections: A later repayment remains active. Review and reverse that payment first if it was recorded in error; do not delete it.
  ///
  /// In en, this message translates to:
  /// **'A later repayment remains active. Review and reverse that payment first if it was recorded in error; do not delete it.'**
  String get m4ActiveRepayment;

  /// M4 reports/corrections: This payment has no customer to own the reopened debt. Use a full sale cancellation if all goods have actually been returned.
  ///
  /// In en, this message translates to:
  /// **'This payment has no customer to own the reopened debt. Use a full sale cancellation if all goods have actually been returned.'**
  String get m4AnonymousPayment;

  /// M4 reports/corrections: The payment is unavailable or is itself a reversal.
  ///
  /// In en, this message translates to:
  /// **'The payment is unavailable or is itself a reversal.'**
  String get m4PaymentUnavailable;

  /// M4 reports/corrections: Related records disagree. Check reconciliation; no correction was saved.
  ///
  /// In en, this message translates to:
  /// **'Related records disagree. Check reconciliation; no correction was saved.'**
  String get m4InconsistentData;

  /// M4 reports/corrections: The data changed. Reload from the start.
  ///
  /// In en, this message translates to:
  /// **'The data changed. Reload from the start.'**
  String get m4DatasetChanged;

  /// M4 reports/corrections: The period start must precede its end.
  ///
  /// In en, this message translates to:
  /// **'The period start must precede its end.'**
  String get m4InvalidPeriod;

  /// M4 reports/corrections: The report total exceeds the database integer limit. Choose a smaller period or filter.
  ///
  /// In en, this message translates to:
  /// **'The report total is too large to process. Choose a shorter period or narrow the filters.'**
  String get m4AggregateTooLarge;

  /// M4 reports/corrections: Printing, notifications, backup and restore are planned for the next stage.
  ///
  /// In en, this message translates to:
  /// **'Printing, notifications, backup and restore are planned for the next stage.'**
  String get m4LaterFeatures;

  /// M5 printer, alerts or backup interface: m5OperationFailed.
  ///
  /// In en, this message translates to:
  /// **'Operation did not complete. Check permissions, connection, or enter your PIN again.'**
  String get m5OperationFailed;

  /// M5 printer, alerts or backup interface: m5PermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Permission not granted. In-app alerts remain available.'**
  String get m5PermissionDenied;

  /// M5 printer, alerts or backup interface: m5Printer.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth printer'**
  String get m5Printer;

  /// M5 printer, alerts or backup interface: m5PrinterHelp.
  ///
  /// In en, this message translates to:
  /// **'ESC/POS over Bluetooth Classic/SPP. Iware MP-581RL usually appears as RPP02N. Calibrate the profile on real paper. Enter your PIN again after an Android permission dialog if locked.'**
  String get m5PrinterHelp;

  /// M5 printer, alerts or backup interface: m5Paired.
  ///
  /// In en, this message translates to:
  /// **'Paired devices'**
  String get m5Paired;

  /// M5 printer, alerts or backup interface: m5Discover.
  ///
  /// In en, this message translates to:
  /// **'Discover devices'**
  String get m5Discover;

  /// M5 printer, alerts or backup interface: m5Pair.
  ///
  /// In en, this message translates to:
  /// **'Pair'**
  String get m5Pair;

  /// M5 printer, alerts or backup interface: m5PairRequested.
  ///
  /// In en, this message translates to:
  /// **'Pairing requested from Android; check its dialog, then reload paired devices.'**
  String get m5PairRequested;

  /// M5 printer, alerts or backup interface: m5SavedPrinters.
  ///
  /// In en, this message translates to:
  /// **'Saved printers'**
  String get m5SavedPrinters;

  /// M5 printer, alerts or backup interface: m5FirstPage.
  ///
  /// In en, this message translates to:
  /// **'Load first page'**
  String get m5FirstPage;

  /// M5 printer, alerts or backup interface: m5NextPage.
  ///
  /// In en, this message translates to:
  /// **'Next page'**
  String get m5NextPage;

  /// M5 printer, alerts or backup interface: m5PrintableDots.
  ///
  /// In en, this message translates to:
  /// **'Printable width (dots)'**
  String get m5PrintableDots;

  /// M5 printer, alerts or backup interface: m5LeftDots.
  ///
  /// In en, this message translates to:
  /// **'Left margin (dots)'**
  String get m5LeftDots;

  /// M5 printer, alerts or backup interface: m5RightDots.
  ///
  /// In en, this message translates to:
  /// **'Right margin (dots)'**
  String get m5RightDots;

  /// M5 printer, alerts or backup interface: m5ShiftDots.
  ///
  /// In en, this message translates to:
  /// **'Horizontal shift (dots)'**
  String get m5ShiftDots;

  /// M5 printer, alerts or backup interface: m5Feed.
  ///
  /// In en, this message translates to:
  /// **'Blank space after receipt (0–8 lines)'**
  String get m5Feed;

  /// Manual extra blank lines before the receipt header, from zero to eight.
  ///
  /// In en, this message translates to:
  /// **'Blank space before header (0–8 lines)'**
  String get m5TopFeed;

  /// Explicit printer command language selection per saved profile.
  ///
  /// In en, this message translates to:
  /// **'Printer command language'**
  String get m5Protocol;

  /// ESC/POS GS v 0 raster encoder option.
  ///
  /// In en, this message translates to:
  /// **'ESC/POS Raster (common)'**
  String get m5ProtocolRaster;

  /// ESC/POS ESC asterisk column image encoder option.
  ///
  /// In en, this message translates to:
  /// **'ESC/POS Column (alternative)'**
  String get m5ProtocolColumn;

  /// TSPL bitmap continuous-media receipt encoder option.
  ///
  /// In en, this message translates to:
  /// **'TSPL (continuous paper)'**
  String get m5ProtocolTspl;

  /// CPCL graphics continuous-media receipt encoder option.
  ///
  /// In en, this message translates to:
  /// **'CPCL (continuous paper)'**
  String get m5ProtocolCpcl;

  /// User guidance for explicit protocol, continuous media and physical calibration.
  ///
  /// In en, this message translates to:
  /// **'Match the printer mode or manufacturer guide, then Save. Firmware mode is not changed automatically. TSPL/CPCL use continuous paper at 203 dpi; match page height to the printer capability. Test print to check the paper result.'**
  String get m5ProtocolHelp;

  /// Bounded page height for TSPL/CPCL receipts, independent of total receipt length.
  ///
  /// In en, this message translates to:
  /// **'Maximum page height (128–4096 dots)'**
  String get m5PageRows;

  /// Decrease leading blank lines for this printer profile.
  ///
  /// In en, this message translates to:
  /// **'Reduce blank space before header'**
  String get m5TopFeedDecrease;

  /// Increase leading blank lines for this printer profile.
  ///
  /// In en, this message translates to:
  /// **'Increase blank space before header'**
  String get m5TopFeedIncrease;

  /// Decrease the extra trailing blank lines for this printer profile.
  ///
  /// In en, this message translates to:
  /// **'Reduce blank space after receipt'**
  String get m5FeedDecrease;

  /// Increase the extra trailing blank lines for this printer profile.
  ///
  /// In en, this message translates to:
  /// **'Increase blank space after receipt'**
  String get m5FeedIncrease;

  /// M5 printer, alerts or backup interface: m5GeometryHelp.
  ///
  /// In en, this message translates to:
  /// **'203 DPI: 8 dots is about 1 mm. Paper width differs from printable width. Keep shifts within the safe area; the OpenLabel -4 mm setting is not a universal default. Edit header/footer in store settings.'**
  String get m5GeometryHelp;

  /// M5 printer, alerts or backup interface: m5Bold.
  ///
  /// In en, this message translates to:
  /// **'Bold text'**
  String get m5Bold;

  /// M5 printer, alerts or backup interface: m5Logo.
  ///
  /// In en, this message translates to:
  /// **'Print logo when available'**
  String get m5Logo;

  /// M5 printer, alerts or backup interface: m5HeaderAlign.
  ///
  /// In en, this message translates to:
  /// **'Header alignment'**
  String get m5HeaderAlign;

  /// M5 printer, alerts or backup interface: m5FooterAlign.
  ///
  /// In en, this message translates to:
  /// **'Footer alignment'**
  String get m5FooterAlign;

  /// M5 printer, alerts or backup interface: m5AlignLeft.
  ///
  /// In en, this message translates to:
  /// **'Left'**
  String get m5AlignLeft;

  /// M5 printer, alerts or backup interface: m5AlignCenter.
  ///
  /// In en, this message translates to:
  /// **'Center'**
  String get m5AlignCenter;

  /// M5 printer, alerts or backup interface: m5AlignRight.
  ///
  /// In en, this message translates to:
  /// **'Right'**
  String get m5AlignRight;

  /// M5 printer, alerts or backup interface: m5ResetTemplate.
  ///
  /// In en, this message translates to:
  /// **'Reset profile template'**
  String get m5ResetTemplate;

  /// M5 printer, alerts or backup interface: m5Preview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get m5Preview;

  /// M5 printer, alerts or backup interface: m5ProfileInvalid.
  ///
  /// In en, this message translates to:
  /// **'Invalid template geometry or size. Check printable area and margins.'**
  String get m5ProfileInvalid;

  /// M5 printer, alerts or backup interface: m5PrinterSaved.
  ///
  /// In en, this message translates to:
  /// **'Printer profile saved.'**
  String get m5PrinterSaved;

  /// M5 printer, alerts or backup interface: m5TestPrint.
  ///
  /// In en, this message translates to:
  /// **'Print UJI COBA'**
  String get m5TestPrint;

  /// M5 printer, alerts or backup interface: m5ForgetPrinter.
  ///
  /// In en, this message translates to:
  /// **'Forget in this app'**
  String get m5ForgetPrinter;

  /// M5 printer, alerts or backup interface: m5PrinterForgotten.
  ///
  /// In en, this message translates to:
  /// **'Printer binding removed from this app.'**
  String get m5PrinterForgotten;

  /// M5 printer, alerts or backup interface: m5Disconnect.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get m5Disconnect;

  /// M5 printer, alerts or backup interface: m5Disconnected.
  ///
  /// In en, this message translates to:
  /// **'Disconnected.'**
  String get m5Disconnected;

  /// M5 printer, alerts or backup interface: m5PrintReceipt.
  ///
  /// In en, this message translates to:
  /// **'Print receipt'**
  String get m5PrintReceipt;

  /// M5 printer, alerts or backup interface: m5PrintCopy.
  ///
  /// In en, this message translates to:
  /// **'Print SALINAN'**
  String get m5PrintCopy;

  /// M5 printer, alerts or backup interface: m5DataSent.
  ///
  /// In en, this message translates to:
  /// **'Data sent. Check the printed paper.'**
  String get m5DataSent;

  /// M5 printer, alerts or backup interface: m5DeliveryUnknown.
  ///
  /// In en, this message translates to:
  /// **'Delivery is uncertain. Check the printer first; print SALINAN only if needed.'**
  String get m5DeliveryUnknown;

  /// M5 printer, alerts or backup interface: m5NotSent.
  ///
  /// In en, this message translates to:
  /// **'Data was not sent. Check the printer and connection.'**
  String get m5NotSent;

  /// M5 printer, alerts or backup interface: m5PrintPrepared.
  ///
  /// In en, this message translates to:
  /// **'Print job prepared.'**
  String get m5PrintPrepared;

  /// M5 printer, alerts or backup interface: m5PrintSetupRequired.
  ///
  /// In en, this message translates to:
  /// **'Printer is not ready. Open Printer settings. The sale remains saved.'**
  String get m5PrintSetupRequired;

  /// M5 printer, alerts or backup interface: m5ScanCancelled.
  ///
  /// In en, this message translates to:
  /// **'Discovery cancelled.'**
  String get m5ScanCancelled;

  /// M5 printer, alerts or backup interface: m5ScanTimedOut.
  ///
  /// In en, this message translates to:
  /// **'Discovery timed out; discovered devices are shown.'**
  String get m5ScanTimedOut;

  /// M5 printer, alerts or backup interface: m5ScanFinished.
  ///
  /// In en, this message translates to:
  /// **'Discovery finished.'**
  String get m5ScanFinished;

  /// M5 printer, alerts or backup interface: m5Alerts.
  ///
  /// In en, this message translates to:
  /// **'Inventory alerts'**
  String get m5Alerts;

  /// M5 printer, alerts or backup interface: m5AlertsHelp.
  ///
  /// In en, this message translates to:
  /// **'Stock alerts follow each product’s minimum. Expiry uses remaining batches and the shop calendar. Notifications are best effort; tap to open the protected list with your PIN.'**
  String get m5AlertsHelp;

  /// M5 printer, alerts or backup interface: m5ExpiryDays.
  ///
  /// In en, this message translates to:
  /// **'Days before expiry (0–365)'**
  String get m5ExpiryDays;

  /// M5 printer, alerts or backup interface: m5Notifications.
  ///
  /// In en, this message translates to:
  /// **'Enable inventory notifications'**
  String get m5Notifications;

  /// M5 printer, alerts or backup interface: m5SettingsSaved.
  ///
  /// In en, this message translates to:
  /// **'Settings saved.'**
  String get m5SettingsSaved;

  /// M5 printer, alerts or backup interface: m5NoAlerts.
  ///
  /// In en, this message translates to:
  /// **'No active alerts.'**
  String get m5NoAlerts;

  /// M5 printer, alerts or backup interface: m5Expiry.
  ///
  /// In en, this message translates to:
  /// **'Expiry'**
  String get m5Expiry;

  /// M5 printer, alerts or backup interface: m5Saleable.
  ///
  /// In en, this message translates to:
  /// **'Saleable stock'**
  String get m5Saleable;

  /// M5 printer, alerts or backup interface: m5Minimum.
  ///
  /// In en, this message translates to:
  /// **'Minimum'**
  String get m5Minimum;

  /// M5 printer, alerts or backup interface: m5Backup.
  ///
  /// In en, this message translates to:
  /// **'Backup & Google Drive'**
  String get m5Backup;

  /// M5 printer, alerts or backup interface: m5BackupHelp.
  ///
  /// In en, this message translates to:
  /// **'Backups contain shop data and logo in an encrypted archive. Export with the Android file picker to keep a copy outside the app. Restore replaces all active data. After an Android dialog, enter your PIN again to continue.'**
  String get m5BackupHelp;

  /// M5 printer, alerts or backup interface: m5RecoveryConfigured.
  ///
  /// In en, this message translates to:
  /// **'Backup recovery code is configured.'**
  String get m5RecoveryConfigured;

  /// M5 printer, alerts or backup interface: m5RecoveryRequired.
  ///
  /// In en, this message translates to:
  /// **'Set up and save a recovery code before creating a backup.'**
  String get m5RecoveryRequired;

  /// M5 printer, alerts or backup interface: m5GenerateCode.
  ///
  /// In en, this message translates to:
  /// **'Set up a new code'**
  String get m5GenerateCode;

  /// M5 printer, alerts or backup interface: m5ShowCode.
  ///
  /// In en, this message translates to:
  /// **'Show saved code'**
  String get m5ShowCode;

  /// Copy the explicitly displayed backup recovery code.
  ///
  /// In en, this message translates to:
  /// **'Copy to clipboard'**
  String get m5CopyCode;

  /// Copy success without revealing secret text.
  ///
  /// In en, this message translates to:
  /// **'Recovery code copied without spaces or hyphens.'**
  String get m5CodeCopied;

  /// Sanitized clipboard failure without upstream details.
  ///
  /// In en, this message translates to:
  /// **'Code was not copied. Show the complete code and retry while the app is active.'**
  String get m5CodeCopyFailed;

  /// M5 printer, alerts or backup interface: m5RecoveryCodeHelp.
  ///
  /// In en, this message translates to:
  /// **'These 24 English words represent your 256-bit backup key. Keep their order and store them securely. Legacy hex codes remain accepted. The backup key differs from PIN recovery.'**
  String get m5RecoveryCodeHelp;

  /// M5 printer, alerts or backup interface: m5ConfirmRecoveryCode.
  ///
  /// In en, this message translates to:
  /// **'Enter the code you saved'**
  String get m5ConfirmRecoveryCode;

  /// M5 printer, alerts or backup interface: m5CodeStored.
  ///
  /// In en, this message translates to:
  /// **'I have saved a copy of this code where I can retrieve it.'**
  String get m5CodeStored;

  /// M5 printer, alerts or backup interface: m5SaveRecoveryCode.
  ///
  /// In en, this message translates to:
  /// **'Confirm and save code'**
  String get m5SaveRecoveryCode;

  /// M5 printer, alerts or backup interface: m5LocalBackups.
  ///
  /// In en, this message translates to:
  /// **'Encrypted local backups'**
  String get m5LocalBackups;

  /// M5 printer, alerts or backup interface: m5CreateBackup.
  ///
  /// In en, this message translates to:
  /// **'Create local backup'**
  String get m5CreateBackup;

  /// M5 printer, alerts or backup interface: m5Export.
  ///
  /// In en, this message translates to:
  /// **'Export file'**
  String get m5Export;

  /// M5 printer, alerts or backup interface: m5SelectRestore.
  ///
  /// In en, this message translates to:
  /// **'Select for restore'**
  String get m5SelectRestore;

  /// M5 printer, alerts or backup interface: m5Restore.
  ///
  /// In en, this message translates to:
  /// **'Restore backup'**
  String get m5Restore;

  /// M5 printer, alerts or backup interface: m5ChooseArchive.
  ///
  /// In en, this message translates to:
  /// **'Choose archive from files'**
  String get m5ChooseArchive;

  /// M5 printer, alerts or backup interface: m5ArchiveSelected.
  ///
  /// In en, this message translates to:
  /// **'Archive selected. Enter your PIN again if prompted, then validate with that archive’s recovery code.'**
  String get m5ArchiveSelected;

  /// M5 printer, alerts or backup interface: m5RecoveryCode.
  ///
  /// In en, this message translates to:
  /// **'Backup recovery code'**
  String get m5RecoveryCode;

  /// M5 printer, alerts or backup interface: m5ValidateArchive.
  ///
  /// In en, this message translates to:
  /// **'Validate archive'**
  String get m5ValidateArchive;

  /// M5 printer, alerts or backup interface: m5RestoreWarning.
  ///
  /// In en, this message translates to:
  /// **'All active data, including local drafts, will be replaced by the backup. An encrypted safety backup must succeed first. After restore, use the selected backup’s PIN. Reconfigure Google, automatic backups, notifications, and printer bindings; nothing prints automatically.'**
  String get m5RestoreWarning;

  /// M5 printer, alerts or backup interface: m5ReplaceAndDrafts.
  ///
  /// In en, this message translates to:
  /// **'I agree to replace all active data and local drafts with the selected backup.'**
  String get m5ReplaceAndDrafts;

  /// M5 printer, alerts or backup interface: m5RestoreFinalConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Proceed with full restore now?'**
  String get m5RestoreFinalConfirmation;

  /// M5 printer, alerts or backup interface: m5Confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get m5Confirm;

  /// M5 printer, alerts or backup interface: m5GoogleDrive.
  ///
  /// In en, this message translates to:
  /// **'Optional Google Drive'**
  String get m5GoogleDrive;

  /// M5 printer, alerts or backup interface: m5DriveHelp.
  ///
  /// In en, this message translates to:
  /// **'Uses only the app data folder in the selected account. This does not synchronize stock. Manual upload sends an encrypted archive; automation requires separate consent. Seven successful backups are retained per shop and installation origin. OAuth Testing may require authorization again after about seven days.'**
  String get m5DriveHelp;

  /// M5 printer, alerts or backup interface: m5TargetAccount.
  ///
  /// In en, this message translates to:
  /// **'Target account'**
  String get m5TargetAccount;

  /// M5 printer, alerts or backup interface: m5ChooseAccount.
  ///
  /// In en, this message translates to:
  /// **'Choose or switch Google account'**
  String get m5ChooseAccount;

  /// M5 printer, alerts or backup interface: m5PendingAccount.
  ///
  /// In en, this message translates to:
  /// **'Account choice not yet saved'**
  String get m5PendingAccount;

  /// M5 printer, alerts or backup interface: m5UseAccount.
  ///
  /// In en, this message translates to:
  /// **'Use this account'**
  String get m5UseAccount;

  /// M5 printer, alerts or backup interface: m5AutomaticBackup.
  ///
  /// In en, this message translates to:
  /// **'Automatic Drive backup'**
  String get m5AutomaticBackup;

  /// M5 printer, alerts or backup interface: m5AutomaticBackupHelp.
  ///
  /// In en, this message translates to:
  /// **'Uses the configured time in the store timezone. Network, Doze and device restrictions can delay background runs.'**
  String get m5AutomaticBackupHelp;

  /// M5 printer, alerts or backup interface: m5AutomaticConsent.
  ///
  /// In en, this message translates to:
  /// **'Allow automatic upload of encrypted shop archives to the displayed target account?'**
  String get m5AutomaticConsent;

  /// M5 printer, alerts or backup interface: m5UploadNow.
  ///
  /// In en, this message translates to:
  /// **'Back up to Drive now'**
  String get m5UploadNow;

  /// M5 printer, alerts or backup interface: m5DriveVersions.
  ///
  /// In en, this message translates to:
  /// **'Drive backup versions'**
  String get m5DriveVersions;

  /// M5 printer, alerts or backup interface: m5Refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh status'**
  String get m5Refresh;

  /// M5 printer, alerts or backup interface: m5CodeSaved.
  ///
  /// In en, this message translates to:
  /// **'Backup recovery code saved.'**
  String get m5CodeSaved;

  /// M5 printer, alerts or backup interface: m5LocalBackupReady.
  ///
  /// In en, this message translates to:
  /// **'Validated local backup is ready. Export it to keep a copy outside the app.'**
  String get m5LocalBackupReady;

  /// M5 printer, alerts or backup interface: m5ExportVerified.
  ///
  /// In en, this message translates to:
  /// **'Export file was written and read back successfully.'**
  String get m5ExportVerified;

  /// M5 printer, alerts or backup interface: m5Cancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled.'**
  String get m5Cancelled;

  /// M5 printer, alerts or backup interface: m5ArchiveValidated.
  ///
  /// In en, this message translates to:
  /// **'Archive authenticated and data validated. Review metadata before restore.'**
  String get m5ArchiveValidated;

  /// M5 printer, alerts or backup interface: m5RestoreComplete.
  ///
  /// In en, this message translates to:
  /// **'Restore completed. Use the backup’s PIN to open Management.'**
  String get m5RestoreComplete;

  /// M5 printer, alerts or backup interface: m5RestoreOutcomeCheck.
  ///
  /// In en, this message translates to:
  /// **'Restore could not be confirmed complete. Active storage was reopened; check its status and shop contents before continuing.'**
  String get m5RestoreOutcomeCheck;

  /// M5 printer, alerts or backup interface: m5AccountPending.
  ///
  /// In en, this message translates to:
  /// **'Account choice is ready. Enter your PIN again, then confirm the target account.'**
  String get m5AccountPending;

  /// M5 printer, alerts or backup interface: m5AccountConnected.
  ///
  /// In en, this message translates to:
  /// **'Target account saved. Automatic backup remains off.'**
  String get m5AccountConnected;

  /// M5 printer, alerts or backup interface: m5DriveBackupReady.
  ///
  /// In en, this message translates to:
  /// **'Drive archive upload verified.'**
  String get m5DriveBackupReady;

  /// M5 printer, alerts or backup interface: m5DriveNeedsAuth.
  ///
  /// In en, this message translates to:
  /// **'Google needs authorization again. Choose the account on this screen; workers do not open login dialogs.'**
  String get m5DriveNeedsAuth;

  /// M5 printer, alerts or backup interface: m5DriveConsentChanged.
  ///
  /// In en, this message translates to:
  /// **'Operation stopped because the account or consent changed.'**
  String get m5DriveConsentChanged;

  /// M5 printer, alerts or backup interface: m5DriveAccountMismatch.
  ///
  /// In en, this message translates to:
  /// **'Account identity does not match. Choose and confirm the target account again.'**
  String get m5DriveAccountMismatch;

  /// M5 printer, alerts or backup interface: m5DriveQuota.
  ///
  /// In en, this message translates to:
  /// **'Google Drive storage quota is insufficient.'**
  String get m5DriveQuota;

  /// M5 printer, alerts or backup interface: m5DriveOffline.
  ///
  /// In en, this message translates to:
  /// **'Network unavailable or timed out. Try again.'**
  String get m5DriveOffline;

  /// M5 printer, alerts or backup interface: m5DriveFailed.
  ///
  /// In en, this message translates to:
  /// **'Drive operation is incomplete. Check network, authorization, and account configuration.'**
  String get m5DriveFailed;

  /// A structured Google API-disabled response, without upstream identifiers or messages.
  ///
  /// In en, this message translates to:
  /// **'Google Drive API is not enabled or has been disabled in the app\'s Google Cloud project. Enable it in the project that owns the OAuth clients, then retry.'**
  String get m5DriveApiNotEnabled;

  /// Unclassified Drive access rejection; do not imply its exact cause is known.
  ///
  /// In en, this message translates to:
  /// **'Google Drive denied access. Check the app\'s Drive data permission and Google Cloud project configuration. Being listed as a test user alone does not guarantee API access.'**
  String get m5DriveForbidden;

  /// M5 printer, alerts or backup interface: m5ArchiveRejected.
  ///
  /// In en, this message translates to:
  /// **'Code or archive is invalid, damaged, or unreadable. Active data was not replaced.'**
  String get m5ArchiveRejected;

  /// M5 printer, alerts or backup interface: m5CodeRotationWarning.
  ///
  /// In en, this message translates to:
  /// **'A new code applies to future backups. Keep the old code for existing backups. Continue?'**
  String get m5CodeRotationWarning;

  /// M5 printer, alerts or backup interface: m5DatabaseKeyMissing.
  ///
  /// In en, this message translates to:
  /// **'The security key for opening the store data could not be found. SkyBee has not created a new store. If you have a verified backup, restore it in a separate installation.'**
  String get m5DatabaseKeyMissing;

  /// M5 printer, alerts or backup interface: m5DatabaseKeyUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This device could not unlock the security key for the store data. SkyBee has not created a new store.'**
  String get m5DatabaseKeyUnavailable;

  /// M5 printer, alerts or backup interface: m5DatabaseUnlockFailed.
  ///
  /// In en, this message translates to:
  /// **'The device security key could not open the store data. The store files are still on this device. Check device storage and any available backup.'**
  String get m5DatabaseUnlockFailed;

  /// M5 printer, alerts or backup interface: m5EncryptedExportFailed.
  ///
  /// In en, this message translates to:
  /// **'Encrypted export failed. Source data is retained.'**
  String get m5EncryptedExportFailed;

  /// M5 printer, alerts or backup interface: m5DatabaseInUse.
  ///
  /// In en, this message translates to:
  /// **'Store data is still in use. Wait for other tasks to finish, then try again.'**
  String get m5DatabaseInUse;

  /// M5 printer, alerts or backup interface: m5PrintSending.
  ///
  /// In en, this message translates to:
  /// **'Sending print data'**
  String get m5PrintSending;

  /// M5 printer, alerts or backup interface: m5BackupRunning.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get m5BackupRunning;

  /// M5 printer, alerts or backup interface: m5BackupFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get m5BackupFailed;

  /// M5 printer, alerts or backup interface: m5BackupSuccess.
  ///
  /// In en, this message translates to:
  /// **'Succeeded'**
  String get m5BackupSuccess;

  /// M5 printer, alerts or backup interface: m5ChooseLogo.
  ///
  /// In en, this message translates to:
  /// **'Choose shop logo'**
  String get m5ChooseLogo;

  /// M5 printer, alerts or backup interface: m5ApplyLogo.
  ///
  /// In en, this message translates to:
  /// **'Apply selected logo'**
  String get m5ApplyLogo;

  /// M5 printer, alerts or backup interface: m5RemoveLogo.
  ///
  /// In en, this message translates to:
  /// **'Remove shop logo'**
  String get m5RemoveLogo;

  /// M5 printer, alerts or backup interface: m5ReceiptPreview.
  ///
  /// In en, this message translates to:
  /// **'Receipt preview'**
  String get m5ReceiptPreview;

  /// M5 printer, alerts or backup interface: m5HideCode.
  ///
  /// In en, this message translates to:
  /// **'Hide recovery code'**
  String get m5HideCode;

  /// Historical automatic backup failure on this device, potentially for a prior account.
  ///
  /// In en, this message translates to:
  /// **'Last automatic attempt failure on this device'**
  String get m5LastAutomaticFailure;

  /// Avoid attributing persisted device attempt status to the currently selected account.
  ///
  /// In en, this message translates to:
  /// **'This is a device record and may refer to a previous destination account.'**
  String get m5AutomaticFailureHistoryHelp;

  /// M5 printer, alerts or backup interface: m5LastAttempt.
  ///
  /// In en, this message translates to:
  /// **'Last backup attempt'**
  String get m5LastAttempt;

  /// M5 printer, alerts or backup interface: m5LastSuccess.
  ///
  /// In en, this message translates to:
  /// **'Last successful backup'**
  String get m5LastSuccess;

  /// M5 printer, alerts or backup interface: m5NextTarget.
  ///
  /// In en, this message translates to:
  /// **'Next backup target (shop time)'**
  String get m5NextTarget;

  /// M5 printer, alerts or backup interface: m5NotScheduled.
  ///
  /// In en, this message translates to:
  /// **'Not scheduled'**
  String get m5NotScheduled;

  /// M5 printer, alerts or backup interface: m5RunRunning.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get m5RunRunning;

  /// M5 printer, alerts or backup interface: m5RunCompleted.
  ///
  /// In en, this message translates to:
  /// **'Verified complete'**
  String get m5RunCompleted;

  /// M5 printer, alerts or backup interface: m5RunFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed; not a successful backup'**
  String get m5RunFailed;

  /// M5 printer, alerts or backup interface: m5RunUnknown.
  ///
  /// In en, this message translates to:
  /// **'Status needs review'**
  String get m5RunUnknown;

  /// M5 printer, alerts or backup interface: m5RestoreContents.
  ///
  /// In en, this message translates to:
  /// **'Archive contents and shop identity'**
  String get m5RestoreContents;

  /// M5 printer, alerts or backup interface: m5RestoreCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current shop'**
  String get m5RestoreCurrent;

  /// M5 printer, alerts or backup interface: m5LogoSize.
  ///
  /// In en, this message translates to:
  /// **'Logo size within printable area'**
  String get m5LogoSize;

  /// M5 printer, alerts or backup interface: m5LineGap.
  ///
  /// In en, this message translates to:
  /// **'Line spacing'**
  String get m5LineGap;

  /// M5 printer, alerts or backup interface: m5DatabaseNewerSchema.
  ///
  /// In en, this message translates to:
  /// **'This store data requires a newer version of SkyBee. Your store data was not replaced.'**
  String get m5DatabaseNewerSchema;

  /// M5 printer, alerts or backup interface: m5CopyWarning.
  ///
  /// In en, this message translates to:
  /// **'Check any paper already printed. Sent data does not confirm printing, and reprinting can produce duplicates. Continue as SALINAN (copy)?'**
  String get m5CopyWarning;

  /// M5 printer, alerts or backup interface: m5OpenSourceLicenses.
  ///
  /// In en, this message translates to:
  /// **'Open source licenses'**
  String get m5OpenSourceLicenses;

  /// M5 printer, alerts or backup interface: m5Connect.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get m5Connect;

  /// M5 printer, alerts or backup interface: m5Connecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting printer…'**
  String get m5Connecting;

  /// M5 printer, alerts or backup interface: m5Connected.
  ///
  /// In en, this message translates to:
  /// **'Connected to printer'**
  String get m5Connected;

  /// M5 printer, alerts or backup interface: m5ConnectionFailed.
  ///
  /// In en, this message translates to:
  /// **'Printer connection failed. Check the printer and try again.'**
  String get m5ConnectionFailed;

  /// M5 printer, alerts or backup interface: m5ConnectionNotChecked.
  ///
  /// In en, this message translates to:
  /// **'Printer connection has not been checked'**
  String get m5ConnectionNotChecked;

  /// M5 printer, alerts or backup interface: m5CheckConnection.
  ///
  /// In en, this message translates to:
  /// **'Check connection'**
  String get m5CheckConnection;

  /// M5 printer, alerts or backup interface: m5BluetoothUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth is unavailable on this device'**
  String get m5BluetoothUnavailable;

  /// M5 printer, alerts or backup interface: m5BluetoothDisabled.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth is off. Enable it in device settings.'**
  String get m5BluetoothDisabled;

  /// M5 printer, alerts or backup interface: m5BluetoothPermissionHelp.
  ///
  /// In en, this message translates to:
  /// **'Nearby devices permission (location on older Android) is needed when using the printer. If the permission dialog no longer appears, check app permissions in Android Settings.'**
  String get m5BluetoothPermissionHelp;

  /// M5 printer, alerts or backup interface: driveRetryLimitReached.
  ///
  /// In en, this message translates to:
  /// **'Automatic backup stopped after three failed attempts. Check the connection and try a manual backup. The next daily schedule remains active.'**
  String get driveRetryLimitReached;

  /// Printer permission denial with explicit Android settings recovery; no automatic permission dialog retry.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth permission is not granted. Allow Nearby devices (Location on older Android) in this app’s Android settings, then try again.'**
  String get m5PrinterPermissionDenied;

  /// Backup export filename dialog; input remains in app above IME before Android destination picker.
  ///
  /// In en, this message translates to:
  /// **'Export file name'**
  String get m5ExportNameTitle;

  /// Backup export filename dialog; input remains in app above IME before Android destination picker.
  ///
  /// In en, this message translates to:
  /// **'File name'**
  String get m5ExportNameLabel;

  /// Backup export filename dialog; input remains in app above IME before Android destination picker.
  ///
  /// In en, this message translates to:
  /// **'The .kasirbackup extension is added automatically. Choose a location next.'**
  String get m5ExportNameHelp;

  /// Backup export filename dialog; input remains in app above IME before Android destination picker.
  ///
  /// In en, this message translates to:
  /// **'Invalid name. Avoid path separators and special characters; maximum 128 characters including the extension.'**
  String get m5ExportNameInvalid;

  /// Backup export filename dialog; input remains in app above IME before Android destination picker.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get m5ExportChooseLocation;

  /// Backup destination archive listing or device-local cross-account upload history: m5DriveArchiveList.
  ///
  /// In en, this message translates to:
  /// **'Destination account Drive archives'**
  String get m5DriveArchiveList;

  /// Backup destination archive listing or device-local cross-account upload history: m5DriveArchiveEmpty.
  ///
  /// In en, this message translates to:
  /// **'No Drive archives on this page.'**
  String get m5DriveArchiveEmpty;

  /// Backup destination archive listing or device-local cross-account upload history: m5RunHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Backup history on this device'**
  String get m5RunHistoryTitle;

  /// Backup destination archive listing or device-local cross-account upload history: m5RunHistoryHelp.
  ///
  /// In en, this message translates to:
  /// **'Drive upload records for all accounts on this device. Retention may remove older archives; history is retained.'**
  String get m5RunHistoryHelp;

  /// Backup destination archive listing or device-local cross-account upload history: m5RunCurrentAccount.
  ///
  /// In en, this message translates to:
  /// **'Current destination account'**
  String get m5RunCurrentAccount;

  /// Backup destination archive listing or device-local cross-account upload history: m5RunOtherAccount.
  ///
  /// In en, this message translates to:
  /// **'Another or previous destination account'**
  String get m5RunOtherAccount;

  /// Backup destination archive listing or device-local cross-account upload history: m5RunUnknownAccount.
  ///
  /// In en, this message translates to:
  /// **'Destination account not recorded'**
  String get m5RunUnknownAccount;

  /// M5.1 management, printer or inventory interface. English meaning: Optional product attributes
  ///
  /// In en, this message translates to:
  /// **'Optional product attributes'**
  String get m51Attributes;

  /// M5.1 management, printer or inventory interface. English meaning: Weight / volume
  ///
  /// In en, this message translates to:
  /// **'Weight / volume'**
  String get m51Size;

  /// M5.1 management, printer or inventory interface. English meaning: Up to 3 decimals, no grouping. Example: 0.5
  ///
  /// In en, this message translates to:
  /// **'Up to 3 decimals, no grouping. Example: 0.5'**
  String get m51SizeHelp;

  /// M5.1 management, printer or inventory interface. English meaning: Size unit
  ///
  /// In en, this message translates to:
  /// **'Size unit'**
  String get m51Unit;

  /// M5.1 management, printer or inventory interface. English meaning: No unit
  ///
  /// In en, this message translates to:
  /// **'No unit'**
  String get m51NoUnit;

  /// M5.1 management, printer or inventory interface. English meaning: liter
  ///
  /// In en, this message translates to:
  /// **'liter'**
  String get m51Liter;

  /// Indonesian metadata unit, not an ounce or fractional stock unit.
  ///
  /// In en, this message translates to:
  /// **'ons (100 g)'**
  String get m53Ons;

  /// Reminder while canonical price equals last purchase suggestion.
  ///
  /// In en, this message translates to:
  /// **'This price comes from the last purchase. Check and change it if the current price differs.'**
  String get m53LastPurchaseReminder;

  /// Reference cost is not presented as a purchase.
  ///
  /// In en, this message translates to:
  /// **'Reference cost, not the last purchase price. Check the current price.'**
  String get m53ReceiptReferenceHint;

  /// Unknown price remains blank.
  ///
  /// In en, this message translates to:
  /// **'The last purchase price is unknown. Enter the current price.'**
  String get m53ReceiptUnknownHint;

  /// Do not round unit price conversion.
  ///
  /// In en, this message translates to:
  /// **'The previous price cannot be entered exactly in this unit. Enter the current price or change the unit.'**
  String get m53ReceiptInexactHint;

  /// Historical pack size label.
  ///
  /// In en, this message translates to:
  /// **'Pack size on the previous purchase'**
  String get m53ReceiptOriginalPack;

  /// Received quantity field error.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole received quantity greater than 0.'**
  String get m53ReceiptQuantityInvalid;

  /// Pack size field error.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole pack size greater than 0.'**
  String get m53ReceiptPackInvalid;

  /// Empty purchase price field error.
  ///
  /// In en, this message translates to:
  /// **'Enter the purchase price for the selected unit.'**
  String get m53ReceiptCostRequired;

  /// Invalid purchase price field error.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid purchase price for the selected unit.'**
  String get m53ReceiptCostInvalid;

  /// Warehouse cursor must be refreshed.
  ///
  /// In en, this message translates to:
  /// **'Warehouse data or date changed. Reload the list.'**
  String get m53WarehouseChanged;

  /// Warehouse stock status filter label.
  ///
  /// In en, this message translates to:
  /// **'Stock condition'**
  String get m53WarehouseStockFilter;

  /// All stock states.
  ///
  /// In en, this message translates to:
  /// **'All conditions'**
  String get m53WarehouseAll;

  /// Expired stock or reference date.
  ///
  /// In en, this message translates to:
  /// **'Expired stock / reference date'**
  String get m53WarehouseExpired;

  /// Only tracked products with zero physical stock.
  ///
  /// In en, this message translates to:
  /// **'Tracked stock is empty'**
  String get m53WarehouseEmpty;

  /// Warehouse relation filters.
  ///
  /// In en, this message translates to:
  /// **'Filter category, shelf and master supplier'**
  String get m53WarehouseRelations;

  /// Untracked expiry without fictitious count.
  ///
  /// In en, this message translates to:
  /// **'Expired reference date; physical quantity is not tracked'**
  String get m53WarehouseReferenceExpired;

  /// Distinguish master and transaction suppliers.
  ///
  /// In en, this message translates to:
  /// **'The optional master supplier groups products. Each receipt records its own transaction supplier.'**
  String get m53MasterSupplierHelp;

  /// Gesture help with accessible alternative.
  ///
  /// In en, this message translates to:
  /// **'Long-press to rename a category; an edit button is also available.'**
  String get m53CategoryLongPress;

  /// M5.1 management, printer or inventory interface. English meaning: Shelf location
  ///
  /// In en, this message translates to:
  /// **'Shelf location'**
  String get m51Shelf;

  /// M5.1 management, printer or inventory interface. English meaning: Product note
  ///
  /// In en, this message translates to:
  /// **'Product note'**
  String get m51Note;

  /// M5.1 management, printer or inventory interface. English meaning: Size is descriptive; stock stays in pcs. Shelf: 80 characters; note: 1,000. Clear both value and unit to remove size.
  ///
  /// In en, this message translates to:
  /// **'Size is descriptive; stock stays in pcs. Shelf: 80 characters; note: 1,000. Clear both value and unit to remove size.'**
  String get m51AttributesHelp;

  /// M5.1 management, printer or inventory interface. English meaning: Enter a positive size with its unit (up to 3 decimals, no grouping). Check shelf 80 and note 1,000 character limits.
  ///
  /// In en, this message translates to:
  /// **'Enter a positive size with its unit (up to 3 decimals, no grouping). Check shelf 80 and note 1,000 character limits.'**
  String get m51AttributesInvalid;

  /// M5.1 management, printer or inventory interface. English meaning: Management security
  ///
  /// In en, this message translates to:
  /// **'Management security'**
  String get m51Security;

  /// M5.1 management, printer or inventory interface. English meaning: Fresh authentication required
  ///
  /// In en, this message translates to:
  /// **'Fresh authentication required'**
  String get m51FreshAuthentication;

  /// M5.1 management, printer or inventory interface. English meaning: Authenticate again to approve this sensitive action.
  ///
  /// In en, this message translates to:
  /// **'Authenticate again to approve this sensitive action.'**
  String get m51FreshAuthenticationRequired;

  /// M5.1 management, printer or inventory interface. English meaning: Complete or cancel the current system dialog.
  ///
  /// In en, this message translates to:
  /// **'Complete or cancel the current system dialog.'**
  String get m51SystemOperationPending;

  /// M5.1 management, printer or inventory interface. English meaning: Use app PIN
  ///
  /// In en, this message translates to:
  /// **'Use app PIN'**
  String get m51UseAppPin;

  /// M5.1 management, printer or inventory interface. English meaning: Use strong biometrics
  ///
  /// In en, this message translates to:
  /// **'Use strong biometrics'**
  String get m51UseBiometric;

  /// M5.1 management, printer or inventory interface. English meaning: Class 3 biometrics are unavailable or not enrolled. Use the app PIN.
  ///
  /// In en, this message translates to:
  /// **'Class 3 biometrics are unavailable or not enrolled. Use the app PIN.'**
  String get m51BiometricUnavailable;

  /// M5.1 management, printer or inventory interface. English meaning: Biometric authentication cancelled. You can use the app PIN.
  ///
  /// In en, this message translates to:
  /// **'Biometric authentication cancelled. You can use the app PIN.'**
  String get m51BiometricCancelled;

  /// M5.1 management, printer or inventory interface. English meaning: Android has locked biometric authentication. Use the app PIN or try later.
  ///
  /// In en, this message translates to:
  /// **'Android has locked biometric authentication. Use the app PIN or try later.'**
  String get m51BiometricLockout;

  /// M5.1 management, printer or inventory interface. English meaning: Biometric binding changed. Use the app PIN and enable it again if desired.
  ///
  /// In en, this message translates to:
  /// **'Biometric binding changed. Use the app PIN and enable it again if desired.'**
  String get m51BiometricInvalidated;

  /// M5.1 management, printer or inventory interface. English meaning: Optional, Class 3 only. Every enrolled device biometric can authenticate; the app cannot identify individual owners or staff. App PIN remains available. Re-enable with PIN after enrollment changes or restore.
  ///
  /// In en, this message translates to:
  /// **'Optional, Class 3 only. Every enrolled device biometric can authenticate; the app cannot identify individual owners or staff. App PIN remains available. Re-enable with PIN after enrollment changes or restore.'**
  String get m51BiometricHelp;

  /// M5.1 management, printer or inventory interface. English meaning: Management session policy
  ///
  /// In en, this message translates to:
  /// **'Management session policy'**
  String get m51SessionPolicy;

  /// M5.1 management, printer or inventory interface. English meaning: Effective policy
  ///
  /// In en, this message translates to:
  /// **'Effective policy'**
  String get m51CurrentPolicy;

  /// M5.1 management, printer or inventory interface. English meaning: Legacy default retained: lock on minimize, 5-minute idle limit.
  ///
  /// In en, this message translates to:
  /// **'Legacy default retained: lock on minimize, 5-minute idle limit.'**
  String get m51LegacyPolicy;

  /// M5.1 management, printer or inventory interface. English meaning: Lock immediately on minimize
  ///
  /// In en, this message translates to:
  /// **'Lock immediately on minimize'**
  String get m51SessionImmediate;

  /// M5.1 management, printer or inventory interface. English meaning: 1 minute idle
  ///
  /// In en, this message translates to:
  /// **'1 minute idle'**
  String get m51Session1;

  /// M5.1 management, printer or inventory interface. English meaning: 5 minutes idle
  ///
  /// In en, this message translates to:
  /// **'5 minutes idle'**
  String get m51Session5;

  /// M5.1 management, printer or inventory interface. English meaning: 15 minutes idle
  ///
  /// In en, this message translates to:
  /// **'15 minutes idle'**
  String get m51Session15;

  /// M5.1 management, printer or inventory interface. English meaning: Timed choices include background inactivity; returning does not extend the session. Immediate lock also has a 5-minute idle limit. App dialogs are bounded to 60 seconds; full file/account pickers may require PIN once on return. Screen lock, restart, manual lock, PIN changes and restore invalidate access. Cashier stays open. Grace is a convenience choice retaining temporary access.
  ///
  /// In en, this message translates to:
  /// **'Timed choices include background inactivity; returning does not extend the session. Immediate lock also has a 5-minute idle limit. App dialogs are bounded to 60 seconds; full file/account pickers may require PIN once on return. Screen lock, restart, manual lock, PIN changes and restore invalidate access. Cashier stays open. Grace is a convenience choice retaining temporary access.'**
  String get m51SessionHelp;

  /// M5.1 management, printer or inventory interface. English meaning: Print recovery code
  ///
  /// In en, this message translates to:
  /// **'Print recovery code'**
  String get m51PrintRecovery;

  /// M5.1 management, printer or inventory interface. English meaning: The paper contains a secret that unlocks backups. Check that you own this destination, collect the paper and store it separately from archives/the device. Printer transport and memory are not guaranteed confidential. There is no automatic retry.
  ///
  /// In en, this message translates to:
  /// **'The paper contains a secret that unlocks backups. Check that you own this destination, collect the paper and store it separately from archives/the device. Printer transport and memory are not guaranteed confidential. There is no automatic retry.'**
  String get m51RecoveryPrintWarning;

  /// M5.1 management, printer or inventory interface. English meaning: Prints the saved code. For a new or rotated code, confirm and save it first; printing is optional.
  ///
  /// In en, this message translates to:
  /// **'Prints the saved code. For a new or rotated code, confirm and save it first; printing is optional.'**
  String get m51RecoveryPrintStoredOnly;

  /// M5.1 management, printer or inventory interface. English meaning: Select and save a printer profile in printer settings first.
  ///
  /// In en, this message translates to:
  /// **'Select and save a printer profile in printer settings first.'**
  String get m51RecoveryPrinterRequired;

  /// M5.1 management, printer or inventory interface. English meaning: The printer profile changed. Check and confirm the destination again.
  ///
  /// In en, this message translates to:
  /// **'The printer profile changed. Check and confirm the destination again.'**
  String get m51RecoveryPrinterChanged;

  /// M5.1 management, printer or inventory interface. English meaning: Print data submitted. Check the paper and all 64 characters; submitted bytes do not prove complete paper output.
  ///
  /// In en, this message translates to:
  /// **'Print data submitted. Check the paper and all 64 characters; submitted bytes do not prove complete paper output.'**
  String get m51RecoveryPrintSubmitted;

  /// M5.1 management, printer or inventory interface. English meaning: The code was not sent. Check the printer/connection. Reprinting requires new authentication and confirmation.
  ///
  /// In en, this message translates to:
  /// **'The code was not sent. Check the printer/connection. Reprinting requires new authentication and confirmation.'**
  String get m51RecoveryPrintNotSent;

  /// M5.1 management, printer or inventory interface. English meaning: Print outcome is uncertain; part of the code may be on paper. No automatic retry. Secure the paper, check the printer, then authenticate again if choosing to reprint.
  ///
  /// In en, this message translates to:
  /// **'Print outcome is uncertain; part of the code may be on paper. No automatic retry. Secure the paper, check the printer, then authenticate again if choosing to reprint.'**
  String get m51RecoveryPrintUnknown;

  /// M5.1 management, printer or inventory interface. English meaning: I checked the entire code on paper and stored my copy privately.
  ///
  /// In en, this message translates to:
  /// **'I checked the entire code on paper and stored my copy privately.'**
  String get m51RecoveryPaperStored;

  /// M5.1 management, printer or inventory interface. English meaning: Record copy storage confirmation
  ///
  /// In en, this message translates to:
  /// **'Record copy storage confirmation'**
  String get m51ConfirmPaperStored;

  /// M5.1 management, printer or inventory interface. English meaning: Copy storage confirmation recorded without retaining its contents.
  ///
  /// In en, this message translates to:
  /// **'Copy storage confirmation recorded without retaining its contents.'**
  String get m51RecoveryCopyStored;

  /// M5.1 management, printer or inventory interface. English meaning: Bluetooth / USB printer
  ///
  /// In en, this message translates to:
  /// **'Bluetooth / USB printer'**
  String get m51PrinterTitle;

  /// M5.1 management, printer or inventory interface. English meaning: USB OTG needs USB Host, a data cable, power and an ESC/POS USB printer-class device. Select a device before granting access. Vendor USB serial is not supported. Avoid unplugging during output; failed delivery never retries automatically.
  ///
  /// In en, this message translates to:
  /// **'USB OTG needs USB Host, a data cable, power and an ESC/POS USB printer-class device. Select a device before granting access. Vendor USB serial is not supported. Avoid unplugging during output; failed delivery never retries automatically.'**
  String get m51UsbHelp;

  /// M5.1 management, printer or inventory interface. English meaning: Load USB devices
  ///
  /// In en, this message translates to:
  /// **'Load USB devices'**
  String get m51UsbLoad;

  /// M5.1 management, printer or inventory interface. English meaning: No supported class 7/1 USB printer detected. Check OTG, data cable and power.
  ///
  /// In en, this message translates to:
  /// **'No supported class 7/1 USB printer detected. Check OTG, data cable and power.'**
  String get m51UsbEmpty;

  /// M5.1 management, printer or inventory interface. English meaning: Select a USB printer, then Connect to request access to that device only.
  ///
  /// In en, this message translates to:
  /// **'Select a USB printer, then Connect to request access to that device only.'**
  String get m51UsbSelect;

  /// M5.1 management, printer or inventory interface. English meaning: Temporary identity: a printer without a unique serial must be reselected after detach or app restart. An old profile never automatically connects to a similar printer.
  ///
  /// In en, this message translates to:
  /// **'Temporary identity: a printer without a unique serial must be reselected after detach or app restart. An old profile never automatically connects to a similar printer.'**
  String get m51UsbTemporary;

  /// M5.1 management, printer or inventory interface. English meaning: USB Host unavailable. Cashier and Bluetooth remain usable.
  ///
  /// In en, this message translates to:
  /// **'USB Host unavailable. Cashier and Bluetooth remain usable.'**
  String get m51UsbUnavailable;

  /// M5.1 management, printer or inventory interface. English meaning: USB permission was denied or interrupted. Re-enter the app PIN if locked. Use Retry USB permission only to request it explicitly.
  ///
  /// In en, this message translates to:
  /// **'USB permission was denied or interrupted. Re-enter the app PIN if locked. Use Retry USB permission only to request it explicitly.'**
  String get m51UsbPermissionDenied;

  /// M5.1 management, printer or inventory interface. English meaning: Retry USB permission
  ///
  /// In en, this message translates to:
  /// **'Retry USB permission'**
  String get m51UsbRetryPermission;

  /// M5.1 management, printer or inventory interface. English meaning: USB printer detached, changed identity or is ambiguous. Reload and reselect; no automatic reprint.
  ///
  /// In en, this message translates to:
  /// **'USB printer detached, changed identity or is ambiguous. Reload and reselect; no automatic reprint.'**
  String get m51UsbSelectAgain;

  /// M5.1 management, printer or inventory interface. English meaning: USB interface is busy or cannot be claimed without displacing a driver. Close other app connections, then retry explicitly.
  ///
  /// In en, this message translates to:
  /// **'USB interface is busy or cannot be claimed without displacing a driver. Close other app connections, then retry explicitly.'**
  String get m51UsbBusy;

  /// M5.1 management, printer or inventory interface. English meaning: USB operation failed. Check power, OTG, data cable, permission and printer compatibility. No automatic reprint.
  ///
  /// In en, this message translates to:
  /// **'USB operation failed. Check power, OTG, data cable, permission and printer compatibility. No automatic reprint.'**
  String get m51UsbFailed;

  /// M5.1 management, printer or inventory interface. English meaning: Cash received
  ///
  /// In en, this message translates to:
  /// **'Cash received'**
  String get m51Tender;

  /// M5.1 management, printer or inventory interface. English meaning: Payment applied
  ///
  /// In en, this message translates to:
  /// **'Payment applied'**
  String get m51Applied;

  /// M5.1 management, printer or inventory interface. English meaning: Change
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get m51Change;

  /// M5.1 management, printer or inventory interface. English meaning: Numpad
  ///
  /// In en, this message translates to:
  /// **'Numpad'**
  String get m51Numpad;

  /// M5.1 management, printer or inventory interface. English meaning: Quick cash
  ///
  /// In en, this message translates to:
  /// **'Quick cash'**
  String get m51QuickCash;

  /// M5.1 management, printer or inventory interface. English meaning: Exact amount
  ///
  /// In en, this message translates to:
  /// **'Exact amount'**
  String get m51ExactCash;

  /// M5.1 management, printer or inventory interface. English meaning: Enter cash received, choose Exact amount, or explicitly choose All debt.
  ///
  /// In en, this message translates to:
  /// **'Enter cash received, choose Exact amount, or explicitly choose All debt.'**
  String get m51TenderRequired;

  /// M5.1 management, printer or inventory interface. English meaning: Backspace
  ///
  /// In en, this message translates to:
  /// **'Backspace'**
  String get m51Backspace;

  /// M5.1 management, printer or inventory interface. English meaning: Clear amount
  ///
  /// In en, this message translates to:
  /// **'Clear amount'**
  String get m51ClearTender;

  /// M5.1 management, printer or inventory interface. English meaning: Confirm amount
  ///
  /// In en, this message translates to:
  /// **'Confirm amount'**
  String get m51ConfirmTender;

  /// M5.1 management, printer or inventory interface. English meaning: Quick cash amounts
  ///
  /// In en, this message translates to:
  /// **'Quick cash amounts'**
  String get m51QuickSettings;

  /// M5.1 management, printer or inventory interface. English meaning: Reset defaults
  ///
  /// In en, this message translates to:
  /// **'Reset defaults'**
  String get m51ResetQuick;

  /// M5.1 management, printer or inventory interface. English meaning: Export report
  ///
  /// In en, this message translates to:
  /// **'Export report'**
  String get m51Export;

  /// M5.1 management, printer or inventory interface. English meaning: Export the full selected period and customer filter. Inventory and receivables are current snapshots, not historical positions. Files contain store data. UTF-8 CSV: import barcodes, IDs and amounts as text to preserve precision; formula-like text is prefixed with an apostrophe. Not an official tax form.
  ///
  /// In en, this message translates to:
  /// **'Export the full selected period and customer filter. Inventory and receivables are current snapshots, not historical positions. Files contain store data. UTF-8 CSV: import barcodes, IDs and amounts as text to preserve precision; formula-like text is prefixed with an apostrophe. Not an official tax form.'**
  String get m51ExportPolicy;

  /// M5.1 management, printer or inventory interface. English meaning: Rows prepared
  ///
  /// In en, this message translates to:
  /// **'Rows prepared'**
  String get m51ExportRows;

  /// M5.1 management, printer or inventory interface. English meaning: Prepare and choose destination
  ///
  /// In en, this message translates to:
  /// **'Prepare and choose destination'**
  String get m51ExportCreate;

  /// M5.1 management, printer or inventory interface. English meaning: Destination selected. Re-enter PIN if requested, then press Write file. Destination expires in two minutes.
  ///
  /// In en, this message translates to:
  /// **'Destination selected. Re-enter PIN if requested, then press Write file. Destination expires in two minutes.'**
  String get m51ExportSelected;

  /// M5.1 management, printer or inventory interface. English meaning: Write file
  ///
  /// In en, this message translates to:
  /// **'Write file'**
  String get m51ExportWrite;

  /// M5.1 management, printer or inventory interface. English meaning: Report written and verified by reading it back.
  ///
  /// In en, this message translates to:
  /// **'Report written and verified by reading it back.'**
  String get m51ExportVerified;

  /// M5.1 management, printer or inventory interface. English meaning: Export did not complete. Check PIN session, storage and destination. Select again if the destination expired.
  ///
  /// In en, this message translates to:
  /// **'Export did not complete. Check PIN session, storage and destination. Select again if the destination expired.'**
  String get m51ExportFailed;

  /// M5.1 management, printer or inventory interface. English meaning: Space maintenance is scheduled after a valid backup, while idle and charging. It skips low benefit, busy operations or insufficient storage. History is never deleted.
  ///
  /// In en, this message translates to:
  /// **'Space maintenance is scheduled after a valid backup, while idle and charging. It skips low benefit, busy operations or insufficient storage. History is never deleted.'**
  String get m51MaintenancePolicy;

  /// M5.1 management, printer or inventory interface. English meaning: Space maintenance
  ///
  /// In en, this message translates to:
  /// **'Space maintenance'**
  String get m51MaintenanceStatus;

  /// M5.1 management, printer or inventory interface. English meaning: Last attempt
  ///
  /// In en, this message translates to:
  /// **'Last attempt'**
  String get m51MaintenanceAttempt;

  /// M5.1 management, printer or inventory interface. English meaning: Last success
  ///
  /// In en, this message translates to:
  /// **'Last success'**
  String get m51MaintenanceSuccess;

  /// Database space-maintenance status or outcome. English meaning: Database is in use; maintenance was skipped.
  ///
  /// In en, this message translates to:
  /// **'Database is in use; maintenance was skipped.'**
  String get m51Space_databaseBusy;

  /// Database space-maintenance status or outcome. English meaning: Not scheduled
  ///
  /// In en, this message translates to:
  /// **'Not scheduled'**
  String get m51Space_none;

  /// Database space-maintenance status or outcome. English meaning: Waiting for idle conditions
  ///
  /// In en, this message translates to:
  /// **'Waiting for idle conditions'**
  String get m51Space_pending;

  /// Database space-maintenance status or outcome. English meaning: Running
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get m51Space_running;

  /// Database space-maintenance status or outcome. English meaning: Successful
  ///
  /// In en, this message translates to:
  /// **'Successful'**
  String get m51Space_success;

  /// Database space-maintenance status or outcome. English meaning: Skipped
  ///
  /// In en, this message translates to:
  /// **'Skipped'**
  String get m51Space_skipped;

  /// Database space-maintenance status or outcome. English meaning: Did not complete
  ///
  /// In en, this message translates to:
  /// **'Did not complete'**
  String get m51Space_error;

  /// Database space-maintenance status or outcome. English meaning: Maintenance cooldown is active.
  ///
  /// In en, this message translates to:
  /// **'Maintenance cooldown is active.'**
  String get m51Space_cooldown;

  /// Database space-maintenance status or outcome. English meaning: Previous process was interrupted; waiting for the next valid backup.
  ///
  /// In en, this message translates to:
  /// **'Previous process was interrupted; waiting for the next valid backup.'**
  String get m51Space_interrupted;

  /// Database space-maintenance status or outcome. English meaning: Reclaimable space is below the threshold.
  ///
  /// In en, this message translates to:
  /// **'Reclaimable space is below the threshold.'**
  String get m51Space_lowBenefit;

  /// Database space-maintenance status or outcome. English meaning: Insufficient temporary space.
  ///
  /// In en, this message translates to:
  /// **'Insufficient temporary space.'**
  String get m51Space_insufficientSpace;

  /// Database space-maintenance status or outcome. English meaning: Device is in use or not charging.
  ///
  /// In en, this message translates to:
  /// **'Device is in use or not charging.'**
  String get m51Space_deviceInUse;

  /// Database space-maintenance status or outcome. English meaning: Database compacted and integrity verified.
  ///
  /// In en, this message translates to:
  /// **'Database compacted and integrity verified.'**
  String get m51Space_compacted;

  /// Database space-maintenance status or outcome. English meaning: Maintenance failed. The previous valid backup remains available.
  ///
  /// In en, this message translates to:
  /// **'Maintenance failed. The previous valid backup remains available.'**
  String get m51Space_maintenanceFailed;

  /// M5.2 operational form or validation. English meaning: Pay full balance
  ///
  /// In en, this message translates to:
  /// **'Pay full balance'**
  String get m52PayAll;

  /// M5.2 operational form or validation. English meaning: Invalid phone number for this country. Use digits and an optional leading +.
  ///
  /// In en, this message translates to:
  /// **'Invalid phone number for this country. Use digits and an optional leading +.'**
  String get m52PhoneInvalid;

  /// M5.2 operational form or validation. English meaning: Invalid email format.
  ///
  /// In en, this message translates to:
  /// **'Invalid email format.'**
  String get m52EmailInvalid;

  /// M5.2 operational form or validation. English meaning: Enter a domain or http/https URL with a valid host.
  ///
  /// In en, this message translates to:
  /// **'Enter a domain or http/https URL with a valid host.'**
  String get m52WebsiteInvalid;

  /// M5.2 operational form or validation. English meaning: Initial quantity must be 0–999999 base units, at most six digits.
  ///
  /// In en, this message translates to:
  /// **'Initial quantity must be 0–999999 base units, at most six digits.'**
  String get m52InitialQuantityLimit;

  /// M5.2 operational form or validation. English meaning: Purchase cost per unit must not exceed the retail selling price.
  ///
  /// In en, this message translates to:
  /// **'Purchase cost per unit must be lower than the retail selling price.'**
  String get m52PurchaseAboveRetail;

  /// M5.2 operational form or validation. English meaning: Wholesale price must not exceed the retail selling price.
  ///
  /// In en, this message translates to:
  /// **'Wholesale price must be lower than the retail selling price.'**
  String get m52WholesaleAboveRetail;

  /// M5.2 operational form or validation. English meaning: Enter the reference purchase cost per unit, including an explicit zero if free.
  ///
  /// In en, this message translates to:
  /// **'Enter the reference purchase cost per unit, including an explicit zero if free.'**
  String get m52ReferenceCostRequired;

  /// M5.2 operational form or validation. English meaning: This shelf name/code already exists.
  ///
  /// In en, this message translates to:
  /// **'This shelf name/code already exists.'**
  String get m52ShelfDuplicate;

  /// M5.2 operational form or validation. English meaning: Unsaved changes
  ///
  /// In en, this message translates to:
  /// **'Unsaved changes'**
  String get m52UnsavedTitle;

  /// M5.2 operational form or validation. English meaning: There are unsaved changes. Going back now will discard changes to this form. Continue?
  ///
  /// In en, this message translates to:
  /// **'There are unsaved changes. Going back now will discard changes to this form. Continue?'**
  String get m52UnsavedBody;

  /// M5.2 operational form or validation. English meaning: Continue editing
  ///
  /// In en, this message translates to:
  /// **'Continue editing'**
  String get m52KeepEditing;

  /// M5.2 operational form or validation. English meaning: Go back without saving
  ///
  /// In en, this message translates to:
  /// **'Go back without saving'**
  String get m52Discard;

  /// M5.2 operational form or validation. English meaning: Select a product and name, a positive minimum quantity and a discount of 0.01–100%.
  ///
  /// In en, this message translates to:
  /// **'Select a product and name, a positive minimum quantity and a discount of 0.01–100%.'**
  String get m52PromoInvalid;

  /// M5.2 operational form or validation. English meaning: This product already has an active promotion. Disable the old promotion first.
  ///
  /// In en, this message translates to:
  /// **'This product already has an active promotion. Disable the old promotion first.'**
  String get m52PromoConflict;

  /// M5.2 operational form or validation. English meaning: 999 — Fictitious stock (not tracked)
  ///
  /// In en, this message translates to:
  /// **'999 — Fictitious stock (not tracked)'**
  String get m52Untracked;

  /// M5.2 operational form or validation. English meaning: Initial quantity is empty. The system will store fictitious stock 999 because this product is not tracked. This is not a real quantity and is excluded from inventory value.
  ///
  /// In en, this message translates to:
  /// **'Initial quantity is empty. The system will store fictitious stock 999 because this product is not tracked. This is not a real quantity and is excluded from inventory value.'**
  String get m52UntrackedNote;

  /// M5.2 operational form or validation. English meaning: Physical inventory operations require stock tracking.
  ///
  /// In en, this message translates to:
  /// **'Physical inventory operations require stock tracking.'**
  String get m52StockOperationRequiresTracking;

  /// M5.2 operational form or validation. English meaning: Reconcile physical stock and batches before changing tracking mode.
  ///
  /// In en, this message translates to:
  /// **'Reconcile physical stock and batches before changing tracking mode.'**
  String get m52StockTransition;

  /// M5.2 operational form or validation. English meaning: Reference purchase cost per unit (not tracked)
  ///
  /// In en, this message translates to:
  /// **'Reference purchase cost per unit (not tracked)'**
  String get m52ReferenceCost;

  /// M5.2 operational form or validation. English meaning: Stock tracked
  ///
  /// In en, this message translates to:
  /// **'Stock tracked'**
  String get m52Tracked;

  /// M5.2 operational form or validation. English meaning: Cost basis
  ///
  /// In en, this message translates to:
  /// **'Cost basis'**
  String get m52CostSource;

  /// M5.2 operational form or validation. English meaning: Retail quantity promotion
  ///
  /// In en, this message translates to:
  /// **'Retail quantity promotion'**
  String get m52Promo;

  /// M5.2 operational form or validation. English meaning: Promotion name
  ///
  /// In en, this message translates to:
  /// **'Promotion name'**
  String get m52PromoName;

  /// M5.2 operational form or validation. English meaning: Minimum base-unit quantity
  ///
  /// In en, this message translates to:
  /// **'Minimum base-unit quantity'**
  String get m52PromoMinimum;

  /// M5.2 operational form or validation. English meaning: Discount (%)
  ///
  /// In en, this message translates to:
  /// **'Discount (%)'**
  String get m52PromoPercent;

  /// M5.2 operational form or validation. English meaning: Active
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get m52PromoActive;

  /// M5.2 operational form or validation. English meaning: Archive this promotion?
  ///
  /// In en, this message translates to:
  /// **'Archive this promotion?'**
  String get m52PromoArchive;

  /// M5.2 operational form or validation. English meaning: Gross amount
  ///
  /// In en, this message translates to:
  /// **'Gross amount'**
  String get m52Gross;

  /// M5.2 operational form or validation. English meaning: Discount
  ///
  /// In en, this message translates to:
  /// **'Discount'**
  String get m52Discount;

  /// M5.2 operational form or validation. English meaning: The promoted price is below cost. Review the margin before enabling it.
  ///
  /// In en, this message translates to:
  /// **'The promoted price is below cost. Review the margin before enabling it.'**
  String get m52PromoLoss;

  /// M5.2 operational form or validation. English meaning: Shelf (optional)
  ///
  /// In en, this message translates to:
  /// **'Shelf (optional)'**
  String get m52Shelf;

  /// M5.2 operational form or validation. English meaning: Add / edit shelves
  ///
  /// In en, this message translates to:
  /// **'Add / edit shelves'**
  String get m52Shelves;

  /// M5.2 operational form or validation. English meaning: Shelf code/name
  ///
  /// In en, this message translates to:
  /// **'Shelf code/name'**
  String get m52ShelfName;

  /// M5.2 operational form or validation. English meaning: Email (optional)
  ///
  /// In en, this message translates to:
  /// **'Email (optional)'**
  String get m52Email;

  /// M5.2 operational form or validation. English meaning: Website (optional)
  ///
  /// In en, this message translates to:
  /// **'Website (optional)'**
  String get m52Website;

  /// M5.2 operational form or validation. English meaning: Local phone region (ISO code, e.g. ID)
  ///
  /// In en, this message translates to:
  /// **'Local phone region (ISO code, e.g. ID)'**
  String get m52PhoneRegion;

  /// M5.2 operational form or validation. English meaning: A new date must be tomorrow or later in the device calendar.
  ///
  /// In en, this message translates to:
  /// **'A new date must be tomorrow or later in the device calendar.'**
  String get m52DateTomorrow;

  /// M5.2 operational form or validation. English meaning: Review low price
  ///
  /// In en, this message translates to:
  /// **'Review low price'**
  String get m52LowPriceTitle;

  /// M5.2 operational form or validation. English meaning: This price is low for this currency. Review the amount. Save anyway?
  ///
  /// In en, this message translates to:
  /// **'This price is low for this currency. Review the amount. Save anyway?'**
  String get m52LowPriceBody;

  /// M5.2 operational form or validation. English meaning: Review again
  ///
  /// In en, this message translates to:
  /// **'Review again'**
  String get m52Review;

  /// M5.2 operational form or validation. English meaning: Save anyway
  ///
  /// In en, this message translates to:
  /// **'Save anyway'**
  String get m52SaveAnyway;

  /// M5.2 operational form or validation. English meaning: Do not show the low-price warning again for this currency in this shop
  ///
  /// In en, this message translates to:
  /// **'Do not show the low-price warning again for this currency in this shop'**
  String get m52SuppressLowPrice;

  /// M5.2 operational form or validation. English meaning: Low-price warning preferences
  ///
  /// In en, this message translates to:
  /// **'Low-price warning preferences'**
  String get m52LowPriceSettings;

  /// M5.2 operational form or validation. English meaning: Low-price threshold
  ///
  /// In en, this message translates to:
  /// **'Low-price threshold'**
  String get m52Threshold;

  /// M5.2 operational form or validation. English meaning: Paper width
  ///
  /// In en, this message translates to:
  /// **'Paper width'**
  String get m52PaperWidth;

  /// M5.2 operational form or validation. English meaning: Try Iware 58: 3 feed lines (this profile only)
  ///
  /// In en, this message translates to:
  /// **'Try Iware 58: 3 feed lines (this profile only)'**
  String get m52IwareFeed;

  /// M5.2 operational form or validation. English meaning: Adjust feed after the footer. Inspect paper before saving calibration; old profiles retain their values.
  ///
  /// In en, this message translates to:
  /// **'Enter the number of lines or use −/+. 0 adds no extra blank space. Press Save for this printer. Line length varies by printer; the printhead-to-tear distance remains.'**
  String get m52FeedHelp;

  /// Explains Android restrictions that can delay a backup scheduled in the store timezone.
  ///
  /// In en, this message translates to:
  /// **'Automatic backup follows the store schedule and Android availability. Battery or background restrictions can delay a backup. On HyperOS, No restrictions (if available) may help. After a force stop, Android can defer the schedule until the app opens again.'**
  String get m52BatteryHelp;

  /// M5.2 operational form or validation. English meaning: Open App info / battery settings
  ///
  /// In en, this message translates to:
  /// **'Open App info / battery settings'**
  String get m52AppSettings;

  /// M5.2 operational form or validation. English meaning: Products without stock tracking
  ///
  /// In en, this message translates to:
  /// **'Products without stock tracking'**
  String get m52UntrackedCount;

  /// M5.2 operational form or validation. English meaning: Change stock tracking mode
  ///
  /// In en, this message translates to:
  /// **'Change stock tracking mode'**
  String get m52TrackingChange;

  /// M5.2 operational form or validation. English meaning: Enable tracking with an actual opening quantity (enter 0 if empty) and purchase cost per unit. Past sales retain their original mode and cost.
  ///
  /// In en, this message translates to:
  /// **'Enable tracking with an actual opening quantity (enter 0 if empty) and purchase cost per unit. Past sales retain their original mode and cost.'**
  String get m52TrackedOpening;

  /// M5.2 operational form or validation. English meaning: Cannot open this destination. Check the number/address and the device's WhatsApp/browser app.
  ///
  /// In en, this message translates to:
  /// **'Cannot open this destination. Check the number/address and the device\'s WhatsApp/browser app.'**
  String get m52ContactOpenFailed;

  /// Action to add a row or item.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// Action to remove an editable quick-cash amount.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// Validation error when saving a negative per-currency low-price threshold.
  ///
  /// In en, this message translates to:
  /// **'The low-price threshold must not be negative.'**
  String get m52LowPriceThreshold;

  /// M5.3 store policy and PIN verification: m53Features
  ///
  /// In en, this message translates to:
  /// **'Features and stock tracking'**
  String get m53Features;

  /// M5.3 store policy and PIN verification: m53StockMode
  ///
  /// In en, this message translates to:
  /// **'Store stock tracking'**
  String get m53StockMode;

  /// M5.3 store policy and PIN verification: m53Stockoff
  ///
  /// In en, this message translates to:
  /// **'Do not track stock'**
  String get m53Stockoff;

  /// M5.3 store policy and PIN verification: m53Stockpartial
  ///
  /// In en, this message translates to:
  /// **'Track selected products'**
  String get m53Stockpartial;

  /// M5.3 store policy and PIN verification: m53Stockall
  ///
  /// In en, this message translates to:
  /// **'Track all products'**
  String get m53Stockall;

  /// M5.3 store policy and PIN verification: m53TrackThisProduct
  ///
  /// In en, this message translates to:
  /// **'Track stock for this product'**
  String get m53TrackThisProduct;

  /// M5.3 store policy and PIN verification: m53StockHelp
  ///
  /// In en, this message translates to:
  /// **'Untracked stock does not show the quantity in the store and does not decrease after a sale. Check availability. For tracked stock, record receipts, sales, returns and corrections to match physical stock. Record or reconcile sales made outside the app. Reconcile conflicting products before changing the store mode.'**
  String get m53StockHelp;

  /// M5.3 store policy and PIN verification: m53PolicyPreview
  ///
  /// In en, this message translates to:
  /// **'Review changes'**
  String get m53PolicyPreview;

  /// M5.3 store policy and PIN verification: m53PolicyImpact
  ///
  /// In en, this message translates to:
  /// **'Products requiring reconciliation before changing mode'**
  String get m53PolicyImpact;

  /// M5.3 store policy and PIN verification: m53PreserveFeatures
  ///
  /// In en, this message translates to:
  /// **'Hiding a feature preserves stored wholesale prices, packaging, barcodes, dates and history. Sale eligibility rules still apply.'**
  String get m53PreserveFeatures;

  /// M5.3 store policy and PIN verification: m53WholesaleHelp
  ///
  /// In en, this message translates to:
  /// **'Configure wholesale prices per product. Enabling this feature does not assign wholesale prices automatically.'**
  String get m53WholesaleHelp;

  /// M5.3 store policy and PIN verification: m53BarcodeHelp
  ///
  /// In en, this message translates to:
  /// **'Use barcodes with a supported camera or external scanner. Products without barcodes can use automatic internal codes.'**
  String get m53BarcodeHelp;

  /// M5.3 store policy and PIN verification: m53ExpiryHelp
  ///
  /// In en, this message translates to:
  /// **'Dates and batches help with reminders and sale eligibility. Check physical condition. Hiding these inputs does not erase dates or make expired stock saleable.'**
  String get m53ExpiryHelp;

  /// M5.3 store policy and PIN verification: m53PolicyChanged
  ///
  /// In en, this message translates to:
  /// **'Settings changed. Reopen to review the latest data.'**
  String get m53PolicyChanged;

  /// M5.3 store policy and PIN verification: m53StockReconciliationRequired
  ///
  /// In en, this message translates to:
  /// **'Some products conflict with this stock mode. Reconcile them using product tracking changes, then review again. No balances were changed.'**
  String get m53StockReconciliationRequired;

  /// M5.3 store policy and PIN verification: m53StockModeConflict
  ///
  /// In en, this message translates to:
  /// **'Product tracking conflicts with the store policy. Reload settings and choose a compatible mode.'**
  String get m53StockModeConflict;

  /// M5.3 store policy and PIN verification: m53InitialQuantityRequired
  ///
  /// In en, this message translates to:
  /// **'Enter an explicit initial quantity, including 0 if there is no stock.'**
  String get m53InitialQuantityRequired;

  /// M5.3 store policy and PIN verification: m53PinRequired72Hours
  ///
  /// In en, this message translates to:
  /// **'Use the app PIN to unlock management. A PIN is required again after 72 hours; biometrics do not restart this interval.'**
  String get m53PinRequired72Hours;

  /// M5.3 store policy and PIN verification: m53RoleSetupRequired
  ///
  /// In en, this message translates to:
  /// **'Changing task assignments requires the corresponding PIN and access setup.'**
  String get m53RoleSetupRequired;

  /// M5.3 store policy and PIN verification: m53UnknownCostPending
  ///
  /// In en, this message translates to:
  /// **'This setting requires explicit unknown-cost accounting. Existing costs are preserved.'**
  String get m53UnknownCostPending;

  /// M5.3 separated local access: m53OwnerRequired
  ///
  /// In en, this message translates to:
  /// **'Owner/Reports access is required for this action.'**
  String get m53OwnerRequired;

  /// M5.3 separated local access: m53WarehouseNotConfigured
  ///
  /// In en, this message translates to:
  /// **'Warehouse access has not been configured for this task pattern.'**
  String get m53WarehouseNotConfigured;

  /// M5.3 separated local access: m53PinsMustDiffer
  ///
  /// In en, this message translates to:
  /// **'Warehouse and Owner/Reports PINs must differ.'**
  String get m53PinsMustDiffer;

  /// M5.3 separated local access: m53ChooseAccess
  ///
  /// In en, this message translates to:
  /// **'Choose the access to unlock'**
  String get m53ChooseAccess;

  /// M5.3 separated local access: m53OwnerRole
  ///
  /// In en, this message translates to:
  /// **'Owner/Reports'**
  String get m53OwnerRole;

  /// M5.3 separated local access: m53WarehouseRole
  ///
  /// In en, this message translates to:
  /// **'Warehouse'**
  String get m53WarehouseRole;

  /// M5.3 separated local access: m53TaskPattern
  ///
  /// In en, this message translates to:
  /// **'How is your store managed?'**
  String get m53TaskPattern;

  /// M5.3 separated local access: m53TaskHelp
  ///
  /// In en, this message translates to:
  /// **'These are task and access patterns on the same app/device, not employee limits or personal accounts. Changes revoke existing management sessions.'**
  String get m53TaskHelp;

  /// M5.3 separated local access: m53Pattern1
  ///
  /// In en, this message translates to:
  /// **'1 — Owner handles checkout and management'**
  String get m53Pattern1;

  /// M5.3 separated local access: m53Pattern2
  ///
  /// In en, this message translates to:
  /// **'2 — Cashier and manager'**
  String get m53Pattern2;

  /// M5.3 separated local access: m53Pattern3
  ///
  /// In en, this message translates to:
  /// **'3 or more — Separate responsibilities'**
  String get m53Pattern3;

  /// M5.3 separated local access: m53WarehousePinHelp
  ///
  /// In en, this message translates to:
  /// **'All products must be tracked. Reconcile untracked products before selecting this pattern. The Warehouse PIN must differ from the Owner/Reports PIN. Biometrics are for Owner/Reports only; device biometrics do not prove an employee role. The owner can reset the Warehouse PIN on this page.'**
  String get m53WarehousePinHelp;

  /// M5.3 separated local access: m53WarehousePin
  ///
  /// In en, this message translates to:
  /// **'Create Warehouse PIN'**
  String get m53WarehousePin;

  /// M5.3 explicit stock valuation: m53ZeroCostConfirmation
  ///
  /// In en, this message translates to:
  /// **'Confirm that this purchase is intentionally free before recording zero cost.'**
  String get m53ZeroCostConfirmation;

  /// M5.3 explicit stock valuation: m53ValuationQuantityMismatch
  ///
  /// In en, this message translates to:
  /// **'Cost reconciliation quantity must match the confirmed stock quantity.'**
  String get m53ValuationQuantityMismatch;

  /// User clarification M5.3 locked dirty exit: m53LockedUnsavedBody
  ///
  /// In en, this message translates to:
  /// **'There are unsaved management changes. Stay on the locked screen, or discard the changes and return to the cashier. Authenticate with the appropriate access to resume editing.'**
  String get m53LockedUnsavedBody;

  /// User clarification M5.3 locked dirty exit: m53StayLocked
  ///
  /// In en, this message translates to:
  /// **'Stay on locked screen'**
  String get m53StayLocked;

  /// User clarification M5.3 locked dirty exit: m53DiscardToCashier
  ///
  /// In en, this message translates to:
  /// **'Discard and return to cashier'**
  String get m53DiscardToCashier;

  /// M5.3 explicit cost knowledge and reconciliation
  ///
  /// In en, this message translates to:
  /// **'Incomplete — cost unknown'**
  String get m53CostIncomplete;

  /// M5.3 explicit cost knowledge and reconciliation
  ///
  /// In en, this message translates to:
  /// **'Sale/reversal documents with incomplete cost'**
  String get m53IncompleteSaleEvents;

  /// M5.3 explicit cost knowledge and reconciliation
  ///
  /// In en, this message translates to:
  /// **'Stock products with incomplete value'**
  String get m53IncompleteInventoryProducts;

  /// M5.3 explicit cost knowledge and reconciliation
  ///
  /// In en, this message translates to:
  /// **'Cost supports cost of sales, inventory value and estimated profit. Revenue is still recorded without cost; cost/profit is marked incomplete. Empty cost differs from zero cost.'**
  String get m53CostHelp;

  /// M5.3 explicit cost knowledge and reconciliation
  ///
  /// In en, this message translates to:
  /// **'Free acquisition?'**
  String get m53ConfirmFreeTitle;

  /// M5.3 explicit cost knowledge and reconciliation
  ///
  /// In en, this message translates to:
  /// **'I intentionally record zero cost. These goods were acquired free of charge; their cost is not unknown.'**
  String get m53ConfirmFreeBody;

  /// M5.3 explicit cost knowledge and reconciliation
  ///
  /// In en, this message translates to:
  /// **'Reconcile entire stock value'**
  String get m53ReconcileValuation;

  /// M5.3 explicit cost knowledge and reconciliation
  ///
  /// In en, this message translates to:
  /// **'Enter the total cost of the entire current physical balance and its supporting reason. Previous sale cost snapshots stay unchanged.'**
  String get m53ReconcileValuationHelp;

  /// M5.3 explicit cost knowledge and reconciliation
  ///
  /// In en, this message translates to:
  /// **'Total cost of entire stock'**
  String get m53PoolTotalCost;

  /// M5.3 append-only whole-pool reconciliation history including zero-valued events
  ///
  /// In en, this message translates to:
  /// **'Stock valuation history'**
  String get m53ValuationHistory;

  /// M5.3 explicit stock tracking scope transition, preserving physical history
  ///
  /// In en, this message translates to:
  /// **'Review the balance and confirm ending tracking with a reason.'**
  String get m53TrackingClosureRequired;

  /// M5.3 explicit stock tracking scope transition, preserving physical history
  ///
  /// In en, this message translates to:
  /// **'Tracking ended; the last balance was archived, not lost goods'**
  String get m53TrackingClosed;

  /// M5.3 explicit stock tracking scope transition, preserving physical history
  ///
  /// In en, this message translates to:
  /// **'Stock tracking change'**
  String get m53TrackingChangeRecorded;

  /// M5.3 explicit stock tracking scope transition, preserving physical history
  ///
  /// In en, this message translates to:
  /// **'Tracking history'**
  String get m53TrackingHistory;

  /// M5.3 explicit stock tracking scope transition, preserving physical history
  ///
  /// In en, this message translates to:
  /// **'The physical goods remain. The last balance and batches are archived, then excluded from tracked stock/value. This is not a stocktake loss or cost of sales. Reopening tracking requires a new physical count.'**
  String get m53TrackingClosureHelp;

  /// M5.3 explicit stock tracking scope transition, preserving physical history
  ///
  /// In en, this message translates to:
  /// **'Use the last average cost as the per-unit reference'**
  String get m53HistoricalAverageReference;

  /// M5.3 explicit stock tracking scope transition, preserving physical history
  ///
  /// In en, this message translates to:
  /// **'I understand these goods are not treated as lost and confirm ending tracking for this balance'**
  String get m53ConfirmTrackingClosure;

  /// M5.3 explicit stock tracking scope transition, preserving physical history
  ///
  /// In en, this message translates to:
  /// **'The earliest date of closed batches is retained. Changing tracking does not make expired goods saleable.'**
  String get m53TrackingExpiryPreserved;

  /// M5.3 explicit stock tracking scope transition, preserving physical history
  ///
  /// In en, this message translates to:
  /// **'Start reconciliation using partial tracking'**
  String get m53StartPartialTransition;

  /// M5.3 explicit stock tracking scope transition, preserving physical history
  ///
  /// In en, this message translates to:
  /// **'The store will use partial tracking so each product can be reviewed. Change product tracking and enter physical counts as needed, then select the target mode here again. Balances are not changed in bulk.'**
  String get m53PartialTransitionHelp;

  /// M5.3 tracking transition evidence reason length validation
  ///
  /// In en, this message translates to:
  /// **'The reason must not exceed 1000 characters.'**
  String get m53CorrectionReasonLimit;

  /// Dynamic reconciliation result label shown in reports
  ///
  /// In en, this message translates to:
  /// **'Sale cost snapshot completeness'**
  String get m53CostKnowledgeCheck;

  /// Dynamic reconciliation result label shown in reports
  ///
  /// In en, this message translates to:
  /// **'Empty stock valuation'**
  String get m53EmptyCostCheck;

  /// M5.3 resumable new-store setup: m53SetupTitle
  ///
  /// In en, this message translates to:
  /// **'Store setup'**
  String get m53SetupTitle;

  /// M5.3 resumable new-store setup: m53SetupIdentity
  ///
  /// In en, this message translates to:
  /// **'Store identity'**
  String get m53SetupIdentity;

  /// M5.3 resumable new-store setup: m53SetupSecurity
  ///
  /// In en, this message translates to:
  /// **'Management security'**
  String get m53SetupSecurity;

  /// M5.3 resumable new-store setup: m53SetupFeatures
  ///
  /// In en, this message translates to:
  /// **'Visible features'**
  String get m53SetupFeatures;

  /// M5.3 resumable new-store setup: m53SetupPrinter
  ///
  /// In en, this message translates to:
  /// **'Set up a receipt printer now?'**
  String get m53SetupPrinter;

  /// M5.3 resumable new-store setup: m53SetupReview
  ///
  /// In en, this message translates to:
  /// **'Review setup'**
  String get m53SetupReview;

  /// M5.3 resumable new-store setup: m53SetupStep
  ///
  /// In en, this message translates to:
  /// **'Step'**
  String get m53SetupStep;

  /// M5.3 resumable new-store setup: m53SetupNext
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get m53SetupNext;

  /// M5.3 resumable new-store setup: m53SetupBack
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get m53SetupBack;

  /// M5.3 resumable new-store setup: m53SetupFinish
  ///
  /// In en, this message translates to:
  /// **'Finish and open Cashier'**
  String get m53SetupFinish;

  /// M5.3 resumable new-store setup: m53SetupAddress
  ///
  /// In en, this message translates to:
  /// **'Address (optional)'**
  String get m53SetupAddress;

  /// M5.3 resumable new-store setup: m53SetupContact
  ///
  /// In en, this message translates to:
  /// **'WhatsApp/phone (optional)'**
  String get m53SetupContact;

  /// M5.3 resumable new-store setup: m53SetupSelfManaged
  ///
  /// In en, this message translates to:
  /// **'I manage the store myself'**
  String get m53SetupSelfManaged;

  /// M5.3 resumable new-store setup: m53SetupTaskHelp
  ///
  /// In en, this message translates to:
  /// **'These are access patterns on the same app/device, not personal employee accounts. Pattern 1: the owner handles checkout and management. Pattern 2: cashier and inventory/reports manager. Pattern 3 or more: Cashier, Warehouse and Owner/Reports are separate.'**
  String get m53SetupTaskHelp;

  /// M5.3 resumable new-store setup: m53SetupPinHelp
  ///
  /// In en, this message translates to:
  /// **'The PIN protects management; Cashier stays open unless the optional cashier lock is enabled. Owner/manager biometrics can be enabled later in Security. Biometrics do not identify Warehouse staff.'**
  String get m53SetupPinHelp;

  /// M5.3 resumable new-store setup: m53SetupOwnerPin
  ///
  /// In en, this message translates to:
  /// **'Create Owner/Management PIN'**
  String get m53SetupOwnerPin;

  /// M5.3 resumable new-store setup: m53SetupOwnerConfirm
  ///
  /// In en, this message translates to:
  /// **'Confirm Owner/Management PIN'**
  String get m53SetupOwnerConfirm;

  /// M5.3 resumable new-store setup: m53SetupWarehouseConfirm
  ///
  /// In en, this message translates to:
  /// **'Confirm Warehouse PIN'**
  String get m53SetupWarehouseConfirm;

  /// M5.3 resumable new-store setup: m53SetupPreparePin
  ///
  /// In en, this message translates to:
  /// **'Save security setup'**
  String get m53SetupPreparePin;

  /// M5.3 resumable new-store setup: m53SetupPinsReady
  ///
  /// In en, this message translates to:
  /// **'Security is prepared. Raw PINs are not stored in the draft.'**
  String get m53SetupPinsReady;

  /// M5.3 resumable new-store setup: m53SetupRedoPin
  ///
  /// In en, this message translates to:
  /// **'Prepare PINs again'**
  String get m53SetupRedoPin;

  /// M5.3 resumable new-store setup: m53SetupStockRequired
  ///
  /// In en, this message translates to:
  /// **'Stock tracking is active for warehouse task separation.'**
  String get m53SetupStockRequired;

  /// M5.3 resumable new-store setup: m53SetupPrinterHelp
  ///
  /// In en, this message translates to:
  /// **'You can set up a printer later. Select a profile/transport, connect and try a test print on the printer page. Profiles change only after saving. Failed or cancelled printing does not block setup.'**
  String get m53SetupPrinterHelp;

  /// M5.3 resumable new-store setup: m53SetupOpenPrinter
  ///
  /// In en, this message translates to:
  /// **'Set up printer'**
  String get m53SetupOpenPrinter;

  /// M5.3 resumable new-store setup: m53SetupSkipPrinter
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get m53SetupSkipPrinter;

  /// M5.3 resumable new-store setup: m53SetupOffline
  ///
  /// In en, this message translates to:
  /// **'Setup needs no internet or Google account. The initial currency is IDR; currency settings remain available in store settings.'**
  String get m53SetupOffline;

  /// M5.3 resumable new-store setup: m53SetupVisiblePin
  ///
  /// In en, this message translates to:
  /// **'Show PIN'**
  String get m53SetupVisiblePin;

  /// M5.3 resumable new-store setup: m53SetupShowRecovery
  ///
  /// In en, this message translates to:
  /// **'Show recovery code'**
  String get m53SetupShowRecovery;

  /// M5.3 resumable new-store setup: m53SetupDraftInvalid
  ///
  /// In en, this message translates to:
  /// **'The setup draft is invalid. Check the fields and try again.'**
  String get m53SetupDraftInvalid;

  /// M5.3 resumable new-store setup: m53SetupChanged
  ///
  /// In en, this message translates to:
  /// **'Setup progress changed. Reopen setup to load the latest progress.'**
  String get m53SetupChanged;

  /// M5.3 resumable new-store setup: m53SetupUnavailable
  ///
  /// In en, this message translates to:
  /// **'New-store setup is unavailable for a configured store or a store with business data.'**
  String get m53SetupUnavailable;

  /// M5.3 resumable new-store setup: m53SetupPinsRequired
  ///
  /// In en, this message translates to:
  /// **'Complete security setup and save the recovery code first.'**
  String get m53SetupPinsRequired;

  /// M5.3 resumable new-store setup: m53SetupSaved
  ///
  /// In en, this message translates to:
  /// **'Progress is saved on this device.'**
  String get m53SetupSaved;

  /// M5.3 resumable new-store setup: m53SetupWholesale
  ///
  /// In en, this message translates to:
  /// **'Wholesale prices'**
  String get m53SetupWholesale;

  /// M5.3 resumable new-store setup: m53SetupPackaging
  ///
  /// In en, this message translates to:
  /// **'Carton/box packaging'**
  String get m53SetupPackaging;

  /// M5.3 resumable new-store setup: m53SetupCost
  ///
  /// In en, this message translates to:
  /// **'Purchase price/cost'**
  String get m53SetupCost;

  /// M5.3 resumable new-store setup: m53SetupBarcode
  ///
  /// In en, this message translates to:
  /// **'Barcode'**
  String get m53SetupBarcode;

  /// M5.3 resumable new-store setup: m53SetupExpiry
  ///
  /// In en, this message translates to:
  /// **'Expiry tracking'**
  String get m53SetupExpiry;

  /// M5.3 resumable new-store setup: m53SetupPackagingHelp
  ///
  /// In en, this message translates to:
  /// **'Enter package quantity and units per package. Base stock stays in pieces; configuration changes do not alter old transactions.'**
  String get m53SetupPackagingHelp;

  /// M5.3 resumable new-store setup: m53SetupOptionalFeatures
  ///
  /// In en, this message translates to:
  /// **'Additional features can be enabled later in feature settings.'**
  String get m53SetupOptionalFeatures;

  /// M5.3 resumable new-store setup: m53SetupSecurityHidden
  ///
  /// In en, this message translates to:
  /// **'Setup is hidden while the app is inactive.'**
  String get m53SetupSecurityHidden;

  /// M5.3 separate cashier authorization: m53CashierLockSettings
  ///
  /// In en, this message translates to:
  /// **'Optional cashier lock'**
  String get m53CashierLockSettings;

  /// M5.3 separate cashier authorization: m53CashierEnable
  ///
  /// In en, this message translates to:
  /// **'Enable cashier lock'**
  String get m53CashierEnable;

  /// M5.3 separate cashier authorization: m53CashierLockNow
  ///
  /// In en, this message translates to:
  /// **'Lock cashier'**
  String get m53CashierLockNow;

  /// M5.3 separate cashier authorization: m53CashierScreenLock
  ///
  /// In en, this message translates to:
  /// **'Lock cashier when the device screen locks'**
  String get m53CashierScreenLock;

  /// M5.3 separate cashier authorization: m53CashierPinSource
  ///
  /// In en, this message translates to:
  /// **'PIN used to unlock Cashier'**
  String get m53CashierPinSource;

  /// M5.3 separate cashier authorization: m53CashierOwnerReference
  ///
  /// In en, this message translates to:
  /// **'Use Owner/Management PIN'**
  String get m53CashierOwnerReference;

  /// M5.3 separate cashier authorization: m53CashierOwnPin
  ///
  /// In en, this message translates to:
  /// **'Use a separate cashier PIN'**
  String get m53CashierOwnPin;

  /// M5.3 separate cashier authorization: m53CashierPin
  ///
  /// In en, this message translates to:
  /// **'Cashier PIN'**
  String get m53CashierPin;

  /// M5.3 separate cashier authorization: m53CashierNewPin
  ///
  /// In en, this message translates to:
  /// **'New cashier PIN'**
  String get m53CashierNewPin;

  /// M5.3 separate cashier authorization: m53CashierOwnerPin
  ///
  /// In en, this message translates to:
  /// **'Owner/Management PIN'**
  String get m53CashierOwnerPin;

  /// M5.3 separate cashier authorization: m53CashierLocked
  ///
  /// In en, this message translates to:
  /// **'Cashier locked'**
  String get m53CashierLocked;

  /// M5.3 separate cashier authorization: m53CashierUnlock
  ///
  /// In en, this message translates to:
  /// **'Unlock Cashier'**
  String get m53CashierUnlock;

  /// M5.3 separate cashier authorization: m53CashierUnlockHelp
  ///
  /// In en, this message translates to:
  /// **'Enter the cashier PIN. Unlocking Cashier does not grant management access. Your cart and tender draft are retained.'**
  String get m53CashierUnlockHelp;

  /// M5.3 separate cashier authorization: m53CashierOwnerReferenceHelp
  ///
  /// In en, this message translates to:
  /// **'This setting uses the Owner/Management PIN to unlock Cashier only. It does not grant management access or restart the management biometric PIN interval.'**
  String get m53CashierOwnerReferenceHelp;

  /// M5.3 separate cashier authorization: m53CashierPolicyHelp
  ///
  /// In en, this message translates to:
  /// **'Off by default. The owner can choose a separate cashier PIN or reference the management PIN. The Lock cashier shortcut works whenever enabled. The screen option uses Android lock/noninteractive state; permission dialogs, notifications and briefly switching apps do not by themselves lock Cashier. Cart and tender are retained.'**
  String get m53CashierPolicyHelp;

  /// M5.3 separate cashier authorization: m53CashierOwnPinHelp
  ///
  /// In en, this message translates to:
  /// **'A four-digit PIN is required when enabling or switching to a separate cashier PIN. While that PIN is already active, leave both fields empty to retain it. The owner can disable the lock if the cashier PIN is forgotten.'**
  String get m53CashierOwnPinHelp;

  /// M5.3 separate cashier authorization: m53CashierPinRequired
  ///
  /// In en, this message translates to:
  /// **'Set up a four-digit cashier PIN first.'**
  String get m53CashierPinRequired;

  /// M5.3 separate cashier authorization: m53CashierForgotPin
  ///
  /// In en, this message translates to:
  /// **'Forgot cashier PIN? Owner help'**
  String get m53CashierForgotPin;

  /// M5.3 separate cashier authorization: m53CashierUsePin
  ///
  /// In en, this message translates to:
  /// **'Return to cashier PIN'**
  String get m53CashierUsePin;

  /// M5.3 separate cashier authorization: m53CashierOwnerDisableHelp
  ///
  /// In en, this message translates to:
  /// **'Only the owner can disable this lock with the Owner/Management PIN. A Warehouse or cashier PIN does not grant this right. Store data is retained.'**
  String get m53CashierOwnerDisableHelp;

  /// M5.3 separate cashier authorization: m53CashierDisableConsent
  ///
  /// In en, this message translates to:
  /// **'I am the owner and confirm disabling the cashier lock.'**
  String get m53CashierDisableConsent;

  /// M5.3 separate cashier authorization: m53CashierDisable
  ///
  /// In en, this message translates to:
  /// **'Disable cashier lock'**
  String get m53CashierDisable;

  /// M5.3 separate cashier authorization: m53CashierScreenUnavailable
  ///
  /// In en, this message translates to:
  /// **'Automatic screen-lock detection is unavailable right now. Use the Lock cashier shortcut; the manual cashier PIN gate still applies.'**
  String get m53CashierScreenUnavailable;

  /// M5.3 additive tender editor: m53QuickAmountsInvalid
  ///
  /// In en, this message translates to:
  /// **'Quick cash amounts must be positive, unique, and contain 1 to 8 values.'**
  String get m53QuickAmountsInvalid;

  /// M5.3 additive tender editor: m53RemoveDenomination
  ///
  /// In en, this message translates to:
  /// **'Remove one note/coin of this denomination'**
  String get m53RemoveDenomination;

  /// M5.3 additive tender editor: m53EditQuickAmounts
  ///
  /// In en, this message translates to:
  /// **'Edit amounts'**
  String get m53EditQuickAmounts;

  /// M5.3 additive tender editor: m53UnclassifiedTender
  ///
  /// In en, this message translates to:
  /// **'Amount without denomination details'**
  String get m53UnclassifiedTender;

  /// M5.3 additive tender editor: m53TenderCompositionRetained
  ///
  /// In en, this message translates to:
  /// **'Denomination details are retained. Manually editing the amount replaces them with an amount without denomination details.'**
  String get m53TenderCompositionRetained;

  /// M5.3 stable member identity and transactional selection: m53MemberFieldsInvalid
  ///
  /// In en, this message translates to:
  /// **'Enter a member name (up to 200 characters), a phone number up to 128 characters, and an address up to 4096 characters.'**
  String get m53MemberFieldsInvalid;

  /// M5.3 stable member identity and transactional selection: m53MemberPhoneRequired
  ///
  /// In en, this message translates to:
  /// **'A phone number is required for a new member.'**
  String get m53MemberPhoneRequired;

  /// M5.3 stable member identity and transactional selection: m53MemberPhoneUsed
  ///
  /// In en, this message translates to:
  /// **'Another member already uses this number. Select the correct member or ask the owner to correct the profile.'**
  String get m53MemberPhoneUsed;

  /// M5.3 stable member identity and transactional selection: m53MemberRepairRequired
  ///
  /// In en, this message translates to:
  /// **'The owner must complete this member profile before a new credit sale. Existing debts can still be paid.'**
  String get m53MemberRepairRequired;

  /// M5.3 stable member identity and transactional selection: m53MemberNameRequired
  ///
  /// In en, this message translates to:
  /// **'Enter the member name.'**
  String get m53MemberNameRequired;

  /// M5.3 stable member identity and transactional selection: m53Members
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get m53Members;

  /// M5.3 stable member identity and transactional selection: m53MemberName
  ///
  /// In en, this message translates to:
  /// **'Member name'**
  String get m53MemberName;

  /// M5.3 stable member identity and transactional selection: m53MemberPhone
  ///
  /// In en, this message translates to:
  /// **'Member phone number'**
  String get m53MemberPhone;

  /// M5.3 stable member identity and transactional selection: m53MemberAddress
  ///
  /// In en, this message translates to:
  /// **'Address (optional)'**
  String get m53MemberAddress;

  /// M5.3 stable member identity and transactional selection: m53UseMember
  ///
  /// In en, this message translates to:
  /// **'Link to a member'**
  String get m53UseMember;

  /// M5.3 stable member identity and transactional selection: m53MemberVisits
  ///
  /// In en, this message translates to:
  /// **'Purchases'**
  String get m53MemberVisits;

  /// M5.3 stable member identity and transactional selection: m53MemberVisitHelp
  ///
  /// In en, this message translates to:
  /// **'Purchases count completed sales that have not been reversed. Debt repayments do not count as new purchases.'**
  String get m53MemberVisitHelp;

  /// M5.3 stable member identity and transactional selection: m53NoMembers
  ///
  /// In en, this message translates to:
  /// **'No matching members.'**
  String get m53NoMembers;

  /// M5.3 stable member identity and transactional selection: m53ArchivedMembers
  ///
  /// In en, this message translates to:
  /// **'Archived members'**
  String get m53ArchivedMembers;

  /// M5.3 stable member identity and transactional selection: m53ArchiveMember
  ///
  /// In en, this message translates to:
  /// **'Archive member'**
  String get m53ArchiveMember;

  /// M5.3 stable member identity and transactional selection: m53RestoreMember
  ///
  /// In en, this message translates to:
  /// **'Restore member'**
  String get m53RestoreMember;

  /// M5.3 stable member identity and transactional selection: m53MemberSelected
  ///
  /// In en, this message translates to:
  /// **'Selected member'**
  String get m53MemberSelected;

  /// M5.3 stable member identity and transactional selection: m53ChangeMember
  ///
  /// In en, this message translates to:
  /// **'Change member / create new'**
  String get m53ChangeMember;

  /// M5.3 stable member identity and transactional selection: m53MemberSaved
  ///
  /// In en, this message translates to:
  /// **'Member profile saved.'**
  String get m53MemberSaved;

  /// M5.3 stable member identity and transactional selection: m53MemberSearch
  ///
  /// In en, this message translates to:
  /// **'Search name or phone number'**
  String get m53MemberSearch;

  /// M5.3 stable member identity and transactional selection: m53MemberCreate
  ///
  /// In en, this message translates to:
  /// **'Create member'**
  String get m53MemberCreate;

  /// M5.3 stable member identity and transactional selection: m53GuestHelp
  ///
  /// In en, this message translates to:
  /// **'Paid sales may use a guest. Credit sales must select or create a member.'**
  String get m53GuestHelp;

  /// M5.3 stable member identity and transactional selection: m53MemberPhoneHelp
  ///
  /// In en, this message translates to:
  /// **'Use a valid, unique number. Include a country code, such as +62, if it differs from the shop phone region.'**
  String get m53MemberPhoneHelp;

  /// M5.3 stable member identity and transactional selection: m53ArchiveMemberHelp
  ///
  /// In en, this message translates to:
  /// **'Archiving hides the member from new sales. History and debts remain, and existing debts can still be paid. The phone number remains linked to this profile.'**
  String get m53ArchiveMemberHelp;

  /// M5.3 stable member identity and transactional selection: m53Guest
  ///
  /// In en, this message translates to:
  /// **'Guest'**
  String get m53Guest;

  /// M5.3 product search ranking: m53SearchFrequent
  ///
  /// In en, this message translates to:
  /// **'Most frequently sold'**
  String get m53SearchFrequent;

  /// M5.3 product search ranking: m53SearchRelevance
  ///
  /// In en, this message translates to:
  /// **'Most relevant'**
  String get m53SearchRelevance;

  /// M5.3 product search ranking: m53SearchOrder
  ///
  /// In en, this message translates to:
  /// **'Result order'**
  String get m53SearchOrder;

  /// M5.3 product search ranking: m53SearchHelpTitle
  ///
  /// In en, this message translates to:
  /// **'Product search order'**
  String get m53SearchHelpTitle;

  /// M5.3 product search ranking: m53SearchHelp
  ///
  /// In en, this message translates to:
  /// **'Eligible products appear first. An exact code or barcode stays first even when unavailable; unavailable products cannot be added. Most frequently sold counts completed sales containing the product in the last 30 days, then net quantity and search relevance. Cancelled sales are excluded. Multiple units in one sale still count as one sale. Debt repayments are not new sales. Only matching products appear. The snapshot refreshes after a sale/cancellation, when returning to the app, or when the next search is more than 60 seconds later. Use Refresh to update the current results.'**
  String get m53SearchHelp;

  /// M5.3 product search ranking: m53SearchRefresh
  ///
  /// In en, this message translates to:
  /// **'Refresh results'**
  String get m53SearchRefresh;

  /// M5.3 product search ranking: m53SearchMore
  ///
  /// In en, this message translates to:
  /// **'More results'**
  String get m53SearchMore;

  /// M5.3 physical cash declarations and session accounting: m53CashDrawer
  ///
  /// In en, this message translates to:
  /// **'Cash drawer and pieces'**
  String get m53CashDrawer;

  /// M5.3 physical cash declarations and session accounting: m53CashPolicy
  ///
  /// In en, this message translates to:
  /// **'Cash recording policy'**
  String get m53CashPolicy;

  /// M5.3 physical cash declarations and session accounting: m53CashOff
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get m53CashOff;

  /// M5.3 physical cash declarations and session accounting: m53CashNotes
  ///
  /// In en, this message translates to:
  /// **'Cashier notes'**
  String get m53CashNotes;

  /// M5.3 physical cash declarations and session accounting: m53CashAudit
  ///
  /// In en, this message translates to:
  /// **'Owner required audit'**
  String get m53CashAudit;

  /// M5.3 physical cash declarations and session accounting: m53CashAuditHelp
  ///
  /// In en, this message translates to:
  /// **'The owner requires piece counts for cash. Cashiers cannot disable this. Piece counts are cashier declarations, not proof of the physical cash. A difference does not automatically mean misconduct.'**
  String get m53CashAuditHelp;

  /// M5.3 physical cash declarations and session accounting: m53CashNotesHelp
  ///
  /// In en, this message translates to:
  /// **'Open a session to record physical cash voluntarily. Store policy is saved separately. Records remain after closing or a date change.'**
  String get m53CashNotesHelp;

  /// M5.3 physical cash declarations and session accounting: m53CashReasonRequired
  ///
  /// In en, this message translates to:
  /// **'Enter a reason of at most 1,000 characters.'**
  String get m53CashReasonRequired;

  /// M5.3 physical cash declarations and session accounting: m53CashPolicyChanged
  ///
  /// In en, this message translates to:
  /// **'The cash policy changed. Reload and review your choice.'**
  String get m53CashPolicyChanged;

  /// M5.3 physical cash declarations and session accounting: m53CashCloseSessionsFirst
  ///
  /// In en, this message translates to:
  /// **'Close the open cash sessions before changing this policy.'**
  String get m53CashCloseSessionsFirst;

  /// M5.3 physical cash declarations and session accounting: m53CashAuditRequired
  ///
  /// In en, this message translates to:
  /// **'Recording is required by the owner and cannot be disabled by the cashier.'**
  String get m53CashAuditRequired;

  /// M5.3 physical cash declarations and session accounting: m53CashRecordingOff
  ///
  /// In en, this message translates to:
  /// **'Cash recording is off.'**
  String get m53CashRecordingOff;

  /// M5.3 physical cash declarations and session accounting: m53CashSessionChanged
  ///
  /// In en, this message translates to:
  /// **'The cash session, date, or settings changed. Reload and review your entries before trying again.'**
  String get m53CashSessionChanged;

  /// M5.3 physical cash declarations and session accounting: m53CashSessionAlreadyOpen
  ///
  /// In en, this message translates to:
  /// **'A cash session is already open today. Reload to view it.'**
  String get m53CashSessionAlreadyOpen;

  /// M5.3 physical cash declarations and session accounting: m53CashPreviousUnclosed
  ///
  /// In en, this message translates to:
  /// **'A session from another day is still open. Review the warning before opening a new one.'**
  String get m53CashPreviousUnclosed;

  /// M5.3 physical cash declarations and session accounting: m53CashClockChanged
  ///
  /// In en, this message translates to:
  /// **'The device time is earlier than the latest cash record. Check the device time before continuing.'**
  String get m53CashClockChanged;

  /// M5.3 physical cash declarations and session accounting: m53CashOldSession
  ///
  /// In en, this message translates to:
  /// **'This session belongs to an earlier date or settings. A current count cannot be treated as the physical count from that time.'**
  String get m53CashOldSession;

  /// M5.3 physical cash declarations and session accounting: m53CashCountRequired
  ///
  /// In en, this message translates to:
  /// **'Enter the physical piece counts before closing the session.'**
  String get m53CashCountRequired;

  /// M5.3 physical cash declarations and session accounting: m53CashPiecesUnavailable
  ///
  /// In en, this message translates to:
  /// **'The outgoing pieces are not available in the records. Recount the drawer with a reason or correct the piece details, then try again. The balance has not been reduced.'**
  String get m53CashPiecesUnavailable;

  /// M5.3 physical cash declarations and session accounting: m53CashCompositionRequired
  ///
  /// In en, this message translates to:
  /// **'Active recording requires complete cash piece counts. An amount alone or Exact cash is insufficient.'**
  String get m53CashCompositionRequired;

  /// M5.3 physical cash declarations and session accounting: m53CashCompositionMismatch
  ///
  /// In en, this message translates to:
  /// **'The piece total must exactly match the required amount. No automatic rounding is applied.'**
  String get m53CashCompositionMismatch;

  /// M5.3 physical cash declarations and session accounting: m53CashSessionRequired
  ///
  /// In en, this message translates to:
  /// **'Open today’s cash session and review the opening balance before recording cash.'**
  String get m53CashSessionRequired;

  /// M5.3 physical cash declarations and session accounting: m53CashCountInvalid
  ///
  /// In en, this message translates to:
  /// **'Check the piece counts. Use whole numbers from 0 to 1,000,000.'**
  String get m53CashCountInvalid;

  /// M5.3 physical cash declarations and session accounting: m53CashDeclarationHelp
  ///
  /// In en, this message translates to:
  /// **'Enter the number of pieces you observe for each denomination. The + button adds one note or coin. These are declared counts, not sensor readings.'**
  String get m53CashDeclarationHelp;

  /// M5.3 physical cash declarations and session accounting: m53CashRequiredTotal
  ///
  /// In en, this message translates to:
  /// **'Required total'**
  String get m53CashRequiredTotal;

  /// M5.3 physical cash declarations and session accounting: m53CashClearCounts
  ///
  /// In en, this message translates to:
  /// **'Clear counts'**
  String get m53CashClearCounts;

  /// M5.3 physical cash declarations and session accounting: m53CashPieceCount
  ///
  /// In en, this message translates to:
  /// **'Piece count'**
  String get m53CashPieceCount;

  /// M5.3 physical cash declarations and session accounting: m53CashAddPiece
  ///
  /// In en, this message translates to:
  /// **'Add one piece'**
  String get m53CashAddPiece;

  /// M5.3 physical cash declarations and session accounting: m53CashIncoming
  ///
  /// In en, this message translates to:
  /// **'Pieces received'**
  String get m53CashIncoming;

  /// M5.3 physical cash declarations and session accounting: m53CashChangeCounts
  ///
  /// In en, this message translates to:
  /// **'Change pieces'**
  String get m53CashChangeCounts;

  /// M5.3 physical cash declarations and session accounting: m53CashOpeningCounts
  ///
  /// In en, this message translates to:
  /// **'Opening piece count'**
  String get m53CashOpeningCounts;

  /// M5.3 physical cash declarations and session accounting: m53CashObservedCounts
  ///
  /// In en, this message translates to:
  /// **'Current physical count'**
  String get m53CashObservedCounts;

  /// M5.3 physical cash declarations and session accounting: m53CashRefundCounts
  ///
  /// In en, this message translates to:
  /// **'Refund pieces'**
  String get m53CashRefundCounts;

  /// M5.3 physical cash declarations and session accounting: m53CashJournalCounts
  ///
  /// In en, this message translates to:
  /// **'Pieces for this entry'**
  String get m53CashJournalCounts;

  /// M5.3 physical cash declarations and session accounting: m53CashOpeningKnown
  ///
  /// In en, this message translates to:
  /// **'Opening balance counted'**
  String get m53CashOpeningKnown;

  /// M5.3 physical cash declarations and session accounting: m53CashOpeningUnknown
  ///
  /// In en, this message translates to:
  /// **'Opening balance unknown'**
  String get m53CashOpeningUnknown;

  /// M5.3 physical cash declarations and session accounting: m53CashUnknownHelp
  ///
  /// In en, this message translates to:
  /// **'Unknown is different from empty. The expected amount is uncertain. Outgoing cash is limited to pieces already counted or recorded as received. Recount with a reason to correct the records.'**
  String get m53CashUnknownHelp;

  /// M5.3 physical cash declarations and session accounting: m53CashOpenSession
  ///
  /// In en, this message translates to:
  /// **'Open cash session'**
  String get m53CashOpenSession;

  /// M5.3 physical cash declarations and session accounting: m53CashCloseSession
  ///
  /// In en, this message translates to:
  /// **'Close cash session'**
  String get m53CashCloseSession;

  /// M5.3 physical cash declarations and session accounting: m53CashRecount
  ///
  /// In en, this message translates to:
  /// **'Recount and record correction'**
  String get m53CashRecount;

  /// M5.3 physical cash declarations and session accounting: m53CashExpected
  ///
  /// In en, this message translates to:
  /// **'Expected pieces'**
  String get m53CashExpected;

  /// M5.3 physical cash declarations and session accounting: m53CashLowerBound
  ///
  /// In en, this message translates to:
  /// **'Minimum pieces already recorded'**
  String get m53CashLowerBound;

  /// M5.3 physical cash declarations and session accounting: m53CashBalance
  ///
  /// In en, this message translates to:
  /// **'Recorded piece value'**
  String get m53CashBalance;

  /// M5.3 physical cash declarations and session accounting: m53CashSessionDate
  ///
  /// In en, this message translates to:
  /// **'Session date'**
  String get m53CashSessionDate;

  /// M5.3 physical cash declarations and session accounting: m53CashPendingDays
  ///
  /// In en, this message translates to:
  /// **'Other days have unclosed sessions'**
  String get m53CashPendingDays;

  /// M5.3 physical cash declarations and session accounting: m53CashPendingHelp
  ///
  /// In en, this message translates to:
  /// **'You can open today’s session while an earlier session is still open. Review the opening balance because the previous balance is not copied.'**
  String get m53CashPendingHelp;

  /// M5.3 physical cash declarations and session accounting: m53CashAcceptPending
  ///
  /// In en, this message translates to:
  /// **'I understand that another day has an unclosed session'**
  String get m53CashAcceptPending;

  /// M5.3 physical cash declarations and session accounting: m53CashNoSession
  ///
  /// In en, this message translates to:
  /// **'There is no open cash session for today.'**
  String get m53CashNoSession;

  /// M5.3 physical cash declarations and session accounting: m53CashSessionClosed
  ///
  /// In en, this message translates to:
  /// **'This session is closed. Its records and counts remain stored.'**
  String get m53CashSessionClosed;

  /// M5.3 physical cash declarations and session accounting: m53CashCashIn
  ///
  /// In en, this message translates to:
  /// **'Cash in excluding sales'**
  String get m53CashCashIn;

  /// M5.3 physical cash declarations and session accounting: m53CashCashOut
  ///
  /// In en, this message translates to:
  /// **'Cash out'**
  String get m53CashCashOut;

  /// M5.3 physical cash declarations and session accounting: m53CashHandover
  ///
  /// In en, this message translates to:
  /// **'Deposit or cash handover'**
  String get m53CashHandover;

  /// M5.3 physical cash declarations and session accounting: m53CashReason
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get m53CashReason;

  /// M5.3 physical cash declarations and session accounting: m53CashHistory
  ///
  /// In en, this message translates to:
  /// **'Session and journal history'**
  String get m53CashHistory;

  /// M5.3 physical cash declarations and session accounting: m53CashDifference
  ///
  /// In en, this message translates to:
  /// **'Count difference'**
  String get m53CashDifference;

  /// M5.3 physical cash declarations and session accounting: m53CashDifferenceHelp
  ///
  /// In en, this message translates to:
  /// **'A difference compares recorded cash with the declared count. It does not change sales and is not proof of theft.'**
  String get m53CashDifferenceHelp;

  /// M5.3 physical cash declarations and session accounting: m53CashOwnerException
  ///
  /// In en, this message translates to:
  /// **'Close without historical count — owner'**
  String get m53CashOwnerException;

  /// M5.3 physical cash declarations and session accounting: m53CashOwnerExceptionHelp
  ///
  /// In en, this message translates to:
  /// **'Use this when the physical count from an older session is unavailable. The owner PIN and a reason are required. The record is marked unverified, not treated as a zero difference.'**
  String get m53CashOwnerExceptionHelp;

  /// M5.3 physical cash declarations and session accounting: m53CashSourceDrawer
  ///
  /// In en, this message translates to:
  /// **'Cash from/to drawer'**
  String get m53CashSourceDrawer;

  /// M5.3 physical cash declarations and session accounting: m53CashSourceExternal
  ///
  /// In en, this message translates to:
  /// **'Outside drawer / noncash'**
  String get m53CashSourceExternal;

  /// M5.3 physical cash declarations and session accounting: m53CashSourceUnknown
  ///
  /// In en, this message translates to:
  /// **'Legacy payment source unknown'**
  String get m53CashSourceUnknown;

  /// M5.3 physical cash declarations and session accounting: m53CashEditReceived
  ///
  /// In en, this message translates to:
  /// **'Enter or review received pieces'**
  String get m53CashEditReceived;

  /// M5.3 physical cash declarations and session accounting: m53CashCurrentSession
  ///
  /// In en, this message translates to:
  /// **'Cash session used'**
  String get m53CashCurrentSession;

  /// M5.3 physical cash declarations and session accounting: m53CashReviewSession
  ///
  /// In en, this message translates to:
  /// **'Review and use this session'**
  String get m53CashReviewSession;

  /// M5.3 physical cash declarations and session accounting: m53CashMissingDetails
  ///
  /// In en, this message translates to:
  /// **'The piece details are incomplete. The previous amount is retained until you replace it.'**
  String get m53CashMissingDetails;

  /// M5.3 physical cash declarations and session accounting: m53CashPaymentDeclaration
  ///
  /// In en, this message translates to:
  /// **'Payment source and details'**
  String get m53CashPaymentDeclaration;

  /// M5.3 physical cash declarations and session accounting: m53CashRefundPieces
  ///
  /// In en, this message translates to:
  /// **'Refund pieces'**
  String get m53CashRefundPieces;

  /// M5.3 physical cash declarations and session accounting: m53CashDetailsUnknown
  ///
  /// In en, this message translates to:
  /// **'Details or count unknown'**
  String get m53CashDetailsUnknown;

  /// M5.3 physical cash declarations and session accounting: m53CashPublicHistoryHelp
  ///
  /// In en, this message translates to:
  /// **'Cashier notes remain available here. The owner opens audit history from Management.'**
  String get m53CashPublicHistoryHelp;

  /// M5.3 physical cash declarations and session accounting: m53CashClosingCounts
  ///
  /// In en, this message translates to:
  /// **'Physical count at closing'**
  String get m53CashClosingCounts;

  /// M5.3 physical cash declarations and session accounting: m53CashReference
  ///
  /// In en, this message translates to:
  /// **'Reference'**
  String get m53CashReference;

  /// M5.3 physical cash declarations and session accounting: m53CashSaleAudit
  ///
  /// In en, this message translates to:
  /// **'Transaction cash details'**
  String get m53CashSaleAudit;

  /// M5.3 physical cash declarations and session accounting: m53CashApplied
  ///
  /// In en, this message translates to:
  /// **'Applied payment'**
  String get m53CashApplied;

  /// M5.3 physical cash declarations and session accounting: m53CashUnclassified
  ///
  /// In en, this message translates to:
  /// **'Amount without piece details'**
  String get m53CashUnclassified;

  /// M5.3 offline barcode camera and guarded intentional scan: m53CameraScan
  ///
  /// In en, this message translates to:
  /// **'Scan with camera'**
  String get m53CameraScan;

  /// M5.3 offline barcode camera and guarded intentional scan: m53CameraHelp
  ///
  /// In en, this message translates to:
  /// **'Aim one code at the camera. Review the selected text and tap Use code. Tap Scan again for the next item, including the same code. A product barcode cannot prove that a physical item was scanned only once.'**
  String get m53CameraHelp;

  /// M5.3 offline barcode camera and guarded intentional scan: m53CameraUnavailable
  ///
  /// In en, this message translates to:
  /// **'The camera is unavailable or could not open. Use manual search or an external scanner.'**
  String get m53CameraUnavailable;

  /// M5.3 offline barcode camera and guarded intentional scan: m53CameraInvalidCode
  ///
  /// In en, this message translates to:
  /// **'The code is invalid or its format is unsupported. Use manual entry.'**
  String get m53CameraInvalidCode;

  /// M5.3 offline barcode camera and guarded intentional scan: m53CameraPermissionDenied
  ///
  /// In en, this message translates to:
  /// **'Camera permission has not been granted. Manual search and external scanners remain available. You can retry after allowing camera access.'**
  String get m53CameraPermissionDenied;

  /// M5.3 offline barcode camera and guarded intentional scan: m53CameraStoreChanged
  ///
  /// In en, this message translates to:
  /// **'The store data was replaced. Close the scanner and reopen it from the current store.'**
  String get m53CameraStoreChanged;

  /// M5.3 offline barcode camera and guarded intentional scan: m53CameraFeatureOff
  ///
  /// In en, this message translates to:
  /// **'The barcode feature is disabled in store preferences. Manual entry remains available.'**
  String get m53CameraFeatureOff;

  /// M5.3 offline barcode camera and guarded intentional scan: m53CameraLookupFailed
  ///
  /// In en, this message translates to:
  /// **'The code could not be processed. Review the result and try scanning again.'**
  String get m53CameraLookupFailed;

  /// M5.3 offline barcode camera and guarded intentional scan: m53CameraStart
  ///
  /// In en, this message translates to:
  /// **'Start camera'**
  String get m53CameraStart;

  /// M5.3 offline barcode camera and guarded intentional scan: m53CameraScanAgain
  ///
  /// In en, this message translates to:
  /// **'Scan again'**
  String get m53CameraScanAgain;

  /// M5.3 offline barcode camera and guarded intentional scan: m53CameraAim
  ///
  /// In en, this message translates to:
  /// **'Camera active. Aim a code at the scan area.'**
  String get m53CameraAim;

  /// M5.3 offline barcode camera and guarded intentional scan: m53CameraPaused
  ///
  /// In en, this message translates to:
  /// **'Scanning is paused until you start or scan again.'**
  String get m53CameraPaused;

  /// M5.3 offline barcode camera and guarded intentional scan: m53CameraSelectedCode
  ///
  /// In en, this message translates to:
  /// **'Selected code'**
  String get m53CameraSelectedCode;

  /// M5.3 offline barcode camera and guarded intentional scan: m53CameraUseCode
  ///
  /// In en, this message translates to:
  /// **'Use code'**
  String get m53CameraUseCode;

  /// M5.3 offline barcode camera and guarded intentional scan: m53CameraRegisterProduct
  ///
  /// In en, this message translates to:
  /// **'Register product using the form'**
  String get m53CameraRegisterProduct;

  /// M5.3 offline barcode camera and guarded intentional scan: m53CameraManualFallback
  ///
  /// In en, this message translates to:
  /// **'Back to manual entry / external scanner'**
  String get m53CameraManualFallback;

  /// M5.3 offline barcode camera and guarded intentional scan: m53CameraAdded
  ///
  /// In en, this message translates to:
  /// **'One item added to the cart.'**
  String get m53CameraAdded;

  /// M5.3 offline barcode camera and guarded intentional scan: m53CameraProductOpened
  ///
  /// In en, this message translates to:
  /// **'Product details opened. Stock is unchanged.'**
  String get m53CameraProductOpened;

  /// M5.3 offline barcode camera and guarded intentional scan: m53CameraCodeCopied
  ///
  /// In en, this message translates to:
  /// **'The code was filled in the form. The product has not been saved.'**
  String get m53CameraCodeCopied;

  /// M5.3 explicit choice for equivalent UPC-A/EAN13 bars without silent zero removal
  ///
  /// In en, this message translates to:
  /// **'A zero-prefixed EAN-13 and UPC-A can use the same bars. Select the exact code text stored for your product; the app does not silently change it.'**
  String get m53CameraEquivalentCodes;

  /// M5.3 durable bounded receiving draft: m53ReceiptDrafts
  ///
  /// In en, this message translates to:
  /// **'Receiving drafts'**
  String get m53ReceiptDrafts;

  /// M5.3 durable bounded receiving draft: m53ReceiptDraftNew
  ///
  /// In en, this message translates to:
  /// **'New receiving draft'**
  String get m53ReceiptDraftNew;

  /// M5.3 durable bounded receiving draft: m53ReceiptDraft
  ///
  /// In en, this message translates to:
  /// **'Receiving draft'**
  String get m53ReceiptDraft;

  /// M5.3 durable bounded receiving draft: m53ReceiptDraftSaved
  ///
  /// In en, this message translates to:
  /// **'Draft saved. Stock has not changed.'**
  String get m53ReceiptDraftSaved;

  /// M5.3 durable bounded receiving draft: m53ReceiptDraftNoStockYet
  ///
  /// In en, this message translates to:
  /// **'Scanning and editing change only the draft. Stock changes once when the entire document is confirmed. A product barcode does not identify its physical batch.'**
  String get m53ReceiptDraftNoStockYet;

  /// M5.3 durable bounded receiving draft: m53ReceiptDraftPosted
  ///
  /// In en, this message translates to:
  /// **'Receiving confirmed. Stock and history have been recorded.'**
  String get m53ReceiptDraftPosted;

  /// M5.3 durable bounded receiving draft: m53ReceiptDraftChanged
  ///
  /// In en, this message translates to:
  /// **'The draft changed or is closed. Reload and review before continuing.'**
  String get m53ReceiptDraftChanged;

  /// No description provided for @m56ReceiptSupplierLocked.
  ///
  /// In en, this message translates to:
  /// **'The supplier for this draft cannot be changed.'**
  String get m56ReceiptSupplierLocked;

  /// M5.3 durable bounded receiving draft: m53ReceiptDraftLimit
  ///
  /// In en, this message translates to:
  /// **'A draft supports up to 100 lines. Finish or split this document.'**
  String get m53ReceiptDraftLimit;

  /// M5.3 durable bounded receiving draft: m53ReceiptChooseLine
  ///
  /// In en, this message translates to:
  /// **'Choose a receiving line or batch'**
  String get m53ReceiptChooseLine;

  /// M5.3 durable bounded receiving draft: m53ReceiptSeparateLine
  ///
  /// In en, this message translates to:
  /// **'Several lines could receive this code. Create a separate line, then enter the correct quantity and batch?'**
  String get m53ReceiptSeparateLine;

  /// M5.3 durable bounded receiving draft: m53ReceiptDraftEmpty
  ///
  /// In en, this message translates to:
  /// **'Add at least one product before confirming.'**
  String get m53ReceiptDraftEmpty;

  /// M5.3 durable bounded receiving draft: m53ReceiptDraftCode
  ///
  /// In en, this message translates to:
  /// **'Exact barcode or SKU (external scanner supported)'**
  String get m53ReceiptDraftCode;

  /// M5.3 durable bounded receiving draft: m53ReceiptDraftAddCode
  ///
  /// In en, this message translates to:
  /// **'Add 1 base unit'**
  String get m53ReceiptDraftAddCode;

  /// M5.3 durable bounded receiving draft: m53ReceiptDraftScanAdded
  ///
  /// In en, this message translates to:
  /// **'One base unit added to the draft. Stock has not changed.'**
  String get m53ReceiptDraftScanAdded;

  /// M5.3 durable bounded receiving draft: m53ReceiptDraftConfirm
  ///
  /// In en, this message translates to:
  /// **'Confirm receiving'**
  String get m53ReceiptDraftConfirm;

  /// M5.3 durable bounded receiving draft: m53ReceiptDraftConfirmHelp
  ///
  /// In en, this message translates to:
  /// **'Review every quantity, unit, pack size, cost, purchase supplier and expiry. Confirmation posts all lines together; any failed line rolls back the entire posting.'**
  String get m53ReceiptDraftConfirmHelp;

  /// M5.3 durable bounded receiving draft: m53ReceiptDraftReview
  ///
  /// In en, this message translates to:
  /// **'Review current product data'**
  String get m53ReceiptDraftReview;

  /// M5.3 durable bounded receiving draft: m53ReceiptDraftReviewHelp
  ///
  /// In en, this message translates to:
  /// **'Refresh product and stock baselines to their current state. Draft input is retained; review prices, units and quantities before confirming again.'**
  String get m53ReceiptDraftReviewHelp;

  /// M5.3 durable bounded receiving draft: m53ReceiptDraftCancel
  ///
  /// In en, this message translates to:
  /// **'Cancel receiving draft'**
  String get m53ReceiptDraftCancel;

  /// M5.3 durable bounded receiving draft: m53ReceiptDraftCancelHelp
  ///
  /// In en, this message translates to:
  /// **'Close this draft without changing stock? Cancelled drafts are retained as a record and cannot be edited again.'**
  String get m53ReceiptDraftCancelHelp;

  /// M5.3 durable bounded receiving draft: m53ReceiptRegisterUnknown
  ///
  /// In en, this message translates to:
  /// **'This code is not registered. Create a product with opening stock 0, then return to the draft?'**
  String get m53ReceiptRegisterUnknown;

  /// M5.3 durable bounded receiving draft: m53ReceiptNewProductZero
  ///
  /// In en, this message translates to:
  /// **'New products for this draft use opening stock 0. Enter and confirm received quantities in the receiving document.'**
  String get m53ReceiptNewProductZero;

  /// M5.3 durable bounded receiving draft: m53ReceiptDraftExistingCost
  ///
  /// In en, this message translates to:
  /// **'The cost already entered in this draft is shown so editing units or quantity does not erase it.'**
  String get m53ReceiptDraftExistingCost;

  /// M5.3 durable bounded receiving draft: m53ReceiptReverseWholeDocument
  ///
  /// In en, this message translates to:
  /// **'This receipt belongs to a complete document. Open it and review all lines before reversing.'**
  String get m53ReceiptReverseWholeDocument;

  /// M5.3 durable bounded receiving draft: m53ReceiptDraftReversed
  ///
  /// In en, this message translates to:
  /// **'The entire receipt has been reversed; original records are retained.'**
  String get m53ReceiptDraftReversed;

  /// M5.3 durable bounded receiving draft: m53ReceiptDraftReverse
  ///
  /// In en, this message translates to:
  /// **'Reverse this entire receipt'**
  String get m53ReceiptDraftReverse;

  /// M5.3 durable bounded receiving draft: m53ReceiptDraftReverseHelp
  ///
  /// In en, this message translates to:
  /// **'This reverses every line in the document, not just one product. It is allowed only when no later stock or cost mutation depends on it. Original history is retained.'**
  String get m53ReceiptDraftReverseHelp;

  /// M5.3 durable bounded receiving draft: m53ReceiptDraftCancelled
  ///
  /// In en, this message translates to:
  /// **'Draft cancelled without posting stock.'**
  String get m53ReceiptDraftCancelled;

  /// M5.3 durable bounded receiving draft: m53ReceiptStatusPosted
  ///
  /// In en, this message translates to:
  /// **'Confirmed'**
  String get m53ReceiptStatusPosted;

  /// M5.3 durable bounded receiving draft: m53ReceiptStatusCancelled
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get m53ReceiptStatusCancelled;

  /// M5.3 durable bounded receiving draft: m53ReceiptDraftHelp
  ///
  /// In en, this message translates to:
  /// **'Using this draft'**
  String get m53ReceiptDraftHelp;

  /// Stocktake message: Stocktake sessions
  ///
  /// In en, this message translates to:
  /// **'Stocktake sessions'**
  String get m53Stocktakes;

  /// Stocktake message: Stocktake
  ///
  /// In en, this message translates to:
  /// **'Stocktake'**
  String get m53Stocktake;

  /// Stocktake message: Create stocktake draft
  ///
  /// In en, this message translates to:
  /// **'Create stocktake draft'**
  String get m53StocktakeNew;

  /// Stocktake message: Saved draft · stock unchanged
  ///
  /// In en, this message translates to:
  /// **'Saved draft · stock unchanged'**
  String get m53StocktakeDraft;

  /// Stocktake message: Completed stocktake · snapshot saved
  ///
  /// In en, this message translates to:
  /// **'Stock count saved'**
  String get m53StocktakePosted;

  /// Stocktake message: System stock at baseline
  ///
  /// In en, this message translates to:
  /// **'System stock at baseline'**
  String get m53StocktakeSystem;

  /// Stocktake message: Counted physical quantity
  ///
  /// In en, this message translates to:
  /// **'Counted physical quantity'**
  String get m53StocktakePhysical;

  /// Stocktake message: Physical difference
  ///
  /// In en, this message translates to:
  /// **'Physical difference'**
  String get m53StocktakeDifference;

  /// Stocktake message: Not yet counted
  ///
  /// In en, this message translates to:
  /// **'Not yet counted'**
  String get m53StocktakeUncounted;

  /// Stocktake message: Edit physical count
  ///
  /// In en, this message translates to:
  /// **'Edit physical count'**
  String get m53StocktakeEdit;

  /// Stocktake message: Observed expiry date
  ///
  /// In en, this message translates to:
  /// **'Observed expiry date'**
  String get m53StocktakeExpiry;

  /// Stocktake message: Blank means not yet counted. Enter 0 only after checking that the stock is absent.
  ///
  /// In en, this message translates to:
  /// **'Blank means not yet counted. Enter 0 only after checking that the stock is absent.'**
  String get m53StocktakeZeroHelp;

  /// Stocktake message: Scan +1 base unit
  ///
  /// In en, this message translates to:
  /// **'Scan +1 base unit'**
  String get m53StocktakeScan;

  /// Stocktake message: Draft count increased by 1 base unit.
  ///
  /// In en, this message translates to:
  /// **'Draft count increased by 1 base unit.'**
  String get m53StocktakeScanAdded;

  /// Stocktake message: Include without counting
  ///
  /// In en, this message translates to:
  /// **'Include without counting'**
  String get m53StocktakeInclude;

  /// Stocktake message: Undo last count
  ///
  /// In en, this message translates to:
  /// **'Undo last count'**
  String get m53StocktakeUndo;

  /// Stocktake message: +1 base unit
  ///
  /// In en, this message translates to:
  /// **'+1 base unit'**
  String get m53StocktakePlus;

  /// Stocktake message: −1 base unit
  ///
  /// In en, this message translates to:
  /// **'−1 base unit'**
  String get m53StocktakeMinus;

  /// Stocktake message: Set physical count to 0
  ///
  /// In en, this message translates to:
  /// **'Set physical count to 0'**
  String get m53StocktakeZero;

  /// Stocktake message: Reset to not counted
  ///
  /// In en, this message translates to:
  /// **'Reset to not counted'**
  String get m53StocktakeReset;

  /// Stocktake message: Counting guide
  ///
  /// In en, this message translates to:
  /// **'Counting guide'**
  String get m53StocktakeHelp;

  /// Stocktake message: Drafts are saved without changing stock. A barcode identifies a product type, not each unique piece: the same piece can be counted twice. Choose the physical batch when several exist. Not counted is not 0. After a sale, receipt, product or time zone change, review and recount before finalization. Differences may arise from counting errors, unrecorded transactions, damage or other causes; they are not evidence of theft.
  ///
  /// In en, this message translates to:
  /// **'Drafts are saved without changing stock. A barcode identifies a product type, not each unique piece: the same piece can be counted twice. Choose the physical batch when several exist. Not counted is not 0. After a sale, receipt, product or time zone change, review and recount before finalization. Differences may arise from counting errors, unrecorded transactions, damage or other causes; they are not evidence of theft.'**
  String get m53StocktakeHelpBody;

  /// Stocktake message: Choose the correct batch using physical evidence. Quantities here are in base units. Found units retain the observed expiry date, including past dates; costing remains the product moving average.
  ///
  /// In en, this message translates to:
  /// **'Choose the correct batch using physical evidence. Quantities here are in base units. Found units retain the observed expiry date, including past dates; costing remains the product moving average.'**
  String get m53StocktakeBatchHelp;

  /// Stocktake message: Batch observations
  ///
  /// In en, this message translates to:
  /// **'Batch observations'**
  String get m53StocktakeBatches;

  /// Stocktake message: Several batches exist. Choose the physical batch for +1; this scan has not increased the count.
  ///
  /// In en, this message translates to:
  /// **'Several batches exist. Choose the physical batch for +1; this scan has not increased the count.'**
  String get m53StocktakeBatchChoice;

  /// Stocktake message: Add a found physical batch
  ///
  /// In en, this message translates to:
  /// **'Add a found physical batch'**
  String get m53StocktakeNewBatch;

  /// Stocktake message: Capture new baseline and recount
  ///
  /// In en, this message translates to:
  /// **'Capture new baseline and recount'**
  String get m53StocktakeRecount;

  /// Stocktake message: This product’s counts, entered value and undo will be cleared. Stock and batch baselines will be captured again from current data. Count the physical stock again. Stock is unchanged.
  ///
  /// In en, this message translates to:
  /// **'This product’s counts, entered value and undo will be cleared. Stock and batch baselines will be captured again from current data. Count the physical stock again. Stock is unchanged.'**
  String get m53StocktakeRecountHelp;

  /// Stocktake message: Remove product from this draft
  ///
  /// In en, this message translates to:
  /// **'Remove product from this draft'**
  String get m53StocktakeRemove;

  /// Stocktake message: Total value of all found stock
  ///
  /// In en, this message translates to:
  /// **'Total value of all found stock'**
  String get m53StocktakeValue;

  /// Stocktake message: System stock started at 0, so no previous average exists. Enter the TOTAL value for the full counted quantity, not a price per piece or pack. Blank means unknown and is allowed only when purchase cost is optional. Zero requires free-cost confirmation. Review the value again if the count changes. This is not a new purchase or supplier debt.
  ///
  /// In en, this message translates to:
  /// **'System stock started at 0, so no previous average exists. Enter the TOTAL value for the full counted quantity, not a price per piece or pack. Blank means unknown and is allowed only when purchase cost is optional. Zero requires free-cost confirmation. Review the value again if the count changes. This is not a new purchase or supplier debt.'**
  String get m53StocktakeValueHelp;

  /// Stocktake message: Estimated value difference
  ///
  /// In en, this message translates to:
  /// **'Estimated value difference'**
  String get m53StocktakeValueDifference;

  /// Stocktake message: Review and finalize stocktake
  ///
  /// In en, this message translates to:
  /// **'Review and finalize stocktake'**
  String get m53StocktakeFinalize;

  /// Stocktake message: Check every product’s baseline, physical count and difference. Stock, batches, value and history update atomically only if the baseline still matches. Results and reason become permanent snapshots. A shortage is not evidence of theft.
  ///
  /// In en, this message translates to:
  /// **'Check every product’s baseline, physical count and difference. Stock, batches, value and history update atomically only if the baseline still matches. Results and reason become permanent snapshots. A shortage is not evidence of theft.'**
  String get m53StocktakeFinalizeHelp;

  /// Stocktake message: Cancel stocktake draft
  ///
  /// In en, this message translates to:
  /// **'Cancel stocktake draft'**
  String get m53StocktakeCancel;

  /// Stocktake message: Keep the session as cancelled. Stock is unchanged and previous input remains in the cancelled draft.
  ///
  /// In en, this message translates to:
  /// **'Keep the session as cancelled. Stock is unchanged and previous input remains in the cancelled draft.'**
  String get m53StocktakeCancelHelp;

  /// Stocktake message: No products yet. Scan a code or include a product without entering a count.
  ///
  /// In en, this message translates to:
  /// **'No products yet. Scan a code or include a product without entering a count.'**
  String get m53StocktakeEmpty;

  /// Stocktake message: Product is not registered. Register it with initial stock 0, then include it in the draft and count its physical stock.
  ///
  /// In en, this message translates to:
  /// **'Product is not registered. Register it with initial stock 0, then include it in the draft and count its physical stock.'**
  String get m53StocktakeRegister;

  /// Stocktake message: The stocktake draft or page changed. Reload and review your input before retrying.
  ///
  /// In en, this message translates to:
  /// **'The stocktake draft or page changed. Reload and review your input before retrying.'**
  String get m53StocktakeChanged;

  /// Stocktake message: Stock, product, batches or time zone changed since the baseline. Open the affected product, capture a new baseline and recount. Old input stays saved until you choose to recount.
  ///
  /// In en, this message translates to:
  /// **'Stock, product, batches or time zone changed since the baseline. Open the affected product, capture a new baseline and recount. Old input stays saved until you choose to recount.'**
  String get m53StocktakeConflict;

  /// Stocktake message: Explicitly count every batch before finalizing. Not counted is not 0.
  ///
  /// In en, this message translates to:
  /// **'Explicitly count every batch before finalizing. Not counted is not 0.'**
  String get m53StocktakeIncomplete;

  /// Stocktake message: A draft supports up to 100 products. Continue remaining products in another session.
  ///
  /// In en, this message translates to:
  /// **'A draft supports up to 100 products. Continue remaining products in another session.'**
  String get m53StocktakeLineLimit;

  /// Stocktake message: This product is untracked; sentinel 999 is not physical stock. Use the tracking activation flow if needed.
  ///
  /// In en, this message translates to:
  /// **'This product is untracked; sentinel 999 is not physical stock. Use the tracking activation flow if needed.'**
  String get m53StocktakeUntracked;

  /// Stocktake message: A baseline batch date cannot be changed by a count. Add a found physical batch if its date differs.
  ///
  /// In en, this message translates to:
  /// **'A baseline batch date cannot be changed by a count. Add a found physical batch if its date differs.'**
  String get m53StocktakeFrozenBatch;

  /// Stocktake message: No count can be undone. Up to the last 50 count changes are retained.
  ///
  /// In en, this message translates to:
  /// **'No count can be undone. Up to the last 50 count changes are retained.'**
  String get m53StocktakeNothingUndo;

  /// Stocktake message: Enter the total value of found stock because purchase cost is enabled.
  ///
  /// In en, this message translates to:
  /// **'Enter the total value of found stock because purchase cost is enabled.'**
  String get m53StocktakeValueRequired;

  /// Stocktake message: The physical quantity changed after valuation. Review and save the total value for the current count.
  ///
  /// In en, this message translates to:
  /// **'The physical quantity changed after valuation. Review and save the total value for the current count.'**
  String get m53StocktakeValueReview;

  /// Stocktake message: This total value applies only when system stock started at 0, every batch is counted and physical quantity is positive.
  ///
  /// In en, this message translates to:
  /// **'This total value applies only when system stock started at 0, every batch is counted and physical quantity is positive.'**
  String get m53StocktakeValueScope;

  /// Stocktake message: Review count or value
  ///
  /// In en, this message translates to:
  /// **'Review count or value'**
  String get m53StocktakeReviewLine;

  /// Supplier terms: Supplier payment terms
  ///
  /// In en, this message translates to:
  /// **'Supplier payment terms'**
  String get m53SupplierTerms;

  /// Supplier terms: Supplier allows payment on credit
  ///
  /// In en, this message translates to:
  /// **'Supplier allows payment on credit'**
  String get m53SupplierAllowsCredit;

  /// Supplier terms: This records the agreement at the store, not automatic supplier approval. It defaults to off. Turning it off only blocks new credit invoices; it does not erase existing debts or payments. Historical receipts are not automatically treated as paid or owed.
  ///
  /// In en, this message translates to:
  /// **'This records the agreement at the store, not automatic supplier approval. It defaults to off. Turning it off only blocks new credit invoices; it does not erase existing debts or payments. Historical receipts are not automatically treated as paid or owed.'**
  String get m53SupplierTermsHelp;

  /// Supplier terms: Warehouse can view these terms. Only the owner can change them.
  ///
  /// In en, this message translates to:
  /// **'Warehouse can view these terms. Only the owner can change them.'**
  String get m53SupplierTermsReadOnly;

  /// Supplier terms: Supplier terms changed. Reload and review your choice before saving.
  ///
  /// In en, this message translates to:
  /// **'Supplier terms changed. Reload and review your choice before saving.'**
  String get m53SupplierTermsChanged;

  /// Supplier terms: Supplier not found. Reload the supplier list.
  ///
  /// In en, this message translates to:
  /// **'Supplier not found. Reload the supplier list.'**
  String get m53SupplierMissing;

  /// Supplier finance: Check the invoice or payment fields.
  ///
  /// In en, this message translates to:
  /// **'Check the invoice or payment fields.'**
  String get m53SupplierInputInvalid;

  /// Supplier finance: Access changed while saving. Unlock and review the result before retrying.
  ///
  /// In en, this message translates to:
  /// **'Access changed while saving. Unlock and review the result before retrying.'**
  String get m53SupplierAccessChanged;

  /// Supplier finance: Invoice not found.
  ///
  /// In en, this message translates to:
  /// **'Invoice not found.'**
  String get m53SupplierInvoiceMissing;

  /// Supplier finance: The invoice or list changed. Reload and review before continuing.
  ///
  /// In en, this message translates to:
  /// **'The invoice or list changed. Reload and review before continuing.'**
  String get m53SupplierInvoiceChanged;

  /// Supplier finance: Receipt not found or contains no items.
  ///
  /// In en, this message translates to:
  /// **'Receipt not found or contains no items.'**
  String get m53SupplierReceiptMissing;

  /// Supplier finance: This document is not a purchase receipt eligible for invoicing.
  ///
  /// In en, this message translates to:
  /// **'This document is not a purchase receipt eligible for invoicing.'**
  String get m53SupplierReceiptNotPurchase;

  /// Supplier finance: Supplier must match the receiving document.
  ///
  /// In en, this message translates to:
  /// **'Supplier must match the receiving document.'**
  String get m53SupplierInvoiceSourceMismatch;

  /// Supplier finance: Choose a supplier on the document before creating an invoice.
  ///
  /// In en, this message translates to:
  /// **'Choose a supplier on the document before creating an invoice.'**
  String get m53SupplierInvoiceNeedsSupplier;

  /// Supplier finance: Supplier is archived. Reactivate it before creating a new invoice.
  ///
  /// In en, this message translates to:
  /// **'Supplier is archived. Reactivate it before creating a new invoice.'**
  String get m53SupplierArchived;

  /// Supplier finance: This supplier does not allow credit yet. The owner can update supplier terms.
  ///
  /// In en, this message translates to:
  /// **'This supplier does not allow credit yet. The owner can update supplier terms.'**
  String get m53SupplierCreditNotAllowed;

  /// Supplier finance: Credit requires a due date on or after the invoice date.
  ///
  /// In en, this message translates to:
  /// **'Credit requires a due date on or after the invoice date.'**
  String get m53SupplierDueInvalid;

  /// Supplier finance: Complete the costs of all receiving lines to create an invoice. The owner can separately reconcile a historical total if old costs are incomplete.
  ///
  /// In en, this message translates to:
  /// **'Complete the costs of all receiving lines to create an invoice. The owner can separately reconcile a historical total if old costs are incomplete.'**
  String get m53SupplierInvoiceCostUnknown;

  /// Supplier finance: The source total is finer than one minor currency unit. Review document costs; debt cannot be silently rounded.
  ///
  /// In en, this message translates to:
  /// **'The source total is finer than one minor currency unit. Review document costs; debt cannot be silently rounded.'**
  String get m53SupplierInvoicePrecision;

  /// Supplier finance: Amount must be positive, within the remaining balance, with matching cash details.
  ///
  /// In en, this message translates to:
  /// **'Amount must be positive, within the remaining balance, with matching cash details.'**
  String get m53SupplierPaymentInvalid;

  /// Supplier finance: This receipt already has an active invoice. Open that invoice.
  ///
  /// In en, this message translates to:
  /// **'This receipt already has an active invoice. Open that invoice.'**
  String get m53SupplierInvoiceExists;

  /// Supplier finance: Payment date cannot be in the future.
  ///
  /// In en, this message translates to:
  /// **'Payment date cannot be in the future.'**
  String get m53SupplierPaymentDateInvalid;

  /// Supplier finance: Payment not found.
  ///
  /// In en, this message translates to:
  /// **'Payment not found.'**
  String get m53SupplierPaymentMissing;

  /// Supplier finance: This payment has already been reversed.
  ///
  /// In en, this message translates to:
  /// **'This payment has already been reversed.'**
  String get m53SupplierPaymentReversed;

  /// Supplier finance: Record the cash actually returned to the drawer, with exact pieces and an active cash session.
  ///
  /// In en, this message translates to:
  /// **'Record the cash actually returned to the drawer, with exact pieces and an active cash session.'**
  String get m53SupplierCashReturnRequired;

  /// Supplier finance: Reverse effective payments or credits before voiding the invoice.
  ///
  /// In en, this message translates to:
  /// **'Reverse effective payments or credits before voiding the invoice.'**
  String get m53SupplierInvoiceDependencies;

  /// Supplier finance: The owner must void the linked invoice before reversing the receipt.
  ///
  /// In en, this message translates to:
  /// **'The owner must void the linked invoice before reversing the receipt.'**
  String get m53SupplierInvoiceBlocksReceiptReversal;

  /// Supplier finance: The archive contains inconsistent supplier invoice, payment or cash relationships.
  ///
  /// In en, this message translates to:
  /// **'The archive contains inconsistent supplier invoice, payment or cash relationships.'**
  String get backupSupplierFinanceInvalid;

  /// Supplier finance: Cash pieces paid from drawer
  ///
  /// In en, this message translates to:
  /// **'Cash pieces paid from drawer'**
  String get m53SupplierCashOut;

  /// Supplier finance: Confirm payment already made for this single invoice. The app does not execute transfers.
  ///
  /// In en, this message translates to:
  /// **'Confirm payment already made for this single invoice. The app does not execute transfers.'**
  String get m53SupplierPaymentConfirm;

  /// Supplier finance: From cash drawer
  ///
  /// In en, this message translates to:
  /// **'From cash drawer'**
  String get m53SupplierSourcedrawer;

  /// Supplier finance: Transfer / bank
  ///
  /// In en, this message translates to:
  /// **'Transfer / bank'**
  String get m53SupplierSourcebank;

  /// Supplier finance: Owner funds
  ///
  /// In en, this message translates to:
  /// **'Owner funds'**
  String get m53SupplierSourceownerFunds;

  /// Supplier finance: Record payment
  ///
  /// In en, this message translates to:
  /// **'Record payment'**
  String get m53SupplierPay;

  /// Supplier finance: Record an actual payment for one invoice. Transfers do not change drawer balance. When cash tracking is active, drawer payments require a session and outgoing pieces.
  ///
  /// In en, this message translates to:
  /// **'Record an actual payment for one invoice. Transfers do not change drawer balance. When cash tracking is active, drawer payments require a session and outgoing pieces.'**
  String get m53SupplierPaymentHelp;

  /// Supplier finance: Fill remaining balance
  ///
  /// In en, this message translates to:
  /// **'Fill remaining balance'**
  String get m53SupplierPayRemaining;

  /// Supplier finance: Payment date
  ///
  /// In en, this message translates to:
  /// **'Payment date'**
  String get m53SupplierPaymentDate;

  /// Supplier finance: Payment source
  ///
  /// In en, this message translates to:
  /// **'Payment source'**
  String get m53SupplierPaymentSource;

  /// Supplier finance: Payment reference (optional)
  ///
  /// In en, this message translates to:
  /// **'Payment reference (optional)'**
  String get m53SupplierPaymentReference;

  /// Supplier finance: Payment note (optional)
  ///
  /// In en, this message translates to:
  /// **'Payment note (optional)'**
  String get m53SupplierPaymentNote;

  /// Supplier finance: Initial payment confirmed by owner
  ///
  /// In en, this message translates to:
  /// **'Initial payment confirmed by owner'**
  String get m53SupplierInitialActual;

  /// Supplier finance: Save an invoice from this document? Existing stock is not received again. For a new draft, receipt and invoice are posted together.
  ///
  /// In en, this message translates to:
  /// **'Save an invoice from this document? Existing stock is not received again. For a new draft, receipt and invoice are posted together.'**
  String get m53SupplierInvoiceConfirm;

  /// Supplier finance: Create / reconcile invoice
  ///
  /// In en, this message translates to:
  /// **'Create / reconcile invoice'**
  String get m53SupplierInvoiceNew;

  /// Supplier finance: Invoicing is optional. Its value follows document costs. Cash terms alone do not prove payment; only actual payments reduce the balance.
  ///
  /// In en, this message translates to:
  /// **'Invoicing is optional. Its value follows document costs. Cash terms alone do not prove payment; only actual payments reduce the balance.'**
  String get m53SupplierInvoiceHelp;

  /// Supplier finance: The historical document has no supplier or incomplete item costs. Only the owner can confirm the supplier, financial total and reconciliation reason. This does not complete HPP or guess per-item cost allocations.
  ///
  /// In en, this message translates to:
  /// **'The historical document has no supplier or incomplete item costs. Only the owner can confirm the supplier, financial total and reconciliation reason. This does not complete HPP or guess per-item cost allocations.'**
  String get m53SupplierHistoricalHelp;

  /// Supplier finance: Invoice number (optional)
  ///
  /// In en, this message translates to:
  /// **'Invoice number (optional)'**
  String get m53SupplierInvoiceNumber;

  /// Supplier finance: Invoice date
  ///
  /// In en, this message translates to:
  /// **'Invoice date'**
  String get m53SupplierInvoiceDate;

  /// Supplier finance: Payment terms
  ///
  /// In en, this message translates to:
  /// **'Payment terms'**
  String get m53SupplierInvoiceTerms;

  /// Supplier finance: Cash / paid in full
  ///
  /// In en, this message translates to:
  /// **'Cash / paid in full'**
  String get m53SupplierTermsCash;

  /// Supplier finance: Credit / partial payment
  ///
  /// In en, this message translates to:
  /// **'Credit / partial payment'**
  String get m53SupplierTermsCredit;

  /// Supplier finance: Due date
  ///
  /// In en, this message translates to:
  /// **'Due date'**
  String get m53SupplierDue;

  /// Supplier finance: Reported paid amount (optional)
  ///
  /// In en, this message translates to:
  /// **'Reported paid amount (optional)'**
  String get m53SupplierReportedInitial;

  /// Supplier finance: This reported amount is not an actual payment and does not reduce debt. The owner must separately confirm an actual payment.
  ///
  /// In en, this message translates to:
  /// **'This reported amount is not an actual payment and does not reduce debt. The owner must separately confirm an actual payment.'**
  String get m53SupplierReportedHelp;

  /// Supplier finance: Costs are shown for invoicing even when purchase prices are hidden. Tap a line to complete costs.
  ///
  /// In en, this message translates to:
  /// **'Costs are shown for invoicing even when purchase prices are hidden. Tap a line to complete costs.'**
  String get m53SupplierBillingCostsHelp;

  /// Supplier finance: Confirm receipt + invoice (optional)
  ///
  /// In en, this message translates to:
  /// **'Confirm receipt + invoice (optional)'**
  String get m53SupplierReceiveInvoice;

  /// Supplier finance: Supplier invoices
  ///
  /// In en, this message translates to:
  /// **'Supplier invoices'**
  String get m53SupplierInvoices;

  /// Supplier finance: Unreconciled receipts
  ///
  /// In en, this message translates to:
  /// **'Unreconciled receipts'**
  String get m53SupplierUnreconciled;

  /// Supplier finance: All invoices
  ///
  /// In en, this message translates to:
  /// **'All invoices'**
  String get m53SupplierFilterall;

  /// Supplier finance: Open balance
  ///
  /// In en, this message translates to:
  /// **'Open balance'**
  String get m53SupplierFilteropen;

  /// Supplier finance: Paid
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get m53SupplierFilterpaid;

  /// Supplier finance: Overdue
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get m53SupplierFilteroverdue;

  /// Supplier finance: Unpaid
  ///
  /// In en, this message translates to:
  /// **'Unpaid'**
  String get m53SupplierStatusunpaid;

  /// Supplier finance: Partly paid
  ///
  /// In en, this message translates to:
  /// **'Partly paid'**
  String get m53SupplierStatuspartial;

  /// Supplier finance: Paid
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get m53SupplierStatuspaid;

  /// Supplier finance: Voided
  ///
  /// In en, this message translates to:
  /// **'Voided'**
  String get m53SupplierStatusvoided;

  /// Supplier finance: Next page
  ///
  /// In en, this message translates to:
  /// **'Next page'**
  String get m53SupplierNext;

  /// Supplier finance: Back to first page
  ///
  /// In en, this message translates to:
  /// **'Back to first page'**
  String get m53SupplierFirst;

  /// Supplier finance: No documents match this filter.
  ///
  /// In en, this message translates to:
  /// **'No documents match this filter.'**
  String get m53SupplierEmpty;

  /// Supplier finance: Effective payments
  ///
  /// In en, this message translates to:
  /// **'Effective payments'**
  String get m53SupplierPaid;

  /// Supplier finance: Applied credit
  ///
  /// In en, this message translates to:
  /// **'Applied credit'**
  String get m53SupplierCredit;

  /// Supplier finance: Remaining balance
  ///
  /// In en, this message translates to:
  /// **'Remaining balance'**
  String get m53SupplierRemaining;

  /// Supplier finance: Due today
  ///
  /// In en, this message translates to:
  /// **'Due today'**
  String get m53SupplierDueToday;

  /// Supplier finance: Not due yet
  ///
  /// In en, this message translates to:
  /// **'Not due yet'**
  String get m53SupplierNotDue;

  /// Supplier finance: Past due
  ///
  /// In en, this message translates to:
  /// **'Past due'**
  String get m53SupplierOverdue;

  /// Supplier finance: Void invoice
  ///
  /// In en, this message translates to:
  /// **'Cancel invoice'**
  String get m53SupplierInvoiceVoid;

  /// Supplier finance: Amend due date with reason
  ///
  /// In en, this message translates to:
  /// **'Amend due date with reason'**
  String get m53SupplierAmendDue;

  /// Supplier finance: Payment history
  ///
  /// In en, this message translates to:
  /// **'Payment history'**
  String get m53SupplierPayments;

  /// Supplier finance: Reverse payment
  ///
  /// In en, this message translates to:
  /// **'Cancel supplier payment'**
  String get m53SupplierReversePayment;

  /// Supplier finance: Payment reversed
  ///
  /// In en, this message translates to:
  /// **'Payment reversed'**
  String get m53SupplierPaymentReversedLabel;

  /// Supplier finance: Cash pieces actually returned
  ///
  /// In en, this message translates to:
  /// **'Cash pieces actually returned'**
  String get m53SupplierCashReturned;

  /// Supplier finance: Corrections append a new trace. Enter a reason before voiding, reversing payment or changing the due date.
  ///
  /// In en, this message translates to:
  /// **'Corrections append a new trace. Enter a reason before voiding, reversing payment or changing the due date.'**
  String get m53SupplierCorrectionHelp;

  /// Supplier finance: Retry the same payment
  ///
  /// In en, this message translates to:
  /// **'Retry the same payment'**
  String get m53SupplierRetryPayment;

  /// Supplier finance: Discard pending payment input
  ///
  /// In en, this message translates to:
  /// **'Discard pending payment input'**
  String get m53SupplierCancelPendingPayment;

  /// Supplier finance: Source document items
  ///
  /// In en, this message translates to:
  /// **'Source document items'**
  String get m53SupplierItems;

  /// Supplier finance: All active invoices for this supplier, current balance; effective payments net of reversals. Unreconciled receipts are separate.
  ///
  /// In en, this message translates to:
  /// **'All active invoices for this supplier, current balance; effective payments net of reversals. Unreconciled receipts are separate.'**
  String get m53SupplierSummaryScope;

  /// Supplier finance: Gross invoiced purchases
  ///
  /// In en, this message translates to:
  /// **'Gross invoiced purchases'**
  String get m53SupplierPurchases;

  /// Supplier return: The source receipt, item or batch cannot be traced for this return. Do not guess a batch; review the source document.
  ///
  /// In en, this message translates to:
  /// **'The source receipt, item or batch cannot be traced for this return. Do not guess a batch; review the source document.'**
  String get m53ReturnSourceUnavailable;

  /// Supplier return: The historical document has no supplier. The owner must explicitly reconcile its supplier before a return can be created.
  ///
  /// In en, this message translates to:
  /// **'The historical document has no supplier. The owner must explicitly reconcile its supplier before a return can be created.'**
  String get m53ReturnSupplierRequired;

  /// Supplier return: Quantity must be positive and within the source quantity still eligible for return.
  ///
  /// In en, this message translates to:
  /// **'Quantity must be positive and within the source quantity still eligible for return.'**
  String get m53ReturnQuantityInvalid;

  /// Supplier return: The source batch has insufficient physical stock for this return.
  ///
  /// In en, this message translates to:
  /// **'The source batch has insufficient physical stock for this return.'**
  String get m53ReturnStockUnavailable;

  /// Supplier return: The return draft, document or list changed. Reload and review before continuing.
  ///
  /// In en, this message translates to:
  /// **'The return draft, document or list changed. Reload and review before continuing.'**
  String get m53ReturnChanged;

  /// Supplier return: A return document is limited to 100 lines. Create another document for additional items.
  ///
  /// In en, this message translates to:
  /// **'A return document is limited to 100 lines. Create another document for additional items.'**
  String get m53ReturnLimit;

  /// Supplier return: This source item is already in the draft. Tap its line to change the quantity.
  ///
  /// In en, this message translates to:
  /// **'This source item is already in the draft. Tap its line to change the quantity.'**
  String get m53ReturnLineExists;

  /// Supplier return: Add at least one item from the source receipt.
  ///
  /// In en, this message translates to:
  /// **'Add at least one item from the source receipt.'**
  String get m53ReturnEmpty;

  /// Supplier return: Stock or product data changed since the line was selected. Review the quantity and balance before confirming; stock is not overwritten.
  ///
  /// In en, this message translates to:
  /// **'Stock or product data changed since the line was selected. Review the quantity and balance before confirming; stock is not overwritten.'**
  String get m53ReturnConflict;

  /// Supplier return: This return document has already been reversed.
  ///
  /// In en, this message translates to:
  /// **'This return document has already been reversed.'**
  String get m53ReturnAlreadyReversed;

  /// Supplier return: This return has approved supplier credit. The owner must resolve credit reversal and its allocations first.
  ///
  /// In en, this message translates to:
  /// **'This return has approved supplier credit. The owner must resolve credit reversal and its allocations first.'**
  String get m53ReturnCreditDependency;

  /// Supplier return: Stock or batch changes occurred after this return. An exact reversal is unavailable; review the history and goods.
  ///
  /// In en, this message translates to:
  /// **'Stock or batch changes occurred after this return. An exact reversal is unavailable; review the history and goods.'**
  String get m53ReturnReversalDependency;

  /// Supplier return: This receipt has an active physical return. Resolve a valid return reversal before reversing the receipt.
  ///
  /// In en, this message translates to:
  /// **'This receipt has an active physical return. Resolve a valid return reversal before reversing the receipt.'**
  String get m53ReturnBlocksReceiptReversal;

  /// Supplier return: The archive contains inconsistent supplier return sources, batches, values or event order.
  ///
  /// In en, this message translates to:
  /// **'The archive contains inconsistent supplier return sources, batches, values or event order.'**
  String get backupSupplierReturnsInvalid;

  /// Supplier return: Return to supplier
  ///
  /// In en, this message translates to:
  /// **'Return to supplier'**
  String get m53SupplierReturn;

  /// Supplier return: Supplier returns
  ///
  /// In en, this message translates to:
  /// **'Supplier returns'**
  String get m53SupplierReturns;

  /// Supplier return: Return quantity (base units)
  ///
  /// In en, this message translates to:
  /// **'Return quantity (base units)'**
  String get m53ReturnQuantity;

  /// Supplier return: Confirm the entire return document? Source batch stock will be removed at its current average inventory value. This return is not yet approved credit or incoming money.
  ///
  /// In en, this message translates to:
  /// **'Confirm the entire return document? Source batch stock will be removed at its current average inventory value. This return is not yet approved credit or incoming money.'**
  String get m53ReturnConfirmHelp;

  /// Supplier return: Reverse this entire return with the entered reason? This requires no dependent stock changes or credit. History is retained and customer sales are not cancelled.
  ///
  /// In en, this message translates to:
  /// **'Reverse this entire return with the entered reason? This requires no dependent stock changes or credit. History is retained and customer sales are not cancelled.'**
  String get m53ReturnUndoHelp;

  /// Supplier return: Physical returns and supplier credit approval are separate events. Returning goods does not automatically reduce debt or add drawer cash.
  ///
  /// In en, this message translates to:
  /// **'Physical returns and supplier credit approval are separate events. Returning goods does not automatically reduce debt or add drawer cash.'**
  String get m53ReturnNoAutomaticCredit;

  /// Supplier return: Return draft — stock unchanged
  ///
  /// In en, this message translates to:
  /// **'Return draft — stock unchanged'**
  String get m53ReturnStatusdraft;

  /// Supplier return: Return posted
  ///
  /// In en, this message translates to:
  /// **'Return posted'**
  String get m53ReturnStatusposted;

  /// Supplier return: Return draft cancelled
  ///
  /// In en, this message translates to:
  /// **'Return draft cancelled'**
  String get m53ReturnStatuscancelled;

  /// Supplier return: Untracked: physical balance not validated
  ///
  /// In en, this message translates to:
  /// **'Untracked: physical balance not validated'**
  String get m53ReturnUntrackedHelp;

  /// Supplier return: Save reason to draft
  ///
  /// In en, this message translates to:
  /// **'Save reason to draft'**
  String get m53ReturnSaveReason;

  /// Supplier return: Confirm physical return
  ///
  /// In en, this message translates to:
  /// **'Confirm physical return'**
  String get m53ReturnConfirm;

  /// Supplier return: Review draft balances and quantities
  ///
  /// In en, this message translates to:
  /// **'Review draft balances and quantities'**
  String get m53ReturnReview;

  /// Supplier return: Cancel return draft
  ///
  /// In en, this message translates to:
  /// **'Cancel return draft'**
  String get m53ReturnCancel;

  /// Supplier return: Cancel this draft? Stock is unchanged and the draft remains recorded as cancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancel this draft? Stock is unchanged and the draft remains recorded as cancelled.'**
  String get m53ReturnCancelHelp;

  /// Supplier return: Choose items from the source receipt
  ///
  /// In en, this message translates to:
  /// **'Choose items from the source receipt'**
  String get m53ReturnSourceItems;

  /// Supplier return: Still eligible for return
  ///
  /// In en, this message translates to:
  /// **'Still eligible for return'**
  String get m53ReturnEligible;

  /// Supplier return: Available in source batch
  ///
  /// In en, this message translates to:
  /// **'Available in source batch'**
  String get m53ReturnPhysicalAvailable;

  /// Supplier return: Return reversed
  ///
  /// In en, this message translates to:
  /// **'Return reversed'**
  String get m53ReturnReversed;

  /// Supplier return: Physical return recorded; credit value not approved
  ///
  /// In en, this message translates to:
  /// **'Physical return recorded; credit value not approved'**
  String get m53ReturnPendingCredit;

  /// Supplier return: Inventory value removed
  ///
  /// In en, this message translates to:
  /// **'Inventory value removed'**
  String get m53ReturnInventoryValue;

  /// Supplier return: Reverse return with reason
  ///
  /// In en, this message translates to:
  /// **'Reverse return with reason'**
  String get m53ReturnUndo;

  /// Supplier return: Return drafts
  ///
  /// In en, this message translates to:
  /// **'Return drafts'**
  String get m53ReturnListdrafts;

  /// Supplier return: Return history
  ///
  /// In en, this message translates to:
  /// **'Return history'**
  String get m53ReturnListposted;

  /// Supplier return: Source receipts
  ///
  /// In en, this message translates to:
  /// **'Source receipts'**
  String get m53ReturnListreceipts;

  /// Supplier return: Create a draft from this receipt
  ///
  /// In en, this message translates to:
  /// **'Create a draft from this receipt'**
  String get m53ReturnChooseReceipt;

  /// Supplier credit: Supplier credit not found.
  ///
  /// In en, this message translates to:
  /// **'Supplier credit not found.'**
  String get m53CreditMissing;

  /// Supplier credit: The credit balance or history changed. Reload and review before continuing.
  ///
  /// In en, this message translates to:
  /// **'The credit balance or history changed. Reload and review before continuing.'**
  String get m53CreditChanged;

  /// Supplier credit: The physical return is unavailable or reversed. New credit cannot be approved.
  ///
  /// In en, this message translates to:
  /// **'The physical return is unavailable or reversed. New credit cannot be approved.'**
  String get m53CreditReturnUnavailable;

  /// Supplier credit: This return already has approved credit. Open that credit.
  ///
  /// In en, this message translates to:
  /// **'This return already has approved credit. Open that credit.'**
  String get m53CreditAlreadyApproved;

  /// Supplier credit: Check the date. It cannot be in the future or before the approval or original reversed event.
  ///
  /// In en, this message translates to:
  /// **'Check the date. It cannot be in the future or before the approval or original reversed event.'**
  String get m53CreditDateInvalid;

  /// Supplier credit: Amount must be positive and within both available credit and the target invoice balance.
  ///
  /// In en, this message translates to:
  /// **'Amount must be positive and within both available credit and the target invoice balance.'**
  String get m53CreditAmountInvalid;

  /// Supplier credit: Choose an active invoice for the same supplier and currency.
  ///
  /// In en, this message translates to:
  /// **'Choose an active invoice for the same supplier and currency.'**
  String get m53CreditTargetInvalid;

  /// Supplier credit: Credit allocation not found.
  ///
  /// In en, this message translates to:
  /// **'Credit allocation not found.'**
  String get m53CreditAllocationMissing;

  /// Supplier credit: Credit allocation reversed.
  ///
  /// In en, this message translates to:
  /// **'Credit allocation reversed.'**
  String get m53CreditAllocationReversed;

  /// Supplier credit: Reverse effective allocations and refunds before reversing credit approval.
  ///
  /// In en, this message translates to:
  /// **'Reverse effective allocations and refunds before reversing credit approval.'**
  String get m53CreditDependencies;

  /// Supplier credit: Supplier refund not found.
  ///
  /// In en, this message translates to:
  /// **'Supplier refund not found.'**
  String get m53CreditRefundMissing;

  /// Supplier credit: This refund has already been reversed.
  ///
  /// In en, this message translates to:
  /// **'This refund has already been reversed.'**
  String get m53CreditRefundReversed;

  /// Supplier credit: Enter the cash pieces actually sent back to the supplier from an active drawer session.
  ///
  /// In en, this message translates to:
  /// **'Enter the cash pieces actually sent back to the supplier from an active drawer session.'**
  String get m53CreditCashOutRequired;

  /// Supplier credit: The archive contains inconsistent supplier credit approvals, allocations, refunds or balances.
  ///
  /// In en, this message translates to:
  /// **'The archive contains inconsistent supplier credit approvals, allocations, refunds or balances.'**
  String get backupSupplierCreditInvalid;

  /// Supplier credit: Approve supplier credit value
  ///
  /// In en, this message translates to:
  /// **'Approve supplier credit value'**
  String get m53CreditApprove;

  /// Supplier credit: Confirm the value actually approved by the supplier? This is separate from inventory removed. Allocation to the original invoice is posted together, without automatically receiving money.
  ///
  /// In en, this message translates to:
  /// **'Confirm the value actually approved by the supplier? This is separate from inventory removed. Allocation to the original invoice is posted together, without automatically receiving money.'**
  String get m53CreditApproveConfirm;

  /// Supplier credit: Applied to original invoice now
  ///
  /// In en, this message translates to:
  /// **'Applied to original invoice now'**
  String get m53CreditAppliedNow;

  /// Supplier credit: Unallocated credit
  ///
  /// In en, this message translates to:
  /// **'Unallocated credit'**
  String get m53CreditAvailable;

  /// Supplier credit: Enter a value and reason based on supplier approval, not an estimated goods price. It may differ from inventory removed. Allocation is capped by the original invoice balance; excess stays unallocated.
  ///
  /// In en, this message translates to:
  /// **'Enter a value and reason based on supplier approval, not an estimated goods price. It may differ from inventory removed. Allocation is capped by the original invoice balance; excess stays unallocated.'**
  String get m53CreditApprovalHelp;

  /// Supplier credit: No active original invoice exists. Approved credit is kept separately for later allocation or refund.
  ///
  /// In en, this message translates to:
  /// **'No active original invoice exists. Approved credit is kept separately for later allocation or refund.'**
  String get m53CreditNoInvoice;

  /// Supplier credit: Approved credit value
  ///
  /// In en, this message translates to:
  /// **'Approved credit value'**
  String get m53CreditApprovedValue;

  /// Supplier credit: Supplier approval date
  ///
  /// In en, this message translates to:
  /// **'Supplier approval date'**
  String get m53CreditApprovalDate;

  /// Supplier credit: Reason / supplier agreement evidence
  ///
  /// In en, this message translates to:
  /// **'Reason / supplier agreement evidence'**
  String get m53CreditAgreementReason;

  /// Supplier credit: Supplier credits and refunds
  ///
  /// In en, this message translates to:
  /// **'Supplier credits and refunds'**
  String get m53SupplierCredits;

  /// Supplier credit: Record refund received
  ///
  /// In en, this message translates to:
  /// **'Record refund received'**
  String get m53CreditRefund;

  /// Supplier credit: Apply to one invoice
  ///
  /// In en, this message translates to:
  /// **'Apply to one invoice'**
  String get m53CreditAllocate;

  /// Supplier credit: Refund cash pieces received in drawer
  ///
  /// In en, this message translates to:
  /// **'Refund cash pieces received in drawer'**
  String get m53CreditCashReceived;

  /// Supplier credit: Record refund money already received from the supplier? This uses available credit, not a new supplier payment or an automatic transfer.
  ///
  /// In en, this message translates to:
  /// **'Record refund money already received from the supplier? This uses available credit, not a new supplier payment or an automatic transfer.'**
  String get m53CreditRefundConfirm;

  /// Supplier credit: Apply credit to the selected single invoice? No money or stock is moved.
  ///
  /// In en, this message translates to:
  /// **'Apply credit to the selected single invoice? No money or stock is moved.'**
  String get m53CreditAllocateConfirm;

  /// Supplier credit: Record only money actually received from the supplier. Refunded credit cannot also be allocated to invoices. Bank transfers do not change drawer balance.
  ///
  /// In en, this message translates to:
  /// **'Record only money actually received from the supplier. Refunded credit cannot also be allocated to invoices. Bank transfers do not change drawer balance.'**
  String get m53CreditRefundHelp;

  /// Supplier credit: One allocation targets one invoice for the same supplier. Both balances are rechecked at confirmation. This allocation does not pay drawer cash.
  ///
  /// In en, this message translates to:
  /// **'One allocation targets one invoice for the same supplier. Both balances are rechecked at confirmation. This allocation does not pay drawer cash.'**
  String get m53CreditAllocateHelp;

  /// Supplier credit: Refund amount received
  ///
  /// In en, this message translates to:
  /// **'Refund amount received'**
  String get m53CreditRefundAmount;

  /// Supplier credit: Credit amount applied
  ///
  /// In en, this message translates to:
  /// **'Credit amount applied'**
  String get m53CreditAllocationAmount;

  /// Supplier credit: Fill available maximum
  ///
  /// In en, this message translates to:
  /// **'Fill available maximum'**
  String get m53CreditFillMaximum;

  /// Supplier credit: Refund receipt date
  ///
  /// In en, this message translates to:
  /// **'Refund receipt date'**
  String get m53CreditRefundDate;

  /// Supplier credit: Credit allocation date
  ///
  /// In en, this message translates to:
  /// **'Credit allocation date'**
  String get m53CreditAllocationDate;

  /// Supplier credit: Destination of received money
  ///
  /// In en, this message translates to:
  /// **'Destination of received money'**
  String get m53CreditRefundDestination;

  /// Supplier credit: Into cash drawer
  ///
  /// In en, this message translates to:
  /// **'Into cash drawer'**
  String get m53CreditDestinationdrawer;

  /// Supplier credit: Received through bank
  ///
  /// In en, this message translates to:
  /// **'Received through bank'**
  String get m53CreditDestinationbank;

  /// Supplier credit: Received by owner outside drawer
  ///
  /// In en, this message translates to:
  /// **'Received by owner outside drawer'**
  String get m53CreditDestinationownerFunds;

  /// Supplier credit: Drawer tracking is off. The refund amount is recorded, but no drawer pieces or balance are created. Open cash settings to track pieces and a drawer session.
  ///
  /// In en, this message translates to:
  /// **'Drawer tracking is off. The refund amount is recorded, but no drawer pieces or balance are created. Open cash settings to track pieces and a drawer session.'**
  String get m53CreditDrawerOff;

  /// Supplier credit: All effective credits for this supplier, current balance, separated by currency. Reversed approvals remain in the list history.
  ///
  /// In en, this message translates to:
  /// **'All effective credits for this supplier, current balance, separated by currency. Reversed approvals remain in the list history.'**
  String get m53CreditSummaryScope;

  /// Supplier credit: Total effective approved credit
  ///
  /// In en, this message translates to:
  /// **'Total effective approved credit'**
  String get m53CreditSummaryapproved;

  /// Supplier credit: Effective credit applied
  ///
  /// In en, this message translates to:
  /// **'Effective credit applied'**
  String get m53CreditSummaryallocated;

  /// Supplier credit: Effective refunds received
  ///
  /// In en, this message translates to:
  /// **'Effective refunds received'**
  String get m53CreditSummaryrefunded;

  /// Supplier credit: Unallocated credit
  ///
  /// In en, this message translates to:
  /// **'Unallocated credit'**
  String get m53CreditSummaryavailable;

  /// Supplier credit: Credit approval reversed
  ///
  /// In en, this message translates to:
  /// **'Credit approval reversed'**
  String get m53CreditReversed;

  /// Supplier credit: Choose one target invoice
  ///
  /// In en, this message translates to:
  /// **'Choose one target invoice'**
  String get m53CreditChooseInvoice;

  /// Supplier credit: Reverse credit allocation
  ///
  /// In en, this message translates to:
  /// **'Reverse credit allocation'**
  String get m53CreditReverseAllocation;

  /// Supplier credit: Cash pieces sent back to supplier
  ///
  /// In en, this message translates to:
  /// **'Cash pieces sent back to supplier'**
  String get m53CreditCashSentBack;

  /// Supplier credit: Reverse received refund
  ///
  /// In en, this message translates to:
  /// **'Reverse received refund'**
  String get m53CreditReverseRefund;

  /// Supplier credit: Reverse credit approval
  ///
  /// In en, this message translates to:
  /// **'Reverse credit approval'**
  String get m53CreditReverse;

  /// Supplier credit: Credit allocation history
  ///
  /// In en, this message translates to:
  /// **'Credit allocation history'**
  String get m53CreditAllocations;

  /// Supplier credit: Supplier refund history
  ///
  /// In en, this message translates to:
  /// **'Supplier refund history'**
  String get m53CreditRefunds;

  /// Supplier credit: Refund reversed
  ///
  /// In en, this message translates to:
  /// **'Refund reversed'**
  String get m53CreditRefundReversedLabel;

  /// Supplier credit: Credit value approved; review its allocations and balance
  ///
  /// In en, this message translates to:
  /// **'Credit value approved; review its allocations and balance'**
  String get m53CreditApprovedStatus;

  /// Supplier schedules: Visit plan not found.
  ///
  /// In en, this message translates to:
  /// **'Visit plan not found.'**
  String get m53VisitMissing;

  /// Supplier schedules: Check the visit time and note (up to 1,000 characters).
  ///
  /// In en, this message translates to:
  /// **'Check the visit time and note (up to 1,000 characters).'**
  String get m53VisitInputInvalid;

  /// Supplier schedules: The plan or reminder preference changed. Reload before continuing.
  ///
  /// In en, this message translates to:
  /// **'The plan or reminder preference changed. Reload before continuing.'**
  String get m53VisitChanged;

  /// Supplier schedules: The archive contains inconsistent supplier plans or reminder preferences.
  ///
  /// In en, this message translates to:
  /// **'The archive contains inconsistent supplier plans or reminder preferences.'**
  String get backupSupplierScheduleInvalid;

  /// Supplier schedules: Reminders are unavailable. Plans and invoices remain saved; check notification permission and battery restrictions.
  ///
  /// In en, this message translates to:
  /// **'Reminders are unavailable. Plans and invoices remain saved; check notification permission and battery restrictions.'**
  String get m53ReminderUnavailable;

  /// Supplier schedules: Supplier plans and reminders
  ///
  /// In en, this message translates to:
  /// **'Supplier plans and reminders'**
  String get m53SupplierSchedules;

  /// Supplier schedules: H-1 reminders at 09:00 shop time depend on Android permission and restrictions and may be delayed. Past H-1 targets are not sent as catch-up alerts. General notifications can be enabled in Reminder settings.
  ///
  /// In en, this message translates to:
  /// **'H-1 reminders at 09:00 shop time depend on Android permission and restrictions and may be delayed. Past H-1 targets are not sent as catch-up alerts. General notifications can be enabled in Reminder settings.'**
  String get m53SupplierReminderHelp;

  /// Supplier schedules: Reminder settings
  ///
  /// In en, this message translates to:
  /// **'Reminder settings'**
  String get m53ReminderPermissionSettings;

  /// Supplier schedules: Invoices with due dates
  ///
  /// In en, this message translates to:
  /// **'Invoices with due dates'**
  String get m53DueReminderList;

  /// Supplier schedules: Add visit plan
  ///
  /// In en, this message translates to:
  /// **'Add visit plan'**
  String get m53VisitAdd;

  /// Supplier schedules: Visit status
  ///
  /// In en, this message translates to:
  /// **'Visit status'**
  String get m53VisitFilter;

  /// Supplier schedules: Planned
  ///
  /// In en, this message translates to:
  /// **'Planned'**
  String get m53VisitStatusplanned;

  /// Supplier schedules: Completed
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get m53VisitStatuscompleted;

  /// Supplier schedules: Cancelled
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get m53VisitStatuscancelled;

  /// Supplier schedules: All statuses
  ///
  /// In en, this message translates to:
  /// **'All statuses'**
  String get m53VisitStatusall;

  /// Supplier schedules: No visit plans match this selection.
  ///
  /// In en, this message translates to:
  /// **'No visit plans match this selection.'**
  String get m53VisitEmpty;

  /// Supplier schedules: Needs attention: the H-1 target has passed. Review the visit date and status.
  ///
  /// In en, this message translates to:
  /// **'Needs attention: the H-1 target has passed. Review the visit date and status.'**
  String get m53VisitAttention;

  /// Supplier schedules: Review visit plan
  ///
  /// In en, this message translates to:
  /// **'Review visit plan'**
  String get m53VisitReview;

  /// Supplier schedules: A visit plan does not create a receipt, invoice or payment. This date is separate from invoice due dates.
  ///
  /// In en, this message translates to:
  /// **'A visit plan does not create a receipt, invoice or payment. This date is separate from invoice due dates.'**
  String get m53VisitNoPosting;

  /// Supplier schedules: Visit date
  ///
  /// In en, this message translates to:
  /// **'Visit date'**
  String get m53VisitDate;

  /// Supplier schedules: Visit time (optional)
  ///
  /// In en, this message translates to:
  /// **'Visit time (optional)'**
  String get m53VisitTime;

  /// Supplier schedules: No specific time
  ///
  /// In en, this message translates to:
  /// **'No specific time'**
  String get m53VisitNoTime;

  /// Supplier schedules: Clear visit time
  ///
  /// In en, this message translates to:
  /// **'Clear visit time'**
  String get m53VisitClearTime;

  /// Supplier schedules: Remind me H-1 before the visit
  ///
  /// In en, this message translates to:
  /// **'Remind me H-1 before the visit'**
  String get m53VisitReminder;

  /// Supplier schedules: Visit note (optional)
  ///
  /// In en, this message translates to:
  /// **'Visit note (optional)'**
  String get m53VisitNote;

  /// Supplier schedules: These invoices still have a balance. Invoices due today or overdue need attention even if a reminder was not shown. Partial payment keeps the reminder; full settlement cancels it.
  ///
  /// In en, this message translates to:
  /// **'These invoices still have a balance. Invoices due today or overdue need attention even if a reminder was not shown. Partial payment keeps the reminder; full settlement cancels it.'**
  String get m53DueAttentionHelp;

  /// Supplier schedules: No invoices with due dates have an outstanding balance.
  ///
  /// In en, this message translates to:
  /// **'No invoices with due dates have an outstanding balance.'**
  String get m53DueReminderEmpty;

  /// Supplier schedules: Remind me H-1 before payment is due
  ///
  /// In en, this message translates to:
  /// **'Remind me H-1 before payment is due'**
  String get m53DueReminder;

  /// Supplier schedules: Supplier payment due tomorrow
  ///
  /// In en, this message translates to:
  /// **'Supplier payment due tomorrow'**
  String get m53ReminderDueTitle;

  /// Supplier schedules: Supplier visit tomorrow
  ///
  /// In en, this message translates to:
  /// **'Supplier visit tomorrow'**
  String get m53ReminderVisitTitle;

  /// Supplier schedules: {supplier} · Open with management access.
  ///
  /// In en, this message translates to:
  /// **'{supplier} · Open with management access.'**
  String m53ReminderPrivateBody(String supplier);

  /// Supplier schedules: Next planned visit date
  ///
  /// In en, this message translates to:
  /// **'Next planned visit date'**
  String get m53VisitNextDate;

  /// Supplier schedules: No plans for today or a later date
  ///
  /// In en, this message translates to:
  /// **'No plans for today or a later date'**
  String get m53VisitNoFuture;

  /// M5.3 product QR labels. English meaning: Product QR labels
  ///
  /// In en, this message translates to:
  /// **'Product QR labels'**
  String get m53Labels;

  /// M5.3 product QR labels. English meaning: QR contains a stable SkyBee product identity even after its name, SKU or price changes. Existing barcodes still work. Physical scanners must support QR (2D).
  ///
  /// In en, this message translates to:
  /// **'QR contains a stable SkyBee product identity even after its name, SKU or price changes. Existing barcodes still work. Physical scanners must support QR (2D).'**
  String get m53LabelHelp;

  /// M5.3 product QR labels. English meaning: Connect or configure printer
  ///
  /// In en, this message translates to:
  /// **'Connect or configure printer'**
  String get m53LabelPrinterSettings;

  /// M5.3 product QR labels. English meaning: Label printer
  ///
  /// In en, this message translates to:
  /// **'Label printer'**
  String get m53LabelPrinter;

  /// M5.3 product QR labels. English meaning: Command language supported by the printer
  ///
  /// In en, this message translates to:
  /// **'Command language supported by the printer'**
  String get m53LabelProtocol;

  /// M5.3 product QR labels. English meaning: Label width (mm)
  ///
  /// In en, this message translates to:
  /// **'Label width (mm)'**
  String get m53LabelwidthMm;

  /// M5.3 product QR labels. English meaning: Label height (mm)
  ///
  /// In en, this message translates to:
  /// **'Label height (mm)'**
  String get m53LabelheightMm;

  /// M5.3 product QR labels. English meaning: Inter-label gap (mm)
  ///
  /// In en, this message translates to:
  /// **'Inter-label gap (mm)'**
  String get m53LabelgapMm;

  /// M5.3 product QR labels. English meaning: Right offset (mm)
  ///
  /// In en, this message translates to:
  /// **'Right offset (mm)'**
  String get m53LabeloffsetXmm;

  /// M5.3 product QR labels. English meaning: Down offset (mm)
  ///
  /// In en, this message translates to:
  /// **'Down offset (mm)'**
  String get m53LabeloffsetYmm;

  /// M5.3 product QR labels. English meaning: QR module size (4–12 printer dots)
  ///
  /// In en, this message translates to:
  /// **'QR module size (4–12 printer dots)'**
  String get m53LabelmoduleDots;

  /// M5.3 product QR labels. English meaning: Trailing feed for continuous paper (0–8 lines)
  ///
  /// In en, this message translates to:
  /// **'Trailing feed for continuous paper (0–8 lines)'**
  String get m53Labelfeed;

  /// M5.3 product QR labels. English meaning: Label copies (1–100)
  ///
  /// In en, this message translates to:
  /// **'Label copies (1–100)'**
  String get m53Labelcopies;

  /// M5.3 product QR labels. English meaning: Show current retail price
  ///
  /// In en, this message translates to:
  /// **'Show current retail price'**
  String get m53LabelPrice;

  /// Use gap label media with the selected printer protocol.
  ///
  /// In en, this message translates to:
  /// **'Use gap label media'**
  String get m53LabelGap;

  /// Operator confirmation of sensor-based label advance for the selected protocol and stock.
  ///
  /// In en, this message translates to:
  /// **'I have confirmed this printer advances gap labels with the selected protocol and media size.'**
  String get m53LabelGapAck;

  /// M5.3 product QR labels. English meaning: Label settings are separate from receipts. QR uses a four-module white margin and integer modules of at least four dots. Media that is too small is rejected. Test one label first; physical dimensions depend on the printer specifications. No automatic calibration is performed.
  ///
  /// In en, this message translates to:
  /// **'Label settings are separate from receipts. QR uses a four-module white margin and integer modules of at least four dots. Media that is too small is rejected. Test one label first; physical dimensions depend on the printer specifications. No automatic calibration is performed.'**
  String get m53LabelMediaHelp;

  /// M5.3 product QR labels. English meaning: Save label settings
  ///
  /// In en, this message translates to:
  /// **'Save label settings'**
  String get m53LabelSaveProfile;

  /// M5.3 product QR labels. English meaning: Preview label
  ///
  /// In en, this message translates to:
  /// **'Preview label'**
  String get m53LabelPreview;

  /// M5.3 product QR labels. English meaning: Media including feed/gap
  ///
  /// In en, this message translates to:
  /// **'Media including feed/gap'**
  String get m53LabelTotalMedia;

  /// M5.3 product QR labels. English meaning: Send labels to printer
  ///
  /// In en, this message translates to:
  /// **'Send labels to printer'**
  String get m53LabelPrint;

  /// M5.3 product QR labels. English meaning: Sent data does not prove a label printed. Check the paper and scan the QR. A new job may produce additional labels, especially when the previous delivery is unknown.
  ///
  /// In en, this message translates to:
  /// **'Sent data does not prove a label printed. Check the paper and scan the QR. A new job may produce additional labels, especially when the previous delivery is unknown.'**
  String get m53LabelPaperWarning;

  /// M5.3 product QR labels. English meaning: Create a new label job
  ///
  /// In en, this message translates to:
  /// **'Create a new label job'**
  String get m53LabelNewJob;

  /// M5.3 product QR labels. English meaning: Select and save a printer first.
  ///
  /// In en, this message translates to:
  /// **'Select and save a printer first.'**
  String get m53LabelPrinterMissing;

  /// M5.3 product QR labels. English meaning: Label settings changed. Reopen this screen to load the current version.
  ///
  /// In en, this message translates to:
  /// **'Label settings changed. Reopen this screen to load the current version.'**
  String get m53LabelProfileChanged;

  /// M5.3 product QR labels. English meaning: Product details changed. Review a fresh preview before printing.
  ///
  /// In en, this message translates to:
  /// **'Product details changed. Review a fresh preview before printing.'**
  String get m53LabelProductChanged;

  /// M5.3 product QR labels. English meaning: Label copies must be between 1 and 100.
  ///
  /// In en, this message translates to:
  /// **'Label copies must be between 1 and 100.'**
  String get m53LabelCopiesInvalid;

  /// M5.3 product QR labels. English meaning: Label size, offsets, QR module size or feed are invalid.
  ///
  /// In en, this message translates to:
  /// **'Label size, offsets, QR module size or feed are invalid.'**
  String get m53LabelProfileInvalid;

  /// Gap labels require TSPL or ESC/POS raster and confirmation of printer support.
  ///
  /// In en, this message translates to:
  /// **'Select TSPL or ESC/POS raster and confirm that the printer supports gap labels with that protocol.'**
  String get m53LabelGapUnsupported;

  /// Optional raster width for gap labels.
  ///
  /// In en, this message translates to:
  /// **'Printable width (mm)'**
  String get m53LabelprintableWidthMm;

  /// Default when no separate printable width is entered.
  ///
  /// In en, this message translates to:
  /// **'Leave blank to use the full label width.'**
  String get m53LabelPrintableWidthHelp;

  /// The physical label exceeds the paper width or its raster exceeds the printhead.
  ///
  /// In en, this message translates to:
  /// **'The label or its printable area is too wide for the selected printer.'**
  String get m53LabelWidthExceeded;

  /// M5.3 product QR labels. English meaning: The label content does not fit. Increase media size or reduce offsets/optional price. QR modules are never automatically shrunk.
  ///
  /// In en, this message translates to:
  /// **'The label content does not fit. Increase media size or reduce offsets/optional price. QR modules are never automatically shrunk.'**
  String get m53LabelDoesNotFit;

  /// M5.3 product QR labels. English meaning: The label snapshot is invalid. Create a new job from valid product details.
  ///
  /// In en, this message translates to:
  /// **'The label snapshot is invalid. Create a new job from valid product details.'**
  String get m53LabelSnapshotInvalid;

  /// M5.3 product QR labels. English meaning: The backup contains invalid label settings.
  ///
  /// In en, this message translates to:
  /// **'The backup contains invalid label settings.'**
  String get backupLabelProfileInvalid;

  /// M5.3 product QR labels. English meaning: Continue the same label job
  ///
  /// In en, this message translates to:
  /// **'Continue the same label job'**
  String get m53LabelResume;

  /// M5.3 product QR labels. English meaning: TSPL (continuous or confirmed gap media)
  ///
  /// In en, this message translates to:
  /// **'TSPL (continuous or confirmed gap media)'**
  String get m53LabelTspl;

  /// M5.3 product QR labels. English meaning: This product identity is not supported for QR labels. Product data was not changed.
  ///
  /// In en, this message translates to:
  /// **'This product identity is not supported for QR labels. Product data was not changed.'**
  String get m53LabelIdentityInvalid;

  /// M5.3 receipt policy. English meaning: Receipt policy
  ///
  /// In en, this message translates to:
  /// **'Receipt policy'**
  String get m53ReceiptPolicy;

  /// M5.3 receipt policy. English meaning: Require a receipt before the next sale
  ///
  /// In en, this message translates to:
  /// **'Require a receipt before the next sale'**
  String get m53ReceiptPolicyRequired;

  /// M5.3 receipt policy. English meaning: Off by default. When enabled as a sale is saved, the cashier remains on its receipt until paper output is confirmed or the owner approves a single-sale exception. Stock, debt and money are committed once even if the printer fails. Disabling the policy affects future sales; existing obligations still need resolution.
  ///
  /// In en, this message translates to:
  /// **'Off by default. When enabled as a sale is saved, the cashier remains on its receipt until paper output is confirmed or the owner approves a single-sale exception. Stock, debt and money are committed once even if the printer fails. Disabling the policy affects future sales; existing obligations still need resolution.'**
  String get m53ReceiptPolicyHelp;

  /// M5.3 receipt policy. English meaning: This sale’s receipt is still required. Inspect and confirm the paper, explicitly print a copy, or request an owner exception before the next basket.
  ///
  /// In en, this message translates to:
  /// **'This sale’s receipt is still required. Inspect and confirm the paper, explicitly print a copy, or request an owner exception before the next basket.'**
  String get m53ReceiptRequiredPending;

  /// M5.3 receipt policy. English meaning: The receipt policy requires a database upgrade.
  ///
  /// In en, this message translates to:
  /// **'Update SkyBee to configure receipt rules.'**
  String get m53ReceiptPolicyUnavailable;

  /// M5.3 receipt policy. English meaning: The receipt policy changed. Reload settings before saving.
  ///
  /// In en, this message translates to:
  /// **'The receipt policy changed. Reload settings before saving.'**
  String get m53ReceiptPolicyChanged;

  /// M5.3 receipt policy. English meaning: This sale is no longer waiting for receipt fulfillment. Reload the receipt.
  ///
  /// In en, this message translates to:
  /// **'This sale is no longer waiting for receipt fulfillment. Reload the receipt.'**
  String get m53ReceiptNotPending;

  /// M5.3 receipt policy. English meaning: This job cannot confirm the receipt. Use a receipt delivery for the same sale; label, calibration and failed deliveries do not qualify.
  ///
  /// In en, this message translates to:
  /// **'This job cannot confirm the receipt. Use a receipt delivery for the same sale; label, calibration and failed deliveries do not qualify.'**
  String get m53ReceiptConfirmationUnavailable;

  /// M5.3 receipt policy. English meaning: Has the receipt printed?
  ///
  /// In en, this message translates to:
  /// **'Has the receipt printed?'**
  String get m53ReceiptPaperQuestion;

  /// M5.3 receipt policy. English meaning: Inspect this sale’s paper receipt yourself. Successful writes, ACK or sent status do not prove paper delivery. This confirmation is an operator statement, not automatic physical verification by the printer.
  ///
  /// In en, this message translates to:
  /// **'Inspect this sale’s paper receipt yourself. Successful writes, ACK or sent status do not prove paper delivery. This confirmation is an operator statement, not automatic physical verification by the printer.'**
  String get m53ReceiptPaperInspect;

  /// M5.3 receipt policy. English meaning: Yes, I inspected the paper receipt
  ///
  /// In en, this message translates to:
  /// **'Yes, I inspected the paper receipt'**
  String get m53ReceiptPaperYes;

  /// M5.3 receipt policy. English meaning: Unknown delivery never retries automatically. Confirm only after paper actually comes out, including from an earlier attempt. If the printer is broken or out of paper, the owner may approve a single-sale exception with a reason.
  ///
  /// In en, this message translates to:
  /// **'Unknown delivery never retries automatically. Confirm only after paper actually comes out, including from an earlier attempt. If the printer is broken or out of paper, the owner may approve a single-sale exception with a reason.'**
  String get m53ReceiptPaperHelp;

  /// M5.3 receipt policy. English meaning: The operator confirmed the receipt after inspecting the paper.
  ///
  /// In en, this message translates to:
  /// **'The operator confirmed the receipt after inspecting the paper.'**
  String get m53ReceiptOperatorConfirmed;

  /// M5.3 receipt policy. English meaning: The owner approved a receipt exception for this sale only.
  ///
  /// In en, this message translates to:
  /// **'The owner approved a receipt exception for this sale only.'**
  String get m53ReceiptOwnerExcepted;

  /// M5.3 receipt policy. English meaning: Request a single-sale receipt exception
  ///
  /// In en, this message translates to:
  /// **'Request a single-sale receipt exception'**
  String get m53ReceiptException;

  /// M5.3 receipt policy. English meaning: The sale is already saved. This exception does not cancel, charge again or change stock/debt/money. Enter a reason, then ask the owner to authenticate again to approve this sale only. The reason and approval are recorded; the owner session is locked again after the action.
  ///
  /// In en, this message translates to:
  /// **'The sale is already saved. This exception does not cancel, charge again or change stock/debt/money. Enter a reason, then ask the owner to authenticate again to approve this sale only. The reason and approval are recorded; the owner session is locked again after the action.'**
  String get m53ReceiptExceptionHelp;

  /// M5.3 receipt policy. English meaning: Exception reason
  ///
  /// In en, this message translates to:
  /// **'Exception reason'**
  String get m53ReceiptExceptionReason;

  /// M5.3 receipt policy. English meaning: Enter an exception reason, up to 1000 characters.
  ///
  /// In en, this message translates to:
  /// **'Enter an exception reason, up to 1000 characters.'**
  String get m53ReceiptExceptionReasonRequired;

  /// M5.3 receipt policy. English meaning: Authenticate the owner and approve once
  ///
  /// In en, this message translates to:
  /// **'Authenticate the owner and approve once'**
  String get m53ReceiptExceptionAuthenticate;

  /// M5.3 receipt policy. English meaning: The backup contains invalid receipt policy, obligation or confirmation records.
  ///
  /// In en, this message translates to:
  /// **'The backup contains invalid receipt policy, obligation or confirmation records.'**
  String get backupReceiptPolicyInvalid;

  /// Inventory and supplier reports
  ///
  /// In en, this message translates to:
  /// **'Inventory and supplier reports'**
  String get m53OperationalReports;

  /// Data, access or shop day changed. Reload the report.
  ///
  /// In en, this message translates to:
  /// **'Data, access or shop day changed. Reload the report.'**
  String get m53OperationalReportChanged;

  /// Per invoice
  ///
  /// In en, this message translates to:
  /// **'Per invoice'**
  String get m53OpInvoiceLevel;

  /// Search text containing
  ///
  /// In en, this message translates to:
  /// **'Search text containing'**
  String get m53OpSearch;

  /// Apply / reload
  ///
  /// In en, this message translates to:
  /// **'Apply / reload'**
  String get m53OpApply;

  /// All dates
  ///
  /// In en, this message translates to:
  /// **'All dates'**
  String get m53OpAllDates;

  /// Snapshot captured
  ///
  /// In en, this message translates to:
  /// **'Snapshot captured'**
  String get m53OpCaptured;

  /// Summary of the entire filtered scope
  ///
  /// In en, this message translates to:
  /// **'Summary of the entire filtered scope'**
  String get m53OpWholeScope;

  /// No comparison data yet
  ///
  /// In en, this message translates to:
  /// **'No comparison data yet'**
  String get m53OpNoComparison;

  /// No matching data
  ///
  /// In en, this message translates to:
  /// **'No matching data'**
  String get m53OpEmpty;

  /// Unassigned category / supplier or whole store
  ///
  /// In en, this message translates to:
  /// **'Unassigned category / supplier or whole store'**
  String get m53OpUnassigned;

  /// Next page (20 rows)
  ///
  /// In en, this message translates to:
  /// **'Next page (20 rows)'**
  String get m53OpNextPage;

  /// Return to first page
  ///
  /// In en, this message translates to:
  /// **'Return to first page'**
  String get m53OpFirstPage;

  /// Cash history and audit
  ///
  /// In en, this message translates to:
  /// **'Cash history and audit'**
  String get m53OpCashAudit;

  /// Mandatory cash audit policy
  ///
  /// In en, this message translates to:
  /// **'Mandatory cash audit policy'**
  String get m53OpCashPolicy;

  /// Basis, coverage and calculation limits
  ///
  /// In en, this message translates to:
  /// **'Basis, coverage and calculation limits'**
  String get m53OpAssumptions;

  /// No supplier
  ///
  /// In en, this message translates to:
  /// **'No supplier'**
  String get m53OpNoSupplier;

  /// No category
  ///
  /// In en, this message translates to:
  /// **'No category'**
  String get m53OpNoCategory;

  /// Applied search
  ///
  /// In en, this message translates to:
  /// **'Applied search'**
  String get m53OpAppliedSearch;

  /// Potential stock retail value
  ///
  /// In en, this message translates to:
  /// **'Potential stock retail value'**
  String get m53OpSectionPotential;

  /// Stock variance / indication of shortage
  ///
  /// In en, this message translates to:
  /// **'Stock variance / indication of shortage'**
  String get m53OpSectionVariance;

  /// Current supplier balances
  ///
  /// In en, this message translates to:
  /// **'Current supplier balances'**
  String get m53OpSectionSupplierInvoices;

  /// Supplier payments during period
  ///
  /// In en, this message translates to:
  /// **'Supplier payments during period'**
  String get m53OpSectionSupplierPayments;

  /// Current supplier credits
  ///
  /// In en, this message translates to:
  /// **'Current supplier credits'**
  String get m53OpSectionSupplierCredits;

  /// Supplier refunds during period
  ///
  /// In en, this message translates to:
  /// **'Supplier refunds during period'**
  String get m53OpSectionSupplierRefunds;

  /// Unreconciled receipts
  ///
  /// In en, this message translates to:
  /// **'Unreconciled receipts'**
  String get m53OpSectionUnreconciled;

  /// Returns awaiting credit approval
  ///
  /// In en, this message translates to:
  /// **'Returns awaiting credit approval'**
  String get m53OpSectionPendingReturns;

  /// Tracked saleable stock × current retail price. Estimated stock gross profit deducts allocated average carrying cost. Known cost/profit subtotals exclude incomplete costs. Archived, expired and untracked products are separate. This is not a forecast, net profit or realized sales; cart promotions, wholesale, charges, tax and operating costs are excluded. Supplier grouping uses the product master supplier, not batch provenance. Cross-unit quantities count base units; compare individual products.
  ///
  /// In en, this message translates to:
  /// **'Tracked saleable stock × current retail price. Estimated stock gross profit deducts allocated average carrying cost. Known cost/profit subtotals exclude incomplete costs. Archived, expired and untracked products are separate. This is not a forecast, net profit or realized sales; cart promotions, wholesale, charges, tax and operating costs are excluded. Supplier grouping uses one optional primary supplier per product. Filtering includes all matching master associations. Results from different supplier filters may contain the same product. Receiving history records the actual supplier. Cross-unit quantities count base units; compare individual products.'**
  String get m53OpHelpPotential;

  /// Posted stocktake snapshots only, not current balances. Shortages may reflect counting errors, unrecorded transactions, damage or other causes; they are not evidence of theft. Uncounted lines and untracked stock are not losses. Inventory adjustment values remain separate from sales and sale cost.
  ///
  /// In en, this message translates to:
  /// **'Posted stocktake snapshots only, not current balances. Shortages may reflect counting errors, unrecorded transactions, damage or other causes; they are not evidence of theft. Uncounted lines and untracked stock are not losses. Inventory adjustment values remain separate from sales and sale cost.'**
  String get m53OpHelpVariance;

  /// CURRENT balances, not historical balances at a date. Purchases, effective payments and applied credits use active invoices. Overdue amounts are part of open balances, not an additional total; missing due dates are not overdue. Currencies stay separate. Unreconciled receipts and unapproved returns are separate, not inferred debt/credit. Search supplier names or invoice numbers.
  ///
  /// In en, this message translates to:
  /// **'CURRENT balances, not historical balances at a date. Purchases, effective payments and applied credits use active invoices. Overdue amounts are part of open balances, not an additional total; missing due dates are not overdue. Currencies stay separate. Unreconciled receipts and unapproved returns are separate, not inferred debt/credit. Search supplier names or invoice numbers.'**
  String get m53OpHelpSupplierInvoices;

  /// Original payments use the operator-entered payment date. Reversals use their recorded time in the shop timezone. Old payments remain in their original period after a later reversal. Owner funds, bank and drawer are separate; these are not all store cash. This period does not alter current debt balances or sale cost.
  ///
  /// In en, this message translates to:
  /// **'Original payments use the operator-entered payment date. Reversals use their recorded time in the shop timezone. Old payments remain in their original period after a later reversal. Owner funds, bank and drawer are separate; these are not all store cash. This period does not alter current debt balances or sale cost.'**
  String get m53OpHelpSupplierPayments;

  /// Active credit approvals: effective allocations and refunds reduce available credit. Available credit is not a payment or a debt deduction until allocated.
  ///
  /// In en, this message translates to:
  /// **'Active credit approvals: effective allocations and refunds reduce available credit. Available credit is not a payment or a debt deduction until allocated.'**
  String get m53OpHelpSupplierCredits;

  /// Actual refunds and reversals use operator-entered event dates. Bank, drawer and owner funds stay separate. These do not create sales or sale cost.
  ///
  /// In en, this message translates to:
  /// **'Actual refunds and reversals use operator-entered event dates. Bank, drawer and owner funds stay separate. These do not create sales or sale cost.'**
  String get m53OpHelpSupplierRefunds;

  /// Actual purchase receipts without an active invoice. Opening stock, tracking transitions and reversed receipts are excluded. Document counts are not estimated debt.
  ///
  /// In en, this message translates to:
  /// **'Actual purchase receipts without an active invoice. Opening stock, tracking transitions and reversed receipts are excluded. Document counts are not estimated debt.'**
  String get m53OpHelpUnreconciled;

  /// Active physical returns without active credit approval. Known carrying values are inventory adjustments only, not approved credit or debt reductions.
  ///
  /// In en, this message translates to:
  /// **'Active physical returns without active credit approval. Known carrying values are inventory adjustments only, not approved credit or debt reductions.'**
  String get m53OpHelpPendingReturns;

  /// Per product
  ///
  /// In en, this message translates to:
  /// **'Per product'**
  String get m53OpGroupProduct;

  /// Per category
  ///
  /// In en, this message translates to:
  /// **'Per category'**
  String get m53OpGroupCategory;

  /// Per supplier
  ///
  /// In en, this message translates to:
  /// **'Per supplier'**
  String get m53OpGroupSupplier;

  /// Whole store
  ///
  /// In en, this message translates to:
  /// **'Whole store'**
  String get m53OpGroupStore;

  /// All invoices
  ///
  /// In en, this message translates to:
  /// **'All invoices'**
  String get m53OpBalanceAll;

  /// Open balances
  ///
  /// In en, this message translates to:
  /// **'Open balances'**
  String get m53OpBalanceOpen;

  /// Not yet due
  ///
  /// In en, this message translates to:
  /// **'Not yet due'**
  String get m53OpBalanceFuture;

  /// Due today
  ///
  /// In en, this message translates to:
  /// **'Due today'**
  String get m53OpBalanceToday;

  /// Overdue
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get m53OpBalanceOverdue;

  /// Paid
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get m53OpBalancePaid;

  /// Open without due date
  ///
  /// In en, this message translates to:
  /// **'Open without due date'**
  String get m53OpBalanceNoDue;

  /// Product count
  ///
  /// In en, this message translates to:
  /// **'Product count'**
  String get m53OpFieldProductCount;

  /// Tracked products
  ///
  /// In en, this message translates to:
  /// **'Tracked products'**
  String get m53OpFieldTrackedProductCount;

  /// Cannot calculate: stock quantity is untracked
  ///
  /// In en, this message translates to:
  /// **'Cannot calculate: stock quantity is untracked'**
  String get m53OpFieldUntrackedProductCount;

  /// Saleable quantity
  ///
  /// In en, this message translates to:
  /// **'Saleable quantity'**
  String get m53OpFieldSaleableQuantity;

  /// Excluded quantity
  ///
  /// In en, this message translates to:
  /// **'Excluded quantity'**
  String get m53OpFieldExcludedQuantity;

  /// Expired quantity
  ///
  /// In en, this message translates to:
  /// **'Expired quantity'**
  String get m53OpFieldExpiredQuantity;

  /// Archived products
  ///
  /// In en, this message translates to:
  /// **'Archived products'**
  String get m53OpFieldArchivedProductCount;

  /// Potential stock retail value
  ///
  /// In en, this message translates to:
  /// **'Potential stock retail value'**
  String get m53OpFieldPotentialMinor;

  /// Known related cost subtotal
  ///
  /// In en, this message translates to:
  /// **'Known related cost subtotal'**
  String get m53OpFieldKnownCostMicros;

  /// Known excluded stock cost subtotal
  ///
  /// In en, this message translates to:
  /// **'Known excluded stock cost subtotal'**
  String get m53OpFieldKnownExcludedCostMicros;

  /// Saleable quantity with complete costs
  ///
  /// In en, this message translates to:
  /// **'Saleable quantity with complete costs'**
  String get m53OpFieldKnownCostQuantity;

  /// Estimated stock gross profit: known cost subtotal
  ///
  /// In en, this message translates to:
  /// **'Estimated stock gross profit: known cost subtotal'**
  String get m53OpFieldKnownGrossMicros;

  /// Saleable products with incomplete costs
  ///
  /// In en, this message translates to:
  /// **'Saleable products with incomplete costs'**
  String get m53OpFieldUnknownCostProductCount;

  /// Saleable quantity with incomplete costs
  ///
  /// In en, this message translates to:
  /// **'Saleable quantity with incomplete costs'**
  String get m53OpFieldUnknownCostQuantity;

  /// Excluded quantity with incomplete costs
  ///
  /// In en, this message translates to:
  /// **'Excluded quantity with incomplete costs'**
  String get m53OpFieldUnknownExcludedQuantity;

  /// Uncounted lines, not losses
  ///
  /// In en, this message translates to:
  /// **'Uncounted lines, not losses'**
  String get m53OpFieldUncountedLineCount;

  /// Valid comparison lines
  ///
  /// In en, this message translates to:
  /// **'Valid comparison lines'**
  String get m53OpFieldComparisonLineCount;

  /// System quantity at baseline
  ///
  /// In en, this message translates to:
  /// **'System quantity at baseline'**
  String get m53OpFieldBaselineQuantity;

  /// Final physical quantity
  ///
  /// In en, this message translates to:
  /// **'Final physical quantity'**
  String get m53OpFieldPhysicalQuantity;

  /// Quantity variance (physical − system)
  ///
  /// In en, this message translates to:
  /// **'Quantity variance (physical − system)'**
  String get m53OpFieldDeltaQuantity;

  /// Shortage quantity
  ///
  /// In en, this message translates to:
  /// **'Shortage quantity'**
  String get m53OpFieldShortageQuantity;

  /// Surplus quantity
  ///
  /// In en, this message translates to:
  /// **'Surplus quantity'**
  String get m53OpFieldSurplusQuantity;

  /// Known value variance subtotal
  ///
  /// In en, this message translates to:
  /// **'Known value variance subtotal'**
  String get m53OpFieldKnownDeltaMicros;

  /// Known baseline value subtotal
  ///
  /// In en, this message translates to:
  /// **'Known baseline value subtotal'**
  String get m53OpFieldKnownBaselineMicros;

  /// Known final value subtotal
  ///
  /// In en, this message translates to:
  /// **'Known final value subtotal'**
  String get m53OpFieldKnownFinalMicros;

  /// Lines with incomplete values
  ///
  /// In en, this message translates to:
  /// **'Lines with incomplete values'**
  String get m53OpFieldUnknownValueLineCount;

  /// Invoice count
  ///
  /// In en, this message translates to:
  /// **'Invoice count'**
  String get m53OpFieldInvoiceCount;

  /// Total invoiced purchases
  ///
  /// In en, this message translates to:
  /// **'Total invoiced purchases'**
  String get m53OpFieldPurchaseMinor;

  /// Total effective payments
  ///
  /// In en, this message translates to:
  /// **'Total effective payments'**
  String get m53OpFieldEffectivePaymentMinor;

  /// Applied credits / returns
  ///
  /// In en, this message translates to:
  /// **'Applied credits / returns'**
  String get m53OpFieldAppliedCreditMinor;

  /// Total open debt
  ///
  /// In en, this message translates to:
  /// **'Total open debt'**
  String get m53OpFieldRemainingMinor;

  /// Open invoices
  ///
  /// In en, this message translates to:
  /// **'Open invoices'**
  String get m53OpFieldOpenInvoiceCount;

  /// Balance without due date
  ///
  /// In en, this message translates to:
  /// **'Balance without due date'**
  String get m53OpFieldNoDueMinor;

  /// Balance due today
  ///
  /// In en, this message translates to:
  /// **'Balance due today'**
  String get m53OpFieldDueTodayMinor;

  /// Balance not yet due
  ///
  /// In en, this message translates to:
  /// **'Balance not yet due'**
  String get m53OpFieldFutureMinor;

  /// Overdue balance
  ///
  /// In en, this message translates to:
  /// **'Overdue balance'**
  String get m53OpFieldOverdueMinor;

  /// Overdue 1–7 days
  ///
  /// In en, this message translates to:
  /// **'Overdue 1–7 days'**
  String get m53OpFieldOverdue17Minor;

  /// Overdue 8–30 days
  ///
  /// In en, this message translates to:
  /// **'Overdue 8–30 days'**
  String get m53OpFieldOverdue830Minor;

  /// Overdue >30 days
  ///
  /// In en, this message translates to:
  /// **'Overdue >30 days'**
  String get m53OpFieldOverdueOver30Minor;

  /// Paid invoices
  ///
  /// In en, this message translates to:
  /// **'Paid invoices'**
  String get m53OpFieldPaidInvoiceCount;

  /// Original period payments
  ///
  /// In en, this message translates to:
  /// **'Original period payments'**
  String get m53OpFieldPaymentMinor;

  /// Period payment reversals
  ///
  /// In en, this message translates to:
  /// **'Period payment reversals'**
  String get m53OpFieldPaymentReversalMinor;

  /// Net period payments
  ///
  /// In en, this message translates to:
  /// **'Net period payments'**
  String get m53OpFieldNetPaymentMinor;

  /// Event count
  ///
  /// In en, this message translates to:
  /// **'Event count'**
  String get m53OpFieldEventCount;

  /// Original period refunds
  ///
  /// In en, this message translates to:
  /// **'Original period refunds'**
  String get m53OpFieldRefundMinor;

  /// Period refund reversals
  ///
  /// In en, this message translates to:
  /// **'Period refund reversals'**
  String get m53OpFieldRefundReversalMinor;

  /// Net period refunds
  ///
  /// In en, this message translates to:
  /// **'Net period refunds'**
  String get m53OpFieldNetRefundMinor;

  /// Active credit approvals
  ///
  /// In en, this message translates to:
  /// **'Active credit approvals'**
  String get m53OpFieldCreditCount;

  /// Approved credit
  ///
  /// In en, this message translates to:
  /// **'Approved credit'**
  String get m53OpFieldApprovedCreditMinor;

  /// Allocated credit
  ///
  /// In en, this message translates to:
  /// **'Allocated credit'**
  String get m53OpFieldAllocatedCreditMinor;

  /// Effective refunded credit
  ///
  /// In en, this message translates to:
  /// **'Effective refunded credit'**
  String get m53OpFieldRefundedCreditMinor;

  /// Available credit
  ///
  /// In en, this message translates to:
  /// **'Available credit'**
  String get m53OpFieldAvailableCreditMinor;

  /// Unreconciled receipts
  ///
  /// In en, this message translates to:
  /// **'Unreconciled receipts'**
  String get m53OpFieldUnreconciledReceiptCount;

  /// Unapproved return lines
  ///
  /// In en, this message translates to:
  /// **'Unapproved return lines'**
  String get m53OpFieldPendingReturnLineCount;

  /// Unapproved return quantity
  ///
  /// In en, this message translates to:
  /// **'Unapproved return quantity'**
  String get m53OpFieldPendingReturnQuantity;

  /// Known return carrying subtotal (not credit)
  ///
  /// In en, this message translates to:
  /// **'Known return carrying subtotal (not credit)'**
  String get m53OpFieldKnownPendingCarryingMicros;

  /// Return lines with incalculable value
  ///
  /// In en, this message translates to:
  /// **'Return lines with incalculable value'**
  String get m53OpFieldUnknownPendingValueLineCount;

  /// Net payments: drawer
  ///
  /// In en, this message translates to:
  /// **'Net payments: drawer'**
  String get m53OpFieldPaymentDrawerMinor;

  /// Net payments: bank
  ///
  /// In en, this message translates to:
  /// **'Net payments: bank'**
  String get m53OpFieldPaymentBankMinor;

  /// Net payments: owner funds
  ///
  /// In en, this message translates to:
  /// **'Net payments: owner funds'**
  String get m53OpFieldPaymentOwnerFundsMinor;

  /// Net refunds: drawer
  ///
  /// In en, this message translates to:
  /// **'Net refunds: drawer'**
  String get m53OpFieldRefundDrawerMinor;

  /// Net refunds: bank
  ///
  /// In en, this message translates to:
  /// **'Net refunds: bank'**
  String get m53OpFieldRefundBankMinor;

  /// Net refunds: owner funds
  ///
  /// In en, this message translates to:
  /// **'Net refunds: owner funds'**
  String get m53OpFieldRefundOwnerFundsMinor;

  /// Product ID
  ///
  /// In en, this message translates to:
  /// **'Product ID'**
  String get m53OpDetailProductId;

  /// SKU
  ///
  /// In en, this message translates to:
  /// **'SKU'**
  String get m53OpDetailSku;

  /// Legacy code
  ///
  /// In en, this message translates to:
  /// **'Legacy code'**
  String get m53OpDetailBarcode;

  /// Product master category
  ///
  /// In en, this message translates to:
  /// **'Product master category'**
  String get m53OpDetailCategory;

  /// Master / document supplier
  ///
  /// In en, this message translates to:
  /// **'Master / document supplier'**
  String get m53OpDetailSupplier;

  /// Supplier ID
  ///
  /// In en, this message translates to:
  /// **'Supplier ID'**
  String get m53OpDetailSupplierId;

  /// Base unit
  ///
  /// In en, this message translates to:
  /// **'Base unit'**
  String get m53OpDetailBaseUnit;

  /// Retail price
  ///
  /// In en, this message translates to:
  /// **'Retail price'**
  String get m53OpDetailRetailPriceMinor;

  /// Stock tracking
  ///
  /// In en, this message translates to:
  /// **'Stock tracking'**
  String get m53OpDetailStockTracking;

  /// Archived (1=yes)
  ///
  /// In en, this message translates to:
  /// **'Archived (1=yes)'**
  String get m53OpDetailArchived;

  /// Stocktake ID
  ///
  /// In en, this message translates to:
  /// **'Stocktake ID'**
  String get m53OpDetailStocktakeId;

  /// Inventory operation
  ///
  /// In en, this message translates to:
  /// **'Inventory operation'**
  String get m53OpDetailOperationId;

  /// Posted time
  ///
  /// In en, this message translates to:
  /// **'Posted time'**
  String get m53OpDetailPostedAt;

  /// Reason
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get m53OpDetailReason;

  /// Actor role
  ///
  /// In en, this message translates to:
  /// **'Actor role'**
  String get m53OpDetailActorRole;

  /// Baseline time
  ///
  /// In en, this message translates to:
  /// **'Baseline time'**
  String get m53OpDetailBaselineAt;

  /// Baseline epoch
  ///
  /// In en, this message translates to:
  /// **'Baseline epoch'**
  String get m53OpDetailBaselineEpoch;

  /// Baseline quantity
  ///
  /// In en, this message translates to:
  /// **'Baseline quantity'**
  String get m53OpDetailBaselineQuantity;

  /// Final physical quantity
  ///
  /// In en, this message translates to:
  /// **'Final physical quantity'**
  String get m53OpDetailFinalQuantity;

  /// Snapshot timezone
  ///
  /// In en, this message translates to:
  /// **'Snapshot timezone'**
  String get m53OpDetailSnapshotZone;

  /// Invoice ID
  ///
  /// In en, this message translates to:
  /// **'Invoice ID'**
  String get m53OpDetailInvoiceId;

  /// Invoice date
  ///
  /// In en, this message translates to:
  /// **'Invoice date'**
  String get m53OpDetailInvoiceDate;

  /// Due date
  ///
  /// In en, this message translates to:
  /// **'Due date'**
  String get m53OpDetailDueDate;

  /// Days overdue
  ///
  /// In en, this message translates to:
  /// **'Days overdue'**
  String get m53OpDetailDaysOverdue;

  /// Status
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get m53OpDetailStatus;

  /// Credit ID
  ///
  /// In en, this message translates to:
  /// **'Credit ID'**
  String get m53OpDetailCreditId;

  /// Funds source / destination
  ///
  /// In en, this message translates to:
  /// **'Funds source / destination'**
  String get m53OpDetailSource;

  /// Event kind
  ///
  /// In en, this message translates to:
  /// **'Event kind'**
  String get m53OpDetailKind;

  /// Event date
  ///
  /// In en, this message translates to:
  /// **'Event date'**
  String get m53OpDetailEventDate;

  /// Recorded time
  ///
  /// In en, this message translates to:
  /// **'Recorded time'**
  String get m53OpDetailRecordedAt;

  /// Date basis
  ///
  /// In en, this message translates to:
  /// **'Date basis'**
  String get m53OpDetailDateBasis;

  /// Return ID
  ///
  /// In en, this message translates to:
  /// **'Return ID'**
  String get m53OpDetailReturnId;

  /// Approval date
  ///
  /// In en, this message translates to:
  /// **'Approval date'**
  String get m53OpDetailApprovedDate;

  /// Receipt ID
  ///
  /// In en, this message translates to:
  /// **'Receipt ID'**
  String get m53OpDetailReceiptId;

  /// Grouping level
  ///
  /// In en, this message translates to:
  /// **'Grouping level'**
  String get m53OpDetailGrouping;

  /// Current retail prices; average costs; tracked saleable stock only. Profit covers only complete costs.
  ///
  /// In en, this message translates to:
  /// **'Current retail prices; average costs; tracked saleable stock only. Profit covers only complete costs.'**
  String get m53OpBasisPotential;

  /// Completed stocktake snapshots; not suspected theft or current stock balances.
  ///
  /// In en, this message translates to:
  /// **'Completed stocktake snapshots; not suspected theft or current stock balances.'**
  String get m53OpBasisVariance;

  /// Current balances. Overdue debt is part of open balances.
  ///
  /// In en, this message translates to:
  /// **'Current balances. Overdue debt is part of open balances.'**
  String get m53OpBasisSupplierInvoices;

  /// Operator payment dates; reversals use the shop recording date.
  ///
  /// In en, this message translates to:
  /// **'Operator payment dates; reversals use the shop recording date.'**
  String get m53OpBasisSupplierPayments;

  /// Active approvals, effective allocations and refunds.
  ///
  /// In en, this message translates to:
  /// **'Active approvals, effective allocations and refunds.'**
  String get m53OpBasisSupplierCredits;

  /// Actual refunds and reversals by operator-entered event dates.
  ///
  /// In en, this message translates to:
  /// **'Actual refunds and reversals by operator-entered event dates.'**
  String get m53OpBasisSupplierRefunds;

  /// Actual uninvoiced receipts; these counts are not debt values.
  ///
  /// In en, this message translates to:
  /// **'Actual uninvoiced receipts; these counts are not debt values.'**
  String get m53OpBasisUnreconciled;

  /// Unapproved physical returns do not reduce debt.
  ///
  /// In en, this message translates to:
  /// **'Unapproved physical returns do not reduce debt.'**
  String get m53OpBasisPendingReturns;

  /// Tracked
  ///
  /// In en, this message translates to:
  /// **'Tracked'**
  String get m53OpValueTracked;

  /// Untracked
  ///
  /// In en, this message translates to:
  /// **'Untracked'**
  String get m53OpValueUntracked;

  /// Paid
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get m53OpValuePaid;

  /// Unpaid
  ///
  /// In en, this message translates to:
  /// **'Unpaid'**
  String get m53OpValueUnpaid;

  /// Partial
  ///
  /// In en, this message translates to:
  /// **'Partial'**
  String get m53OpValuePartial;

  /// Drawer
  ///
  /// In en, this message translates to:
  /// **'Drawer'**
  String get m53OpValueDrawer;

  /// Bank
  ///
  /// In en, this message translates to:
  /// **'Bank'**
  String get m53OpValueBank;

  /// Owner funds
  ///
  /// In en, this message translates to:
  /// **'Owner funds'**
  String get m53OpValueOwnerFunds;

  /// Original
  ///
  /// In en, this message translates to:
  /// **'Original'**
  String get m53OpValueOriginal;

  /// Reversal
  ///
  /// In en, this message translates to:
  /// **'Reversal'**
  String get m53OpValueReversal;

  /// Recorded date in the shop timezone
  ///
  /// In en, this message translates to:
  /// **'Recorded date in the shop timezone'**
  String get m53OpValueRecordedShopDate;

  /// Operator-entered event date
  ///
  /// In en, this message translates to:
  /// **'Operator-entered event date'**
  String get m53OpValueOperatorEventDate;

  /// All suppliers
  ///
  /// In en, this message translates to:
  /// **'All suppliers'**
  String get m53OpAllSuppliers;

  /// All categories
  ///
  /// In en, this message translates to:
  /// **'All categories'**
  String get m53OpAllCategories;

  /// Clean up old backups
  ///
  /// In en, this message translates to:
  /// **'Clean up old backups'**
  String get m53RetentionTitle;

  /// Only backup archives belonging to this store and installation origin are cleaned up. The active database and historical transactions are retained.
  ///
  /// In en, this message translates to:
  /// **'Only backup archives belonging to this store and installation origin are cleaned up. The active database and historical transactions are retained.'**
  String get m53RetentionHelp;

  /// Off
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get m53RetentionOff;

  /// Keep at least 7 versions
  ///
  /// In en, this message translates to:
  /// **'Keep at least 7 versions'**
  String get m53RetentionSeven;

  /// Older than 90 days
  ///
  /// In en, this message translates to:
  /// **'Older than 90 days'**
  String get m53RetentionAge90;

  /// Saved policy
  ///
  /// In en, this message translates to:
  /// **'Saved policy'**
  String get m53RetentionCurrent;

  /// Keep at least the 3 newest valid backups.
  ///
  /// In en, this message translates to:
  /// **'Keep at least the 3 newest valid backups.'**
  String get m53RetentionLocalFloor;

  /// Keep at least the 7 newest valid backups.
  ///
  /// In en, this message translates to:
  /// **'Keep at least the 7 newest valid backups.'**
  String get m53RetentionDriveFloor;

  /// Connect a Drive account on the backup page to configure Drive retention.
  ///
  /// In en, this message translates to:
  /// **'Connect a Drive account on the backup page to configure Drive retention.'**
  String get m53RetentionConnectDrive;

  /// Preview policy and counts
  ///
  /// In en, this message translates to:
  /// **'Preview policy and counts'**
  String get m53RetentionPreview;

  /// Review before activation
  ///
  /// In en, this message translates to:
  /// **'Review before activation'**
  String get m53RetentionReviewTitle;

  /// Archives checked
  ///
  /// In en, this message translates to:
  /// **'Archives checked'**
  String get m53RetentionTotal;

  /// Eligible for cleanup
  ///
  /// In en, this message translates to:
  /// **'Eligible for cleanup'**
  String get m53RetentionEligible;

  /// Retained or protected
  ///
  /// In en, this message translates to:
  /// **'Retained or protected'**
  String get m53RetentionProtected;

  /// Minimum newest valid backups
  ///
  /// In en, this message translates to:
  /// **'Minimum newest valid backups'**
  String get m53RetentionFloor;

  /// Store ID
  ///
  /// In en, this message translates to:
  /// **'Store ID'**
  String get m53RetentionStore;

  /// Installation origin
  ///
  /// In en, this message translates to:
  /// **'Installation origin'**
  String get m53RetentionOrigin;

  /// Drive account identity
  ///
  /// In en, this message translates to:
  /// **'Drive account identity'**
  String get m53RetentionAccount;

  /// Confirmation only saves the policy. Cleanup follows the next successful, validated backup, up to 30 archives per cycle. Counts may change.
  ///
  /// In en, this message translates to:
  /// **'Confirmation only saves the policy. Cleanup follows the next successful, validated backup, up to 30 archives per cycle. Counts may change.'**
  String get m53RetentionNextBackup;

  /// Save this policy
  ///
  /// In en, this message translates to:
  /// **'Save this policy'**
  String get m53RetentionConfirm;

  /// Policy saved. This action has not deleted any archives.
  ///
  /// In en, this message translates to:
  /// **'Policy saved. This action has not deleted any archives.'**
  String get m53RetentionSaved;

  /// Create the first local backup first. If backups already exist, check Owner access and reload.
  ///
  /// In en, this message translates to:
  /// **'Create the first local backup first. If backups already exist, check Owner access and reload.'**
  String get m53RetentionNeedsBackup;

  /// The preview could not be verified. Check access, recovery key, and the Drive connection if used.
  ///
  /// In en, this message translates to:
  /// **'The preview could not be verified. Check access, recovery key, and the Drive connection if used.'**
  String get m53RetentionReviewFailed;

  /// The preview changed or access expired. Review again before saving.
  ///
  /// In en, this message translates to:
  /// **'The preview changed or access expired. Review again before saving.'**
  String get m53RetentionPreviewExpired;

  /// Safety archives, pinned backups and archives still used for upload or restore remain protected. Legacy archives with unverified proof, age or recovery keys are also retained. Local and Drive status are separate.
  ///
  /// In en, this message translates to:
  /// **'Cleanup retains historical archives, safety copies, pinned backups, archives in use and archives whose proof, age or recovery key cannot be verified. Local and Drive status are separate.'**
  String get m53RetentionProtectionHelp;

  /// Local backup succeeded; cleanup was deferred because it could not be verified.
  ///
  /// In en, this message translates to:
  /// **'Local backup succeeded; cleanup was deferred because it could not be verified.'**
  String get m53RetentionDeferred;

  /// Local archives cleaned in the last cycle
  ///
  /// In en, this message translates to:
  /// **'Local archives cleaned in the last cycle'**
  String get m53RetentionLastDeleted;

  /// Protect archive from cleanup
  ///
  /// In en, this message translates to:
  /// **'Protect archive from cleanup'**
  String get m53RetentionPin;

  /// Automatically protected: safety, archive still in use, or unverified proof/key.
  ///
  /// In en, this message translates to:
  /// **'Automatically protected: safety, archive still in use, or unverified proof/key.'**
  String get m53RetentionAutoProtected;

  /// Reload
  ///
  /// In en, this message translates to:
  /// **'Reload'**
  String get m53RetentionReload;

  /// Store reset: m53ResetTitle
  ///
  /// In en, this message translates to:
  /// **'Delete all store data on this device'**
  String get m53ResetTitle;

  /// Store reset: m53ResetWarning
  ///
  /// In en, this message translates to:
  /// **'All store data on this device will be deleted, including products, transactions, customers, and settings. This cannot be undone. Create and check a backup first if you still need this data.'**
  String get m53ResetWarning;

  /// Store reset: m53ResetArchivesKept
  ///
  /// In en, this message translates to:
  /// **'Local and Google Drive backups are kept. After deletion, SkyBee returns to store setup.'**
  String get m53ResetArchivesKept;

  /// Store reset: m53ResetRecoveryReminder
  ///
  /// In en, this message translates to:
  /// **'Save the portable backup recovery code outside the app and check your copy before deleting the store. Your PIN is not the backup recovery code. Restoring a backup requires its matching code.'**
  String get m53ResetRecoveryReminder;

  /// Store reset: m53ResetMakeBackup
  ///
  /// In en, this message translates to:
  /// **'Create and check a backup'**
  String get m53ResetMakeBackup;

  /// Store reset: m53ResetSafetyBackup
  ///
  /// In en, this message translates to:
  /// **'Create a final local backup before deletion'**
  String get m53ResetSafetyBackup;

  /// Store reset: m53ResetRecoveryRequired
  ///
  /// In en, this message translates to:
  /// **'Set up a recovery code in the backup menu to create a local backup. Google Drive is also optional in that menu.'**
  String get m53ResetRecoveryRequired;

  /// Store reset: m53ResetRecoveryAcknowledged
  ///
  /// In en, this message translates to:
  /// **'I have saved and checked a copy of the recovery code outside the app.'**
  String get m53ResetRecoveryAcknowledged;

  /// Store reset: m53ResetNoRecoveryAcknowledged
  ///
  /// In en, this message translates to:
  /// **'I understand that no backup recovery code is currently configured. Older backups still need their own code.'**
  String get m53ResetNoRecoveryAcknowledged;

  /// Store reset: m53ResetNoBackupAcknowledged
  ///
  /// In en, this message translates to:
  /// **'I choose to continue without a final local backup and understand that data not backed up will be lost.'**
  String get m53ResetNoBackupAcknowledged;

  /// Store reset: m53ResetAction
  ///
  /// In en, this message translates to:
  /// **'Delete store data'**
  String get m53ResetAction;

  /// Store reset: m53ResetFinalTitle
  ///
  /// In en, this message translates to:
  /// **'Delete all store data now?'**
  String get m53ResetFinalTitle;

  /// Store reset: m53ResetChanged
  ///
  /// In en, this message translates to:
  /// **'The store has changed. Go back and review it again before deletion.'**
  String get m53ResetChanged;

  /// Store reset: m53ResetConfirmationRequired
  ///
  /// In en, this message translates to:
  /// **'Review the backup, recovery code, and deletion confirmations first.'**
  String get m53ResetConfirmationRequired;

  /// Store reset: m53ResetComplete
  ///
  /// In en, this message translates to:
  /// **'Store data has been deleted. Start setting up a new store.'**
  String get m53ResetComplete;

  /// Store reset: m53ResetOutcomeCheck
  ///
  /// In en, this message translates to:
  /// **'SkyBee could not confirm the deletion result. Before continuing, check whether your previous store opens or the setup screen appears.'**
  String get m53ResetOutcomeCheck;

  /// Store reset: m53ResetBack
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get m53ResetBack;

  /// Store reset: m53ResetRetry
  ///
  /// In en, this message translates to:
  /// **'Reload'**
  String get m53ResetRetry;

  /// Store reset: m53SetupRequired
  ///
  /// In en, this message translates to:
  /// **'Finish setting up the store first.'**
  String get m53SetupRequired;

  /// A recorded upload snapshot cannot be validated; a new explicit backup is required.
  ///
  /// In en, this message translates to:
  /// **'The previous backup is missing, changed, or could not be verified. Create a new backup. Any remaining files are kept.'**
  String get m53BackupResumeInvalid;

  /// M5.4 employee access lockout and explicit fresh owner unlock.
  ///
  /// In en, this message translates to:
  /// **'Employee access is locked. Ask the owner to unlock it in Security.'**
  String get m54EmployeeHardLocked;

  /// M5.4 employee access lockout and explicit fresh owner unlock.
  ///
  /// In en, this message translates to:
  /// **'Unblock Cashier PIN attempts'**
  String get m54UnlockCashier;

  /// M5.4 employee access lockout and explicit fresh owner unlock.
  ///
  /// In en, this message translates to:
  /// **'Unblock Warehouse PIN attempts'**
  String get m54UnlockWarehouse;

  /// M5.4 recovery mnemonic validation, no secret in error.
  ///
  /// In en, this message translates to:
  /// **'Enter exactly 24 recovery words (or the legacy 64-character hex code).'**
  String get m54RecoveryWordCount;

  /// M5.4 recovery mnemonic validation, no secret in error.
  ///
  /// In en, this message translates to:
  /// **'An unknown word was entered. Use the English words on the recovery sheet.'**
  String get m54RecoveryWordInvalid;

  /// M5.4 recovery mnemonic validation, no secret in error.
  ///
  /// In en, this message translates to:
  /// **'Recovery checksum does not match. Check every word and its order.'**
  String get m54RecoveryChecksumInvalid;

  /// M5.4 recovery mnemonic validation, no secret in error.
  ///
  /// In en, this message translates to:
  /// **'This is not a supported SkyBee recovery QR.'**
  String get m54RecoveryQrInvalid;

  /// M5.4 product form field validation.
  ///
  /// In en, this message translates to:
  /// **'This shelf is not registered. Select an existing shelf or add a new one.'**
  String get m54ShelfNotRegistered;

  /// M5.4 product form field validation.
  ///
  /// In en, this message translates to:
  /// **'Check the value in this field.'**
  String get m54FieldInvalid;

  /// Store feature switch for warranty months on products
  ///
  /// In en, this message translates to:
  /// **'Product warranty'**
  String get m54WarrantyFeature;

  /// Explains product warranty feature behavior
  ///
  /// In en, this message translates to:
  /// **'Record product warranty terms in months and print the end date on new receipts.'**
  String get m54WarrantyHelp;

  /// Optional whole month warranty input label
  ///
  /// In en, this message translates to:
  /// **'Warranty term (months, optional)'**
  String get m54WarrantyMonths;

  /// Invalid optional warranty term
  ///
  /// In en, this message translates to:
  /// **'Enter 1–1200 months or leave blank.'**
  String get m54WarrantyMonthsInvalid;

  /// Printer setting for the sale lookup code format
  ///
  /// In en, this message translates to:
  /// **'Receipt code format'**
  String get m54ReceiptCodeFormat;

  /// Code 128 format option
  ///
  /// In en, this message translates to:
  /// **'1D barcode (Code 128)'**
  String get m54ReceiptBarcode;

  /// QR format option
  ///
  /// In en, this message translates to:
  /// **'2D QR code'**
  String get m54ReceiptQr;

  /// Receipt format fallback help
  ///
  /// In en, this message translates to:
  /// **'Code 128 uses at least 352 printable dots. Narrower profiles print a QR code instead. You can always enter the receipt reference manually.'**
  String get m54ReceiptCodeHelp;

  /// Return quantity is missing or exceeds the remaining sale quantity
  ///
  /// In en, this message translates to:
  /// **'Select a quantity within the remaining returnable units.'**
  String get m54ReturnQuantity;

  /// Sales return reason validation
  ///
  /// In en, this message translates to:
  /// **'Enter a reason for the return (1–500 characters).'**
  String get m54ReturnReason;

  /// A return preview became stale
  ///
  /// In en, this message translates to:
  /// **'The sale balance or remaining units have changed. Review the return again.'**
  String get m54ReturnChanged;

  /// A return cannot restore saleable stock
  ///
  /// In en, this message translates to:
  /// **'This item cannot go back into saleable stock. Choose quarantine.'**
  String get m54ReturnQuarantineRequired;

  /// Legacy reversal prevented by a dependent sales return
  ///
  /// In en, this message translates to:
  /// **'This sale has a recorded return. Its original sale and payments cannot be reversed here.'**
  String get m54ReturnDependent;

  /// Sales return event label
  ///
  /// In en, this message translates to:
  /// **'Sales return'**
  String get m54SaleReturnStock;

  /// Missing, settled or zero sale refund
  ///
  /// In en, this message translates to:
  /// **'This return has no pending refund.'**
  String get m54RefundUnavailable;

  /// An actual sale refund outflow
  ///
  /// In en, this message translates to:
  /// **'Refund paid'**
  String get m54RefundSettled;

  /// M5.4 sales return UI: Choose the condition of each item being returned.
  ///
  /// In en, this message translates to:
  /// **'Choose the condition of each item being returned.'**
  String get m54ReturnConditionRequired;

  /// M5.4 sales return UI: Item condition
  ///
  /// In en, this message translates to:
  /// **'Item condition'**
  String get m54ReturnCondition;

  /// M5.4 sales return UI: Saleable
  ///
  /// In en, this message translates to:
  /// **'Saleable'**
  String get m54ReturnGood;

  /// M5.4 sales return UI: Damaged / Quarantine
  ///
  /// In en, this message translates to:
  /// **'Damaged / Quarantine'**
  String get m54ReturnQuarantine;

  /// M5.4 sales return UI: Sold
  ///
  /// In en, this message translates to:
  /// **'Sold'**
  String get m54ReturnSold;

  /// M5.4 sales return UI: Returnable
  ///
  /// In en, this message translates to:
  /// **'Returnable'**
  String get m54ReturnRemaining;

  /// M5.4 sales return UI: Warranty through
  ///
  /// In en, this message translates to:
  /// **'Warranty through'**
  String get m54WarrantyUntil;

  /// M5.4 sales return UI: Return quantity
  ///
  /// In en, this message translates to:
  /// **'Return quantity'**
  String get m54ReturnQuantityLabel;

  /// M5.4 sales return UI: Receipt code or reference
  ///
  /// In en, this message translates to:
  /// **'Receipt code or reference'**
  String get m54ReturnLookup;

  /// M5.4 sales return UI: Find sale
  ///
  /// In en, this message translates to:
  /// **'Find sale'**
  String get m54ReturnFind;

  /// M5.4 sales return UI: Original sale found.
  ///
  /// In en, this message translates to:
  /// **'Original sale found.'**
  String get m54ReturnSourceFound;

  /// M5.4 sales return UI: Return document saved
  ///
  /// In en, this message translates to:
  /// **'Return document saved'**
  String get m54ReturnSaved;

  /// M5.4 sales return UI: Debt reduction
  ///
  /// In en, this message translates to:
  /// **'Debt reduction'**
  String get m54ReturnDebtReduction;

  /// M5.4 sales return UI: Return reason
  ///
  /// In en, this message translates to:
  /// **'Return reason'**
  String get m54ReturnReasonLabel;

  /// M5.4 sales return UI: Review return
  ///
  /// In en, this message translates to:
  /// **'Review return'**
  String get m54ReturnReview;

  /// M5.4 sales return UI: Return amount
  ///
  /// In en, this message translates to:
  /// **'Return amount'**
  String get m54ReturnAmount;

  /// M5.4 sales return UI: The warranty has ended. The owner needs to approve this return.
  ///
  /// In en, this message translates to:
  /// **'The warranty has ended. The owner needs to approve this return.'**
  String get m54ReturnOwnerRequired;

  /// M5.4 sales return UI: Save return
  ///
  /// In en, this message translates to:
  /// **'Save return'**
  String get m54ReturnSave;

  /// M5.4 sales return UI: Find another receipt
  ///
  /// In en, this message translates to:
  /// **'Find another receipt'**
  String get m54ReturnAnother;

  /// M5.4 sales return UI: Refund pending
  ///
  /// In en, this message translates to:
  /// **'Refund pending'**
  String get m54RefundPending;

  /// M5.4 sales return UI: Record refund
  ///
  /// In en, this message translates to:
  /// **'Record refund'**
  String get m54RefundRecord;

  /// M5.4 sales return UI: Complete the refund with the customer, then record the method actually used.
  ///
  /// In en, this message translates to:
  /// **'Complete the refund with the customer, then record the method actually used.'**
  String get m54RefundHelp;

  /// M5.4 sales return UI: Refund method
  ///
  /// In en, this message translates to:
  /// **'Refund method'**
  String get m54RefundMethod;

  /// M5.4 sales return UI: Cash
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get m54RefundCash;

  /// M5.4 sales return UI: QRIS outside the app
  ///
  /// In en, this message translates to:
  /// **'QRIS outside the app'**
  String get m54RefundQris;

  /// M5.4 sales return UI: Transfer outside the app
  ///
  /// In en, this message translates to:
  /// **'Transfer outside the app'**
  String get m54RefundTransfer;

  /// M5.4 sales return UI: I have given this refund to the customer.
  ///
  /// In en, this message translates to:
  /// **'I have given this refund to the customer.'**
  String get m54RefundConfirmed;

  /// Local static merchant QR image settings
  ///
  /// In en, this message translates to:
  /// **'Store QRIS image'**
  String get m54QrisImageTitle;

  /// Owner QR image settings help
  ///
  /// In en, this message translates to:
  /// **'Choose your existing store QRIS image. The full image is stored privately in the store database. The cashier still checks payment manually.'**
  String get m54QrisImageHelp;

  /// No QRIS image has been configured
  ///
  /// In en, this message translates to:
  /// **'No QRIS image has been configured.'**
  String get m54QrisImageMissing;

  /// Choose a static QR image
  ///
  /// In en, this message translates to:
  /// **'Choose QRIS image'**
  String get m54QrisImageChoose;

  /// Stage removal of the static QR image
  ///
  /// In en, this message translates to:
  /// **'Remove QRIS image'**
  String get m54QrisImageRemove;

  /// The QR image settings changed while an edit was open
  ///
  /// In en, this message translates to:
  /// **'The active image changed. Reload the settings before saving.'**
  String get m54QrisImageChanged;

  /// Static QR image validation error
  ///
  /// In en, this message translates to:
  /// **'Choose a readable static image, at least 64 pixels per side and no larger than 4 MiB.'**
  String get m54QrisImageInvalid;

  /// M5.4 checkout: The rounding rule or discount changed. Review the total and change.
  ///
  /// In en, this message translates to:
  /// **'The rounding rule or discount changed. Review the total and change.'**
  String get m54RoundingChanged;

  /// M5.4 checkout: Choose a rounding increment available for this currency.
  ///
  /// In en, this message translates to:
  /// **'Choose a rounding increment available for this currency.'**
  String get m54RoundingInvalid;

  /// M5.4 checkout: Check and confirm the noncash payment again.
  ///
  /// In en, this message translates to:
  /// **'Check and confirm the noncash payment again.'**
  String get m54NonCashUnconfirmed;

  /// M5.4 checkout: Noncash payment cannot exceed the bill.
  ///
  /// In en, this message translates to:
  /// **'Noncash payment cannot exceed the bill.'**
  String get m54NonCashTooLarge;

  /// M5.4 checkout: Use Sales returns for transactions with a noncash payment.
  ///
  /// In en, this message translates to:
  /// **'Use Sales returns for transactions with a noncash payment.'**
  String get m54UseSaleReturn;

  /// M5.4 checkout: Payment method
  ///
  /// In en, this message translates to:
  /// **'Payment method'**
  String get m54CheckoutMethod;

  /// M5.4 checkout: QRIS + optional cash
  ///
  /// In en, this message translates to:
  /// **'QRIS + optional cash'**
  String get m54PayQris;

  /// M5.4 checkout: Bank transfer + optional cash
  ///
  /// In en, this message translates to:
  /// **'Bank transfer + optional cash'**
  String get m54PayTransfer;

  /// M5.4 checkout: Noncash amount
  ///
  /// In en, this message translates to:
  /// **'Noncash amount'**
  String get m54NonCashAmount;

  /// M5.4 checkout: Payment is checked manually by the cashier.
  ///
  /// In en, this message translates to:
  /// **'Payment is checked manually by the cashier.'**
  String get m54ManualPaymentNotice;

  /// M5.4 checkout: I have checked and received the payment.
  ///
  /// In en, this message translates to:
  /// **'I have checked and received the payment.'**
  String get m54ManualPaymentConfirm;

  /// M5.4 checkout: The cashier manually confirmed the noncash payment.
  ///
  /// In en, this message translates to:
  /// **'The cashier manually confirmed the noncash payment.'**
  String get m54ManualPaymentRecorded;

  /// M5.4 checkout: Total before rounding
  ///
  /// In en, this message translates to:
  /// **'Total before rounding'**
  String get m54BeforeRounding;

  /// M5.4 checkout: Cash rounding discount
  ///
  /// In en, this message translates to:
  /// **'Cash rounding discount'**
  String get m54CashRounding;

  /// M5.4 checkout: Round down the cash portion when paid in full. Noncash amounts and outstanding debt stay unchanged.
  ///
  /// In en, this message translates to:
  /// **'Round down the cash portion when paid in full. Noncash amounts and outstanding debt stay unchanged.'**
  String get m54CashRoundingHelp;

  /// M5.4 checkout: Rounding increment
  ///
  /// In en, this message translates to:
  /// **'Rounding increment'**
  String get m54RoundingStep;

  /// M5.4 checkout: Off
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get m54RoundingOff;

  /// Undo the last cash piece button action
  ///
  /// In en, this message translates to:
  /// **'Undo piece change'**
  String get m54UndoPieces;

  /// Show manual denomination count inputs
  ///
  /// In en, this message translates to:
  /// **'Enter counts manually'**
  String get m54ManualPieces;

  /// M5.4 checkout: Net cash
  ///
  /// In en, this message translates to:
  /// **'Net cash'**
  String get m54NetCash;

  /// Browse committed sales for a shop calendar date
  ///
  /// In en, this message translates to:
  /// **'Find by sale date'**
  String get m54ReturnByDate;

  /// A receipt QR was scanned in a product field
  ///
  /// In en, this message translates to:
  /// **'Use this receipt code in Sales returns.'**
  String get m54SaleReceiptOnly;

  /// Warranty write refused because the store feature is off
  ///
  /// In en, this message translates to:
  /// **'Warranty is off. Reload the form.'**
  String get m54WarrantyDisabled;

  /// Reject recovery secrets in all business barcode flows without echoing payload.
  ///
  /// In en, this message translates to:
  /// **'Use this secret QR only in store recovery.'**
  String get m54RecoveryOnly;

  /// M54 explicit owner action clears employee attempts without disabling cashier policy.
  ///
  /// In en, this message translates to:
  /// **'Block cleared. Enter the Cashier PIN to continue.'**
  String get m54EmployeeUnlocked;

  /// M54 explicit owner action clears employee attempts without disabling cashier policy.
  ///
  /// In en, this message translates to:
  /// **'Enter the owner PIN to clear Cashier attempt blocking. The Cashier lock stays enabled; old sessions are revoked.'**
  String get m54UnblockOwnerHelp;

  /// M54 cash policy and physical session state: m54CashVoluntaryOpenFirst
  ///
  /// In en, this message translates to:
  /// **'Start voluntary recording with Open cash session. Store policy does not change automatically.'**
  String get m54CashVoluntaryOpenFirst;

  /// M54 cash policy and physical session state: m54CashNextSessionRequired
  ///
  /// In en, this message translates to:
  /// **'Confirm that this change applies from the next session. Open sessions retain their original policy.'**
  String get m54CashNextSessionRequired;

  /// M54 cash policy and physical session state: m54CashNextSession
  ///
  /// In en, this message translates to:
  /// **'Apply from the next session?'**
  String get m54CashNextSession;

  /// M54 cash policy and physical session state: m54CashNextSessionHelp
  ///
  /// In en, this message translates to:
  /// **'This change applies only to the next session. Open sessions keep their mode, opening counts and history. Close them with the actual physical count.'**
  String get m54CashNextSessionHelp;

  /// M54 cash policy and physical session state: m54CashVoluntaryStoredOff
  ///
  /// In en, this message translates to:
  /// **'Store policy remains Off. The open voluntary session records cash until it is closed.'**
  String get m54CashVoluntaryStoredOff;

  /// M54 cash policy and physical session state: m54CashStoredPolicy
  ///
  /// In en, this message translates to:
  /// **'Saved policy'**
  String get m54CashStoredPolicy;

  /// M54 truthful policy form feedback after cancelled owner PIN.
  ///
  /// In en, this message translates to:
  /// **'Authentication cancelled. Policy was not saved; your selection is retained.'**
  String get m54CashAuthenticationCancelled;

  /// M54 cash policy and physical session state: m54CashSessionOpen
  ///
  /// In en, this message translates to:
  /// **'Cash session open — closing required'**
  String get m54CashSessionOpen;

  /// Cancellation of an old input intent; never an authentication grant.
  ///
  /// In en, this message translates to:
  /// **'Scan cancelled because the screen changed. Scan again in the active field.'**
  String get m54ScanRouteChanged;

  /// Feedback when the receiving route cannot accept more pending scan suffixes.
  ///
  /// In en, this message translates to:
  /// **'Scan queue full. Wait for processing to finish, then scan the last code again.'**
  String get m54ReceiptScanQueueFull;

  /// Tooltip for subtracting one input unit from a receiving draft line.
  ///
  /// In en, this message translates to:
  /// **'Decrease quantity by one unit'**
  String get m54ReceiptDecrease;

  /// Feedback after decreasing a receiving draft line quantity by one.
  ///
  /// In en, this message translates to:
  /// **'Draft quantity reduced by one unit.'**
  String get m54ReceiptQuantityChanged;

  /// Initial payment actually delivered as part of a supplier receiving draft confirmation.
  ///
  /// In en, this message translates to:
  /// **'Initial payment already handed over'**
  String get m54SupplierReceiptActual;

  /// Product form master supplier selection and archive state.
  ///
  /// In en, this message translates to:
  /// **'Choose suppliers from the suggestions. Tap a chip to mark an optional primary supplier. Receipts keep the supplier of each delivery.'**
  String get m54SupplierLinksHelp;

  /// Product form master supplier selection and archive state.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get m54SupplierLinkArchived;

  /// Supplier return stock reservation and physical quantity prompt.
  ///
  /// In en, this message translates to:
  /// **'Some stock is reserved for a supplier return. Reduce the quantity or release the reservation first.'**
  String get m54StockReservedForSupplier;

  /// Supplier return stock reservation and physical quantity prompt.
  ///
  /// In en, this message translates to:
  /// **'Review this older draft to reserve the quantity before confirming.'**
  String get m54ReturnReviewReservation;

  /// Supplier return stock reservation and physical quantity prompt.
  ///
  /// In en, this message translates to:
  /// **'Enter the physical quantity set aside'**
  String get m54ReturnCountPhysical;

  /// Supplier return preparation, physical availability, or handover label.
  ///
  /// In en, this message translates to:
  /// **'Prepare return'**
  String get m54PrepareReturn;

  /// Supplier return preparation, physical availability, or handover label.
  ///
  /// In en, this message translates to:
  /// **'Prepared returns'**
  String get m54PreparedReturns;

  /// Supplier return preparation, physical availability, or handover label.
  ///
  /// In en, this message translates to:
  /// **'Tracked stock batch'**
  String get m54PrepBatch;

  /// Supplier return preparation, physical availability, or handover label.
  ///
  /// In en, this message translates to:
  /// **'Customer return quarantine'**
  String get m54PrepQuarantine;

  /// Supplier return preparation, physical availability, or handover label.
  ///
  /// In en, this message translates to:
  /// **'Physically counted quantity'**
  String get m54PrepObserved;

  /// Supplier return preparation, physical availability, or handover label.
  ///
  /// In en, this message translates to:
  /// **'Supplier origin unknown'**
  String get m54PrepUnknownOrigin;

  /// Supplier return preparation, physical availability, or handover label.
  ///
  /// In en, this message translates to:
  /// **'Batch linked to its original receipt'**
  String get m54PrepReceiptOrigin;

  /// Supplier return preparation, physical availability, or handover label.
  ///
  /// In en, this message translates to:
  /// **'Choose the physical group set aside. A barcode identifies the product. Availability is counted by batch, quarantine, or physical observation.'**
  String get m54PrepPhysicalHelp;

  /// Supplier return preparation, physical availability, or handover label.
  ///
  /// In en, this message translates to:
  /// **'Product found'**
  String get m54PrepProductFound;

  /// Supplier return preparation, physical availability, or handover label.
  ///
  /// In en, this message translates to:
  /// **'Choose a physical group'**
  String get m54PrepChooseSource;

  /// Supplier return preparation, physical availability, or handover label.
  ///
  /// In en, this message translates to:
  /// **'Reason or note'**
  String get m54PrepReason;

  /// Supplier return preparation, physical availability, or handover label.
  ///
  /// In en, this message translates to:
  /// **'Count a separate group that you have just set aside. For goods counted before, choose the existing count record.'**
  String get m54PrepObservationHelp;

  /// Supplier return preparation, physical availability, or handover label.
  ///
  /// In en, this message translates to:
  /// **'Record a new physical group'**
  String get m54PrepObserve;

  /// Supplier return preparation, physical availability, or handover label.
  ///
  /// In en, this message translates to:
  /// **'Reference cost per unit from the receipt'**
  String get m54PrepCostReceipt;

  /// Supplier return preparation, physical availability, or handover label.
  ///
  /// In en, this message translates to:
  /// **'Reference cost per unit from return cost'**
  String get m54PrepCostReturn;

  /// Supplier return preparation, physical availability, or handover label.
  ///
  /// In en, this message translates to:
  /// **'Reference cost per unit from average stock cost'**
  String get m54PrepCostAverage;

  /// Supplier return preparation, physical availability, or handover label.
  ///
  /// In en, this message translates to:
  /// **'Reference cost per unit from the product'**
  String get m54PrepCostReference;

  /// Supplier return preparation, physical availability, or handover label.
  ///
  /// In en, this message translates to:
  /// **'Reference cost unknown'**
  String get m54PrepCostUnknown;

  /// Supplier return preparation, physical availability, or handover label.
  ///
  /// In en, this message translates to:
  /// **'Record handover'**
  String get m54PrepDispatch;

  /// Supplier return preparation, physical availability, or handover label.
  ///
  /// In en, this message translates to:
  /// **'Units handed over'**
  String get m54PrepDispatched;

  /// Supplier return preparation, physical availability, or handover label.
  ///
  /// In en, this message translates to:
  /// **'Enter the quantity the supplier actually accepted for each line. Leave it blank for goods still on hand.'**
  String get m54PrepDispatchHelp;

  /// Supplier return preparation, physical availability, or handover label.
  ///
  /// In en, this message translates to:
  /// **'Fill all quantities'**
  String get m54PrepAcceptAll;

  /// Supplier return preparation, physical availability, or handover label.
  ///
  /// In en, this message translates to:
  /// **'Reject the remainder and release its reservation'**
  String get m54PrepRejectRemaining;

  /// Supplier return preparation, physical availability, or handover label.
  ///
  /// In en, this message translates to:
  /// **'Keep the remainder reserved in the draft'**
  String get m54PrepRetainRemaining;

  /// Supplier return preparation, physical availability, or handover label.
  ///
  /// In en, this message translates to:
  /// **'Pending supplier credit claim'**
  String get m54PrepCreditClaim;

  /// Private supplier receipt photo capture, draft editing, or restore validation.
  ///
  /// In en, this message translates to:
  /// **'Receipt photos'**
  String get m54ReceiptPhotos;

  /// Private supplier receipt photo capture, draft editing, or restore validation.
  ///
  /// In en, this message translates to:
  /// **'Take receipt photo'**
  String get m54ReceiptPhotoTake;

  /// Private supplier receipt photo capture, draft editing, or restore validation.
  ///
  /// In en, this message translates to:
  /// **'Open camera preview'**
  String get m54ReceiptPhotoStart;

  /// Private supplier receipt photo capture, draft editing, or restore validation.
  ///
  /// In en, this message translates to:
  /// **'Check that the text and numbers are legible. Capture multiple pages for a long receipt.'**
  String get m54ReceiptPhotoCaptureHelp;

  /// Private supplier receipt photo capture, draft editing, or restore validation.
  ///
  /// In en, this message translates to:
  /// **'Page'**
  String get m54ReceiptPhotoPage;

  /// Private supplier receipt photo capture, draft editing, or restore validation.
  ///
  /// In en, this message translates to:
  /// **'Receipt photo preview'**
  String get m54ReceiptPhotoPreview;

  /// Private supplier receipt photo capture, draft editing, or restore validation.
  ///
  /// In en, this message translates to:
  /// **'There are no photos for this receipt.'**
  String get m54ReceiptPhotoEmpty;

  /// Private supplier receipt photo capture, draft editing, or restore validation.
  ///
  /// In en, this message translates to:
  /// **'Retake'**
  String get m54ReceiptPhotoRetake;

  /// Private supplier receipt photo capture, draft editing, or restore validation.
  ///
  /// In en, this message translates to:
  /// **'Rotate 90 degrees'**
  String get m54ReceiptPhotoRotate;

  /// Private supplier receipt photo capture, draft editing, or restore validation.
  ///
  /// In en, this message translates to:
  /// **'Remove this photo page from the receiving draft?'**
  String get m54ReceiptPhotoDeleteHelp;

  /// Private supplier receipt photo capture, draft editing, or restore validation.
  ///
  /// In en, this message translates to:
  /// **'A receipt can have up to eight photos.'**
  String get m54ReceiptPhotoLimit;

  /// Private supplier receipt photo capture, draft editing, or restore validation.
  ///
  /// In en, this message translates to:
  /// **'The photo is invalid or too large. Retake it or capture multiple pages.'**
  String get m54ReceiptPhotoInvalid;

  /// Private supplier receipt photo capture, draft editing, or restore validation.
  ///
  /// In en, this message translates to:
  /// **'The camera could not capture a photo. Try reopening the preview.'**
  String get m54ReceiptPhotoUnavailable;

  /// Private supplier receipt photo capture, draft editing, or restore validation.
  ///
  /// In en, this message translates to:
  /// **'The backup contains an invalid or detached receipt photo.'**
  String get backupReceiptPhotoInvalid;

  /// M54 purchase history: Purchase history
  ///
  /// In en, this message translates to:
  /// **'Purchase history'**
  String get m54PurchaseHistory;

  /// M54 purchase history: Not recorded
  ///
  /// In en, this message translates to:
  /// **'Not recorded'**
  String get m54PurchaseNotRecorded;

  /// M54 purchase history: Purchase price {cost} / {unit}
  ///
  /// In en, this message translates to:
  /// **'Purchase price {cost} / {unit}'**
  String m54PurchaseInputCost(String cost, String unit);

  /// M54 purchase history: Supplier {name}
  ///
  /// In en, this message translates to:
  /// **'Supplier {name}'**
  String m54PurchaseSupplier(String name);

  /// M54 purchase history: Receipt reversed
  ///
  /// In en, this message translates to:
  /// **'Receipt reversed'**
  String get m54PurchaseReversed;

  /// M54 purchase history: Total {cost}
  ///
  /// In en, this message translates to:
  /// **'Total {cost}'**
  String m54PurchaseTotal(String cost);

  /// M54 purchase history: Batch {value}
  ///
  /// In en, this message translates to:
  /// **'Batch {value}'**
  String m54PurchaseBatch(String value);

  /// M54 purchase history: Expiry {value}
  ///
  /// In en, this message translates to:
  /// **'Expiry {value}'**
  String m54PurchaseExpiry(String value);

  /// M54 purchase history: Cost per piece increased
  ///
  /// In en, this message translates to:
  /// **'Cost per piece increased'**
  String get m54PurchaseCostHigher;

  /// M54 purchase history: Cost per piece decreased
  ///
  /// In en, this message translates to:
  /// **'Cost per piece decreased'**
  String get m54PurchaseCostLower;

  /// M54 purchase history: Cost per piece unchanged
  ///
  /// In en, this message translates to:
  /// **'Cost per piece unchanged'**
  String get m54PurchaseCostUnchanged;

  /// M54: Sort by
  ///
  /// In en, this message translates to:
  /// **'Sort by'**
  String get m54WarehouseSort;

  /// M54: Stock priority
  ///
  /// In en, this message translates to:
  /// **'Stock priority'**
  String get m54WarehouseStockPriority;

  /// M54: Last managed
  ///
  /// In en, this message translates to:
  /// **'Last managed'**
  String get m54WarehouseModified;

  /// M54: Best sellers
  ///
  /// In en, this message translates to:
  /// **'Best sellers'**
  String get m54WarehousePopularity;

  /// M54: Descending order
  ///
  /// In en, this message translates to:
  /// **'Descending order'**
  String get m54SortDescending;

  /// M54: Ascending order
  ///
  /// In en, this message translates to:
  /// **'Ascending order'**
  String get m54SortAscending;

  /// M54: Favorite products
  ///
  /// In en, this message translates to:
  /// **'Favorite products'**
  String get m54CashierFavorites;

  /// M54: No sellable favorites yet. Products appear here after they sell.
  ///
  /// In en, this message translates to:
  /// **'No sellable favorites yet. Products appear here after they sell.'**
  String get m54CashierFavoritesEmpty;

  /// M54: Member transaction history
  ///
  /// In en, this message translates to:
  /// **'Member transaction history'**
  String get m54MemberHistory;

  /// M54: Choose an end date on or after the start date.
  ///
  /// In en, this message translates to:
  /// **'Choose an end date on or after the start date.'**
  String get m54MemberHistoryDateInvalid;

  /// M54: Net purchases in this period
  ///
  /// In en, this message translates to:
  /// **'Net purchases in this period'**
  String get m54MemberNetPurchases;

  /// M54: Current outstanding debt
  ///
  /// In en, this message translates to:
  /// **'Current outstanding debt'**
  String get m54MemberCurrentDebt;

  /// M54: Sale
  ///
  /// In en, this message translates to:
  /// **'Sale'**
  String get m54MemberSale;

  /// M54: Sale reversal
  ///
  /// In en, this message translates to:
  /// **'Sale reversal'**
  String get m54MemberSaleReversal;

  /// M54: Sale return
  ///
  /// In en, this message translates to:
  /// **'Sale return'**
  String get m54MemberSaleReturn;

  /// M54: Debt repayment
  ///
  /// In en, this message translates to:
  /// **'Debt repayment'**
  String get m54MemberRepayment;

  /// M54: Debt repayment reversal
  ///
  /// In en, this message translates to:
  /// **'Debt repayment reversal'**
  String get m54MemberRepaymentReversal;

  /// M54: Refund
  ///
  /// In en, this message translates to:
  /// **'Refund'**
  String get m54MemberRefund;

  /// M54: Has outstanding debt
  ///
  /// In en, this message translates to:
  /// **'Has outstanding debt'**
  String get m54MemberHasDebt;

  /// M54: Last added
  ///
  /// In en, this message translates to:
  /// **'Last added'**
  String get m54MemberLastAdded;

  /// M54: Most visits
  ///
  /// In en, this message translates to:
  /// **'Most visits'**
  String get m54MemberMostVisits;

  /// M54: Highest debt
  ///
  /// In en, this message translates to:
  /// **'Highest debt'**
  String get m54MemberHighestDebt;

  /// M54: Choose a name you will recognize. Phone numbers distinguish customers with the same name.
  ///
  /// In en, this message translates to:
  /// **'Choose a name you will recognize. Phone numbers distinguish customers with the same name.'**
  String get m54MemberNameHelp;

  /// M54: Select archived records
  ///
  /// In en, this message translates to:
  /// **'Select archived records'**
  String get m54ArchiveSelect;

  /// M54: Select all loaded records
  ///
  /// In en, this message translates to:
  /// **'Select all loaded records'**
  String get m54ArchiveSelectLoaded;

  /// M54: Selected
  ///
  /// In en, this message translates to:
  /// **'Selected'**
  String get m54ArchiveSelected;

  /// M54: Review permanent deletion
  ///
  /// In en, this message translates to:
  /// **'Review permanent deletion'**
  String get m54ArchiveReview;

  /// M54: Delete permanently
  ///
  /// In en, this message translates to:
  /// **'Delete permanently'**
  String get m54ArchiveDeleteForever;

  /// M54: Deletion cannot be undone. A local backup is recommended before continuing. Only items in the Eligible list will be deleted.
  ///
  /// In en, this message translates to:
  /// **'Deletion cannot be undone. A local backup is recommended before continuing. Only items in the Eligible list will be deleted.'**
  String get m54ArchiveIrreversible;

  /// M54: Eligible for deletion
  ///
  /// In en, this message translates to:
  /// **'Eligible for deletion'**
  String get m54ArchiveEligible;

  /// M54: Protected
  ///
  /// In en, this message translates to:
  /// **'Protected'**
  String get m54ArchiveProtected;

  /// M54: Still has physical stock or inventory value.
  ///
  /// In en, this message translates to:
  /// **'Still has physical stock or inventory value.'**
  String get m54ArchiveStockOrValue;

  /// M54: Protected because it is used by a transaction or has linked records.
  ///
  /// In en, this message translates to:
  /// **'Protected because it is used by a transaction or has linked records.'**
  String get m54ArchiveReference;

  /// M54: The archive or its linked records changed. Go back, reload the list, and review the selection again.
  ///
  /// In en, this message translates to:
  /// **'The archive or its linked records changed. Go back, reload the list, and review the selection again.'**
  String get m54ArchiveScopeChanged;

  /// M54: None of the selected records can be deleted.
  ///
  /// In en, this message translates to:
  /// **'None of the selected records can be deleted.'**
  String get m54ArchiveNoEligible;

  /// M54: Records deleted
  ///
  /// In en, this message translates to:
  /// **'Records deleted'**
  String get m54ArchiveDeleted;

  /// M54: Claim at dispatch
  ///
  /// In en, this message translates to:
  /// **'Claim at dispatch'**
  String get m54PrepCreditDeclared;

  /// M54: Supplier credit approved
  ///
  /// In en, this message translates to:
  /// **'Supplier credit approved'**
  String get m54PrepCreditApproved;

  /// M54: Open supplier credit
  ///
  /// In en, this message translates to:
  /// **'Open supplier credit'**
  String get m54PrepCreditOpen;

  /// M54: Store Recovery Sheet
  ///
  /// In en, this message translates to:
  /// **'Store Recovery Sheet'**
  String get m54RecoverySheetTitle;

  /// M54: Save recovery sheet (PDF)
  ///
  /// In en, this message translates to:
  /// **'Save recovery sheet (PDF)'**
  String get m54RecoverySheetSave;

  /// M54: Share recovery sheet
  ///
  /// In en, this message translates to:
  /// **'Share recovery sheet'**
  String get m54RecoverySheetShare;

  /// M54: This PDF contains a secret key that can restore your store backup. Save or share it only with a destination you trust. SkyBee will ask for the owner PIN before writing the PDF.
  ///
  /// In en, this message translates to:
  /// **'This PDF contains a secret key that can restore your store backup. Save or share it only with a destination you trust. SkyBee will ask for the owner PIN before writing the PDF.'**
  String get m54RecoverySheetExportWarning;

  /// M54: CONFIDENTIAL. Anyone with this sheet can restore your store backup. Keep it somewhere only you can access.
  ///
  /// In en, this message translates to:
  /// **'CONFIDENTIAL. Anyone with this sheet can restore your store backup. Keep it somewhere only you can access.'**
  String get m54RecoverySheetPaperWarning;

  /// M54: 24 recovery words
  ///
  /// In en, this message translates to:
  /// **'24 recovery words'**
  String get m54RecoverySheetWordHeading;

  /// M54: Store recovery QR
  ///
  /// In en, this message translates to:
  /// **'Store recovery QR'**
  String get m54RecoverySheetQrHeading;

  /// M54: In SkyBee, open Manage, Backup, then Restore. Select an archive for this store. Scan the QR or enter the 24 words in order, then validate the archive.
  ///
  /// In en, this message translates to:
  /// **'In SkyBee, open Manage, Backup, then Restore. Select an archive for this store. Scan the QR or enter the 24 words in order, then validate the archive.'**
  String get m54RecoverySheetInstructions;

  /// M54: Keep this sheet separately from the store backup archive.
  ///
  /// In en, this message translates to:
  /// **'Keep this sheet separately from the store backup archive.'**
  String get m54RecoverySheetFooter;

  /// M54: PDF saved and verified.
  ///
  /// In en, this message translates to:
  /// **'PDF saved and verified.'**
  String get m54RecoverySheetSaved;

  /// M54: Android share chooser opened.
  ///
  /// In en, this message translates to:
  /// **'Android share chooser opened.'**
  String get m54RecoverySheetChooserOpened;

  /// M54: Could not complete the recovery sheet action. Try again from Backup.
  ///
  /// In en, this message translates to:
  /// **'Could not complete the recovery sheet action. Try again from Backup.'**
  String get m54RecoverySheetFailed;

  /// M54: Scan recovery QR
  ///
  /// In en, this message translates to:
  /// **'Scan recovery QR'**
  String get m54ScanRecoveryQr;

  /// M54: Aim at the recovery QR for the store whose archive you selected.
  ///
  /// In en, this message translates to:
  /// **'Aim at the recovery QR for the store whose archive you selected.'**
  String get m54RecoverySheetQrHelp;

  /// M54: Recovery QR read.
  ///
  /// In en, this message translates to:
  /// **'Recovery QR read.'**
  String get m54RecoveryQrReady;

  /// M54: This recovery QR belongs to a different store. Select the matching archive.
  ///
  /// In en, this message translates to:
  /// **'This recovery QR belongs to a different store. Select the matching archive.'**
  String get m54RecoveryQrStoreMismatch;

  /// M54: Gross profit trend
  ///
  /// In en, this message translates to:
  /// **'Gross profit trend'**
  String get m54ProfitTrend;

  /// M54: Daily
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get m54ProfitDaily;

  /// M54: Weekly
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get m54ProfitWeekly;

  /// M54: Monthly
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get m54ProfitMonthly;

  /// M54: Weeks start Monday. Buckets follow the selected date range.
  ///
  /// In en, this message translates to:
  /// **'Weeks start Monday. Buckets follow the selected date range.'**
  String get m54ProfitCalendarPolicy;

  /// M54: Bars show gross profit per period. × marks incomplete cost.
  ///
  /// In en, this message translates to:
  /// **'Bars show gross profit. A dot marks a partial bar, × marks unknown profit, and a gap means no transactions. A short mark on the axis means zero profit.'**
  String get m54ProfitChartLegend;

  /// M54: Previous periods
  ///
  /// In en, this message translates to:
  /// **'Previous periods'**
  String get m54ProfitPrevious;

  /// M54: Next periods
  ///
  /// In en, this message translates to:
  /// **'Next periods'**
  String get m54ProfitNext;

  /// M54: Quarantine write-down
  ///
  /// In en, this message translates to:
  /// **'Quarantine write-down'**
  String get m54ProfitWriteDown;

  /// M54: Google is still finishing the previous request. Close its dialog if it is still open.
  ///
  /// In en, this message translates to:
  /// **'Google is still finishing the previous request. Close its dialog if it is still open.'**
  String get m54DriveSelectionBusy;

  /// M54: Google account selection was interrupted. Return to Backup and try again.
  ///
  /// In en, this message translates to:
  /// **'Google account selection was interrupted. Return to Backup and try again.'**
  String get m54DriveSelectionInterrupted;

  /// M54: Google did not return an account that could be used.
  ///
  /// In en, this message translates to:
  /// **'Google did not return an account that could be used.'**
  String get m54DriveSelectionNoAccount;

  /// M54: Drive access was not confirmed for the selected account.
  ///
  /// In en, this message translates to:
  /// **'Drive access was not confirmed for the selected account.'**
  String get m54DriveScopeUnconfirmed;

  /// M54: Google did not confirm account selection. If this appeared after choosing an account, check the OAuth configuration for this app build.
  ///
  /// In en, this message translates to:
  /// **'Google did not confirm account selection. If this appeared after choosing an account, check the OAuth configuration for this app build.'**
  String get m54DriveSelectionUnconfirmed;

  /// M54: The app's OAuth configuration was rejected. Check the client, package ID and app certificate fingerprint.
  ///
  /// In en, this message translates to:
  /// **'The app\'s OAuth configuration was rejected. Check the client, package ID and app certificate fingerprint.'**
  String get m54DriveSelectionOAuth;

  /// M54: Google sign-in services are unavailable or unconfigured on this device.
  ///
  /// In en, this message translates to:
  /// **'Google sign-in services are unavailable or unconfigured on this device.'**
  String get m54DriveProviderUnavailable;

  /// M54: Google could not authorize Drive for the selected account.
  ///
  /// In en, this message translates to:
  /// **'Google could not authorize Drive for the selected account.'**
  String get m54DriveScopeFailed;

  /// M54: Google could not complete account selection.
  ///
  /// In en, this message translates to:
  /// **'Google could not complete account selection.'**
  String get m54DriveSelectionFailed;

  /// M54: Google did not finish account selection or Drive authorization in time.
  ///
  /// In en, this message translates to:
  /// **'Google did not finish account selection or Drive authorization in time.'**
  String get m54DriveSelectionTimeout;

  /// M54: Label code format
  ///
  /// In en, this message translates to:
  /// **'Label code format'**
  String get m54LabelCodeFormat;

  /// M54: 2D QR
  ///
  /// In en, this message translates to:
  /// **'2D QR'**
  String get m54LabelQrFormat;

  /// M54: 1D barcode (Code 128)
  ///
  /// In en, this message translates to:
  /// **'1D barcode (Code 128)'**
  String get m54LabelCode128Format;

  /// M54: Code 128 prints the product’s saved barcode, including leading zeros. Use QR for a SkyBee identity that stays the same when the product barcode changes.
  ///
  /// In en, this message translates to:
  /// **'Code 128 prints the product’s saved barcode, including leading zeros. Use QR for a SkyBee identity that stays the same when the product barcode changes.'**
  String get m54LabelCode128Help;

  /// M54: Code 128 uses modules of at least two dots and a ten-module white margin on each side. Choose a label size that matches your printer and media.
  ///
  /// In en, this message translates to:
  /// **'Code 128 uses modules of at least two dots and a ten-module white margin on each side. Choose a label size that matches your printer and media.'**
  String get m54LabelCode128Media;

  /// M54: This product has no barcode suitable for Code 128. Enter a supported product barcode or choose QR.
  ///
  /// In en, this message translates to:
  /// **'This product has no barcode suitable for Code 128. Enter a supported product barcode or choose QR.'**
  String get m54LabelCode128Unavailable;

  /// M54: The barcode is too wide for this label. Use a wider label, reduce the offset, or choose QR.
  ///
  /// In en, this message translates to:
  /// **'The barcode is too wide for this label. Use a wider label, reduce the offset, or choose QR.'**
  String get m54LabelCode128DoesNotFit;

  /// M54: Google Play services is missing or disabled. Local backups remain available.
  ///
  /// In en, this message translates to:
  /// **'Google Play services is missing or disabled. Local backups remain available.'**
  String get m54DrivePlayServicesMissing;

  /// M5.5 LAN Host
  ///
  /// In en, this message translates to:
  /// **'LAN host'**
  String get m55Host;

  /// M5.5 LAN HostHelp
  ///
  /// In en, this message translates to:
  /// **'Choose the local Wi-Fi address. Checkout stays on this device. After the app exits or the phone restarts, enable the host here again.'**
  String get m55HostHelp;

  /// M5.5 LAN Warehouse
  ///
  /// In en, this message translates to:
  /// **'LAN Warehouse'**
  String get m55Warehouse;

  /// M5.5 LAN WarehouseHelp
  ///
  /// In en, this message translates to:
  /// **'Drafts are saved on this device. The host posts receipts without supplier or payment. Use the host for checkout, returns, quarantine, adjustments, suppliers and payments.'**
  String get m55WarehouseHelp;

  /// M5.5 LAN Address
  ///
  /// In en, this message translates to:
  /// **'Local IPv4 address'**
  String get m55Address;

  /// M5.5 LAN PrivateAddress
  ///
  /// In en, this message translates to:
  /// **'Use a private IPv4 address on the store network.'**
  String get m55PrivateAddress;

  /// M5.5 LAN Enable
  ///
  /// In en, this message translates to:
  /// **'Enable host'**
  String get m55Enable;

  /// M5.5 LAN Stop
  ///
  /// In en, this message translates to:
  /// **'Stop host'**
  String get m55Stop;

  /// M5.5 LAN Refresh
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get m55Refresh;

  /// M5.5 LAN Invite
  ///
  /// In en, this message translates to:
  /// **'Warehouse invitation'**
  String get m55Invite;

  /// M5.5 LAN InviteHelp
  ///
  /// In en, this message translates to:
  /// **'Scan with the Warehouse device on the same network. The invitation lasts two minutes and admits one device.'**
  String get m55InviteHelp;

  /// M5.5 LAN Scan
  ///
  /// In en, this message translates to:
  /// **'Scan host invitation'**
  String get m55Scan;

  /// M5.5 LAN Pair
  ///
  /// In en, this message translates to:
  /// **'Pair device'**
  String get m55Pair;

  /// M5.5 LAN Revoke
  ///
  /// In en, this message translates to:
  /// **'Revoke Warehouse device'**
  String get m55Revoke;

  /// M5.5 LAN SlotOccupied
  ///
  /// In en, this message translates to:
  /// **'A Warehouse device is already paired. Check its pending operations before revoking it.'**
  String get m55SlotOccupied;

  /// M5.5 LAN Access
  ///
  /// In en, this message translates to:
  /// **'Warehouse access is unavailable. Check pairing, Warehouse PIN and task policy on the host.'**
  String get m55Access;

  /// M5.5 LAN GenerationChanged
  ///
  /// In en, this message translates to:
  /// **'The host authority changed. Ask the Owner to check operations before pairing again.'**
  String get m55GenerationChanged;

  /// M5.5 LAN Unavailable
  ///
  /// In en, this message translates to:
  /// **'The host is unavailable or the operation outcome is uncertain.'**
  String get m55Unavailable;

  /// M5.5 LAN Online
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get m55Online;

  /// M5.5 LAN Offline
  ///
  /// In en, this message translates to:
  /// **'Disconnected · data may be stale'**
  String get m55Offline;

  /// M5.5 LAN Updated
  ///
  /// In en, this message translates to:
  /// **'Last refreshed'**
  String get m55Updated;

  /// M5.5 LAN FreeStock
  ///
  /// In en, this message translates to:
  /// **'Free stock'**
  String get m55FreeStock;

  /// M5.5 LAN Next
  ///
  /// In en, this message translates to:
  /// **'Next page'**
  String get m55Next;

  /// M5.5 LAN Quantity
  ///
  /// In en, this message translates to:
  /// **'Receiving quantity'**
  String get m55Quantity;

  /// M5.5 LAN Cost
  ///
  /// In en, this message translates to:
  /// **'Cost per input unit (leave blank if the host allows it)'**
  String get m55Cost;

  /// M5.5 LAN ConfirmFree
  ///
  /// In en, this message translates to:
  /// **'Confirm free goods'**
  String get m55ConfirmFree;

  /// M5.5 LAN SaveDraft
  ///
  /// In en, this message translates to:
  /// **'Save draft'**
  String get m55SaveDraft;

  /// M5.5 LAN RemoveLine
  ///
  /// In en, this message translates to:
  /// **'Remove draft line'**
  String get m55RemoveLine;

  /// M5.5 LAN Checking
  ///
  /// In en, this message translates to:
  /// **'Checking transaction status. Retry the same operation.'**
  String get m55Checking;

  /// M5.5 LAN Retry
  ///
  /// In en, this message translates to:
  /// **'Check status or retry'**
  String get m55Retry;

  /// M5.5 LAN PayloadChanged
  ///
  /// In en, this message translates to:
  /// **'The operation payload changed. Ask the Owner to check its status.'**
  String get m55PayloadChanged;

  /// M5.5 LAN Forget
  ///
  /// In en, this message translates to:
  /// **'Remove pairing and draft'**
  String get m55Forget;

  /// M5.5 LAN ForgetHelp
  ///
  /// In en, this message translates to:
  /// **'This device’s pairing and draft will be removed. The Owner can revoke access on the host.'**
  String get m55ForgetHelp;

  /// M5.5 LAN ReconcileHelp
  ///
  /// In en, this message translates to:
  /// **'Continue after the Owner has checked the operation ID and resolved its outcome. The local draft and pending ID will be removed.'**
  String get m55ReconcileHelp;

  /// M5.5 LAN OperationId
  ///
  /// In en, this message translates to:
  /// **'LAN receiving operation ID'**
  String get m55OperationId;

  /// M5.5 LAN Lookup
  ///
  /// In en, this message translates to:
  /// **'Check receiving journal'**
  String get m55Lookup;

  /// M5.5 LAN Unknown
  ///
  /// In en, this message translates to:
  /// **'This host archive cannot establish the outcome. Reconcile the receipt and stock before posting.'**
  String get m55Unknown;

  /// M5.5 LAN stock snapshot review
  ///
  /// In en, this message translates to:
  /// **'Stock or product data changed. Review the current data and save the line again to use the new revision.'**
  String get m55ReviewHelp;

  /// M5.5 active host mode guard
  ///
  /// In en, this message translates to:
  /// **'Stop the LAN host before opening LAN Warehouse on this device.'**
  String get m55HostActive;

  /// M5.5 confirmation after the Owner revokes the Warehouse device
  ///
  /// In en, this message translates to:
  /// **'Warehouse device revoked. Create a new invitation to pair again.'**
  String get m55DeviceRevoked;

  /// M5.5 generic foreground host notification
  ///
  /// In en, this message translates to:
  /// **'SkyBee LAN host'**
  String get m55HostNotificationTitle;

  /// M5.5 generic foreground host notification
  ///
  /// In en, this message translates to:
  /// **'LAN hosting is active. Open SkyBee to manage the host.'**
  String get m55HostNotificationText;

  /// Filter katalog, preferensi tampilan lokal, atau dokumentasi eksplorasi.
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get selectionTitle;

  /// Filter katalog, preferensi tampilan lokal, atau dokumentasi eksplorasi.
  ///
  /// In en, this message translates to:
  /// **'Combine these choices with AND and the current search text.'**
  String get selectionHelp;

  /// Filter katalog, preferensi tampilan lokal, atau dokumentasi eksplorasi.
  ///
  /// In en, this message translates to:
  /// **'Supplier'**
  String get selectionSupplier;

  /// Filter katalog, preferensi tampilan lokal, atau dokumentasi eksplorasi.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get selectionCategory;

  /// Filter katalog, preferensi tampilan lokal, atau dokumentasi eksplorasi.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get selectionAll;

  /// Filter katalog, preferensi tampilan lokal, atau dokumentasi eksplorasi.
  ///
  /// In en, this message translates to:
  /// **'Saved selection'**
  String get selectionChosen;

  /// Filter katalog, preferensi tampilan lokal, atau dokumentasi eksplorasi.
  ///
  /// In en, this message translates to:
  /// **'Weight / volume'**
  String get selectionMeasure;

  /// Filter katalog, preferensi tampilan lokal, atau dokumentasi eksplorasi.
  ///
  /// In en, this message translates to:
  /// **'Weight'**
  String get selectionWeight;

  /// Filter katalog, preferensi tampilan lokal, atau dokumentasi eksplorasi.
  ///
  /// In en, this message translates to:
  /// **'Volume'**
  String get selectionVolume;

  /// Filter katalog, preferensi tampilan lokal, atau dokumentasi eksplorasi.
  ///
  /// In en, this message translates to:
  /// **'Attribute unit'**
  String get selectionUnit;

  /// Filter katalog, preferensi tampilan lokal, atau dokumentasi eksplorasi.
  ///
  /// In en, this message translates to:
  /// **'Minimum'**
  String get selectionMinimum;

  /// Filter katalog, preferensi tampilan lokal, atau dokumentasi eksplorasi.
  ///
  /// In en, this message translates to:
  /// **'Maximum'**
  String get selectionMaximum;

  /// Filter katalog, preferensi tampilan lokal, atau dokumentasi eksplorasi.
  ///
  /// In en, this message translates to:
  /// **'Minimum price'**
  String get selectionMinimumPrice;

  /// Filter katalog, preferensi tampilan lokal, atau dokumentasi eksplorasi.
  ///
  /// In en, this message translates to:
  /// **'Maximum price'**
  String get selectionMaximumPrice;

  /// Filter katalog, preferensi tampilan lokal, atau dokumentasi eksplorasi.
  ///
  /// In en, this message translates to:
  /// **'The range uses the catalog retail selling price per piece. Final wholesale/promotional prices are calculated during checkout.'**
  String get selectionPriceHelp;

  /// Filter katalog, preferensi tampilan lokal, atau dokumentasi eksplorasi.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get selectionApply;

  /// Filter katalog, preferensi tampilan lokal, atau dokumentasi eksplorasi.
  ///
  /// In en, this message translates to:
  /// **'Reset filter draft'**
  String get selectionReset;

  /// Filter katalog, preferensi tampilan lokal, atau dokumentasi eksplorasi.
  ///
  /// In en, this message translates to:
  /// **'Clear all filters'**
  String get selectionClear;

  /// Filter katalog, preferensi tampilan lokal, atau dokumentasi eksplorasi.
  ///
  /// In en, this message translates to:
  /// **'Filters active'**
  String get selectionActive;

  /// Filter katalog, preferensi tampilan lokal, atau dokumentasi eksplorasi.
  ///
  /// In en, this message translates to:
  /// **'Filters apply to catalog results. Exact scans and Favorites can still select products outside the filter.'**
  String get selectionScanHelp;

  /// Filter katalog, preferensi tampilan lokal, atau dokumentasi eksplorasi.
  ///
  /// In en, this message translates to:
  /// **'No matching products. Change or clear the filters, or check the search text.'**
  String get selectionNoResults;

  /// Filter katalog, preferensi tampilan lokal, atau dokumentasi eksplorasi.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid nonnegative number with the supported unit/currency precision.'**
  String get selectionInvalid;

  /// Filter katalog, preferensi tampilan lokal, atau dokumentasi eksplorasi.
  ///
  /// In en, this message translates to:
  /// **'The minimum must not exceed the maximum.'**
  String get selectionRangeInvalid;

  /// Filter katalog, preferensi tampilan lokal, atau dokumentasi eksplorasi.
  ///
  /// In en, this message translates to:
  /// **'The selected supplier or category is no longer available. Choose again or clear that filter.'**
  String get selectionMasterUnavailable;

  /// Filter katalog, preferensi tampilan lokal, atau dokumentasi eksplorasi.
  ///
  /// In en, this message translates to:
  /// **'The store currency changed. Reopen and save the price range.'**
  String get selectionCurrencyChanged;

  /// Filter katalog, preferensi tampilan lokal, atau dokumentasi eksplorasi.
  ///
  /// In en, this message translates to:
  /// **'The master list changed. Reload the choices.'**
  String get selectionOptionsChanged;

  /// Filter katalog, preferensi tampilan lokal, atau dokumentasi eksplorasi.
  ///
  /// In en, this message translates to:
  /// **'Filtering requires an application and host update.'**
  String get selectionUnavailable;

  /// Filter katalog, preferensi tampilan lokal, atau dokumentasi eksplorasi.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearanceTitle;

  /// Filter katalog, preferensi tampilan lokal, atau dokumentasi eksplorasi.
  ///
  /// In en, this message translates to:
  /// **'Display mode'**
  String get appearanceTheme;

  /// Filter katalog, preferensi tampilan lokal, atau dokumentasi eksplorasi.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get appearanceLight;

  /// Filter katalog, preferensi tampilan lokal, atau dokumentasi eksplorasi.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get appearanceDark;

  /// Filter katalog, preferensi tampilan lokal, atau dokumentasi eksplorasi.
  ///
  /// In en, this message translates to:
  /// **'Follow system'**
  String get appearanceSystem;

  /// Filter katalog, preferensi tampilan lokal, atau dokumentasi eksplorasi.
  ///
  /// In en, this message translates to:
  /// **'Automatic by time'**
  String get appearanceScheduled;

  /// Filter katalog, preferensi tampilan lokal, atau dokumentasi eksplorasi.
  ///
  /// In en, this message translates to:
  /// **'Light mode starts'**
  String get appearanceLightStart;

  /// Filter katalog, preferensi tampilan lokal, atau dokumentasi eksplorasi.
  ///
  /// In en, this message translates to:
  /// **'Dark mode starts'**
  String get appearanceDarkStart;

  /// Filter katalog, preferensi tampilan lokal, atau dokumentasi eksplorasi.
  ///
  /// In en, this message translates to:
  /// **'Store time zone'**
  String get appearanceZone;

  /// Filter katalog, preferensi tampilan lokal, atau dokumentasi eksplorasi.
  ///
  /// In en, this message translates to:
  /// **'Light and dark start times must differ.'**
  String get appearanceTimeInvalid;

  /// Filter katalog, preferensi tampilan lokal, atau dokumentasi eksplorasi.
  ///
  /// In en, this message translates to:
  /// **'Font size'**
  String get appearanceFont;

  /// Filter katalog, preferensi tampilan lokal, atau dokumentasi eksplorasi.
  ///
  /// In en, this message translates to:
  /// **'Small'**
  String get appearanceSmall;

  /// Filter katalog, preferensi tampilan lokal, atau dokumentasi eksplorasi.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get appearanceMedium;

  /// Filter katalog, preferensi tampilan lokal, atau dokumentasi eksplorasi.
  ///
  /// In en, this message translates to:
  /// **'Large'**
  String get appearanceLarge;

  /// Teks pengaturan tampilan perangkat.
  ///
  /// In en, this message translates to:
  /// **'Restoring a shop backup keeps these choices. System text size still applies. Receipts, labels, PDFs, and exports keep their own settings.'**
  String get appearanceLocalDetails;

  /// Teks pengaturan tampilan perangkat.
  ///
  /// In en, this message translates to:
  /// **'About display settings'**
  String get appearanceLocalDetailsTitle;

  /// Teks pengaturan tampilan perangkat.
  ///
  /// In en, this message translates to:
  /// **'Color palette'**
  String get appearancePalette;

  /// Teks pengaturan tampilan perangkat.
  ///
  /// In en, this message translates to:
  /// **'Emerald'**
  String get appearancePaletteEmerald;

  /// Teks pengaturan tampilan perangkat.
  ///
  /// In en, this message translates to:
  /// **'Golden Honey'**
  String get appearancePaletteGoldenHoney;

  /// Teks pengaturan tampilan perangkat.
  ///
  /// In en, this message translates to:
  /// **'Ocean Blue'**
  String get appearancePaletteOceanBlue;

  /// Teks pengaturan tampilan perangkat.
  ///
  /// In en, this message translates to:
  /// **'Plum'**
  String get appearancePalettePlum;

  /// Teks pengaturan tampilan perangkat.
  ///
  /// In en, this message translates to:
  /// **'Royal Indigo'**
  String get appearancePaletteRoyalIndigo;

  /// Teks pengaturan tampilan perangkat.
  ///
  /// In en, this message translates to:
  /// **'Example button'**
  String get appearancePreviewAction;

  /// Teks pengaturan tampilan perangkat.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get appearancePreviewReady;

  /// Teks pengaturan tampilan perangkat.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get appearanceSaving;

  /// Filter katalog, preferensi tampilan lokal, atau dokumentasi eksplorasi.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get appearancePreview;

  /// Filter katalog, preferensi tampilan lokal, atau dokumentasi eksplorasi.
  ///
  /// In en, this message translates to:
  /// **'These settings apply to this device.'**
  String get appearanceLocalHelp;

  /// Filter katalog, preferensi tampilan lokal, atau dokumentasi eksplorasi.
  ///
  /// In en, this message translates to:
  /// **'Appearance could not be saved. Try again.'**
  String get appearanceSaveFailed;

  /// Filter katalog, preferensi tampilan lokal, atau dokumentasi eksplorasi.
  ///
  /// In en, this message translates to:
  /// **'Allow screenshots for documentation'**
  String get documentationScreenshots;

  /// Filter katalog, preferensi tampilan lokal, atau dokumentasi eksplorasi.
  ///
  /// In en, this message translates to:
  /// **'Only for the debug .skybee exploration package. Ordinary pages can be captured; secret screens remain protected.'**
  String get documentationHelp;

  /// Filter katalog, preferensi tampilan lokal, atau dokumentasi eksplorasi.
  ///
  /// In en, this message translates to:
  /// **'Synthetic secret-screen samples'**
  String get documentationSamples;

  /// Filter katalog, preferensi tampilan lokal, atau dokumentasi eksplorasi.
  ///
  /// In en, this message translates to:
  /// **'SYNTHETIC DEMO - no active PIN, recovery code or invitation.'**
  String get documentationDemoOnly;

  /// Filter katalog, preferensi tampilan lokal, atau dokumentasi eksplorasi.
  ///
  /// In en, this message translates to:
  /// **'Documentation options are available only in the debug exploration package.'**
  String get documentationDisabled;

  /// Milestone 5.6 interface label.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get m56More;

  /// Milestone 5.6 interface label.
  ///
  /// In en, this message translates to:
  /// **'Warehouse LAN connection'**
  String get m56Lan;

  /// Milestone 5.6 interface label.
  ///
  /// In en, this message translates to:
  /// **'Shelf information'**
  String get m56RackInfo;

  /// Milestone 5.6 interface label.
  ///
  /// In en, this message translates to:
  /// **'No shelf recorded'**
  String get m56RackUnavailable;

  /// Milestone 5.6 interface label.
  ///
  /// In en, this message translates to:
  /// **'Expand'**
  String get m56Expanded;

  /// Milestone 5.6 interface label.
  ///
  /// In en, this message translates to:
  /// **'Compact'**
  String get m56Compact;

  /// Milestone 5.6 interface label.
  ///
  /// In en, this message translates to:
  /// **'Scroll to see more'**
  String get m56ScrollMore;

  /// Milestone 5.6 interface label.
  ///
  /// In en, this message translates to:
  /// **'Payment shortfall'**
  String get m56CashShortfall;

  /// Milestone 5.6 interface label.
  ///
  /// In en, this message translates to:
  /// **'Record balance as debt'**
  String get m56AllowDebt;

  /// Milestone 5.6 interface label.
  ///
  /// In en, this message translates to:
  /// **'Select an eligible member to record the balance as debt.'**
  String get m56ChooseDebtMember;

  /// Milestone 5.6 interface label.
  ///
  /// In en, this message translates to:
  /// **'Split payment'**
  String get m56Split;

  /// Milestone 5.6 interface label.
  ///
  /// In en, this message translates to:
  /// **'External payment method'**
  String get m56ExternalMethod;

  /// Milestone 5.6 interface label.
  ///
  /// In en, this message translates to:
  /// **'Numpad target: Cash'**
  String get m56CashTarget;

  /// Milestone 5.6 interface label.
  ///
  /// In en, this message translates to:
  /// **'Numpad target: External payment'**
  String get m56ExternalTarget;

  /// Milestone 5.6 interface label.
  ///
  /// In en, this message translates to:
  /// **'Select an amount to choose the numpad target.'**
  String get m56ChooseTarget;

  /// Milestone 5.6 interface label.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get m56CashOnly;

  /// Milestone 5.6 interface label.
  ///
  /// In en, this message translates to:
  /// **'Save sale'**
  String get m56SaveSale;

  /// Milestone 5.6 interface label.
  ///
  /// In en, this message translates to:
  /// **'Enter the payment amount to continue.'**
  String get m56SaveNeedsAmount;

  /// Milestone 5.6 interface label.
  ///
  /// In en, this message translates to:
  /// **'Complete the payment or choose to record the balance as debt.'**
  String get m56SaveShortfall;

  /// Milestone 5.6 interface label.
  ///
  /// In en, this message translates to:
  /// **'Sellable stock'**
  String get m56Saleable;

  /// Milestone 5.6 interface label.
  ///
  /// In en, this message translates to:
  /// **'Physical stock'**
  String get m56Physical;

  /// Milestone 5.6 interface label.
  ///
  /// In en, this message translates to:
  /// **'Held / reserved'**
  String get m56Held;

  /// Milestone 5.6 interface label.
  ///
  /// In en, this message translates to:
  /// **'Cost & stock'**
  String get m56StockAndCost;

  /// Milestone 5.6 interface label.
  ///
  /// In en, this message translates to:
  /// **'Stock & other actions'**
  String get m56StockActions;

  /// Milestone 5.6 interface label.
  ///
  /// In en, this message translates to:
  /// **'History & labels'**
  String get m56HistoryActions;

  /// Milestone 5.6 interface label.
  ///
  /// In en, this message translates to:
  /// **'Size & packaging'**
  String get m56SizePackaging;

  /// Milestone 5.6 interface label.
  ///
  /// In en, this message translates to:
  /// **'Product form layout'**
  String get m56FormPreference;

  /// Milestone 5.6 interface label.
  ///
  /// In en, this message translates to:
  /// **'Detailed'**
  String get m56Detailed;

  /// Milestone 5.6 interface label.
  ///
  /// In en, this message translates to:
  /// **'Store & identity'**
  String get m56Identity;

  /// Milestone 5.6 interface label.
  ///
  /// In en, this message translates to:
  /// **'Cashier & payments'**
  String get m56CheckoutSettings;

  /// Milestone 5.6 interface label.
  ///
  /// In en, this message translates to:
  /// **'Catalog, stock & features'**
  String get m56CatalogSettings;

  /// Milestone 5.6 interface label.
  ///
  /// In en, this message translates to:
  /// **'Devices, data & security'**
  String get m56DeviceSettings;

  /// Milestone 5.6 interface label.
  ///
  /// In en, this message translates to:
  /// **'Danger zone'**
  String get m56Danger;

  /// Milestone 5.6 interface label.
  ///
  /// In en, this message translates to:
  /// **'Cashier shortcuts'**
  String get m56Shortcuts;

  /// Milestone 5.6 interface label.
  ///
  /// In en, this message translates to:
  /// **'Period totals'**
  String get m56PeriodTotals;

  /// Milestone 5.6 interface label.
  ///
  /// In en, this message translates to:
  /// **'Current balances'**
  String get m56CurrentBalances;

  /// Milestone 5.6 interface label.
  ///
  /// In en, this message translates to:
  /// **'Profit & capital'**
  String get m56ProfitCapital;

  /// Milestone 5.6 interface label.
  ///
  /// In en, this message translates to:
  /// **'Opening capital'**
  String get m56OpeningCapital;

  /// Milestone 5.6 interface label.
  ///
  /// In en, this message translates to:
  /// **'Unavailable. Opening capital by group needs a definition and a historical source.'**
  String get m56OpeningCapitalUnavailable;

  /// Milestone 5.6 interface label.
  ///
  /// In en, this message translates to:
  /// **'Current catalog category'**
  String get m56CurrentCategory;

  /// Milestone 5.6 interface label.
  ///
  /// In en, this message translates to:
  /// **'Supplier from sold batches'**
  String get m56ReceiptSupplier;

  /// Milestone 5.6 interface label.
  ///
  /// In en, this message translates to:
  /// **'Supplier unrecorded'**
  String get m56UnattributedSupplier;

  /// Milestone 5.6 interface label.
  ///
  /// In en, this message translates to:
  /// **'No category'**
  String get m56NoCategory;

  /// Milestone 5.6 interface label.
  ///
  /// In en, this message translates to:
  /// **'Low stock'**
  String get m56StockLow;

  /// Milestone 5.6 interface label.
  ///
  /// In en, this message translates to:
  /// **'Near expiry / expired'**
  String get m56ExpiryNearOrExpired;

  /// Milestone 5.6 interface label.
  ///
  /// In en, this message translates to:
  /// **'Products'**
  String get m56ReportProducts;

  /// Milestone 5.6 interface label.
  ///
  /// In en, this message translates to:
  /// **'Search categories'**
  String get m56SearchCategory;

  /// Milestone 5.6 interface label.
  ///
  /// In en, this message translates to:
  /// **'Search suppliers'**
  String get m56SearchSupplier;

  /// Milestone 5.6 interface label.
  ///
  /// In en, this message translates to:
  /// **'Operations'**
  String get m56Operations;

  /// Milestone 5.6 interface label.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get m56Owner;

  /// Milestone 5.6 interface label.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get m56Optional;

  /// Milestone 5.6 interface label.
  ///
  /// In en, this message translates to:
  /// **'Receipt required'**
  String get m56ReceiptRequired;

  /// Milestone 5.6 interface label.
  ///
  /// In en, this message translates to:
  /// **'Receipt optional'**
  String get m56ReceiptOptional;

  /// Milestone 5.6 interface label.
  ///
  /// In en, this message translates to:
  /// **'Printer not connected'**
  String get m56PrinterDisconnected;

  /// M5.6 prototype layout label.
  ///
  /// In en, this message translates to:
  /// **'Cashier'**
  String get m56CashierHeading;

  /// M5.6 prototype layout label.
  ///
  /// In en, this message translates to:
  /// **'The cart is empty. Search for a product or choose a favorite.'**
  String get m56EmptyBasket;

  /// M5.6 prototype layout label.
  ///
  /// In en, this message translates to:
  /// **'Open favorites list'**
  String get m56BrowseFavorites;

  /// M5.6 prototype layout label.
  ///
  /// In en, this message translates to:
  /// **'Product catalog'**
  String get m56CatalogHeading;

  /// M5.6 prototype layout label.
  ///
  /// In en, this message translates to:
  /// **'Identity & placement'**
  String get m56Placement;

  /// M5.6 prototype layout label.
  ///
  /// In en, this message translates to:
  /// **'Additional details'**
  String get m56AdditionalDetails;

  /// M5.6 prototype layout label.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get m56RequiredField;

  /// M5.6 prototype layout label.
  ///
  /// In en, this message translates to:
  /// **'Local warehouse'**
  String get m56LocalWarehouse;

  /// Shelves
  ///
  /// In en, this message translates to:
  /// **'Shelves'**
  String get m56ShelfTab;

  /// Promotions
  ///
  /// In en, this message translates to:
  /// **'Promotions'**
  String get m56PromoTab;

  /// Require opening quantity
  ///
  /// In en, this message translates to:
  /// **'Require opening quantity'**
  String get m56RequireStock;

  /// Require purchase cost
  ///
  /// In en, this message translates to:
  /// **'Require purchase cost'**
  String get m56RequireCost;

  /// Manage products, stock, shelves, suppliers, and promotions.
  ///
  /// In en, this message translates to:
  /// **'Manage products, stock, shelves, suppliers, and promotions.'**
  String get m56ManageWarehouseHelp;

  /// View customers, visits, and history.
  ///
  /// In en, this message translates to:
  /// **'View customers, visits, and history.'**
  String get m56ManageMembersHelp;

  /// Review sales, profit, receivables, and inventory.
  ///
  /// In en, this message translates to:
  /// **'Review sales, profit, receivables, and inventory.'**
  String get m56ManageReportsHelp;

  /// Find sales, receipts, and correction options.
  ///
  /// In en, this message translates to:
  /// **'Find sales, receipts, and correction options.'**
  String get m56ManageSalesHelp;

  /// Review cash drawer sessions and cash movements.
  ///
  /// In en, this message translates to:
  /// **'Review cash drawer sessions and cash movements.'**
  String get m56ManageSessionsHelp;

  /// Configure the cashier, catalog, and store policies.
  ///
  /// In en, this message translates to:
  /// **'Configure the cashier, catalog, and store policies.'**
  String get m56ManageSettingsHelp;

  /// Calculation rules & notes
  ///
  /// In en, this message translates to:
  /// **'Calculation rules & notes'**
  String get m56ReportMethod;

  /// Recovery & data audit tools
  ///
  /// In en, this message translates to:
  /// **'Recovery & data audit tools'**
  String get m56ReportRecovery;

  /// Report filters & view
  ///
  /// In en, this message translates to:
  /// **'Report filters & view'**
  String get m56ReportFilters;

  /// Member catalog
  ///
  /// In en, this message translates to:
  /// **'Member catalog'**
  String get m56MemberCatalog;

  /// Search name or phone number
  ///
  /// In en, this message translates to:
  /// **'Search name or phone number'**
  String get m56SearchDebt;

  /// Total active receivables
  ///
  /// In en, this message translates to:
  /// **'Total active receivables'**
  String get m56ActiveDebt;

  /// Denomination
  ///
  /// In en, this message translates to:
  /// **'Denomination'**
  String get m56CashDenomination;

  /// Number of visits or pieces
  ///
  /// In en, this message translates to:
  /// **'Count'**
  String get m56CashCount;

  /// Non-sales cash in
  ///
  /// In en, this message translates to:
  /// **'Non-sales cash in'**
  String get m56CashNonSaleIn;

  /// Count of customers shown
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one {1 customer} other {{count} customers}}'**
  String m56CustomerCount(int count);

  /// Number of visits or pieces
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one {1 visit} other {{count} visits}}'**
  String m56VisitCount(int count);

  /// Android Wi-Fi Direct connection control or status
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi Direct'**
  String get m55Direct;

  /// Android Wi-Fi Direct connection control or status
  ///
  /// In en, this message translates to:
  /// **'Start Wi-Fi Direct host'**
  String get m55DirectHost;

  /// Android Wi-Fi Direct connection control or status
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi Direct host ready. Connect Warehouse to access the shop.'**
  String get m55DirectHostReady;

  /// Android Wi-Fi Direct connection control or status
  ///
  /// In en, this message translates to:
  /// **'Connect the devices in Android, then use the SkyBee invitation or your saved shop pairing.'**
  String get m55DirectHelp;

  /// Android Wi-Fi Direct connection control or status
  ///
  /// In en, this message translates to:
  /// **'Preparing Wi-Fi Direct…'**
  String get m55DirectPreparing;

  /// Android Wi-Fi Direct connection control or status
  ///
  /// In en, this message translates to:
  /// **'Searching for devices. Select the Cashier host.'**
  String get m55DirectDiscovering;

  /// Android Wi-Fi Direct connection control or status
  ///
  /// In en, this message translates to:
  /// **'Waiting for Android connection approval…'**
  String get m55DirectApproval;

  /// Android Wi-Fi Direct connection control or status
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi Direct is unavailable on this device.'**
  String get m55DirectUnsupported;

  /// Android Wi-Fi Direct connection control or status
  ///
  /// In en, this message translates to:
  /// **'Enable Wi-Fi in Android settings, then try again.'**
  String get m55DirectWifiOff;

  /// Android Wi-Fi Direct connection control or status
  ///
  /// In en, this message translates to:
  /// **'Allow Nearby devices or Location for your Android version. Check app permissions if the prompt does not appear.'**
  String get m55DirectPermission;

  /// Android Wi-Fi Direct connection control or status
  ///
  /// In en, this message translates to:
  /// **'Enable Android Location services for Wi-Fi Direct discovery.'**
  String get m55DirectLocation;

  /// Android Wi-Fi Direct connection control or status
  ///
  /// In en, this message translates to:
  /// **'Another Wi-Fi Direct connection is active or closing. Disconnect it and try again.'**
  String get m55DirectBusy;

  /// Android Wi-Fi Direct connection control or status
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi Direct connection failed. Try again.'**
  String get m55DirectFailed;

  /// Android Wi-Fi Direct connection control or status
  ///
  /// In en, this message translates to:
  /// **'Connection timed out. Check Wi-Fi and approval on both devices.'**
  String get m55DirectTimeout;

  /// Android Wi-Fi Direct connection control or status
  ///
  /// In en, this message translates to:
  /// **'The connected device is not the selected Wi-Fi Direct host.'**
  String get m55DirectWrongOwner;

  /// Android Wi-Fi Direct connection control or status
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi Direct disconnected. Reconnect to continue.'**
  String get m55DirectDisconnected;

  /// Android Wi-Fi Direct connection control or status
  ///
  /// In en, this message translates to:
  /// **'Reconnect Wi-Fi Direct'**
  String get m55DirectReconnect;

  /// Android Wi-Fi Direct connection control or status
  ///
  /// In en, this message translates to:
  /// **'Return to router LAN'**
  String get m55DirectReturnLan;

  /// Android Wi-Fi Direct connection control or status
  ///
  /// In en, this message translates to:
  /// **'Back to connection options'**
  String get m55DirectBack;

  /// Android Wi-Fi Direct connection label
  ///
  /// In en, this message translates to:
  /// **'Device name in Wi-Fi Direct discovery'**
  String get m55DirectPeerName;

  /// Android Wi-Fi Direct connection label
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi Direct group selected. Use the SkyBee invitation to access the shop.'**
  String get m55DirectNeedsInvitation;

  /// Download the GitHub demo fixture
  ///
  /// In en, this message translates to:
  /// **'Download demo data from GitHub'**
  String get m56GithubDemoLoad;

  /// Explain the separate GitHub demo
  ///
  /// In en, this message translates to:
  /// **'Load 12 sample products and 6 sample sales into a separate test workspace. The demo Management PIN is 1111.'**
  String get m56GithubDemoHelp;

  /// Describe a GitHub demo download failure
  ///
  /// In en, this message translates to:
  /// **'The demo download failed or did not match. Check your connection and try again.'**
  String get m56GithubDemoFailed;

  /// Select the encrypted transfer archive bundled in the standalone SkyBee APK
  ///
  /// In en, this message translates to:
  /// **'Use the backup included with this APK'**
  String get m56BundledTransfer;

  /// SkyBee Kasir Web · Isolated test workspace
  ///
  /// In en, this message translates to:
  /// **'SkyBee Kasir Web · Isolated test workspace'**
  String get m56WebWorkspace;

  /// PIN help for the web workspace
  ///
  /// In en, this message translates to:
  /// **'A PIN restricts Management within the app. Cashier remains open unless you enable the optional cashier lock. Keep the recovery code separately.'**
  String get m56WebPinHelp;

  /// The workspace is open in another tab. Close that tab and retry.
  ///
  /// In en, this message translates to:
  /// **'The workspace is open in another tab. Close that tab and retry.'**
  String get m56WebBusy;

  /// Open over HTTPS or localhost in a browser that supports cross-tab storage locks.
  ///
  /// In en, this message translates to:
  /// **'Open over HTTPS or localhost in a browser that supports cross-tab storage locks.'**
  String get m56WebUnsupported;

  /// Browser storage could not be opened. Check site permissions and free space, then retry.
  ///
  /// In en, this message translates to:
  /// **'Browser storage could not be opened. Check site permissions and free space, then retry.'**
  String get m56WebStorageFailure;

  /// This feature is available in the Android edition.
  ///
  /// In en, this message translates to:
  /// **'This feature is available in the Android edition.'**
  String get m56WebNativeOnly;

  /// The receipt is available on screen. Store printers are available in the Android edition.
  ///
  /// In en, this message translates to:
  /// **'The receipt is available on screen. Store printers are available in the Android edition.'**
  String get m56WebPaper;

  /// Download started. Check the browser’s downloads.
  ///
  /// In en, this message translates to:
  /// **'Download started. Check the browser’s downloads.'**
  String get m56WebDownloadStarted;

  /// Download CSV report
  ///
  /// In en, this message translates to:
  /// **'Download CSV report'**
  String get m56WebCsv;

  /// Web workspace backup
  ///
  /// In en, this message translates to:
  /// **'Web workspace backup'**
  String get m56WebBackupTitle;

  /// This backup is for the browser test workspace. Use a separate passphrase.
  ///
  /// In en, this message translates to:
  /// **'This backup is for the browser test workspace. Use a separate passphrase.'**
  String get m56WebBackupHelp;

  /// Backup passphrase (at least 12 characters)
  ///
  /// In en, this message translates to:
  /// **'Backup passphrase (at least 12 characters)'**
  String get m56WebPassphrase;

  /// The backup could not be processed. Check the passphrase or file.
  ///
  /// In en, this message translates to:
  /// **'The backup could not be processed. Check the passphrase or file.'**
  String get m56WebBackupFailed;

  /// Restore web backup
  ///
  /// In en, this message translates to:
  /// **'Restore web backup'**
  String get m56WebBackupRestore;

  /// Replace this test workspace with the backup? The backup PIN will apply after restore.
  ///
  /// In en, this message translates to:
  /// **'Replace this test workspace with the backup? The backup PIN will apply after restore.'**
  String get m56WebBackupReplace;

  /// No description provided for @m57BackupLocalSummary.
  ///
  /// In en, this message translates to:
  /// **'Local backup'**
  String get m57BackupLocalSummary;

  /// No description provided for @m57BackupDriveSummary.
  ///
  /// In en, this message translates to:
  /// **'Google Drive'**
  String get m57BackupDriveSummary;

  /// No description provided for @m57BackupLocalEmpty.
  ///
  /// In en, this message translates to:
  /// **'No local backup yet'**
  String get m57BackupLocalEmpty;

  /// No description provided for @m57BackupSchema.
  ///
  /// In en, this message translates to:
  /// **'Schema'**
  String get m57BackupSchema;

  /// No description provided for @m57DriveConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get m57DriveConnected;

  /// No description provided for @m57DriveNotConnected.
  ///
  /// In en, this message translates to:
  /// **'Not connected'**
  String get m57DriveNotConnected;

  /// No description provided for @m57BackupLastSuccessful.
  ///
  /// In en, this message translates to:
  /// **'Last successful backup'**
  String get m57BackupLastSuccessful;

  /// No description provided for @m57BackupScheduledFor.
  ///
  /// In en, this message translates to:
  /// **'Scheduled for'**
  String get m57BackupScheduledFor;

  /// No description provided for @m57BackupLocalRestore.
  ///
  /// In en, this message translates to:
  /// **'Local Backup & Restore'**
  String get m57BackupLocalRestore;

  /// No description provided for @m57BackupCreateNow.
  ///
  /// In en, this message translates to:
  /// **'Back up locally now'**
  String get m57BackupCreateNow;

  /// No description provided for @m57BackupRestoreFile.
  ///
  /// In en, this message translates to:
  /// **'Restore from file'**
  String get m57BackupRestoreFile;

  /// No description provided for @m57BackupBattery.
  ///
  /// In en, this message translates to:
  /// **'Battery settings'**
  String get m57BackupBattery;

  /// No description provided for @m57BackupRecoveryTitle.
  ///
  /// In en, this message translates to:
  /// **'Backup Recovery Code'**
  String get m57BackupRecoveryTitle;

  /// No description provided for @m57BackupRecoveryReady.
  ///
  /// In en, this message translates to:
  /// **'Set up'**
  String get m57BackupRecoveryReady;

  /// No description provided for @m57BackupRecoveryPending.
  ///
  /// In en, this message translates to:
  /// **'Setup needed'**
  String get m57BackupRecoveryPending;

  /// No description provided for @m57BackupMode.
  ///
  /// In en, this message translates to:
  /// **'Backup mode'**
  String get m57BackupMode;

  /// No description provided for @m57BackupSafe.
  ///
  /// In en, this message translates to:
  /// **'Safe Backup'**
  String get m57BackupSafe;

  /// No description provided for @m57BackupSimple.
  ///
  /// In en, this message translates to:
  /// **'Simple Backup'**
  String get m57BackupSimple;

  /// No description provided for @m57BackupModesHelp.
  ///
  /// In en, this message translates to:
  /// **'Safe Backup is recommended. Its recovery code protects local backups, exports, and Google Drive copies. New Simple Backups can be restored on another Android device without a code. Anyone who obtains the file can access the store data. Your choice applies to future backups.'**
  String get m57BackupModesHelp;

  /// No description provided for @m57SimpleConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Switch to Simple Backup?'**
  String get m57SimpleConfirmTitle;

  /// No description provided for @m57SimpleConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'New Simple Backups can be restored without a recovery code, including after reinstalling the app or switching Android devices. Anyone who obtains the backup file can access the store data. Store backup files securely and share them only with people you trust. This change applies to future backups. Existing backups keep their original protection. SkyBee recommends Safe Backup for stronger confidentiality.'**
  String get m57SimpleConfirmBody;

  /// No description provided for @m57KeepSafe.
  ///
  /// In en, this message translates to:
  /// **'Keep Safe Backup'**
  String get m57KeepSafe;

  /// No description provided for @m57ChooseSimple.
  ///
  /// In en, this message translates to:
  /// **'Switch to Simple Backup'**
  String get m57ChooseSimple;

  /// No description provided for @m57SimpleKeyUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This archive needs the key from the original installation. That key is unavailable, so the archive cannot be restored here.'**
  String get m57SimpleKeyUnavailable;

  /// No description provided for @m57SimpleRestoreHint.
  ///
  /// In en, this message translates to:
  /// **'This older Simple Backup needs the key from the original installation. Select Validate archive to check whether the key can still open it.'**
  String get m57SimpleRestoreHint;

  /// No description provided for @m572LocalSafetyRestore.
  ///
  /// In en, this message translates to:
  /// **'This safety backup is protected by the key from the installation that created it.'**
  String get m572LocalSafetyRestore;

  /// No description provided for @m572PortableSimpleRestore.
  ///
  /// In en, this message translates to:
  /// **'Portable Simple Backup. No recovery code is required. Validate or preview the archive before restoring.'**
  String get m572PortableSimpleRestore;

  /// No description provided for @m572ReviewPortableSimple.
  ///
  /// In en, this message translates to:
  /// **'Review portable Simple Backup'**
  String get m572ReviewPortableSimple;

  /// No description provided for @m572PortableSimpleNotice.
  ///
  /// In en, this message translates to:
  /// **'Older Simple Backups still need their original installation key. Review and accept the new protection, then create a new backup to restore on another device without a code.'**
  String get m572PortableSimpleNotice;

  /// No description provided for @m572PortableSimpleAccept.
  ///
  /// In en, this message translates to:
  /// **'I understand and accept the risks of using Simple Backup.'**
  String get m572PortableSimpleAccept;

  /// No description provided for @m572ActiveBackupMode.
  ///
  /// In en, this message translates to:
  /// **'Active backup mode'**
  String get m572ActiveBackupMode;

  /// No description provided for @m572ActiveSimpleBackup.
  ///
  /// In en, this message translates to:
  /// **'Restore without a recovery code. Keep your backup files private.'**
  String get m572ActiveSimpleBackup;

  /// No description provided for @m572ActiveSafeBackup.
  ///
  /// In en, this message translates to:
  /// **'A recovery code or its QR is required to restore.'**
  String get m572ActiveSafeBackup;

  /// No description provided for @m57ScanQr.
  ///
  /// In en, this message translates to:
  /// **'Scan QR with camera'**
  String get m57ScanQr;

  /// No description provided for @m57CurrencyInfo.
  ///
  /// In en, this message translates to:
  /// **'Currency information'**
  String get m57CurrencyInfo;

  /// No description provided for @m57ApplyDateRange.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get m57ApplyDateRange;

  /// No description provided for @m57TourManagement.
  ///
  /// In en, this message translates to:
  /// **'You can manage store access from Store Settings.'**
  String get m57TourManagement;

  /// No description provided for @m57TourSettings.
  ///
  /// In en, this message translates to:
  /// **'Under Devices, Data & Security, open the highlighted setting to see how to divide duties.'**
  String get m57TourSettings;

  /// No description provided for @m57TourRoles.
  ///
  /// In en, this message translates to:
  /// **'Read the options below. You can return to this setting at any time.'**
  String get m57TourRoles;

  /// No description provided for @m57TourNext.
  ///
  /// In en, this message translates to:
  /// **'Continue tour'**
  String get m57TourNext;

  /// No description provided for @m57TourDismiss.
  ///
  /// In en, this message translates to:
  /// **'Skip tour'**
  String get m57TourDismiss;

  /// No description provided for @m57TourDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get m57TourDone;

  /// No description provided for @m57RoleOne.
  ///
  /// In en, this message translates to:
  /// **'One person — the Owner uses Cashier and opens all of Management with the Owner PIN.'**
  String get m57RoleOne;

  /// No description provided for @m57RoleTwo.
  ///
  /// In en, this message translates to:
  /// **'Two people — the Cashier uses the sales screen. The Owner uses the Owner PIN to open Management for stock, reports, and settings.'**
  String get m57RoleTwo;

  /// No description provided for @m57RoleThree.
  ///
  /// In en, this message translates to:
  /// **'Three people — the Cashier handles sales. The Warehouse worker uses the Warehouse PIN for stock work. The Owner still manages reports, settings, and access with the Owner PIN.'**
  String get m57RoleThree;

  /// No description provided for @m57RoleChoice.
  ///
  /// In en, this message translates to:
  /// **'Warehouse and Owner are separate choices in the three-person model because their PINs and permissions differ. The Warehouse PIN cannot open Owner reports or settings.'**
  String get m57RoleChoice;

  /// No description provided for @m57SimpleArchiveRejected.
  ///
  /// In en, this message translates to:
  /// **'This Simple Backup cannot be opened with this installation’s key, or the file is damaged.'**
  String get m57SimpleArchiveRejected;

  /// No description provided for @m57CashSessionOpen.
  ///
  /// In en, this message translates to:
  /// **'Session open'**
  String get m57CashSessionOpen;

  /// No description provided for @m58SearchProducts.
  ///
  /// In en, this message translates to:
  /// **'Search products'**
  String get m58SearchProducts;

  /// No description provided for @m58DidYouMean.
  ///
  /// In en, this message translates to:
  /// **'Did you mean'**
  String get m58DidYouMean;

  /// No description provided for @m58SimilarWords.
  ///
  /// In en, this message translates to:
  /// **'Similar words'**
  String get m58SimilarWords;

  /// No description provided for @m58SearchLater.
  ///
  /// In en, this message translates to:
  /// **'Press Search to see results.'**
  String get m58SearchLater;

  /// No description provided for @m58SearchVersion.
  ///
  /// In en, this message translates to:
  /// **'Update the host to use live search suggestions.'**
  String get m58SearchVersion;

  /// No description provided for @m581DuplicateCombination.
  ///
  /// In en, this message translates to:
  /// **'This group already has a product with the same variant, size, and distinction.'**
  String get m581DuplicateCombination;

  /// No description provided for @m581InvalidGroupLabel.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid group name or label.'**
  String get m581InvalidGroupLabel;

  /// No description provided for @m581GroupUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This product group is unavailable.'**
  String get m581GroupUnavailable;

  /// No description provided for @m581GroupBatchLimit.
  ///
  /// In en, this message translates to:
  /// **'Select up to 50 products for one group.'**
  String get m581GroupBatchLimit;

  /// No description provided for @m581GroupChanged.
  ///
  /// In en, this message translates to:
  /// **'This group changed. Reload it before saving.'**
  String get m581GroupChanged;

  /// No description provided for @m581GroupAlreadySaved.
  ///
  /// In en, this message translates to:
  /// **'This draft was already saved. Reopen the group to review it.'**
  String get m581GroupAlreadySaved;

  /// No description provided for @m581ByGroup.
  ///
  /// In en, this message translates to:
  /// **'By Group'**
  String get m581ByGroup;

  /// No description provided for @m581Groups.
  ///
  /// In en, this message translates to:
  /// **'Product Groups'**
  String get m581Groups;

  /// No description provided for @m581GroupsHelp.
  ///
  /// In en, this message translates to:
  /// **'Allow new product groups. Existing groups remain accessible.'**
  String get m581GroupsHelp;

  /// No description provided for @m581Variants.
  ///
  /// In en, this message translates to:
  /// **'Variant Attribute'**
  String get m581Variants;

  /// No description provided for @m581VariantsHelp.
  ///
  /// In en, this message translates to:
  /// **'Allow variant values on new grouped products.'**
  String get m581VariantsHelp;

  /// No description provided for @m581MultiSize.
  ///
  /// In en, this message translates to:
  /// **'Multiple Sizes'**
  String get m581MultiSize;

  /// No description provided for @m581MultiSizeHelp.
  ///
  /// In en, this message translates to:
  /// **'Allow multiple sizes in one group creation.'**
  String get m581MultiSizeHelp;

  /// No description provided for @m581AddGroup.
  ///
  /// In en, this message translates to:
  /// **'Add group'**
  String get m581AddGroup;

  /// No description provided for @m581EditGroup.
  ///
  /// In en, this message translates to:
  /// **'Edit group'**
  String get m581EditGroup;

  /// No description provided for @m581GroupName.
  ///
  /// In en, this message translates to:
  /// **'Group name'**
  String get m581GroupName;

  /// No description provided for @m581Variant.
  ///
  /// In en, this message translates to:
  /// **'Variant'**
  String get m581Variant;

  /// No description provided for @m581AddAttribute.
  ///
  /// In en, this message translates to:
  /// **'Show attribute name'**
  String get m581AddAttribute;

  /// No description provided for @m581RemoveAttribute.
  ///
  /// In en, this message translates to:
  /// **'Use the default Variant label'**
  String get m581RemoveAttribute;

  /// No description provided for @m581AttributeName.
  ///
  /// In en, this message translates to:
  /// **'Attribute name'**
  String get m581AttributeName;

  /// No description provided for @m581Assign.
  ///
  /// In en, this message translates to:
  /// **'Choose group'**
  String get m581Assign;

  /// No description provided for @m581Detach.
  ///
  /// In en, this message translates to:
  /// **'Remove from group'**
  String get m581Detach;

  /// No description provided for @m581Distinction.
  ///
  /// In en, this message translates to:
  /// **'Distinction (optional)'**
  String get m581Distinction;

  /// No description provided for @m581CreationDisabled.
  ///
  /// In en, this message translates to:
  /// **'Store settings limit group creation, variants, or multiple sizes.'**
  String get m581CreationDisabled;

  /// No description provided for @m581AddCandidate.
  ///
  /// In en, this message translates to:
  /// **'Add SKU candidate'**
  String get m581AddCandidate;

  /// No description provided for @m581SelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all candidates'**
  String get m581SelectAll;

  /// No description provided for @m581GroupSuggestions.
  ///
  /// In en, this message translates to:
  /// **'Suggest products for this group'**
  String get m581GroupSuggestions;

  /// No description provided for @m581SharedDefaults.
  ///
  /// In en, this message translates to:
  /// **'Set shared defaults'**
  String get m581SharedDefaults;

  /// No description provided for @m581GenerateCandidates.
  ///
  /// In en, this message translates to:
  /// **'Generate candidate combinations'**
  String get m581GenerateCandidates;

  /// No description provided for @m581VariantLines.
  ///
  /// In en, this message translates to:
  /// **'Variant values, one per line'**
  String get m581VariantLines;

  /// No description provided for @m581SizeLines.
  ///
  /// In en, this message translates to:
  /// **'Sizes with units, one per line'**
  String get m581SizeLines;

  /// No description provided for @m581ReviewGenerated.
  ///
  /// In en, this message translates to:
  /// **'Review each selected candidate before saving.'**
  String get m581ReviewGenerated;

  /// No description provided for @m581CandidateNeedsReview.
  ///
  /// In en, this message translates to:
  /// **'Needs review'**
  String get m581CandidateNeedsReview;

  /// No description provided for @m581ReviewCandidate.
  ///
  /// In en, this message translates to:
  /// **'Review SKU candidate'**
  String get m581ReviewCandidate;

  /// No description provided for @m581BulkPrice.
  ///
  /// In en, this message translates to:
  /// **'Change prices for selected products'**
  String get m581BulkPrice;

  /// No description provided for @m581BulkAttributes.
  ///
  /// In en, this message translates to:
  /// **'Edit selected product attributes'**
  String get m581BulkAttributes;

  /// No description provided for @m581ClearWholesale.
  ///
  /// In en, this message translates to:
  /// **'Clear wholesale price'**
  String get m581ClearWholesale;

  /// No description provided for @m581KeepAttributes.
  ///
  /// In en, this message translates to:
  /// **'Keep attributes unchanged'**
  String get m581KeepAttributes;

  /// No description provided for @m581ClearAttribute.
  ///
  /// In en, this message translates to:
  /// **'Clear this attribute'**
  String get m581ClearAttribute;

  /// No description provided for @m581ArchivedGroups.
  ///
  /// In en, this message translates to:
  /// **'Show archived groups'**
  String get m581ArchivedGroups;

  /// No description provided for @m581ArchiveGroup.
  ///
  /// In en, this message translates to:
  /// **'Archive this group'**
  String get m581ArchiveGroup;

  /// No description provided for @m581ArchiveGroupHelp.
  ///
  /// In en, this message translates to:
  /// **'The products can still be sold. Archiving keeps SKU links and history.'**
  String get m581ArchiveGroupHelp;

  /// No description provided for @storeProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'Operating modes'**
  String get storeProfileTitle;

  /// No description provided for @storeProfileSimple.
  ///
  /// In en, this message translates to:
  /// **'Simple Operations'**
  String get storeProfileSimple;

  /// No description provided for @storeProfileGrowing.
  ///
  /// In en, this message translates to:
  /// **'Growing Operations'**
  String get storeProfileGrowing;

  /// No description provided for @storeProfileAdvanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced Operations'**
  String get storeProfileAdvanced;

  /// No description provided for @storeProfileCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get storeProfileCustom;

  /// No description provided for @storeProfileTemplate.
  ///
  /// In en, this message translates to:
  /// **'Choose an operating mode'**
  String get storeProfileTemplate;

  /// No description provided for @storeProfileReset.
  ///
  /// In en, this message translates to:
  /// **'Restore mode defaults'**
  String get storeProfileReset;

  /// No description provided for @storeProfileMigrated.
  ///
  /// In en, this message translates to:
  /// **'Existing store configuration'**
  String get storeProfileMigrated;

  /// No description provided for @storeProfileAdjusted.
  ///
  /// In en, this message translates to:
  /// **'Customized'**
  String get storeProfileAdjusted;

  /// No description provided for @storeProfileIdentity.
  ///
  /// In en, this message translates to:
  /// **'Credit customer identity'**
  String get storeProfileIdentity;

  /// No description provided for @storeProfileLegacyPhone.
  ///
  /// In en, this message translates to:
  /// **'Existing phone policy'**
  String get storeProfileLegacyPhone;

  /// No description provided for @storeProfileUniqueName.
  ///
  /// In en, this message translates to:
  /// **'Unique name, optional phone'**
  String get storeProfileUniqueName;

  /// No description provided for @storeProfileRequiredPhone.
  ///
  /// In en, this message translates to:
  /// **'Unique phone required'**
  String get storeProfileRequiredPhone;

  /// No description provided for @storeProfileHiddenRequired.
  ///
  /// In en, this message translates to:
  /// **'Show a field before you require it.'**
  String get storeProfileHiddenRequired;

  /// No description provided for @storeProfileChooseTemplate.
  ///
  /// In en, this message translates to:
  /// **'Choose an operating mode first.'**
  String get storeProfileChooseTemplate;

  /// No description provided for @storeProfileKeepRecords.
  ///
  /// In en, this message translates to:
  /// **'The change keeps products, balances, and transaction history.'**
  String get storeProfileKeepRecords;

  /// No description provided for @storeProfileCostImpact.
  ///
  /// In en, this message translates to:
  /// **'Tracked products with unknown cost'**
  String get storeProfileCostImpact;

  /// No description provided for @storeProfileIdentityImpact.
  ///
  /// In en, this message translates to:
  /// **'Members needing an identity review'**
  String get storeProfileIdentityImpact;

  /// No description provided for @storeProfileMemberNameUsed.
  ///
  /// In en, this message translates to:
  /// **'Another member has this name.'**
  String get storeProfileMemberNameUsed;

  /// No description provided for @storeProfileMemberPhoneOptional.
  ///
  /// In en, this message translates to:
  /// **'Optional. Use a valid number if provided.'**
  String get storeProfileMemberPhoneOptional;

  /// No description provided for @storeProfileLegacyMember.
  ///
  /// In en, this message translates to:
  /// **'Existing member. Confirm the correct record before selecting.'**
  String get storeProfileLegacyMember;

  /// No description provided for @storeProfileSingleSize.
  ///
  /// In en, this message translates to:
  /// **'Weight or volume'**
  String get storeProfileSingleSize;

  /// No description provided for @storeProfilePurchasing.
  ///
  /// In en, this message translates to:
  /// **'Purchase cost'**
  String get storeProfilePurchasing;

  /// No description provided for @storeProfileWholesale.
  ///
  /// In en, this message translates to:
  /// **'Wholesale price'**
  String get storeProfileWholesale;

  /// No description provided for @storeProfilePackaging.
  ///
  /// In en, this message translates to:
  /// **'Multiple units'**
  String get storeProfilePackaging;

  /// No description provided for @storeProfileWarranty.
  ///
  /// In en, this message translates to:
  /// **'Warranty'**
  String get storeProfileWarranty;

  /// No description provided for @storeProfileDebts.
  ///
  /// In en, this message translates to:
  /// **'Customer credit'**
  String get storeProfileDebts;

  /// No description provided for @storeProfileReturns.
  ///
  /// In en, this message translates to:
  /// **'Sales returns'**
  String get storeProfileReturns;

  /// No description provided for @storeProfileCashAudit.
  ///
  /// In en, this message translates to:
  /// **'Detailed cash audit'**
  String get storeProfileCashAudit;

  /// No description provided for @storeProfileSupplierFinance.
  ///
  /// In en, this message translates to:
  /// **'Supplier bills and returns'**
  String get storeProfileSupplierFinance;

  /// No description provided for @storeProfileOnboardingHelp.
  ///
  /// In en, this message translates to:
  /// **'The operating mode shapes how the app works for your store. You can change it after setup.'**
  String get storeProfileOnboardingHelp;

  /// No description provided for @storeProfileLocalOwnerHelp.
  ///
  /// In en, this message translates to:
  /// **'Someone who can use this unlocked device can access ordinary store management.'**
  String get storeProfileLocalOwnerHelp;

  /// No description provided for @storeProfileUseWithoutPin.
  ///
  /// In en, this message translates to:
  /// **'Start without a PIN'**
  String get storeProfileUseWithoutPin;

  /// No description provided for @storeProfileContinueWithPin.
  ///
  /// In en, this message translates to:
  /// **'Continue to PIN setup'**
  String get storeProfileContinueWithPin;

  /// No description provided for @storeProfileContinueLocal.
  ///
  /// In en, this message translates to:
  /// **'Continue to store management'**
  String get storeProfileContinueLocal;

  /// No description provided for @storeProfileSensitiveNeedsPin.
  ///
  /// In en, this message translates to:
  /// **'Set up an owner PIN first. Then return and authenticate to perform this action.'**
  String get storeProfileSensitiveNeedsPin;

  /// No description provided for @storeProfileSetupPin.
  ///
  /// In en, this message translates to:
  /// **'Set up owner PIN'**
  String get storeProfileSetupPin;

  /// No description provided for @storeProfileRecoverySaved.
  ///
  /// In en, this message translates to:
  /// **'I saved my recovery code.'**
  String get storeProfileRecoverySaved;

  /// No description provided for @storeProfileConfirmPin.
  ///
  /// In en, this message translates to:
  /// **'Confirm PIN'**
  String get storeProfileConfirmPin;

  /// No description provided for @storeProfileSimulation.
  ///
  /// In en, this message translates to:
  /// **'Simulation'**
  String get storeProfileSimulation;

  /// No description provided for @storeProfileSimulationHelp.
  ///
  /// In en, this message translates to:
  /// **'Practice with sample products. Changes stay on this screen.'**
  String get storeProfileSimulationHelp;

  /// No description provided for @storeProfileSimulationSales.
  ///
  /// In en, this message translates to:
  /// **'Practice transactions'**
  String get storeProfileSimulationSales;

  /// No description provided for @storeProfileLocalOwnerConflict.
  ///
  /// In en, this message translates to:
  /// **'Use a single-role store and disable any LAN pairing or cashier lock that uses the owner PIN first.'**
  String get storeProfileLocalOwnerConflict;

  /// Enable routine PIN-free entry for the Owner role.
  ///
  /// In en, this message translates to:
  /// **'Start without a PIN for Owner'**
  String get managementOwnerStartWithoutPin;

  /// Enable routine PIN-free entry for the local Warehouse role.
  ///
  /// In en, this message translates to:
  /// **'Start without a PIN for Warehouse'**
  String get managementWarehouseStartWithoutPin;

  /// Turn off routine PIN-free entry for the Owner role.
  ///
  /// In en, this message translates to:
  /// **'Require a PIN for Owner'**
  String get managementOwnerRequirePin;

  /// Turn off routine PIN-free entry for the local Warehouse role.
  ///
  /// In en, this message translates to:
  /// **'Require a PIN for Warehouse'**
  String get managementWarehouseRequirePin;

  /// Status under an enabled PIN-free management entry control.
  ///
  /// In en, this message translates to:
  /// **'Routine access is open without a PIN or fingerprint.'**
  String get managementPinFreeActive;

  /// Confirmation that explains the scope of PIN-free role entry on this device.
  ///
  /// In en, this message translates to:
  /// **'Anyone who can use this unlocked device can open this role. Saved PINs and fingerprint settings are kept. Enter the current owner PIN to confirm.'**
  String get managementPinFreeConfirmation;

  /// No description provided for @storeProfileFirstProduct.
  ///
  /// In en, this message translates to:
  /// **'Add your first product'**
  String get storeProfileFirstProduct;

  /// No description provided for @storeProfileFirstSale.
  ///
  /// In en, this message translates to:
  /// **'Complete your first sale at the cashier'**
  String get storeProfileFirstSale;

  /// No description provided for @storeProfileDismissGuide.
  ///
  /// In en, this message translates to:
  /// **'Dismiss guide'**
  String get storeProfileDismissGuide;

  /// No description provided for @storeProfileFirstReceiptTip.
  ///
  /// In en, this message translates to:
  /// **'Sale saved. Set up a printer or an encrypted backup in Management.'**
  String get storeProfileFirstReceiptTip;

  /// No description provided for @storeProfileWebBackupTip.
  ///
  /// In en, this message translates to:
  /// **'Sale saved. Protect your data with an encrypted Web backup from Management.'**
  String get storeProfileWebBackupTip;

  /// No description provided for @storeProfileSearchTip.
  ///
  /// In en, this message translates to:
  /// **'Search by name, code, or barcode. Check the result before adding it.'**
  String get storeProfileSearchTip;

  /// No description provided for @storeProfileDebtTip.
  ///
  /// In en, this message translates to:
  /// **'Choose a customer to record the debt. Later repayments settle that same debt.'**
  String get storeProfileDebtTip;

  /// No description provided for @storeProfileReportTip.
  ///
  /// In en, this message translates to:
  /// **'Choose a date range to see sales, payments, and profit.'**
  String get storeProfileReportTip;

  /// No description provided for @storeProfileChecklist.
  ///
  /// In en, this message translates to:
  /// **'Setup checklist'**
  String get storeProfileChecklist;

  /// No description provided for @storeProfileGuideDone.
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get storeProfileGuideDone;

  /// No description provided for @storeProfileGuidePending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get storeProfileGuidePending;

  /// No description provided for @storeProfileAbout.
  ///
  /// In en, this message translates to:
  /// **'About SkyBee'**
  String get storeProfileAbout;

  /// No description provided for @storeProfileFeatureDisabled.
  ///
  /// In en, this message translates to:
  /// **'You can enable this feature under Operating modes.'**
  String get storeProfileFeatureDisabled;

  /// No description provided for @deepGroupAliases.
  ///
  /// In en, this message translates to:
  /// **'Group aliases, one per line'**
  String get deepGroupAliases;

  /// No description provided for @deepAliasInvalid.
  ///
  /// In en, this message translates to:
  /// **'Use up to 20 aliases with 2–80 characters each.'**
  String get deepAliasInvalid;

  /// No description provided for @deepAliasConflict.
  ///
  /// In en, this message translates to:
  /// **'This alias is already used in the catalogue.'**
  String get deepAliasConflict;

  /// No description provided for @deepGlobal.
  ///
  /// In en, this message translates to:
  /// **'Catalogue search'**
  String get deepGlobal;

  /// No description provided for @deepScoped.
  ///
  /// In en, this message translates to:
  /// **'Group search'**
  String get deepScoped;

  /// No description provided for @deepAllGroup.
  ///
  /// In en, this message translates to:
  /// **'Whole group'**
  String get deepAllGroup;

  /// No description provided for @deepOriginal.
  ///
  /// In en, this message translates to:
  /// **'Original search'**
  String get deepOriginal;

  /// No description provided for @deepBackToGroup.
  ///
  /// In en, this message translates to:
  /// **'Return to group'**
  String get deepBackToGroup;

  /// No description provided for @deepExpandTypos.
  ///
  /// In en, this message translates to:
  /// **'Check more items for typos'**
  String get deepExpandTypos;

  /// No description provided for @cashierStockEmpty.
  ///
  /// In en, this message translates to:
  /// **'Out of stock'**
  String get cashierStockEmpty;

  /// No description provided for @cashierStockExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired stock'**
  String get cashierStockExpired;

  /// No description provided for @cashierStockReserved.
  ///
  /// In en, this message translates to:
  /// **'Stock reserved'**
  String get cashierStockReserved;

  /// No description provided for @deepTypoBudgetNotice.
  ///
  /// In en, this message translates to:
  /// **'Typo matching checks a limited set of items. Try a more specific search if an item is missing.'**
  String get deepTypoBudgetNotice;

  /// No description provided for @deepLayers.
  ///
  /// In en, this message translates to:
  /// **'View product group'**
  String get deepLayers;

  /// No description provided for @deepSeeAll.
  ///
  /// In en, this message translates to:
  /// **'See all results'**
  String get deepSeeAll;

  /// No description provided for @deepWithoutValue.
  ///
  /// In en, this message translates to:
  /// **'No value'**
  String get deepWithoutValue;

  /// No description provided for @deepNarrowFacet.
  ///
  /// In en, this message translates to:
  /// **'Type to find more options.'**
  String get deepNarrowFacet;

  /// No description provided for @deepCart.
  ///
  /// In en, this message translates to:
  /// **'View cart'**
  String get deepCart;

  /// No description provided for @storeProfileRestoreDrive.
  ///
  /// In en, this message translates to:
  /// **'Restore from Google Drive'**
  String get storeProfileRestoreDrive;

  /// No description provided for @storeProfileMoreArchives.
  ///
  /// In en, this message translates to:
  /// **'Load more archives'**
  String get storeProfileMoreArchives;

  /// No description provided for @storeProfileRestoreFile.
  ///
  /// In en, this message translates to:
  /// **'Restore from a backup file'**
  String get storeProfileRestoreFile;

  /// Partial gross profit
  ///
  /// In en, this message translates to:
  /// **'Partial gross profit'**
  String get m573PartialProfit;

  /// Profit is unknown
  ///
  /// In en, this message translates to:
  /// **'Profit is unknown'**
  String get m573UnknownProfit;

  /// No transactions yet
  ///
  /// In en, this message translates to:
  /// **'No transactions yet'**
  String get m573NoActivity;

  /// Incomplete
  ///
  /// In en, this message translates to:
  /// **'Incomplete'**
  String get m573IncompleteCogs;

  /// COGS known for {percent}%
  ///
  /// In en, this message translates to:
  /// **'COGS known for {percent}%'**
  String m573KnownCoverage(String percent);

  /// Net sales with known COGS
  ///
  /// In en, this message translates to:
  /// **'Net sales with known COGS'**
  String get m573KnownSales;

  /// Net sales with unknown COGS
  ///
  /// In en, this message translates to:
  /// **'Net sales with unknown COGS'**
  String get m573UnknownSales;

  /// Known COGS
  ///
  /// In en, this message translates to:
  /// **'Known COGS'**
  String get m573KnownCogs;

  /// Sales activity with known COGS
  ///
  /// In en, this message translates to:
  /// **'Sales activity with known COGS'**
  String get m573KnownActivity;

  /// Sales activity including returns
  ///
  /// In en, this message translates to:
  /// **'Sales activity including returns'**
  String get m573SalesActivity;

  /// Profit uses sales and returns with known COGS. Unknown costs are excluded from the calculation.
  ///
  /// In en, this message translates to:
  /// **'Profit uses sales and returns with known COGS. Unknown costs are excluded from the calculation.'**
  String get m573PartialExplanation;

  /// COGS details
  ///
  /// In en, this message translates to:
  /// **'COGS details'**
  String get m573ProfitDetails;

  /// Period gross profit
  ///
  /// In en, this message translates to:
  /// **'Period gross profit'**
  String get m573ProfitResult;

  /// COGS coverage (%)
  ///
  /// In en, this message translates to:
  /// **'COGS coverage (%)'**
  String get m573CoveragePercent;

  /// Gross profit status
  ///
  /// In en, this message translates to:
  /// **'Gross profit status'**
  String get m573ProfitStatus;

  /// Group search
  ///
  /// In en, this message translates to:
  /// **'Group search'**
  String get m573GroupSearch;

  /// Share receipt
  ///
  /// In en, this message translates to:
  /// **'Share receipt'**
  String get m59ShareReceipt;

  /// Download receipt
  ///
  /// In en, this message translates to:
  /// **'Download receipt'**
  String get m59DownloadReceipt;

  /// Receipt text
  ///
  /// In en, this message translates to:
  /// **'Receipt text'**
  String get m59ReceiptText;

  /// Receipt PDF
  ///
  /// In en, this message translates to:
  /// **'Receipt PDF'**
  String get m59ReceiptPdf;

  /// Could not prepare or open the digital receipt. Try again.
  ///
  /// In en, this message translates to:
  /// **'Could not prepare or open the digital receipt. Try again.'**
  String get m59ShareFailed;

  /// Invalid file. Use XLSX or UTF-8 CSV/TSV.
  ///
  /// In en, this message translates to:
  /// **'Invalid file. Use XLSX or UTF-8 CSV/TSV.'**
  String get m59InvalidFile;

  /// The file or selection exceeds the limit. Split the data into smaller files.
  ///
  /// In en, this message translates to:
  /// **'The file or selection exceeds the limit. Split the data into smaller files.'**
  String get m59FileLimit;

  /// Save a copy as UTF-8 CSV and try again.
  ///
  /// In en, this message translates to:
  /// **'Save a copy as UTF-8 CSV and try again.'**
  String get m59Encoding;

  /// The data or access changed. Open and review again.
  ///
  /// In en, this message translates to:
  /// **'The data or access changed. Open and review again.'**
  String get m59ReviewAgain;

  /// Catalog import and export
  ///
  /// In en, this message translates to:
  /// **'Catalog import and export'**
  String get m59CatalogTransfer;

  /// Choose XLSX, CSV, or TSV
  ///
  /// In en, this message translates to:
  /// **'Choose XLSX, CSV, or TSV'**
  String get m59PickFile;

  /// Worksheet
  ///
  /// In en, this message translates to:
  /// **'Worksheet'**
  String get m59Worksheet;

  /// Header row
  ///
  /// In en, this message translates to:
  /// **'Header row'**
  String get m59Header;

  /// Column mapping
  ///
  /// In en, this message translates to:
  /// **'Column mapping'**
  String get m59Mapping;

  /// Ignore column
  ///
  /// In en, this message translates to:
  /// **'Ignore column'**
  String get m59Ignore;

  /// Suggested from the header and samples
  ///
  /// In en, this message translates to:
  /// **'Suggested from the header and samples'**
  String get m59Suggested;

  /// Confirm mapping and preview
  ///
  /// In en, this message translates to:
  /// **'Confirm mapping and preview'**
  String get m59ReviewMapping;

  /// Number format in the file
  ///
  /// In en, this message translates to:
  /// **'Number format in the file'**
  String get m59NumberFormat;

  /// Check for ambiguity
  ///
  /// In en, this message translates to:
  /// **'Check for ambiguity'**
  String get m59Neutral;

  /// Indonesian · 12.500,00
  ///
  /// In en, this message translates to:
  /// **'Indonesian · 12.500,00'**
  String get m59Indonesian;

  /// English · 12,500.00
  ///
  /// In en, this message translates to:
  /// **'English · 12,500.00'**
  String get m59English;

  /// Date order in the file
  ///
  /// In en, this message translates to:
  /// **'Date order in the file'**
  String get m59DateOrder;

  /// Day / month / year
  ///
  /// In en, this message translates to:
  /// **'Day / month / year'**
  String get m59DayFirst;

  /// Month / day / year
  ///
  /// In en, this message translates to:
  /// **'Month / day / year'**
  String get m59MonthFirst;

  /// Post opening stock from the file for new products in base units
  ///
  /// In en, this message translates to:
  /// **'Post opening stock from the file for new products in base units'**
  String get m59OpeningStock;

  /// I reviewed the rows with a confirmed zero purchase cost
  ///
  /// In en, this message translates to:
  /// **'I reviewed the rows with a confirmed zero purchase cost'**
  String get m59ConfirmZero;

  /// Use reviewed cached formula values
  ///
  /// In en, this message translates to:
  /// **'Use reviewed cached formula values'**
  String get m59CacheFormula;

  /// The file contains formulas. Preview uses their cached values only with your approval.
  ///
  /// In en, this message translates to:
  /// **'The file contains formulas. Preview uses their cached values only with your approval.'**
  String get m59CacheWarning;

  /// Import preview
  ///
  /// In en, this message translates to:
  /// **'Import preview'**
  String get m59Preview;

  /// New
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get m59NewRow;

  /// Existing, will skip
  ///
  /// In en, this message translates to:
  /// **'Existing, will skip'**
  String get m59Existing;

  /// Needs correction
  ///
  /// In en, this message translates to:
  /// **'Needs correction'**
  String get m59Problem;

  /// Ready to post
  ///
  /// In en, this message translates to:
  /// **'Ready to post'**
  String get m59Ready;

  /// Post import
  ///
  /// In en, this message translates to:
  /// **'Post import'**
  String get m59Commit;

  /// Rows posted
  ///
  /// In en, this message translates to:
  /// **'Rows posted'**
  String get m59Added;

  /// Row
  ///
  /// In en, this message translates to:
  /// **'Row'**
  String get m59Row;

  /// Show problems
  ///
  /// In en, this message translates to:
  /// **'Show problems'**
  String get m59ShowProblems;

  /// Download empty template
  ///
  /// In en, this message translates to:
  /// **'Download empty template'**
  String get m59Template;

  /// Export active catalog
  ///
  /// In en, this message translates to:
  /// **'Export active catalog'**
  String get m59Export;

  /// File format
  ///
  /// In en, this message translates to:
  /// **'File format'**
  String get m59FileFormat;

  /// Data type
  ///
  /// In en, this message translates to:
  /// **'Data type'**
  String get m59DataType;

  /// Invalid or ambiguous value
  ///
  /// In en, this message translates to:
  /// **'Invalid or ambiguous value'**
  String get m59Value;

  /// Excel may have lost leading zeros or digits. Correct the source as text.
  ///
  /// In en, this message translates to:
  /// **'Excel may have lost leading zeros or digits. Correct the source as text.'**
  String get m59NumericIdentifier;

  /// Repeated identity in file
  ///
  /// In en, this message translates to:
  /// **'Repeated identity in file'**
  String get m59FileDuplicate;

  /// Identity points to different or archived records
  ///
  /// In en, this message translates to:
  /// **'Identity points to different or archived records'**
  String get m59Conflict;

  /// Required field is missing or unmapped
  ///
  /// In en, this message translates to:
  /// **'Required field is missing or unmapped'**
  String get m59Missing;

  /// The current store configuration cannot represent this field or value
  ///
  /// In en, this message translates to:
  /// **'The current store configuration cannot represent this field or value'**
  String get m59Unsupported;

  /// Provide a SKU or barcode to match a later import
  ///
  /// In en, this message translates to:
  /// **'Provide a SKU or barcode to match a later import'**
  String get m59IdentityRequired;

  /// A related record has multiple matches
  ///
  /// In en, this message translates to:
  /// **'A related record has multiple matches'**
  String get m59MasterAmbiguous;

  /// Confirm stock quantities use the displayed base unit
  ///
  /// In en, this message translates to:
  /// **'Confirm stock quantities use the displayed base unit'**
  String get m59ExplicitUnit;

  /// Download issue report
  ///
  /// In en, this message translates to:
  /// **'Download issue report'**
  String get m59ReportIssues;

  /// Check the worksheet, prices, units and quantities shown.
  ///
  /// In en, this message translates to:
  /// **'Check the worksheet, prices, units and quantities shown.'**
  String get m59ConfirmImport;

  /// Save local mapping
  ///
  /// In en, this message translates to:
  /// **'Save local mapping'**
  String get m59ProfileSave;

  /// Load local mapping
  ///
  /// In en, this message translates to:
  /// **'Load local mapping'**
  String get m59ProfileLoad;

  /// There is no saved mapping for this header pattern.
  ///
  /// In en, this message translates to:
  /// **'There is no saved mapping for this header pattern.'**
  String get m59ProfileMissing;

  /// XLSX, CSV and TSV files are read locally. Convert other formats to one of these before importing.
  ///
  /// In en, this message translates to:
  /// **'XLSX, CSV and TSV files are read locally. Convert other formats to one of these before importing.'**
  String get m59Formats;

  /// There are no rows to process.
  ///
  /// In en, this message translates to:
  /// **'There are no rows to process.'**
  String get m59NoRows;

  /// Catalog exports include active records.
  ///
  /// In en, this message translates to:
  /// **'Catalog exports include active records.'**
  String get m59Archived;

  /// Catalog base units
  ///
  /// In en, this message translates to:
  /// **'Catalog base units'**
  String get m59BasicUnits;

  /// Update matched product attributes
  ///
  /// In en, this message translates to:
  /// **'Update matched product attributes'**
  String get m59UpdateExisting;

  /// Active products and master records. History, financial balances and batches are excluded.
  ///
  /// In en, this message translates to:
  /// **'Active products and master records. History, financial balances and batches are excluded.'**
  String get m59ExportScope;

  /// Create and verify a local backup before updating existing products.
  ///
  /// In en, this message translates to:
  /// **'Create and verify a local backup before updating existing products.'**
  String get m59ConfirmBackup;

  /// Posting failed. This group of rows rolled back.
  ///
  /// In en, this message translates to:
  /// **'Posting failed. This group of rows rolled back.'**
  String get m59FailedRow;

  /// Will update
  ///
  /// In en, this message translates to:
  /// **'Will update'**
  String get m59Updated;

  /// Stop import
  ///
  /// In en, this message translates to:
  /// **'Stop import'**
  String get m59CancelJob;

  /// Stock is posted only when you select opening stock for new products.
  ///
  /// In en, this message translates to:
  /// **'Stock is posted only when you select opening stock for new products.'**
  String get m59CatalogOnly;

  /// Indonesian headers
  ///
  /// In en, this message translates to:
  /// **'Indonesian headers'**
  String get m59IdHeader;

  /// English headers
  ///
  /// In en, this message translates to:
  /// **'English headers'**
  String get m59EnHeader;

  /// Products
  ///
  /// In en, this message translates to:
  /// **'Products'**
  String get m59TypeProducts;

  /// Categories
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get m59TypeCategories;

  /// Suppliers
  ///
  /// In en, this message translates to:
  /// **'Suppliers'**
  String get m59TypeSuppliers;

  /// Shelves
  ///
  /// In en, this message translates to:
  /// **'Shelves'**
  String get m59TypeShelves;

  /// Members
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get m59TypeMembers;

  /// Product groups
  ///
  /// In en, this message translates to:
  /// **'Product groups'**
  String get m59TypeGroups;

  /// Review or choose the mapping manually
  ///
  /// In en, this message translates to:
  /// **'Review or choose the mapping manually'**
  String get m59ManualMapping;

  /// I verified that blank opening stock means zero for new tracked products
  ///
  /// In en, this message translates to:
  /// **'I verified that blank opening stock means zero for new tracked products'**
  String get m59EmptyStock;

  /// Review next rows
  ///
  /// In en, this message translates to:
  /// **'Review next rows'**
  String get m59NextRows;

  /// Use this header row
  ///
  /// In en, this message translates to:
  /// **'Use this header row'**
  String get m59ApplyHeader;

  /// CSV delimiter
  ///
  /// In en, this message translates to:
  /// **'CSV delimiter'**
  String get m59Delimiter;

  /// Detect automatically
  ///
  /// In en, this message translates to:
  /// **'Detect automatically'**
  String get m59AutoDelimiter;

  /// Comma
  ///
  /// In en, this message translates to:
  /// **'Comma'**
  String get m59Comma;

  /// Semicolon
  ///
  /// In en, this message translates to:
  /// **'Semicolon'**
  String get m59Semicolon;

  /// Tab
  ///
  /// In en, this message translates to:
  /// **'Tab'**
  String get m59Tab;

  /// Posted during this import session
  ///
  /// In en, this message translates to:
  /// **'Posted during this import session'**
  String get m59PostedRows;

  /// This page has no issues.
  ///
  /// In en, this message translates to:
  /// **'This page has no issues.'**
  String get m59NoImportIssues;

  /// Previous columns
  ///
  /// In en, this message translates to:
  /// **'Previous columns'**
  String get m59PagePrevious;

  /// Next columns
  ///
  /// In en, this message translates to:
  /// **'Next columns'**
  String get m59PageNext;

  /// Before
  ///
  /// In en, this message translates to:
  /// **'Before'**
  String get m59Before;

  /// Reviewed data
  ///
  /// In en, this message translates to:
  /// **'Reviewed data'**
  String get m59After;

  /// Maximum rows in a catalog preview page.
  ///
  /// In en, this message translates to:
  /// **'Review up to 100 rows on this page before posting.'**
  String get m59SelectedPage;

  /// Explains the catalog write boundaries and recovery before confirmation.
  ///
  /// In en, this message translates to:
  /// **'Rows are saved in groups of up to two. Completed groups stay saved if posting stops. Review this page again to continue.'**
  String get m59CommitGroups;

  /// Could not open the file. Check its permissions, size and format.
  ///
  /// In en, this message translates to:
  /// **'Could not open the file. Check its permissions, size and format.'**
  String get m59FileReadFailed;

  /// Pending catalog input after choosing a local file.
  ///
  /// In en, this message translates to:
  /// **'File selected. Open it to review the catalog.'**
  String get m59SelectedInput;

  /// Open a catalog input after owner authorization.
  ///
  /// In en, this message translates to:
  /// **'Open selected file'**
  String get m59OpenSelection;

  /// Catalog export write or readback failure.
  ///
  /// In en, this message translates to:
  /// **'Could not verify the saved file. Choose the destination again.'**
  String get m59FileWriteFailed;

  /// Success after the Android document provider readback.
  ///
  /// In en, this message translates to:
  /// **'File written and verified by reading it back.'**
  String get m59FileVerified;

  /// No description provided for @m510Adaptive.
  ///
  /// In en, this message translates to:
  /// **'Adaptive pricing'**
  String get m510Adaptive;

  /// No description provided for @m510TieredWholesale.
  ///
  /// In en, this message translates to:
  /// **'Tiered wholesale'**
  String get m510TieredWholesale;

  /// No description provided for @m510Categories.
  ///
  /// In en, this message translates to:
  /// **'Customer price categories'**
  String get m510Categories;

  /// No description provided for @m510SpecialPrices.
  ///
  /// In en, this message translates to:
  /// **'Category-specific prices'**
  String get m510SpecialPrices;

  /// No description provided for @m510ProductPromos.
  ///
  /// In en, this message translates to:
  /// **'Adaptive product promotions'**
  String get m510ProductPromos;

  /// No description provided for @m510TransactionPromos.
  ///
  /// In en, this message translates to:
  /// **'Minimum-spend promotions'**
  String get m510TransactionPromos;

  /// No description provided for @m510PackagePromos.
  ///
  /// In en, this message translates to:
  /// **'Bundle and gift promotions'**
  String get m510PackagePromos;

  /// No description provided for @m510Scheduling.
  ///
  /// In en, this message translates to:
  /// **'Promotion scheduling'**
  String get m510Scheduling;

  /// No description provided for @m510PricingRange.
  ///
  /// In en, this message translates to:
  /// **'The amount exceeds the supported pricing range.'**
  String get m510PricingRange;

  /// No description provided for @m510PricingTooComplex.
  ///
  /// In en, this message translates to:
  /// **'The promotion combination is too large. Reduce quantities or limit package uses per sale.'**
  String get m510PricingTooComplex;

  /// No description provided for @m510BelowCost.
  ///
  /// In en, this message translates to:
  /// **'The selected price is below cost. Review it before proceeding.'**
  String get m510BelowCost;

  /// No description provided for @m510CategoryConflict.
  ///
  /// In en, this message translates to:
  /// **'This price category name is already in use.'**
  String get m510CategoryConflict;

  /// No description provided for @m510General.
  ///
  /// In en, this message translates to:
  /// **'General customer'**
  String get m510General;

  /// No description provided for @m510CategoryDiscount.
  ///
  /// In en, this message translates to:
  /// **'Category discount (%)'**
  String get m510CategoryDiscount;

  /// No description provided for @m510Position.
  ///
  /// In en, this message translates to:
  /// **'Sort position'**
  String get m510Position;

  /// No description provided for @m510Overrides.
  ///
  /// In en, this message translates to:
  /// **'Exclusions and SKU prices'**
  String get m510Overrides;

  /// No description provided for @m510Excluded.
  ///
  /// In en, this message translates to:
  /// **'Excluded'**
  String get m510Excluded;

  /// No description provided for @m510FixedPrice.
  ///
  /// In en, this message translates to:
  /// **'Fixed price'**
  String get m510FixedPrice;

  /// No description provided for @m510Percent.
  ///
  /// In en, this message translates to:
  /// **'Percentage'**
  String get m510Percent;

  /// No description provided for @m510Amount.
  ///
  /// In en, this message translates to:
  /// **'Fixed discount'**
  String get m510Amount;

  /// No description provided for @m510Gift.
  ///
  /// In en, this message translates to:
  /// **'Buy X get Y'**
  String get m510Gift;

  /// No description provided for @m510Bundle.
  ///
  /// In en, this message translates to:
  /// **'Bundle'**
  String get m510Bundle;

  /// No description provided for @m510Spend.
  ///
  /// In en, this message translates to:
  /// **'Minimum spend'**
  String get m510Spend;

  /// No description provided for @m510AmountMinor.
  ///
  /// In en, this message translates to:
  /// **'Amount in currency minor units'**
  String get m510AmountMinor;

  /// No description provided for @m510Minimum.
  ///
  /// In en, this message translates to:
  /// **'Minimum units'**
  String get m510Minimum;

  /// No description provided for @m510MaximumDiscount.
  ///
  /// In en, this message translates to:
  /// **'Maximum discount'**
  String get m510MaximumDiscount;

  /// No description provided for @m510MaximumUses.
  ///
  /// In en, this message translates to:
  /// **'Maximum bundles per sale'**
  String get m510MaximumUses;

  /// No description provided for @m510Bought.
  ///
  /// In en, this message translates to:
  /// **'Purchase item'**
  String get m510Bought;

  /// No description provided for @m510GiftItem.
  ///
  /// In en, this message translates to:
  /// **'Gift item'**
  String get m510GiftItem;

  /// No description provided for @m510Scope.
  ///
  /// In en, this message translates to:
  /// **'Promotion scope'**
  String get m510Scope;

  /// No description provided for @m510AllProducts.
  ///
  /// In en, this message translates to:
  /// **'All products'**
  String get m510AllProducts;

  /// No description provided for @m510BySku.
  ///
  /// In en, this message translates to:
  /// **'Selected SKUs'**
  String get m510BySku;

  /// No description provided for @m510ByGroup.
  ///
  /// In en, this message translates to:
  /// **'Product groups'**
  String get m510ByGroup;

  /// No description provided for @m510ByCategory.
  ///
  /// In en, this message translates to:
  /// **'Product categories'**
  String get m510ByCategory;

  /// No description provided for @m510StartDate.
  ///
  /// In en, this message translates to:
  /// **'Start date (YYYY-MM-DD)'**
  String get m510StartDate;

  /// No description provided for @m510EndDate.
  ///
  /// In en, this message translates to:
  /// **'Inclusive end date (YYYY-MM-DD)'**
  String get m510EndDate;

  /// No description provided for @m510StartTime.
  ///
  /// In en, this message translates to:
  /// **'Start time (HH:MM)'**
  String get m510StartTime;

  /// No description provided for @m510EndTime.
  ///
  /// In en, this message translates to:
  /// **'End time (HH:MM)'**
  String get m510EndTime;

  /// No description provided for @m510ScheduleHelp.
  ///
  /// In en, this message translates to:
  /// **'The schedule uses the store time zone. The end time is exclusive.'**
  String get m510ScheduleHelp;

  /// No description provided for @m510Weekdays.
  ///
  /// In en, this message translates to:
  /// **'Start days (Monday–Sunday)'**
  String get m510Weekdays;

  /// No description provided for @m510Mon.
  ///
  /// In en, this message translates to:
  /// **'Mon'**
  String get m510Mon;

  /// No description provided for @m510Tue.
  ///
  /// In en, this message translates to:
  /// **'Tue'**
  String get m510Tue;

  /// No description provided for @m510Wed.
  ///
  /// In en, this message translates to:
  /// **'Wed'**
  String get m510Wed;

  /// No description provided for @m510Thu.
  ///
  /// In en, this message translates to:
  /// **'Thu'**
  String get m510Thu;

  /// No description provided for @m510Fri.
  ///
  /// In en, this message translates to:
  /// **'Fri'**
  String get m510Fri;

  /// No description provided for @m510Sat.
  ///
  /// In en, this message translates to:
  /// **'Sat'**
  String get m510Sat;

  /// No description provided for @m510Sun.
  ///
  /// In en, this message translates to:
  /// **'Sun'**
  String get m510Sun;

  /// No description provided for @m510Simulate.
  ///
  /// In en, this message translates to:
  /// **'Simulate promotion'**
  String get m510Simulate;

  /// No description provided for @m510PreviewBasket.
  ///
  /// In en, this message translates to:
  /// **'Simulation basket'**
  String get m510PreviewBasket;

  /// No description provided for @m510Normal.
  ///
  /// In en, this message translates to:
  /// **'Effective normal price'**
  String get m510Normal;

  /// No description provided for @m510Retail.
  ///
  /// In en, this message translates to:
  /// **'Retail price'**
  String get m510Retail;

  /// No description provided for @m510Selected.
  ///
  /// In en, this message translates to:
  /// **'Selected price'**
  String get m510Selected;

  /// No description provided for @m510Savings.
  ///
  /// In en, this message translates to:
  /// **'Savings'**
  String get m510Savings;

  /// No description provided for @m510PromoSavings.
  ///
  /// In en, this message translates to:
  /// **'Promotion savings'**
  String get m510PromoSavings;

  /// No description provided for @m510KnownCost.
  ///
  /// In en, this message translates to:
  /// **'Cost of covered items'**
  String get m510KnownCost;

  /// No description provided for @m510UnknownCost.
  ///
  /// In en, this message translates to:
  /// **'Some or all costs are unknown.'**
  String get m510UnknownCost;

  /// No description provided for @m510NormalProfit.
  ///
  /// In en, this message translates to:
  /// **'Normal gross profit'**
  String get m510NormalProfit;

  /// No description provided for @m510PromoProfit.
  ///
  /// In en, this message translates to:
  /// **'Promotional gross profit'**
  String get m510PromoProfit;

  /// No description provided for @m510Volume.
  ///
  /// In en, this message translates to:
  /// **'Equivalent baskets for the profit of 100 normal baskets'**
  String get m510Volume;

  /// No description provided for @m510UnavailableVolume.
  ///
  /// In en, this message translates to:
  /// **'Volume estimate unavailable.'**
  String get m510UnavailableVolume;

  /// No description provided for @m510SimAt.
  ///
  /// In en, this message translates to:
  /// **'Simulate at scheduled start'**
  String get m510SimAt;

  /// No description provided for @m510Publish.
  ///
  /// In en, this message translates to:
  /// **'Save rule'**
  String get m510Publish;

  /// No description provided for @m510PublishHelp.
  ///
  /// In en, this message translates to:
  /// **'This change can affect open drafts. Cashiers review updated prices before payment.'**
  String get m510PublishHelp;

  /// No description provided for @m510Duplicate.
  ///
  /// In en, this message translates to:
  /// **'Duplicate rule'**
  String get m510Duplicate;

  /// No description provided for @m510Archived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get m510Archived;

  /// No description provided for @m510Disabled.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get m510Disabled;

  /// No description provided for @m510Scheduled.
  ///
  /// In en, this message translates to:
  /// **'Scheduled or outside schedule'**
  String get m510Scheduled;

  /// No description provided for @m510RestoreRule.
  ///
  /// In en, this message translates to:
  /// **'Restore rule'**
  String get m510RestoreRule;

  /// No description provided for @m510ActivationHelp.
  ///
  /// In en, this message translates to:
  /// **'Activation can apply an existing wholesale price from one unit unless tiers are configured. Special prices depend on price categories. Scheduling, bundle and spend promotions depend on product promotions.'**
  String get m510ActivationHelp;

  /// No description provided for @m510LegacyTier.
  ///
  /// In en, this message translates to:
  /// **'The existing wholesale price applies from one unit when tiered wholesale is enabled and the tier list is empty.'**
  String get m510LegacyTier;

  /// No description provided for @m510MemberChoose.
  ///
  /// In en, this message translates to:
  /// **'Link member'**
  String get m510MemberChoose;

  /// No description provided for @m510AddGift.
  ///
  /// In en, this message translates to:
  /// **'Add item to qualify'**
  String get m510AddGift;

  /// No description provided for @m510Unqualified.
  ///
  /// In en, this message translates to:
  /// **'The promotion was not selected. Check the schedule, minimum, scope and competing prices.'**
  String get m510Unqualified;

  /// No description provided for @m510UpdatePrice.
  ///
  /// In en, this message translates to:
  /// **'Review updated prices'**
  String get m510UpdatePrice;

  /// No description provided for @m510Rule.
  ///
  /// In en, this message translates to:
  /// **'Rule'**
  String get m510Rule;

  /// No description provided for @scheduledBackupTitle.
  ///
  /// In en, this message translates to:
  /// **'Scheduled automatic backup'**
  String get scheduledBackupTitle;

  /// No description provided for @scheduledBackupDue.
  ///
  /// In en, this message translates to:
  /// **'The store backup was scheduled for {time}.'**
  String scheduledBackupDue(String time);

  /// No description provided for @scheduledBackupHint.
  ///
  /// In en, this message translates to:
  /// **'Checkout may have to wait while a backup is created. Choose a quiet time for the store.'**
  String get scheduledBackupHint;

  /// No description provided for @scheduledBackupDeadline.
  ///
  /// In en, this message translates to:
  /// **'Snooze deadline: {time}.'**
  String scheduledBackupDeadline(String time);

  /// No description provided for @scheduledBackupSnooze.
  ///
  /// In en, this message translates to:
  /// **'Snooze 1 hour'**
  String get scheduledBackupSnooze;

  /// No description provided for @scheduledBackupSnoozeUntil.
  ///
  /// In en, this message translates to:
  /// **'Snooze until {time}'**
  String scheduledBackupSnoozeUntil(String time);

  /// No description provided for @scheduledBackupNow.
  ///
  /// In en, this message translates to:
  /// **'Back up now'**
  String get scheduledBackupNow;

  /// No description provided for @scheduledBackupPostponed.
  ///
  /// In en, this message translates to:
  /// **'Backup snoozed until {time}.'**
  String scheduledBackupPostponed(String time);

  /// No description provided for @scheduledBackupDecisionChanged.
  ///
  /// In en, this message translates to:
  /// **'The backup schedule changed. Your choice was not saved.'**
  String get scheduledBackupDecisionChanged;

  /// No description provided for @scheduledBackupRunning.
  ///
  /// In en, this message translates to:
  /// **'Automatic backup in progress'**
  String get scheduledBackupRunning;

  /// No description provided for @scheduledBackupSnapshot.
  ///
  /// In en, this message translates to:
  /// **'A store backup is being created. Checkout may wait briefly.'**
  String get scheduledBackupSnapshot;

  /// No description provided for @scheduledBackupFinishing.
  ///
  /// In en, this message translates to:
  /// **'Verifying or uploading the encrypted backup.'**
  String get scheduledBackupFinishing;

  /// No description provided for @scheduledBackupCheckoutWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the store backup…'**
  String get scheduledBackupCheckoutWaiting;

  /// No description provided for @scheduledBackupSettings.
  ///
  /// In en, this message translates to:
  /// **'Automatic backup schedule'**
  String get scheduledBackupSettings;

  /// No description provided for @scheduledBackupDailyTime.
  ///
  /// In en, this message translates to:
  /// **'Daily time in the store timezone'**
  String get scheduledBackupDailyTime;

  /// No description provided for @scheduledBackupHours.
  ///
  /// In en, this message translates to:
  /// **'Maximum snooze'**
  String get scheduledBackupHours;

  /// No description provided for @scheduledBackupHourCount.
  ///
  /// In en, this message translates to:
  /// **'{count} hours'**
  String scheduledBackupHourCount(int count);

  /// Customer loyalty Title
  ///
  /// In en, this message translates to:
  /// **'Customer loyalty'**
  String get m512Title;

  /// Customer loyalty Points
  ///
  /// In en, this message translates to:
  /// **'Purchase points'**
  String get m512Points;

  /// Customer loyalty Tiers
  ///
  /// In en, this message translates to:
  /// **'Automatic loyalty tiers'**
  String get m512Tiers;

  /// Customer loyalty EnablePoints
  ///
  /// In en, this message translates to:
  /// **'Enable purchase points'**
  String get m512EnablePoints;

  /// Customer loyalty EnableTiers
  ///
  /// In en, this message translates to:
  /// **'Enable automatic tiers'**
  String get m512EnableTiers;

  /// Customer loyalty ControlsHelp
  ///
  /// In en, this message translates to:
  /// **'Programs take effect after the Owner reviews and saves the settings. Existing balances and promised points are retained.'**
  String get m512ControlsHelp;

  /// Customer loyalty Step
  ///
  /// In en, this message translates to:
  /// **'Spend per earning threshold (minor units)'**
  String get m512Step;

  /// Customer loyalty Earn
  ///
  /// In en, this message translates to:
  /// **'Points per threshold'**
  String get m512Earn;

  /// Customer loyalty Value
  ///
  /// In en, this message translates to:
  /// **'Redemption value per point (minor units)'**
  String get m512Value;

  /// Customer loyalty Minimum
  ///
  /// In en, this message translates to:
  /// **'Minimum points per redemption'**
  String get m512Minimum;

  /// Customer loyalty MaxPoints
  ///
  /// In en, this message translates to:
  /// **'Maximum points per sale (optional)'**
  String get m512MaxPoints;

  /// Customer loyalty MaxAmount
  ///
  /// In en, this message translates to:
  /// **'Maximum discount (minor units, optional)'**
  String get m512MaxAmount;

  /// Customer loyalty MaxPercent
  ///
  /// In en, this message translates to:
  /// **'Maximum percentage of eligible total'**
  String get m512MaxPercent;

  /// Customer loyalty Expiry
  ///
  /// In en, this message translates to:
  /// **'Expiry'**
  String get m512Expiry;

  /// Customer loyalty NoExpiry
  ///
  /// In en, this message translates to:
  /// **'No expiry'**
  String get m512NoExpiry;

  /// Customer loyalty Months
  ///
  /// In en, this message translates to:
  /// **'months'**
  String get m512Months;

  /// Customer loyalty AllowPromo
  ///
  /// In en, this message translates to:
  /// **'Allow redemption with promotions'**
  String get m512AllowPromo;

  /// Customer loyalty Example
  ///
  /// In en, this message translates to:
  /// **'Sample spend (minor units)'**
  String get m512Example;

  /// Customer loyalty Simulate
  ///
  /// In en, this message translates to:
  /// **'Review impact'**
  String get m512Simulate;

  /// Customer loyalty Earned
  ///
  /// In en, this message translates to:
  /// **'Points earned'**
  String get m512Earned;

  /// Customer loyalty MaxRedeem
  ///
  /// In en, this message translates to:
  /// **'Redemption limit'**
  String get m512MaxRedeem;

  /// Customer loyalty Redeem
  ///
  /// In en, this message translates to:
  /// **'Redeem points'**
  String get m512Redeem;

  /// Customer loyalty RedemptionUnavailable
  ///
  /// In en, this message translates to:
  /// **'Redemption unavailable. Review balance, promotions, expiry and price choices, or remove the redemption.'**
  String get m512RedemptionUnavailable;

  /// Customer loyalty Invalid
  ///
  /// In en, this message translates to:
  /// **'Check rule values, thresholds and tier order.'**
  String get m512Invalid;

  /// Customer loyalty Period
  ///
  /// In en, this message translates to:
  /// **'Evaluation period'**
  String get m512Period;

  /// Customer loyalty Rolling
  ///
  /// In en, this message translates to:
  /// **'Rolling months'**
  String get m512Rolling;

  /// Customer loyalty Lifetime
  ///
  /// In en, this message translates to:
  /// **'Lifetime'**
  String get m512Lifetime;

  /// Customer loyalty CalendarMonth
  ///
  /// In en, this message translates to:
  /// **'Calendar month'**
  String get m512CalendarMonth;

  /// Customer loyalty CalendarYear
  ///
  /// In en, this message translates to:
  /// **'Calendar year'**
  String get m512CalendarYear;

  /// Customer loyalty HistoryOpt
  ///
  /// In en, this message translates to:
  /// **'Include eligible historical paid sales'**
  String get m512HistoryOpt;

  /// Customer loyalty HistoryHelp
  ///
  /// In en, this message translates to:
  /// **'Evaluation uses recorded sales and does not award historical points.'**
  String get m512HistoryHelp;

  /// Customer loyalty Grace
  ///
  /// In en, this message translates to:
  /// **'Downgrade grace period (days)'**
  String get m512Grace;

  /// Customer loyalty AddTier
  ///
  /// In en, this message translates to:
  /// **'Add tier'**
  String get m512AddTier;

  /// Customer loyalty TierName
  ///
  /// In en, this message translates to:
  /// **'Tier name'**
  String get m512TierName;

  /// Customer loyalty Spend
  ///
  /// In en, this message translates to:
  /// **'Net spend (minor units)'**
  String get m512Spend;

  /// Customer loyalty Sales
  ///
  /// In en, this message translates to:
  /// **'Paid sales'**
  String get m512Sales;

  /// Customer loyalty VisitDays
  ///
  /// In en, this message translates to:
  /// **'Visit days'**
  String get m512VisitDays;

  /// Customer loyalty Multiplier
  ///
  /// In en, this message translates to:
  /// **'Points multiplier (e.g. 1.50)'**
  String get m512Multiplier;

  /// Customer loyalty Category
  ///
  /// In en, this message translates to:
  /// **'Price category'**
  String get m512Category;

  /// Customer loyalty NoTier
  ///
  /// In en, this message translates to:
  /// **'No tier reached'**
  String get m512NoTier;

  /// Customer loyalty Manual
  ///
  /// In en, this message translates to:
  /// **'Manual category'**
  String get m512Manual;

  /// Customer loyalty AutomaticCategory
  ///
  /// In en, this message translates to:
  /// **'Automatic category'**
  String get m512AutomaticCategory;

  /// Customer loyalty NoCategory
  ///
  /// In en, this message translates to:
  /// **'No price category'**
  String get m512NoCategory;

  /// Customer loyalty Available
  ///
  /// In en, this message translates to:
  /// **'Available points'**
  String get m512Available;

  /// Customer loyalty Pending
  ///
  /// In en, this message translates to:
  /// **'Points pending payment'**
  String get m512Pending;

  /// Customer loyalty Deficit
  ///
  /// In en, this message translates to:
  /// **'Points deficit'**
  String get m512Deficit;

  /// Customer loyalty PointHistory
  ///
  /// In en, this message translates to:
  /// **'Points history'**
  String get m512PointHistory;

  /// Customer loyalty TierHistory
  ///
  /// In en, this message translates to:
  /// **'Tier history'**
  String get m512TierHistory;

  /// Customer loyalty Adjustment
  ///
  /// In en, this message translates to:
  /// **'Adjust points'**
  String get m512Adjustment;

  /// Customer loyalty Delta
  ///
  /// In en, this message translates to:
  /// **'Points change (e.g. −10)'**
  String get m512Delta;

  /// Customer loyalty Reason
  ///
  /// In en, this message translates to:
  /// **'Adjustment reason'**
  String get m512Reason;

  /// Customer loyalty BalanceAfter
  ///
  /// In en, this message translates to:
  /// **'Balance after adjustment'**
  String get m512BalanceAfter;

  /// Customer loyalty Automatic
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get m512Automatic;

  /// Customer loyalty General
  ///
  /// In en, this message translates to:
  /// **'General customer'**
  String get m512General;

  /// Customer loyalty Retail
  ///
  /// In en, this message translates to:
  /// **'Retail'**
  String get m512Retail;

  /// Customer loyalty PriceChoice
  ///
  /// In en, this message translates to:
  /// **'Price choice'**
  String get m512PriceChoice;

  /// Customer loyalty RetailHelp
  ///
  /// In en, this message translates to:
  /// **'Retail mode excludes promotions and points discounts.'**
  String get m512RetailHelp;

  /// Customer loyalty CategoryMinimum
  ///
  /// In en, this message translates to:
  /// **'Minimum base units (optional)'**
  String get m512CategoryMinimum;

  /// Customer loyalty Discount
  ///
  /// In en, this message translates to:
  /// **'Points discount'**
  String get m512Discount;

  /// Customer loyalty Balance
  ///
  /// In en, this message translates to:
  /// **'Points balance'**
  String get m512Balance;

  /// Customer loyalty EarnEvent
  ///
  /// In en, this message translates to:
  /// **'Earned'**
  String get m512EarnEvent;

  /// Customer loyalty RedeemEvent
  ///
  /// In en, this message translates to:
  /// **'Redeemed'**
  String get m512RedeemEvent;

  /// Customer loyalty ReverseEvent
  ///
  /// In en, this message translates to:
  /// **'Reversal'**
  String get m512ReverseEvent;

  /// Customer loyalty ExpiryEvent
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get m512ExpiryEvent;

  /// Customer loyalty RestoreEvent
  ///
  /// In en, this message translates to:
  /// **'Points returned'**
  String get m512RestoreEvent;

  /// Customer loyalty AdjustEvent
  ///
  /// In en, this message translates to:
  /// **'Adjustment'**
  String get m512AdjustEvent;

  /// Customer loyalty OffsetEvent
  ///
  /// In en, this message translates to:
  /// **'Expiry reconciliation'**
  String get m512OffsetEvent;

  /// Customer loyalty NextTier
  ///
  /// In en, this message translates to:
  /// **'Next tier requirements'**
  String get m512NextTier;

  /// Customer loyalty ReviewHelp
  ///
  /// In en, this message translates to:
  /// **'The new point value applies to future redemptions. Existing earning commitments and lot expiry use their original rules.'**
  String get m512ReviewHelp;

  /// Customer loyalty NoEvents
  ///
  /// In en, this message translates to:
  /// **'No history yet'**
  String get m512NoEvents;

  /// Customer loyalty NextPage
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get m512NextPage;

  /// Customer loyalty Refresh
  ///
  /// In en, this message translates to:
  /// **'Reload loyalty'**
  String get m512Refresh;

  /// Customer loyalty TierCounts
  ///
  /// In en, this message translates to:
  /// **'Members by tier'**
  String get m512TierCounts;

  /// Customer loyalty PointsPerUnit
  ///
  /// In en, this message translates to:
  /// **'Redemption value per point'**
  String get m512PointsPerUnit;

  /// Judul dan menu pengaturan metode pembayaran.
  ///
  /// In en, this message translates to:
  /// **'Payment methods'**
  String get m513Methods;

  /// Judul pengaturan biaya administrasi layanan.
  ///
  /// In en, this message translates to:
  /// **'Administration fee'**
  String get m513Admin;

  /// Label M5.13 pada pengaturan, deklarasi pembayaran, atau laporan untuk Custom.
  ///
  /// In en, this message translates to:
  /// **'Custom payment methods'**
  String get m513Custom;

  /// Label M5.13 pada pengaturan, deklarasi pembayaran, atau laporan untuk Fees.
  ///
  /// In en, this message translates to:
  /// **'Processing fee estimates'**
  String get m513Fees;

  /// Label M5.13 pada pengaturan, deklarasi pembayaran, atau laporan untuk New.
  ///
  /// In en, this message translates to:
  /// **'Add payment method'**
  String get m513New;

  /// Jenis perilaku instrumen pembayaran.
  ///
  /// In en, this message translates to:
  /// **'Payment type'**
  String get m513Kind;

  /// Urutan metode pada dropdown kasir.
  ///
  /// In en, this message translates to:
  /// **'Display order'**
  String get m513Order;

  /// Label M5.13 pada pengaturan, deklarasi pembayaran, atau laporan untuk Icon.
  ///
  /// In en, this message translates to:
  /// **'Icon'**
  String get m513Icon;

  /// Label M5.13 pada pengaturan, deklarasi pembayaran, atau laporan untuk Destination.
  ///
  /// In en, this message translates to:
  /// **'Destination label'**
  String get m513Destination;

  /// Label M5.13 pada pengaturan, deklarasi pembayaran, atau laporan untuk Notes.
  ///
  /// In en, this message translates to:
  /// **'Internal notes'**
  String get m513Notes;

  /// Label M5.13 pada pengaturan, deklarasi pembayaran, atau laporan untuk Active.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get m513Active;

  /// Status konfigurasi yang tidak aktif.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get m513Inactive;

  /// Pesan penolakan konfigurasi pembayaran.
  ///
  /// In en, this message translates to:
  /// **'Check the payment rule name, scope, and values.'**
  String get m513Invalid;

  /// Pesan ketika aturan, metode, atau tagihan memerlukan pemeriksaan ulang.
  ///
  /// In en, this message translates to:
  /// **'The payment method or total changed. Review the amount and payment selection.'**
  String get m513Changed;

  /// Label M5.13 pada pengaturan, deklarasi pembayaran, atau laporan untuk UnavailableMethod.
  ///
  /// In en, this message translates to:
  /// **'Method unavailable'**
  String get m513UnavailableMethod;

  /// Label M5.13 pada pengaturan, deklarasi pembayaran, atau laporan untuk AddPayment.
  ///
  /// In en, this message translates to:
  /// **'Add noncash payment'**
  String get m513AddPayment;

  /// Label M5.13 pada pengaturan, deklarasi pembayaran, atau laporan untuk RemovePayment.
  ///
  /// In en, this message translates to:
  /// **'Remove noncash payment'**
  String get m513RemovePayment;

  /// Label M5.13 pada pengaturan, deklarasi pembayaran, atau laporan untuk debitCard.
  ///
  /// In en, this message translates to:
  /// **'Debit card'**
  String get m513debitCard;

  /// Label M5.13 pada pengaturan, deklarasi pembayaran, atau laporan untuk creditCard.
  ///
  /// In en, this message translates to:
  /// **'Credit card'**
  String get m513creditCard;

  /// Label M5.13 pada pengaturan, deklarasi pembayaran, atau laporan untuk wallet.
  ///
  /// In en, this message translates to:
  /// **'Digital wallet'**
  String get m513wallet;

  /// Label M5.13 pada pengaturan, deklarasi pembayaran, atau laporan untuk other.
  ///
  /// In en, this message translates to:
  /// **'Other noncash'**
  String get m513other;

  /// Label M5.13 pada pengaturan, deklarasi pembayaran, atau laporan untuk qris.
  ///
  /// In en, this message translates to:
  /// **'QRIS'**
  String get m513qris;

  /// Label M5.13 pada pengaturan, deklarasi pembayaran, atau laporan untuk transfer.
  ///
  /// In en, this message translates to:
  /// **'Bank transfer'**
  String get m513transfer;

  /// Label M5.13 pada pengaturan, deklarasi pembayaran, atau laporan untuk cash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get m513cash;

  /// Label M5.13 pada pengaturan, deklarasi pembayaran, atau laporan untuk Mdr.
  ///
  /// In en, this message translates to:
  /// **'Processing fee (MDR)'**
  String get m513Mdr;

  /// Label M5.13 pada pengaturan, deklarasi pembayaran, atau laporan untuk MerchantHelp.
  ///
  /// In en, this message translates to:
  /// **'The merchant bears processing fees. Estimates follow provider rates and do not change the customer’s bill.'**
  String get m513MerchantHelp;

  /// Label M5.13 pada pengaturan, deklarasi pembayaran, atau laporan untuk Unknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get m513Unknown;

  /// Label M5.13 pada pengaturan, deklarasi pembayaran, atau laporan untuk Fixed.
  ///
  /// In en, this message translates to:
  /// **'Fixed amount'**
  String get m513Fixed;

  /// Label M5.13 pada pengaturan, deklarasi pembayaran, atau laporan untuk Percent.
  ///
  /// In en, this message translates to:
  /// **'Percentage'**
  String get m513Percent;

  /// Label M5.13 pada pengaturan, deklarasi pembayaran, atau laporan untuk Rate.
  ///
  /// In en, this message translates to:
  /// **'Rate (%)'**
  String get m513Rate;

  /// Label M5.13 pada pengaturan, deklarasi pembayaran, atau laporan untuk Bands.
  ///
  /// In en, this message translates to:
  /// **'Add inclusive amount limit'**
  String get m513Bands;

  /// Label M5.13 pada pengaturan, deklarasi pembayaran, atau laporan untuk Through.
  ///
  /// In en, this message translates to:
  /// **'Up to and including'**
  String get m513Through;

  /// Label M5.13 pada pengaturan, deklarasi pembayaran, atau laporan untuk FinalBand.
  ///
  /// In en, this message translates to:
  /// **'Above the final limit'**
  String get m513FinalBand;

  /// Label M5.13 pada pengaturan, deklarasi pembayaran, atau laporan untuk NoFee.
  ///
  /// In en, this message translates to:
  /// **'No fee'**
  String get m513NoFee;

  /// Label M5.13 pada pengaturan, deklarasi pembayaran, atau laporan untuk TemplateMicro.
  ///
  /// In en, this message translates to:
  /// **'BI · Micro merchant (UMI)'**
  String get m513TemplateMicro;

  /// Label M5.13 pada pengaturan, deklarasi pembayaran, atau laporan untuk TemplateRegular.
  ///
  /// In en, this message translates to:
  /// **'BI · Small, medium, or large merchant'**
  String get m513TemplateRegular;

  /// Label M5.13 pada pengaturan, deklarasi pembayaran, atau laporan untuk Templates.
  ///
  /// In en, this message translates to:
  /// **'BI templates effective 1 October 2026 (release 28/159/DKom). Select the classification confirmed by your provider.'**
  String get m513Templates;

  /// Label M5.13 pada pengaturan, deklarasi pembayaran, atau laporan untuk Simulate.
  ///
  /// In en, this message translates to:
  /// **'Simulate payment amount'**
  String get m513Simulate;

  /// Label M5.13 pada pengaturan, deklarasi pembayaran, atau laporan untuk Net.
  ///
  /// In en, this message translates to:
  /// **'Estimated net receipts'**
  String get m513Net;

  /// Label M5.13 pada pengaturan, deklarasi pembayaran, atau laporan untuk AdminHelp.
  ///
  /// In en, this message translates to:
  /// **'Use a disclosed charge for a service the store provides. The charge applies equally across payment methods.'**
  String get m513AdminHelp;

  /// Label M5.13 pada pengaturan, deklarasi pembayaran, atau laporan untuk AdminLabel.
  ///
  /// In en, this message translates to:
  /// **'Name on receipt'**
  String get m513AdminLabel;

  /// Label M5.13 pada pengaturan, deklarasi pembayaran, atau laporan untuk All.
  ///
  /// In en, this message translates to:
  /// **'All qualifying service sales'**
  String get m513All;

  /// Label M5.13 pada pengaturan, deklarasi pembayaran, atau laporan untuk Selected.
  ///
  /// In en, this message translates to:
  /// **'Selected products or categories'**
  String get m513Selected;

  /// Label M5.13 pada pengaturan, deklarasi pembayaran, atau laporan untuk Minimum.
  ///
  /// In en, this message translates to:
  /// **'Minimum eligible subtotal'**
  String get m513Minimum;

  /// Label M5.13 pada pengaturan, deklarasi pembayaran, atau laporan untuk Maximum.
  ///
  /// In en, this message translates to:
  /// **'Maximum charge'**
  String get m513Maximum;

  /// Label M5.13 pada pengaturan, deklarasi pembayaran, atau laporan untuk Basis.
  ///
  /// In en, this message translates to:
  /// **'Eligible subtotal'**
  String get m513Basis;

  /// Label M5.13 pada pengaturan, deklarasi pembayaran, atau laporan untuk ChooseProduct.
  ///
  /// In en, this message translates to:
  /// **'Select product or service'**
  String get m513ChooseProduct;

  /// Label M5.13 pada pengaturan, deklarasi pembayaran, atau laporan untuk FeeReports.
  ///
  /// In en, this message translates to:
  /// **'Payments and fees summary'**
  String get m513FeeReports;

  /// Label M5.13 pada pengaturan, deklarasi pembayaran, atau laporan untuk Gross.
  ///
  /// In en, this message translates to:
  /// **'Gross collections'**
  String get m513Gross;

  /// Label M5.13 pada pengaturan, deklarasi pembayaran, atau laporan untuk AdminReturned.
  ///
  /// In en, this message translates to:
  /// **'Administration fee reductions'**
  String get m513AdminReturned;

  /// Label M5.13 pada pengaturan, deklarasi pembayaran, atau laporan untuk Confirmed.
  ///
  /// In en, this message translates to:
  /// **'Confirm noncash receipt'**
  String get m513Confirmed;

  /// Label M5.13 pada pengaturan, deklarasi pembayaran, atau laporan untuk RefundOriginal.
  ///
  /// In en, this message translates to:
  /// **'Noncash refund method'**
  String get m513RefundOriginal;

  /// Label M5.13 pada pengaturan, deklarasi pembayaran, atau laporan untuk FeeCoverage.
  ///
  /// In en, this message translates to:
  /// **'Payments with unknown fees'**
  String get m513FeeCoverage;

  /// Label M5.13 pada pengaturan, deklarasi pembayaran, atau laporan untuk AfterFees.
  ///
  /// In en, this message translates to:
  /// **'Merchandise gross profit after estimated payment fees'**
  String get m513AfterFees;

  /// Label M5.13 pada pengaturan, deklarasi pembayaran, atau laporan untuk NonCashRefund.
  ///
  /// In en, this message translates to:
  /// **'Noncash refunds'**
  String get m513NonCashRefund;

  /// Label M5.13 pada pengaturan, deklarasi pembayaran, atau laporan untuk Correction.
  ///
  /// In en, this message translates to:
  /// **'Payment corrections'**
  String get m513Correction;

  /// Label M5.13 pada pengaturan, deklarasi pembayaran, atau laporan untuk Image.
  ///
  /// In en, this message translates to:
  /// **'QRIS image'**
  String get m513Image;

  /// Konfirmasi manual setiap pembayaran nontunai dalam Campuran.
  ///
  /// In en, this message translates to:
  /// **'I checked receipt and amount for each separate noncash payment'**
  String get m513ConfirmEach;

  /// Label fakta pengembalian dan laporan M5.13 (ActualRefundMethod).
  ///
  /// In en, this message translates to:
  /// **'Actual refund method'**
  String get m513ActualRefundMethod;

  /// Label fakta pengembalian dan laporan M5.13 (OriginalPaymentSource).
  ///
  /// In en, this message translates to:
  /// **'Original payment source (optional)'**
  String get m513OriginalPaymentSource;

  /// Label fakta pengembalian dan laporan M5.13 (NoOriginalSource).
  ///
  /// In en, this message translates to:
  /// **'No original payment link'**
  String get m513NoOriginalSource;

  /// Label fakta pengembalian dan laporan M5.13 (ArchivedOriginal).
  ///
  /// In en, this message translates to:
  /// **'Archived original method'**
  String get m513ArchivedOriginal;

  /// Label fakta pengembalian dan laporan M5.13 (RefundFee).
  ///
  /// In en, this message translates to:
  /// **'Refund processing fee'**
  String get m513RefundFee;

  /// Label fakta pengembalian dan laporan M5.13 (ConfirmedRefundFees).
  ///
  /// In en, this message translates to:
  /// **'Confirmed refund processing fees'**
  String get m513ConfirmedRefundFees;

  /// Label fakta pengembalian dan laporan M5.13 (UnknownRefundFees).
  ///
  /// In en, this message translates to:
  /// **'Refunds with unknown processing fees'**
  String get m513UnknownRefundFees;

  /// Label fakta pengembalian dan laporan M5.13 (RecordRefundFee).
  ///
  /// In en, this message translates to:
  /// **'Record or correct fee'**
  String get m513RecordRefundFee;

  /// Label fakta pengembalian dan laporan M5.13 (RefundFeeKnown).
  ///
  /// In en, this message translates to:
  /// **'Fee confirmed by provider'**
  String get m513RefundFeeKnown;

  /// Label fakta pengembalian dan laporan M5.13 (RefundFeeReason).
  ///
  /// In en, this message translates to:
  /// **'Reason or provider evidence reference'**
  String get m513RefundFeeReason;

  /// Label fakta pengembalian dan laporan M5.13 (RefundFeeInvalid).
  ///
  /// In en, this message translates to:
  /// **'Check the refund fee amount and reason.'**
  String get m513RefundFeeInvalid;

  /// Label fakta pengembalian dan laporan M5.13 (RefundFeeHelp).
  ///
  /// In en, this message translates to:
  /// **'Use the actual provider fee and a reason. The customer refund amount follows the return.'**
  String get m513RefundFeeHelp;

  /// Label fakta pengembalian dan laporan M5.13 (RefundFactsCheck).
  ///
  /// In en, this message translates to:
  /// **'Refund method and fee facts'**
  String get m513RefundFactsCheck;

  /// Label fakta pengembalian dan laporan M5.13 (AfterFeesHelp).
  ///
  /// In en, this message translates to:
  /// **'Merchandise gross profit less estimated incoming payment fees. Administration revenue and refund fees are shown separately.'**
  String get m513AfterFeesHelp;

  /// Label pengaturan toko M5.13.1.
  ///
  /// In en, this message translates to:
  /// **'Store & Operations'**
  String get settingsStoreOperations;

  /// Label pengaturan toko M5.13.1.
  ///
  /// In en, this message translates to:
  /// **'Catalog, Inventory & Features'**
  String get settingsCatalogInventory;

  /// Label pengaturan toko M5.13.1.
  ///
  /// In en, this message translates to:
  /// **'Pricing & Promotions'**
  String get settingsPricingPromotions;

  /// Label pengaturan toko M5.13.1.
  ///
  /// In en, this message translates to:
  /// **'Customers & Loyalty'**
  String get settingsCustomersLoyalty;

  /// Label pengaturan toko M5.13.1.
  ///
  /// In en, this message translates to:
  /// **'Receipts & Printers'**
  String get settingsReceiptsPrinters;

  /// Label pengaturan toko M5.13.1.
  ///
  /// In en, this message translates to:
  /// **'Devices & Appearance'**
  String get settingsDevicesAppearance;

  /// Label pengaturan toko M5.13.1.
  ///
  /// In en, this message translates to:
  /// **'Data & Security'**
  String get settingsDataSecurity;

  /// Label pengaturan toko M5.13.1.
  ///
  /// In en, this message translates to:
  /// **'Store logo'**
  String get settingsStoreLogo;

  /// Label pengaturan toko M5.13.1.
  ///
  /// In en, this message translates to:
  /// **'Operating mode'**
  String get settingsStorePreset;

  /// Label pengaturan toko M5.13.1.
  ///
  /// In en, this message translates to:
  /// **'Store management pattern'**
  String get settingsTaskPattern;

  /// Label pengaturan toko M5.13.1.
  ///
  /// In en, this message translates to:
  /// **'Catalog features'**
  String get settingsCatalogFeatures;

  /// Label pengaturan toko M5.13.1.
  ///
  /// In en, this message translates to:
  /// **'Pricing and promotion features'**
  String get settingsPricingFeatures;

  /// Label pengaturan toko M5.13.1.
  ///
  /// In en, this message translates to:
  /// **'Inventory alerts'**
  String get settingsInventoryAlerts;

  /// Label pengaturan toko M5.13.1.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth and USB printers'**
  String get settingsPrinter;

  /// Label pengaturan toko M5.13.1.
  ///
  /// In en, this message translates to:
  /// **'Product label settings'**
  String get settingsLabelProfiles;

  /// Label pengaturan toko M5.13.1.
  ///
  /// In en, this message translates to:
  /// **'Notifications & Reminders'**
  String get settingsNotifications;

  /// Label pengaturan toko M5.13.1.
  ///
  /// In en, this message translates to:
  /// **'Print text size'**
  String get settingsPrinterFont;

  /// Label pengaturan toko M5.13.1.
  ///
  /// In en, this message translates to:
  /// **'Search settings...'**
  String get settingsSearch;

  /// Label pengaturan toko M5.13.1.
  ///
  /// In en, this message translates to:
  /// **'No settings found'**
  String get settingsNoMatches;

  /// Label pengaturan toko M5.13.1.
  ///
  /// In en, this message translates to:
  /// **'Clear history'**
  String get settingsClearHistory;

  /// Label pengaturan toko M5.13.1.
  ///
  /// In en, this message translates to:
  /// **'Return to search results'**
  String get settingsReturnResults;

  /// Label atau prasyarat navigasi Pengaturan toko.
  ///
  /// In en, this message translates to:
  /// **'Owner PIN'**
  String get settingsOwnerPin;

  /// Label atau prasyarat navigasi Pengaturan toko.
  ///
  /// In en, this message translates to:
  /// **'An owner PIN is already configured.'**
  String get settingsOwnerPinConfigured;

  /// Label atau prasyarat navigasi Pengaturan toko.
  ///
  /// In en, this message translates to:
  /// **'Admin fee calculation type'**
  String get settingsAdminType;

  /// Label atau prasyarat navigasi Pengaturan toko.
  ///
  /// In en, this message translates to:
  /// **'Admin fee scope'**
  String get settingsAdminScope;

  /// Label atau prasyarat navigasi Pengaturan toko.
  ///
  /// In en, this message translates to:
  /// **'To set a fixed amount, choose Fixed amount as the admin fee calculation type.'**
  String get settingsAdminNeedsFixed;

  /// Label atau prasyarat navigasi Pengaturan toko.
  ///
  /// In en, this message translates to:
  /// **'To set a rate, choose Percentage as the admin fee calculation type.'**
  String get settingsAdminNeedsPercent;

  /// Label atau prasyarat navigasi Pengaturan toko.
  ///
  /// In en, this message translates to:
  /// **'Rolling period duration'**
  String get settingsLoyaltyRollingDuration;

  /// Label atau prasyarat navigasi Pengaturan toko.
  ///
  /// In en, this message translates to:
  /// **'Duration is available when Evaluation period uses Rolling months.'**
  String get settingsLoyaltyNeedsRolling;

  /// Label atau prasyarat navigasi Pengaturan toko.
  ///
  /// In en, this message translates to:
  /// **'Connect Google Drive to configure the backup schedule.'**
  String get settingsBackupScheduleNeedsDrive;

  /// Label atau prasyarat navigasi Pengaturan toko.
  ///
  /// In en, this message translates to:
  /// **'Google Drive settings could not be loaded.'**
  String get settingsBackupDriveRetry;

  /// Prasyarat pengaturan Google Drive.
  ///
  /// In en, this message translates to:
  /// **'Connect Google Drive to use this setting.'**
  String get settingsBackupNeedsDrive;

  /// Prasyarat navigasi Pengaturan toko.
  ///
  /// In en, this message translates to:
  /// **'Show the store address to configure whether the postal code is included.'**
  String get settingsReceiptPostalNeedsAddress;

  /// Prasyarat navigasi Pengaturan toko.
  ///
  /// In en, this message translates to:
  /// **'Choose Automatic by time to set when light and dark modes start.'**
  String get settingsThemeSchedulePrerequisite;

  /// Prasyarat navigasi Pengaturan toko.
  ///
  /// In en, this message translates to:
  /// **'Enable the cashier lock to choose a PIN source.'**
  String get settingsCashierPinNeedsLock;

  /// Manajemen pajak M5.14 · Pajak & Keuangan
  ///
  /// In en, this message translates to:
  /// **'Tax & Finance'**
  String get taxGroup;

  /// Manajemen pajak M5.14 · Manajemen Pajak
  ///
  /// In en, this message translates to:
  /// **'Tax management'**
  String get taxTitle;

  /// Manajemen pajak M5.14 · Pajak
  ///
  /// In en, this message translates to:
  /// **'Tax'**
  String get taxReport;

  /// Manajemen pajak M5.14 · Aktifkan manajemen pajak
  ///
  /// In en, this message translates to:
  /// **'Enable tax management'**
  String get taxEnabled;

  /// Manajemen pajak M5.14 · Status pajak toko
  ///
  /// In en, this message translates to:
  /// **'Store tax status'**
  String get taxProfile;

  /// Manajemen pajak M5.14 · PBJT berlaku sesuai Perda yang saya pe
  ///
  /// In en, this message translates to:
  /// **'PBJT applies under the local regulation I reviewed'**
  String get taxLocal;

  /// Manajemen pajak M5.14 · Aturan bawaan termasuk barang impor ba
  ///
  /// In en, this message translates to:
  /// **'Default rule including new imported products'**
  String get taxDefault;

  /// Manajemen pajak M5.14 · Aturan dan kelompok pajak
  ///
  /// In en, this message translates to:
  /// **'Tax rules and groups'**
  String get taxRules;

  /// Manajemen pajak M5.14 · Klasifikasi barang dan kategori
  ///
  /// In en, this message translates to:
  /// **'Product and category classification'**
  String get taxProducts;

  /// Manajemen pajak M5.14 · Harga termasuk pajak (inklusif)
  ///
  /// In en, this message translates to:
  /// **'Prices include tax (inclusive)'**
  String get taxMode;

  /// Manajemen pajak M5.14 · Pajak biaya admin
  ///
  /// In en, this message translates to:
  /// **'Administration fee tax'**
  String get taxFee;

  /// Manajemen pajak M5.14 · Tampilkan faktor dasar pajak pada stru
  ///
  /// In en, this message translates to:
  /// **'Show base factor on receipts'**
  String get taxReceipt;

  /// Manajemen pajak M5.14 · Riwayat perubahan pajak
  ///
  /// In en, this message translates to:
  /// **'Tax change history'**
  String get taxHistory;

  /// Manajemen pajak M5.14 · Panduan dan sumber pajak
  ///
  /// In en, this message translates to:
  /// **'Tax guidance and sources'**
  String get taxInfo;

  /// Manajemen pajak M5.14 · Termasuk pajak
  ///
  /// In en, this message translates to:
  /// **'Tax included'**
  String get taxIncluded;

  /// Manajemen pajak M5.14 · Tambahan pajak
  ///
  /// In en, this message translates to:
  /// **'Tax added'**
  String get taxAdded;

  /// Manajemen pajak M5.14 · Tinjau perubahan
  ///
  /// In en, this message translates to:
  /// **'Review changes'**
  String get taxPreview;

  /// Manajemen pajak M5.14 · Periksa status, tanggal, tarif, klasif
  ///
  /// In en, this message translates to:
  /// **'Check status, dates, rates, classifications and admin fees. Free goods and special schemes require owner review.'**
  String get taxReviewRequired;

  /// Manajemen pajak M5.14 · Catatan operasional, bukan Faktur Paja
  ///
  /// In en, this message translates to:
  /// **'Operational records only. No official invoices or filings. Confirm PKP status and eligible items. General PPN at 12% × 11/12 is limited to eligible supplies. Full PPN only where applicable. General PBJT needs a local rate. No PPnBM, special schemes, taxable gifts or stacking.'**
  String get taxNotice;

  /// Manajemen pajak M5.14 · Saya mengonfirmasi status, cakupan, ta
  ///
  /// In en, this message translates to:
  /// **'I confirm status, scope, rates, prices and seller discounts including points. Catalog prices stay unchanged. Changes apply to future sales. Disabling collection preserves obligations and history.'**
  String get taxConfirm;

  /// Manajemen pajak M5.14 · Pajak penjualan tercatat termasuk kasb
  ///
  /// In en, this message translates to:
  /// **'Recorded sales tax includes credit sales. Receipts, remittances and input tax are separate.'**
  String get taxRecorded;

  /// Manajemen pajak M5.14 · Pajak bruto
  ///
  /// In en, this message translates to:
  /// **'Gross tax'**
  String get taxGross;

  /// Manajemen pajak M5.14 · Koreksi
  ///
  /// In en, this message translates to:
  /// **'Corrections'**
  String get taxReversed;

  /// Manajemen pajak M5.14 · Pajak tercatat bersih
  ///
  /// In en, this message translates to:
  /// **'Net recorded tax'**
  String get taxNet;

  /// Manajemen pajak M5.14 · Belum diketahui
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get taxUnknown;

  /// Manajemen pajak M5.14 · Nonaktif
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get taxDisabled;

  /// Manajemen pajak M5.14 · Tarif (%)
  ///
  /// In en, this message translates to:
  /// **'Rate (%)'**
  String get taxRate;

  /// Manajemen pajak M5.14 · Referensi Perda atau sumber
  ///
  /// In en, this message translates to:
  /// **'Local regulation or source'**
  String get taxSource;

  /// Manajemen pajak M5.14 · Nama aturan
  ///
  /// In en, this message translates to:
  /// **'Rule name'**
  String get taxLabel;

  /// Manajemen pajak M5.14 · Mulai (UTC)
  ///
  /// In en, this message translates to:
  /// **'Start (UTC)'**
  String get taxFrom;

  /// Manajemen pajak M5.14 · Akhir eksklusif (UTC)
  ///
  /// In en, this message translates to:
  /// **'End, exclusive (UTC)'**
  String get taxUntil;

  /// Manajemen pajak M5.14 · Di luar objek
  ///
  /// In en, this message translates to:
  /// **'Outside scope'**
  String get taxOutside;

  /// Manajemen pajak M5.14 · Tarif nol
  ///
  /// In en, this message translates to:
  /// **'Zero-rated'**
  String get taxZero;

  /// Manajemen pajak M5.14 · Dibebaskan
  ///
  /// In en, this message translates to:
  /// **'Exempt'**
  String get taxExempt;

  /// Manajemen pajak M5.14 · Tidak dipungut
  ///
  /// In en, this message translates to:
  /// **'Not collected'**
  String get taxNotCollected;

  /// Manajemen pajak M5.14 · Pajak penjualan lainnya
  ///
  /// In en, this message translates to:
  /// **'Custom sales tax'**
  String get taxCustom;

  /// Manajemen pajak M5.14 · Ikuti induk
  ///
  /// In en, this message translates to:
  /// **'Inherit'**
  String get taxInherit;

  /// Manajemen pajak M5.14 · Pilih beberapa barang
  ///
  /// In en, this message translates to:
  /// **'Choose products'**
  String get taxBulk;

  /// Manajemen pajak M5.14 · Kategori
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get taxCategory;

  /// Manajemen pajak M5.14 · Aturan khusus barang
  ///
  /// In en, this message translates to:
  /// **'Product override'**
  String get taxOverride;

  /// Manajemen pajak M5.14 · Kelompok barang
  ///
  /// In en, this message translates to:
  /// **'Product tax group'**
  String get taxProductGroup;

  /// Manajemen pajak M5.14 · Eksklusif
  ///
  /// In en, this message translates to:
  /// **'Exclusive'**
  String get taxExclusive;

  /// Manajemen pajak M5.14 · Inklusif
  ///
  /// In en, this message translates to:
  /// **'Inclusive'**
  String get taxInclusive;

  /// Manajemen pajak M5.14 · Terapkan
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get taxApply;

  /// Manajemen pajak M5.14 · Faktor dasar (a/b)
  ///
  /// In en, this message translates to:
  /// **'Base factor (a/b)'**
  String get taxFactor;

  /// Manajemen pajak M5.14 · Arsipkan
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get taxArchive;

  /// Manajemen pajak M5.14 · Jadwalkan revisi
  ///
  /// In en, this message translates to:
  /// **'Schedule revision'**
  String get taxSchedule;

  /// Manajemen pajak M5.14 · Barang terdampak
  ///
  /// In en, this message translates to:
  /// **'Affected products'**
  String get taxImpact;

  /// Manajemen pajak M5.14 · Cari nama
  ///
  /// In en, this message translates to:
  /// **'Search by name'**
  String get taxSearch;

  /// Manajemen pajak M5.14 · Berikutnya
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get taxNext;

  /// Manajemen pajak M5.14 · Asal
  ///
  /// In en, this message translates to:
  /// **'Origin'**
  String get taxOrigin;

  /// Manajemen pajak M5.14 · Tidak ada data
  ///
  /// In en, this message translates to:
  /// **'No data'**
  String get taxNoData;

  /// Manajemen pajak M5.14 · DPP
  ///
  /// In en, this message translates to:
  /// **'Tax base'**
  String get taxBase;

  /// Manajemen pajak M5.14 · Barang sebelum pajak
  ///
  /// In en, this message translates to:
  /// **'Pre-tax merchandise'**
  String get taxSales;

  /// Manajemen pajak M5.14 · Semua
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get taxAll;

  /// Manajemen pajak M5.14 · PKP dapat memilih PPN. Non-PKP tidak m
  ///
  /// In en, this message translates to:
  /// **'PKP can select PPN. Non-PKP cannot collect PPN. Configure PBJT separately.'**
  String get taxPkpGuide;

  /// Manajemen pajak M5.14 · Tambah aturan
  ///
  /// In en, this message translates to:
  /// **'Add rule'**
  String get taxNew;

  /// Manajemen pajak M5.14 · Biaya admin sudah termasuk pajak
  ///
  /// In en, this message translates to:
  /// **'Admin fee includes tax'**
  String get taxAdminMode;

  /// Manajemen pajak M5.14 · Pratinjau dalam unit minor. 1 = eceran
  ///
  /// In en, this message translates to:
  /// **'Preview in minor units. 1 = retail, ≥ = wholesale.'**
  String get taxMinor;

  /// Peninjauan dan fakta pajak M5.14.
  ///
  /// In en, this message translates to:
  /// **'Keep unchanged'**
  String get taxKeep;

  /// Peninjauan dan fakta pajak M5.14.
  ///
  /// In en, this message translates to:
  /// **'Mixed values'**
  String get taxVaried;

  /// Peninjauan dan fakta pajak M5.14.
  ///
  /// In en, this message translates to:
  /// **'Tax configuration'**
  String get taxSetupOptions;

  /// Peninjauan dan fakta pajak M5.14.
  ///
  /// In en, this message translates to:
  /// **'Start at store-local midnight'**
  String get taxStartLocal;

  /// Peninjauan dan fakta pajak M5.14.
  ///
  /// In en, this message translates to:
  /// **'End at store-local midnight (exclusive)'**
  String get taxEndLocal;

  /// Peninjauan dan fakta pajak M5.14.
  ///
  /// In en, this message translates to:
  /// **'Currently effective'**
  String get taxCurrent;

  /// Peninjauan dan fakta pajak M5.14.
  ///
  /// In en, this message translates to:
  /// **'Scheduled'**
  String get taxUpcoming;

  /// Peninjauan dan fakta pajak M5.14.
  ///
  /// In en, this message translates to:
  /// **'Rule unavailable or outside its effective window'**
  String get taxUnavailableRule;

  /// Peninjauan dan fakta pajak M5.14.
  ///
  /// In en, this message translates to:
  /// **'Check the dates and effective window in the store time zone.'**
  String get taxInvalidLocalDate;

  /// Peninjauan dan fakta pajak M5.14.
  ///
  /// In en, this message translates to:
  /// **'Immediate impact'**
  String get taxImmediate;

  /// Peninjauan dan fakta pajak M5.14.
  ///
  /// In en, this message translates to:
  /// **'Catalog prices stay unchanged. Preview shows what the customer would pay before cash rounding.'**
  String get taxCatalogUnchanged;

  /// Peninjauan dan fakta pajak M5.14.
  ///
  /// In en, this message translates to:
  /// **'Payable'**
  String get taxPayable;

  /// Peninjauan dan fakta pajak M5.14.
  ///
  /// In en, this message translates to:
  /// **'Net before tax'**
  String get taxValueNet;

  /// Peninjauan dan fakta pajak M5.14.
  ///
  /// In en, this message translates to:
  /// **'Recorded net proceeds'**
  String get taxRecordedProceeds;

  /// Peninjauan dan fakta pajak M5.14.
  ///
  /// In en, this message translates to:
  /// **'Before tax and rounding'**
  String get taxBeforeRounding;

  /// Peninjauan dan fakta pajak M5.14.
  ///
  /// In en, this message translates to:
  /// **'Net after rounding'**
  String get taxAfterRounding;

  /// Peninjauan dan fakta pajak M5.14.
  ///
  /// In en, this message translates to:
  /// **'Cash rounding reduction'**
  String get taxReduction;

  /// Peninjauan dan fakta pajak M5.14.
  ///
  /// In en, this message translates to:
  /// **'Tax rounding breakdown unavailable. Recorded net proceeds are shown.'**
  String get taxRecordedNetOnly;

  /// Peninjauan dan fakta pajak M5.14.
  ///
  /// In en, this message translates to:
  /// **'Return details'**
  String get taxHistoricalReturn;

  /// Peninjauan dan fakta pajak M5.14.
  ///
  /// In en, this message translates to:
  /// **'Original sale'**
  String get taxOriginalSale;

  /// Peninjauan dan fakta pajak M5.14.
  ///
  /// In en, this message translates to:
  /// **'Recorded tax correction'**
  String get taxCorrection;

  /// Peninjauan dan fakta pajak M5.14.
  ///
  /// In en, this message translates to:
  /// **'This free item requires special tax treatment. Review it with the owner.'**
  String get taxUnsupportedFree;

  /// Peninjauan dan fakta pajak M5.14.
  ///
  /// In en, this message translates to:
  /// **'Saved rule'**
  String get taxExplicitRule;

  /// Peninjauan dan fakta pajak M5.14.
  ///
  /// In en, this message translates to:
  /// **'Saved mode'**
  String get taxExplicitMode;

  /// Peninjauan dan fakta pajak M5.14.
  ///
  /// In en, this message translates to:
  /// **'Effective rule'**
  String get taxProposedRule;

  /// Peninjauan dan fakta pajak M5.14.
  ///
  /// In en, this message translates to:
  /// **'Effective mode'**
  String get taxProposedMode;

  /// Peninjauan dan fakta pajak M5.14.
  ///
  /// In en, this message translates to:
  /// **'Refund already paid'**
  String get taxReturnPaid;

  /// Peninjauan dan fakta pajak M5.14.
  ///
  /// In en, this message translates to:
  /// **'Refund remaining'**
  String get taxReturnRemaining;

  /// Keuangan M5.15 · Keuangan
  ///
  /// In en, this message translates to:
  /// **'Finance'**
  String get financeMenu;

  /// Keuangan M5.15 · Manajemen Keuangan Usaha
  ///
  /// In en, this message translates to:
  /// **'Business finance'**
  String get financeTitle;

  /// Keuangan M5.15 · Akun keuangan
  ///
  /// In en, this message translates to:
  /// **'Financial accounts'**
  String get financeAccounts;

  /// Keuangan M5.15 · Saldo awal
  ///
  /// In en, this message translates to:
  /// **'Opening balances'**
  String get financeOpening;

  /// Keuangan M5.15 · Pemetaan metode pembayaran
  ///
  /// In en, this message translates to:
  /// **'Payment method mapping'**
  String get financeMapping;

  /// Keuangan M5.15 · Riwayat keuangan
  ///
  /// In en, this message translates to:
  /// **'Financial journal'**
  String get financeHistory;

  /// Keuangan M5.15 · Tambah akun keuangan
  ///
  /// In en, this message translates to:
  /// **'Add financial account'**
  String get financeNewAccount;

  /// Keuangan M5.15 · Nama akun
  ///
  /// In en, this message translates to:
  /// **'Account name'**
  String get financeAccountName;

  /// Keuangan M5.15 · Jenis akun
  ///
  /// In en, this message translates to:
  /// **'Account type'**
  String get financeAccountKind;

  /// Keuangan M5.15 · Siapkan saldo awal
  ///
  /// In en, this message translates to:
  /// **'Set up opening balances'**
  String get financeSetup;

  /// Keuangan M5.15 · Tinjau posisi awal untuk mulai mencatat. Penjualan tetap bisa berjalan.
  ///
  /// In en, this message translates to:
  /// **'Review opening positions to start the journal.'**
  String get financeSetupHint;

  /// Keuangan M5.15 · Saldo tersedia tercatat
  ///
  /// In en, this message translates to:
  /// **'Recorded available funds'**
  String get financeAvailable;

  /// Keuangan M5.15 · Dana menunggu pencairan
  ///
  /// In en, this message translates to:
  /// **'Funds awaiting settlement'**
  String get financePending;

  /// Keuangan M5.15 · Saldo belum diketahui
  ///
  /// In en, this message translates to:
  /// **'Balance unknown'**
  String get financeUnknown;

  /// Keuangan M5.15 · Mutasi tercatat sejak aktivasi
  ///
  /// In en, this message translates to:
  /// **'Recorded movement since activation'**
  String get financeNetMovement;

  /// Keuangan M5.15 · Sebagian saldo awal belum diketahui.
  ///
  /// In en, this message translates to:
  /// **'Some opening balances are unknown.'**
  String get financePartialBalance;

  /// Keuangan M5.15 · Belum terklasifikasi
  ///
  /// In en, this message translates to:
  /// **'Unassigned'**
  String get financeUnassigned;

  /// Keuangan M5.15 · kejadian tanpa tujuan dana yang diketahui
  ///
  /// In en, this message translates to:
  /// **'events with no confirmed fund account'**
  String get financeUnassignedEvents;

  /// Keuangan M5.15 · Pengaturan akun dan pembayaran
  ///
  /// In en, this message translates to:
  /// **'Account and payment settings'**
  String get financeControls;

  /// Keuangan M5.15 · Diarsipkan
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get financeArchived;

  /// Keuangan M5.15 · Arsipkan akun
  ///
  /// In en, this message translates to:
  /// **'Archive account'**
  String get financeArchive;

  /// Keuangan M5.15 · Lepaskan pemetaan aktif. Akun yang sudah dipakai memerlukan saldo awal diketahui dan saldo tercatat nol sebelum bisa diarsipkan.
  ///
  /// In en, this message translates to:
  /// **'Remove the current mappings. An account with activity can be archived once its opening balance is known and its recorded balance is zero.'**
  String get financeArchiveBlocked;

  /// Keuangan M5.15 · Saldo awal berlaku saat dikonfirmasi. Kosong berarti belum diketahui. Masukkan 0 untuk saldo yang dipastikan nol.
  ///
  /// In en, this message translates to:
  /// **'Opening balances take effect at confirmation. Leave unknown balances blank. Enter 0 for a confirmed zero.'**
  String get financeOpeningHint;

  /// Keuangan M5.15 · Pratinjau posisi pada
  ///
  /// In en, this message translates to:
  /// **'Positions previewed at'**
  String get financePreviewAt;

  /// Keuangan M5.15 · Mulai dicatat pada
  ///
  /// In en, this message translates to:
  /// **'Recording started at'**
  String get financeCutoff;

  /// Keuangan M5.15 · Konfirmasi dan mulai pencatatan
  ///
  /// In en, this message translates to:
  /// **'Confirm and start recording'**
  String get financeConfirmOpening;

  /// Keuangan M5.15 · Perubahan berlaku pada pencatatan berikutnya. Tujuan adalah akun tercatat. Tunai memakai laci hanya bila gerakan fisiknya tercatat.
  ///
  /// In en, this message translates to:
  /// **'Changes apply to future entries. The destination is a recorded account. Cash uses the drawer account when the transaction identifies the drawer as its source.'**
  String get financeMappingHint;

  /// Keuangan M5.15 · Tujuan dana
  ///
  /// In en, this message translates to:
  /// **'Fund destination'**
  String get financeDestination;

  /// Keuangan M5.15 · Halaman sebelumnya
  ///
  /// In en, this message translates to:
  /// **'Previous page'**
  String get financePrevious;

  /// Keuangan M5.15 · Halaman berikutnya
  ///
  /// In en, this message translates to:
  /// **'Next page'**
  String get financeNext;

  /// Keuangan M5.15 · Belum ada kejadian keuangan tercatat.
  ///
  /// In en, this message translates to:
  /// **'There are no recorded financial events yet.'**
  String get financeEmptyHistory;

  /// Keuangan M5.15 · Buka bukti sumber
  ///
  /// In en, this message translates to:
  /// **'Open source record'**
  String get financeOpenSource;

  /// Keuangan M5.15 · Referensi sumber
  ///
  /// In en, this message translates to:
  /// **'Source reference'**
  String get financeSource;

  /// Keuangan M5.15 · Referensi terkait
  ///
  /// In en, this message translates to:
  /// **'Related reference'**
  String get financeRelated;

  /// Keuangan M5.15 · Periksa nama, jenis akun atau nominal yang dipilih.
  ///
  /// In en, this message translates to:
  /// **'Check the name, account type or amount.'**
  String get financeInvalid;

  /// Keuangan M5.15 · Data telah berubah. Kembali dan tinjau posisi atau pengaturan terbaru.
  ///
  /// In en, this message translates to:
  /// **'The data changed. Go back and review the latest positions or settings.'**
  String get financeChanged;

  /// Keuangan M5.15 · Cakupan biaya persediaan atau HPP belum lengkap.
  ///
  /// In en, this message translates to:
  /// **'Inventory cost or cost of sales coverage is incomplete.'**
  String get financeCostPartial;

  /// Keuangan M5.15 · Klasifikasi pajak lama belum lengkap.
  ///
  /// In en, this message translates to:
  /// **'Historical tax classification is incomplete.'**
  String get financeTaxPartial;

  /// Keuangan M5.15 · Biaya penyedia belum diketahui.
  ///
  /// In en, this message translates to:
  /// **'Provider fee unknown.'**
  String get financeFeeUnknown;

  /// Keuangan M5.15 · Sumber memuat estimasi biaya penyedia.
  ///
  /// In en, this message translates to:
  /// **'Source includes an estimated provider fee.'**
  String get financeFeeEstimated;

  /// Keuangan M5.15 · Selisih hitung laci belum diketahui.
  ///
  /// In en, this message translates to:
  /// **'Drawer count variance is unknown.'**
  String get financeDrawerUnknown;

  /// Keuangan M5.15 · Estimasi biaya penyedia
  ///
  /// In en, this message translates to:
  /// **'Estimated provider fee'**
  String get financeEstimatedCost;

  /// Keuangan M5.15 · Estimasi biaya penyedia tercatat nol.
  ///
  /// In en, this message translates to:
  /// **'Recorded provider fee estimate is zero.'**
  String get financeEstimatedZero;

  /// Keuangan M5.15 · Revisi biaya aktual penyedia
  ///
  /// In en, this message translates to:
  /// **'Actual provider fee revision'**
  String get financeActualFee;

  /// Keuangan M5.15 · Laci kasir
  ///
  /// In en, this message translates to:
  /// **'Cash drawer'**
  String get financeName_drawer;

  /// Keuangan M5.15 · Kas cadangan
  ///
  /// In en, this message translates to:
  /// **'Cash reserve'**
  String get financeName_reserve;

  /// Keuangan M5.15 · Rekening bank
  ///
  /// In en, this message translates to:
  /// **'Bank account'**
  String get financeName_bank;

  /// Keuangan M5.15 · Dompet digital
  ///
  /// In en, this message translates to:
  /// **'Digital wallet'**
  String get financeName_wallet;

  /// Keuangan M5.15 · Menunggu pencairan
  ///
  /// In en, this message translates to:
  /// **'Pending settlement'**
  String get financeName_pending;

  /// Keuangan M5.15 · Akun dana lainnya
  ///
  /// In en, this message translates to:
  /// **'Other fund account'**
  String get financeName_other;

  /// Keuangan M5.15 · Dana belum terklasifikasi
  ///
  /// In en, this message translates to:
  /// **'Unassigned funds'**
  String get financeName_unassigned;

  /// Keuangan M5.15 · Piutang pelanggan
  ///
  /// In en, this message translates to:
  /// **'Customer receivables'**
  String get financeName_receivable;

  /// Keuangan M5.15 · Nilai persediaan tercatat
  ///
  /// In en, this message translates to:
  /// **'Recorded inventory value'**
  String get financeName_inventory;

  /// Keuangan M5.15 · Utang supplier
  ///
  /// In en, this message translates to:
  /// **'Supplier payables'**
  String get financeName_supplierPayable;

  /// Keuangan M5.15 · Kredit supplier
  ///
  /// In en, this message translates to:
  /// **'Supplier credits'**
  String get financeName_supplierCredit;

  /// Keuangan M5.15 · Kewajiban refund
  ///
  /// In en, this message translates to:
  /// **'Refunds due'**
  String get financeName_refundPayable;

  /// Keuangan M5.15 · Pajak terusan tercatat
  ///
  /// In en, this message translates to:
  /// **'Recorded pass-through tax'**
  String get financeName_tax;

  /// Keuangan M5.15 · Hasil penjualan barang
  ///
  /// In en, this message translates to:
  /// **'Goods proceeds'**
  String get financeName_goods;

  /// Keuangan M5.15 · Hasil biaya layanan
  ///
  /// In en, this message translates to:
  /// **'Service charge proceeds'**
  String get financeName_admin;

  /// Keuangan M5.15 · Harga pokok penjualan
  ///
  /// In en, this message translates to:
  /// **'Cost of sales'**
  String get financeName_cogs;

  /// Keuangan M5.15 · HPP referensi di luar stok
  ///
  /// In en, this message translates to:
  /// **'Non-stock reference cost'**
  String get financeName_costBasis;

  /// Keuangan M5.15 · Pendanaan stok belum terklasifikasi
  ///
  /// In en, this message translates to:
  /// **'Unclassified stock funding'**
  String get financeName_inventoryFunding;

  /// Keuangan M5.15 · Koreksi atau kehilangan stok
  ///
  /// In en, this message translates to:
  /// **'Stock adjustment or loss'**
  String get financeName_stockAdjustment;

  /// Keuangan M5.15 · Biaya aktual penyedia
  ///
  /// In en, this message translates to:
  /// **'Actual provider cost'**
  String get financeName_providerCost;

  /// Keuangan M5.15 · Biaya penyedia tercatat untuk rekonsiliasi
  ///
  /// In en, this message translates to:
  /// **'Recorded provider fee clearing'**
  String get financeName_providerClearing;

  /// Keuangan M5.15 · Tujuan gerakan laci belum terklasifikasi
  ///
  /// In en, this message translates to:
  /// **'Unclassified drawer counterpart'**
  String get financeName_drawerCounterpart;

  /// Keuangan M5.15 · Penyeimbang posisi awal
  ///
  /// In en, this message translates to:
  /// **'Opening position offset'**
  String get financeName_openingOffset;

  /// Keuangan M5.15 · Penjualan
  ///
  /// In en, this message translates to:
  /// **'Sale'**
  String get financeName_sale;

  /// Keuangan M5.15 · Pelunasan kasbon
  ///
  /// In en, this message translates to:
  /// **'Receivable collection'**
  String get financeName_collection;

  /// Keuangan M5.15 · Pembalikan pembayaran
  ///
  /// In en, this message translates to:
  /// **'Payment reversal'**
  String get financeName_paymentReversal;

  /// Keuangan M5.15 · Pembatalan penjualan
  ///
  /// In en, this message translates to:
  /// **'Sale cancellation'**
  String get financeName_saleReversal;

  /// Keuangan M5.15 · Retur penjualan
  ///
  /// In en, this message translates to:
  /// **'Sale return'**
  String get financeName_saleReturn;

  /// Keuangan M5.15 · Pembayaran refund
  ///
  /// In en, this message translates to:
  /// **'Refund payout'**
  String get financeName_refund;

  /// Keuangan M5.15 · Pengamatan biaya refund
  ///
  /// In en, this message translates to:
  /// **'Refund fee observation'**
  String get financeName_refundFee;

  /// Keuangan M5.15 · Gerakan nilai persediaan
  ///
  /// In en, this message translates to:
  /// **'Inventory value movement'**
  String get financeName_stock;

  /// Keuangan M5.15 · Tagihan supplier
  ///
  /// In en, this message translates to:
  /// **'Supplier invoice'**
  String get financeName_supplierInvoice;

  /// Keuangan M5.15 · Pembatalan tagihan supplier
  ///
  /// In en, this message translates to:
  /// **'Supplier invoice cancellation'**
  String get financeName_supplierVoid;

  /// Keuangan M5.15 · Pembayaran supplier
  ///
  /// In en, this message translates to:
  /// **'Supplier payment'**
  String get financeName_supplierPayment;

  /// Keuangan M5.15 · Pembalikan pembayaran supplier
  ///
  /// In en, this message translates to:
  /// **'Supplier payment reversal'**
  String get financeName_supplierPaymentReversal;

  /// Keuangan M5.15 · Pembalikan kredit supplier
  ///
  /// In en, this message translates to:
  /// **'Supplier credit reversal'**
  String get financeName_supplierCreditReversal;

  /// Keuangan M5.15 · Alokasi kredit ke utang supplier
  ///
  /// In en, this message translates to:
  /// **'Supplier credit allocation'**
  String get financeName_supplierAllocation;

  /// Keuangan M5.15 · Pembalikan alokasi kredit supplier
  ///
  /// In en, this message translates to:
  /// **'Supplier credit allocation reversal'**
  String get financeName_supplierAllocationReversal;

  /// Keuangan M5.15 · Refund dari supplier
  ///
  /// In en, this message translates to:
  /// **'Supplier refund'**
  String get financeName_supplierRefund;

  /// Keuangan M5.15 · Pembalikan refund supplier
  ///
  /// In en, this message translates to:
  /// **'Supplier refund reversal'**
  String get financeName_supplierRefundReversal;

  /// Koreksi tujuan tunai untuk koreksi M5.15
  ///
  /// In en, this message translates to:
  /// **'Cash destination correction'**
  String get financeName_cashCorrection;

  /// Nol terkonfirmasi untuk koreksi M5.15
  ///
  /// In en, this message translates to:
  /// **'Confirmed zero'**
  String get financeOpeningZero;

  /// Nominal saldo awal untuk koreksi M5.15
  ///
  /// In en, this message translates to:
  /// **'Opening amount'**
  String get financeOpeningAmount;

  /// Biarkan belum diketahui untuk koreksi M5.15
  ///
  /// In en, this message translates to:
  /// **'Keep unknown'**
  String get financeKeepOpening;

  /// No description provided for @financeName_income.
  ///
  /// In en, this message translates to:
  /// **'Other income'**
  String get financeName_income;

  /// No description provided for @financeName_expense.
  ///
  /// In en, this message translates to:
  /// **'Business expense'**
  String get financeName_expense;

  /// No description provided for @financeName_capital.
  ///
  /// In en, this message translates to:
  /// **'Capital contribution'**
  String get financeName_capital;

  /// No description provided for @financeName_withdrawal.
  ///
  /// In en, this message translates to:
  /// **'Owner withdrawal'**
  String get financeName_withdrawal;

  /// No description provided for @financeName_transfer.
  ///
  /// In en, this message translates to:
  /// **'Account transfer'**
  String get financeName_transfer;

  /// No description provided for @financeName_asset.
  ///
  /// In en, this message translates to:
  /// **'Business asset purchase'**
  String get financeName_asset;

  /// No description provided for @financeName_loan.
  ///
  /// In en, this message translates to:
  /// **'Loan proceeds'**
  String get financeName_loan;

  /// No description provided for @financeName_principal.
  ///
  /// In en, this message translates to:
  /// **'Loan principal repayment'**
  String get financeName_principal;

  /// No description provided for @financeName_otherIncome.
  ///
  /// In en, this message translates to:
  /// **'Other income'**
  String get financeName_otherIncome;

  /// No description provided for @financeName_operatingExpense.
  ///
  /// In en, this message translates to:
  /// **'Paid operating expense'**
  String get financeName_operatingExpense;

  /// No description provided for @financeName_ownerCapital.
  ///
  /// In en, this message translates to:
  /// **'Owner capital'**
  String get financeName_ownerCapital;

  /// No description provided for @financeName_ownerWithdrawal.
  ///
  /// In en, this message translates to:
  /// **'Owner drawings'**
  String get financeName_ownerWithdrawal;

  /// No description provided for @financeName_businessAsset.
  ///
  /// In en, this message translates to:
  /// **'Business asset acquisition'**
  String get financeName_businessAsset;

  /// No description provided for @financeName_loanPrincipal.
  ///
  /// In en, this message translates to:
  /// **'Loan principal'**
  String get financeName_loanPrincipal;

  /// No description provided for @financeSeed_commission.
  ///
  /// In en, this message translates to:
  /// **'Commission'**
  String get financeSeed_commission;

  /// No description provided for @financeSeed_services.
  ///
  /// In en, this message translates to:
  /// **'Non-POS services'**
  String get financeSeed_services;

  /// No description provided for @financeSeed_rentIncome.
  ///
  /// In en, this message translates to:
  /// **'Rental income'**
  String get financeSeed_rentIncome;

  /// No description provided for @financeSeed_incentive.
  ///
  /// In en, this message translates to:
  /// **'Bonus or incentive'**
  String get financeSeed_incentive;

  /// No description provided for @financeSeed_interestIncome.
  ///
  /// In en, this message translates to:
  /// **'Interest income'**
  String get financeSeed_interestIncome;

  /// No description provided for @financeSeed_otherIncome.
  ///
  /// In en, this message translates to:
  /// **'Other income'**
  String get financeSeed_otherIncome;

  /// No description provided for @financeSeed_utilities.
  ///
  /// In en, this message translates to:
  /// **'Utilities and internet'**
  String get financeSeed_utilities;

  /// No description provided for @financeSeed_wages.
  ///
  /// In en, this message translates to:
  /// **'Salaries and wages'**
  String get financeSeed_wages;

  /// No description provided for @financeSeed_rentExpense.
  ///
  /// In en, this message translates to:
  /// **'Rent'**
  String get financeSeed_rentExpense;

  /// No description provided for @financeSeed_transport.
  ///
  /// In en, this message translates to:
  /// **'Transport'**
  String get financeSeed_transport;

  /// No description provided for @financeSeed_supplies.
  ///
  /// In en, this message translates to:
  /// **'Store supplies'**
  String get financeSeed_supplies;

  /// No description provided for @financeSeed_maintenance.
  ///
  /// In en, this message translates to:
  /// **'Maintenance and repairs'**
  String get financeSeed_maintenance;

  /// No description provided for @financeSeed_marketing.
  ///
  /// In en, this message translates to:
  /// **'Marketing'**
  String get financeSeed_marketing;

  /// No description provided for @financeSeed_cleaning.
  ///
  /// In en, this message translates to:
  /// **'Cleaning and security'**
  String get financeSeed_cleaning;

  /// No description provided for @financeSeed_administration.
  ///
  /// In en, this message translates to:
  /// **'Administration and services'**
  String get financeSeed_administration;

  /// No description provided for @financeSeed_interestExpense.
  ///
  /// In en, this message translates to:
  /// **'Loan interest'**
  String get financeSeed_interestExpense;

  /// No description provided for @financeSeed_otherExpense.
  ///
  /// In en, this message translates to:
  /// **'Other expense'**
  String get financeSeed_otherExpense;

  /// No description provided for @financeCategories.
  ///
  /// In en, this message translates to:
  /// **'Transaction categories'**
  String get financeCategories;

  /// No description provided for @financeManualActions.
  ///
  /// In en, this message translates to:
  /// **'Income and expenses'**
  String get financeManualActions;

  /// No description provided for @financeManualSettings.
  ///
  /// In en, this message translates to:
  /// **'Finance settings'**
  String get financeManualSettings;

  /// No description provided for @financeSpecial.
  ///
  /// In en, this message translates to:
  /// **'Other financial transactions'**
  String get financeSpecial;

  /// No description provided for @financeResolveResidual.
  ///
  /// In en, this message translates to:
  /// **'Record an archived balance transfer'**
  String get financeResolveResidual;

  /// No description provided for @financeArchivedResidual.
  ///
  /// In en, this message translates to:
  /// **'Recorded balances in archived accounts'**
  String get financeArchivedResidual;

  /// No description provided for @financeArchivedResidualHelp.
  ///
  /// In en, this message translates to:
  /// **'These funds are shown separately and are unavailable for ordinary entries. Figures with an unknown opening show recorded movements only.'**
  String get financeArchivedResidualHelp;

  /// No description provided for @financeResidualConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm that the money actually moved and that this transfer has not been recorded or included in an opening balance.'**
  String get financeResidualConfirm;

  /// No description provided for @financeManualUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Enable the feature in finance settings and complete finance setup before recording a transaction.'**
  String get financeManualUnavailable;

  /// No description provided for @financeManualDrawer.
  ///
  /// In en, this message translates to:
  /// **'For a drawer transaction, use today\'s active session and enter the exact cash denominations.'**
  String get financeManualDrawer;

  /// No description provided for @financeManualDrawerCorrection.
  ///
  /// In en, this message translates to:
  /// **'This transaction is linked to the physical drawer journal. Corrections are restricted to protect the recorded session balance.'**
  String get financeManualDrawerCorrection;

  /// No description provided for @financeManualNegative.
  ///
  /// In en, this message translates to:
  /// **'The recorded balance will go negative. Continue if the transaction actually occurred.'**
  String get financeManualNegative;

  /// No description provided for @financeManualConfirm.
  ///
  /// In en, this message translates to:
  /// **'Save this completed financial transaction?'**
  String get financeManualConfirm;

  /// No description provided for @financeManualAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get financeManualAmount;

  /// No description provided for @financeManualCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get financeManualCategory;

  /// No description provided for @financePaidFrom.
  ///
  /// In en, this message translates to:
  /// **'Paid from'**
  String get financePaidFrom;

  /// No description provided for @financeReceivedTo.
  ///
  /// In en, this message translates to:
  /// **'Received into'**
  String get financeReceivedTo;

  /// No description provided for @financeEffectiveDate.
  ///
  /// In en, this message translates to:
  /// **'Effective date'**
  String get financeEffectiveDate;

  /// No description provided for @financeManualNote.
  ///
  /// In en, this message translates to:
  /// **'Optional note'**
  String get financeManualNote;

  /// No description provided for @financeManualReason.
  ///
  /// In en, this message translates to:
  /// **'Correction reason'**
  String get financeManualReason;

  /// No description provided for @financeCashierGrantHelp.
  ///
  /// In en, this message translates to:
  /// **'Cashier permissions apply to the mapped drawer account. Balances, history and other accounts are available to the owner.'**
  String get financeCashierGrantHelp;

  /// No description provided for @financeCategoryAdd.
  ///
  /// In en, this message translates to:
  /// **'Add category'**
  String get financeCategoryAdd;

  /// No description provided for @financeManualEdit.
  ///
  /// In en, this message translates to:
  /// **'Correct transaction'**
  String get financeManualEdit;

  /// No description provided for @financeManualReverse.
  ///
  /// In en, this message translates to:
  /// **'Reverse transaction'**
  String get financeManualReverse;

  /// No description provided for @financeManualReverseConfirm.
  ///
  /// In en, this message translates to:
  /// **'A reversing entry will be posted. The original stays in history.'**
  String get financeManualReverseConfirm;

  /// No description provided for @financeHistoryFilters.
  ///
  /// In en, this message translates to:
  /// **'History filters'**
  String get financeHistoryFilters;

  /// No description provided for @financeFilterFrom.
  ///
  /// In en, this message translates to:
  /// **'From date'**
  String get financeFilterFrom;

  /// No description provided for @financeFilterTo.
  ///
  /// In en, this message translates to:
  /// **'Through date'**
  String get financeFilterTo;

  /// No description provided for @financeFilterKind.
  ///
  /// In en, this message translates to:
  /// **'Transaction type'**
  String get financeFilterKind;

  /// No description provided for @financeFilterSource.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get financeFilterSource;

  /// No description provided for @financeFilterActor.
  ///
  /// In en, this message translates to:
  /// **'Actor role'**
  String get financeFilterActor;

  /// No description provided for @financeFilterStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get financeFilterStatus;

  /// No description provided for @financeFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get financeFilterAll;

  /// No description provided for @financeFilterManual.
  ///
  /// In en, this message translates to:
  /// **'Manual'**
  String get financeFilterManual;

  /// No description provided for @financeFilterAutomatic.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get financeFilterAutomatic;

  /// No description provided for @financeFilterOwner.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get financeFilterOwner;

  /// No description provided for @financeFilterCashier.
  ///
  /// In en, this message translates to:
  /// **'Cashier'**
  String get financeFilterCashier;

  /// No description provided for @financeStatusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get financeStatusActive;

  /// No description provided for @financeStatusReversed.
  ///
  /// In en, this message translates to:
  /// **'Reversed'**
  String get financeStatusReversed;

  /// No description provided for @financeStatusCorrected.
  ///
  /// In en, this message translates to:
  /// **'Corrected'**
  String get financeStatusCorrected;

  /// No description provided for @financeStatusReversal.
  ///
  /// In en, this message translates to:
  /// **'Reversing entry'**
  String get financeStatusReversal;

  /// No description provided for @financeOriginalEntry.
  ///
  /// In en, this message translates to:
  /// **'Original transaction'**
  String get financeOriginalEntry;

  /// No description provided for @financeReplacementEntry.
  ///
  /// In en, this message translates to:
  /// **'Replacement transaction'**
  String get financeReplacementEntry;

  /// No description provided for @financePostedAt.
  ///
  /// In en, this message translates to:
  /// **'Posted at'**
  String get financePostedAt;

  /// No description provided for @financeIncomeHelp.
  ///
  /// In en, this message translates to:
  /// **'Record money received outside POS sales. Use the original workflow for sales, receivable collections, returns and supplier credits.'**
  String get financeIncomeHelp;

  /// No description provided for @financeExpenseHelp.
  ///
  /// In en, this message translates to:
  /// **'Record expenses already paid. Use the original workflow for stock purchases and automatically recorded fees.'**
  String get financeExpenseHelp;

  /// No description provided for @financeDuplicate.
  ///
  /// In en, this message translates to:
  /// **'This category name is already in use.'**
  String get financeDuplicate;

  /// No description provided for @financeManualProceed.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get financeManualProceed;

  /// No description provided for @financeManualSaved.
  ///
  /// In en, this message translates to:
  /// **'Transaction saved.'**
  String get financeManualSaved;

  /// No description provided for @financeRecoveryTitle.
  ///
  /// In en, this message translates to:
  /// **'Recover financial transaction'**
  String get financeRecoveryTitle;

  /// No description provided for @financeRecoveryRequired.
  ///
  /// In en, this message translates to:
  /// **'Resolve or discard the previous transaction in recovery.'**
  String get financeRecoveryRequired;

  /// No description provided for @financeRecoveryEmpty.
  ///
  /// In en, this message translates to:
  /// **'There is no transaction to recover.'**
  String get financeRecoveryEmpty;

  /// No description provided for @financeRecoveryPending.
  ///
  /// In en, this message translates to:
  /// **'Submission was interrupted. Retry with the same transaction identity.'**
  String get financeRecoveryPending;

  /// No description provided for @financeRecoveryFailed.
  ///
  /// In en, this message translates to:
  /// **'The attempt failed. Retry if conditions are correct, or discard it and review the transaction again.'**
  String get financeRecoveryFailed;

  /// No description provided for @financeRecoveryRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get financeRecoveryRetry;

  /// No description provided for @financeRecoveryDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard attempt'**
  String get financeRecoveryDiscard;

  /// No description provided for @financeRecoveryDiscardHelp.
  ///
  /// In en, this message translates to:
  /// **'Discard this unposted submission?'**
  String get financeRecoveryDiscardHelp;

  /// No description provided for @financeRecoveryAcknowledge.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get financeRecoveryAcknowledge;

  /// No description provided for @financeDrawerMetadata.
  ///
  /// In en, this message translates to:
  /// **'Correct drawer transaction details'**
  String get financeDrawerMetadata;

  /// No description provided for @financeDrawerMetadataHelp.
  ///
  /// In en, this message translates to:
  /// **'Edit the category or note. The amount, accounts, time and cash denominations stay the same.'**
  String get financeDrawerMetadataHelp;

  /// No description provided for @financeMetadataHistory.
  ///
  /// In en, this message translates to:
  /// **'Details change history'**
  String get financeMetadataHistory;

  /// No description provided for @financeManualFilterHelp.
  ///
  /// In en, this message translates to:
  /// **'Status and actor filters apply to manual transactions. Automatic entries follow their source documents.'**
  String get financeManualFilterHelp;

  /// No description provided for @financeCashierResolution.
  ///
  /// In en, this message translates to:
  /// **'Resolve blocked cashier transaction'**
  String get financeCashierResolution;

  /// No description provided for @financeCashierInspect.
  ///
  /// In en, this message translates to:
  /// **'Review blocked transaction'**
  String get financeCashierInspect;

  /// No description provided for @financeCashierResolutionRequired.
  ///
  /// In en, this message translates to:
  /// **'Ask the owner to resolve the previous cashier submission in financial recovery.'**
  String get financeCashierResolutionRequired;

  /// No description provided for @financeCashierResolved.
  ///
  /// In en, this message translates to:
  /// **'The cashier recovery result was retired.'**
  String get financeCashierResolved;

  /// No description provided for @financeCashierAcknowledgeHelp.
  ///
  /// In en, this message translates to:
  /// **'Acknowledge the existing result and keep its posting.'**
  String get financeCashierAcknowledgeHelp;

  /// No description provided for @financePayout.
  ///
  /// In en, this message translates to:
  /// **'Payouts'**
  String get financePayout;

  /// No description provided for @financeReconciliation.
  ///
  /// In en, this message translates to:
  /// **'Reconciliation'**
  String get financeReconciliation;

  /// No description provided for @financePayoutPolicy.
  ///
  /// In en, this message translates to:
  /// **'Payout and reconciliation settings'**
  String get financePayoutPolicy;

  /// No description provided for @financePayoutProvider.
  ///
  /// In en, this message translates to:
  /// **'Provider (pending account)'**
  String get financePayoutProvider;

  /// No description provided for @financePayoutProviders.
  ///
  /// In en, this message translates to:
  /// **'Provider setup'**
  String get financePayoutProviders;

  /// No description provided for @financePayoutDeclared.
  ///
  /// In en, this message translates to:
  /// **'Gross reported by provider'**
  String get financePayoutDeclared;

  /// No description provided for @financePayoutNet.
  ///
  /// In en, this message translates to:
  /// **'Actual deposit received'**
  String get financePayoutNet;

  /// No description provided for @financePayoutMdr.
  ///
  /// In en, this message translates to:
  /// **'Actual MDR (blank if unknown)'**
  String get financePayoutMdr;

  /// No description provided for @financePayoutOtherFee.
  ///
  /// In en, this message translates to:
  /// **'Other withheld fee (blank if unknown)'**
  String get financePayoutOtherFee;

  /// No description provided for @financePayoutEvidence.
  ///
  /// In en, this message translates to:
  /// **'Evidence and explanation'**
  String get financePayoutEvidence;

  /// No description provided for @financePayoutReference.
  ///
  /// In en, this message translates to:
  /// **'External reference (optional)'**
  String get financePayoutReference;

  /// No description provided for @financePayoutDifference.
  ///
  /// In en, this message translates to:
  /// **'Unexplained difference'**
  String get financePayoutDifference;

  /// No description provided for @financePayoutDuplicateReference.
  ///
  /// In en, this message translates to:
  /// **'This provider already has a payout with that reference. Check its history.'**
  String get financePayoutDuplicateReference;

  /// No description provided for @financePayoutDependent.
  ///
  /// In en, this message translates to:
  /// **'Correct dependent payouts or provider credit offsets first, starting with the most recent.'**
  String get financePayoutDependent;

  /// No description provided for @financePayoutBatch.
  ///
  /// In en, this message translates to:
  /// **'Batch payouts'**
  String get financePayoutBatch;

  /// No description provided for @financePayoutPartial.
  ///
  /// In en, this message translates to:
  /// **'Partial payouts'**
  String get financePayoutPartial;

  /// No description provided for @financePayoutMatching.
  ///
  /// In en, this message translates to:
  /// **'Detailed matching'**
  String get financePayoutMatching;

  /// No description provided for @financePayoutReview.
  ///
  /// In en, this message translates to:
  /// **'Discrepancy review'**
  String get financePayoutReview;

  /// No description provided for @financePayoutExpectation.
  ///
  /// In en, this message translates to:
  /// **'Expected days to payout (optional)'**
  String get financePayoutExpectation;

  /// No description provided for @financePayoutDue.
  ///
  /// In en, this message translates to:
  /// **'Beyond the owner\'s estimate'**
  String get financePayoutDue;

  /// No description provided for @financePayoutNew.
  ///
  /// In en, this message translates to:
  /// **'Record payout'**
  String get financePayoutNew;

  /// No description provided for @financePayoutRemaining.
  ///
  /// In en, this message translates to:
  /// **'Pending funds'**
  String get financePayoutRemaining;

  /// No description provided for @financePayoutEstimated.
  ///
  /// In en, this message translates to:
  /// **'Original MDR estimate'**
  String get financePayoutEstimated;

  /// No description provided for @financePayoutActualHelp.
  ///
  /// In en, this message translates to:
  /// **'Enter a payout already received. Enter only documented fees withheld from this payout. Review any fee or transfer already posted before recording.'**
  String get financePayoutActualHelp;

  /// No description provided for @financePayoutAllocated.
  ///
  /// In en, this message translates to:
  /// **'Principal discharged from this receipt'**
  String get financePayoutAllocated;

  /// No description provided for @financePayoutReverse.
  ///
  /// In en, this message translates to:
  /// **'Reverse erroneous payout record'**
  String get financePayoutReverse;

  /// No description provided for @financePayoutDisputed.
  ///
  /// In en, this message translates to:
  /// **'Review refund or reversal evidence'**
  String get financePayoutDisputed;

  /// No description provided for @financePayoutReverseHelp.
  ///
  /// In en, this message translates to:
  /// **'This reverses the bookkeeping entry. It does not move money externally.'**
  String get financePayoutReverseHelp;

  /// No description provided for @financeName_settlement.
  ///
  /// In en, this message translates to:
  /// **'Payout'**
  String get financeName_settlement;

  /// No description provided for @financeName_settlementReversal.
  ///
  /// In en, this message translates to:
  /// **'Payout reversal'**
  String get financeName_settlementReversal;

  /// No description provided for @financeReconciliationActual.
  ///
  /// In en, this message translates to:
  /// **'Actual balance (entered by owner)'**
  String get financeReconciliationActual;

  /// No description provided for @financeReconciliationRecorded.
  ///
  /// In en, this message translates to:
  /// **'Recorded balance at observation time'**
  String get financeReconciliationRecorded;

  /// No description provided for @financeReconciliationObservation.
  ///
  /// In en, this message translates to:
  /// **'Record a balance observation'**
  String get financeReconciliationObservation;

  /// No description provided for @financeReconciliationDrawerCount.
  ///
  /// In en, this message translates to:
  /// **'Choose a count from a closed drawer session.'**
  String get financeReconciliationDrawerCount;

  /// No description provided for @financeReconciliationExpected.
  ///
  /// In en, this message translates to:
  /// **'Expected physical cash'**
  String get financeReconciliationExpected;

  /// No description provided for @financeReconciliationUnknown.
  ///
  /// In en, this message translates to:
  /// **'Cannot compare at this cutoff. The opening balance is unknown.'**
  String get financeReconciliationUnknown;

  /// No description provided for @financeReconciliationHelp.
  ///
  /// In en, this message translates to:
  /// **'Record what you observed. Saving this comparison does not post money.'**
  String get financeReconciliationHelp;

  /// No description provided for @financeReconciliationSame.
  ///
  /// In en, this message translates to:
  /// **'Balances match'**
  String get financeReconciliationSame;

  /// No description provided for @financeReconciliationChanged.
  ///
  /// In en, this message translates to:
  /// **'Recorded balance has changed since the observation'**
  String get financeReconciliationChanged;

  /// No description provided for @financeReconciliationRecordMovement.
  ///
  /// In en, this message translates to:
  /// **'Review or record an existing financial movement'**
  String get financeReconciliationRecordMovement;

  /// No description provided for @financePayoutDeduction.
  ///
  /// In en, this message translates to:
  /// **'Link an already recorded refund or refund fee'**
  String get financePayoutDeduction;

  /// No description provided for @financePayoutSelectPage.
  ///
  /// In en, this message translates to:
  /// **'Select eligible receipts on this page'**
  String get financePayoutSelectPage;

  /// No description provided for @financePayoutPostedRefund.
  ///
  /// In en, this message translates to:
  /// **'Recorded refund deduction'**
  String get financePayoutPostedRefund;

  /// No description provided for @financePayoutPostedFee.
  ///
  /// In en, this message translates to:
  /// **'Previously recognized refund fee'**
  String get financePayoutPostedFee;

  /// No description provided for @financeStatementEvidence.
  ///
  /// In en, this message translates to:
  /// **'Statement evidence'**
  String get financeStatementEvidence;

  /// No description provided for @financeStatementAdd.
  ///
  /// In en, this message translates to:
  /// **'Record a statement line'**
  String get financeStatementAdd;

  /// No description provided for @financeStatementAmount.
  ///
  /// In en, this message translates to:
  /// **'Statement amount (negative for money out)'**
  String get financeStatementAmount;

  /// No description provided for @financeStatementUnmatched.
  ///
  /// In en, this message translates to:
  /// **'Unmatched'**
  String get financeStatementUnmatched;

  /// No description provided for @financeStatementMatched.
  ///
  /// In en, this message translates to:
  /// **'Matched to SkyBee records'**
  String get financeStatementMatched;

  /// No description provided for @financeStatementPartial.
  ///
  /// In en, this message translates to:
  /// **'Partially matched'**
  String get financeStatementPartial;

  /// No description provided for @financeStatementReview.
  ///
  /// In en, this message translates to:
  /// **'Source changed. Review this match.'**
  String get financeStatementReview;

  /// No description provided for @financeStatementReopened.
  ///
  /// In en, this message translates to:
  /// **'Match reopened'**
  String get financeStatementReopened;

  /// No description provided for @financeStatementMatch.
  ///
  /// In en, this message translates to:
  /// **'Link to a recorded entry'**
  String get financeStatementMatch;

  /// No description provided for @financeStatementReopen.
  ///
  /// In en, this message translates to:
  /// **'Reopen match'**
  String get financeStatementReopen;

  /// No description provided for @financeStatementCandidates.
  ///
  /// In en, this message translates to:
  /// **'Candidate records. Confirm only with evidence.'**
  String get financeStatementCandidates;

  /// No description provided for @financeStatementLinkAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount to match'**
  String get financeStatementLinkAmount;

  /// No description provided for @financeStatementNoJournal.
  ///
  /// In en, this message translates to:
  /// **'Recording or matching statement evidence never posts money.'**
  String get financeStatementNoJournal;

  /// No description provided for @financePayoutOpenDifference.
  ///
  /// In en, this message translates to:
  /// **'Outstanding difference'**
  String get financePayoutOpenDifference;

  /// No description provided for @financePayoutEntryError.
  ///
  /// In en, this message translates to:
  /// **'Recording error'**
  String get financePayoutEntryError;

  /// No description provided for @financePayoutRounding.
  ///
  /// In en, this message translates to:
  /// **'Documented rounding'**
  String get financePayoutRounding;

  /// No description provided for @financePayoutOtherReason.
  ///
  /// In en, this message translates to:
  /// **'Other reason'**
  String get financePayoutOtherReason;

  /// No description provided for @financePayoutReviewHelp.
  ///
  /// In en, this message translates to:
  /// **'A review keeps the difference open unless you link a later payout that already explains it.'**
  String get financePayoutReviewHelp;

  /// No description provided for @financePayoutClassification.
  ///
  /// In en, this message translates to:
  /// **'Reason category'**
  String get financePayoutClassification;

  /// No description provided for @financePayoutFollowup.
  ///
  /// In en, this message translates to:
  /// **'Already recorded follow-up payout'**
  String get financePayoutFollowup;

  /// No description provided for @financePayoutReviewOnly.
  ///
  /// In en, this message translates to:
  /// **'Record review only'**
  String get financePayoutReviewOnly;

  /// No description provided for @financeReconciliationLink.
  ///
  /// In en, this message translates to:
  /// **'Link a statement line to this observation'**
  String get financeReconciliationLink;

  /// No description provided for @financePayoutShowSettled.
  ///
  /// In en, this message translates to:
  /// **'Include settled receipts'**
  String get financePayoutShowSettled;

  /// No description provided for @financePayoutSettled.
  ///
  /// In en, this message translates to:
  /// **'Settled'**
  String get financePayoutSettled;

  /// No description provided for @financePayoutPartialStatus.
  ///
  /// In en, this message translates to:
  /// **'Partially settled'**
  String get financePayoutPartialStatus;

  /// No description provided for @financePayoutSelectRange.
  ///
  /// In en, this message translates to:
  /// **'Select eligible receipts in date range'**
  String get financePayoutSelectRange;

  /// No description provided for @financePayoutSkipped.
  ///
  /// In en, this message translates to:
  /// **'Skipped receipts'**
  String get financePayoutSkipped;

  /// No description provided for @financePayoutBatchBound.
  ///
  /// In en, this message translates to:
  /// **'This payout exceeds the receipt limit. Keep it unposted and retain the statement for review.'**
  String get financePayoutBatchBound;

  /// No description provided for @financePayoutPayloadBound.
  ///
  /// In en, this message translates to:
  /// **'This payout exceeds the saved request limit. Keep it unposted and retain the statement for review.'**
  String get financePayoutPayloadBound;

  /// No description provided for @financeFeeOffsetHistory.
  ///
  /// In en, this message translates to:
  /// **'Provider credit history'**
  String get financeFeeOffsetHistory;

  /// No description provided for @financeFeeOffsetUndo.
  ///
  /// In en, this message translates to:
  /// **'Correct a provider credit offset'**
  String get financeFeeOffsetUndo;

  /// No description provided for @financeFeeSettled.
  ///
  /// In en, this message translates to:
  /// **'Settled fee'**
  String get financeFeeSettled;

  /// No description provided for @financePreviousPage.
  ///
  /// In en, this message translates to:
  /// **'Previous page'**
  String get financePreviousPage;

  /// No description provided for @financePayoutSelected.
  ///
  /// In en, this message translates to:
  /// **'Selected receipts'**
  String get financePayoutSelected;

  /// No description provided for @financePayoutCompletion.
  ///
  /// In en, this message translates to:
  /// **'Complete an existing payout obligation'**
  String get financePayoutCompletion;

  /// No description provided for @financePayoutDestination.
  ///
  /// In en, this message translates to:
  /// **'Account that actually received the payout'**
  String get financePayoutDestination;

  /// No description provided for @financePayoutUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Unsupported external gross'**
  String get financePayoutUnsupported;

  /// No description provided for @financePayoutPrior.
  ///
  /// In en, this message translates to:
  /// **'Review existing financial entries'**
  String get financePayoutPrior;

  /// No description provided for @financePayoutPriorHelp.
  ///
  /// In en, this message translates to:
  /// **'If one of these entries records the same movement, open it and correct the existing record before continuing. Continue only when these are separate movements.'**
  String get financePayoutPriorHelp;

  /// No description provided for @financePayoutPriorMatched.
  ///
  /// In en, this message translates to:
  /// **'This reference is already matched to a posting. Review the match and correct the existing entry before continuing.'**
  String get financePayoutPriorMatched;

  /// No description provided for @financePayoutFeeRecoverable.
  ///
  /// In en, this message translates to:
  /// **'Provider fee to recover'**
  String get financePayoutFeeRecoverable;

  /// No description provided for @financePayoutFeeDue.
  ///
  /// In en, this message translates to:
  /// **'Provider fee still due'**
  String get financePayoutFeeDue;

  /// No description provided for @financePayoutEstimatedShare.
  ///
  /// In en, this message translates to:
  /// **'Estimated MDR for the selected share'**
  String get financePayoutEstimatedShare;

  /// No description provided for @financePayoutEstimatePartial.
  ///
  /// In en, this message translates to:
  /// **'Estimate has incomplete coverage'**
  String get financePayoutEstimatePartial;

  /// No description provided for @financePayoutEstimateDifference.
  ///
  /// In en, this message translates to:
  /// **'Actual MDR minus estimate'**
  String get financePayoutEstimateDifference;

  /// No description provided for @financePayoutFeeOffset.
  ///
  /// In en, this message translates to:
  /// **'Apply a confirmed provider credit'**
  String get financePayoutFeeOffset;

  /// Action to clear the current text field or search query.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// Action that opens an editor from the store setup summary.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// Action on a selected row, pricing rule, or point redemption.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// Label for the number of inventory units in a stock cause correction.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get quantity;

  /// Shown when a report encounters facts with different currency metadata.
  ///
  /// In en, this message translates to:
  /// **'Report data contains different currencies. Review the records included in this period.'**
  String get reportCurrencyMismatch;

  /// No description provided for @operationPreparingReport.
  ///
  /// In en, this message translates to:
  /// **'Preparing report…'**
  String get operationPreparingReport;

  /// No description provided for @operationWritingReport.
  ///
  /// In en, this message translates to:
  /// **'Writing and verifying report file…'**
  String get operationWritingReport;

  /// No description provided for @operationWorkingOnReceipt.
  ///
  /// In en, this message translates to:
  /// **'Processing receiving document…'**
  String get operationWorkingOnReceipt;

  /// No description provided for @operationWorkingOnStocktake.
  ///
  /// In en, this message translates to:
  /// **'Processing stocktake…'**
  String get operationWorkingOnStocktake;

  /// No description provided for @m59PreparingReview.
  ///
  /// In en, this message translates to:
  /// **'Preparing rows for review…'**
  String get m59PreparingReview;

  /// No description provided for @m59PreparingFile.
  ///
  /// In en, this message translates to:
  /// **'Preparing catalog file…'**
  String get m59PreparingFile;

  /// No description provided for @m59VerifyingFile.
  ///
  /// In en, this message translates to:
  /// **'Writing and verifying catalog file…'**
  String get m59VerifyingFile;

  /// No description provided for @m59BackingUpChanges.
  ///
  /// In en, this message translates to:
  /// **'Creating the backup required for updates…'**
  String get m59BackingUpChanges;

  /// No description provided for @m59WaitingToSave.
  ///
  /// In en, this message translates to:
  /// **'Waiting to save the next group…'**
  String get m59WaitingToSave;

  /// No description provided for @m59ValidatingGroup.
  ///
  /// In en, this message translates to:
  /// **'Checking the next group against current data…'**
  String get m59ValidatingGroup;

  /// No description provided for @m59SavingGroup.
  ///
  /// In en, this message translates to:
  /// **'Saving reviewed rows…'**
  String get m59SavingGroup;

  /// No description provided for @m59PreviouslyStored.
  ///
  /// In en, this message translates to:
  /// **'Already saved on this page'**
  String get m59PreviouslyStored;

  /// No description provided for @m59SkippedFromPosting.
  ///
  /// In en, this message translates to:
  /// **'Skipped rows in groups still under review'**
  String get m59SkippedFromPosting;

  /// No description provided for @m59StoredOnPage.
  ///
  /// In en, this message translates to:
  /// **'Newly saved / approved on this page'**
  String get m59StoredOnPage;

  /// No description provided for @m59FailedOnPage.
  ///
  /// In en, this message translates to:
  /// **'Rows with a confirmed write error'**
  String get m59FailedOnPage;

  /// No description provided for @m59PendingOnPage.
  ///
  /// In en, this message translates to:
  /// **'Approved rows still pending'**
  String get m59PendingOnPage;

  /// No description provided for @m59PostingInterrupted.
  ///
  /// In en, this message translates to:
  /// **'Review this page again before resuming. Groups already saved will be kept.'**
  String get m59PostingInterrupted;

  /// No description provided for @payrollTitle.
  ///
  /// In en, this message translates to:
  /// **'Payroll'**
  String get payrollTitle;

  /// No description provided for @payrollSettings.
  ///
  /// In en, this message translates to:
  /// **'Payroll settings'**
  String get payrollSettings;

  /// No description provided for @payrollSettingsHelp.
  ///
  /// In en, this message translates to:
  /// **'Enable Employee Management before enabling payroll. Resolve drafts, payments and advances before turning payroll off.'**
  String get payrollSettingsHelp;

  /// No description provided for @payrollInvalid.
  ///
  /// In en, this message translates to:
  /// **'Check the payroll dates, amounts and calculation basis.'**
  String get payrollInvalid;

  /// No description provided for @payrollDisabled.
  ///
  /// In en, this message translates to:
  /// **'Payroll is turned off.'**
  String get payrollDisabled;

  /// No description provided for @payrollChanged.
  ///
  /// In en, this message translates to:
  /// **'The data or session changed. Reload and review before continuing.'**
  String get payrollChanged;

  /// No description provided for @payrollUnresolved.
  ///
  /// In en, this message translates to:
  /// **'Resolve drafts, payments and advances before turning off payroll.'**
  String get payrollUnresolved;

  /// No description provided for @payrollRateMissing.
  ///
  /// In en, this message translates to:
  /// **'Some eligible work dates have no rate.'**
  String get payrollRateMissing;

  /// No description provided for @payrollAttendanceDisabled.
  ///
  /// In en, this message translates to:
  /// **'Enable attendance or use a pay period with a manual source.'**
  String get payrollAttendanceDisabled;

  /// No description provided for @payrollAttendanceReview.
  ///
  /// In en, this message translates to:
  /// **'Review the attendance session or record a manual replacement with a reason.'**
  String get payrollAttendanceReview;

  /// No description provided for @payrollSourceMissing.
  ///
  /// In en, this message translates to:
  /// **'Provide quantities or proration for this part of the period.'**
  String get payrollSourceMissing;

  /// No description provided for @payrollCommissionMissing.
  ///
  /// In en, this message translates to:
  /// **'Record approved commission for this commission-only rate.'**
  String get payrollCommissionMissing;

  /// No description provided for @payrollOvertimeReview.
  ///
  /// In en, this message translates to:
  /// **'Overtime requires a current approval and a verifiable source.'**
  String get payrollOvertimeReview;

  /// No description provided for @payrollAdvanceExceeded.
  ///
  /// In en, this message translates to:
  /// **'The installment exceeds the remaining advance.'**
  String get payrollAdvanceExceeded;

  /// No description provided for @payrollNegative.
  ///
  /// In en, this message translates to:
  /// **'Deductions exceed earnings. Review the calculation.'**
  String get payrollNegative;

  /// No description provided for @payrollReviewRequired.
  ///
  /// In en, this message translates to:
  /// **'Review payroll and complete the period before finalizing.'**
  String get payrollReviewRequired;

  /// No description provided for @payrollOverlap.
  ///
  /// In en, this message translates to:
  /// **'This work period or source is already used by another payroll slip.'**
  String get payrollOverlap;

  /// No description provided for @payrollPaymentExceeded.
  ///
  /// In en, this message translates to:
  /// **'Payment must be positive and within the remaining payroll amount.'**
  String get payrollPaymentExceeded;

  /// No description provided for @backupPayrollInvalid.
  ///
  /// In en, this message translates to:
  /// **'Payroll history in the backup is inconsistent.'**
  String get backupPayrollInvalid;

  /// No description provided for @payrollBase.
  ///
  /// In en, this message translates to:
  /// **'Base pay'**
  String get payrollBase;

  /// No description provided for @payrollOvertime.
  ///
  /// In en, this message translates to:
  /// **'Overtime'**
  String get payrollOvertime;

  /// No description provided for @payrollPremium.
  ///
  /// In en, this message translates to:
  /// **'Overtime premium'**
  String get payrollPremium;

  /// No description provided for @payrollAdvance.
  ///
  /// In en, this message translates to:
  /// **'Employee Advances'**
  String get payrollAdvance;

  /// No description provided for @payrollRates.
  ///
  /// In en, this message translates to:
  /// **'Pay rates'**
  String get payrollRates;

  /// No description provided for @payrollComponents.
  ///
  /// In en, this message translates to:
  /// **'Pay components'**
  String get payrollComponents;

  /// No description provided for @payrollSlip.
  ///
  /// In en, this message translates to:
  /// **'Payslip'**
  String get payrollSlip;

  /// No description provided for @payrollPeriod.
  ///
  /// In en, this message translates to:
  /// **'Payroll period'**
  String get payrollPeriod;

  /// No description provided for @payrollNewPeriod.
  ///
  /// In en, this message translates to:
  /// **'Create period'**
  String get payrollNewPeriod;

  /// No description provided for @payrollFrequency.
  ///
  /// In en, this message translates to:
  /// **'Frequency'**
  String get payrollFrequency;

  /// No description provided for @payrollSource.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get payrollSource;

  /// No description provided for @payrollBasis.
  ///
  /// In en, this message translates to:
  /// **'Calculation basis'**
  String get payrollBasis;

  /// No description provided for @payrollAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get payrollAmount;

  /// No description provided for @payrollInstallment.
  ///
  /// In en, this message translates to:
  /// **'Planned installment'**
  String get payrollInstallment;

  /// No description provided for @payrollAllocated.
  ///
  /// In en, this message translates to:
  /// **'Allocated through payroll'**
  String get payrollAllocated;

  /// No description provided for @payrollBalance.
  ///
  /// In en, this message translates to:
  /// **'Balance'**
  String get payrollBalance;

  /// No description provided for @payrollGross.
  ///
  /// In en, this message translates to:
  /// **'Gross earnings'**
  String get payrollGross;

  /// No description provided for @payrollDeductions.
  ///
  /// In en, this message translates to:
  /// **'Deductions'**
  String get payrollDeductions;

  /// No description provided for @payrollNet.
  ///
  /// In en, this message translates to:
  /// **'Net pay'**
  String get payrollNet;

  /// No description provided for @payrollPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid amount'**
  String get payrollPaid;

  /// No description provided for @payrollPayment.
  ///
  /// In en, this message translates to:
  /// **'Record payment'**
  String get payrollPayment;

  /// No description provided for @payrollIssuedOn.
  ///
  /// In en, this message translates to:
  /// **'Issued on'**
  String get payrollIssuedOn;

  /// No description provided for @payrollCurrency.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get payrollCurrency;

  /// No description provided for @payrollDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get payrollDate;

  /// No description provided for @payrollAdvanceType.
  ///
  /// In en, this message translates to:
  /// **'Advance type'**
  String get payrollAdvanceType;

  /// No description provided for @payrollReason.
  ///
  /// In en, this message translates to:
  /// **'Reason or source'**
  String get payrollReason;

  /// No description provided for @payrollReference.
  ///
  /// In en, this message translates to:
  /// **'Optional reference'**
  String get payrollReference;

  /// No description provided for @payrollMethod.
  ///
  /// In en, this message translates to:
  /// **'Method'**
  String get payrollMethod;

  /// No description provided for @payrollEmployment.
  ///
  /// In en, this message translates to:
  /// **'Employment period'**
  String get payrollEmployment;

  /// No description provided for @payrollProration.
  ///
  /// In en, this message translates to:
  /// **'Proration rule'**
  String get payrollProration;

  /// No description provided for @payrollAgreedDays.
  ///
  /// In en, this message translates to:
  /// **'Agreed workday denominator'**
  String get payrollAgreedDays;

  /// No description provided for @payrollLineType.
  ///
  /// In en, this message translates to:
  /// **'Component type'**
  String get payrollLineType;

  /// No description provided for @payrollRateOrBps.
  ///
  /// In en, this message translates to:
  /// **'Amount in store currency or percentage'**
  String get payrollRateOrBps;

  /// No description provided for @payrollRecurring.
  ///
  /// In en, this message translates to:
  /// **'Recurring'**
  String get payrollRecurring;

  /// No description provided for @payrollOneTime.
  ///
  /// In en, this message translates to:
  /// **'One-time'**
  String get payrollOneTime;

  /// No description provided for @payrollEmpty.
  ///
  /// In en, this message translates to:
  /// **'No records yet.'**
  String get payrollEmpty;

  /// No description provided for @payrollFilterEmployee.
  ///
  /// In en, this message translates to:
  /// **'Filter by employee'**
  String get payrollFilterEmployee;

  /// No description provided for @payrollClearEmployee.
  ///
  /// In en, this message translates to:
  /// **'Clear employee filter'**
  String get payrollClearEmployee;

  /// No description provided for @payrollNewDraft.
  ///
  /// In en, this message translates to:
  /// **'Create drafts'**
  String get payrollNewDraft;

  /// No description provided for @payrollBatchResult.
  ///
  /// In en, this message translates to:
  /// **'Draft results'**
  String get payrollBatchResult;

  /// No description provided for @payrollDraftSaved.
  ///
  /// In en, this message translates to:
  /// **'Draft saved'**
  String get payrollDraftSaved;

  /// No description provided for @payrollReview.
  ///
  /// In en, this message translates to:
  /// **'Review and edit sources'**
  String get payrollReview;

  /// No description provided for @payrollRecalculate.
  ///
  /// In en, this message translates to:
  /// **'Recalculate'**
  String get payrollRecalculate;

  /// No description provided for @payrollFinalize.
  ///
  /// In en, this message translates to:
  /// **'Finalize pay'**
  String get payrollFinalize;

  /// No description provided for @payrollCancelDraft.
  ///
  /// In en, this message translates to:
  /// **'Cancel draft'**
  String get payrollCancelDraft;

  /// No description provided for @payrollReverse.
  ///
  /// In en, this message translates to:
  /// **'Reverse record'**
  String get payrollReverse;

  /// No description provided for @payrollAdjust.
  ///
  /// In en, this message translates to:
  /// **'Record adjustment'**
  String get payrollAdjust;

  /// No description provided for @payrollPrevious.
  ///
  /// In en, this message translates to:
  /// **'View previous revision'**
  String get payrollPrevious;

  /// No description provided for @payrollOperational.
  ///
  /// In en, this message translates to:
  /// **'Operational payroll payment record. The financial journal is separate.'**
  String get payrollOperational;

  /// No description provided for @payrollManualDay.
  ///
  /// In en, this message translates to:
  /// **'Manual work quantities'**
  String get payrollManualDay;

  /// No description provided for @payrollDayUnits.
  ///
  /// In en, this message translates to:
  /// **'Work days'**
  String get payrollDayUnits;

  /// No description provided for @payrollWorkMinutes.
  ///
  /// In en, this message translates to:
  /// **'Net work minutes'**
  String get payrollWorkMinutes;

  /// No description provided for @payrollMonthlyOverride.
  ///
  /// In en, this message translates to:
  /// **'Manual monthly proration'**
  String get payrollMonthlyOverride;

  /// No description provided for @payrollSalesBasis.
  ///
  /// In en, this message translates to:
  /// **'Owner-verified sales basis'**
  String get payrollSalesBasis;

  /// No description provided for @payrollOvertimeRate.
  ///
  /// In en, this message translates to:
  /// **'Hourly overtime rate or premium'**
  String get payrollOvertimeRate;

  /// No description provided for @payrollRemoveInput.
  ///
  /// In en, this message translates to:
  /// **'Remove source from draft'**
  String get payrollRemoveInput;

  /// No description provided for @payrollEvent_payment.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get payrollEvent_payment;

  /// No description provided for @payrollEvent_paymentReversal.
  ///
  /// In en, this message translates to:
  /// **'Payment reversal'**
  String get payrollEvent_paymentReversal;

  /// No description provided for @payrollLine_income.
  ///
  /// In en, this message translates to:
  /// **'Earnings'**
  String get payrollLine_income;

  /// No description provided for @payrollLine_deduction.
  ///
  /// In en, this message translates to:
  /// **'Deduction'**
  String get payrollLine_deduction;

  /// No description provided for @payrollState_draft.
  ///
  /// In en, this message translates to:
  /// **'DRAFT'**
  String get payrollState_draft;

  /// No description provided for @payrollState_finalized.
  ///
  /// In en, this message translates to:
  /// **'Finalized'**
  String get payrollState_finalized;

  /// No description provided for @payrollState_adjusted.
  ///
  /// In en, this message translates to:
  /// **'Adjusted'**
  String get payrollState_adjusted;

  /// No description provided for @payrollState_cancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get payrollState_cancelled;

  /// No description provided for @payrollState_reversed.
  ///
  /// In en, this message translates to:
  /// **'Reversed'**
  String get payrollState_reversed;

  /// No description provided for @payrollState_unpaid.
  ///
  /// In en, this message translates to:
  /// **'Unpaid'**
  String get payrollState_unpaid;

  /// No description provided for @payrollState_partial.
  ///
  /// In en, this message translates to:
  /// **'Partially paid'**
  String get payrollState_partial;

  /// No description provided for @payrollState_paid.
  ///
  /// In en, this message translates to:
  /// **'Paid in full'**
  String get payrollState_paid;

  /// No description provided for @payrollState_overpaid.
  ///
  /// In en, this message translates to:
  /// **'Overpaid'**
  String get payrollState_overpaid;

  /// No description provided for @payrollOption_monthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get payrollOption_monthly;

  /// No description provided for @payrollOption_daily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get payrollOption_daily;

  /// No description provided for @payrollOption_hourly.
  ///
  /// In en, this message translates to:
  /// **'Hourly'**
  String get payrollOption_hourly;

  /// No description provided for @payrollOption_shift.
  ///
  /// In en, this message translates to:
  /// **'Per shift'**
  String get payrollOption_shift;

  /// No description provided for @payrollOption_commission.
  ///
  /// In en, this message translates to:
  /// **'Commission only'**
  String get payrollOption_commission;

  /// No description provided for @payrollOption_weekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get payrollOption_weekly;

  /// No description provided for @payrollOption_fortnightly.
  ///
  /// In en, this message translates to:
  /// **'Fortnightly'**
  String get payrollOption_fortnightly;

  /// No description provided for @payrollOption_custom.
  ///
  /// In en, this message translates to:
  /// **'Custom dates'**
  String get payrollOption_custom;

  /// No description provided for @payrollOption_manual.
  ///
  /// In en, this message translates to:
  /// **'Manual'**
  String get payrollOption_manual;

  /// No description provided for @payrollOption_attendance.
  ///
  /// In en, this message translates to:
  /// **'Attendance'**
  String get payrollOption_attendance;

  /// No description provided for @payrollOption_review.
  ///
  /// In en, this message translates to:
  /// **'Review incomplete months'**
  String get payrollOption_review;

  /// No description provided for @payrollOption_calendar.
  ///
  /// In en, this message translates to:
  /// **'Calendar days'**
  String get payrollOption_calendar;

  /// No description provided for @payrollOption_agreedDays.
  ///
  /// In en, this message translates to:
  /// **'Agreed workdays'**
  String get payrollOption_agreedDays;

  /// No description provided for @payrollOption_income.
  ///
  /// In en, this message translates to:
  /// **'Earnings'**
  String get payrollOption_income;

  /// No description provided for @payrollOption_deduction.
  ///
  /// In en, this message translates to:
  /// **'Deduction'**
  String get payrollOption_deduction;

  /// No description provided for @payrollOption_fixed.
  ///
  /// In en, this message translates to:
  /// **'Fixed amount'**
  String get payrollOption_fixed;

  /// No description provided for @payrollOption_days.
  ///
  /// In en, this message translates to:
  /// **'Per day'**
  String get payrollOption_days;

  /// No description provided for @payrollOption_hours.
  ///
  /// In en, this message translates to:
  /// **'Per hour'**
  String get payrollOption_hours;

  /// No description provided for @payrollOption_shifts.
  ///
  /// In en, this message translates to:
  /// **'Per shift'**
  String get payrollOption_shifts;

  /// No description provided for @payrollOption_basePercent.
  ///
  /// In en, this message translates to:
  /// **'Percent of base pay'**
  String get payrollOption_basePercent;

  /// No description provided for @payrollOption_salesPercent.
  ///
  /// In en, this message translates to:
  /// **'Percent of declared sales'**
  String get payrollOption_salesPercent;

  /// No description provided for @payrollOption_cash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get payrollOption_cash;

  /// No description provided for @payrollOption_transfer.
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get payrollOption_transfer;

  /// No description provided for @payrollOption_other.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get payrollOption_other;

  /// No description provided for @payrollOption_advance.
  ///
  /// In en, this message translates to:
  /// **'Advance'**
  String get payrollOption_advance;

  /// No description provided for @payrollOption_salaryAdvance.
  ///
  /// In en, this message translates to:
  /// **'Separate salary advance'**
  String get payrollOption_salaryAdvance;

  /// No description provided for @payrollPaidLeave.
  ///
  /// In en, this message translates to:
  /// **'Credit approved paid leave as day pay'**
  String get payrollPaidLeave;

  /// No description provided for @payrollComponentEffectiveReview.
  ///
  /// In en, this message translates to:
  /// **'Choose an effective component revision for this period.'**
  String get payrollComponentEffectiveReview;

  /// No description provided for @payrollConfirmUnitsReview.
  ///
  /// In en, this message translates to:
  /// **'Confirm that all relevant work quantities are recorded before finalizing.'**
  String get payrollConfirmUnitsReview;

  /// No description provided for @payrollConfirmUnits.
  ///
  /// In en, this message translates to:
  /// **'Confirm work quantities, including intentional zero'**
  String get payrollConfirmUnits;

  /// No description provided for @payrollHistorical.
  ///
  /// In en, this message translates to:
  /// **'Historical revision'**
  String get payrollHistorical;

  /// No description provided for @payrollLatestRevision.
  ///
  /// In en, this message translates to:
  /// **'Open current payslip'**
  String get payrollLatestRevision;

  /// No description provided for @payrollCorrectAdvance.
  ///
  /// In en, this message translates to:
  /// **'Correct advance deduction'**
  String get payrollCorrectAdvance;

  /// No description provided for @payrollIncludeAttendance.
  ///
  /// In en, this message translates to:
  /// **'Include attendance summary'**
  String get payrollIncludeAttendance;

  /// No description provided for @payrollLegacyTerms.
  ///
  /// In en, this message translates to:
  /// **'Legacy terms without an effective date'**
  String get payrollLegacyTerms;

  /// No description provided for @payrollEffectiveDay.
  ///
  /// In en, this message translates to:
  /// **'Effective date'**
  String get payrollEffectiveDay;

  /// No description provided for @payrollComponentHistory.
  ///
  /// In en, this message translates to:
  /// **'Component revision history'**
  String get payrollComponentHistory;

  /// No description provided for @payrollFinanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Payroll finance integration'**
  String get payrollFinanceTitle;

  /// No description provided for @payrollFinanceSetupRequired.
  ///
  /// In en, this message translates to:
  /// **'Turn on payroll finance integration and confirm the Finance opening first.'**
  String get payrollFinanceSetupRequired;

  /// No description provided for @payrollFinanceMappingRequired.
  ///
  /// In en, this message translates to:
  /// **'Review the accounting classification before posting payroll.'**
  String get payrollFinanceMappingRequired;

  /// No description provided for @payrollFinanceDateReview.
  ///
  /// In en, this message translates to:
  /// **'The date is before cutover or belongs to a closed or approved period. Review the posting date.'**
  String get payrollFinanceDateReview;

  /// No description provided for @payrollFinanceFundsRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose an active source account with a verified balance and sufficient funds.'**
  String get payrollFinanceFundsRequired;

  /// No description provided for @payrollFinanceLegacyReview.
  ///
  /// In en, this message translates to:
  /// **'Review the legacy transaction against the opening position before reversing it.'**
  String get payrollFinanceLegacyReview;

  /// No description provided for @payrollFinancePosted.
  ///
  /// In en, this message translates to:
  /// **'Finance posting is active.'**
  String get payrollFinancePosted;

  /// No description provided for @payrollFinanceFunds.
  ///
  /// In en, this message translates to:
  /// **'Actual source of funds'**
  String get payrollFinanceFunds;

  /// No description provided for @payrollFinanceOccurred.
  ///
  /// In en, this message translates to:
  /// **'Confirm the money movement took place'**
  String get payrollFinanceOccurred;

  /// No description provided for @payrollFinanceActualPayment.
  ///
  /// In en, this message translates to:
  /// **'Record a payment you already made.'**
  String get payrollFinanceActualPayment;

  /// No description provided for @payrollFinanceActualReturn.
  ///
  /// In en, this message translates to:
  /// **'Record money actually returned to the original source.'**
  String get payrollFinanceActualReturn;

  /// No description provided for @payrollFinanceDrawerPieces.
  ///
  /// In en, this message translates to:
  /// **'Count the cash that moved'**
  String get payrollFinanceDrawerPieces;

  /// No description provided for @payrollFinanceCutover.
  ///
  /// In en, this message translates to:
  /// **'Review and start payroll posting'**
  String get payrollFinanceCutover;

  /// No description provided for @payrollFinanceOpeningConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Confirm these opening positions'**
  String get payrollFinanceOpeningConfirmed;

  /// No description provided for @payrollFinanceOpeningHelp.
  ///
  /// In en, this message translates to:
  /// **'Review outstanding obligations and advances. Past payments and expenses stay in their original records.'**
  String get payrollFinanceOpeningHelp;

  /// No description provided for @payrollFinancePriorExpenses.
  ///
  /// In en, this message translates to:
  /// **'Existing expense records to review'**
  String get payrollFinancePriorExpenses;

  /// No description provided for @payrollFinanceClassification.
  ///
  /// In en, this message translates to:
  /// **'Accounting classification'**
  String get payrollFinanceClassification;

  /// No description provided for @payrollOption_labor.
  ///
  /// In en, this message translates to:
  /// **'Labor expense'**
  String get payrollOption_labor;

  /// No description provided for @payrollOption_expenseOffset.
  ///
  /// In en, this message translates to:
  /// **'Labor expense reduction'**
  String get payrollOption_expenseOffset;

  /// No description provided for @payrollOption_otherPayable.
  ///
  /// In en, this message translates to:
  /// **'Separate amount owed'**
  String get payrollOption_otherPayable;

  /// No description provided for @employeeAnalyticsTitle.
  ///
  /// In en, this message translates to:
  /// **'Employee analytics'**
  String get employeeAnalyticsTitle;

  /// No description provided for @employeeAnalyticsDisabled.
  ///
  /// In en, this message translates to:
  /// **'Employee analytics is off.'**
  String get employeeAnalyticsDisabled;

  /// No description provided for @employeeAnalyticsEmployees.
  ///
  /// In en, this message translates to:
  /// **'Employees with approved payroll'**
  String get employeeAnalyticsEmployees;

  /// No description provided for @employeeAnalyticsDraftNet.
  ///
  /// In en, this message translates to:
  /// **'Estimated net pay from drafts'**
  String get employeeAnalyticsDraftNet;

  /// No description provided for @employeeAnalyticsLabor.
  ///
  /// In en, this message translates to:
  /// **'Posted labor expense · recognition date'**
  String get employeeAnalyticsLabor;

  /// No description provided for @employeeAnalyticsPreviousLabor.
  ///
  /// In en, this message translates to:
  /// **'Posted labor expense · preceding equal-length period'**
  String get employeeAnalyticsPreviousLabor;

  /// No description provided for @employeeAnalyticsLaborSales.
  ///
  /// In en, this message translates to:
  /// **'Labor expense as a share of business revenue'**
  String get employeeAnalyticsLaborSales;

  /// No description provided for @employeeAnalyticsLaborGross.
  ///
  /// In en, this message translates to:
  /// **'Labor expense as a share of business gross profit'**
  String get employeeAnalyticsLaborGross;

  /// No description provided for @employeeAnalyticsLate.
  ///
  /// In en, this message translates to:
  /// **'Late attendance sessions'**
  String get employeeAnalyticsLate;

  /// No description provided for @employeeAnalyticsEarly.
  ///
  /// In en, this message translates to:
  /// **'Early departures'**
  String get employeeAnalyticsEarly;

  /// No description provided for @employeeAnalyticsActive.
  ///
  /// In en, this message translates to:
  /// **'Active employees · end date'**
  String get employeeAnalyticsActive;

  /// No description provided for @employeeAnalyticsLaborHour.
  ///
  /// In en, this message translates to:
  /// **'Posted labor expense per recorded work hour'**
  String get employeeAnalyticsLaborHour;

  /// No description provided for @employeeAnalyticsAverageLate.
  ///
  /// In en, this message translates to:
  /// **'Average minutes late beyond grace'**
  String get employeeAnalyticsAverageLate;

  /// No description provided for @employeeAnalyticsOvertimePending.
  ///
  /// In en, this message translates to:
  /// **'Overtime requests awaiting approval'**
  String get employeeAnalyticsOvertimePending;

  /// No description provided for @employeeAnalyticsLaborTab.
  ///
  /// In en, this message translates to:
  /// **'Labor costs'**
  String get employeeAnalyticsLaborTab;

  /// No description provided for @financeSeed_payrollLabor.
  ///
  /// In en, this message translates to:
  /// **'Payroll labor costs'**
  String get financeSeed_payrollLabor;

  /// No description provided for @employeeAnalyticsAttendanceTab.
  ///
  /// In en, this message translates to:
  /// **'Attendance'**
  String get employeeAnalyticsAttendanceTab;

  /// No description provided for @employeeAnalyticsPaymentsTab.
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get employeeAnalyticsPaymentsTab;

  /// No description provided for @employeeAnalyticsActualPaid.
  ///
  /// In en, this message translates to:
  /// **'Actual payments · payment date'**
  String get employeeAnalyticsActualPaid;

  /// No description provided for @employeeAnalyticsOvertime.
  ///
  /// In en, this message translates to:
  /// **'Approved overtime minutes'**
  String get employeeAnalyticsOvertime;

  /// No description provided for @employeeAnalyticsCoverage.
  ///
  /// In en, this message translates to:
  /// **'Payroll uses work periods. Payments and labor expense use their own dates. Balances are as of the end date.'**
  String get employeeAnalyticsCoverage;

  /// No description provided for @businessReportMetric_payrollPayable.
  ///
  /// In en, this message translates to:
  /// **'Salary payable'**
  String get businessReportMetric_payrollPayable;

  /// No description provided for @businessReportMetric_employeeAdvanceReceivable.
  ///
  /// In en, this message translates to:
  /// **'Employee advance receivable'**
  String get businessReportMetric_employeeAdvanceReceivable;

  /// No description provided for @businessReportMetric_payrollOverpaid.
  ///
  /// In en, this message translates to:
  /// **'Salary overpayments'**
  String get businessReportMetric_payrollOverpaid;

  /// No description provided for @businessReportMetric_payrollOtherPayable.
  ///
  /// In en, this message translates to:
  /// **'Other payroll liabilities'**
  String get businessReportMetric_payrollOtherPayable;

  /// No description provided for @financeName_payrollOpening.
  ///
  /// In en, this message translates to:
  /// **'Payroll opening position'**
  String get financeName_payrollOpening;

  /// No description provided for @financeName_payrollAccrual.
  ///
  /// In en, this message translates to:
  /// **'Payroll recognition'**
  String get financeName_payrollAccrual;

  /// No description provided for @financeName_payrollAdjustment.
  ///
  /// In en, this message translates to:
  /// **'Payroll correction'**
  String get financeName_payrollAdjustment;

  /// No description provided for @financeName_payrollVoid.
  ///
  /// In en, this message translates to:
  /// **'Payroll reversal'**
  String get financeName_payrollVoid;

  /// No description provided for @financeName_payrollPayment.
  ///
  /// In en, this message translates to:
  /// **'Salary payment'**
  String get financeName_payrollPayment;

  /// No description provided for @financeName_payrollPaymentReversal.
  ///
  /// In en, this message translates to:
  /// **'Salary payment reversal'**
  String get financeName_payrollPaymentReversal;

  /// No description provided for @financeName_payrollAdvance.
  ///
  /// In en, this message translates to:
  /// **'Employee advance disbursement'**
  String get financeName_payrollAdvance;

  /// No description provided for @payrollFinancePayBatch.
  ///
  /// In en, this message translates to:
  /// **'Record salary payments'**
  String get payrollFinancePayBatch;

  /// No description provided for @payrollFinancePayBatchHelp.
  ///
  /// In en, this message translates to:
  /// **'Select only payments that were actually made. Each payment is recorded separately.'**
  String get payrollFinancePayBatchHelp;

  /// No description provided for @payrollFinanceNoPayable.
  ///
  /// In en, this message translates to:
  /// **'There are no slips available for a new payment batch.'**
  String get payrollFinanceNoPayable;

  /// No description provided for @payrollFinanceSelectAmounts.
  ///
  /// In en, this message translates to:
  /// **'Enter the amounts paid'**
  String get payrollFinanceSelectAmounts;

  /// No description provided for @payrollFinanceSelectAll.
  ///
  /// In en, this message translates to:
  /// **'Fill all outstanding amounts for review'**
  String get payrollFinanceSelectAll;

  /// No description provided for @payrollFinanceBatchRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry unrecorded payments'**
  String get payrollFinanceBatchRetry;

  /// No description provided for @payrollFinanceBatchCancel.
  ///
  /// In en, this message translates to:
  /// **'Close batch for unrecorded payments'**
  String get payrollFinanceBatchCancel;

  /// No description provided for @payrollFinanceBatchCancelled.
  ///
  /// In en, this message translates to:
  /// **'Unrecorded payment removed from the batch.'**
  String get payrollFinanceBatchCancelled;

  /// No description provided for @payrollFinanceOpeningPositions.
  ///
  /// In en, this message translates to:
  /// **'Opening balances to review'**
  String get payrollFinanceOpeningPositions;

  /// No description provided for @payrollFinanceRecognizeToday.
  ///
  /// In en, this message translates to:
  /// **'Recognize the obligation today'**
  String get payrollFinanceRecognizeToday;

  /// No description provided for @payrollFinancePayBatchNew.
  ///
  /// In en, this message translates to:
  /// **'New payment batch'**
  String get payrollFinancePayBatchNew;

  /// No description provided for @payrollFinancePaymentRecorded.
  ///
  /// In en, this message translates to:
  /// **'Payment recorded'**
  String get payrollFinancePaymentRecorded;

  /// No description provided for @payrollFinancePeriodEnd.
  ///
  /// In en, this message translates to:
  /// **'Work period end'**
  String get payrollFinancePeriodEnd;

  /// No description provided for @employeeAnalyticsAttendanceRate.
  ///
  /// In en, this message translates to:
  /// **'Attendance on assessed scheduled days'**
  String get employeeAnalyticsAttendanceRate;

  /// No description provided for @employeeAnalyticsAverage.
  ///
  /// In en, this message translates to:
  /// **'Average approved gross per employee'**
  String get employeeAnalyticsAverage;

  /// No description provided for @employeeAnalyticsIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Incomplete attendance sessions'**
  String get employeeAnalyticsIncomplete;

  /// No description provided for @employeeAnalyticsConflicts.
  ///
  /// In en, this message translates to:
  /// **'Attendance anomalies'**
  String get employeeAnalyticsConflicts;

  /// No description provided for @payrollFinanceReconcile.
  ///
  /// In en, this message translates to:
  /// **'Link an old expense'**
  String get payrollFinanceReconcile;

  /// No description provided for @payrollFinanceReleaseLink.
  ///
  /// In en, this message translates to:
  /// **'Release reconciliation link'**
  String get payrollFinanceReleaseLink;

  /// No description provided for @payrollFinanceNoLegacyExpenses.
  ///
  /// In en, this message translates to:
  /// **'No eligible expense records were found.'**
  String get payrollFinanceNoLegacyExpenses;

  /// No description provided for @payrollFinanceReconcileHelp.
  ///
  /// In en, this message translates to:
  /// **'Confirm the source against your evidence. This historical link does not record another payment or expense.'**
  String get payrollFinanceReconcileHelp;

  /// No description provided for @payrollFinanceExpenseSearch.
  ///
  /// In en, this message translates to:
  /// **'Search expense notes, category or reference'**
  String get payrollFinanceExpenseSearch;

  /// No description provided for @payrollFinanceExpenseEligible.
  ///
  /// In en, this message translates to:
  /// **'Eligible historical expense'**
  String get payrollFinanceExpenseEligible;

  /// No description provided for @payrollFinanceExpensePrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous page'**
  String get payrollFinanceExpensePrevious;

  /// No description provided for @payrollFinanceLinkActive.
  ///
  /// In en, this message translates to:
  /// **'Active link'**
  String get payrollFinanceLinkActive;

  /// No description provided for @payrollFinanceLinkReleased.
  ///
  /// In en, this message translates to:
  /// **'Released link'**
  String get payrollFinanceLinkReleased;

  /// No description provided for @employeeAnalyticsLaborEmployees.
  ///
  /// In en, this message translates to:
  /// **'Employees with posted labor expense · recognition date'**
  String get employeeAnalyticsLaborEmployees;

  /// No description provided for @employeeAnalyticsPostedAverage.
  ///
  /// In en, this message translates to:
  /// **'Average posted labor expense per employee · recognition date'**
  String get employeeAnalyticsPostedAverage;

  /// No description provided for @employeeAnalyticsLaborHourCoverage.
  ///
  /// In en, this message translates to:
  /// **'Work minutes matched to posted labor expense'**
  String get employeeAnalyticsLaborHourCoverage;

  /// No description provided for @employeeAnalyticsLaborHourUnknown.
  ///
  /// In en, this message translates to:
  /// **'A matching work period and verified hours are required for all included labor costs.'**
  String get employeeAnalyticsLaborHourUnknown;

  /// No description provided for @employeeAnalyticsScheduledMinutes.
  ///
  /// In en, this message translates to:
  /// **'Scheduled span on assessed work days (minutes)'**
  String get employeeAnalyticsScheduledMinutes;

  /// No description provided for @employeeAnalyticsUnassessed.
  ///
  /// In en, this message translates to:
  /// **'Unassessed days with attendance or schedule evidence'**
  String get employeeAnalyticsUnassessed;

  /// No description provided for @employeeAnalyticsNarrowCalendar.
  ///
  /// In en, this message translates to:
  /// **'Choose a shorter period or one employee to evaluate the schedule.'**
  String get employeeAnalyticsNarrowCalendar;

  /// No description provided for @employeeAnalyticsNoCalendar.
  ///
  /// In en, this message translates to:
  /// **'There is no assessable schedule for this selection.'**
  String get employeeAnalyticsNoCalendar;

  /// No description provided for @employeeAnalyticsPayrollReport.
  ///
  /// In en, this message translates to:
  /// **'Employee payroll recap'**
  String get employeeAnalyticsPayrollReport;

  /// No description provided for @employeeAnalyticsAttendanceReport.
  ///
  /// In en, this message translates to:
  /// **'Attendance recap'**
  String get employeeAnalyticsAttendanceReport;

  /// No description provided for @employeeAnalyticsReconciliationReport.
  ///
  /// In en, this message translates to:
  /// **'Payroll reconciliation recap'**
  String get employeeAnalyticsReconciliationReport;

  /// No description provided for @employeeAnalyticsReportType.
  ///
  /// In en, this message translates to:
  /// **'Export report'**
  String get employeeAnalyticsReportType;

  /// No description provided for @employeeAnalyticsDetails.
  ///
  /// In en, this message translates to:
  /// **'View details'**
  String get employeeAnalyticsDetails;

  /// No description provided for @employeeAnalyticsNoDetails.
  ///
  /// In en, this message translates to:
  /// **'No details in the selected period and filters.'**
  String get employeeAnalyticsNoDetails;

  /// No description provided for @employeeAnalyticsPaidAsOf.
  ///
  /// In en, this message translates to:
  /// **'Actual pay for this slip · through end date'**
  String get employeeAnalyticsPaidAsOf;

  /// No description provided for @employeeAnalyticsAdvanceDisbursed.
  ///
  /// In en, this message translates to:
  /// **'Employee advance disbursed'**
  String get employeeAnalyticsAdvanceDisbursed;

  /// No description provided for @employeeAnalyticsAllocationReversal.
  ///
  /// In en, this message translates to:
  /// **'Advance allocation reversed'**
  String get employeeAnalyticsAllocationReversal;

  /// No description provided for @employeeAnalyticsAllocationCorrection.
  ///
  /// In en, this message translates to:
  /// **'Advance allocation correction'**
  String get employeeAnalyticsAllocationCorrection;

  /// No description provided for @employeeAnalyticsAdvanceScope.
  ///
  /// In en, this message translates to:
  /// **'Advance payments and payroll allocations use recorded movements. Direct cash repayment outside payroll is unavailable.'**
  String get employeeAnalyticsAdvanceScope;

  /// No description provided for @employeeAnalyticsNarrowReport.
  ///
  /// In en, this message translates to:
  /// **'Narrow the dates or employee filter to see all component groups.'**
  String get employeeAnalyticsNarrowReport;

  /// No description provided for @employeeAnalyticsComponents.
  ///
  /// In en, this message translates to:
  /// **'Payroll components'**
  String get employeeAnalyticsComponents;

  /// No description provided for @employeeAnalyticsLaborByJob.
  ///
  /// In en, this message translates to:
  /// **'Posted labor expense by historical job'**
  String get employeeAnalyticsLaborByJob;

  /// No description provided for @employeeAnalyticsLaborByEmployee.
  ///
  /// In en, this message translates to:
  /// **'Posted labor expense by employee and historical job'**
  String get employeeAnalyticsLaborByEmployee;

  /// No description provided for @payrollFinanceReimbursementReview.
  ///
  /// In en, this message translates to:
  /// **'Keep business reimbursements under Review. Paid historical expenses can be linked with evidence. New reimbursements and existing business liabilities require their own verified Finance source.'**
  String get payrollFinanceReimbursementReview;

  /// No description provided for @productPhotoTake.
  ///
  /// In en, this message translates to:
  /// **'Take product photo'**
  String get productPhotoTake;

  /// No description provided for @productPhotos.
  ///
  /// In en, this message translates to:
  /// **'Product photos'**
  String get productPhotos;

  /// No description provided for @productPhoto.
  ///
  /// In en, this message translates to:
  /// **'Product photo'**
  String get productPhoto;

  /// No description provided for @productPhotosDescription.
  ///
  /// In en, this message translates to:
  /// **'Show photos in the cashier and warehouse. Turning this off keeps the saved photos.'**
  String get productPhotosDescription;

  /// No description provided for @productPhotoCaptureHelp.
  ///
  /// In en, this message translates to:
  /// **'Frame the product and tap the preview to focus.'**
  String get productPhotoCaptureHelp;

  /// No description provided for @productPhotoTorch.
  ///
  /// In en, this message translates to:
  /// **'Camera light'**
  String get productPhotoTorch;

  /// No description provided for @productPhotoUse.
  ///
  /// In en, this message translates to:
  /// **'Use photo'**
  String get productPhotoUse;

  /// No description provided for @productPhotoChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose photo'**
  String get productPhotoChoose;

  /// No description provided for @productPhotoRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get productPhotoRemove;

  /// No description provided for @productPhotoImportFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read the photo. Choose a JPEG or PNG up to 10 MB and 12 megapixels.'**
  String get productPhotoImportFailed;

  /// No description provided for @productPhotoSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the photo. Check available storage and try again.'**
  String get productPhotoSaveFailed;

  /// No description provided for @productPhotoArchiveIncluded.
  ///
  /// In en, this message translates to:
  /// **'Product photos are included.'**
  String get productPhotoArchiveIncluded;

  /// No description provided for @productPhotoArchiveExcluded.
  ///
  /// In en, this message translates to:
  /// **'This backup contains business data only.'**
  String get productPhotoArchiveExcluded;

  /// No description provided for @productPhotoBackupInclude.
  ///
  /// In en, this message translates to:
  /// **'Include product photos'**
  String get productPhotoBackupInclude;

  /// No description provided for @productPhotoBackupManual.
  ///
  /// In en, this message translates to:
  /// **'Applies to manual local and Drive backups. Scheduled backups keep business data only.'**
  String get productPhotoBackupManual;

  /// No description provided for @productPhotoBackupSpace.
  ///
  /// In en, this message translates to:
  /// **'Free up storage and try the photo backup or restore again.'**
  String get productPhotoBackupSpace;

  /// No description provided for @productPhotoBackupFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t back up every product photo. Check missing or damaged photos and try again.'**
  String get productPhotoBackupFailed;

  /// Expiry visibility and handling: m574Handling.
  ///
  /// In en, this message translates to:
  /// **'Expiry Handling'**
  String get m574Handling;

  /// Expiry visibility and handling: m574Tracking.
  ///
  /// In en, this message translates to:
  /// **'Expiry date tracking'**
  String get m574Tracking;

  /// Expiry visibility and handling: m574TrackingHelp.
  ///
  /// In en, this message translates to:
  /// **'Record dates, monitor stock and handle expired goods.'**
  String get m574TrackingHelp;

  /// Expiry visibility and handling: m574TrackingDisabled.
  ///
  /// In en, this message translates to:
  /// **'Enable expiry date tracking in Catalog features to use this action.'**
  String get m574TrackingDisabled;

  /// Expiry visibility and handling: m574KeepDates.
  ///
  /// In en, this message translates to:
  /// **'Existing dates stay on record. Expired stock stays unavailable for sale. Use Stock removal in the product details to handle these batches.'**
  String get m574KeepDates;

  /// Expiry visibility and handling: m574DatedDraft.
  ///
  /// In en, this message translates to:
  /// **'This draft keeps its recorded dates. Re-enable expiry date tracking to post it with those dates, or review and remove the affected lines explicitly.'**
  String get m574DatedDraft;

  /// Expiry visibility and handling: m574ExpiryReminders.
  ///
  /// In en, this message translates to:
  /// **'Expiry notifications'**
  String get m574ExpiryReminders;

  /// Expiry visibility and handling: m574ReminderHelp.
  ///
  /// In en, this message translates to:
  /// **'Uses the store’s notification settings and the device’s permission.'**
  String get m574ReminderHelp;

  /// Expiry visibility and handling: m574Expired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get m574Expired;

  /// Expiry visibility and handling: m574Upcoming.
  ///
  /// In en, this message translates to:
  /// **'Expiring soon'**
  String get m574Upcoming;

  /// Expiry visibility and handling: m574History.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get m574History;

  /// Expiry visibility and handling: m574Search.
  ///
  /// In en, this message translates to:
  /// **'Product name, code or barcode'**
  String get m574Search;

  /// Expiry visibility and handling: m574Batches.
  ///
  /// In en, this message translates to:
  /// **'Batches'**
  String get m574Batches;

  /// Expiry visibility and handling: m574EstimatedValue.
  ///
  /// In en, this message translates to:
  /// **'Estimated stock value'**
  String get m574EstimatedValue;

  /// Expiry visibility and handling: m574KnownSubtotal.
  ///
  /// In en, this message translates to:
  /// **'Known cost subtotal'**
  String get m574KnownSubtotal;

  /// Expiry visibility and handling: m574UnknownValue.
  ///
  /// In en, this message translates to:
  /// **'Some inventory costs are unknown.'**
  String get m574UnknownValue;

  /// Expiry visibility and handling: m574SelectPage.
  ///
  /// In en, this message translates to:
  /// **'Select all available batches on this page'**
  String get m574SelectPage;

  /// Expiry visibility and handling: m574Selected.
  ///
  /// In en, this message translates to:
  /// **'Selected batches'**
  String get m574Selected;

  /// Expiry visibility and handling: m574ClearSelection.
  ///
  /// In en, this message translates to:
  /// **'Clear selection'**
  String get m574ClearSelection;

  /// Expiry visibility and handling: m574NoExpired.
  ///
  /// In en, this message translates to:
  /// **'No expired stock or reference dates.'**
  String get m574NoExpired;

  /// Expiry visibility and handling: m574NoUpcoming.
  ///
  /// In en, this message translates to:
  /// **'No stock or reference dates expiring within this window.'**
  String get m574NoUpcoming;

  /// Expiry visibility and handling: m574NoResults.
  ///
  /// In en, this message translates to:
  /// **'No products match your search.'**
  String get m574NoResults;

  /// Expiry visibility and handling: m574NoHistory.
  ///
  /// In en, this message translates to:
  /// **'No expiry removals recorded.'**
  String get m574NoHistory;

  /// Expiry visibility and handling: m574PreviousPage.
  ///
  /// In en, this message translates to:
  /// **'Previous page'**
  String get m574PreviousPage;

  /// Expiry visibility and handling: m574DaysRemaining.
  ///
  /// In en, this message translates to:
  /// **'days remaining'**
  String get m574DaysRemaining;

  /// Expiry visibility and handling: m574ProductDetail.
  ///
  /// In en, this message translates to:
  /// **'Product details'**
  String get m574ProductDetail;

  /// Expiry visibility and handling: m574Batch.
  ///
  /// In en, this message translates to:
  /// **'Batch'**
  String get m574Batch;

  /// Expiry visibility and handling: m574Remaining.
  ///
  /// In en, this message translates to:
  /// **'Physical stock remaining'**
  String get m574Remaining;

  /// Expiry visibility and handling: m574ReferenceOnly.
  ///
  /// In en, this message translates to:
  /// **'Reference date for an untracked product'**
  String get m574ReferenceOnly;

  /// Expiry visibility and handling: m574Reserved.
  ///
  /// In en, this message translates to:
  /// **'Reserved for supplier return'**
  String get m574Reserved;

  /// Expiry visibility and handling: m574Review.
  ///
  /// In en, this message translates to:
  /// **'Review stock removal'**
  String get m574Review;

  /// Expiry visibility and handling: m574NoCash.
  ///
  /// In en, this message translates to:
  /// **'This reduces inventory. Cash and refunds are handled separately.'**
  String get m574NoCash;

  /// Expiry visibility and handling: m574RemovalQuantity.
  ///
  /// In en, this message translates to:
  /// **'Quantity to remove'**
  String get m574RemovalQuantity;

  /// Expiry visibility and handling: m574Available.
  ///
  /// In en, this message translates to:
  /// **'Available to remove'**
  String get m574Available;

  /// Expiry visibility and handling: m574QuantityInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a positive quantity up to the available stock.'**
  String get m574QuantityInvalid;

  /// Expiry visibility and handling: m574AllAvailable.
  ///
  /// In en, this message translates to:
  /// **'Use all available'**
  String get m574AllAvailable;

  /// Expiry visibility and handling: m574UpdatePreview.
  ///
  /// In en, this message translates to:
  /// **'Update preview'**
  String get m574UpdatePreview;

  /// Expiry visibility and handling: m574EstimatedReduction.
  ///
  /// In en, this message translates to:
  /// **'Estimated decrease in inventory value'**
  String get m574EstimatedReduction;

  /// Expiry visibility and handling: m574DefaultReason.
  ///
  /// In en, this message translates to:
  /// **'Expired goods removed from inventory'**
  String get m574DefaultReason;

  /// Expiry visibility and handling: m574RemovalReason.
  ///
  /// In en, this message translates to:
  /// **'Enter a reason of 1 to 300 characters.'**
  String get m574RemovalReason;

  /// Expiry visibility and handling: m574PhysicalConfirmation.
  ///
  /// In en, this message translates to:
  /// **'The goods have been removed from physical inventory.'**
  String get m574PhysicalConfirmation;

  /// Expiry visibility and handling: m574ConfirmRemoval.
  ///
  /// In en, this message translates to:
  /// **'Confirm removal'**
  String get m574ConfirmRemoval;

  /// Expiry visibility and handling: m574RemoveStock.
  ///
  /// In en, this message translates to:
  /// **'Remove stock'**
  String get m574RemoveStock;

  /// Expiry visibility and handling: m574StockRemoval.
  ///
  /// In en, this message translates to:
  /// **'Stock removal'**
  String get m574StockRemoval;

  /// Expiry visibility and handling: m574RemovalSaved.
  ///
  /// In en, this message translates to:
  /// **'Stock removal recorded.'**
  String get m574RemovalSaved;

  /// Expiry visibility and handling: m574BatchNotExpired.
  ///
  /// In en, this message translates to:
  /// **'The selected batch has not expired.'**
  String get m574BatchNotExpired;

  /// Expiry visibility and handling: m574InvalidSelection.
  ///
  /// In en, this message translates to:
  /// **'Select available batches from the current page.'**
  String get m574InvalidSelection;

  /// Expiry visibility and handling: m574HistoryUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The stock removal record is unavailable.'**
  String get m574HistoryUnavailable;

  /// Expiry visibility and handling: m574Owner.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get m574Owner;

  /// Expiry visibility and handling: m574Warehouse.
  ///
  /// In en, this message translates to:
  /// **'Warehouse staff'**
  String get m574Warehouse;

  /// Expiry visibility and handling: m574Saved.
  ///
  /// In en, this message translates to:
  /// **'Settings saved.'**
  String get m574Saved;

  /// Expiry visibility and handling: m574WarningWindow.
  ///
  /// In en, this message translates to:
  /// **'Warning window (calendar days)'**
  String get m574WarningWindow;

  /// Reason field in the expiry removal review.
  ///
  /// In en, this message translates to:
  /// **'Reason for stock removal'**
  String get m574RemovalReasonLabel;

  /// Expiry visibility and handling: m574LowStockHelp.
  ///
  /// In en, this message translates to:
  /// **'Stock warnings follow each product’s minimum stock setting.'**
  String get m574LowStockHelp;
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
      <String>['en', 'id'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'id':
      return AppLocalizationsId();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
