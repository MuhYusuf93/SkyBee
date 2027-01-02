// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get attendanceAdministration => 'Leave and overtime decisions';

  @override
  String get attendanceVerify => 'Verify identity';

  @override
  String get attendanceRecorded => 'Attendance recorded';

  @override
  String get attendanceVerificationSucceeded => 'Identity verified';

  @override
  String get attendanceVerificationExpired =>
      'Verification expired. Verify your identity again.';

  @override
  String attendanceVerificationRemaining(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: 'Valid for $seconds more seconds',
      one: 'Valid for 1 more second',
    );
    return '$_temp0';
  }

  @override
  String get attendanceArrivalRecorded => 'Clock-in recorded';

  @override
  String get attendanceDepartureRecorded => 'Clock-out recorded';

  @override
  String get attendanceBreakStartRecorded => 'Break start recorded';

  @override
  String get attendanceBreakEndRecorded => 'Break end recorded';

  @override
  String get attendanceSwapRequestedBy => 'Requested by';

  @override
  String get attendanceSwapOwnerInitiative => 'Owner initiative';

  @override
  String get attendanceSwapUnknownRequester => 'Requester unknown';

  @override
  String get attendanceOvertimeOverlap =>
      'This overtime may cover the same activity as an existing approval. Review the source and enter a separate time interval if appropriate.';

  @override
  String get attendancePartialAbsent => 'Partially absent';

  @override
  String get attendanceLegacyPolicy =>
      'Historical attendance policy unavailable';

  @override
  String get attendanceScheduledDays => 'Scheduled employee-days';

  @override
  String get attendanceLeaveDays => 'Days';

  @override
  String get attendanceApprovedRequests => 'approved requests';

  @override
  String get attendanceSource => 'Source';

  @override
  String get attendanceSourceRevision => 'Source revision';

  @override
  String get attendanceManualDuration => 'Manual duration';

  @override
  String get attendanceManualIntervalLabel => 'Separate manual interval';

  @override
  String get attendancePrevious => 'Previous page';

  @override
  String get attendanceFindShift => 'Find a shift template';

  @override
  String get attendanceFindLeaveType => 'Find a leave type';

  @override
  String get attendanceAllStates => 'All request statuses';

  @override
  String get attendanceFilterRequests =>
      'Filter requests by the selected dates';

  @override
  String get attendanceIntervalStart => 'Separate overtime starts (HH:mm)';

  @override
  String get attendanceIntervalEnd => 'Separate overtime ends (HH:mm)';

  @override
  String get attendanceReplaceWeek =>
      'Confirm the full-week copy. Each row shows the current target plan and its replacement, including empty days.';

  @override
  String get attendancePaid => 'Paid';

  @override
  String get attendanceUnpaid => 'Unpaid';

  @override
  String get attendanceManualInterval =>
      'Record a completed attendance interval';

  @override
  String get attendanceCardUseAttendance =>
      'Scan this employee card on the Attendance screen.';

  @override
  String get attendanceTitle => 'Attendance';

  @override
  String get attendanceToday => 'Daily attendance';

  @override
  String get attendanceFirstEvent => 'First event';

  @override
  String get attendanceLastEvent => 'Latest event';

  @override
  String get attendanceHistory => 'Attendance history and reports';

  @override
  String get attendanceSettings => 'Attendance settings';

  @override
  String get attendanceMode => 'Work mode';

  @override
  String get attendanceSchedules => 'Work schedules';

  @override
  String get attendanceShifts => 'Work shifts';

  @override
  String get attendanceBreaks => 'Breaks';

  @override
  String get attendanceLeaveRequests => 'Leave and absences';

  @override
  String get attendanceOvertime => 'Overtime';

  @override
  String get attendanceMode_free => 'Flexible';

  @override
  String get attendanceMode_fixed => 'Fixed schedule';

  @override
  String get attendanceMode_shift => 'Shift work';

  @override
  String get attendanceArrive => 'Clock in';

  @override
  String get attendanceLeave => 'Clock out';

  @override
  String get attendanceBreakStart => 'Start break';

  @override
  String get attendanceBreakEnd => 'End break';

  @override
  String get attendanceAsOwner => 'Use linked Owner account';

  @override
  String get attendanceCodeOrCard => 'Employee code or scan card';

  @override
  String get attendancePin => 'Attendance PIN';

  @override
  String get attendanceCardPin => 'Require PIN after a card scan';

  @override
  String get attendanceCardHelp =>
      'A card identifies a profile. The PIN verifies attendance access.';

  @override
  String get attendanceState_working => 'Working';

  @override
  String get attendanceState_resting => 'On a break';

  @override
  String get attendanceState_closed => 'Session complete';

  @override
  String get attendanceState_reversed => 'Session reversed';

  @override
  String get attendanceStateLabel => 'Session status';

  @override
  String get attendanceShowActions => 'Show all actions';

  @override
  String get attendanceEmployeeRequired => 'Enable Employee Management first.';

  @override
  String get attendanceDisabled => 'This feature is disabled.';

  @override
  String get attendanceInvalidPolicy =>
      'The selected mode and features require other settings.';

  @override
  String get attendanceChanged =>
      'Data or access changed. Refresh and try again.';

  @override
  String get attendanceEmployeeIneligible =>
      'The employee is ineligible on that work date.';

  @override
  String get attendanceFinishOpenSessions =>
      'Resolve active attendance sessions before disabling attendance.';

  @override
  String get attendanceResolveRequests =>
      'Resolve open requests before disabling this feature.';

  @override
  String get attendanceCredentialInvalid =>
      'The code, card, or PIN did not match. Wait if attempts are limited.';

  @override
  String get attendancePinFormat => 'Use a 6–10 digit attendance PIN.';

  @override
  String get attendanceReasonRequired => 'Enter a reason of 1–500 characters.';

  @override
  String get attendanceOwnerReview => 'Owner review required';

  @override
  String get attendanceEventOrder =>
      'Attendance times are out of order. Check the clock or ask the Owner to correct them.';

  @override
  String get attendanceEventState =>
      'This action is unavailable in the current state. End the break before clocking out.';

  @override
  String get attendanceSessionOverlap => 'Attendance sessions overlap.';

  @override
  String get attendanceScheduleOverlap =>
      'Work schedules overlap, including across days.';

  @override
  String get attendanceInvalidShift =>
      'Check the shift name, hours, and policy.';

  @override
  String get attendanceInvalidSchedule =>
      'Check the selected period, employees, and shifts.';

  @override
  String get attendanceInvalidTime =>
      'This action requires a valid date and time.';

  @override
  String get attendanceInvalidLeave =>
      'Check the leave type, date range, and portion.';

  @override
  String get attendanceLeaveOverlap => 'Approved leave intervals overlap.';

  @override
  String get attendanceInvalidQuota =>
      'The leave allowance is insufficient or invalid.';

  @override
  String get attendanceCashierOpen =>
      'A cashier session is open. Manage it in Cash Recording.';

  @override
  String get attendanceCashierMissing =>
      'The linked Owner has no active attendance session.';

  @override
  String get attendanceCashierRequired =>
      'Require attendance before opening a cashier session';

  @override
  String get attendanceCashierWarning => 'Warn when attendance is missing';

  @override
  String get attendanceCashierShortcut =>
      'Attendance shortcut when opening a cashier session';

  @override
  String get attendanceCashierOverride => 'Reason for Owner override';

  @override
  String get attendanceSharedRole =>
      'Shared accounts do not identify individual employees. Individual checks apply to the linked Owner.';

  @override
  String get attendanceFrom => 'From date';

  @override
  String get attendanceTo => 'To date';

  @override
  String get attendanceAllEmployees => 'All employees';

  @override
  String get attendanceChooseEmployee => 'Select employee';

  @override
  String get attendanceNoData => 'No records match this selection.';

  @override
  String get attendanceMore => 'Load more';

  @override
  String get attendanceManual => 'Manual attendance';

  @override
  String get attendanceAction => 'Attendance action';

  @override
  String get attendanceActualDate => 'Event date';

  @override
  String get attendanceActualTime => 'Event time';

  @override
  String get attendanceReason => 'Reason';

  @override
  String get attendanceCorrectEvent => 'Select an event to correct';

  @override
  String get attendanceReverse => 'Reverse session with reason';

  @override
  String get attendanceMethod_pin => 'Attendance PIN';

  @override
  String get attendanceMethod_card => 'Attendance card';

  @override
  String get attendanceMethod_ownerAccount => 'Owner account';

  @override
  String get attendanceMethod_manual => 'Manual entry by Owner';

  @override
  String get attendanceCredentials => 'Attendance PINs and cards';

  @override
  String get attendanceCredentialSaved =>
      'Employee attendance credentials saved.';

  @override
  String get attendanceSavePin => 'Save attendance PIN';

  @override
  String get attendanceRevokePin => 'Revoke attendance PIN';

  @override
  String get attendanceRotateCard => 'Issue a new card';

  @override
  String get attendanceRevokeCard => 'Revoke card';

  @override
  String get attendanceSaveCard => 'Export card PDF';

  @override
  String get attendanceAssignment => 'Pattern, extra shift, or override';

  @override
  String get attendanceAssign_pattern => 'Weekly pattern';

  @override
  String get attendanceAssign_extra => 'Extra shift';

  @override
  String get attendanceAssign_override => 'Single-date override';

  @override
  String get attendanceAssign_holiday => 'Day off';

  @override
  String get attendanceNewShift => 'Add shift template';

  @override
  String get attendanceShiftName => 'Shift name';

  @override
  String get attendanceRetireAssignment => 'End assignment';

  @override
  String get attendanceOvernight => 'The shift ends on the following day.';

  @override
  String get attendanceBreak_none => 'No deduction';

  @override
  String get attendanceBreak_fixed => 'Fixed duration';

  @override
  String get attendanceBreak_actual => 'Record actual breaks';

  @override
  String get attendanceBreakMinutes => 'Break duration (minutes)';

  @override
  String get attendanceLateGrace => 'Late arrival grace (minutes)';

  @override
  String get attendanceEarlyGrace => 'Early departure grace (minutes)';

  @override
  String get attendanceWeek => 'View seven days';

  @override
  String get attendanceCopyWeek => 'Copy source week';

  @override
  String get attendanceSwap => 'Approve shift swap';

  @override
  String get attendancePresence => 'Attendance duration';

  @override
  String get attendancePresent => 'Present';

  @override
  String get attendanceNotYet => 'Not yet present';

  @override
  String get attendanceAbsent => 'Absent';

  @override
  String get attendanceIncomplete => 'Incomplete attendance';

  @override
  String get attendanceOutsideSchedule => 'Outside planned schedule';

  @override
  String get attendanceLate => 'Late arrival';

  @override
  String get attendanceEarly => 'Early departure';

  @override
  String get attendanceNet => 'Net work duration';

  @override
  String get attendanceOvertimeApproved => 'Approved overtime';

  @override
  String get attendanceOvertimeCandidate => 'Overtime candidate';

  @override
  String get attendanceReviewLabel => 'Review flags';

  @override
  String get attendanceTotal => 'Total effective sessions';

  @override
  String get attendanceMinutes => 'Duration (minutes)';

  @override
  String get attendanceUseSession => 'Use attendance session';

  @override
  String get attendanceRequest => 'Save request';

  @override
  String get attendanceLeavePortion => 'Day portion';

  @override
  String get attendancePortion_full => 'Full day';

  @override
  String get attendancePortion_morning => 'First half';

  @override
  String get attendancePortion_afternoon => 'Second half';

  @override
  String get attendanceLeaveType => 'Leave type';

  @override
  String get attendanceLeavePolicy => 'Leave types and allowances';

  @override
  String get attendanceLeavePaid => 'Paid leave metadata';

  @override
  String get attendanceQuota => 'Leave allowance';

  @override
  String get attendanceSaveType => 'Save leave type';

  @override
  String get attendanceYear => 'Allowance year';

  @override
  String get attendanceHalfDays => 'Allowance in half-days';

  @override
  String get attendanceCategory_permission => 'Authorized absence';

  @override
  String get attendanceCategory_sick => 'Sick leave';

  @override
  String get attendanceCategory_leave => 'Leave';

  @override
  String get attendanceCategory_fieldWork => 'Field work';

  @override
  String get attendanceCategory_holiday => 'Holiday';

  @override
  String get attendanceDecision_draft => 'Draft';

  @override
  String get attendanceDecision_pending => 'Pending approval';

  @override
  String get attendanceDecision_approved => 'Approved';

  @override
  String get attendanceDecision_rejected => 'Rejected';

  @override
  String get attendanceDecision_cancelled => 'Cancelled';

  @override
  String get backupAttendanceHistoryInvalid =>
      'Attendance history in the backup is inconsistent.';

  @override
  String get employeeManagement => 'Employee Management';

  @override
  String get employeeSettingsHelp =>
      'Enable the employee directory in Management. Profiles and history are retained when the feature is turned off.';

  @override
  String get employeeActive => 'Active';

  @override
  String get employeeInactive => 'Inactive';

  @override
  String get employeeEnded => 'Employment ended';

  @override
  String get employeeArchived => 'Archived';

  @override
  String get employeeAll => 'All statuses';

  @override
  String get employeePermanent => 'Permanent';

  @override
  String get employeeContract => 'Contract';

  @override
  String get employeeDaily => 'Daily';

  @override
  String get employeePartTime => 'Part-time';

  @override
  String get employeeAllTypes => 'All work types';

  @override
  String get employeeSearch => 'Search name, code or job title';

  @override
  String get employeeJobFilter => 'Filter by job title';

  @override
  String get employeeAdd => 'Add employee';

  @override
  String get employeeRefresh => 'Reload';

  @override
  String get employeeEmpty => 'No matching employees.';

  @override
  String get employeeMore => 'Load more';

  @override
  String get employeeOwnerLinked => 'Linked to the Owner account';

  @override
  String get employeeEdit => 'Edit profile';

  @override
  String get employeeName => 'Employee name';

  @override
  String get employeeOptionalDetails => 'Optional details';

  @override
  String get employeeCodeOptional => 'Code (leave blank to generate)';

  @override
  String get employeeCode => 'Employee code';

  @override
  String get employeeStartDate => 'Employment start date';

  @override
  String get employeeEndDate => 'First day of ended employment';

  @override
  String get employeeProfileEffectiveDate => 'Effective date for profile edits';

  @override
  String get employeeDateDefaultToday => 'Today at the store';

  @override
  String get employeeHistoryStartCorrection =>
      'Corrected employment start date';

  @override
  String get employeeDateCorrectionHelp =>
      'Date corrections update the work period. Earlier revisions stay visible in Employment History.';

  @override
  String get employeeCorrectionOwnDate =>
      'Clear the profile effective date when correcting only the employment start date.';

  @override
  String get employeePhone => 'Phone number';

  @override
  String get employeeJob => 'Job title';

  @override
  String get employeeJobExamples =>
      'Examples: Cashier, Warehouse, Administration';

  @override
  String get employeeWorkType => 'Work type';

  @override
  String get employeeUnspecified => 'Unspecified';

  @override
  String get employeeNotes => 'Administrative notes';

  @override
  String get employeeDateCorrectionReason =>
      'Reason for changing an employment date or backdating an edit';

  @override
  String get employeeSaved => 'Employee changes saved.';

  @override
  String get employeeSaving => 'Saving…';

  @override
  String get employeeDetail => 'Employee Details';

  @override
  String get employeeUnarchive => 'Restore from archive';

  @override
  String get employeeDeactivate => 'Deactivate';

  @override
  String get employeeReactivate => 'Reactivate';

  @override
  String get employeeEnd => 'End employment';

  @override
  String get employeeCorrectEnd => 'Correct employment end date';

  @override
  String get employeeArchive => 'Archive';

  @override
  String get employeeRehire => 'Rehire';

  @override
  String get employeeAccount => 'User account link';

  @override
  String get employeeNoAccount => 'No linked account';

  @override
  String get employeeAccountHelp =>
      'You can link the Owner account if one person uses it. Shared cashier and warehouse access is ineligible. Manage app access in Store Settings and Security.';

  @override
  String get employeeLink => 'Link Owner account';

  @override
  String get employeeUnlink => 'Unlink account';

  @override
  String get employeeHistory => 'Employment History';

  @override
  String get employeeHistoryCreated => 'Profile created';

  @override
  String get employeeHistoryStatus => 'Status or period changed';

  @override
  String get employeeHistoryArchive => 'Archive status changed';

  @override
  String get employeeEffectiveDate => 'Effective date';

  @override
  String get employeeRecordedAt => 'Recorded (UTC)';

  @override
  String get employeeRecordedBy => 'Recorded by';

  @override
  String get employeeReason => 'Reason';

  @override
  String get employeeAccessWarning =>
      'This profile is linked to the Owner account, which still has access. This action ends the profile link. Owner access and credentials remain valid.';

  @override
  String get employeeDrawerWarning =>
      'A store cash drawer session is open. Review it in Cash History and follow the cashier procedure.';

  @override
  String get employeeKeepOwnerAccess =>
      'Keep Owner access and end the profile link';

  @override
  String get employeeDisabled =>
      'Employee Management is off. Enable it in Store Settings.';

  @override
  String get employeeNameInvalid =>
      'Enter an employee name with 1–120 characters.';

  @override
  String get employeeChanged =>
      'Employee data changed. Reopen the profile before trying again.';

  @override
  String get employeeDateInvalid =>
      'Enter a valid calendar date and check employment period order. Use YYYY-MM-DD through today.';

  @override
  String get employeeLifecycleInvalid =>
      'This status change is unavailable for the current profile.';

  @override
  String get employeeConfirmAccess =>
      'Confirm how to handle the Owner account link before saving.';

  @override
  String get employeeLinkIneligible =>
      'An account can only be linked to an active employee.';

  @override
  String get employeeOwnerAlreadyLinked =>
      'The Owner account is linked to another profile. Unlink it there first.';

  @override
  String get employeeEffectiveOrder =>
      'The effective date precedes the latest change. Check Employment History.';

  @override
  String get employeeMissing => 'Employee profile was not found.';

  @override
  String get employeeCodeInvalid =>
      'Use 1–32 letters A–Z, digits, underscores or hyphens for the code.';

  @override
  String get employeeCodeDuplicate =>
      'Another employee uses this code or has used it in the past.';

  @override
  String get employeePhoneInvalid =>
      'Enter a valid phone number or leave the field blank.';

  @override
  String get employeeDetailsInvalid =>
      'Job titles can be up to 80 characters and notes up to 1,000 characters.';

  @override
  String get employeeReasonInvalid =>
      'Enter a clear reason of up to 500 characters.';

  @override
  String get backupEmployeeHistoryInvalid =>
      'Employee history in the backup is inconsistent.';

  @override
  String get investorTitle => 'Investors & Partnerships';

  @override
  String get investorStart => 'Period start date';

  @override
  String get investorEnd => 'Period end date';

  @override
  String get investorState_determined => 'Determined';

  @override
  String get investorState_partial => 'Partially paid';

  @override
  String get investorState_paid => 'Paid';

  @override
  String get investorState_reversed => 'Reversed';

  @override
  String get investorSettings => 'Investor & Partnership Settings';

  @override
  String get investorUnavailable =>
      'Investors & Partnerships requires finance activation and the appropriate store option.';

  @override
  String get investorHistoricalUnsupported =>
      'Use a documented agreement for a period that ended before the recorded archive or role change. Review the agreement and dates before continuing.';

  @override
  String get investorHistoricalConfirm =>
      'I confirm these participants are included only to settle rights under the selected agreement for this historical period.';

  @override
  String get investorUnpaidProfileWarning =>
      'This participant has unpaid distributions. They can still be settled after archiving or changing the role.';

  @override
  String get investorCurrentAgreementWarning =>
      'A current agreement still records rights for this participant. Review or supersede that agreement separately. Undetermined rights are not yet payable.';

  @override
  String get investorProfileRightsWarning =>
      'Review unpaid decisions and applicable agreements before saving. Archiving or changing roles leaves recorded obligations and unsuperseded agreements in place. An undetermined share is not yet payable.';

  @override
  String get investorDetailStatus =>
      'Detail rows by current participant status';

  @override
  String get investorWholeBusinessTotals =>
      'Whole-business totals and any charts include all participants at the selected cutoff.';

  @override
  String get investorIndividualTotals =>
      'Totals and details are for the selected participant at the report cutoff.';

  @override
  String get investorDependency =>
      'Review the evidence, balances, dates, or linked records before continuing.';

  @override
  String get investorAgreementCoverage =>
      'Choose a period covered by one agreement version, or use a confirmed manual allocation.';

  @override
  String get reportAmountOutOfRange =>
      'A report total is too large to show. For a total based on dates, try a shorter period.';

  @override
  String get stocktakeCauseAllocation =>
      'Enter whole quantities that add up to the confirmed difference for each classified product.';

  @override
  String get stocktakeCauseHelp =>
      'Expand a changed product to assign quantities by cause. Confirmed shortages use their recorded cost and do not move funds. Leave the causes blank if they are unresolved.';

  @override
  String get stocktakeCauseTitle => 'Reason for stock change';

  @override
  String get stocktakeCauseApplySelected => 'Apply cause to selected shortages';

  @override
  String get stocktakeCause_damaged => 'Damaged and unusable';

  @override
  String get stocktakeCause_expired => 'Expired and removed';

  @override
  String get stocktakeCause_missing => 'Confirmed missing';

  @override
  String get stocktakeCause_shortage => 'Confirmed shortage, cause unknown';

  @override
  String get stocktakeCause_found => 'Goods found';

  @override
  String get stocktakeCause_unclassified => 'Unclassified';

  @override
  String get stockCauseReviewTitle => 'Review stock change cause';

  @override
  String get stockEvidenceTitle => 'Link evidence for a stock change';

  @override
  String get stockEvidenceOrigin => 'Prior stock operation';

  @override
  String get stockEvidenceOpening => 'Opening stock entry';

  @override
  String get stockEvidenceEarlierQty => 'Earlier quantity adjustment';

  @override
  String get stockEvidenceCorrection =>
      'Choose an earlier entry that explains an input or count error. Only the evidenced quantity is reclassified.';

  @override
  String get stockEvidenceFound =>
      'Link the found quantity to an earlier reduction for this product. An unverified origin remains unresolved.';

  @override
  String get stockCauseReviewHelp =>
      'This review applies to the entire confirmed difference. It updates current reports from the recorded cost. Stock, funds, and closed reports stay as recorded.';

  @override
  String get stockCauseReviewReason => 'Reason for changing the classification';

  @override
  String get stockCauseReviewInvalid =>
      'Choose an applicable cause and enter a reason. Reopen the stock history if the change was already reviewed.';

  @override
  String get businessReportMetric_stockLoss => 'Recorded stock loss';

  @override
  String get businessReportMetric_unclassifiedStock =>
      'Unclassified stock changes';

  @override
  String get businessPeriodClose => 'Close period';

  @override
  String get businessPeriodAtClose => 'Reported at close';

  @override
  String get businessPeriodCurrent => 'Current report';

  @override
  String get businessReportFeePending =>
      'Some provider fees are unresolved. The reported result uses only fees that have been recorded.';

  @override
  String get businessPeriodCloseHelp =>
      'Save the reported amounts and coverage for this period. Transactions and authorized corrections can continue.';

  @override
  String get businessPeriodCloseInvalid =>
      'Refresh the report and choose a completed period that does not overlap an existing close.';

  @override
  String get financeTaxSettlementTitle => 'Recorded tax payments';

  @override
  String get financeTaxBatchTitle => 'Collective tax payment';

  @override
  String get financeTaxBatchHistory => 'Collective payment history';

  @override
  String get financeTaxBatchIdentity => 'Tax identity and scope';

  @override
  String get financeTaxBatchPeriod => 'Choose period of sales';

  @override
  String get financeTaxBatchHelp =>
      'Uses eligible recorded amounts, oldest sale first. Unverified opening tax is excluded. Use individual payments for the cash drawer.';

  @override
  String get financeTaxBatchPreview => 'Preview eligible amounts';

  @override
  String financeTaxBatchEligible(String amount, int count, int excluded) {
    return 'Eligible: $amount across $count components. $excluded recorded balances cannot be allocated on this date.';
  }

  @override
  String financeTaxOverpayment(String amount) {
    return 'Recorded overpayment or unresolved recovery: $amount. Review the source before recording a correction.';
  }

  @override
  String get businessReportMetric_taxOverpaid =>
      'Recorded tax overpayment or unresolved recovery';

  @override
  String get financeTaxSettlementHelp =>
      'Record actual payments against recognized tax from a sale. Amounts shown exclude any unverified opening obligations.';

  @override
  String get financeTaxSettlementHistory => 'Show payment history';

  @override
  String get financeTaxSettlementReverse => 'Reverse payment';

  @override
  String get financeTaxSettlementReference => 'Payment or correction reference';

  @override
  String get financeTaxSettlementInvalid =>
      'Check the recorded tax balance, dates, amount and funding account.';

  @override
  String get financeName_taxSettlement => 'Recorded tax payment';

  @override
  String get financeName_taxSettlementReversal => 'Tax payment reversal';

  @override
  String get receiptFundingTitle => 'Receipt funding';

  @override
  String get receiptFundingAdd => 'Add funding allocation';

  @override
  String get receiptFundingUnknown => 'Record stock only · funding unresolved';

  @override
  String get receiptFundingPaid => 'Purchase · paid now';

  @override
  String get receiptFundingPrior =>
      'Link payment already recorded as an expense';

  @override
  String get receiptFundingCapital => 'Contribution of goods as capital';

  @override
  String get receiptFundingReclassify =>
      'Choose the recorded payment and enter its evidenced allocation. Linking it corrects the recorded expense and creates no second payment.';

  @override
  String get receiptFundingInvalid =>
      'Check the receipt value, linked evidence, amount and funding account. Reverse linked funding before reversing the receipt.';

  @override
  String get financeName_receiptFunding => 'Receipt funding';

  @override
  String get financeName_receiptFundingReversal => 'Receipt funding reversal';

  @override
  String get businessReportMetric_unresolvedReceiptFunding =>
      'Receipts with unresolved funding';

  @override
  String get investorPriorClose => 'Result at the preceding recorded close';

  @override
  String get investorLiquidityWarning =>
      'This allocation exceeds recorded available funds. Review the obligations and funding before paying it.';

  @override
  String get investorOptional =>
      'Set up only what you need. Capital, ownership, and profit rights are recorded separately.';

  @override
  String get investorOff =>
      'New entries are disabled. History and settlement of existing records are available.';

  @override
  String get investorDefault => 'Use store profile default';

  @override
  String get investorOn => 'Enable option';

  @override
  String get investorDisable => 'Disable option';

  @override
  String get investorParticipants => 'Investors and partners';

  @override
  String get investorCapital => 'Capital & ownership';

  @override
  String get investorDecisions => 'Profit distribution';

  @override
  String get investorPayments => 'Payment and history';

  @override
  String get investorReports => 'Investor reports';

  @override
  String get investorAddProfile => 'Add investor or partner';

  @override
  String get investorEditProfile => 'Edit profile';

  @override
  String get investorRole_owner => 'Business owner';

  @override
  String get investorRole_capitalPartner => 'Capital partner';

  @override
  String get investorRole_managingPartner => 'Managing partner';

  @override
  String get investorRole_lender => 'Lender';

  @override
  String get investorJoined => 'Joining date';

  @override
  String get investorName => 'Name';

  @override
  String get investorPhone => 'Optional phone';

  @override
  String get investorEmail => 'Optional email';

  @override
  String get investorNote => 'Optional note';

  @override
  String get investorArchive => 'Archive profile';

  @override
  String get investorDuplicateHint =>
      'Identical names are allowed. Check identity to avoid duplicates.';

  @override
  String get investorSelectPerson => 'Select participant';

  @override
  String get investorSearch => 'Search participant names';

  @override
  String get investorStatusAll => 'All statuses';

  @override
  String get investorStatusActive => 'Active';

  @override
  String get investorStatusArchived => 'Archived';

  @override
  String get investorAttribution => 'Attribute Existing Capital';

  @override
  String get investorAttributionHelp =>
      'Select an actual capital source. Attribution creates no funds movement.';

  @override
  String get investorLoans => 'Open loans and principal in Finance';

  @override
  String get investorAgreement => 'Confirm percentages';

  @override
  String get investorAgreementSelect =>
      'Select the applicable agreement version';

  @override
  String get investorProposal => 'Propose from recorded capital';

  @override
  String get investorPercent => 'Percentage in basis points (10000 = 100%)';

  @override
  String get investorAddAllocation => 'Add participant allocation';

  @override
  String get investorDecision => 'Simulation and determination';

  @override
  String get investorPreview => 'Review simulation';

  @override
  String get investorDraft =>
      'Simulation creates no obligation or funds movement.';

  @override
  String get investorConfirm => 'Determine distribution';

  @override
  String get investorPool => 'Decision / allocation pool reference';

  @override
  String get investorEvidence => 'Reason and evidence';

  @override
  String get investorAmount => 'Amount';

  @override
  String get investorDate => 'Effective date';

  @override
  String get investorAvailable => 'Recorded available funds';

  @override
  String get investorBasis_recorded => 'Based on recorded business result';

  @override
  String get investorBasis_external => 'Documented external decision';

  @override
  String get investorExternal =>
      'Use a documented external basis when business-result coverage is incomplete.';

  @override
  String get investorMethod_ownership => 'By agreed ownership';

  @override
  String get investorMethod_profit => 'By profit-sharing agreement';

  @override
  String get investorMethod_manual => 'Manual allocation';

  @override
  String get investorCorrection => 'Linked correction';

  @override
  String get investorReverse => 'Record reversal';

  @override
  String get investorActual =>
      'The actual funds movement took place and supporting evidence has been checked';

  @override
  String get investorReturned =>
      'Record a reversal only when funds actually moved back.';

  @override
  String get investorConfirmed =>
      'Confirm this record reflects an actual decision or event.';

  @override
  String get investorUnknownOpening =>
      'Individual opening capital is unknown. Amounts cover supported facts only.';

  @override
  String get investorCoverage =>
      'Capital totals use supported contributions and attribution. Unverified opening capital is not estimated.';

  @override
  String get investorPreCutover =>
      'This period ends before the finance journal was active. Balances are unavailable.';

  @override
  String get investorActiveCount => 'Active participants at cutoff';

  @override
  String get investorReport_summary => 'Partnership summary';

  @override
  String get investorReport_capital => 'Capital history';

  @override
  String get investorReport_ownership => 'Ownership and rights history';

  @override
  String get investorReport_distributions => 'Profit distributions';

  @override
  String get investorReport_unpaid => 'Unpaid distributions';

  @override
  String get investorReport_individual => 'Individual investor statement';

  @override
  String get investorMetric_capital => 'Net attributed recorded capital';

  @override
  String get investorMetric_initial => 'Recorded initial contribution';

  @override
  String get investorMetric_additional => 'Recorded additional contribution';

  @override
  String get investorMetric_capitalReturn => 'Signed net capital returns';

  @override
  String get investorMetric_attributed => 'Net historical attribution';

  @override
  String get investorMetric_unallocated => 'Unallocated legacy capital';

  @override
  String get investorMetric_determined => 'Determined amount at cutoff';

  @override
  String get investorMetric_paid => 'Paid at cutoff';

  @override
  String get investorMetric_unpaid => 'Unpaid at cutoff';

  @override
  String get investorMetric_approved => 'Approved allocation pool';

  @override
  String get investorMetric_retained => 'Retained in the business';

  @override
  String get investorCommitted => 'Already determined within the related scope';

  @override
  String get investorRow_share_ownership => 'Agreed ownership';

  @override
  String get investorRow_share_profit => 'Profit-sharing rights';

  @override
  String get investorRow_capital_initial => 'Initial capital contribution';

  @override
  String get investorRow_capital_additional =>
      'Additional capital contribution';

  @override
  String get investorRow_capital_capitalReturn => 'Return of capital';

  @override
  String get investorRow_capital_attribution =>
      'Capital attribution without funds movement';

  @override
  String get investorRow_payment => 'Distribution payment';

  @override
  String get investorRow_determination => 'Determined allocation';

  @override
  String get investorRow_participant => 'Participant capital at cutoff';

  @override
  String get businessReportMetric_investorDistributionPayable =>
      'Profit distribution payable';

  @override
  String get financeName_investorDistributionPayable =>
      'Profit distribution payable';

  @override
  String get financeName_investorEquityDistribution => 'Equity distribution';

  @override
  String get financeName_investorCapital => 'Participant capital contribution';

  @override
  String get financeName_investorCapitalReturn =>
      'Return of participant capital';

  @override
  String get financeName_investorPayment => 'Profit distribution payment';

  @override
  String get financeName_investorDetermination =>
      'Profit distribution determination';

  @override
  String get financeName_investorDecisionReversal =>
      'Reversal of a distribution decision';

  @override
  String get analyticsProfitSummaryScope =>
      'Totals cover the whole period. View selections provide context. Filtered breakdown rows are omitted.';

  @override
  String get analyticsProfitSearch => 'View search';

  @override
  String get analyticsProfitRank => 'View ranking';

  @override
  String get analyticsProfitGrouping => 'View grouping';

  @override
  String get analyticsCurrent => 'Current period';

  @override
  String get analyticsFeeExcluded => 'Payouts excluded from the ratio basis';

  @override
  String get analyticsFeeDenominator => 'Confirmed payout basis in the ratio';

  @override
  String get analyticsFeeNumerator => 'Confirmed fees in the ratio';

  @override
  String get analyticsFeeRecorded => 'Recorded payout fees';

  @override
  String get analyticsCreditBasis =>
      'The net gross basis or credit share is unsuitable';

  @override
  String get analyticsCreditUnsupported =>
      'Tender or reversal evidence for this period is incomplete';

  @override
  String get analyticsCreditReturns =>
      'Returns in this period cannot be allocated to the original credit share';

  @override
  String get analyticsCreditCutover =>
      'The finance journal does not cover the full period';

  @override
  String get analyticsCreditDenominator => 'Supported gross checkout sales';

  @override
  String get analyticsCreditNumerator => 'Net credit on supported checkouts';

  @override
  String get analyticsTitle => 'Business Financial Analytics';

  @override
  String get analyticsSettings => 'Financial Analytics Settings';

  @override
  String get analyticsUnavailable =>
      'Analytics is unavailable. Check finance activation and store options.';

  @override
  String get analyticsOverview => 'Overview & comparison';

  @override
  String get analyticsProfitability => 'Profitability';

  @override
  String get analyticsExpenses => 'Expenses & efficiency';

  @override
  String get analyticsCash => 'Cash flow';

  @override
  String get analyticsObligations => 'Receivables, obligations & settlements';

  @override
  String get analyticsTargets => 'Targets & projection';

  @override
  String get analyticsDetailsOption => 'Detailed analyses and trends';

  @override
  String get analyticsTargetsOption => 'Monthly business targets';

  @override
  String get analyticsBudgetOption => 'Monthly operating expense limit';

  @override
  String get analyticsProjectionOption => 'Simple monthly sales projection';

  @override
  String get analyticsHiddenOption => 'Turn off financial analytics';

  @override
  String get analyticsPrior => 'Comparison period';

  @override
  String get analyticsPriorYear => 'Compare with the prior year';

  @override
  String get analyticsCompletedDays =>
      'Comparison uses completed local calendar days.';

  @override
  String get analyticsNoComparison =>
      'A comparison with equivalent coverage is unavailable.';

  @override
  String get analyticsUnequalCalendarPeriods =>
      'These full calendar months have different lengths.';

  @override
  String get analyticsChange => 'Change';

  @override
  String get analyticsZeroBase => 'Previous base is zero';

  @override
  String get analyticsSigned => 'Signed amount change';

  @override
  String get analyticsGrossMargin => 'Gross margin';

  @override
  String get analyticsPartialGrossMargin =>
      'Gross margin on sales with known costs';

  @override
  String get analyticsMarginPoints => 'Percentage-point change';

  @override
  String get analyticsExpenseRatio =>
      'Operating expense ratio, excluding provider fees';

  @override
  String get analyticsResultRatio => 'Recorded business result margin';

  @override
  String get analyticsFeeRatio => 'Confirmed fee ratio on supported payouts';

  @override
  String get analyticsFeeUnsupported =>
      'The ratio uses confirmed payout fees and their linked allocations. Confirmed zero fees count. Unknown fees and refund fee revisions are separate.';

  @override
  String get analyticsCosts => 'Recorded operating expenses and provider fees';

  @override
  String get analyticsTrend => 'Period trend';

  @override
  String get analyticsChartAmount =>
      'Bars show magnitude from zero. Exact values are listed below.';

  @override
  String get analyticsCurrentClassification =>
      'Categories and groups use the current catalog classification.';

  @override
  String get analyticsFilteredProfit => 'Gross profit contribution';

  @override
  String get analyticsQuantity => 'Net quantity in base units';

  @override
  String get analyticsUnitFilter => 'Base unit for quantity ranking';

  @override
  String get analyticsProduct => 'Product';

  @override
  String get analyticsCategory => 'Category';

  @override
  String get analyticsProductGroup => 'Product group';

  @override
  String get analyticsSalesRank => 'Sales';

  @override
  String get analyticsQuantityRank => 'Quantity';

  @override
  String get analyticsGrossRank => 'Gross profit contribution';

  @override
  String get analyticsMarginRank => 'Margin';

  @override
  String get analyticsLossRank => 'Negative gross result';

  @override
  String get analyticsCashIn => 'Recorded cash inflow';

  @override
  String get analyticsCashOut => 'Recorded cash outflow';

  @override
  String get analyticsCashNet => 'Recorded net cash movement';

  @override
  String get analyticsCreditSales => 'New receivables from sales';

  @override
  String get analyticsCollections => 'Net receivable collections';

  @override
  String get analyticsReceivableAdjustments =>
      'Receivable corrections and returns';

  @override
  String get analyticsSupplierPaid => 'Net supplier payments';

  @override
  String get analyticsCreditShare => 'Credit share of gross checkout sales';

  @override
  String get analyticsCreditShareNote =>
      'Gross checkout totals include tax and administration. Credit comes from the same sales. Debt collections are excluded.';

  @override
  String get analyticsSupplierAging =>
      'Supplier bill aging by recorded due date';

  @override
  String get analyticsFuture => 'Due in more than 7 days';

  @override
  String get analyticsDueWithinWeek => 'Due in 1–7 days';

  @override
  String get analyticsDueToday => 'Due on the cutoff date';

  @override
  String get analyticsLateWeek => 'Overdue 1–7 days';

  @override
  String get analyticsLateMonth => 'Overdue 8–30 days';

  @override
  String get analyticsLateOlder => 'Overdue more than 30 days';

  @override
  String get analyticsMissing => 'No due date';

  @override
  String get analyticsReceivableAgeNote =>
      'The remaining customer receivable balance has no verified due-date allocation.';

  @override
  String get analyticsDelay => 'Average days for linked payouts';

  @override
  String get analyticsPendingWithoutDate =>
      'Pending funds without a supported expected payout date';

  @override
  String get analyticsTargetSales => 'Monthly net sales target';

  @override
  String get analyticsTargetGross => 'Monthly gross profit target';

  @override
  String get analyticsTargetExpenses => 'Monthly operating expense limit';

  @override
  String get analyticsTargetFunds => 'Minimum available-funds target';

  @override
  String get analyticsTargetRemaining => 'Remaining to target or limit';

  @override
  String get analyticsTargetExceeded => 'Above target or limit';

  @override
  String get analyticsSetTarget => 'Set monthly amount';

  @override
  String get analyticsTargetUnset => 'Not set';

  @override
  String get analyticsTargetMonthOnly =>
      'Choose a full calendar month or this month to see targets.';

  @override
  String get analyticsProjectionNote => 'If average sales stay the same.';

  @override
  String get analyticsProjectionUnavailable =>
      'Projection requires at least seven fully covered days of the current month.';

  @override
  String get analyticsProjectionDays => 'Completed days / days in month';

  @override
  String get analyticsInsights => 'Business Insights';

  @override
  String get analyticsRisingSalesFallingResult =>
      'Sales rose as recorded result or margin fell';

  @override
  String get analyticsSalesChange => 'Recorded sales changed';

  @override
  String get analyticsMarginDecline => 'Gross margin fell';

  @override
  String get analyticsExpenseIncrease => 'Recorded operating expenses rose';

  @override
  String get analyticsOperatingCash =>
      'Recorded operating cash flow was negative';

  @override
  String get analyticsOverdueSuppliers => 'Supplier bills are overdue';

  @override
  String get analyticsDiscrepancy =>
      'A settlement discrepancy is supported by recorded evidence';

  @override
  String get analyticsCoverage => 'Some results have limited coverage';

  @override
  String get analyticsScopeNotes => 'Coverage and sources';

  @override
  String get analyticsBudget => 'Expenses exceeded the configured limit';

  @override
  String get analyticsSourceUnavailable =>
      'Store report options limit access to this source detail.';

  @override
  String get analyticsExportSummary => 'Export analytics summary';

  @override
  String get businessReportFundsBreakdown => 'Available funds breakdown';

  @override
  String get businessReportPeriodMovement =>
      'Recorded change in the selected period';

  @override
  String get businessReportFundsCoverageHelp =>
      'Balance subtotals include only known balances. Recorded change in the selected period can still be shown when a balance is unknown.';

  @override
  String get businessReportMetric_payout => 'Net payouts received';

  @override
  String get businessReportTitle => 'Business Financial Reports';

  @override
  String get businessReportShortcut => 'Open Financial Reports';

  @override
  String get businessReportSettings => 'Financial Report Settings';

  @override
  String get businessReportSettingsHint =>
      'Report options follow the store profile until you save your own choices. Finance activation is separate.';

  @override
  String get businessReportOption_details => 'Detailed financial reports';

  @override
  String get businessReportOption_position => 'Financial Position';

  @override
  String get businessReportOption_export =>
      'PDF and CSV financial report export';

  @override
  String get businessReportUsePreset => 'Use store profile defaults';

  @override
  String get businessReport_overview => 'Business Financial Overview';

  @override
  String get businessReport_profit => 'Profit and Loss';

  @override
  String get businessReport_cash => 'Cash Flow';

  @override
  String get businessReport_position => 'Financial Position';

  @override
  String get businessReport_income => 'Income & Expenses';

  @override
  String get businessReport_obligations =>
      'Receivables, Obligations & Settlement';

  @override
  String get businessReportDisabled =>
      'This report is disabled in store settings.';

  @override
  String get businessReportChanged =>
      'The data or session changed. Refresh the report to continue.';

  @override
  String get businessReportInactive =>
      'The finance journal has no coverage at this date. Activate finance from its own menu.';

  @override
  String get businessReportCutover => 'Journal coverage begins';

  @override
  String get businessReportCutoverGap =>
      'This period includes time before activation. Operational sales are shown separately.';

  @override
  String get businessReportCostHelp =>
      'COGS is the cost of goods sold. Partial gross profit uses only sales with known costs. Coverage uses absolute activity, including returns and reversals.';

  @override
  String get businessReportCoverage => 'COGS coverage';

  @override
  String get businessReportFundsHelp =>
      'Recorded funds cover mapped drawers, reserves, banks and wallets. Actual balances may differ from the records. Pending funds are separate.';

  @override
  String get businessReportPositionHelp =>
      'Recorded net position uses supported subtotals. Inventory uses the journal at the cutoff. Assets use recorded acquisition cost. Tax collected and provider clearing are separate because their records do not establish all outstanding liabilities.';

  @override
  String get businessReportCashHelp =>
      'Cash flow uses the actual funds account legs. Payouts enter at net deposit. Internal transfers are visible per account and neutral in the aggregate. Confirmed starting balances appear as opening adjustments.';

  @override
  String get businessReportObligationHelp =>
      'Opening and closing balances use journal coverage. Supported differences, external gross claims and reconciliation observations are listed separately from movements.';

  @override
  String get businessReportIncomeHelp =>
      'Groups use historical categories and corrections effective at the cutoff. Filters apply to Income & Expenses.';

  @override
  String get businessReportProfitHelp =>
      'The result uses recorded sales, COGS, income, expenses and actual provider fees. Estimated fees, capital, withdrawals, loans and transfers are excluded.';

  @override
  String get businessReportExact =>
      'Amounts show up to one millionth of a minor unit. This report is for internal use.';

  @override
  String get businessReportPeriod => 'Period activity';

  @override
  String get businessReportAsOf => 'Position as of';

  @override
  String get businessReportEndExclusive => 'Exclusive end';

  @override
  String get businessReportGenerated => 'Generated';

  @override
  String get businessReportTimeZone => 'Store time zone';

  @override
  String get businessReportDate_today => 'Today';

  @override
  String get businessReportDate_yesterday => 'Yesterday';

  @override
  String get businessReportDate_week => 'This week';

  @override
  String get businessReportDate_month => 'This month';

  @override
  String get businessReportDate_previousMonth => 'Last month';

  @override
  String get businessReportDate_year => 'This year';

  @override
  String get businessReportDate_custom => 'Custom range';

  @override
  String get businessReportDate_asOf => 'Choose position date';

  @override
  String get businessReportState_empty => 'No records';

  @override
  String get businessReportState_partial => 'Partial coverage';

  @override
  String get businessReportState_unknown => 'Unknown';

  @override
  String get businessReportState_recorded => 'Recorded';

  @override
  String get businessReportKnownMovement => 'Recorded change';

  @override
  String get businessReportOpening => 'Opening balance';

  @override
  String get businessReportClosing => 'Closing balance';

  @override
  String get businessReportIncrease => 'Increases';

  @override
  String get businessReportDecrease => 'Decreases';

  @override
  String get businessReportCount => 'Record count';

  @override
  String get businessReportSource => 'Source';

  @override
  String get businessReportRelated => 'Original or correction reference';

  @override
  String get businessReportFilters => 'Filters';

  @override
  String get businessReportClear => 'Reset filters';

  @override
  String get businessReportAll => 'All';

  @override
  String get businessReportType => 'Type';

  @override
  String get businessReportStatus => 'Status';

  @override
  String get businessReportAccount => 'Account';

  @override
  String get businessReportCategory => 'Category';

  @override
  String get businessReportMore => 'Load more';

  @override
  String get businessReportSourceOpen => 'Open source';

  @override
  String get businessReportExportPdf => 'Export PDF';

  @override
  String get businessReportExportCsv => 'Export CSV';

  @override
  String get businessReportSaveFile => 'Save report';

  @override
  String get businessReportExportFailed =>
      'The report could not be exported. Refresh and try again.';

  @override
  String get businessReportOpeningAdjustment => 'Opening adjustment';

  @override
  String get businessReportMetric_operationalSales => 'Net operational sales';

  @override
  String get businessReportMetric_sales => 'Recorded net sales';

  @override
  String get businessReportMetric_knownSales => 'Sales with known COGS';

  @override
  String get businessReportMetric_unknownSales => 'Sales with unknown COGS';

  @override
  String get businessReportMetric_cost => 'Recorded COGS';

  @override
  String get businessReportMetric_writeDown => 'Returned inventory loss';

  @override
  String get businessReportMetric_gross => 'Gross Profit';

  @override
  String get businessReportPartialGross => 'Partial Gross Profit';

  @override
  String get businessReportMetric_administration =>
      'Administration charge income';

  @override
  String get businessReportMetric_income => 'Other operating income';

  @override
  String get businessReportMetric_expense => 'Operating expenses';

  @override
  String get businessReportMetric_fee => 'Actual provider fees';

  @override
  String get businessReportMetric_result =>
      'Business Result After Recorded Costs';

  @override
  String get businessReportMetric_funds => 'Recorded available funds';

  @override
  String get businessReportMetric_operating => 'Operating cash flow';

  @override
  String get businessReportMetric_investing => 'Investing cash flow';

  @override
  String get businessReportMetric_financing => 'Financing cash flow';

  @override
  String get businessReportMetric_transfer => 'Internal transfers';

  @override
  String get businessReportMetric_boundaryTransfer =>
      'Transfers across the available funds boundary';

  @override
  String get businessReportMetric_adjustment => 'Other funds adjustments';

  @override
  String get businessReportMetric_netMovement => 'Net change in funds';

  @override
  String get businessReportMetric_receivable => 'Customer receivables';

  @override
  String get businessReportMetric_supplierPayable => 'Supplier bills';

  @override
  String get businessReportMetric_pending => 'Funds awaiting settlement';

  @override
  String get businessReportMetric_supplierCredit => 'Recorded supplier credits';

  @override
  String get businessReportMetric_loan => 'Recorded loan principal';

  @override
  String get businessReportMetric_refundPayable =>
      'Recorded refund obligations';

  @override
  String get businessReportMetric_providerClearing =>
      'Recorded provider fee clearing';

  @override
  String get businessReportMetric_businessAsset =>
      'Recorded business asset acquisitions';

  @override
  String get businessReportMetric_tax => 'Recorded tax collected';

  @override
  String get businessReportMetric_inventory => 'Recorded inventory value';

  @override
  String get businessReportMetric_unassigned => 'Unassigned movements';

  @override
  String get businessReportMetric_recordedResources =>
      'Recorded resources subtotal';

  @override
  String get businessReportMetric_recordedObligations =>
      'Recorded obligations subtotal';

  @override
  String get businessReportMetric_recordedPosition =>
      'Net Position Based on Records';

  @override
  String get businessReportMetric_supportedDifference =>
      'Supported principal difference';

  @override
  String get businessReportMetric_unsupportedGross =>
      'Unsupported external gross';

  @override
  String get businessReportMetric_observed => 'Reconciliation observations';

  @override
  String get m511Units => 'Multiple units';

  @override
  String get m511UnitsHelp =>
      'Set purchase and sale units per product. Stock is counted in the base unit.';

  @override
  String get m511UnitFilter => 'Unit name or alias';

  @override
  String get m511PriceFilter => 'Filter by normal price of this unit';

  @override
  String get m511UnitsDisabled =>
      'Multiple units are disabled in store settings.';

  @override
  String get m511UnitInvalid =>
      'Enter a unit name, a positive whole conversion factor and at least one use.';

  @override
  String get m511UnitDuplicate =>
      'Give active units distinct names, such as Case 20 and Case 24.';

  @override
  String get m511BaseUnit => 'Base unit';

  @override
  String get m511AddUnit => 'Add unit';

  @override
  String get m511AddCount => 'Add counting unit';

  @override
  String get m511ApplyUnits => 'Apply units to selected candidates';

  @override
  String get m511EditUnit => 'Edit unit';

  @override
  String get m511UnitName => 'Unit name';

  @override
  String get m511UnitAlias => 'Unit alias';

  @override
  String get m511Factor => 'Base units per unit';

  @override
  String get m511UnitPrice => 'Special selling price per unit';

  @override
  String get m511PurchaseUnit => 'Use for purchases';

  @override
  String get m511SaleUnit => 'Use for sales';

  @override
  String get m511ActiveUnit => 'Active';

  @override
  String get m511InactiveUnit => 'Inactive';

  @override
  String get m511UnitUnavailable =>
      'This unit is inactive or unavailable for this operation.';

  @override
  String get m511UnitChanged =>
      'The unit changed. Review the current unit, quantity and price before saving.';

  @override
  String get m572Province => 'Province';

  @override
  String get m572Regency => 'Regency or city';

  @override
  String get m572District => 'District';

  @override
  String get m572Village => 'Village or urban village';

  @override
  String get m572PostalCode => 'Postal code';

  @override
  String get m572AddressDetail => 'Address details';

  @override
  String get m572SelectProvinceFirst => 'Select a province first';

  @override
  String get m572SelectRegencyFirst => 'Select a regency or city first';

  @override
  String get m572SelectDistrictFirst => 'Select a district first';

  @override
  String get m572SearchRegion => 'Search regions';

  @override
  String get m572ClearRegion => 'Clear region selection';

  @override
  String get m572NoRegionResults => 'No matching regions';

  @override
  String get m572ChoosePostalDistrict =>
      'Choose a district for this postal code';

  @override
  String get m572ChoosePostalCode => 'Choose the matching postal code';

  @override
  String get m572PostalMissing =>
      'This postal code is missing from the reference. Check it or continue with a manual address.';

  @override
  String get m572VillagePostalMissing =>
      'The reference has no postal code for this village. You can enter one manually.';

  @override
  String get m572PostalConflict =>
      'The postal code and village do not match. Review the address selections.';

  @override
  String get m572PostalChanged =>
      'The postal code was updated to match the selected village.';

  @override
  String get m572AddressUnavailable =>
      'The regional reference could not be opened. You can enter the address manually.';

  @override
  String get m572AddressManualHelp =>
      'Enter the address here if the region is missing. Postal code suggestions come from a community reference.';

  @override
  String get m572PostalIncomplete =>
      'Enter a five-digit postal code or leave it blank.';

  @override
  String get m572AddressInvalid =>
      'Review the address details and region selections.';

  @override
  String get m572PinKeypadHint => 'Use the on-screen PIN keypad';

  @override
  String get m572PinDeleteDigit => 'Delete one digit';

  @override
  String get m572SafeBackupCode => 'Safe Backup recovery code';

  @override
  String get m572BackupCodeInvalid =>
      'Enter a valid Safe Backup recovery code.';

  @override
  String get archiveCannotBeValidated =>
      'Could not restore the archive. Check the backup file or recovery code and try again.';

  @override
  String get m572LoadSelectedArchive => 'Open selected archive';

  @override
  String get m572PreviewRestore => 'Preview restore';

  @override
  String get m572SetupNew => 'Create a New Store';

  @override
  String get m572SetupNewHelp => 'Start bookkeeping and checkout from scratch.';

  @override
  String get m572SetupExisting => 'Continue an Existing Store';

  @override
  String get m572SetupExistingHelp => 'Restore data from a previous backup.';

  @override
  String get m572SetupRestoreSource => 'Choose a backup source';

  @override
  String get m572SetupRestoreUnavailable =>
      'Restore during setup is available on Android and Web.';

  @override
  String get m572SetupChooseMode => 'Choose an operating mode';

  @override
  String get m572SetupSaved => 'Progress saved';

  @override
  String get m572SetupUnset => 'Not set';

  @override
  String get m572SetupOn => 'On';

  @override
  String get m572SetupOff => 'Off';

  @override
  String get m572SetupPinReady => 'Owner PIN is set up.';

  @override
  String get m572SetupBothPinsReady => 'Owner and Warehouse PINs are set up.';

  @override
  String get m572SetupPinDeferred =>
      'No Owner PIN. You can set one up later in Management.';

  @override
  String get m572SetupPrinterOpened => 'Printer settings opened.';

  @override
  String get m572ModeCompare => 'Compare operating modes';

  @override
  String get m5164ModePdfNoViewer =>
      'No PDF viewer is available. You can save a local copy of the comparison.';

  @override
  String get m5164ModePdfSave => 'Save PDF';

  @override
  String get m5164ModePdfSaved => 'Comparison PDF saved.';

  @override
  String get m5164ModePdfUnavailable =>
      'Could not open or save the comparison PDF. Try again.';

  @override
  String get m572ModeWebsite => 'Learn more on the SkyBee website';

  @override
  String get m572ModeWebsitePending =>
      'The website link is unavailable in this version.';

  @override
  String get m572ModeSimpleExample =>
      'For stores getting started with checkout and basic bookkeeping.';

  @override
  String get m572ModeGrowingExample =>
      'For stores with a broader catalog that track selected stock.';

  @override
  String get m572ModeAdvancedExample =>
      'For stores that track all stock and separate warehouse duties.';

  @override
  String get m572ModeCustomExample =>
      'For stores that want to choose which features to use.';

  @override
  String get m572ModeChanging =>
      'Change modes under Store settings → Catalog, Stock & Features → Operating modes. Review the impact before applying. Products, balances, and transaction history are retained.';

  @override
  String get m572PrimaryShortcutHelp =>
      'These options control shortcuts on the main Cashier screen. The receivables list and Sales Returns are always in More. Credit payments are configured separately.';

  @override
  String get m572PrinterUnregistered => 'No printer registered';

  @override
  String get m572PrinterUnselected => 'Printer registered, none selected';

  @override
  String get m572PrinterUnknown =>
      'Printer connection status could not be confirmed';

  @override
  String get m572FavoritesEmpty => 'No favorite products yet';

  @override
  String get m572FavoritesEmptyHelp =>
      'Start making sales. Frequently sold products will appear here automatically.';

  @override
  String get m572FavoritesUnavailable =>
      'Favorite products are currently unavailable for sale';

  @override
  String get m572FavoritesFailed => 'Could not load favorite products';

  @override
  String get m572ModePolicies => 'Features and policies';

  @override
  String get m572ModeCreditShortcut =>
      'Receivables shortcut on the main Cashier screen';

  @override
  String get m572ModeReturnsShortcut =>
      'Sales Returns shortcut on the main Cashier screen';

  @override
  String get m572OwnerRecoveryTitle => 'PIN Recovery Code';

  @override
  String get m572OwnerRecoveryDocument =>
      'SkyBee POS — Access Recovery Information';

  @override
  String get m572OwnerRecoveryDate => 'Created';

  @override
  String get m572OwnerRecoveryInstructions => 'Recovery instructions';

  @override
  String get m572OwnerRecoveryImportant => 'Important';

  @override
  String get m572OwnerRecoveryPurpose =>
      'Use this recovery code to regain Owner access if you forget your SkyBee POS security PIN.';

  @override
  String get m572OwnerRecoverySteps =>
      '1. Open SkyBee POS.\n2. On the PIN authentication screen, select Forgot PIN.\n3. Enter the saved recovery code.\n4. Create a new PIN.';

  @override
  String get m572OwnerRecoverySafety =>
      'Keep the recovery sheet somewhere safe.\nDo not forward this email to anyone.\nThe PIN recovery code differs from the Secure Backup recovery code.\nSkyBee developers will never ask for your recovery code.';

  @override
  String get m572OwnerRecoveryWarning =>
      'Anyone with this code can recover Owner access. Continue only to a location or recipient you trust.';

  @override
  String get m572OwnerRecoveryPrivate =>
      'Confidential · keep this sheet somewhere safe.';

  @override
  String get m572OwnerRecoveryCopy => 'Copy';

  @override
  String get m572OwnerRecoveryShare => 'Share';

  @override
  String get m572OwnerRecoveryPrint => 'Print';

  @override
  String get m572OwnerRecoveryEmail => 'Email';

  @override
  String get m572OwnerRecoveryDownload => 'Download PDF';

  @override
  String get m572OwnerRecoverySavePdf => 'Save PDF to the selected location';

  @override
  String get m572OwnerRecoveryWebShare =>
      'When sharing is unavailable in this browser, download the PDF and share it yourself.';

  @override
  String get m572OwnerRecoveryCopied => 'Code copied to the clipboard.';

  @override
  String get m572OwnerRecoveryClipboardNotice =>
      'Clear the clipboard copy and its history after use.';

  @override
  String get m572OwnerRecoveryEmailNotice =>
      'SkyBee opens an email draft. Download the PDF and select the file to attach. Check the recipient before sending.';

  @override
  String get m572OwnerRecoveryEmailAttachment =>
      'The recovery code is in the recovery sheet you choose to attach.';

  @override
  String get m572OwnerRecoveryEmailClose =>
      'This email was prepared at the user\'s request through SkyBee POS.';

  @override
  String get m572OwnerRecoveryUnavailable =>
      'This device or browser could not open that action. Use Download PDF if available.';

  @override
  String get m572OwnerRecoveryFileWarning =>
      'The PDF and system preview contain the code. Control access and delete copies when you no longer need them.';

  @override
  String get m572ReceiptContent => 'Receipt content';

  @override
  String get m572ReceiptShowAddress => 'Show store address';

  @override
  String get m572ReceiptShowPostal => 'Include postal code';

  @override
  String get m572ReceiptShowContact => 'Show store phone number';

  @override
  String get m572ReceiptShowFooter => 'Show receipt footer';

  @override
  String get m572ReceiptLivePreview => 'Live receipt content preview';

  @override
  String get m572ReceiptLegacyAddress =>
      'This address was saved as free text. Any postal code in that text stays on the receipt to preserve the original address.';

  @override
  String get m572ReceiptExampleNumber => 'SAMPLE RECEIPT';

  @override
  String get m572ReceiptExampleItem => 'Sample item';

  @override
  String get m572ReceiptContentChanged =>
      'Receipt content settings have changed. Reopen this page to load the latest settings.';

  @override
  String get m572ReceiptContentUnavailable =>
      'Receipt content settings are unavailable for this store schema.';

  @override
  String get m572DeferPinHelp =>
      'You can set up your PIN now or later in Management Security.';

  @override
  String get m571Feedback => 'Sound & vibration';

  @override
  String get m571OperationSound => 'Operational sound';

  @override
  String get m571Vibration => 'Vibration';

  @override
  String get m571RequireMember => 'Require a linked member';

  @override
  String get m571ReceivablesShortcut => 'Receivables list shortcut';

  @override
  String get m571CreditOption => 'Entirely on credit';

  @override
  String get m571MemberLocked => 'The store requires a member for every sale.';

  @override
  String get m571CashRecording => 'Cash recording';

  @override
  String get m571CashLocked =>
      'A current or scheduled cash audit requires this shortcut.';

  @override
  String get m571SelectMember => 'Select a member or prepare a new member.';

  @override
  String get m571MemberPrepared =>
      'New member prepared. The profile is saved when the sale succeeds.';

  @override
  String get m571ChangeMember => 'Change member';

  @override
  String get m571CreateMember => 'Create new member';

  @override
  String get m571PrepareMember => 'Use new member';

  @override
  String get m571RetainedQris =>
      'QRIS is confirmed for this draft. Clear the confirmation to change the method or amount.';

  @override
  String get m571TotalCredit => 'Total credit recorded';

  @override
  String get m571TotalRepayments => 'Total repayments';

  @override
  String get m571CreditReturns => 'Credit reductions from returns';

  @override
  String get m571CreditVoids => 'Credit sale reversals';

  @override
  String get m571CreditCorrections => 'Repayment corrections';

  @override
  String get m571PayCredit => 'Repay credit';

  @override
  String get m571CreditEvent => 'Credit recorded';

  @override
  String get managementAccess => 'Management access';

  @override
  String get addressOptional => 'Address (optional)';

  @override
  String get correctionReason => 'Correction reason';

  @override
  String get archive => 'Archive';

  @override
  String get archiveProduct => 'Archive product?';

  @override
  String get archiveRecord => 'Archive record?';

  @override
  String get products => 'Products';

  @override
  String get receiveStock => 'Receive stock';

  @override
  String get stockCannotBeSoldFromItsExpiry =>
      'Stock cannot be sold from its expiry date in the store time zone. Enable tracking to record dates; undated stock is marked as unrecorded.';

  @override
  String get barcodeOptional => 'Barcode (optional)';

  @override
  String get cancel => 'Cancel';

  @override
  String get reverseLatestReceipt => 'Reverse latest receipt';

  @override
  String get pay => 'Pay';

  @override
  String get noProductsYet => 'No products yet.';

  @override
  String get warehouseNoArchivedProducts => 'No archived products.';

  @override
  String get warehouseStockUntracked => 'Stock is not tracked';

  @override
  String get noRecordsYet => 'No records yet.';

  @override
  String get saleHistoryFilteredEmpty => 'No transactions match these filters.';

  @override
  String get memberHistoryPeriodEmpty => 'No member activity in this period.';

  @override
  String get financeJournalFilteredEmpty =>
      'No journal entries match these filters.';

  @override
  String get payrollAdvanceMissing =>
      'This employee advance could not be found.';

  @override
  String get goBack => 'Go back';

  @override
  String get backupSimpleFileAccess =>
      'Anyone with a new Simple Backup file can open its store data.';

  @override
  String get salePaymentUndoNotice =>
      'Cancelling the payment reverses its records and updates the outstanding balance. The original payment remains in history.';

  @override
  String get supplierInvoiceVoidNotice =>
      'This invoice will be cancelled and removed from the outstanding balance. The original invoice stays in history.';

  @override
  String get supplierPaymentUndoNotice =>
      'This reversal corrects the payment and updates the outstanding invoice balance. The original payment stays in history.';

  @override
  String get payrollCancelDraftAction => 'Cancel draft payslip';

  @override
  String get payrollReversePaymentAction => 'Reverse wage payment';

  @override
  String get payrollCancelDraftNotice =>
      'This draft will be cancelled. Its history will be kept.';

  @override
  String get payrollReverseNotice =>
      'SkyBee records the reversal and keeps the original in history.';

  @override
  String get resetDeviceScopeHelp =>
      'Deleting the store does not change Google accounts, device biometrics, or other apps.';

  @override
  String get resetDeviceScopeTitle => 'What stays on this device';

  @override
  String get noHistoryYet => 'No history yet.';

  @override
  String get uncategorized => 'Uncategorized';

  @override
  String get createAPinForInventoryAndSettings =>
      'Create a PIN for inventory and settings. Keep the recovery code outside this device.';

  @override
  String get createManagementPin => 'Create management PIN';

  @override
  String get generateCode => 'Generate code';

  @override
  String get openManagement => 'Open management';

  @override
  String get searchOrAddCategory => 'Search or add category';

  @override
  String get searchOrAddSupplier => 'Search or add supplier';

  @override
  String get searchProducts => 'Search products';

  @override
  String get searchNamePrefix => 'Search name prefix';

  @override
  String get searchProductNamePrefix => 'Search product name prefix';

  @override
  String get writeThisCodeDownAndStoreIt =>
      'Write this code down and store it outside this device. It is shown only once. If both PIN and code are lost, management access requires a valid recovery procedure.';

  @override
  String get recordDamagedOrExpiredStock => 'Record damaged or expired stock';

  @override
  String get tryAgain => 'Try again';

  @override
  String get shoppingList => 'Shopping list';

  @override
  String get productDetails => 'Product details';

  @override
  String get inventory => 'Inventory';

  @override
  String get useRecoveryCode => 'Use recovery code';

  @override
  String get price => 'Price';

  @override
  String get purchasePriceWhenStockIsEmpty =>
      'Purchase price when stock is empty';

  @override
  String get purchasePricePerUnit => 'Purchase price per pcs';

  @override
  String get priceSaved => 'Price saved.';

  @override
  String get sellingPrice => 'Selling price';

  @override
  String get debts => 'Debts';

  @override
  String get initialQuantity => 'Initial quantity';

  @override
  String get currentPhysicalQuantity => 'Current physical quantity';

  @override
  String get unitQuantity => 'Unit quantity';

  @override
  String get cashier => 'Cashier';

  @override
  String get checkoutReceivablesReportsPrintingAndBackupsWill =>
      'Checkout, receivables, reports, printing and backups will be added in later stages.';

  @override
  String get categories => 'Categories';

  @override
  String get categoryOptional => 'Category (optional)';

  @override
  String get savedCategory => 'Saved category';

  @override
  String get expiryYyyyMmDdOptional => 'Expiry yyyy-MM-dd (optional)';

  @override
  String get manage => 'Manage';

  @override
  String get typeANamePrefixThenSelect => 'Type a name prefix, then select';

  @override
  String get recoveryCode => 'Recovery code';

  @override
  String get storeCodeAutomaticIfEmpty => 'Store code (automatic if empty)';

  @override
  String get codeBarcodeAndCategory => 'Code, barcode and category';

  @override
  String get confirmNewPin => 'Confirm new PIN';

  @override
  String get correctLatestReceipt => 'Correct latest receipt';

  @override
  String get clearSelection => 'Clear selection';

  @override
  String get lock => 'Lock';

  @override
  String get continueAction => 'Continue';

  @override
  String get enterAValidAmountQuantityAndYyyy =>
      'Enter a valid amount, quantity and yyyy-MM-dd date.';

  @override
  String get forgotPinOrChangeRecoveryCode =>
      'Forgot PIN or change recovery code';

  @override
  String get enterPinAgain => 'Enter PIN again';

  @override
  String get checking => 'Checking…';

  @override
  String get expiringSoon => 'Expiring soon';

  @override
  String get preparingStorage => 'Preparing storage…';

  @override
  String get saving => 'Saving…';

  @override
  String get loadMore => 'Load more';

  @override
  String get reload => 'Reload';

  @override
  String get reloadDetails => 'Reload details';

  @override
  String get name => 'Name';

  @override
  String get productName => 'Product name';

  @override
  String get searchAliasesSeparatedByCommas =>
      'Search aliases, separated by commas';

  @override
  String get storeName => 'Store name';

  @override
  String get nameCodeOrBarcode => 'Name, code or barcode';

  @override
  String get contactNumberOptional => 'Contact number (optional)';

  @override
  String get operationFailedTryAgainOrCheckDevice =>
      'Operation failed. Try again or check device storage.';

  @override
  String get pin => 'PIN';

  @override
  String get newPin => 'New PIN';

  @override
  String get theFourDigitPinRestrictsAccessWithin =>
      'The four-digit PIN restricts access within the app; it does not encrypt the database or device. Keep the recovery code private.';

  @override
  String get oldPin => 'Old PIN';

  @override
  String get trackExpiry => 'Track expiry';

  @override
  String get cashierSearchCartAndPaymentsAreNot =>
      'Cashier search, cart and payments are not available yet. Open inventory using Manage.';

  @override
  String get nextReceipts => 'Next receipts';

  @override
  String get aReceiptCanBeReversedOnlyIf =>
      'A receipt can be reversed only if no subsequent stock movement depends on it. Original records are retained.';

  @override
  String get settingsSaved => 'Settings saved.';

  @override
  String get storeSettings => 'Store settings';

  @override
  String get management => 'Management';

  @override
  String get cannotOpenManagementTryAgain =>
      'Cannot open management. Try again.';

  @override
  String get managementLocked => 'Management locked';

  @override
  String get removeStock => 'Remove stock';

  @override
  String get storeSchemaLineageMismatch =>
      'This database uses an incompatible SkyBee schema. The existing store data was kept.';

  @override
  String get cannotOpenStorage => 'Cannot open storage.';

  @override
  String get standaloneRecoveryVerification =>
      'The backup is ready. Waiting for the recovery copy to be verified.';

  @override
  String get cannotOpenStorageTryAgainOrCheck =>
      'Cannot open storage. Try again or check free device space.';

  @override
  String get localStorageReady => 'Local storage ready.';

  @override
  String get checkQuantityAmountAndDateUseWhole =>
      'Check quantity, amount and date. Use whole units and a valid yyyy-MM-dd date.';

  @override
  String get stockAndExpiryWarnings => 'Stock and expiry warnings';

  @override
  String get lowStockWarning => 'Low stock warning';

  @override
  String get selectCategory => 'Select category';

  @override
  String get selectSupplier => 'Select supplier';

  @override
  String get restore => 'Restore';

  @override
  String get restoreProduct => 'Restore product?';

  @override
  String get restoreRecord => 'Restore record?';

  @override
  String get productHistory => 'Product history';

  @override
  String get stockAndPriceHistory => 'Stock and price history';

  @override
  String get sessionLocked => 'Session locked';

  @override
  String get save => 'Save';

  @override
  String get saveProduct => 'Save product';

  @override
  String get saveRecoveryCode => 'Save recovery code';

  @override
  String get saveSettings => 'Save settings';

  @override
  String get productStatusUpdated => 'Product status updated.';

  @override
  String get stock => 'Stock';

  @override
  String get initialStockAndPurchasePrice => 'Initial stock and purchase price';

  @override
  String get initialStock => 'Initial stock';

  @override
  String get minimumStock => 'Minimum stock';

  @override
  String get stockCount => 'Stock count';

  @override
  String get stockByReceipt => 'Stock by receipt';

  @override
  String get lowStock => 'Low stock';

  @override
  String get iHaveSavedIt => 'I have saved it';

  @override
  String get suppliers => 'Suppliers';

  @override
  String get supplierOptional => 'Supplier (optional)';

  @override
  String get addProduct => 'Add product';

  @override
  String get showPin => 'Show PIN';

  @override
  String get showArchived => 'Show archived';

  @override
  String get dateNotRecorded => 'Date not recorded';

  @override
  String get someStockHasNoRecordedExpiryDate =>
      'Some stock has no recorded expiry date.';

  @override
  String get expiryDateYyyyMmDdOptional => 'Expiry date yyyy-MM-dd (optional)';

  @override
  String get noSupplier => 'No supplier';

  @override
  String get cannotUndo => 'Cannot undo.';

  @override
  String get myStore => 'My store';

  @override
  String get total => 'Total';

  @override
  String get close => 'Close';

  @override
  String get closeThisDialogAndEnterYourPin =>
      'Close this dialog and enter your PIN again.';

  @override
  String get changePinOrRecovery => 'Change PIN or recovery';

  @override
  String get changePinOrRenewRecoveryCode =>
      'Change PIN or renew recovery code';

  @override
  String get editProduct => 'Edit product';

  @override
  String get editRecord => 'Edit record';

  @override
  String get receiptFooterOptional => 'Receipt footer (optional)';

  @override
  String get undo => 'Undo';

  @override
  String get whatsappOrPhoneOptional => 'WhatsApp or phone (optional)';

  @override
  String get storeTimeZoneEGAsiaJakarta => 'Store time zone, e.g. Asia/Jakarta';

  @override
  String get productNotFound => 'Product not found.';

  @override
  String get productIsArchivedRestoreItFirst =>
      'Product is archived. Restore it first.';

  @override
  String get categoryOrSupplierUnavailableSelectAgain =>
      'Category or supplier unavailable. Select again.';

  @override
  String get productNameIsRequired => 'Product name is required.';

  @override
  String get codeOrBarcodeBelongsToAnArchived =>
      'Code or barcode belongs to an archived product. Restore it or use a different code.';

  @override
  String get codeOrBarcodeIsAlreadyUsedBy =>
      'Code or barcode is already used by another product.';

  @override
  String get purchasePriceIsRequiredForInitialStock =>
      'Purchase price is required for initial stock.';

  @override
  String get datedStockRemainsHandleItBeforeDisabling =>
      'Dated stock remains. Handle it before disabling expiry tracking.';

  @override
  String get productChangedReloadBeforeSaving =>
      'Product changed. Reload before saving.';

  @override
  String get productChangedReloadFirst => 'Product changed. Reload first.';

  @override
  String get cannotUndoTheTimeLimitPassedOr =>
      'Cannot undo: the time limit passed or another change occurred.';

  @override
  String get stockRemainsArchivingIsRefused =>
      'Stock remains. Archiving is refused.';

  @override
  String get invalidOperationIdentifier => 'Invalid operation identifier.';

  @override
  String get operationIdentifierAlreadyUsedForDifferentData =>
      'Operation identifier already used for different data.';

  @override
  String get enableExpiryTrackingBeforeRecordingDates =>
      'Enable expiry tracking before recording dates.';

  @override
  String get stockChangedRetryWithCurrentData =>
      'Stock changed. Retry with current data.';

  @override
  String get correctionReasonIsRequired => 'Correction reason is required.';

  @override
  String get receiptCannotBeReversedThroughThisFlow =>
      'Receipt cannot be reversed through this flow.';

  @override
  String get receiptAlreadyReversed => 'Receipt already reversed.';

  @override
  String get stockCountReasonIsRequired => 'Stock count reason is required.';

  @override
  String get physicalQuantityAlreadyMatchesTheRecord =>
      'Physical quantity already matches the record.';

  @override
  String get purchasePriceIsRequiredWhenAddingTo =>
      'Purchase price is required when adding to empty stock.';

  @override
  String get stockRemovalReasonIsRequired =>
      'Stock removal reason is required.';

  @override
  String get insufficientBatchQuantity => 'Insufficient batch quantity.';

  @override
  String get batchListChangedReload => 'Batch list changed. Reload.';

  @override
  String get nameIsRequired => 'Name is required.';

  @override
  String get recordUnavailableReload => 'Record unavailable. Reload.';

  @override
  String get recordNotFound => 'Record not found.';

  @override
  String get historyFilterChangedReload => 'History filter changed. Reload.';

  @override
  String get filterChangedReloadList => 'Filter changed. Reload list.';

  @override
  String get managementSessionLockedEnterPinAgain =>
      'Management session locked. Enter PIN again.';

  @override
  String get pinMustContainFourDigits => 'PIN must contain four digits.';

  @override
  String get pinConfirmationDoesNotMatch => 'PIN confirmation does not match.';

  @override
  String get storeNameIsRequired => 'Store name is required.';

  @override
  String get createAManagementPinFirst => 'Create a management PIN first.';

  @override
  String get unsupportedPinConfiguration => 'Unsupported PIN configuration.';

  @override
  String get pinOrRecoveryCodeDoesNotMatch =>
      'PIN or recovery code does not match.';

  @override
  String get sessionLockedEnterPinAgain => 'Session locked. Enter PIN again.';

  @override
  String get pinChangeIsInProgress => 'PIN change is in progress.';

  @override
  String get unknownTimeZoneExampleAsiaJakarta =>
      'Unknown time zone. Example: Asia/Jakarta.';

  @override
  String get priceChange => 'Price change';

  @override
  String get undoPrice => 'Undo price';

  @override
  String get language => 'Language';

  @override
  String get operationFailed =>
      'Operation failed. Try again or check device storage.';

  @override
  String get currencyConversionRequired =>
      'Currency cannot be changed because financial data already exists. A dedicated migration or conversion is required.';

  @override
  String get currency => 'Currency';

  @override
  String get currencyMismatch =>
      'Amount currency differs from the store currency.';

  @override
  String get currencyScaleHelp =>
      'IDR uses whole rupiah. USD, MYR and EUR use two decimals. Language does not change currency.';

  @override
  String get rupiahCurrency => 'IDR · Indonesian rupiah';

  @override
  String get dollarCurrency => 'USD · US dollar';

  @override
  String get ringgitCurrency => 'MYR · Malaysian ringgit';

  @override
  String get euroCurrency => 'EUR · Euro';

  @override
  String retryAfterSeconds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seconds',
      one: '1 second',
    );
    return 'Try again in $_temp0.';
  }

  @override
  String expiredUnits(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count expired units',
      one: '1 expired unit',
    );
    return '$_temp0';
  }

  @override
  String stockSummary(int physical, int saleable, int expired) {
    return 'Physical stock $physical • Saleable $saleable • Expired $expired';
  }

  @override
  String productSummary(String price, int physical, int saleable) {
    return '$price • Stock $physical • Saleable $saleable';
  }

  @override
  String sellingPriceAmount(String amount) {
    return 'Selling price $amount';
  }

  @override
  String averageCostAmount(String amount) {
    return 'Average purchase price $amount';
  }

  @override
  String storeCodeValue(String code) {
    return 'Code $code';
  }

  @override
  String barcodeValue(String code) {
    return 'Barcode $code';
  }

  @override
  String batchUnits(int count, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count units',
      one: '1 unit',
    );
    return '$_temp0 • $date';
  }

  @override
  String stockChange(int count, String amount) {
    return '$count units • $amount';
  }

  @override
  String get stockRemainsHandleBeforeArchive =>
      'Stock remains. Record removal or a stock count before archiving.';

  @override
  String get stockDependencyBlocksReversal =>
      'Subsequent stock movements exist. Use a stock count or the appropriate removal.';

  @override
  String get batchReconciliationRequired =>
      'Batch stock does not match. Check the records.';

  @override
  String get categoryStillUsed =>
      'Category still in use. Move products to another category first.';

  @override
  String get pinAlreadyConfigured =>
      'PIN already configured. Use PIN change or recovery code.';

  @override
  String get listLoadFailed => 'Cannot load list. Try again.';

  @override
  String get loading => 'Loading…';

  @override
  String get addCategory => 'Add category';

  @override
  String get addSupplier => 'Add supplier';

  @override
  String get insufficientStock => 'Insufficient stock quantity.';

  @override
  String get insufficientSaleableStock => 'Insufficient saleable stock.';

  @override
  String get indonesianLanguage => 'ID · Bahasa Indonesia';

  @override
  String get englishLanguage => 'EN · English';

  @override
  String get m3DraftUnavailable =>
      'The basket draft is unavailable or already completed.';

  @override
  String get m3DraftChanged =>
      'The basket changed. Review it before continuing.';

  @override
  String get m3UndoExpired =>
      'Cannot undo: the time limit passed or the basket changed.';

  @override
  String get m3SaleUnavailable => 'The sale is unavailable.';

  @override
  String get m3AttemptChanged =>
      'This attempt is already saved with different details. Open the saved result.';

  @override
  String get m3AmbiguousCode =>
      'This code matches more than one product. Choose a search result.';

  @override
  String get checkoutBeforeCashRounding => 'Totals before cash rounding';

  @override
  String get checkoutPreviousTotal => 'Previous total';

  @override
  String get checkoutUpdatedTotal => 'New total';

  @override
  String get checkoutPriceDifference => 'Difference';

  @override
  String get checkoutReviewReceivedPayment =>
      'Reconcile the amount actually received against the new total before completing the sale.';

  @override
  String get returnDebtBefore => 'Outstanding debt before return';

  @override
  String get returnDebtAfter => 'Outstanding debt after return';

  @override
  String get returnRefundAfterSave => 'Refund owed after saving';

  @override
  String get checkoutWaitingDatabase => 'Waiting for another task to finish…';

  @override
  String get checkoutSavingTender => 'Saving payment input…';

  @override
  String get checkoutPreparingBasket => 'Preparing basket for payment…';

  @override
  String get checkoutValidating => 'Checking basket and payment…';

  @override
  String get checkoutSaving => 'Saving sale…';

  @override
  String get checkoutCheckingResult => 'Checking the original sale…';

  @override
  String get checkoutCheckResult => 'Check sale status';

  @override
  String get checkoutResultUnknown =>
      'Sale status is unclear. Check the original sale before taking another payment.';

  @override
  String get checkoutExternalEntered => 'Entered noncash payment';

  @override
  String get checkoutExternalExcess => 'Amount above the bill';

  @override
  String get checkoutExternalDiscrepancy =>
      'Reconcile the extra amount before saving. SkyBee has not refunded it. Enter the amount actually applied to this sale.';

  @override
  String get checkoutNotRecorded =>
      'No sale was saved. Verify any money already received before continuing with this basket.';

  @override
  String get m3OperationFailed =>
      'The operation failed. Try again; your basket remains saved.';

  @override
  String get m3SearchFailed => 'Search failed. Try typing again.';

  @override
  String get m3StockChanged => 'Stock changed. Review the basket.';

  @override
  String get m3EmptyCart => 'Add products before paying.';

  @override
  String get m3InvalidPayment =>
      'Check the payment amount. A partial payment must be above zero and below the total.';

  @override
  String get m3PricesChanged => 'Product prices changed.';

  @override
  String get m3CustomerUnavailable =>
      'The customer is unavailable. Select again.';

  @override
  String get m3CustomerRequired =>
      'A customer name is required to record debt.';

  @override
  String get m3SaleMovement => 'Sale';

  @override
  String get m3PaymentTooLarge => 'Payment cannot exceed the outstanding debt.';

  @override
  String get m3PaymentPlanChanged =>
      'Debt changed since the preview. Review a new payment allocation.';

  @override
  String get m3RecoveredSale =>
      'Saved sale recovered. This basket is already completed.';

  @override
  String get m3SaleSaved => 'Sale saved.';

  @override
  String get m3ReceiptNumber => 'Sale number';

  @override
  String get m3Customer => 'Customer';

  @override
  String get m3Paid => 'Recorded payment';

  @override
  String get m3RemainingDebt => 'Outstanding debt';

  @override
  String get m3PrintingLater =>
      'Sale saved. Receipt printing is not available yet.';

  @override
  String get m3NextSale => 'Next basket';

  @override
  String get m3PaidFull => 'Paid in full';

  @override
  String get m3PartialDebt => 'Partly on credit';

  @override
  String get m3AllDebt => 'Entirely on credit';

  @override
  String get m3PaidExplanation =>
      'Payment is recorded for the total. Handle physical money in the store.';

  @override
  String get m3PaidAmount => 'Amount paid';

  @override
  String get m3CustomerName => 'Customer name';

  @override
  String get m3PhoneOptional => 'Customer phone (optional)';

  @override
  String get m3SelectedCustomer => 'The selected customer will be used.';

  @override
  String get m3ChooseCustomer => 'Select an existing customer if appropriate.';

  @override
  String get m3NoPhone => 'No phone recorded';

  @override
  String get m3CreateSeparateCustomer =>
      'Create a new customer, even with the same name';

  @override
  String get m3ConfirmSale => 'Save sale';

  @override
  String get m3AcceptPricesExplanation =>
      'The basket still shows the accepted prices. Accept the latest prices to continue payment.';

  @override
  String get m3AcceptPrices => 'Accept latest prices';

  @override
  String get m3ClearSearch => 'Clear search';

  @override
  String get m3Available => 'Saleable stock';

  @override
  String get m3ClearCart => 'Clear basket';

  @override
  String get m3ClearCartExplanation =>
      'Remove all products from the basket? Undo is available for five seconds if the basket has not changed.';

  @override
  String get m3CartRemoved => 'Basket updated.';

  @override
  String get m3Decrease => 'Decrease quantity';

  @override
  String get m3Increase => 'Increase quantity';

  @override
  String get m3RemoveItem => 'Remove basket item';

  @override
  String get m3Quantity => 'Product quantity';

  @override
  String get m3SearchCustomers => 'Search customer name (Enter)';

  @override
  String get m3NoDebt => 'No outstanding debts.';

  @override
  String get m3LoadMore => 'Load more';

  @override
  String get m3PaymentPreview => 'Debt payment details';

  @override
  String get m3OldestFirst => 'Payment is allocated to the oldest sales first.';

  @override
  String get m3ConfirmPayment => 'Record this payment';

  @override
  String get m3RepaymentAmount => 'Repayment amount';

  @override
  String get m3RecordPayment => 'Record payment';

  @override
  String get m3SaleHistory => 'Sale history';

  @override
  String get m3CostSnapshot => 'Stored cost of goods sold';

  @override
  String get m3LaterFeatures =>
      'Full reports, sale corrections, printing and backups are not available yet.';

  @override
  String get m31WholeQuantity => 'Enter a whole number using digits 0–9.';

  @override
  String get m31PackRequired =>
      'Fill in the box label and pcs per box, or leave both empty.';

  @override
  String get m31WholesalePositive =>
      'Wholesale price must be greater than zero. Leave empty if unavailable.';

  @override
  String get m31ConflictingInput => 'Use one input unit for this receipt.';

  @override
  String get m31WholesaleChange => 'Wholesale price change';

  @override
  String get m31WholesaleUnavailable =>
      'Wholesale price is no longer available. Choose retail or remove this line before paying.';

  @override
  String get m31Wholesale => 'Wholesale';

  @override
  String get m31WholesalePerBase =>
      'Price per pcs, applies to the entire quantity on this line.';

  @override
  String get m31UseRetail => 'Use retail price';

  @override
  String get m31WholesaleOptional => 'Wholesale price — optional';

  @override
  String get m31WholesalePrice => 'Wholesale price per pcs';

  @override
  String get m31WholesaleHelp =>
      'Empty means unavailable. The cashier selects Wholesale manually; this is not a price per box.';

  @override
  String get m31PackOptional => 'Box packaging — optional';

  @override
  String get m31PackLabel => 'Box label';

  @override
  String get m31PackSize => 'Pcs per box';

  @override
  String get m31PackConfigHelp =>
      'Packaging helps warehouse input. Changing its size does not change stock or old receipts. Sales remain in pcs.';

  @override
  String get m31InputUnit => 'Input unit';

  @override
  String get m31BaseUnit => 'Base unit (pcs)';

  @override
  String get m31PackUnit => 'Box';

  @override
  String get m31PackCount => 'Number of boxes';

  @override
  String get m31DigitsHelp =>
      'Use digits 0–9; signs, fractions and scientific notation are not accepted.';

  @override
  String get m31ReceiptOverride =>
      'May differ for this receipt/count; the product configuration stays unchanged.';

  @override
  String get m31PreviewInvalid =>
      'Enter a valid quantity and pack size to preview pcs.';

  @override
  String get m31PurchasePerPack => 'Purchase price per box';

  @override
  String get m31PriceWarning => 'Check wholesale price';

  @override
  String get m31AboveRetail =>
      'Wholesale price exceeds retail. Continue only if this is intentional.';

  @override
  String get m31BelowCost =>
      'Wholesale price is below average cost. A sale may make a loss.';

  @override
  String get m31BaseStock => 'Base-unit stock';

  @override
  String get m31Unavailable => 'Unavailable';

  @override
  String get m31Retail => 'Retail';

  @override
  String get m31ReceiptInput => 'Receipt input';

  @override
  String get m31InputPrice => 'Purchase cost per input unit';

  @override
  String get m31ReceiptValue => 'Total receipt value';

  @override
  String get m31LegacyInput =>
      'The original receipt input unit was not recorded. Stock quantity remains in base units.';

  @override
  String m31ConversionPreview(String count, String size, String total) {
    return '$count boxes × $size pcs = $total pcs';
  }

  @override
  String get m4Reports => 'Reports';

  @override
  String get m4NetSales => 'Net sales';

  @override
  String get m4GrossProfit => 'Gross profit';

  @override
  String get m4NetPayments => 'Net payments in period';

  @override
  String get m4CheckoutPayments => 'Payments at checkout';

  @override
  String get m4Repayments => 'Receivable repayments';

  @override
  String get m4UnknownPayments => 'Payments with unknown origin';

  @override
  String get m4CurrentReceivables => 'Current receivables balance';

  @override
  String get m4InventoryValue => 'Current inventory value';

  @override
  String get m4PhysicalStock => 'Current physical stock quantity';

  @override
  String get m4ExpiredStock => 'Current expired quantity';

  @override
  String get m4SalesCount => 'Sales recorded in period';

  @override
  String get m4ReturnsCount => 'Sales cancelled in period';

  @override
  String get m4SelectPeriod => 'Choose period';

  @override
  String get m4ThisMonth => 'This month';

  @override
  String get m4AllTime => 'All time';

  @override
  String get m4AllStatuses => 'All statuses';

  @override
  String get m4Active => 'Active';

  @override
  String get m4Cancelled => 'Cancelled';

  @override
  String get m4Reversal => 'Reversal';

  @override
  String get m4SaleEvent => 'Sale';

  @override
  String get m4SalesEvents => 'Sales details';

  @override
  String get m4PaymentLedger => 'Payment ledger';

  @override
  String get m4AllCustomers => 'All customers';

  @override
  String get m4CustomerFilter => 'Customer filter';

  @override
  String get m4NoCustomer => 'No customer';

  @override
  String get m4PeriodPolicy =>
      'Cancellations reduce amounts on the reversal date. Repayments are not new sales. Gross profit excludes operating expenses.';

  @override
  String get m4CurrentSnapshot =>
      'Receivables show current balances for the selected customers. Inventory shows the current whole-store position, separate from the report period.';

  @override
  String get m4ReloadStart => 'Reload from the start';

  @override
  String get m4Reconcile => 'Check records agree';

  @override
  String get m4Consistent => 'The checked records agree.';

  @override
  String get m4Inconsistent =>
      'Some records disagree. Do not correct them by deleting history.';

  @override
  String get m4StockCheck => 'Stock quantities';

  @override
  String get m4ValueCheck => 'Inventory values';

  @override
  String get m4SaleCheck => 'Sales items';

  @override
  String get m4BatchCheck => 'Batch allocations';

  @override
  String get m4PaymentCheck => 'Payment allocations';

  @override
  String get m4DebtCheck => 'Receivables balances';

  @override
  String get m4ReturnCheck => 'Returned-goods records';

  @override
  String get m4RelationsCheck => 'Record relationships';

  @override
  String get m4CancelSale => 'Cancel sale';

  @override
  String get m4CancelPayment => 'Cancel payment';

  @override
  String get m4Reason => 'Correction reason';

  @override
  String get m4GoodsReturned =>
      'All goods have actually been returned to the store.';

  @override
  String get m4MoneyHandled =>
      'Any relevant refund or money adjustment is handled in the store; the app only reverses the records.';

  @override
  String get m4CorrectionNotice =>
      'Cancelling this sale reverses its records and keeps the original in history. Cancel any later repayments for this sale first.';

  @override
  String get m4ConfirmCancellation => 'Confirm cancellation';

  @override
  String get m4ReasonRequired => 'Enter a correction reason.';

  @override
  String get m4ReasonTooLong => 'The reason may contain up to 500 characters.';

  @override
  String get m4ConfirmMoney =>
      'Confirm how the money is handled in the store first.';

  @override
  String get m4ConfirmGoods =>
      'A full cancellation requires all goods to have actually been returned.';

  @override
  String get m4AlreadyCancelled =>
      'This record has already been cancelled. Reload to see the result.';

  @override
  String get m4ActiveRepayment =>
      'A later repayment remains active. Review and reverse that payment first if it was recorded in error; do not delete it.';

  @override
  String get m4AnonymousPayment =>
      'This payment has no customer to own the reopened debt. Use a full sale cancellation if all goods have actually been returned.';

  @override
  String get m4PaymentUnavailable =>
      'The payment is unavailable or is itself a reversal.';

  @override
  String get m4InconsistentData =>
      'Related records disagree. Check reconciliation; no correction was saved.';

  @override
  String get m4DatasetChanged => 'The data changed. Reload from the start.';

  @override
  String get m4InvalidPeriod => 'The period start must precede its end.';

  @override
  String get m4AggregateTooLarge =>
      'The report total is too large to process. Choose a shorter period or narrow the filters.';

  @override
  String get m4LaterFeatures =>
      'Printing, notifications, backup and restore are planned for the next stage.';

  @override
  String get m5OperationFailed =>
      'Operation did not complete. Check permissions, connection, or enter your PIN again.';

  @override
  String get m5PermissionDenied =>
      'Permission not granted. In-app alerts remain available.';

  @override
  String get m5Printer => 'Bluetooth printer';

  @override
  String get m5PrinterHelp =>
      'ESC/POS over Bluetooth Classic/SPP. Iware MP-581RL usually appears as RPP02N. Calibrate the profile on real paper. Enter your PIN again after an Android permission dialog if locked.';

  @override
  String get m5Paired => 'Paired devices';

  @override
  String get m5Discover => 'Discover devices';

  @override
  String get m5Pair => 'Pair';

  @override
  String get m5PairRequested =>
      'Pairing requested from Android; check its dialog, then reload paired devices.';

  @override
  String get m5SavedPrinters => 'Saved printers';

  @override
  String get m5FirstPage => 'Load first page';

  @override
  String get m5NextPage => 'Next page';

  @override
  String get m5PrintableDots => 'Printable width (dots)';

  @override
  String get m5LeftDots => 'Left margin (dots)';

  @override
  String get m5RightDots => 'Right margin (dots)';

  @override
  String get m5ShiftDots => 'Horizontal shift (dots)';

  @override
  String get m5Feed => 'Blank space after receipt (0–8 lines)';

  @override
  String get m5TopFeed => 'Blank space before header (0–8 lines)';

  @override
  String get m5Protocol => 'Printer command language';

  @override
  String get m5ProtocolRaster => 'ESC/POS Raster (common)';

  @override
  String get m5ProtocolColumn => 'ESC/POS Column (alternative)';

  @override
  String get m5ProtocolTspl => 'TSPL (continuous paper)';

  @override
  String get m5ProtocolCpcl => 'CPCL (continuous paper)';

  @override
  String get m5ProtocolHelp =>
      'Match the printer mode or manufacturer guide, then Save. Firmware mode is not changed automatically. TSPL/CPCL use continuous paper at 203 dpi; match page height to the printer capability. Test print to check the paper result.';

  @override
  String get m5PageRows => 'Maximum page height (128–4096 dots)';

  @override
  String get m5TopFeedDecrease => 'Reduce blank space before header';

  @override
  String get m5TopFeedIncrease => 'Increase blank space before header';

  @override
  String get m5FeedDecrease => 'Reduce blank space after receipt';

  @override
  String get m5FeedIncrease => 'Increase blank space after receipt';

  @override
  String get m5GeometryHelp =>
      '203 DPI: 8 dots is about 1 mm. Paper width differs from printable width. Keep shifts within the safe area; the OpenLabel -4 mm setting is not a universal default. Edit header/footer in store settings.';

  @override
  String get m5Bold => 'Bold text';

  @override
  String get m5Logo => 'Print logo when available';

  @override
  String get m5HeaderAlign => 'Header alignment';

  @override
  String get m5FooterAlign => 'Footer alignment';

  @override
  String get m5AlignLeft => 'Left';

  @override
  String get m5AlignCenter => 'Center';

  @override
  String get m5AlignRight => 'Right';

  @override
  String get m5ResetTemplate => 'Reset profile template';

  @override
  String get m5Preview => 'Preview';

  @override
  String get m5ProfileInvalid =>
      'Invalid template geometry or size. Check printable area and margins.';

  @override
  String get m5PrinterSaved => 'Printer profile saved.';

  @override
  String get m5TestPrint => 'Print UJI COBA';

  @override
  String get m5ForgetPrinter => 'Forget in this app';

  @override
  String get m5PrinterForgotten => 'Printer binding removed from this app.';

  @override
  String get m5Disconnect => 'Disconnect';

  @override
  String get m5Disconnected => 'Disconnected.';

  @override
  String get m5PrintReceipt => 'Print receipt';

  @override
  String get m5PrintCopy => 'Print SALINAN';

  @override
  String get m5DataSent => 'Data sent. Check the printed paper.';

  @override
  String get m5DeliveryUnknown =>
      'Delivery is uncertain. Check the printer first; print SALINAN only if needed.';

  @override
  String get m5NotSent =>
      'Data was not sent. Check the printer and connection.';

  @override
  String get m5PrintPrepared => 'Print job prepared.';

  @override
  String get m5PrintSetupRequired =>
      'Printer is not ready. Open Printer settings. The sale remains saved.';

  @override
  String get m5ScanCancelled => 'Discovery cancelled.';

  @override
  String get m5ScanTimedOut =>
      'Discovery timed out; discovered devices are shown.';

  @override
  String get m5ScanFinished => 'Discovery finished.';

  @override
  String get m5Alerts => 'Inventory alerts';

  @override
  String get m5AlertsHelp =>
      'Stock alerts follow each product’s minimum. Expiry uses remaining batches and the shop calendar. Notifications are best effort; tap to open the protected list with your PIN.';

  @override
  String get m5ExpiryDays => 'Days before expiry (0–365)';

  @override
  String get m5Notifications => 'Enable inventory notifications';

  @override
  String get m5SettingsSaved => 'Settings saved.';

  @override
  String get m5NoAlerts => 'No active alerts.';

  @override
  String get m5Expiry => 'Expiry';

  @override
  String get m5Saleable => 'Saleable stock';

  @override
  String get m5Minimum => 'Minimum';

  @override
  String get m5Backup => 'Backup & Google Drive';

  @override
  String get m5BackupHelp =>
      'Backups contain shop data and logo in an encrypted archive. Export with the Android file picker to keep a copy outside the app. Restore replaces all active data. After an Android dialog, enter your PIN again to continue.';

  @override
  String get m5RecoveryConfigured => 'Backup recovery code is configured.';

  @override
  String get m5RecoveryRequired =>
      'Set up and save a recovery code before creating a backup.';

  @override
  String get m5GenerateCode => 'Set up a new code';

  @override
  String get m5ShowCode => 'Show saved code';

  @override
  String get m5CopyCode => 'Copy to clipboard';

  @override
  String get m5CodeCopied => 'Recovery code copied without spaces or hyphens.';

  @override
  String get m5CodeCopyFailed =>
      'Code was not copied. Show the complete code and retry while the app is active.';

  @override
  String get m5RecoveryCodeHelp =>
      'These 24 English words represent your 256-bit backup key. Keep their order and store them securely. Legacy hex codes remain accepted. The backup key differs from PIN recovery.';

  @override
  String get m5ConfirmRecoveryCode => 'Enter the code you saved';

  @override
  String get m5CodeStored =>
      'I have saved a copy of this code where I can retrieve it.';

  @override
  String get m5SaveRecoveryCode => 'Confirm and save code';

  @override
  String get m5LocalBackups => 'Encrypted local backups';

  @override
  String get m5CreateBackup => 'Create local backup';

  @override
  String get m5Export => 'Export file';

  @override
  String get m5SelectRestore => 'Select for restore';

  @override
  String get m5Restore => 'Restore backup';

  @override
  String get m5ChooseArchive => 'Choose archive from files';

  @override
  String get m5ArchiveSelected =>
      'Archive selected. Enter your PIN again if prompted, then validate with that archive’s recovery code.';

  @override
  String get m5RecoveryCode => 'Backup recovery code';

  @override
  String get m5ValidateArchive => 'Validate archive';

  @override
  String get m5RestoreWarning =>
      'All active data, including local drafts, will be replaced by the backup. An encrypted safety backup must succeed first. After restore, use the selected backup’s PIN. Reconfigure Google, automatic backups, notifications, and printer bindings; nothing prints automatically.';

  @override
  String get m5ReplaceAndDrafts =>
      'I agree to replace all active data and local drafts with the selected backup.';

  @override
  String get m5RestoreFinalConfirmation => 'Proceed with full restore now?';

  @override
  String get m5Confirm => 'Confirm';

  @override
  String get m5GoogleDrive => 'Optional Google Drive';

  @override
  String get m5DriveHelp =>
      'Uses only the app data folder in the selected account. This does not synchronize stock. Manual upload sends an encrypted archive; automation requires separate consent. Seven successful backups are retained per shop and installation origin. OAuth Testing may require authorization again after about seven days.';

  @override
  String get m5TargetAccount => 'Target account';

  @override
  String get m5ChooseAccount => 'Choose or switch Google account';

  @override
  String get m5PendingAccount => 'Account choice not yet saved';

  @override
  String get m5UseAccount => 'Use this account';

  @override
  String get m5AutomaticBackup => 'Automatic Drive backup';

  @override
  String get m5AutomaticBackupHelp =>
      'Uses the configured time in the store timezone. Network, Doze and device restrictions can delay background runs.';

  @override
  String get m5AutomaticConsent =>
      'Allow automatic upload of encrypted shop archives to the displayed target account?';

  @override
  String get m5UploadNow => 'Back up to Drive now';

  @override
  String get m5DriveVersions => 'Drive backup versions';

  @override
  String get m5Refresh => 'Refresh status';

  @override
  String get m5CodeSaved => 'Backup recovery code saved.';

  @override
  String get m5LocalBackupReady =>
      'Validated local backup is ready. Export it to keep a copy outside the app.';

  @override
  String get m5ExportVerified =>
      'Export file was written and read back successfully.';

  @override
  String get m5Cancelled => 'Cancelled.';

  @override
  String get m5ArchiveValidated =>
      'Archive authenticated and data validated. Review metadata before restore.';

  @override
  String get m5RestoreComplete =>
      'Restore completed. Use the backup’s PIN to open Management.';

  @override
  String get m5RestoreOutcomeCheck =>
      'Restore could not be confirmed complete. Active storage was reopened; check its status and shop contents before continuing.';

  @override
  String get m5AccountPending =>
      'Account choice is ready. Enter your PIN again, then confirm the target account.';

  @override
  String get m5AccountConnected =>
      'Target account saved. Automatic backup remains off.';

  @override
  String get m5DriveBackupReady => 'Drive archive upload verified.';

  @override
  String get m5DriveNeedsAuth =>
      'Google needs authorization again. Choose the account on this screen; workers do not open login dialogs.';

  @override
  String get m5DriveConsentChanged =>
      'Operation stopped because the account or consent changed.';

  @override
  String get m5DriveAccountMismatch =>
      'Account identity does not match. Choose and confirm the target account again.';

  @override
  String get m5DriveQuota => 'Google Drive storage quota is insufficient.';

  @override
  String get m5DriveOffline => 'Network unavailable or timed out. Try again.';

  @override
  String get m5DriveFailed =>
      'Drive operation is incomplete. Check network, authorization, and account configuration.';

  @override
  String get m5DriveApiNotEnabled =>
      'Google Drive API is not enabled or has been disabled in the app\'s Google Cloud project. Enable it in the project that owns the OAuth clients, then retry.';

  @override
  String get m5DriveForbidden =>
      'Google Drive denied access. Check the app\'s Drive data permission and Google Cloud project configuration. Being listed as a test user alone does not guarantee API access.';

  @override
  String get m5ArchiveRejected =>
      'Code or archive is invalid, damaged, or unreadable. Active data was not replaced.';

  @override
  String get m5CodeRotationWarning =>
      'A new code applies to future backups. Keep the old code for existing backups. Continue?';

  @override
  String get m5DatabaseKeyMissing =>
      'The security key for opening the store data could not be found. SkyBee has not created a new store. If you have a verified backup, restore it in a separate installation.';

  @override
  String get m5DatabaseKeyUnavailable =>
      'This device could not unlock the security key for the store data. SkyBee has not created a new store.';

  @override
  String get m5DatabaseUnlockFailed =>
      'The device security key could not open the store data. The store files are still on this device. Check device storage and any available backup.';

  @override
  String get m5EncryptedExportFailed =>
      'Encrypted export failed. Source data is retained.';

  @override
  String get m5DatabaseInUse =>
      'Store data is still in use. Wait for other tasks to finish, then try again.';

  @override
  String get m5PrintSending => 'Sending print data';

  @override
  String get m5BackupRunning => 'Running';

  @override
  String get m5BackupFailed => 'Failed';

  @override
  String get m5BackupSuccess => 'Succeeded';

  @override
  String get m5ChooseLogo => 'Choose shop logo';

  @override
  String get m5ApplyLogo => 'Apply selected logo';

  @override
  String get m5RemoveLogo => 'Remove shop logo';

  @override
  String get m5ReceiptPreview => 'Receipt preview';

  @override
  String get m5HideCode => 'Hide recovery code';

  @override
  String get m5LastAutomaticFailure =>
      'Last automatic attempt failure on this device';

  @override
  String get m5AutomaticFailureHistoryHelp =>
      'This is a device record and may refer to a previous destination account.';

  @override
  String get m5LastAttempt => 'Last backup attempt';

  @override
  String get m5LastSuccess => 'Last successful backup';

  @override
  String get m5NextTarget => 'Next backup target (shop time)';

  @override
  String get m5NotScheduled => 'Not scheduled';

  @override
  String get m5RunRunning => 'In progress';

  @override
  String get m5RunCompleted => 'Verified complete';

  @override
  String get m5RunFailed => 'Failed; not a successful backup';

  @override
  String get m5RunUnknown => 'Status needs review';

  @override
  String get m5RestoreContents => 'Archive contents and shop identity';

  @override
  String get m5RestoreCurrent => 'Current shop';

  @override
  String get m5LogoSize => 'Logo size within printable area';

  @override
  String get m5LineGap => 'Line spacing';

  @override
  String get m5DatabaseNewerSchema =>
      'This store data requires a newer version of SkyBee. Your store data was not replaced.';

  @override
  String get m5CopyWarning =>
      'Check any paper already printed. Sent data does not confirm printing, and reprinting can produce duplicates. Continue as SALINAN (copy)?';

  @override
  String get m5OpenSourceLicenses => 'Open source licenses';

  @override
  String get m5Connect => 'Connect';

  @override
  String get m5Connecting => 'Connecting printer…';

  @override
  String get m5Connected => 'Connected to printer';

  @override
  String get m5ConnectionFailed =>
      'Printer connection failed. Check the printer and try again.';

  @override
  String get m5ConnectionNotChecked =>
      'Printer connection has not been checked';

  @override
  String get m5CheckConnection => 'Check connection';

  @override
  String get m5BluetoothUnavailable =>
      'Bluetooth is unavailable on this device';

  @override
  String get m5BluetoothDisabled =>
      'Bluetooth is off. Enable it in device settings.';

  @override
  String get m5BluetoothPermissionHelp =>
      'Nearby devices permission (location on older Android) is needed when using the printer. If the permission dialog no longer appears, check app permissions in Android Settings.';

  @override
  String get driveRetryLimitReached =>
      'Automatic backup stopped after three failed attempts. Check the connection and try a manual backup. The next daily schedule remains active.';

  @override
  String get m5PrinterPermissionDenied =>
      'Bluetooth permission is not granted. Allow Nearby devices (Location on older Android) in this app’s Android settings, then try again.';

  @override
  String get m5ExportNameTitle => 'Export file name';

  @override
  String get m5ExportNameLabel => 'File name';

  @override
  String get m5ExportNameHelp =>
      'The .kasirbackup extension is added automatically. Choose a location next.';

  @override
  String get m5ExportNameInvalid =>
      'Invalid name. Avoid path separators and special characters; maximum 128 characters including the extension.';

  @override
  String get m5ExportChooseLocation => 'Continue';

  @override
  String get m5DriveArchiveList => 'Destination account Drive archives';

  @override
  String get m5DriveArchiveEmpty => 'No Drive archives on this page.';

  @override
  String get m5RunHistoryTitle => 'Backup history on this device';

  @override
  String get m5RunHistoryHelp =>
      'Drive upload records for all accounts on this device. Retention may remove older archives; history is retained.';

  @override
  String get m5RunCurrentAccount => 'Current destination account';

  @override
  String get m5RunOtherAccount => 'Another or previous destination account';

  @override
  String get m5RunUnknownAccount => 'Destination account not recorded';

  @override
  String get m51Attributes => 'Optional product attributes';

  @override
  String get m51Size => 'Weight / volume';

  @override
  String get m51SizeHelp => 'Up to 3 decimals, no grouping. Example: 0.5';

  @override
  String get m51Unit => 'Size unit';

  @override
  String get m51NoUnit => 'No unit';

  @override
  String get m51Liter => 'liter';

  @override
  String get m53Ons => 'ons (100 g)';

  @override
  String get m53LastPurchaseReminder =>
      'This price comes from the last purchase. Check and change it if the current price differs.';

  @override
  String get m53ReceiptReferenceHint =>
      'Reference cost, not the last purchase price. Check the current price.';

  @override
  String get m53ReceiptUnknownHint =>
      'The last purchase price is unknown. Enter the current price.';

  @override
  String get m53ReceiptInexactHint =>
      'The previous price cannot be entered exactly in this unit. Enter the current price or change the unit.';

  @override
  String get m53ReceiptOriginalPack => 'Pack size on the previous purchase';

  @override
  String get m53ReceiptQuantityInvalid =>
      'Enter a whole received quantity greater than 0.';

  @override
  String get m53ReceiptPackInvalid => 'Enter a whole pack size greater than 0.';

  @override
  String get m53ReceiptCostRequired =>
      'Enter the purchase price for the selected unit.';

  @override
  String get m53ReceiptCostInvalid =>
      'Enter a valid purchase price for the selected unit.';

  @override
  String get m53WarehouseChanged =>
      'Warehouse data or date changed. Reload the list.';

  @override
  String get m53WarehouseStockFilter => 'Stock condition';

  @override
  String get m53WarehouseAll => 'All conditions';

  @override
  String get m53WarehouseExpired => 'Expired stock / reference date';

  @override
  String get m53WarehouseEmpty => 'Tracked stock is empty';

  @override
  String get m53WarehouseRelations =>
      'Filter category, shelf and master supplier';

  @override
  String get m53WarehouseReferenceExpired =>
      'Expired reference date; physical quantity is not tracked';

  @override
  String get m53MasterSupplierHelp =>
      'The optional master supplier groups products. Each receipt records its own transaction supplier.';

  @override
  String get m53CategoryLongPress =>
      'Long-press to rename a category; an edit button is also available.';

  @override
  String get m51Shelf => 'Shelf location';

  @override
  String get m51Note => 'Product note';

  @override
  String get m51AttributesHelp =>
      'Size is descriptive; stock stays in pcs. Shelf: 80 characters; note: 1,000. Clear both value and unit to remove size.';

  @override
  String get m51AttributesInvalid =>
      'Enter a positive size with its unit (up to 3 decimals, no grouping). Check shelf 80 and note 1,000 character limits.';

  @override
  String get m51Security => 'Management security';

  @override
  String get m51FreshAuthentication => 'Fresh authentication required';

  @override
  String get m51FreshAuthenticationRequired =>
      'Authenticate again to approve this sensitive action.';

  @override
  String get m51SystemOperationPending =>
      'Complete or cancel the current system dialog.';

  @override
  String get m51UseAppPin => 'Use app PIN';

  @override
  String get m51UseBiometric => 'Use strong biometrics';

  @override
  String get m51BiometricUnavailable =>
      'Class 3 biometrics are unavailable or not enrolled. Use the app PIN.';

  @override
  String get m51BiometricCancelled =>
      'Biometric authentication cancelled. You can use the app PIN.';

  @override
  String get m51BiometricLockout =>
      'Android has locked biometric authentication. Use the app PIN or try later.';

  @override
  String get m51BiometricInvalidated =>
      'Biometric binding changed. Use the app PIN and enable it again if desired.';

  @override
  String get m51BiometricHelp =>
      'Optional, Class 3 only. Every enrolled device biometric can authenticate; the app cannot identify individual owners or staff. App PIN remains available. Re-enable with PIN after enrollment changes or restore.';

  @override
  String get m51SessionPolicy => 'Management session policy';

  @override
  String get m51CurrentPolicy => 'Effective policy';

  @override
  String get m51LegacyPolicy =>
      'Legacy default retained: lock on minimize, 5-minute idle limit.';

  @override
  String get m51SessionImmediate => 'Lock immediately on minimize';

  @override
  String get m51Session1 => '1 minute idle';

  @override
  String get m51Session5 => '5 minutes idle';

  @override
  String get m51Session15 => '15 minutes idle';

  @override
  String get m51SessionHelp =>
      'Timed choices include background inactivity; returning does not extend the session. Immediate lock also has a 5-minute idle limit. App dialogs are bounded to 60 seconds; full file/account pickers may require PIN once on return. Screen lock, restart, manual lock, PIN changes and restore invalidate access. Cashier stays open. Grace is a convenience choice retaining temporary access.';

  @override
  String get m51PrintRecovery => 'Print recovery code';

  @override
  String get m51RecoveryPrintWarning =>
      'The paper contains a secret that unlocks backups. Check that you own this destination, collect the paper and store it separately from archives/the device. Printer transport and memory are not guaranteed confidential. There is no automatic retry.';

  @override
  String get m51RecoveryPrintStoredOnly =>
      'Prints the saved code. For a new or rotated code, confirm and save it first; printing is optional.';

  @override
  String get m51RecoveryPrinterRequired =>
      'Select and save a printer profile in printer settings first.';

  @override
  String get m51RecoveryPrinterChanged =>
      'The printer profile changed. Check and confirm the destination again.';

  @override
  String get m51RecoveryPrintSubmitted =>
      'Print data submitted. Check the paper and all 64 characters; submitted bytes do not prove complete paper output.';

  @override
  String get m51RecoveryPrintNotSent =>
      'The code was not sent. Check the printer/connection. Reprinting requires new authentication and confirmation.';

  @override
  String get m51RecoveryPrintUnknown =>
      'Print outcome is uncertain; part of the code may be on paper. No automatic retry. Secure the paper, check the printer, then authenticate again if choosing to reprint.';

  @override
  String get m51RecoveryPaperStored =>
      'I checked the entire code on paper and stored my copy privately.';

  @override
  String get m51ConfirmPaperStored => 'Record copy storage confirmation';

  @override
  String get m51RecoveryCopyStored =>
      'Copy storage confirmation recorded without retaining its contents.';

  @override
  String get m51PrinterTitle => 'Bluetooth / USB printer';

  @override
  String get m51UsbHelp =>
      'USB OTG needs USB Host, a data cable, power and an ESC/POS USB printer-class device. Select a device before granting access. Vendor USB serial is not supported. Avoid unplugging during output; failed delivery never retries automatically.';

  @override
  String get m51UsbLoad => 'Load USB devices';

  @override
  String get m51UsbEmpty =>
      'No supported class 7/1 USB printer detected. Check OTG, data cable and power.';

  @override
  String get m51UsbSelect =>
      'Select a USB printer, then Connect to request access to that device only.';

  @override
  String get m51UsbTemporary =>
      'Temporary identity: a printer without a unique serial must be reselected after detach or app restart. An old profile never automatically connects to a similar printer.';

  @override
  String get m51UsbUnavailable =>
      'USB Host unavailable. Cashier and Bluetooth remain usable.';

  @override
  String get m51UsbPermissionDenied =>
      'USB permission was denied or interrupted. Re-enter the app PIN if locked. Use Retry USB permission only to request it explicitly.';

  @override
  String get m51UsbRetryPermission => 'Retry USB permission';

  @override
  String get m51UsbSelectAgain =>
      'USB printer detached, changed identity or is ambiguous. Reload and reselect; no automatic reprint.';

  @override
  String get m51UsbBusy =>
      'USB interface is busy or cannot be claimed without displacing a driver. Close other app connections, then retry explicitly.';

  @override
  String get m51UsbFailed =>
      'USB operation failed. Check power, OTG, data cable, permission and printer compatibility. No automatic reprint.';

  @override
  String get m51Tender => 'Cash received';

  @override
  String get m51Applied => 'Payment applied';

  @override
  String get m51Change => 'Change';

  @override
  String get m51Numpad => 'Numpad';

  @override
  String get m51QuickCash => 'Quick cash';

  @override
  String get m51ExactCash => 'Exact amount';

  @override
  String get m51TenderRequired =>
      'Enter cash received, choose Exact amount, or explicitly choose All debt.';

  @override
  String get m51Backspace => 'Backspace';

  @override
  String get m51ClearTender => 'Clear amount';

  @override
  String get m51ConfirmTender => 'Confirm amount';

  @override
  String get m51QuickSettings => 'Quick cash amounts';

  @override
  String get m51ResetQuick => 'Reset defaults';

  @override
  String get m51Export => 'Export report';

  @override
  String get m51ExportPolicy =>
      'Export the full selected period and customer filter. Inventory and receivables are current snapshots, not historical positions. Files contain store data. UTF-8 CSV: import barcodes, IDs and amounts as text to preserve precision; formula-like text is prefixed with an apostrophe. Not an official tax form.';

  @override
  String get m51ExportRows => 'Rows prepared';

  @override
  String get m51ExportCreate => 'Prepare and choose destination';

  @override
  String get m51ExportSelected =>
      'Destination selected. Re-enter PIN if requested, then press Write file. Destination expires in two minutes.';

  @override
  String get m51ExportWrite => 'Write file';

  @override
  String get m51ExportVerified =>
      'Report written and verified by reading it back.';

  @override
  String get m51ExportFailed =>
      'Export did not complete. Check PIN session, storage and destination. Select again if the destination expired.';

  @override
  String get m51MaintenancePolicy =>
      'Space maintenance is scheduled after a valid backup, while idle and charging. It skips low benefit, busy operations or insufficient storage. History is never deleted.';

  @override
  String get m51MaintenanceStatus => 'Space maintenance';

  @override
  String get m51MaintenanceAttempt => 'Last attempt';

  @override
  String get m51MaintenanceSuccess => 'Last success';

  @override
  String get m51Space_databaseBusy =>
      'Database is in use; maintenance was skipped.';

  @override
  String get m51Space_none => 'Not scheduled';

  @override
  String get m51Space_pending => 'Waiting for idle conditions';

  @override
  String get m51Space_running => 'Running';

  @override
  String get m51Space_success => 'Successful';

  @override
  String get m51Space_skipped => 'Skipped';

  @override
  String get m51Space_error => 'Did not complete';

  @override
  String get m51Space_cooldown => 'Maintenance cooldown is active.';

  @override
  String get m51Space_interrupted =>
      'Previous process was interrupted; waiting for the next valid backup.';

  @override
  String get m51Space_lowBenefit => 'Reclaimable space is below the threshold.';

  @override
  String get m51Space_insufficientSpace => 'Insufficient temporary space.';

  @override
  String get m51Space_deviceInUse => 'Device is in use or not charging.';

  @override
  String get m51Space_compacted => 'Database compacted and integrity verified.';

  @override
  String get m51Space_maintenanceFailed =>
      'Maintenance failed. The previous valid backup remains available.';

  @override
  String get m52PayAll => 'Pay full balance';

  @override
  String get m52PhoneInvalid =>
      'Invalid phone number for this country. Use digits and an optional leading +.';

  @override
  String get m52EmailInvalid => 'Invalid email format.';

  @override
  String get m52WebsiteInvalid =>
      'Enter a domain or http/https URL with a valid host.';

  @override
  String get m52InitialQuantityLimit =>
      'Initial quantity must be 0–999999 base units, at most six digits.';

  @override
  String get m52PurchaseAboveRetail =>
      'Purchase cost per unit must be lower than the retail selling price.';

  @override
  String get m52WholesaleAboveRetail =>
      'Wholesale price must be lower than the retail selling price.';

  @override
  String get m52ReferenceCostRequired =>
      'Enter the reference purchase cost per unit, including an explicit zero if free.';

  @override
  String get m52ShelfDuplicate => 'This shelf name/code already exists.';

  @override
  String get m52UnsavedTitle => 'Unsaved changes';

  @override
  String get m52UnsavedBody =>
      'There are unsaved changes. Going back now will discard changes to this form. Continue?';

  @override
  String get m52KeepEditing => 'Continue editing';

  @override
  String get m52Discard => 'Go back without saving';

  @override
  String get m52PromoInvalid =>
      'Select a product and name, a positive minimum quantity and a discount of 0.01–100%.';

  @override
  String get m52PromoConflict =>
      'This product already has an active promotion. Disable the old promotion first.';

  @override
  String get m52Untracked => '999 — Fictitious stock (not tracked)';

  @override
  String get m52UntrackedNote =>
      'Initial quantity is empty. The system will store fictitious stock 999 because this product is not tracked. This is not a real quantity and is excluded from inventory value.';

  @override
  String get m52StockOperationRequiresTracking =>
      'Physical inventory operations require stock tracking.';

  @override
  String get m52StockTransition =>
      'Reconcile physical stock and batches before changing tracking mode.';

  @override
  String get m52ReferenceCost =>
      'Reference purchase cost per unit (not tracked)';

  @override
  String get m52Tracked => 'Stock tracked';

  @override
  String get m52CostSource => 'Cost basis';

  @override
  String get m52Promo => 'Retail quantity promotion';

  @override
  String get m52PromoName => 'Promotion name';

  @override
  String get m52PromoMinimum => 'Minimum base-unit quantity';

  @override
  String get m52PromoPercent => 'Discount (%)';

  @override
  String get m52PromoActive => 'Active';

  @override
  String get m52PromoArchive => 'Archive this promotion?';

  @override
  String get m52Gross => 'Gross amount';

  @override
  String get m52Discount => 'Discount';

  @override
  String get m52PromoLoss =>
      'The promoted price is below cost. Review the margin before enabling it.';

  @override
  String get m52Shelf => 'Shelf (optional)';

  @override
  String get m52Shelves => 'Add / edit shelves';

  @override
  String get m52ShelfName => 'Shelf code/name';

  @override
  String get m52Email => 'Email (optional)';

  @override
  String get m52Website => 'Website (optional)';

  @override
  String get m52PhoneRegion => 'Local phone region (ISO code, e.g. ID)';

  @override
  String get m52DateTomorrow =>
      'A new date must be tomorrow or later in the device calendar.';

  @override
  String get m52LowPriceTitle => 'Review low price';

  @override
  String get m52LowPriceBody =>
      'This price is low for this currency. Review the amount. Save anyway?';

  @override
  String get m52Review => 'Review again';

  @override
  String get m52SaveAnyway => 'Save anyway';

  @override
  String get m52SuppressLowPrice =>
      'Do not show the low-price warning again for this currency in this shop';

  @override
  String get m52LowPriceSettings => 'Low-price warning preferences';

  @override
  String get m52Threshold => 'Low-price threshold';

  @override
  String get m52PaperWidth => 'Paper width';

  @override
  String get m52IwareFeed => 'Try Iware 58: 3 feed lines (this profile only)';

  @override
  String get m52FeedHelp =>
      'Enter the number of lines or use −/+. 0 adds no extra blank space. Press Save for this printer. Line length varies by printer; the printhead-to-tear distance remains.';

  @override
  String get m52BatteryHelp =>
      'Automatic backup follows the store schedule and Android availability. Battery or background restrictions can delay a backup. On HyperOS, No restrictions (if available) may help. After a force stop, Android can defer the schedule until the app opens again.';

  @override
  String get m52AppSettings => 'Open App info / battery settings';

  @override
  String get m52UntrackedCount => 'Products without stock tracking';

  @override
  String get m52TrackingChange => 'Change stock tracking mode';

  @override
  String get m52TrackedOpening =>
      'Enable tracking with an actual opening quantity (enter 0 if empty) and purchase cost per unit. Past sales retain their original mode and cost.';

  @override
  String get m52ContactOpenFailed =>
      'Cannot open this destination. Check the number/address and the device\'s WhatsApp/browser app.';

  @override
  String get add => 'Add';

  @override
  String get delete => 'Delete';

  @override
  String get m52LowPriceThreshold =>
      'The low-price threshold must not be negative.';

  @override
  String get m53Features => 'Features and stock tracking';

  @override
  String get m53StockMode => 'Store stock tracking';

  @override
  String get m53Stockoff => 'Do not track stock';

  @override
  String get m53Stockpartial => 'Track selected products';

  @override
  String get m53Stockall => 'Track all products';

  @override
  String get m53TrackThisProduct => 'Track stock for this product';

  @override
  String get m53StockHelp =>
      'Untracked stock does not show the quantity in the store and does not decrease after a sale. Check availability. For tracked stock, record receipts, sales, returns and corrections to match physical stock. Record or reconcile sales made outside the app. Reconcile conflicting products before changing the store mode.';

  @override
  String get m53PolicyPreview => 'Review changes';

  @override
  String get m53PolicyImpact =>
      'Products requiring reconciliation before changing mode';

  @override
  String get m53PreserveFeatures =>
      'Hiding a feature preserves stored wholesale prices, packaging, barcodes, dates and history. Sale eligibility rules still apply.';

  @override
  String get m53WholesaleHelp =>
      'Configure wholesale prices per product. Enabling this feature does not assign wholesale prices automatically.';

  @override
  String get m53BarcodeHelp =>
      'Use barcodes with a supported camera or external scanner. Products without barcodes can use automatic internal codes.';

  @override
  String get m53ExpiryHelp =>
      'Dates and batches help with reminders and sale eligibility. Check physical condition. Hiding these inputs does not erase dates or make expired stock saleable.';

  @override
  String get m53PolicyChanged =>
      'Settings changed. Reopen to review the latest data.';

  @override
  String get m53StockReconciliationRequired =>
      'Some products conflict with this stock mode. Reconcile them using product tracking changes, then review again. No balances were changed.';

  @override
  String get m53StockModeConflict =>
      'Product tracking conflicts with the store policy. Reload settings and choose a compatible mode.';

  @override
  String get m53InitialQuantityRequired =>
      'Enter an explicit initial quantity, including 0 if there is no stock.';

  @override
  String get m53PinRequired72Hours =>
      'Use the app PIN to unlock management. A PIN is required again after 72 hours; biometrics do not restart this interval.';

  @override
  String get m53RoleSetupRequired =>
      'Changing task assignments requires the corresponding PIN and access setup.';

  @override
  String get m53UnknownCostPending =>
      'This setting requires explicit unknown-cost accounting. Existing costs are preserved.';

  @override
  String get m53OwnerRequired =>
      'Owner/Reports access is required for this action.';

  @override
  String get m53WarehouseNotConfigured =>
      'Warehouse access has not been configured for this task pattern.';

  @override
  String get m53PinsMustDiffer =>
      'Warehouse and Owner/Reports PINs must differ.';

  @override
  String get m53ChooseAccess => 'Choose the access to unlock';

  @override
  String get m53OwnerRole => 'Owner/Reports';

  @override
  String get m53WarehouseRole => 'Warehouse';

  @override
  String get m53TaskPattern => 'How is your store managed?';

  @override
  String get m53TaskHelp =>
      'These are task and access patterns on the same app/device, not employee limits or personal accounts. Changes revoke existing management sessions.';

  @override
  String get m53Pattern1 => '1 — Owner handles checkout and management';

  @override
  String get m53Pattern2 => '2 — Cashier and manager';

  @override
  String get m53Pattern3 => '3 or more — Separate responsibilities';

  @override
  String get m53WarehousePinHelp =>
      'All products must be tracked. Reconcile untracked products before selecting this pattern. The Warehouse PIN must differ from the Owner/Reports PIN. Biometrics are for Owner/Reports only; device biometrics do not prove an employee role. The owner can reset the Warehouse PIN on this page.';

  @override
  String get m53WarehousePin => 'Create Warehouse PIN';

  @override
  String get m53ZeroCostConfirmation =>
      'Confirm that this purchase is intentionally free before recording zero cost.';

  @override
  String get m53ValuationQuantityMismatch =>
      'Cost reconciliation quantity must match the confirmed stock quantity.';

  @override
  String get m53LockedUnsavedBody =>
      'There are unsaved management changes. Stay on the locked screen, or discard the changes and return to the cashier. Authenticate with the appropriate access to resume editing.';

  @override
  String get m53StayLocked => 'Stay on locked screen';

  @override
  String get m53DiscardToCashier => 'Discard and return to cashier';

  @override
  String get m53CostIncomplete => 'Incomplete — cost unknown';

  @override
  String get m53IncompleteSaleEvents =>
      'Sale/reversal documents with incomplete cost';

  @override
  String get m53IncompleteInventoryProducts =>
      'Stock products with incomplete value';

  @override
  String get m53CostHelp =>
      'Cost supports cost of sales, inventory value and estimated profit. Revenue is still recorded without cost; cost/profit is marked incomplete. Empty cost differs from zero cost.';

  @override
  String get m53ConfirmFreeTitle => 'Free acquisition?';

  @override
  String get m53ConfirmFreeBody =>
      'I intentionally record zero cost. These goods were acquired free of charge; their cost is not unknown.';

  @override
  String get m53ReconcileValuation => 'Reconcile entire stock value';

  @override
  String get m53ReconcileValuationHelp =>
      'Enter the total cost of the entire current physical balance and its supporting reason. Previous sale cost snapshots stay unchanged.';

  @override
  String get m53PoolTotalCost => 'Total cost of entire stock';

  @override
  String get m53ValuationHistory => 'Stock valuation history';

  @override
  String get m53TrackingClosureRequired =>
      'Review the balance and confirm ending tracking with a reason.';

  @override
  String get m53TrackingClosed =>
      'Tracking ended; the last balance was archived, not lost goods';

  @override
  String get m53TrackingChangeRecorded => 'Stock tracking change';

  @override
  String get m53TrackingHistory => 'Tracking history';

  @override
  String get m53TrackingClosureHelp =>
      'The physical goods remain. The last balance and batches are archived, then excluded from tracked stock/value. This is not a stocktake loss or cost of sales. Reopening tracking requires a new physical count.';

  @override
  String get m53HistoricalAverageReference =>
      'Use the last average cost as the per-unit reference';

  @override
  String get m53ConfirmTrackingClosure =>
      'I understand these goods are not treated as lost and confirm ending tracking for this balance';

  @override
  String get m53TrackingExpiryPreserved =>
      'The earliest date of closed batches is retained. Changing tracking does not make expired goods saleable.';

  @override
  String get m53StartPartialTransition =>
      'Start reconciliation using partial tracking';

  @override
  String get m53PartialTransitionHelp =>
      'The store will use partial tracking so each product can be reviewed. Change product tracking and enter physical counts as needed, then select the target mode here again. Balances are not changed in bulk.';

  @override
  String get m53CorrectionReasonLimit =>
      'The reason must not exceed 1000 characters.';

  @override
  String get m53CostKnowledgeCheck => 'Sale cost snapshot completeness';

  @override
  String get m53EmptyCostCheck => 'Empty stock valuation';

  @override
  String get m53SetupTitle => 'Store setup';

  @override
  String get m53SetupIdentity => 'Store identity';

  @override
  String get m53SetupSecurity => 'Management security';

  @override
  String get m53SetupFeatures => 'Visible features';

  @override
  String get m53SetupPrinter => 'Set up a receipt printer now?';

  @override
  String get m53SetupReview => 'Review setup';

  @override
  String get m53SetupStep => 'Step';

  @override
  String get m53SetupNext => 'Next';

  @override
  String get m53SetupBack => 'Previous';

  @override
  String get m53SetupFinish => 'Finish and open Cashier';

  @override
  String get m53SetupAddress => 'Address (optional)';

  @override
  String get m53SetupContact => 'WhatsApp/phone (optional)';

  @override
  String get m53SetupSelfManaged => 'I manage the store myself';

  @override
  String get m53SetupTaskHelp =>
      'These are access patterns on the same app/device, not personal employee accounts. Pattern 1: the owner handles checkout and management. Pattern 2: cashier and inventory/reports manager. Pattern 3 or more: Cashier, Warehouse and Owner/Reports are separate.';

  @override
  String get m53SetupPinHelp =>
      'The PIN protects management; Cashier stays open unless the optional cashier lock is enabled. Owner/manager biometrics can be enabled later in Security. Biometrics do not identify Warehouse staff.';

  @override
  String get m53SetupOwnerPin => 'Create Owner/Management PIN';

  @override
  String get m53SetupOwnerConfirm => 'Confirm Owner/Management PIN';

  @override
  String get m53SetupWarehouseConfirm => 'Confirm Warehouse PIN';

  @override
  String get m53SetupPreparePin => 'Save security setup';

  @override
  String get m53SetupPinsReady =>
      'Security is prepared. Raw PINs are not stored in the draft.';

  @override
  String get m53SetupRedoPin => 'Prepare PINs again';

  @override
  String get m53SetupStockRequired =>
      'Stock tracking is active for warehouse task separation.';

  @override
  String get m53SetupPrinterHelp =>
      'You can set up a printer later. Select a profile/transport, connect and try a test print on the printer page. Profiles change only after saving. Failed or cancelled printing does not block setup.';

  @override
  String get m53SetupOpenPrinter => 'Set up printer';

  @override
  String get m53SetupSkipPrinter => 'Skip';

  @override
  String get m53SetupOffline =>
      'Setup needs no internet or Google account. The initial currency is IDR; currency settings remain available in store settings.';

  @override
  String get m53SetupVisiblePin => 'Show PIN';

  @override
  String get m53SetupShowRecovery => 'Show recovery code';

  @override
  String get m53SetupDraftInvalid =>
      'The setup draft is invalid. Check the fields and try again.';

  @override
  String get m53SetupChanged =>
      'Setup progress changed. Reopen setup to load the latest progress.';

  @override
  String get m53SetupUnavailable =>
      'New-store setup is unavailable for a configured store or a store with business data.';

  @override
  String get m53SetupPinsRequired =>
      'Complete security setup and save the recovery code first.';

  @override
  String get m53SetupSaved => 'Progress is saved on this device.';

  @override
  String get m53SetupWholesale => 'Wholesale prices';

  @override
  String get m53SetupPackaging => 'Carton/box packaging';

  @override
  String get m53SetupCost => 'Purchase price/cost';

  @override
  String get m53SetupBarcode => 'Barcode';

  @override
  String get m53SetupExpiry => 'Expiry tracking';

  @override
  String get m53SetupPackagingHelp =>
      'Enter package quantity and units per package. Base stock stays in pieces; configuration changes do not alter old transactions.';

  @override
  String get m53SetupOptionalFeatures =>
      'Additional features can be enabled later in feature settings.';

  @override
  String get m53SetupSecurityHidden =>
      'Setup is hidden while the app is inactive.';

  @override
  String get m53CashierLockSettings => 'Optional cashier lock';

  @override
  String get m53CashierEnable => 'Enable cashier lock';

  @override
  String get m53CashierLockNow => 'Lock cashier';

  @override
  String get m53CashierScreenLock =>
      'Lock cashier when the device screen locks';

  @override
  String get m53CashierPinSource => 'PIN used to unlock Cashier';

  @override
  String get m53CashierOwnerReference => 'Use Owner/Management PIN';

  @override
  String get m53CashierOwnPin => 'Use a separate cashier PIN';

  @override
  String get m53CashierPin => 'Cashier PIN';

  @override
  String get m53CashierNewPin => 'New cashier PIN';

  @override
  String get m53CashierOwnerPin => 'Owner/Management PIN';

  @override
  String get m53CashierLocked => 'Cashier locked';

  @override
  String get m53CashierUnlock => 'Unlock Cashier';

  @override
  String get m53CashierUnlockHelp =>
      'Enter the cashier PIN. Unlocking Cashier does not grant management access. Your cart and tender draft are retained.';

  @override
  String get m53CashierOwnerReferenceHelp =>
      'This setting uses the Owner/Management PIN to unlock Cashier only. It does not grant management access or restart the management biometric PIN interval.';

  @override
  String get m53CashierPolicyHelp =>
      'Off by default. The owner can choose a separate cashier PIN or reference the management PIN. The Lock cashier shortcut works whenever enabled. The screen option uses Android lock/noninteractive state; permission dialogs, notifications and briefly switching apps do not by themselves lock Cashier. Cart and tender are retained.';

  @override
  String get m53CashierOwnPinHelp =>
      'A four-digit PIN is required when enabling or switching to a separate cashier PIN. While that PIN is already active, leave both fields empty to retain it. The owner can disable the lock if the cashier PIN is forgotten.';

  @override
  String get m53CashierPinRequired => 'Set up a four-digit cashier PIN first.';

  @override
  String get m53CashierForgotPin => 'Forgot cashier PIN? Owner help';

  @override
  String get m53CashierUsePin => 'Return to cashier PIN';

  @override
  String get m53CashierOwnerDisableHelp =>
      'Only the owner can disable this lock with the Owner/Management PIN. A Warehouse or cashier PIN does not grant this right. Store data is retained.';

  @override
  String get m53CashierDisableConsent =>
      'I am the owner and confirm disabling the cashier lock.';

  @override
  String get m53CashierDisable => 'Disable cashier lock';

  @override
  String get m53CashierScreenUnavailable =>
      'Automatic screen-lock detection is unavailable right now. Use the Lock cashier shortcut; the manual cashier PIN gate still applies.';

  @override
  String get m53QuickAmountsInvalid =>
      'Quick cash amounts must be positive, unique, and contain 1 to 8 values.';

  @override
  String get m53RemoveDenomination =>
      'Remove one note/coin of this denomination';

  @override
  String get m53EditQuickAmounts => 'Edit amounts';

  @override
  String get m53UnclassifiedTender => 'Amount without denomination details';

  @override
  String get m53TenderCompositionRetained =>
      'Denomination details are retained. Manually editing the amount replaces them with an amount without denomination details.';

  @override
  String get m53MemberFieldsInvalid =>
      'Enter a member name (up to 200 characters), a phone number up to 128 characters, and an address up to 4096 characters.';

  @override
  String get m53MemberPhoneRequired =>
      'A phone number is required for a new member.';

  @override
  String get m53MemberPhoneUsed =>
      'Another member already uses this number. Select the correct member or ask the owner to correct the profile.';

  @override
  String get m53MemberRepairRequired =>
      'The owner must complete this member profile before a new credit sale. Existing debts can still be paid.';

  @override
  String get m53MemberNameRequired => 'Enter the member name.';

  @override
  String get m53Members => 'Members';

  @override
  String get m53MemberName => 'Member name';

  @override
  String get m53MemberPhone => 'Member phone number';

  @override
  String get m53MemberAddress => 'Address (optional)';

  @override
  String get m53UseMember => 'Link to a member';

  @override
  String get m53MemberVisits => 'Purchases';

  @override
  String get m53MemberVisitHelp =>
      'Purchases count completed sales that have not been reversed. Debt repayments do not count as new purchases.';

  @override
  String get m53NoMembers => 'No matching members.';

  @override
  String get m53ArchivedMembers => 'Archived members';

  @override
  String get m53ArchiveMember => 'Archive member';

  @override
  String get m53RestoreMember => 'Restore member';

  @override
  String get m53MemberSelected => 'Selected member';

  @override
  String get m53ChangeMember => 'Change member / create new';

  @override
  String get m53MemberSaved => 'Member profile saved.';

  @override
  String get m53MemberSearch => 'Search name or phone number';

  @override
  String get m53MemberCreate => 'Create member';

  @override
  String get m53GuestHelp =>
      'Paid sales may use a guest. Credit sales must select or create a member.';

  @override
  String get m53MemberPhoneHelp =>
      'Use a valid, unique number. Include a country code, such as +62, if it differs from the shop phone region.';

  @override
  String get m53ArchiveMemberHelp =>
      'Archiving hides the member from new sales. History and debts remain, and existing debts can still be paid. The phone number remains linked to this profile.';

  @override
  String get m53Guest => 'Guest';

  @override
  String get m53SearchFrequent => 'Most frequently sold';

  @override
  String get m53SearchRelevance => 'Most relevant';

  @override
  String get m53SearchOrder => 'Result order';

  @override
  String get m53SearchHelpTitle => 'Product search order';

  @override
  String get m53SearchHelp =>
      'Eligible products appear first. An exact code or barcode stays first even when unavailable; unavailable products cannot be added. Most frequently sold counts completed sales containing the product in the last 30 days, then net quantity and search relevance. Cancelled sales are excluded. Multiple units in one sale still count as one sale. Debt repayments are not new sales. Only matching products appear. The snapshot refreshes after a sale/cancellation, when returning to the app, or when the next search is more than 60 seconds later. Use Refresh to update the current results.';

  @override
  String get m53SearchRefresh => 'Refresh results';

  @override
  String get m53SearchMore => 'More results';

  @override
  String get m53CashDrawer => 'Cash drawer and pieces';

  @override
  String get m53CashPolicy => 'Cash recording policy';

  @override
  String get m53CashOff => 'Off';

  @override
  String get m53CashNotes => 'Cashier notes';

  @override
  String get m53CashAudit => 'Owner required audit';

  @override
  String get m53CashAuditHelp =>
      'The owner requires piece counts for cash. Cashiers cannot disable this. Piece counts are cashier declarations, not proof of the physical cash. A difference does not automatically mean misconduct.';

  @override
  String get m53CashNotesHelp =>
      'Open a session to record physical cash voluntarily. Store policy is saved separately. Records remain after closing or a date change.';

  @override
  String get m53CashReasonRequired =>
      'Enter a reason of at most 1,000 characters.';

  @override
  String get m53CashPolicyChanged =>
      'The cash policy changed. Reload and review your choice.';

  @override
  String get m53CashCloseSessionsFirst =>
      'Close the open cash sessions before changing this policy.';

  @override
  String get m53CashAuditRequired =>
      'Recording is required by the owner and cannot be disabled by the cashier.';

  @override
  String get m53CashRecordingOff => 'Cash recording is off.';

  @override
  String get m53CashSessionChanged =>
      'The cash session, date, or settings changed. Reload and review your entries before trying again.';

  @override
  String get m53CashSessionAlreadyOpen =>
      'A cash session is already open today. Reload to view it.';

  @override
  String get m53CashPreviousUnclosed =>
      'A session from another day is still open. Review the warning before opening a new one.';

  @override
  String get m53CashClockChanged =>
      'The device time is earlier than the latest cash record. Check the device time before continuing.';

  @override
  String get m53CashOldSession =>
      'This session belongs to an earlier date or settings. A current count cannot be treated as the physical count from that time.';

  @override
  String get m53CashCountRequired =>
      'Enter the physical piece counts before closing the session.';

  @override
  String get m53CashPiecesUnavailable =>
      'The outgoing pieces are not available in the records. Recount the drawer with a reason or correct the piece details, then try again. The balance has not been reduced.';

  @override
  String get m53CashCompositionRequired =>
      'Active recording requires complete cash piece counts. An amount alone or Exact cash is insufficient.';

  @override
  String get m53CashCompositionMismatch =>
      'The piece total must exactly match the required amount. No automatic rounding is applied.';

  @override
  String get m53CashSessionRequired =>
      'Open today’s cash session and review the opening balance before recording cash.';

  @override
  String get m53CashCountInvalid =>
      'Check the piece counts. Use whole numbers from 0 to 1,000,000.';

  @override
  String get m53CashDeclarationHelp =>
      'Enter the number of pieces you observe for each denomination. The + button adds one note or coin. These are declared counts, not sensor readings.';

  @override
  String get m53CashRequiredTotal => 'Required total';

  @override
  String get m53CashClearCounts => 'Clear counts';

  @override
  String get m53CashPieceCount => 'Piece count';

  @override
  String get m53CashAddPiece => 'Add one piece';

  @override
  String get m53CashIncoming => 'Pieces received';

  @override
  String get m53CashChangeCounts => 'Change pieces';

  @override
  String get m53CashOpeningCounts => 'Opening piece count';

  @override
  String get m53CashObservedCounts => 'Current physical count';

  @override
  String get m53CashRefundCounts => 'Refund pieces';

  @override
  String get m53CashJournalCounts => 'Pieces for this entry';

  @override
  String get m53CashOpeningKnown => 'Opening balance counted';

  @override
  String get m53CashOpeningUnknown => 'Opening balance unknown';

  @override
  String get m53CashUnknownHelp =>
      'Unknown is different from empty. The expected amount is uncertain. Outgoing cash is limited to pieces already counted or recorded as received. Recount with a reason to correct the records.';

  @override
  String get m53CashOpenSession => 'Open cash session';

  @override
  String get m53CashCloseSession => 'Close cash session';

  @override
  String get m53CashRecount => 'Recount and record correction';

  @override
  String get m53CashExpected => 'Expected pieces';

  @override
  String get m53CashLowerBound => 'Minimum pieces already recorded';

  @override
  String get m53CashBalance => 'Recorded piece value';

  @override
  String get m53CashSessionDate => 'Session date';

  @override
  String get m53CashPendingDays => 'Other days have unclosed sessions';

  @override
  String get m53CashPendingHelp =>
      'You can open today’s session while an earlier session is still open. Review the opening balance because the previous balance is not copied.';

  @override
  String get m53CashAcceptPending =>
      'I understand that another day has an unclosed session';

  @override
  String get m53CashNoSession => 'There is no open cash session for today.';

  @override
  String get m53CashSessionClosed =>
      'This session is closed. Its records and counts remain stored.';

  @override
  String get m53CashCashIn => 'Cash in excluding sales';

  @override
  String get m53CashCashOut => 'Cash out';

  @override
  String get m53CashHandover => 'Deposit or cash handover';

  @override
  String get m53CashReason => 'Reason';

  @override
  String get m53CashHistory => 'Session and journal history';

  @override
  String get m53CashDifference => 'Count difference';

  @override
  String get m53CashDifferenceHelp =>
      'A difference compares recorded cash with the declared count. It does not change sales and is not proof of theft.';

  @override
  String get m53CashOwnerException => 'Close without historical count — owner';

  @override
  String get m53CashOwnerExceptionHelp =>
      'Use this when the physical count from an older session is unavailable. The owner PIN and a reason are required. The record is marked unverified, not treated as a zero difference.';

  @override
  String get m53CashSourceDrawer => 'Cash from/to drawer';

  @override
  String get m53CashSourceExternal => 'Outside drawer / noncash';

  @override
  String get m53CashSourceUnknown => 'Legacy payment source unknown';

  @override
  String get m53CashEditReceived => 'Enter or review received pieces';

  @override
  String get m53CashCurrentSession => 'Cash session used';

  @override
  String get m53CashReviewSession => 'Review and use this session';

  @override
  String get m53CashMissingDetails =>
      'The piece details are incomplete. The previous amount is retained until you replace it.';

  @override
  String get m53CashPaymentDeclaration => 'Payment source and details';

  @override
  String get m53CashRefundPieces => 'Refund pieces';

  @override
  String get m53CashDetailsUnknown => 'Details or count unknown';

  @override
  String get m53CashPublicHistoryHelp =>
      'Cashier notes remain available here. The owner opens audit history from Management.';

  @override
  String get m53CashClosingCounts => 'Physical count at closing';

  @override
  String get m53CashReference => 'Reference';

  @override
  String get m53CashSaleAudit => 'Transaction cash details';

  @override
  String get m53CashApplied => 'Applied payment';

  @override
  String get m53CashUnclassified => 'Amount without piece details';

  @override
  String get m53CameraScan => 'Scan with camera';

  @override
  String get m53CameraHelp =>
      'Aim one code at the camera. Review the selected text and tap Use code. Tap Scan again for the next item, including the same code. A product barcode cannot prove that a physical item was scanned only once.';

  @override
  String get m53CameraUnavailable =>
      'The camera is unavailable or could not open. Use manual search or an external scanner.';

  @override
  String get m53CameraInvalidCode =>
      'The code is invalid or its format is unsupported. Use manual entry.';

  @override
  String get m53CameraPermissionDenied =>
      'Camera permission has not been granted. Manual search and external scanners remain available. You can retry after allowing camera access.';

  @override
  String get m53CameraStoreChanged =>
      'The store data was replaced. Close the scanner and reopen it from the current store.';

  @override
  String get m53CameraFeatureOff =>
      'The barcode feature is disabled in store preferences. Manual entry remains available.';

  @override
  String get m53CameraLookupFailed =>
      'The code could not be processed. Review the result and try scanning again.';

  @override
  String get m53CameraStart => 'Start camera';

  @override
  String get m53CameraScanAgain => 'Scan again';

  @override
  String get m53CameraAim => 'Camera active. Aim a code at the scan area.';

  @override
  String get m53CameraPaused =>
      'Scanning is paused until you start or scan again.';

  @override
  String get m53CameraSelectedCode => 'Selected code';

  @override
  String get m53CameraUseCode => 'Use code';

  @override
  String get m53CameraRegisterProduct => 'Register product using the form';

  @override
  String get m53CameraManualFallback =>
      'Back to manual entry / external scanner';

  @override
  String get m53CameraAdded => 'One item added to the cart.';

  @override
  String get m53CameraProductOpened =>
      'Product details opened. Stock is unchanged.';

  @override
  String get m53CameraCodeCopied =>
      'The code was filled in the form. The product has not been saved.';

  @override
  String get m53CameraEquivalentCodes =>
      'A zero-prefixed EAN-13 and UPC-A can use the same bars. Select the exact code text stored for your product; the app does not silently change it.';

  @override
  String get m53ReceiptDrafts => 'Receiving drafts';

  @override
  String get m53ReceiptDraftNew => 'New receiving draft';

  @override
  String get m53ReceiptDraft => 'Receiving draft';

  @override
  String get m53ReceiptDraftSaved => 'Draft saved. Stock has not changed.';

  @override
  String get m53ReceiptDraftNoStockYet =>
      'Scanning and editing change only the draft. Stock changes once when the entire document is confirmed. A product barcode does not identify its physical batch.';

  @override
  String get m53ReceiptDraftPosted =>
      'Receiving confirmed. Stock and history have been recorded.';

  @override
  String get m53ReceiptDraftChanged =>
      'The draft changed or is closed. Reload and review before continuing.';

  @override
  String get m56ReceiptSupplierLocked =>
      'The supplier for this draft cannot be changed.';

  @override
  String get m53ReceiptDraftLimit =>
      'A draft supports up to 100 lines. Finish or split this document.';

  @override
  String get m53ReceiptChooseLine => 'Choose a receiving line or batch';

  @override
  String get m53ReceiptSeparateLine =>
      'Several lines could receive this code. Create a separate line, then enter the correct quantity and batch?';

  @override
  String get m53ReceiptDraftEmpty =>
      'Add at least one product before confirming.';

  @override
  String get m53ReceiptDraftCode =>
      'Exact barcode or SKU (external scanner supported)';

  @override
  String get m53ReceiptDraftAddCode => 'Add 1 base unit';

  @override
  String get m53ReceiptDraftScanAdded =>
      'One base unit added to the draft. Stock has not changed.';

  @override
  String get m53ReceiptDraftConfirm => 'Confirm receiving';

  @override
  String get m53ReceiptDraftConfirmHelp =>
      'Review every quantity, unit, pack size, cost, purchase supplier and expiry. Confirmation posts all lines together; any failed line rolls back the entire posting.';

  @override
  String get m53ReceiptDraftReview => 'Review current product data';

  @override
  String get m53ReceiptDraftReviewHelp =>
      'Refresh product and stock baselines to their current state. Draft input is retained; review prices, units and quantities before confirming again.';

  @override
  String get m53ReceiptDraftCancel => 'Cancel receiving draft';

  @override
  String get m53ReceiptDraftCancelHelp =>
      'Close this draft without changing stock? Cancelled drafts are retained as a record and cannot be edited again.';

  @override
  String get m53ReceiptRegisterUnknown =>
      'This code is not registered. Create a product with opening stock 0, then return to the draft?';

  @override
  String get m53ReceiptNewProductZero =>
      'New products for this draft use opening stock 0. Enter and confirm received quantities in the receiving document.';

  @override
  String get m53ReceiptDraftExistingCost =>
      'The cost already entered in this draft is shown so editing units or quantity does not erase it.';

  @override
  String get m53ReceiptReverseWholeDocument =>
      'This receipt belongs to a complete document. Open it and review all lines before reversing.';

  @override
  String get m53ReceiptDraftReversed =>
      'The entire receipt has been reversed; original records are retained.';

  @override
  String get m53ReceiptDraftReverse => 'Reverse this entire receipt';

  @override
  String get m53ReceiptDraftReverseHelp =>
      'This reverses every line in the document, not just one product. It is allowed only when no later stock or cost mutation depends on it. Original history is retained.';

  @override
  String get m53ReceiptDraftCancelled =>
      'Draft cancelled without posting stock.';

  @override
  String get m53ReceiptStatusPosted => 'Confirmed';

  @override
  String get m53ReceiptStatusCancelled => 'Cancelled';

  @override
  String get m53ReceiptDraftHelp => 'Using this draft';

  @override
  String get m53Stocktakes => 'Stocktake sessions';

  @override
  String get m53Stocktake => 'Stocktake';

  @override
  String get m53StocktakeNew => 'Create stocktake draft';

  @override
  String get m53StocktakeDraft => 'Saved draft · stock unchanged';

  @override
  String get m53StocktakePosted => 'Stock count saved';

  @override
  String get m53StocktakeSystem => 'System stock at baseline';

  @override
  String get m53StocktakePhysical => 'Counted physical quantity';

  @override
  String get m53StocktakeDifference => 'Physical difference';

  @override
  String get m53StocktakeUncounted => 'Not yet counted';

  @override
  String get m53StocktakeEdit => 'Edit physical count';

  @override
  String get m53StocktakeExpiry => 'Observed expiry date';

  @override
  String get m53StocktakeZeroHelp =>
      'Blank means not yet counted. Enter 0 only after checking that the stock is absent.';

  @override
  String get m53StocktakeScan => 'Scan +1 base unit';

  @override
  String get m53StocktakeScanAdded => 'Draft count increased by 1 base unit.';

  @override
  String get m53StocktakeInclude => 'Include without counting';

  @override
  String get m53StocktakeUndo => 'Undo last count';

  @override
  String get m53StocktakePlus => '+1 base unit';

  @override
  String get m53StocktakeMinus => '−1 base unit';

  @override
  String get m53StocktakeZero => 'Set physical count to 0';

  @override
  String get m53StocktakeReset => 'Reset to not counted';

  @override
  String get m53StocktakeHelp => 'Counting guide';

  @override
  String get m53StocktakeHelpBody =>
      'Drafts are saved without changing stock. A barcode identifies a product type, not each unique piece: the same piece can be counted twice. Choose the physical batch when several exist. Not counted is not 0. After a sale, receipt, product or time zone change, review and recount before finalization. Differences may arise from counting errors, unrecorded transactions, damage or other causes; they are not evidence of theft.';

  @override
  String get m53StocktakeBatchHelp =>
      'Choose the correct batch using physical evidence. Quantities here are in base units. Found units retain the observed expiry date, including past dates; costing remains the product moving average.';

  @override
  String get m53StocktakeBatches => 'Batch observations';

  @override
  String get m53StocktakeBatchChoice =>
      'Several batches exist. Choose the physical batch for +1; this scan has not increased the count.';

  @override
  String get m53StocktakeNewBatch => 'Add a found physical batch';

  @override
  String get m53StocktakeRecount => 'Capture new baseline and recount';

  @override
  String get m53StocktakeRecountHelp =>
      'This product’s counts, entered value and undo will be cleared. Stock and batch baselines will be captured again from current data. Count the physical stock again. Stock is unchanged.';

  @override
  String get m53StocktakeRemove => 'Remove product from this draft';

  @override
  String get m53StocktakeValue => 'Total value of all found stock';

  @override
  String get m53StocktakeValueHelp =>
      'System stock started at 0, so no previous average exists. Enter the TOTAL value for the full counted quantity, not a price per piece or pack. Blank means unknown and is allowed only when purchase cost is optional. Zero requires free-cost confirmation. Review the value again if the count changes. This is not a new purchase or supplier debt.';

  @override
  String get m53StocktakeValueDifference => 'Estimated value difference';

  @override
  String get m53StocktakeFinalize => 'Review and finalize stocktake';

  @override
  String get m53StocktakeFinalizeHelp =>
      'Check every product’s baseline, physical count and difference. Stock, batches, value and history update atomically only if the baseline still matches. Results and reason become permanent snapshots. A shortage is not evidence of theft.';

  @override
  String get m53StocktakeCancel => 'Cancel stocktake draft';

  @override
  String get m53StocktakeCancelHelp =>
      'Keep the session as cancelled. Stock is unchanged and previous input remains in the cancelled draft.';

  @override
  String get m53StocktakeEmpty =>
      'No products yet. Scan a code or include a product without entering a count.';

  @override
  String get m53StocktakeRegister =>
      'Product is not registered. Register it with initial stock 0, then include it in the draft and count its physical stock.';

  @override
  String get m53StocktakeChanged =>
      'The stocktake draft or page changed. Reload and review your input before retrying.';

  @override
  String get m53StocktakeConflict =>
      'Stock, product, batches or time zone changed since the baseline. Open the affected product, capture a new baseline and recount. Old input stays saved until you choose to recount.';

  @override
  String get m53StocktakeIncomplete =>
      'Explicitly count every batch before finalizing. Not counted is not 0.';

  @override
  String get m53StocktakeLineLimit =>
      'A draft supports up to 100 products. Continue remaining products in another session.';

  @override
  String get m53StocktakeUntracked =>
      'This product is untracked; sentinel 999 is not physical stock. Use the tracking activation flow if needed.';

  @override
  String get m53StocktakeFrozenBatch =>
      'A baseline batch date cannot be changed by a count. Add a found physical batch if its date differs.';

  @override
  String get m53StocktakeNothingUndo =>
      'No count can be undone. Up to the last 50 count changes are retained.';

  @override
  String get m53StocktakeValueRequired =>
      'Enter the total value of found stock because purchase cost is enabled.';

  @override
  String get m53StocktakeValueReview =>
      'The physical quantity changed after valuation. Review and save the total value for the current count.';

  @override
  String get m53StocktakeValueScope =>
      'This total value applies only when system stock started at 0, every batch is counted and physical quantity is positive.';

  @override
  String get m53StocktakeReviewLine => 'Review count or value';

  @override
  String get m53SupplierTerms => 'Supplier payment terms';

  @override
  String get m53SupplierAllowsCredit => 'Supplier allows payment on credit';

  @override
  String get m53SupplierTermsHelp =>
      'This records the agreement at the store, not automatic supplier approval. It defaults to off. Turning it off only blocks new credit invoices; it does not erase existing debts or payments. Historical receipts are not automatically treated as paid or owed.';

  @override
  String get m53SupplierTermsReadOnly =>
      'Warehouse can view these terms. Only the owner can change them.';

  @override
  String get m53SupplierTermsChanged =>
      'Supplier terms changed. Reload and review your choice before saving.';

  @override
  String get m53SupplierMissing =>
      'Supplier not found. Reload the supplier list.';

  @override
  String get m53SupplierInputInvalid => 'Check the invoice or payment fields.';

  @override
  String get m53SupplierAccessChanged =>
      'Access changed while saving. Unlock and review the result before retrying.';

  @override
  String get m53SupplierInvoiceMissing => 'Invoice not found.';

  @override
  String get m53SupplierInvoiceChanged =>
      'The invoice or list changed. Reload and review before continuing.';

  @override
  String get m53SupplierReceiptMissing =>
      'Receipt not found or contains no items.';

  @override
  String get m53SupplierReceiptNotPurchase =>
      'This document is not a purchase receipt eligible for invoicing.';

  @override
  String get m53SupplierInvoiceSourceMismatch =>
      'Supplier must match the receiving document.';

  @override
  String get m53SupplierInvoiceNeedsSupplier =>
      'Choose a supplier on the document before creating an invoice.';

  @override
  String get m53SupplierArchived =>
      'Supplier is archived. Reactivate it before creating a new invoice.';

  @override
  String get m53SupplierCreditNotAllowed =>
      'This supplier does not allow credit yet. The owner can update supplier terms.';

  @override
  String get m53SupplierDueInvalid =>
      'Credit requires a due date on or after the invoice date.';

  @override
  String get m53SupplierInvoiceCostUnknown =>
      'Complete the costs of all receiving lines to create an invoice. The owner can separately reconcile a historical total if old costs are incomplete.';

  @override
  String get m53SupplierInvoicePrecision =>
      'The source total is finer than one minor currency unit. Review document costs; debt cannot be silently rounded.';

  @override
  String get m53SupplierPaymentInvalid =>
      'Amount must be positive, within the remaining balance, with matching cash details.';

  @override
  String get m53SupplierInvoiceExists =>
      'This receipt already has an active invoice. Open that invoice.';

  @override
  String get m53SupplierPaymentDateInvalid =>
      'Payment date cannot be in the future.';

  @override
  String get m53SupplierPaymentMissing => 'Payment not found.';

  @override
  String get m53SupplierPaymentReversed =>
      'This payment has already been reversed.';

  @override
  String get m53SupplierCashReturnRequired =>
      'Record the cash actually returned to the drawer, with exact pieces and an active cash session.';

  @override
  String get m53SupplierInvoiceDependencies =>
      'Reverse effective payments or credits before voiding the invoice.';

  @override
  String get m53SupplierInvoiceBlocksReceiptReversal =>
      'The owner must void the linked invoice before reversing the receipt.';

  @override
  String get backupSupplierFinanceInvalid =>
      'The archive contains inconsistent supplier invoice, payment or cash relationships.';

  @override
  String get m53SupplierCashOut => 'Cash pieces paid from drawer';

  @override
  String get m53SupplierPaymentConfirm =>
      'Confirm payment already made for this single invoice. The app does not execute transfers.';

  @override
  String get m53SupplierSourcedrawer => 'From cash drawer';

  @override
  String get m53SupplierSourcebank => 'Transfer / bank';

  @override
  String get m53SupplierSourceownerFunds => 'Owner funds';

  @override
  String get m53SupplierPay => 'Record payment';

  @override
  String get m53SupplierPaymentHelp =>
      'Record an actual payment for one invoice. Transfers do not change drawer balance. When cash tracking is active, drawer payments require a session and outgoing pieces.';

  @override
  String get m53SupplierPayRemaining => 'Fill remaining balance';

  @override
  String get m53SupplierPaymentDate => 'Payment date';

  @override
  String get m53SupplierPaymentSource => 'Payment source';

  @override
  String get m53SupplierPaymentReference => 'Payment reference (optional)';

  @override
  String get m53SupplierPaymentNote => 'Payment note (optional)';

  @override
  String get m53SupplierInitialActual => 'Initial payment confirmed by owner';

  @override
  String get m53SupplierInvoiceConfirm =>
      'Save an invoice from this document? Existing stock is not received again. For a new draft, receipt and invoice are posted together.';

  @override
  String get m53SupplierInvoiceNew => 'Create / reconcile invoice';

  @override
  String get m53SupplierInvoiceHelp =>
      'Invoicing is optional. Its value follows document costs. Cash terms alone do not prove payment; only actual payments reduce the balance.';

  @override
  String get m53SupplierHistoricalHelp =>
      'The historical document has no supplier or incomplete item costs. Only the owner can confirm the supplier, financial total and reconciliation reason. This does not complete HPP or guess per-item cost allocations.';

  @override
  String get m53SupplierInvoiceNumber => 'Invoice number (optional)';

  @override
  String get m53SupplierInvoiceDate => 'Invoice date';

  @override
  String get m53SupplierInvoiceTerms => 'Payment terms';

  @override
  String get m53SupplierTermsCash => 'Cash / paid in full';

  @override
  String get m53SupplierTermsCredit => 'Credit / partial payment';

  @override
  String get m53SupplierDue => 'Due date';

  @override
  String get m53SupplierReportedInitial => 'Reported paid amount (optional)';

  @override
  String get m53SupplierReportedHelp =>
      'This reported amount is not an actual payment and does not reduce debt. The owner must separately confirm an actual payment.';

  @override
  String get m53SupplierBillingCostsHelp =>
      'Costs are shown for invoicing even when purchase prices are hidden. Tap a line to complete costs.';

  @override
  String get m53SupplierReceiveInvoice =>
      'Confirm receipt + invoice (optional)';

  @override
  String get m53SupplierInvoices => 'Supplier invoices';

  @override
  String get m53SupplierUnreconciled => 'Unreconciled receipts';

  @override
  String get m53SupplierFilterall => 'All invoices';

  @override
  String get m53SupplierFilteropen => 'Open balance';

  @override
  String get m53SupplierFilterpaid => 'Paid';

  @override
  String get m53SupplierFilteroverdue => 'Overdue';

  @override
  String get m53SupplierStatusunpaid => 'Unpaid';

  @override
  String get m53SupplierStatuspartial => 'Partly paid';

  @override
  String get m53SupplierStatuspaid => 'Paid';

  @override
  String get m53SupplierStatusvoided => 'Voided';

  @override
  String get m53SupplierNext => 'Next page';

  @override
  String get m53SupplierFirst => 'Back to first page';

  @override
  String get m53SupplierEmpty => 'No documents match this filter.';

  @override
  String get m53SupplierPaid => 'Effective payments';

  @override
  String get m53SupplierCredit => 'Applied credit';

  @override
  String get m53SupplierRemaining => 'Remaining balance';

  @override
  String get m53SupplierDueToday => 'Due today';

  @override
  String get m53SupplierNotDue => 'Not due yet';

  @override
  String get m53SupplierOverdue => 'Past due';

  @override
  String get m53SupplierInvoiceVoid => 'Cancel invoice';

  @override
  String get m53SupplierAmendDue => 'Amend due date with reason';

  @override
  String get m53SupplierPayments => 'Payment history';

  @override
  String get m53SupplierReversePayment => 'Cancel supplier payment';

  @override
  String get m53SupplierPaymentReversedLabel => 'Payment reversed';

  @override
  String get m53SupplierCashReturned => 'Cash pieces actually returned';

  @override
  String get m53SupplierCorrectionHelp =>
      'Corrections append a new trace. Enter a reason before voiding, reversing payment or changing the due date.';

  @override
  String get m53SupplierRetryPayment => 'Retry the same payment';

  @override
  String get m53SupplierCancelPendingPayment => 'Discard pending payment input';

  @override
  String get m53SupplierItems => 'Source document items';

  @override
  String get m53SupplierSummaryScope =>
      'All active invoices for this supplier, current balance; effective payments net of reversals. Unreconciled receipts are separate.';

  @override
  String get m53SupplierPurchases => 'Gross invoiced purchases';

  @override
  String get m53ReturnSourceUnavailable =>
      'The source receipt, item or batch cannot be traced for this return. Do not guess a batch; review the source document.';

  @override
  String get m53ReturnSupplierRequired =>
      'The historical document has no supplier. The owner must explicitly reconcile its supplier before a return can be created.';

  @override
  String get m53ReturnQuantityInvalid =>
      'Quantity must be positive and within the source quantity still eligible for return.';

  @override
  String get m53ReturnStockUnavailable =>
      'The source batch has insufficient physical stock for this return.';

  @override
  String get m53ReturnChanged =>
      'The return draft, document or list changed. Reload and review before continuing.';

  @override
  String get m53ReturnLimit =>
      'A return document is limited to 100 lines. Create another document for additional items.';

  @override
  String get m53ReturnLineExists =>
      'This source item is already in the draft. Tap its line to change the quantity.';

  @override
  String get m53ReturnEmpty => 'Add at least one item from the source receipt.';

  @override
  String get m53ReturnConflict =>
      'Stock or product data changed since the line was selected. Review the quantity and balance before confirming; stock is not overwritten.';

  @override
  String get m53ReturnAlreadyReversed =>
      'This return document has already been reversed.';

  @override
  String get m53ReturnCreditDependency =>
      'This return has approved supplier credit. The owner must resolve credit reversal and its allocations first.';

  @override
  String get m53ReturnReversalDependency =>
      'Stock or batch changes occurred after this return. An exact reversal is unavailable; review the history and goods.';

  @override
  String get m53ReturnBlocksReceiptReversal =>
      'This receipt has an active physical return. Resolve a valid return reversal before reversing the receipt.';

  @override
  String get backupSupplierReturnsInvalid =>
      'The archive contains inconsistent supplier return sources, batches, values or event order.';

  @override
  String get m53SupplierReturn => 'Return to supplier';

  @override
  String get m53SupplierReturns => 'Supplier returns';

  @override
  String get m53ReturnQuantity => 'Return quantity (base units)';

  @override
  String get m53ReturnConfirmHelp =>
      'Confirm the entire return document? Source batch stock will be removed at its current average inventory value. This return is not yet approved credit or incoming money.';

  @override
  String get m53ReturnUndoHelp =>
      'Reverse this entire return with the entered reason? This requires no dependent stock changes or credit. History is retained and customer sales are not cancelled.';

  @override
  String get m53ReturnNoAutomaticCredit =>
      'Physical returns and supplier credit approval are separate events. Returning goods does not automatically reduce debt or add drawer cash.';

  @override
  String get m53ReturnStatusdraft => 'Return draft — stock unchanged';

  @override
  String get m53ReturnStatusposted => 'Return posted';

  @override
  String get m53ReturnStatuscancelled => 'Return draft cancelled';

  @override
  String get m53ReturnUntrackedHelp =>
      'Untracked: physical balance not validated';

  @override
  String get m53ReturnSaveReason => 'Save reason to draft';

  @override
  String get m53ReturnConfirm => 'Confirm physical return';

  @override
  String get m53ReturnReview => 'Review draft balances and quantities';

  @override
  String get m53ReturnCancel => 'Cancel return draft';

  @override
  String get m53ReturnCancelHelp =>
      'Cancel this draft? Stock is unchanged and the draft remains recorded as cancelled.';

  @override
  String get m53ReturnSourceItems => 'Choose items from the source receipt';

  @override
  String get m53ReturnEligible => 'Still eligible for return';

  @override
  String get m53ReturnPhysicalAvailable => 'Available in source batch';

  @override
  String get m53ReturnReversed => 'Return reversed';

  @override
  String get m53ReturnPendingCredit =>
      'Physical return recorded; credit value not approved';

  @override
  String get m53ReturnInventoryValue => 'Inventory value removed';

  @override
  String get m53ReturnUndo => 'Reverse return with reason';

  @override
  String get m53ReturnListdrafts => 'Return drafts';

  @override
  String get m53ReturnListposted => 'Return history';

  @override
  String get m53ReturnListreceipts => 'Source receipts';

  @override
  String get m53ReturnChooseReceipt => 'Create a draft from this receipt';

  @override
  String get m53CreditMissing => 'Supplier credit not found.';

  @override
  String get m53CreditChanged =>
      'The credit balance or history changed. Reload and review before continuing.';

  @override
  String get m53CreditReturnUnavailable =>
      'The physical return is unavailable or reversed. New credit cannot be approved.';

  @override
  String get m53CreditAlreadyApproved =>
      'This return already has approved credit. Open that credit.';

  @override
  String get m53CreditDateInvalid =>
      'Check the date. It cannot be in the future or before the approval or original reversed event.';

  @override
  String get m53CreditAmountInvalid =>
      'Amount must be positive and within both available credit and the target invoice balance.';

  @override
  String get m53CreditTargetInvalid =>
      'Choose an active invoice for the same supplier and currency.';

  @override
  String get m53CreditAllocationMissing => 'Credit allocation not found.';

  @override
  String get m53CreditAllocationReversed => 'Credit allocation reversed.';

  @override
  String get m53CreditDependencies =>
      'Reverse effective allocations and refunds before reversing credit approval.';

  @override
  String get m53CreditRefundMissing => 'Supplier refund not found.';

  @override
  String get m53CreditRefundReversed =>
      'This refund has already been reversed.';

  @override
  String get m53CreditCashOutRequired =>
      'Enter the cash pieces actually sent back to the supplier from an active drawer session.';

  @override
  String get backupSupplierCreditInvalid =>
      'The archive contains inconsistent supplier credit approvals, allocations, refunds or balances.';

  @override
  String get m53CreditApprove => 'Approve supplier credit value';

  @override
  String get m53CreditApproveConfirm =>
      'Confirm the value actually approved by the supplier? This is separate from inventory removed. Allocation to the original invoice is posted together, without automatically receiving money.';

  @override
  String get m53CreditAppliedNow => 'Applied to original invoice now';

  @override
  String get m53CreditAvailable => 'Unallocated credit';

  @override
  String get m53CreditApprovalHelp =>
      'Enter a value and reason based on supplier approval, not an estimated goods price. It may differ from inventory removed. Allocation is capped by the original invoice balance; excess stays unallocated.';

  @override
  String get m53CreditNoInvoice =>
      'No active original invoice exists. Approved credit is kept separately for later allocation or refund.';

  @override
  String get m53CreditApprovedValue => 'Approved credit value';

  @override
  String get m53CreditApprovalDate => 'Supplier approval date';

  @override
  String get m53CreditAgreementReason => 'Reason / supplier agreement evidence';

  @override
  String get m53SupplierCredits => 'Supplier credits and refunds';

  @override
  String get m53CreditRefund => 'Record refund received';

  @override
  String get m53CreditAllocate => 'Apply to one invoice';

  @override
  String get m53CreditCashReceived => 'Refund cash pieces received in drawer';

  @override
  String get m53CreditRefundConfirm =>
      'Record refund money already received from the supplier? This uses available credit, not a new supplier payment or an automatic transfer.';

  @override
  String get m53CreditAllocateConfirm =>
      'Apply credit to the selected single invoice? No money or stock is moved.';

  @override
  String get m53CreditRefundHelp =>
      'Record only money actually received from the supplier. Refunded credit cannot also be allocated to invoices. Bank transfers do not change drawer balance.';

  @override
  String get m53CreditAllocateHelp =>
      'One allocation targets one invoice for the same supplier. Both balances are rechecked at confirmation. This allocation does not pay drawer cash.';

  @override
  String get m53CreditRefundAmount => 'Refund amount received';

  @override
  String get m53CreditAllocationAmount => 'Credit amount applied';

  @override
  String get m53CreditFillMaximum => 'Fill available maximum';

  @override
  String get m53CreditRefundDate => 'Refund receipt date';

  @override
  String get m53CreditAllocationDate => 'Credit allocation date';

  @override
  String get m53CreditRefundDestination => 'Destination of received money';

  @override
  String get m53CreditDestinationdrawer => 'Into cash drawer';

  @override
  String get m53CreditDestinationbank => 'Received through bank';

  @override
  String get m53CreditDestinationownerFunds =>
      'Received by owner outside drawer';

  @override
  String get m53CreditDrawerOff =>
      'Drawer tracking is off. The refund amount is recorded, but no drawer pieces or balance are created. Open cash settings to track pieces and a drawer session.';

  @override
  String get m53CreditSummaryScope =>
      'All effective credits for this supplier, current balance, separated by currency. Reversed approvals remain in the list history.';

  @override
  String get m53CreditSummaryapproved => 'Total effective approved credit';

  @override
  String get m53CreditSummaryallocated => 'Effective credit applied';

  @override
  String get m53CreditSummaryrefunded => 'Effective refunds received';

  @override
  String get m53CreditSummaryavailable => 'Unallocated credit';

  @override
  String get m53CreditReversed => 'Credit approval reversed';

  @override
  String get m53CreditChooseInvoice => 'Choose one target invoice';

  @override
  String get m53CreditReverseAllocation => 'Reverse credit allocation';

  @override
  String get m53CreditCashSentBack => 'Cash pieces sent back to supplier';

  @override
  String get m53CreditReverseRefund => 'Reverse received refund';

  @override
  String get m53CreditReverse => 'Reverse credit approval';

  @override
  String get m53CreditAllocations => 'Credit allocation history';

  @override
  String get m53CreditRefunds => 'Supplier refund history';

  @override
  String get m53CreditRefundReversedLabel => 'Refund reversed';

  @override
  String get m53CreditApprovedStatus =>
      'Credit value approved; review its allocations and balance';

  @override
  String get m53VisitMissing => 'Visit plan not found.';

  @override
  String get m53VisitInputInvalid =>
      'Check the visit time and note (up to 1,000 characters).';

  @override
  String get m53VisitChanged =>
      'The plan or reminder preference changed. Reload before continuing.';

  @override
  String get backupSupplierScheduleInvalid =>
      'The archive contains inconsistent supplier plans or reminder preferences.';

  @override
  String get m53ReminderUnavailable =>
      'Reminders are unavailable. Plans and invoices remain saved; check notification permission and battery restrictions.';

  @override
  String get m53SupplierSchedules => 'Supplier plans and reminders';

  @override
  String get m53SupplierReminderHelp =>
      'H-1 reminders at 09:00 shop time depend on Android permission and restrictions and may be delayed. Past H-1 targets are not sent as catch-up alerts. General notifications can be enabled in Reminder settings.';

  @override
  String get m53ReminderPermissionSettings => 'Reminder settings';

  @override
  String get m53DueReminderList => 'Invoices with due dates';

  @override
  String get m53VisitAdd => 'Add visit plan';

  @override
  String get m53VisitFilter => 'Visit status';

  @override
  String get m53VisitStatusplanned => 'Planned';

  @override
  String get m53VisitStatuscompleted => 'Completed';

  @override
  String get m53VisitStatuscancelled => 'Cancelled';

  @override
  String get m53VisitStatusall => 'All statuses';

  @override
  String get m53VisitEmpty => 'No visit plans match this selection.';

  @override
  String get m53VisitAttention =>
      'Needs attention: the H-1 target has passed. Review the visit date and status.';

  @override
  String get m53VisitReview => 'Review visit plan';

  @override
  String get m53VisitNoPosting =>
      'A visit plan does not create a receipt, invoice or payment. This date is separate from invoice due dates.';

  @override
  String get m53VisitDate => 'Visit date';

  @override
  String get m53VisitTime => 'Visit time (optional)';

  @override
  String get m53VisitNoTime => 'No specific time';

  @override
  String get m53VisitClearTime => 'Clear visit time';

  @override
  String get m53VisitReminder => 'Remind me H-1 before the visit';

  @override
  String get m53VisitNote => 'Visit note (optional)';

  @override
  String get m53DueAttentionHelp =>
      'These invoices still have a balance. Invoices due today or overdue need attention even if a reminder was not shown. Partial payment keeps the reminder; full settlement cancels it.';

  @override
  String get m53DueReminderEmpty =>
      'No invoices with due dates have an outstanding balance.';

  @override
  String get m53DueReminder => 'Remind me H-1 before payment is due';

  @override
  String get m53ReminderDueTitle => 'Supplier payment due tomorrow';

  @override
  String get m53ReminderVisitTitle => 'Supplier visit tomorrow';

  @override
  String m53ReminderPrivateBody(String supplier) {
    return '$supplier · Open with management access.';
  }

  @override
  String get m53VisitNextDate => 'Next planned visit date';

  @override
  String get m53VisitNoFuture => 'No plans for today or a later date';

  @override
  String get m53Labels => 'Product QR labels';

  @override
  String get m53LabelHelp =>
      'QR contains a stable SkyBee product identity even after its name, SKU or price changes. Existing barcodes still work. Physical scanners must support QR (2D).';

  @override
  String get m53LabelPrinterSettings => 'Connect or configure printer';

  @override
  String get m53LabelPrinter => 'Label printer';

  @override
  String get m53LabelProtocol => 'Command language supported by the printer';

  @override
  String get m53LabelwidthMm => 'Label width (mm)';

  @override
  String get m53LabelheightMm => 'Label height (mm)';

  @override
  String get m53LabelgapMm => 'Inter-label gap (mm)';

  @override
  String get m53LabeloffsetXmm => 'Right offset (mm)';

  @override
  String get m53LabeloffsetYmm => 'Down offset (mm)';

  @override
  String get m53LabelmoduleDots => 'QR module size (4–12 printer dots)';

  @override
  String get m53Labelfeed => 'Trailing feed for continuous paper (0–8 lines)';

  @override
  String get m53Labelcopies => 'Label copies (1–100)';

  @override
  String get m53LabelPrice => 'Show current retail price';

  @override
  String get m53LabelGap => 'Use gap label media';

  @override
  String get m53LabelGapAck =>
      'I have confirmed this printer advances gap labels with the selected protocol and media size.';

  @override
  String get m53LabelMediaHelp =>
      'Label settings are separate from receipts. QR uses a four-module white margin and integer modules of at least four dots. Media that is too small is rejected. Test one label first; physical dimensions depend on the printer specifications. No automatic calibration is performed.';

  @override
  String get m53LabelSaveProfile => 'Save label settings';

  @override
  String get m53LabelPreview => 'Preview label';

  @override
  String get m53LabelTotalMedia => 'Media including feed/gap';

  @override
  String get m53LabelPrint => 'Send labels to printer';

  @override
  String get m53LabelPaperWarning =>
      'Sent data does not prove a label printed. Check the paper and scan the QR. A new job may produce additional labels, especially when the previous delivery is unknown.';

  @override
  String get m53LabelNewJob => 'Create a new label job';

  @override
  String get m53LabelPrinterMissing => 'Select and save a printer first.';

  @override
  String get m53LabelProfileChanged =>
      'Label settings changed. Reopen this screen to load the current version.';

  @override
  String get m53LabelProductChanged =>
      'Product details changed. Review a fresh preview before printing.';

  @override
  String get m53LabelCopiesInvalid => 'Label copies must be between 1 and 100.';

  @override
  String get m53LabelProfileInvalid =>
      'Label size, offsets, QR module size or feed are invalid.';

  @override
  String get m53LabelGapUnsupported =>
      'Select TSPL or ESC/POS raster and confirm that the printer supports gap labels with that protocol.';

  @override
  String get m53LabelprintableWidthMm => 'Printable width (mm)';

  @override
  String get m53LabelPrintableWidthHelp =>
      'Leave blank to use the full label width.';

  @override
  String get m53LabelWidthExceeded =>
      'The label or its printable area is too wide for the selected printer.';

  @override
  String get m53LabelDoesNotFit =>
      'The label content does not fit. Increase media size or reduce offsets/optional price. QR modules are never automatically shrunk.';

  @override
  String get m53LabelSnapshotInvalid =>
      'The label snapshot is invalid. Create a new job from valid product details.';

  @override
  String get backupLabelProfileInvalid =>
      'The backup contains invalid label settings.';

  @override
  String get m53LabelResume => 'Continue the same label job';

  @override
  String get m53LabelTspl => 'TSPL (continuous or confirmed gap media)';

  @override
  String get m53LabelIdentityInvalid =>
      'This product identity is not supported for QR labels. Product data was not changed.';

  @override
  String get m53ReceiptPolicy => 'Receipt policy';

  @override
  String get m53ReceiptPolicyRequired =>
      'Require a receipt before the next sale';

  @override
  String get m53ReceiptPolicyHelp =>
      'Off by default. When enabled as a sale is saved, the cashier remains on its receipt until paper output is confirmed or the owner approves a single-sale exception. Stock, debt and money are committed once even if the printer fails. Disabling the policy affects future sales; existing obligations still need resolution.';

  @override
  String get m53ReceiptRequiredPending =>
      'This sale’s receipt is still required. Inspect and confirm the paper, explicitly print a copy, or request an owner exception before the next basket.';

  @override
  String get m53ReceiptPolicyUnavailable =>
      'Update SkyBee to configure receipt rules.';

  @override
  String get m53ReceiptPolicyChanged =>
      'The receipt policy changed. Reload settings before saving.';

  @override
  String get m53ReceiptNotPending =>
      'This sale is no longer waiting for receipt fulfillment. Reload the receipt.';

  @override
  String get m53ReceiptConfirmationUnavailable =>
      'This job cannot confirm the receipt. Use a receipt delivery for the same sale; label, calibration and failed deliveries do not qualify.';

  @override
  String get m53ReceiptPaperQuestion => 'Has the receipt printed?';

  @override
  String get m53ReceiptPaperInspect =>
      'Inspect this sale’s paper receipt yourself. Successful writes, ACK or sent status do not prove paper delivery. This confirmation is an operator statement, not automatic physical verification by the printer.';

  @override
  String get m53ReceiptPaperYes => 'Yes, I inspected the paper receipt';

  @override
  String get m53ReceiptPaperHelp =>
      'Unknown delivery never retries automatically. Confirm only after paper actually comes out, including from an earlier attempt. If the printer is broken or out of paper, the owner may approve a single-sale exception with a reason.';

  @override
  String get m53ReceiptOperatorConfirmed =>
      'The operator confirmed the receipt after inspecting the paper.';

  @override
  String get m53ReceiptOwnerExcepted =>
      'The owner approved a receipt exception for this sale only.';

  @override
  String get m53ReceiptException => 'Request a single-sale receipt exception';

  @override
  String get m53ReceiptExceptionHelp =>
      'The sale is already saved. This exception does not cancel, charge again or change stock/debt/money. Enter a reason, then ask the owner to authenticate again to approve this sale only. The reason and approval are recorded; the owner session is locked again after the action.';

  @override
  String get m53ReceiptExceptionReason => 'Exception reason';

  @override
  String get m53ReceiptExceptionReasonRequired =>
      'Enter an exception reason, up to 1000 characters.';

  @override
  String get m53ReceiptExceptionAuthenticate =>
      'Authenticate the owner and approve once';

  @override
  String get backupReceiptPolicyInvalid =>
      'The backup contains invalid receipt policy, obligation or confirmation records.';

  @override
  String get m53OperationalReports => 'Inventory and supplier reports';

  @override
  String get m53OperationalReportChanged =>
      'Data, access or shop day changed. Reload the report.';

  @override
  String get m53OpInvoiceLevel => 'Per invoice';

  @override
  String get m53OpSearch => 'Search text containing';

  @override
  String get m53OpApply => 'Apply / reload';

  @override
  String get m53OpAllDates => 'All dates';

  @override
  String get m53OpCaptured => 'Snapshot captured';

  @override
  String get m53OpWholeScope => 'Summary of the entire filtered scope';

  @override
  String get m53OpNoComparison => 'No comparison data yet';

  @override
  String get m53OpEmpty => 'No matching data';

  @override
  String get m53OpUnassigned => 'Unassigned category / supplier or whole store';

  @override
  String get m53OpNextPage => 'Next page (20 rows)';

  @override
  String get m53OpFirstPage => 'Return to first page';

  @override
  String get m53OpCashAudit => 'Cash history and audit';

  @override
  String get m53OpCashPolicy => 'Mandatory cash audit policy';

  @override
  String get m53OpAssumptions => 'Basis, coverage and calculation limits';

  @override
  String get m53OpNoSupplier => 'No supplier';

  @override
  String get m53OpNoCategory => 'No category';

  @override
  String get m53OpAppliedSearch => 'Applied search';

  @override
  String get m53OpSectionPotential => 'Potential stock retail value';

  @override
  String get m53OpSectionVariance => 'Stock variance / indication of shortage';

  @override
  String get m53OpSectionSupplierInvoices => 'Current supplier balances';

  @override
  String get m53OpSectionSupplierPayments => 'Supplier payments during period';

  @override
  String get m53OpSectionSupplierCredits => 'Current supplier credits';

  @override
  String get m53OpSectionSupplierRefunds => 'Supplier refunds during period';

  @override
  String get m53OpSectionUnreconciled => 'Unreconciled receipts';

  @override
  String get m53OpSectionPendingReturns => 'Returns awaiting credit approval';

  @override
  String get m53OpHelpPotential =>
      'Tracked saleable stock × current retail price. Estimated stock gross profit deducts allocated average carrying cost. Known cost/profit subtotals exclude incomplete costs. Archived, expired and untracked products are separate. This is not a forecast, net profit or realized sales; cart promotions, wholesale, charges, tax and operating costs are excluded. Supplier grouping uses one optional primary supplier per product. Filtering includes all matching master associations. Results from different supplier filters may contain the same product. Receiving history records the actual supplier. Cross-unit quantities count base units; compare individual products.';

  @override
  String get m53OpHelpVariance =>
      'Posted stocktake snapshots only, not current balances. Shortages may reflect counting errors, unrecorded transactions, damage or other causes; they are not evidence of theft. Uncounted lines and untracked stock are not losses. Inventory adjustment values remain separate from sales and sale cost.';

  @override
  String get m53OpHelpSupplierInvoices =>
      'CURRENT balances, not historical balances at a date. Purchases, effective payments and applied credits use active invoices. Overdue amounts are part of open balances, not an additional total; missing due dates are not overdue. Currencies stay separate. Unreconciled receipts and unapproved returns are separate, not inferred debt/credit. Search supplier names or invoice numbers.';

  @override
  String get m53OpHelpSupplierPayments =>
      'Original payments use the operator-entered payment date. Reversals use their recorded time in the shop timezone. Old payments remain in their original period after a later reversal. Owner funds, bank and drawer are separate; these are not all store cash. This period does not alter current debt balances or sale cost.';

  @override
  String get m53OpHelpSupplierCredits =>
      'Active credit approvals: effective allocations and refunds reduce available credit. Available credit is not a payment or a debt deduction until allocated.';

  @override
  String get m53OpHelpSupplierRefunds =>
      'Actual refunds and reversals use operator-entered event dates. Bank, drawer and owner funds stay separate. These do not create sales or sale cost.';

  @override
  String get m53OpHelpUnreconciled =>
      'Actual purchase receipts without an active invoice. Opening stock, tracking transitions and reversed receipts are excluded. Document counts are not estimated debt.';

  @override
  String get m53OpHelpPendingReturns =>
      'Active physical returns without active credit approval. Known carrying values are inventory adjustments only, not approved credit or debt reductions.';

  @override
  String get m53OpGroupProduct => 'Per product';

  @override
  String get m53OpGroupCategory => 'Per category';

  @override
  String get m53OpGroupSupplier => 'Per supplier';

  @override
  String get m53OpGroupStore => 'Whole store';

  @override
  String get m53OpBalanceAll => 'All invoices';

  @override
  String get m53OpBalanceOpen => 'Open balances';

  @override
  String get m53OpBalanceFuture => 'Not yet due';

  @override
  String get m53OpBalanceToday => 'Due today';

  @override
  String get m53OpBalanceOverdue => 'Overdue';

  @override
  String get m53OpBalancePaid => 'Paid';

  @override
  String get m53OpBalanceNoDue => 'Open without due date';

  @override
  String get m53OpFieldProductCount => 'Product count';

  @override
  String get m53OpFieldTrackedProductCount => 'Tracked products';

  @override
  String get m53OpFieldUntrackedProductCount =>
      'Cannot calculate: stock quantity is untracked';

  @override
  String get m53OpFieldSaleableQuantity => 'Saleable quantity';

  @override
  String get m53OpFieldExcludedQuantity => 'Excluded quantity';

  @override
  String get m53OpFieldExpiredQuantity => 'Expired quantity';

  @override
  String get m53OpFieldArchivedProductCount => 'Archived products';

  @override
  String get m53OpFieldPotentialMinor => 'Potential stock retail value';

  @override
  String get m53OpFieldKnownCostMicros => 'Known related cost subtotal';

  @override
  String get m53OpFieldKnownExcludedCostMicros =>
      'Known excluded stock cost subtotal';

  @override
  String get m53OpFieldKnownCostQuantity =>
      'Saleable quantity with complete costs';

  @override
  String get m53OpFieldKnownGrossMicros =>
      'Estimated stock gross profit: known cost subtotal';

  @override
  String get m53OpFieldUnknownCostProductCount =>
      'Saleable products with incomplete costs';

  @override
  String get m53OpFieldUnknownCostQuantity =>
      'Saleable quantity with incomplete costs';

  @override
  String get m53OpFieldUnknownExcludedQuantity =>
      'Excluded quantity with incomplete costs';

  @override
  String get m53OpFieldUncountedLineCount => 'Uncounted lines, not losses';

  @override
  String get m53OpFieldComparisonLineCount => 'Valid comparison lines';

  @override
  String get m53OpFieldBaselineQuantity => 'System quantity at baseline';

  @override
  String get m53OpFieldPhysicalQuantity => 'Final physical quantity';

  @override
  String get m53OpFieldDeltaQuantity => 'Quantity variance (physical − system)';

  @override
  String get m53OpFieldShortageQuantity => 'Shortage quantity';

  @override
  String get m53OpFieldSurplusQuantity => 'Surplus quantity';

  @override
  String get m53OpFieldKnownDeltaMicros => 'Known value variance subtotal';

  @override
  String get m53OpFieldKnownBaselineMicros => 'Known baseline value subtotal';

  @override
  String get m53OpFieldKnownFinalMicros => 'Known final value subtotal';

  @override
  String get m53OpFieldUnknownValueLineCount => 'Lines with incomplete values';

  @override
  String get m53OpFieldInvoiceCount => 'Invoice count';

  @override
  String get m53OpFieldPurchaseMinor => 'Total invoiced purchases';

  @override
  String get m53OpFieldEffectivePaymentMinor => 'Total effective payments';

  @override
  String get m53OpFieldAppliedCreditMinor => 'Applied credits / returns';

  @override
  String get m53OpFieldRemainingMinor => 'Total open debt';

  @override
  String get m53OpFieldOpenInvoiceCount => 'Open invoices';

  @override
  String get m53OpFieldNoDueMinor => 'Balance without due date';

  @override
  String get m53OpFieldDueTodayMinor => 'Balance due today';

  @override
  String get m53OpFieldFutureMinor => 'Balance not yet due';

  @override
  String get m53OpFieldOverdueMinor => 'Overdue balance';

  @override
  String get m53OpFieldOverdue17Minor => 'Overdue 1–7 days';

  @override
  String get m53OpFieldOverdue830Minor => 'Overdue 8–30 days';

  @override
  String get m53OpFieldOverdueOver30Minor => 'Overdue >30 days';

  @override
  String get m53OpFieldPaidInvoiceCount => 'Paid invoices';

  @override
  String get m53OpFieldPaymentMinor => 'Original period payments';

  @override
  String get m53OpFieldPaymentReversalMinor => 'Period payment reversals';

  @override
  String get m53OpFieldNetPaymentMinor => 'Net period payments';

  @override
  String get m53OpFieldEventCount => 'Event count';

  @override
  String get m53OpFieldRefundMinor => 'Original period refunds';

  @override
  String get m53OpFieldRefundReversalMinor => 'Period refund reversals';

  @override
  String get m53OpFieldNetRefundMinor => 'Net period refunds';

  @override
  String get m53OpFieldCreditCount => 'Active credit approvals';

  @override
  String get m53OpFieldApprovedCreditMinor => 'Approved credit';

  @override
  String get m53OpFieldAllocatedCreditMinor => 'Allocated credit';

  @override
  String get m53OpFieldRefundedCreditMinor => 'Effective refunded credit';

  @override
  String get m53OpFieldAvailableCreditMinor => 'Available credit';

  @override
  String get m53OpFieldUnreconciledReceiptCount => 'Unreconciled receipts';

  @override
  String get m53OpFieldPendingReturnLineCount => 'Unapproved return lines';

  @override
  String get m53OpFieldPendingReturnQuantity => 'Unapproved return quantity';

  @override
  String get m53OpFieldKnownPendingCarryingMicros =>
      'Known return carrying subtotal (not credit)';

  @override
  String get m53OpFieldUnknownPendingValueLineCount =>
      'Return lines with incalculable value';

  @override
  String get m53OpFieldPaymentDrawerMinor => 'Net payments: drawer';

  @override
  String get m53OpFieldPaymentBankMinor => 'Net payments: bank';

  @override
  String get m53OpFieldPaymentOwnerFundsMinor => 'Net payments: owner funds';

  @override
  String get m53OpFieldRefundDrawerMinor => 'Net refunds: drawer';

  @override
  String get m53OpFieldRefundBankMinor => 'Net refunds: bank';

  @override
  String get m53OpFieldRefundOwnerFundsMinor => 'Net refunds: owner funds';

  @override
  String get m53OpDetailProductId => 'Product ID';

  @override
  String get m53OpDetailSku => 'SKU';

  @override
  String get m53OpDetailBarcode => 'Legacy code';

  @override
  String get m53OpDetailCategory => 'Product master category';

  @override
  String get m53OpDetailSupplier => 'Master / document supplier';

  @override
  String get m53OpDetailSupplierId => 'Supplier ID';

  @override
  String get m53OpDetailBaseUnit => 'Base unit';

  @override
  String get m53OpDetailRetailPriceMinor => 'Retail price';

  @override
  String get m53OpDetailStockTracking => 'Stock tracking';

  @override
  String get m53OpDetailArchived => 'Archived (1=yes)';

  @override
  String get m53OpDetailStocktakeId => 'Stocktake ID';

  @override
  String get m53OpDetailOperationId => 'Inventory operation';

  @override
  String get m53OpDetailPostedAt => 'Posted time';

  @override
  String get m53OpDetailReason => 'Reason';

  @override
  String get m53OpDetailActorRole => 'Actor role';

  @override
  String get m53OpDetailBaselineAt => 'Baseline time';

  @override
  String get m53OpDetailBaselineEpoch => 'Baseline epoch';

  @override
  String get m53OpDetailBaselineQuantity => 'Baseline quantity';

  @override
  String get m53OpDetailFinalQuantity => 'Final physical quantity';

  @override
  String get m53OpDetailSnapshotZone => 'Snapshot timezone';

  @override
  String get m53OpDetailInvoiceId => 'Invoice ID';

  @override
  String get m53OpDetailInvoiceDate => 'Invoice date';

  @override
  String get m53OpDetailDueDate => 'Due date';

  @override
  String get m53OpDetailDaysOverdue => 'Days overdue';

  @override
  String get m53OpDetailStatus => 'Status';

  @override
  String get m53OpDetailCreditId => 'Credit ID';

  @override
  String get m53OpDetailSource => 'Funds source / destination';

  @override
  String get m53OpDetailKind => 'Event kind';

  @override
  String get m53OpDetailEventDate => 'Event date';

  @override
  String get m53OpDetailRecordedAt => 'Recorded time';

  @override
  String get m53OpDetailDateBasis => 'Date basis';

  @override
  String get m53OpDetailReturnId => 'Return ID';

  @override
  String get m53OpDetailApprovedDate => 'Approval date';

  @override
  String get m53OpDetailReceiptId => 'Receipt ID';

  @override
  String get m53OpDetailGrouping => 'Grouping level';

  @override
  String get m53OpBasisPotential =>
      'Current retail prices; average costs; tracked saleable stock only. Profit covers only complete costs.';

  @override
  String get m53OpBasisVariance =>
      'Completed stocktake snapshots; not suspected theft or current stock balances.';

  @override
  String get m53OpBasisSupplierInvoices =>
      'Current balances. Overdue debt is part of open balances.';

  @override
  String get m53OpBasisSupplierPayments =>
      'Operator payment dates; reversals use the shop recording date.';

  @override
  String get m53OpBasisSupplierCredits =>
      'Active approvals, effective allocations and refunds.';

  @override
  String get m53OpBasisSupplierRefunds =>
      'Actual refunds and reversals by operator-entered event dates.';

  @override
  String get m53OpBasisUnreconciled =>
      'Actual uninvoiced receipts; these counts are not debt values.';

  @override
  String get m53OpBasisPendingReturns =>
      'Unapproved physical returns do not reduce debt.';

  @override
  String get m53OpValueTracked => 'Tracked';

  @override
  String get m53OpValueUntracked => 'Untracked';

  @override
  String get m53OpValuePaid => 'Paid';

  @override
  String get m53OpValueUnpaid => 'Unpaid';

  @override
  String get m53OpValuePartial => 'Partial';

  @override
  String get m53OpValueDrawer => 'Drawer';

  @override
  String get m53OpValueBank => 'Bank';

  @override
  String get m53OpValueOwnerFunds => 'Owner funds';

  @override
  String get m53OpValueOriginal => 'Original';

  @override
  String get m53OpValueReversal => 'Reversal';

  @override
  String get m53OpValueRecordedShopDate => 'Recorded date in the shop timezone';

  @override
  String get m53OpValueOperatorEventDate => 'Operator-entered event date';

  @override
  String get m53OpAllSuppliers => 'All suppliers';

  @override
  String get m53OpAllCategories => 'All categories';

  @override
  String get m53RetentionTitle => 'Clean up old backups';

  @override
  String get m53RetentionHelp =>
      'Only backup archives belonging to this store and installation origin are cleaned up. The active database and historical transactions are retained.';

  @override
  String get m53RetentionOff => 'Off';

  @override
  String get m53RetentionSeven => 'Keep at least 7 versions';

  @override
  String get m53RetentionAge90 => 'Older than 90 days';

  @override
  String get m53RetentionCurrent => 'Saved policy';

  @override
  String get m53RetentionLocalFloor =>
      'Keep at least the 3 newest valid backups.';

  @override
  String get m53RetentionDriveFloor =>
      'Keep at least the 7 newest valid backups.';

  @override
  String get m53RetentionConnectDrive =>
      'Connect a Drive account on the backup page to configure Drive retention.';

  @override
  String get m53RetentionPreview => 'Preview policy and counts';

  @override
  String get m53RetentionReviewTitle => 'Review before activation';

  @override
  String get m53RetentionTotal => 'Archives checked';

  @override
  String get m53RetentionEligible => 'Eligible for cleanup';

  @override
  String get m53RetentionProtected => 'Retained or protected';

  @override
  String get m53RetentionFloor => 'Minimum newest valid backups';

  @override
  String get m53RetentionStore => 'Store ID';

  @override
  String get m53RetentionOrigin => 'Installation origin';

  @override
  String get m53RetentionAccount => 'Drive account identity';

  @override
  String get m53RetentionNextBackup =>
      'Confirmation only saves the policy. Cleanup follows the next successful, validated backup, up to 30 archives per cycle. Counts may change.';

  @override
  String get m53RetentionConfirm => 'Save this policy';

  @override
  String get m53RetentionSaved =>
      'Policy saved. This action has not deleted any archives.';

  @override
  String get m53RetentionNeedsBackup =>
      'Create the first local backup first. If backups already exist, check Owner access and reload.';

  @override
  String get m53RetentionReviewFailed =>
      'The preview could not be verified. Check access, recovery key, and the Drive connection if used.';

  @override
  String get m53RetentionPreviewExpired =>
      'The preview changed or access expired. Review again before saving.';

  @override
  String get m53RetentionProtectionHelp =>
      'Cleanup retains historical archives, safety copies, pinned backups, archives in use and archives whose proof, age or recovery key cannot be verified. Local and Drive status are separate.';

  @override
  String get m53RetentionDeferred =>
      'Local backup succeeded; cleanup was deferred because it could not be verified.';

  @override
  String get m53RetentionLastDeleted =>
      'Local archives cleaned in the last cycle';

  @override
  String get m53RetentionPin => 'Protect archive from cleanup';

  @override
  String get m53RetentionAutoProtected =>
      'Automatically protected: safety, archive still in use, or unverified proof/key.';

  @override
  String get m53RetentionReload => 'Reload';

  @override
  String get m53ResetTitle => 'Delete all store data on this device';

  @override
  String get m53ResetWarning =>
      'All store data on this device will be deleted, including products, transactions, customers, and settings. This cannot be undone. Create and check a backup first if you still need this data.';

  @override
  String get m53ResetArchivesKept =>
      'Local and Google Drive backups are kept. After deletion, SkyBee returns to store setup.';

  @override
  String get m53ResetRecoveryReminder =>
      'Save the portable backup recovery code outside the app and check your copy before deleting the store. Your PIN is not the backup recovery code. Restoring a backup requires its matching code.';

  @override
  String get m53ResetMakeBackup => 'Create and check a backup';

  @override
  String get m53ResetSafetyBackup =>
      'Create a final local backup before deletion';

  @override
  String get m53ResetRecoveryRequired =>
      'Set up a recovery code in the backup menu to create a local backup. Google Drive is also optional in that menu.';

  @override
  String get m53ResetRecoveryAcknowledged =>
      'I have saved and checked a copy of the recovery code outside the app.';

  @override
  String get m53ResetNoRecoveryAcknowledged =>
      'I understand that no backup recovery code is currently configured. Older backups still need their own code.';

  @override
  String get m53ResetNoBackupAcknowledged =>
      'I choose to continue without a final local backup and understand that data not backed up will be lost.';

  @override
  String get m53ResetAction => 'Delete store data';

  @override
  String get m53ResetFinalTitle => 'Delete all store data now?';

  @override
  String get m53ResetChanged =>
      'The store has changed. Go back and review it again before deletion.';

  @override
  String get m53ResetConfirmationRequired =>
      'Review the backup, recovery code, and deletion confirmations first.';

  @override
  String get m53ResetComplete =>
      'Store data has been deleted. Start setting up a new store.';

  @override
  String get m53ResetOutcomeCheck =>
      'SkyBee could not confirm the deletion result. Before continuing, check whether your previous store opens or the setup screen appears.';

  @override
  String get m53ResetBack => 'Back';

  @override
  String get m53ResetRetry => 'Reload';

  @override
  String get m53SetupRequired => 'Finish setting up the store first.';

  @override
  String get m53BackupResumeInvalid =>
      'The previous backup is missing, changed, or could not be verified. Create a new backup. Any remaining files are kept.';

  @override
  String get m54EmployeeHardLocked =>
      'Employee access is locked. Ask the owner to unlock it in Security.';

  @override
  String get m54UnlockCashier => 'Unblock Cashier PIN attempts';

  @override
  String get m54UnlockWarehouse => 'Unblock Warehouse PIN attempts';

  @override
  String get m54RecoveryWordCount =>
      'Enter exactly 24 recovery words (or the legacy 64-character hex code).';

  @override
  String get m54RecoveryWordInvalid =>
      'An unknown word was entered. Use the English words on the recovery sheet.';

  @override
  String get m54RecoveryChecksumInvalid =>
      'Recovery checksum does not match. Check every word and its order.';

  @override
  String get m54RecoveryQrInvalid =>
      'This is not a supported SkyBee recovery QR.';

  @override
  String get m54ShelfNotRegistered =>
      'This shelf is not registered. Select an existing shelf or add a new one.';

  @override
  String get m54FieldInvalid => 'Check the value in this field.';

  @override
  String get m54WarrantyFeature => 'Product warranty';

  @override
  String get m54WarrantyHelp =>
      'Record product warranty terms in months and print the end date on new receipts.';

  @override
  String get m54WarrantyMonths => 'Warranty term (months, optional)';

  @override
  String get m54WarrantyMonthsInvalid => 'Enter 1–1200 months or leave blank.';

  @override
  String get m54ReceiptCodeFormat => 'Receipt code format';

  @override
  String get m54ReceiptBarcode => '1D barcode (Code 128)';

  @override
  String get m54ReceiptQr => '2D QR code';

  @override
  String get m54ReceiptCodeHelp =>
      'Code 128 uses at least 352 printable dots. Narrower profiles print a QR code instead. You can always enter the receipt reference manually.';

  @override
  String get m54ReturnQuantity =>
      'Select a quantity within the remaining returnable units.';

  @override
  String get m54ReturnReason =>
      'Enter a reason for the return (1–500 characters).';

  @override
  String get m54ReturnChanged =>
      'The sale balance or remaining units have changed. Review the return again.';

  @override
  String get m54ReturnQuarantineRequired =>
      'This item cannot go back into saleable stock. Choose quarantine.';

  @override
  String get m54ReturnDependent =>
      'This sale has a recorded return. Its original sale and payments cannot be reversed here.';

  @override
  String get m54SaleReturnStock => 'Sales return';

  @override
  String get m54RefundUnavailable => 'This return has no pending refund.';

  @override
  String get m54RefundSettled => 'Refund paid';

  @override
  String get m54ReturnConditionRequired =>
      'Choose the condition of each item being returned.';

  @override
  String get m54ReturnCondition => 'Item condition';

  @override
  String get m54ReturnGood => 'Saleable';

  @override
  String get m54ReturnQuarantine => 'Damaged / Quarantine';

  @override
  String get m54ReturnSold => 'Sold';

  @override
  String get m54ReturnRemaining => 'Returnable';

  @override
  String get m54WarrantyUntil => 'Warranty through';

  @override
  String get m54ReturnQuantityLabel => 'Return quantity';

  @override
  String get m54ReturnLookup => 'Receipt code or reference';

  @override
  String get m54ReturnFind => 'Find sale';

  @override
  String get m54ReturnSourceFound => 'Original sale found.';

  @override
  String get m54ReturnSaved => 'Return document saved';

  @override
  String get m54ReturnDebtReduction => 'Debt reduction';

  @override
  String get m54ReturnReasonLabel => 'Return reason';

  @override
  String get m54ReturnReview => 'Review return';

  @override
  String get m54ReturnAmount => 'Return amount';

  @override
  String get m54ReturnOwnerRequired =>
      'The warranty has ended. The owner needs to approve this return.';

  @override
  String get m54ReturnSave => 'Save return';

  @override
  String get m54ReturnAnother => 'Find another receipt';

  @override
  String get m54RefundPending => 'Refund pending';

  @override
  String get m54RefundRecord => 'Record refund';

  @override
  String get m54RefundHelp =>
      'Complete the refund with the customer, then record the method actually used.';

  @override
  String get m54RefundMethod => 'Refund method';

  @override
  String get m54RefundCash => 'Cash';

  @override
  String get m54RefundQris => 'QRIS outside the app';

  @override
  String get m54RefundTransfer => 'Transfer outside the app';

  @override
  String get m54RefundConfirmed => 'I have given this refund to the customer.';

  @override
  String get m54QrisImageTitle => 'Store QRIS image';

  @override
  String get m54QrisImageHelp =>
      'Choose your existing store QRIS image. The full image is stored privately in the store database. The cashier still checks payment manually.';

  @override
  String get m54QrisImageMissing => 'No QRIS image has been configured.';

  @override
  String get m54QrisImageChoose => 'Choose QRIS image';

  @override
  String get m54QrisImageRemove => 'Remove QRIS image';

  @override
  String get m54QrisImageChanged =>
      'The active image changed. Reload the settings before saving.';

  @override
  String get m54QrisImageInvalid =>
      'Choose a readable static image, at least 64 pixels per side and no larger than 4 MiB.';

  @override
  String get m54RoundingChanged =>
      'The rounding rule or discount changed. Review the total and change.';

  @override
  String get m54RoundingInvalid =>
      'Choose a rounding increment available for this currency.';

  @override
  String get m54NonCashUnconfirmed =>
      'Check and confirm the noncash payment again.';

  @override
  String get m54NonCashTooLarge => 'Noncash payment cannot exceed the bill.';

  @override
  String get m54UseSaleReturn =>
      'Use Sales returns for transactions with a noncash payment.';

  @override
  String get m54CheckoutMethod => 'Payment method';

  @override
  String get m54PayQris => 'QRIS + optional cash';

  @override
  String get m54PayTransfer => 'Bank transfer + optional cash';

  @override
  String get m54NonCashAmount => 'Noncash amount';

  @override
  String get m54ManualPaymentNotice =>
      'Payment is checked manually by the cashier.';

  @override
  String get m54ManualPaymentConfirm =>
      'I have checked and received the payment.';

  @override
  String get m54ManualPaymentRecorded =>
      'The cashier manually confirmed the noncash payment.';

  @override
  String get m54BeforeRounding => 'Total before rounding';

  @override
  String get m54CashRounding => 'Cash rounding discount';

  @override
  String get m54CashRoundingHelp =>
      'Round down the cash portion when paid in full. Noncash amounts and outstanding debt stay unchanged.';

  @override
  String get m54RoundingStep => 'Rounding increment';

  @override
  String get m54RoundingOff => 'Off';

  @override
  String get m54UndoPieces => 'Undo piece change';

  @override
  String get m54ManualPieces => 'Enter counts manually';

  @override
  String get m54NetCash => 'Net cash';

  @override
  String get m54ReturnByDate => 'Find by sale date';

  @override
  String get m54SaleReceiptOnly => 'Use this receipt code in Sales returns.';

  @override
  String get m54WarrantyDisabled => 'Warranty is off. Reload the form.';

  @override
  String get m54RecoveryOnly => 'Use this secret QR only in store recovery.';

  @override
  String get m54EmployeeUnlocked =>
      'Block cleared. Enter the Cashier PIN to continue.';

  @override
  String get m54UnblockOwnerHelp =>
      'Enter the owner PIN to clear Cashier attempt blocking. The Cashier lock stays enabled; old sessions are revoked.';

  @override
  String get m54CashVoluntaryOpenFirst =>
      'Start voluntary recording with Open cash session. Store policy does not change automatically.';

  @override
  String get m54CashNextSessionRequired =>
      'Confirm that this change applies from the next session. Open sessions retain their original policy.';

  @override
  String get m54CashNextSession => 'Apply from the next session?';

  @override
  String get m54CashNextSessionHelp =>
      'This change applies only to the next session. Open sessions keep their mode, opening counts and history. Close them with the actual physical count.';

  @override
  String get m54CashVoluntaryStoredOff =>
      'Store policy remains Off. The open voluntary session records cash until it is closed.';

  @override
  String get m54CashStoredPolicy => 'Saved policy';

  @override
  String get m54CashAuthenticationCancelled =>
      'Authentication cancelled. Policy was not saved; your selection is retained.';

  @override
  String get m54CashSessionOpen => 'Cash session open — closing required';

  @override
  String get m54ScanRouteChanged =>
      'Scan cancelled because the screen changed. Scan again in the active field.';

  @override
  String get m54ReceiptScanQueueFull =>
      'Scan queue full. Wait for processing to finish, then scan the last code again.';

  @override
  String get m54ReceiptDecrease => 'Decrease quantity by one unit';

  @override
  String get m54ReceiptQuantityChanged => 'Draft quantity reduced by one unit.';

  @override
  String get m54SupplierReceiptActual => 'Initial payment already handed over';

  @override
  String get m54SupplierLinksHelp =>
      'Choose suppliers from the suggestions. Tap a chip to mark an optional primary supplier. Receipts keep the supplier of each delivery.';

  @override
  String get m54SupplierLinkArchived => 'Archived';

  @override
  String get m54StockReservedForSupplier =>
      'Some stock is reserved for a supplier return. Reduce the quantity or release the reservation first.';

  @override
  String get m54ReturnReviewReservation =>
      'Review this older draft to reserve the quantity before confirming.';

  @override
  String get m54ReturnCountPhysical => 'Enter the physical quantity set aside';

  @override
  String get m54PrepareReturn => 'Prepare return';

  @override
  String get m54PreparedReturns => 'Prepared returns';

  @override
  String get m54PrepBatch => 'Tracked stock batch';

  @override
  String get m54PrepQuarantine => 'Customer return quarantine';

  @override
  String get m54PrepObserved => 'Physically counted quantity';

  @override
  String get m54PrepUnknownOrigin => 'Supplier origin unknown';

  @override
  String get m54PrepReceiptOrigin => 'Batch linked to its original receipt';

  @override
  String get m54PrepPhysicalHelp =>
      'Choose the physical group set aside. A barcode identifies the product. Availability is counted by batch, quarantine, or physical observation.';

  @override
  String get m54PrepProductFound => 'Product found';

  @override
  String get m54PrepChooseSource => 'Choose a physical group';

  @override
  String get m54PrepReason => 'Reason or note';

  @override
  String get m54PrepObservationHelp =>
      'Count a separate group that you have just set aside. For goods counted before, choose the existing count record.';

  @override
  String get m54PrepObserve => 'Record a new physical group';

  @override
  String get m54PrepCostReceipt => 'Reference cost per unit from the receipt';

  @override
  String get m54PrepCostReturn => 'Reference cost per unit from return cost';

  @override
  String get m54PrepCostAverage =>
      'Reference cost per unit from average stock cost';

  @override
  String get m54PrepCostReference => 'Reference cost per unit from the product';

  @override
  String get m54PrepCostUnknown => 'Reference cost unknown';

  @override
  String get m54PrepDispatch => 'Record handover';

  @override
  String get m54PrepDispatched => 'Units handed over';

  @override
  String get m54PrepDispatchHelp =>
      'Enter the quantity the supplier actually accepted for each line. Leave it blank for goods still on hand.';

  @override
  String get m54PrepAcceptAll => 'Fill all quantities';

  @override
  String get m54PrepRejectRemaining =>
      'Reject the remainder and release its reservation';

  @override
  String get m54PrepRetainRemaining =>
      'Keep the remainder reserved in the draft';

  @override
  String get m54PrepCreditClaim => 'Pending supplier credit claim';

  @override
  String get m54ReceiptPhotos => 'Receipt photos';

  @override
  String get m54ReceiptPhotoTake => 'Take receipt photo';

  @override
  String get m54ReceiptPhotoStart => 'Open camera preview';

  @override
  String get m54ReceiptPhotoCaptureHelp =>
      'Check that the text and numbers are legible. Capture multiple pages for a long receipt.';

  @override
  String get m54ReceiptPhotoPage => 'Page';

  @override
  String get m54ReceiptPhotoPreview => 'Receipt photo preview';

  @override
  String get m54ReceiptPhotoEmpty => 'There are no photos for this receipt.';

  @override
  String get m54ReceiptPhotoRetake => 'Retake';

  @override
  String get m54ReceiptPhotoRotate => 'Rotate 90 degrees';

  @override
  String get m54ReceiptPhotoDeleteHelp =>
      'Remove this photo page from the receiving draft?';

  @override
  String get m54ReceiptPhotoLimit => 'A receipt can have up to eight photos.';

  @override
  String get m54ReceiptPhotoInvalid =>
      'The photo is invalid or too large. Retake it or capture multiple pages.';

  @override
  String get m54ReceiptPhotoUnavailable =>
      'The camera could not capture a photo. Try reopening the preview.';

  @override
  String get backupReceiptPhotoInvalid =>
      'The backup contains an invalid or detached receipt photo.';

  @override
  String get m54PurchaseHistory => 'Purchase history';

  @override
  String get m54PurchaseNotRecorded => 'Not recorded';

  @override
  String m54PurchaseInputCost(String cost, String unit) {
    return 'Purchase price $cost / $unit';
  }

  @override
  String m54PurchaseSupplier(String name) {
    return 'Supplier $name';
  }

  @override
  String get m54PurchaseReversed => 'Receipt reversed';

  @override
  String m54PurchaseTotal(String cost) {
    return 'Total $cost';
  }

  @override
  String m54PurchaseBatch(String value) {
    return 'Batch $value';
  }

  @override
  String m54PurchaseExpiry(String value) {
    return 'Expiry $value';
  }

  @override
  String get m54PurchaseCostHigher => 'Cost per piece increased';

  @override
  String get m54PurchaseCostLower => 'Cost per piece decreased';

  @override
  String get m54PurchaseCostUnchanged => 'Cost per piece unchanged';

  @override
  String get m54WarehouseSort => 'Sort by';

  @override
  String get m54WarehouseStockPriority => 'Stock priority';

  @override
  String get m54WarehouseModified => 'Last managed';

  @override
  String get m54WarehousePopularity => 'Best sellers';

  @override
  String get m54SortDescending => 'Descending order';

  @override
  String get m54SortAscending => 'Ascending order';

  @override
  String get m54CashierFavorites => 'Favorite products';

  @override
  String get m54CashierFavoritesEmpty =>
      'No sellable favorites yet. Products appear here after they sell.';

  @override
  String get m54MemberHistory => 'Member transaction history';

  @override
  String get m54MemberHistoryDateInvalid =>
      'Choose an end date on or after the start date.';

  @override
  String get m54MemberNetPurchases => 'Net purchases in this period';

  @override
  String get m54MemberCurrentDebt => 'Current outstanding debt';

  @override
  String get m54MemberSale => 'Sale';

  @override
  String get m54MemberSaleReversal => 'Sale reversal';

  @override
  String get m54MemberSaleReturn => 'Sale return';

  @override
  String get m54MemberRepayment => 'Debt repayment';

  @override
  String get m54MemberRepaymentReversal => 'Debt repayment reversal';

  @override
  String get m54MemberRefund => 'Refund';

  @override
  String get m54MemberHasDebt => 'Has outstanding debt';

  @override
  String get m54MemberLastAdded => 'Last added';

  @override
  String get m54MemberMostVisits => 'Most visits';

  @override
  String get m54MemberHighestDebt => 'Highest debt';

  @override
  String get m54MemberNameHelp =>
      'Choose a name you will recognize. Phone numbers distinguish customers with the same name.';

  @override
  String get m54ArchiveSelect => 'Select archived records';

  @override
  String get m54ArchiveSelectLoaded => 'Select all loaded records';

  @override
  String get m54ArchiveSelected => 'Selected';

  @override
  String get m54ArchiveReview => 'Review permanent deletion';

  @override
  String get m54ArchiveDeleteForever => 'Delete permanently';

  @override
  String get m54ArchiveIrreversible =>
      'Deletion cannot be undone. A local backup is recommended before continuing. Only items in the Eligible list will be deleted.';

  @override
  String get m54ArchiveEligible => 'Eligible for deletion';

  @override
  String get m54ArchiveProtected => 'Protected';

  @override
  String get m54ArchiveStockOrValue =>
      'Still has physical stock or inventory value.';

  @override
  String get m54ArchiveReference =>
      'Protected because it is used by a transaction or has linked records.';

  @override
  String get m54ArchiveScopeChanged =>
      'The archive or its linked records changed. Go back, reload the list, and review the selection again.';

  @override
  String get m54ArchiveNoEligible =>
      'None of the selected records can be deleted.';

  @override
  String get m54ArchiveDeleted => 'Records deleted';

  @override
  String get m54PrepCreditDeclared => 'Claim at dispatch';

  @override
  String get m54PrepCreditApproved => 'Supplier credit approved';

  @override
  String get m54PrepCreditOpen => 'Open supplier credit';

  @override
  String get m54RecoverySheetTitle => 'Store Recovery Sheet';

  @override
  String get m54RecoverySheetSave => 'Save recovery sheet (PDF)';

  @override
  String get m54RecoverySheetShare => 'Share recovery sheet';

  @override
  String get m54RecoverySheetExportWarning =>
      'This PDF contains a secret key that can restore your store backup. Save or share it only with a destination you trust. SkyBee will ask for the owner PIN before writing the PDF.';

  @override
  String get m54RecoverySheetPaperWarning =>
      'CONFIDENTIAL. Anyone with this sheet can restore your store backup. Keep it somewhere only you can access.';

  @override
  String get m54RecoverySheetWordHeading => '24 recovery words';

  @override
  String get m54RecoverySheetQrHeading => 'Store recovery QR';

  @override
  String get m54RecoverySheetInstructions =>
      'In SkyBee, open Manage, Backup, then Restore. Select an archive for this store. Scan the QR or enter the 24 words in order, then validate the archive.';

  @override
  String get m54RecoverySheetFooter =>
      'Keep this sheet separately from the store backup archive.';

  @override
  String get m54RecoverySheetSaved => 'PDF saved and verified.';

  @override
  String get m54RecoverySheetChooserOpened => 'Android share chooser opened.';

  @override
  String get m54RecoverySheetFailed =>
      'Could not complete the recovery sheet action. Try again from Backup.';

  @override
  String get m54ScanRecoveryQr => 'Scan recovery QR';

  @override
  String get m54RecoverySheetQrHelp =>
      'Aim at the recovery QR for the store whose archive you selected.';

  @override
  String get m54RecoveryQrReady => 'Recovery QR read.';

  @override
  String get m54RecoveryQrStoreMismatch =>
      'This recovery QR belongs to a different store. Select the matching archive.';

  @override
  String get m54ProfitTrend => 'Gross profit trend';

  @override
  String get m54ProfitDaily => 'Daily';

  @override
  String get m54ProfitWeekly => 'Weekly';

  @override
  String get m54ProfitMonthly => 'Monthly';

  @override
  String get m54ProfitCalendarPolicy =>
      'Weeks start Monday. Buckets follow the selected date range.';

  @override
  String get m54ProfitChartLegend =>
      'Bars show gross profit. A dot marks a partial bar, × marks unknown profit, and a gap means no transactions. A short mark on the axis means zero profit.';

  @override
  String get m54ProfitPrevious => 'Previous periods';

  @override
  String get m54ProfitNext => 'Next periods';

  @override
  String get m54ProfitWriteDown => 'Quarantine write-down';

  @override
  String get m54DriveSelectionBusy =>
      'Google is still finishing the previous request. Close its dialog if it is still open.';

  @override
  String get m54DriveSelectionInterrupted =>
      'Google account selection was interrupted. Return to Backup and try again.';

  @override
  String get m54DriveSelectionNoAccount =>
      'Google did not return an account that could be used.';

  @override
  String get m54DriveScopeUnconfirmed =>
      'Drive access was not confirmed for the selected account.';

  @override
  String get m54DriveSelectionUnconfirmed =>
      'Google did not confirm account selection. If this appeared after choosing an account, check the OAuth configuration for this app build.';

  @override
  String get m54DriveSelectionOAuth =>
      'The app\'s OAuth configuration was rejected. Check the client, package ID and app certificate fingerprint.';

  @override
  String get m54DriveProviderUnavailable =>
      'Google sign-in services are unavailable or unconfigured on this device.';

  @override
  String get m54DriveScopeFailed =>
      'Google could not authorize Drive for the selected account.';

  @override
  String get m54DriveSelectionFailed =>
      'Google could not complete account selection.';

  @override
  String get m54DriveSelectionTimeout =>
      'Google did not finish account selection or Drive authorization in time.';

  @override
  String get m54LabelCodeFormat => 'Label code format';

  @override
  String get m54LabelQrFormat => '2D QR';

  @override
  String get m54LabelCode128Format => '1D barcode (Code 128)';

  @override
  String get m54LabelCode128Help =>
      'Code 128 prints the product’s saved barcode, including leading zeros. Use QR for a SkyBee identity that stays the same when the product barcode changes.';

  @override
  String get m54LabelCode128Media =>
      'Code 128 uses modules of at least two dots and a ten-module white margin on each side. Choose a label size that matches your printer and media.';

  @override
  String get m54LabelCode128Unavailable =>
      'This product has no barcode suitable for Code 128. Enter a supported product barcode or choose QR.';

  @override
  String get m54LabelCode128DoesNotFit =>
      'The barcode is too wide for this label. Use a wider label, reduce the offset, or choose QR.';

  @override
  String get m54DrivePlayServicesMissing =>
      'Google Play services is missing or disabled. Local backups remain available.';

  @override
  String get m55Host => 'LAN host';

  @override
  String get m55HostHelp =>
      'Choose the local Wi-Fi address. Checkout stays on this device. After the app exits or the phone restarts, enable the host here again.';

  @override
  String get m55Warehouse => 'LAN Warehouse';

  @override
  String get m55WarehouseHelp =>
      'Drafts are saved on this device. The host posts receipts without supplier or payment. Use the host for checkout, returns, quarantine, adjustments, suppliers and payments.';

  @override
  String get m55Address => 'Local IPv4 address';

  @override
  String get m55PrivateAddress =>
      'Use a private IPv4 address on the store network.';

  @override
  String get m55Enable => 'Enable host';

  @override
  String get m55Stop => 'Stop host';

  @override
  String get m55Refresh => 'Refresh';

  @override
  String get m55Invite => 'Warehouse invitation';

  @override
  String get m55InviteHelp =>
      'Scan with the Warehouse device on the same network. The invitation lasts two minutes and admits one device.';

  @override
  String get m55Scan => 'Scan host invitation';

  @override
  String get m55Pair => 'Pair device';

  @override
  String get m55Revoke => 'Revoke Warehouse device';

  @override
  String get m55SlotOccupied =>
      'A Warehouse device is already paired. Check its pending operations before revoking it.';

  @override
  String get m55Access =>
      'Warehouse access is unavailable. Check pairing, Warehouse PIN and task policy on the host.';

  @override
  String get m55GenerationChanged =>
      'The host authority changed. Ask the Owner to check operations before pairing again.';

  @override
  String get m55Unavailable =>
      'The host is unavailable or the operation outcome is uncertain.';

  @override
  String get m55Online => 'Connected';

  @override
  String get m55Offline => 'Disconnected · data may be stale';

  @override
  String get m55Updated => 'Last refreshed';

  @override
  String get m55FreeStock => 'Free stock';

  @override
  String get m55Next => 'Next page';

  @override
  String get m55Quantity => 'Receiving quantity';

  @override
  String get m55Cost =>
      'Cost per input unit (leave blank if the host allows it)';

  @override
  String get m55ConfirmFree => 'Confirm free goods';

  @override
  String get m55SaveDraft => 'Save draft';

  @override
  String get m55RemoveLine => 'Remove draft line';

  @override
  String get m55Checking =>
      'Checking transaction status. Retry the same operation.';

  @override
  String get m55Retry => 'Check status or retry';

  @override
  String get m55PayloadChanged =>
      'The operation payload changed. Ask the Owner to check its status.';

  @override
  String get m55Forget => 'Remove pairing and draft';

  @override
  String get m55ForgetHelp =>
      'This device’s pairing and draft will be removed. The Owner can revoke access on the host.';

  @override
  String get m55ReconcileHelp =>
      'Continue after the Owner has checked the operation ID and resolved its outcome. The local draft and pending ID will be removed.';

  @override
  String get m55OperationId => 'LAN receiving operation ID';

  @override
  String get m55Lookup => 'Check receiving journal';

  @override
  String get m55Unknown =>
      'This host archive cannot establish the outcome. Reconcile the receipt and stock before posting.';

  @override
  String get m55ReviewHelp =>
      'Stock or product data changed. Review the current data and save the line again to use the new revision.';

  @override
  String get m55HostActive =>
      'Stop the LAN host before opening LAN Warehouse on this device.';

  @override
  String get m55DeviceRevoked =>
      'Warehouse device revoked. Create a new invitation to pair again.';

  @override
  String get m55HostNotificationTitle => 'SkyBee LAN host';

  @override
  String get m55HostNotificationText =>
      'LAN hosting is active. Open SkyBee to manage the host.';

  @override
  String get selectionTitle => 'Filter';

  @override
  String get selectionHelp =>
      'Combine these choices with AND and the current search text.';

  @override
  String get selectionSupplier => 'Supplier';

  @override
  String get selectionCategory => 'Category';

  @override
  String get selectionAll => 'All';

  @override
  String get selectionChosen => 'Saved selection';

  @override
  String get selectionMeasure => 'Weight / volume';

  @override
  String get selectionWeight => 'Weight';

  @override
  String get selectionVolume => 'Volume';

  @override
  String get selectionUnit => 'Attribute unit';

  @override
  String get selectionMinimum => 'Minimum';

  @override
  String get selectionMaximum => 'Maximum';

  @override
  String get selectionMinimumPrice => 'Minimum price';

  @override
  String get selectionMaximumPrice => 'Maximum price';

  @override
  String get selectionPriceHelp =>
      'The range uses the catalog retail selling price per piece. Final wholesale/promotional prices are calculated during checkout.';

  @override
  String get selectionApply => 'Apply';

  @override
  String get selectionReset => 'Reset filter draft';

  @override
  String get selectionClear => 'Clear all filters';

  @override
  String get selectionActive => 'Filters active';

  @override
  String get selectionScanHelp =>
      'Filters apply to catalog results. Exact scans and Favorites can still select products outside the filter.';

  @override
  String get selectionNoResults =>
      'No matching products. Change or clear the filters, or check the search text.';

  @override
  String get selectionInvalid =>
      'Enter a valid nonnegative number with the supported unit/currency precision.';

  @override
  String get selectionRangeInvalid =>
      'The minimum must not exceed the maximum.';

  @override
  String get selectionMasterUnavailable =>
      'The selected supplier or category is no longer available. Choose again or clear that filter.';

  @override
  String get selectionCurrencyChanged =>
      'The store currency changed. Reopen and save the price range.';

  @override
  String get selectionOptionsChanged =>
      'The master list changed. Reload the choices.';

  @override
  String get selectionUnavailable =>
      'Filtering requires an application and host update.';

  @override
  String get appearanceTitle => 'Appearance';

  @override
  String get appearanceTheme => 'Display mode';

  @override
  String get appearanceLight => 'Light';

  @override
  String get appearanceDark => 'Dark';

  @override
  String get appearanceSystem => 'Follow system';

  @override
  String get appearanceScheduled => 'Automatic by time';

  @override
  String get appearanceLightStart => 'Light mode starts';

  @override
  String get appearanceDarkStart => 'Dark mode starts';

  @override
  String get appearanceZone => 'Store time zone';

  @override
  String get appearanceTimeInvalid => 'Light and dark start times must differ.';

  @override
  String get appearanceFont => 'Font size';

  @override
  String get appearanceSmall => 'Small';

  @override
  String get appearanceMedium => 'Medium';

  @override
  String get appearanceLarge => 'Large';

  @override
  String get appearanceLocalDetails =>
      'Restoring a shop backup keeps these choices. System text size still applies. Receipts, labels, PDFs, and exports keep their own settings.';

  @override
  String get appearanceLocalDetailsTitle => 'About display settings';

  @override
  String get appearancePalette => 'Color palette';

  @override
  String get appearancePaletteEmerald => 'Emerald';

  @override
  String get appearancePaletteGoldenHoney => 'Golden Honey';

  @override
  String get appearancePaletteOceanBlue => 'Ocean Blue';

  @override
  String get appearancePalettePlum => 'Plum';

  @override
  String get appearancePaletteRoyalIndigo => 'Royal Indigo';

  @override
  String get appearancePreviewAction => 'Example button';

  @override
  String get appearancePreviewReady => 'Ready';

  @override
  String get appearanceSaving => 'Saving…';

  @override
  String get appearancePreview => 'Preview';

  @override
  String get appearanceLocalHelp => 'These settings apply to this device.';

  @override
  String get appearanceSaveFailed =>
      'Appearance could not be saved. Try again.';

  @override
  String get documentationScreenshots => 'Allow screenshots for documentation';

  @override
  String get documentationHelp =>
      'Only for the debug .skybee exploration package. Ordinary pages can be captured; secret screens remain protected.';

  @override
  String get documentationSamples => 'Synthetic secret-screen samples';

  @override
  String get documentationDemoOnly =>
      'SYNTHETIC DEMO - no active PIN, recovery code or invitation.';

  @override
  String get documentationDisabled =>
      'Documentation options are available only in the debug exploration package.';

  @override
  String get m56More => 'More';

  @override
  String get m56Lan => 'Warehouse LAN connection';

  @override
  String get m56RackInfo => 'Shelf information';

  @override
  String get m56RackUnavailable => 'No shelf recorded';

  @override
  String get m56Expanded => 'Expand';

  @override
  String get m56Compact => 'Compact';

  @override
  String get m56ScrollMore => 'Scroll to see more';

  @override
  String get m56CashShortfall => 'Payment shortfall';

  @override
  String get m56AllowDebt => 'Record balance as debt';

  @override
  String get m56ChooseDebtMember =>
      'Select an eligible member to record the balance as debt.';

  @override
  String get m56Split => 'Split payment';

  @override
  String get m56ExternalMethod => 'External payment method';

  @override
  String get m56CashTarget => 'Numpad target: Cash';

  @override
  String get m56ExternalTarget => 'Numpad target: External payment';

  @override
  String get m56ChooseTarget => 'Select an amount to choose the numpad target.';

  @override
  String get m56CashOnly => 'Cash';

  @override
  String get m56SaveSale => 'Save sale';

  @override
  String get m56SaveNeedsAmount => 'Enter the payment amount to continue.';

  @override
  String get m56SaveShortfall =>
      'Complete the payment or choose to record the balance as debt.';

  @override
  String get m56Saleable => 'Sellable stock';

  @override
  String get m56Physical => 'Physical stock';

  @override
  String get m56Held => 'Held / reserved';

  @override
  String get m56StockAndCost => 'Cost & stock';

  @override
  String get m56StockActions => 'Stock & other actions';

  @override
  String get m56HistoryActions => 'History & labels';

  @override
  String get m56SizePackaging => 'Size & packaging';

  @override
  String get m56FormPreference => 'Product form layout';

  @override
  String get m56Detailed => 'Detailed';

  @override
  String get m56Identity => 'Store & identity';

  @override
  String get m56CheckoutSettings => 'Cashier & payments';

  @override
  String get m56CatalogSettings => 'Catalog, stock & features';

  @override
  String get m56DeviceSettings => 'Devices, data & security';

  @override
  String get m56Danger => 'Danger zone';

  @override
  String get m56Shortcuts => 'Cashier shortcuts';

  @override
  String get m56PeriodTotals => 'Period totals';

  @override
  String get m56CurrentBalances => 'Current balances';

  @override
  String get m56ProfitCapital => 'Profit & capital';

  @override
  String get m56OpeningCapital => 'Opening capital';

  @override
  String get m56OpeningCapitalUnavailable =>
      'Unavailable. Opening capital by group needs a definition and a historical source.';

  @override
  String get m56CurrentCategory => 'Current catalog category';

  @override
  String get m56ReceiptSupplier => 'Supplier from sold batches';

  @override
  String get m56UnattributedSupplier => 'Supplier unrecorded';

  @override
  String get m56NoCategory => 'No category';

  @override
  String get m56StockLow => 'Low stock';

  @override
  String get m56ExpiryNearOrExpired => 'Near expiry / expired';

  @override
  String get m56ReportProducts => 'Products';

  @override
  String get m56SearchCategory => 'Search categories';

  @override
  String get m56SearchSupplier => 'Search suppliers';

  @override
  String get m56Operations => 'Operations';

  @override
  String get m56Owner => 'Owner';

  @override
  String get m56Optional => 'Optional';

  @override
  String get m56ReceiptRequired => 'Receipt required';

  @override
  String get m56ReceiptOptional => 'Receipt optional';

  @override
  String get m56PrinterDisconnected => 'Printer not connected';

  @override
  String get m56CashierHeading => 'Cashier';

  @override
  String get m56EmptyBasket =>
      'The cart is empty. Search for a product or choose a favorite.';

  @override
  String get m56BrowseFavorites => 'Open favorites list';

  @override
  String get m56CatalogHeading => 'Product catalog';

  @override
  String get m56Placement => 'Identity & placement';

  @override
  String get m56AdditionalDetails => 'Additional details';

  @override
  String get m56RequiredField => 'Required';

  @override
  String get m56LocalWarehouse => 'Local warehouse';

  @override
  String get m56ShelfTab => 'Shelves';

  @override
  String get m56PromoTab => 'Promotions';

  @override
  String get m56RequireStock => 'Require opening quantity';

  @override
  String get m56RequireCost => 'Require purchase cost';

  @override
  String get m56ManageWarehouseHelp =>
      'Manage products, stock, shelves, suppliers, and promotions.';

  @override
  String get m56ManageMembersHelp => 'View customers, visits, and history.';

  @override
  String get m56ManageReportsHelp =>
      'Review sales, profit, receivables, and inventory.';

  @override
  String get m56ManageSalesHelp =>
      'Find sales, receipts, and correction options.';

  @override
  String get m56ManageSessionsHelp =>
      'Review cash drawer sessions and cash movements.';

  @override
  String get m56ManageSettingsHelp =>
      'Configure the cashier, catalog, and store policies.';

  @override
  String get m56ReportMethod => 'Calculation rules & notes';

  @override
  String get m56ReportRecovery => 'Recovery & data audit tools';

  @override
  String get m56ReportFilters => 'Report filters & view';

  @override
  String get m56MemberCatalog => 'Member catalog';

  @override
  String get m56SearchDebt => 'Search name or phone number';

  @override
  String get m56ActiveDebt => 'Total active receivables';

  @override
  String get m56CashDenomination => 'Denomination';

  @override
  String get m56CashCount => 'Count';

  @override
  String get m56CashNonSaleIn => 'Non-sales cash in';

  @override
  String m56CustomerCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count customers',
      one: '1 customer',
    );
    return '$_temp0';
  }

  @override
  String m56VisitCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count visits',
      one: '1 visit',
    );
    return '$_temp0';
  }

  @override
  String get m55Direct => 'Wi-Fi Direct';

  @override
  String get m55DirectHost => 'Start Wi-Fi Direct host';

  @override
  String get m55DirectHostReady =>
      'Wi-Fi Direct host ready. Connect Warehouse to access the shop.';

  @override
  String get m55DirectHelp =>
      'Connect the devices in Android, then use the SkyBee invitation or your saved shop pairing.';

  @override
  String get m55DirectPreparing => 'Preparing Wi-Fi Direct…';

  @override
  String get m55DirectDiscovering =>
      'Searching for devices. Select the Cashier host.';

  @override
  String get m55DirectApproval => 'Waiting for Android connection approval…';

  @override
  String get m55DirectUnsupported =>
      'Wi-Fi Direct is unavailable on this device.';

  @override
  String get m55DirectWifiOff =>
      'Enable Wi-Fi in Android settings, then try again.';

  @override
  String get m55DirectPermission =>
      'Allow Nearby devices or Location for your Android version. Check app permissions if the prompt does not appear.';

  @override
  String get m55DirectLocation =>
      'Enable Android Location services for Wi-Fi Direct discovery.';

  @override
  String get m55DirectBusy =>
      'Another Wi-Fi Direct connection is active or closing. Disconnect it and try again.';

  @override
  String get m55DirectFailed => 'Wi-Fi Direct connection failed. Try again.';

  @override
  String get m55DirectTimeout =>
      'Connection timed out. Check Wi-Fi and approval on both devices.';

  @override
  String get m55DirectWrongOwner =>
      'The connected device is not the selected Wi-Fi Direct host.';

  @override
  String get m55DirectDisconnected =>
      'Wi-Fi Direct disconnected. Reconnect to continue.';

  @override
  String get m55DirectReconnect => 'Reconnect Wi-Fi Direct';

  @override
  String get m55DirectReturnLan => 'Return to router LAN';

  @override
  String get m55DirectBack => 'Back to connection options';

  @override
  String get m55DirectPeerName => 'Device name in Wi-Fi Direct discovery';

  @override
  String get m55DirectNeedsInvitation =>
      'Wi-Fi Direct group selected. Use the SkyBee invitation to access the shop.';

  @override
  String get m56GithubDemoLoad => 'Download demo data from GitHub';

  @override
  String get m56GithubDemoHelp =>
      'Load 12 sample products and 6 sample sales into a separate test workspace. The demo Management PIN is 1111.';

  @override
  String get m56GithubDemoFailed =>
      'The demo download failed or did not match. Check your connection and try again.';

  @override
  String get m56BundledTransfer => 'Use the backup included with this APK';

  @override
  String get m56WebWorkspace => 'SkyBee Kasir Web · Isolated test workspace';

  @override
  String get m56WebPinHelp =>
      'A PIN restricts Management within the app. Cashier remains open unless you enable the optional cashier lock. Keep the recovery code separately.';

  @override
  String get m56WebBusy =>
      'The workspace is open in another tab. Close that tab and retry.';

  @override
  String get m56WebUnsupported =>
      'Open over HTTPS or localhost in a browser that supports cross-tab storage locks.';

  @override
  String get m56WebStorageFailure =>
      'Browser storage could not be opened. Check site permissions and free space, then retry.';

  @override
  String get m56WebNativeOnly =>
      'This feature is available in the Android edition.';

  @override
  String get m56WebPaper =>
      'The receipt is available on screen. Store printers are available in the Android edition.';

  @override
  String get m56WebDownloadStarted =>
      'Download started. Check the browser’s downloads.';

  @override
  String get m56WebCsv => 'Download CSV report';

  @override
  String get m56WebBackupTitle => 'Web workspace backup';

  @override
  String get m56WebBackupHelp =>
      'This backup is for the browser test workspace. Use a separate passphrase.';

  @override
  String get m56WebPassphrase => 'Backup passphrase (at least 12 characters)';

  @override
  String get m56WebBackupFailed =>
      'The backup could not be processed. Check the passphrase or file.';

  @override
  String get m56WebBackupRestore => 'Restore web backup';

  @override
  String get m56WebBackupReplace =>
      'Replace this test workspace with the backup? The backup PIN will apply after restore.';

  @override
  String get m57BackupLocalSummary => 'Local backup';

  @override
  String get m57BackupDriveSummary => 'Google Drive';

  @override
  String get m57BackupLocalEmpty => 'No local backup yet';

  @override
  String get m57BackupSchema => 'Schema';

  @override
  String get m57DriveConnected => 'Connected';

  @override
  String get m57DriveNotConnected => 'Not connected';

  @override
  String get m57BackupLastSuccessful => 'Last successful backup';

  @override
  String get m57BackupScheduledFor => 'Scheduled for';

  @override
  String get m57BackupLocalRestore => 'Local Backup & Restore';

  @override
  String get m57BackupCreateNow => 'Back up locally now';

  @override
  String get m57BackupRestoreFile => 'Restore from file';

  @override
  String get m57BackupBattery => 'Battery settings';

  @override
  String get m57BackupRecoveryTitle => 'Backup Recovery Code';

  @override
  String get m57BackupRecoveryReady => 'Set up';

  @override
  String get m57BackupRecoveryPending => 'Setup needed';

  @override
  String get m57BackupMode => 'Backup mode';

  @override
  String get m57BackupSafe => 'Safe Backup';

  @override
  String get m57BackupSimple => 'Simple Backup';

  @override
  String get m57BackupModesHelp =>
      'Safe Backup is recommended. Its recovery code protects local backups, exports, and Google Drive copies. New Simple Backups can be restored on another Android device without a code. Anyone who obtains the file can access the store data. Your choice applies to future backups.';

  @override
  String get m57SimpleConfirmTitle => 'Switch to Simple Backup?';

  @override
  String get m57SimpleConfirmBody =>
      'New Simple Backups can be restored without a recovery code, including after reinstalling the app or switching Android devices. Anyone who obtains the backup file can access the store data. Store backup files securely and share them only with people you trust. This change applies to future backups. Existing backups keep their original protection. SkyBee recommends Safe Backup for stronger confidentiality.';

  @override
  String get m57KeepSafe => 'Keep Safe Backup';

  @override
  String get m57ChooseSimple => 'Switch to Simple Backup';

  @override
  String get m57SimpleKeyUnavailable =>
      'This archive needs the key from the original installation. That key is unavailable, so the archive cannot be restored here.';

  @override
  String get m57SimpleRestoreHint =>
      'This older Simple Backup needs the key from the original installation. Select Validate archive to check whether the key can still open it.';

  @override
  String get m572LocalSafetyRestore =>
      'This safety backup is protected by the key from the installation that created it.';

  @override
  String get m572PortableSimpleRestore =>
      'Portable Simple Backup. No recovery code is required. Validate or preview the archive before restoring.';

  @override
  String get m572ReviewPortableSimple => 'Review portable Simple Backup';

  @override
  String get m572PortableSimpleNotice =>
      'Older Simple Backups still need their original installation key. Review and accept the new protection, then create a new backup to restore on another device without a code.';

  @override
  String get m572PortableSimpleAccept =>
      'I understand and accept the risks of using Simple Backup.';

  @override
  String get m572ActiveBackupMode => 'Active backup mode';

  @override
  String get m572ActiveSimpleBackup =>
      'Restore without a recovery code. Keep your backup files private.';

  @override
  String get m572ActiveSafeBackup =>
      'A recovery code or its QR is required to restore.';

  @override
  String get m57ScanQr => 'Scan QR with camera';

  @override
  String get m57CurrencyInfo => 'Currency information';

  @override
  String get m57ApplyDateRange => 'Apply';

  @override
  String get m57TourManagement =>
      'You can manage store access from Store Settings.';

  @override
  String get m57TourSettings =>
      'Under Devices, Data & Security, open the highlighted setting to see how to divide duties.';

  @override
  String get m57TourRoles =>
      'Read the options below. You can return to this setting at any time.';

  @override
  String get m57TourNext => 'Continue tour';

  @override
  String get m57TourDismiss => 'Skip tour';

  @override
  String get m57TourDone => 'Done';

  @override
  String get m57RoleOne =>
      'One person — the Owner uses Cashier and opens all of Management with the Owner PIN.';

  @override
  String get m57RoleTwo =>
      'Two people — the Cashier uses the sales screen. The Owner uses the Owner PIN to open Management for stock, reports, and settings.';

  @override
  String get m57RoleThree =>
      'Three people — the Cashier handles sales. The Warehouse worker uses the Warehouse PIN for stock work. The Owner still manages reports, settings, and access with the Owner PIN.';

  @override
  String get m57RoleChoice =>
      'Warehouse and Owner are separate choices in the three-person model because their PINs and permissions differ. The Warehouse PIN cannot open Owner reports or settings.';

  @override
  String get m57SimpleArchiveRejected =>
      'This Simple Backup cannot be opened with this installation’s key, or the file is damaged.';

  @override
  String get m57CashSessionOpen => 'Session open';

  @override
  String get m58SearchProducts => 'Search products';

  @override
  String get m58DidYouMean => 'Did you mean';

  @override
  String get m58SimilarWords => 'Similar words';

  @override
  String get m58SearchLater => 'Press Search to see results.';

  @override
  String get m58SearchVersion =>
      'Update the host to use live search suggestions.';

  @override
  String get m581DuplicateCombination =>
      'This group already has a product with the same variant, size, and distinction.';

  @override
  String get m581InvalidGroupLabel => 'Enter a valid group name or label.';

  @override
  String get m581GroupUnavailable => 'This product group is unavailable.';

  @override
  String get m581GroupBatchLimit => 'Select up to 50 products for one group.';

  @override
  String get m581GroupChanged => 'This group changed. Reload it before saving.';

  @override
  String get m581GroupAlreadySaved =>
      'This draft was already saved. Reopen the group to review it.';

  @override
  String get m581ByGroup => 'By Group';

  @override
  String get m581Groups => 'Product Groups';

  @override
  String get m581GroupsHelp =>
      'Allow new product groups. Existing groups remain accessible.';

  @override
  String get m581Variants => 'Variant Attribute';

  @override
  String get m581VariantsHelp =>
      'Allow variant values on new grouped products.';

  @override
  String get m581MultiSize => 'Multiple Sizes';

  @override
  String get m581MultiSizeHelp => 'Allow multiple sizes in one group creation.';

  @override
  String get m581AddGroup => 'Add group';

  @override
  String get m581EditGroup => 'Edit group';

  @override
  String get m581GroupName => 'Group name';

  @override
  String get m581Variant => 'Variant';

  @override
  String get m581AddAttribute => 'Show attribute name';

  @override
  String get m581RemoveAttribute => 'Use the default Variant label';

  @override
  String get m581AttributeName => 'Attribute name';

  @override
  String get m581Assign => 'Choose group';

  @override
  String get m581Detach => 'Remove from group';

  @override
  String get m581Distinction => 'Distinction (optional)';

  @override
  String get m581CreationDisabled =>
      'Store settings limit group creation, variants, or multiple sizes.';

  @override
  String get m581AddCandidate => 'Add SKU candidate';

  @override
  String get m581SelectAll => 'Select all candidates';

  @override
  String get m581GroupSuggestions => 'Suggest products for this group';

  @override
  String get m581SharedDefaults => 'Set shared defaults';

  @override
  String get m581GenerateCandidates => 'Generate candidate combinations';

  @override
  String get m581VariantLines => 'Variant values, one per line';

  @override
  String get m581SizeLines => 'Sizes with units, one per line';

  @override
  String get m581ReviewGenerated =>
      'Review each selected candidate before saving.';

  @override
  String get m581CandidateNeedsReview => 'Needs review';

  @override
  String get m581ReviewCandidate => 'Review SKU candidate';

  @override
  String get m581BulkPrice => 'Change prices for selected products';

  @override
  String get m581BulkAttributes => 'Edit selected product attributes';

  @override
  String get m581ClearWholesale => 'Clear wholesale price';

  @override
  String get m581KeepAttributes => 'Keep attributes unchanged';

  @override
  String get m581ClearAttribute => 'Clear this attribute';

  @override
  String get m581ArchivedGroups => 'Show archived groups';

  @override
  String get m581ArchiveGroup => 'Archive this group';

  @override
  String get m581ArchiveGroupHelp =>
      'The products can still be sold. Archiving keeps SKU links and history.';

  @override
  String get storeProfileTitle => 'Operating modes';

  @override
  String get storeProfileSimple => 'Simple Operations';

  @override
  String get storeProfileGrowing => 'Growing Operations';

  @override
  String get storeProfileAdvanced => 'Advanced Operations';

  @override
  String get storeProfileCustom => 'Custom';

  @override
  String get storeProfileTemplate => 'Choose an operating mode';

  @override
  String get storeProfileReset => 'Restore mode defaults';

  @override
  String get storeProfileMigrated => 'Existing store configuration';

  @override
  String get storeProfileAdjusted => 'Customized';

  @override
  String get storeProfileIdentity => 'Credit customer identity';

  @override
  String get storeProfileLegacyPhone => 'Existing phone policy';

  @override
  String get storeProfileUniqueName => 'Unique name, optional phone';

  @override
  String get storeProfileRequiredPhone => 'Unique phone required';

  @override
  String get storeProfileHiddenRequired =>
      'Show a field before you require it.';

  @override
  String get storeProfileChooseTemplate => 'Choose an operating mode first.';

  @override
  String get storeProfileKeepRecords =>
      'The change keeps products, balances, and transaction history.';

  @override
  String get storeProfileCostImpact => 'Tracked products with unknown cost';

  @override
  String get storeProfileIdentityImpact => 'Members needing an identity review';

  @override
  String get storeProfileMemberNameUsed => 'Another member has this name.';

  @override
  String get storeProfileMemberPhoneOptional =>
      'Optional. Use a valid number if provided.';

  @override
  String get storeProfileLegacyMember =>
      'Existing member. Confirm the correct record before selecting.';

  @override
  String get storeProfileSingleSize => 'Weight or volume';

  @override
  String get storeProfilePurchasing => 'Purchase cost';

  @override
  String get storeProfileWholesale => 'Wholesale price';

  @override
  String get storeProfilePackaging => 'Multiple units';

  @override
  String get storeProfileWarranty => 'Warranty';

  @override
  String get storeProfileDebts => 'Customer credit';

  @override
  String get storeProfileReturns => 'Sales returns';

  @override
  String get storeProfileCashAudit => 'Detailed cash audit';

  @override
  String get storeProfileSupplierFinance => 'Supplier bills and returns';

  @override
  String get storeProfileOnboardingHelp =>
      'The operating mode shapes how the app works for your store. You can change it after setup.';

  @override
  String get storeProfileLocalOwnerHelp =>
      'Someone who can use this unlocked device can access ordinary store management.';

  @override
  String get storeProfileUseWithoutPin => 'Start without a PIN';

  @override
  String get storeProfileContinueWithPin => 'Continue to PIN setup';

  @override
  String get storeProfileContinueLocal => 'Continue to store management';

  @override
  String get storeProfileSensitiveNeedsPin =>
      'Set up an owner PIN first. Then return and authenticate to perform this action.';

  @override
  String get storeProfileSetupPin => 'Set up owner PIN';

  @override
  String get storeProfileRecoverySaved => 'I saved my recovery code.';

  @override
  String get storeProfileConfirmPin => 'Confirm PIN';

  @override
  String get storeProfileSimulation => 'Simulation';

  @override
  String get storeProfileSimulationHelp =>
      'Practice with sample products. Changes stay on this screen.';

  @override
  String get storeProfileSimulationSales => 'Practice transactions';

  @override
  String get storeProfileLocalOwnerConflict =>
      'Use a single-role store and disable any LAN pairing or cashier lock that uses the owner PIN first.';

  @override
  String get managementOwnerStartWithoutPin => 'Start without a PIN for Owner';

  @override
  String get managementWarehouseStartWithoutPin =>
      'Start without a PIN for Warehouse';

  @override
  String get managementOwnerRequirePin => 'Require a PIN for Owner';

  @override
  String get managementWarehouseRequirePin => 'Require a PIN for Warehouse';

  @override
  String get managementPinFreeActive =>
      'Routine access is open without a PIN or fingerprint.';

  @override
  String get managementPinFreeConfirmation =>
      'Anyone who can use this unlocked device can open this role. Saved PINs and fingerprint settings are kept. Enter the current owner PIN to confirm.';

  @override
  String get storeProfileFirstProduct => 'Add your first product';

  @override
  String get storeProfileFirstSale => 'Complete your first sale at the cashier';

  @override
  String get storeProfileDismissGuide => 'Dismiss guide';

  @override
  String get storeProfileFirstReceiptTip =>
      'Sale saved. Set up a printer or an encrypted backup in Management.';

  @override
  String get storeProfileWebBackupTip =>
      'Sale saved. Protect your data with an encrypted Web backup from Management.';

  @override
  String get storeProfileSearchTip =>
      'Search by name, code, or barcode. Check the result before adding it.';

  @override
  String get storeProfileDebtTip =>
      'Choose a customer to record the debt. Later repayments settle that same debt.';

  @override
  String get storeProfileReportTip =>
      'Choose a date range to see sales, payments, and profit.';

  @override
  String get storeProfileChecklist => 'Setup checklist';

  @override
  String get storeProfileGuideDone => 'Available';

  @override
  String get storeProfileGuidePending => 'Pending';

  @override
  String get storeProfileAbout => 'About SkyBee';

  @override
  String get storeProfileFeatureDisabled =>
      'You can enable this feature under Operating modes.';

  @override
  String get deepGroupAliases => 'Group aliases, one per line';

  @override
  String get deepAliasInvalid =>
      'Use up to 20 aliases with 2–80 characters each.';

  @override
  String get deepAliasConflict =>
      'This alias is already used in the catalogue.';

  @override
  String get deepGlobal => 'Catalogue search';

  @override
  String get deepScoped => 'Group search';

  @override
  String get deepAllGroup => 'Whole group';

  @override
  String get deepOriginal => 'Original search';

  @override
  String get deepBackToGroup => 'Return to group';

  @override
  String get deepExpandTypos => 'Check more items for typos';

  @override
  String get cashierStockEmpty => 'Out of stock';

  @override
  String get cashierStockExpired => 'Expired stock';

  @override
  String get cashierStockReserved => 'Stock reserved';

  @override
  String get deepTypoBudgetNotice =>
      'Typo matching checks a limited set of items. Try a more specific search if an item is missing.';

  @override
  String get deepLayers => 'View product group';

  @override
  String get deepSeeAll => 'See all results';

  @override
  String get deepWithoutValue => 'No value';

  @override
  String get deepNarrowFacet => 'Type to find more options.';

  @override
  String get deepCart => 'View cart';

  @override
  String get storeProfileRestoreDrive => 'Restore from Google Drive';

  @override
  String get storeProfileMoreArchives => 'Load more archives';

  @override
  String get storeProfileRestoreFile => 'Restore from a backup file';

  @override
  String get m573PartialProfit => 'Partial gross profit';

  @override
  String get m573UnknownProfit => 'Profit is unknown';

  @override
  String get m573NoActivity => 'No transactions yet';

  @override
  String get m573IncompleteCogs => 'Incomplete';

  @override
  String m573KnownCoverage(String percent) {
    return 'COGS known for $percent%';
  }

  @override
  String get m573KnownSales => 'Net sales with known COGS';

  @override
  String get m573UnknownSales => 'Net sales with unknown COGS';

  @override
  String get m573KnownCogs => 'Known COGS';

  @override
  String get m573KnownActivity => 'Sales activity with known COGS';

  @override
  String get m573SalesActivity => 'Sales activity including returns';

  @override
  String get m573PartialExplanation =>
      'Profit uses sales and returns with known COGS. Unknown costs are excluded from the calculation.';

  @override
  String get m573ProfitDetails => 'COGS details';

  @override
  String get m573ProfitResult => 'Period gross profit';

  @override
  String get m573CoveragePercent => 'COGS coverage (%)';

  @override
  String get m573ProfitStatus => 'Gross profit status';

  @override
  String get m573GroupSearch => 'Group search';

  @override
  String get m59ShareReceipt => 'Share receipt';

  @override
  String get m59DownloadReceipt => 'Download receipt';

  @override
  String get m59ReceiptText => 'Receipt text';

  @override
  String get m59ReceiptPdf => 'Receipt PDF';

  @override
  String get m59ShareFailed =>
      'Could not prepare or open the digital receipt. Try again.';

  @override
  String get m59InvalidFile => 'Invalid file. Use XLSX or UTF-8 CSV/TSV.';

  @override
  String get m59FileLimit =>
      'The file or selection exceeds the limit. Split the data into smaller files.';

  @override
  String get m59Encoding => 'Save a copy as UTF-8 CSV and try again.';

  @override
  String get m59ReviewAgain =>
      'The data or access changed. Open and review again.';

  @override
  String get m59CatalogTransfer => 'Catalog import and export';

  @override
  String get m59PickFile => 'Choose XLSX, CSV, or TSV';

  @override
  String get m59Worksheet => 'Worksheet';

  @override
  String get m59Header => 'Header row';

  @override
  String get m59Mapping => 'Column mapping';

  @override
  String get m59Ignore => 'Ignore column';

  @override
  String get m59Suggested => 'Suggested from the header and samples';

  @override
  String get m59ReviewMapping => 'Confirm mapping and preview';

  @override
  String get m59NumberFormat => 'Number format in the file';

  @override
  String get m59Neutral => 'Check for ambiguity';

  @override
  String get m59Indonesian => 'Indonesian · 12.500,00';

  @override
  String get m59English => 'English · 12,500.00';

  @override
  String get m59DateOrder => 'Date order in the file';

  @override
  String get m59DayFirst => 'Day / month / year';

  @override
  String get m59MonthFirst => 'Month / day / year';

  @override
  String get m59OpeningStock =>
      'Post opening stock from the file for new products in base units';

  @override
  String get m59ConfirmZero =>
      'I reviewed the rows with a confirmed zero purchase cost';

  @override
  String get m59CacheFormula => 'Use reviewed cached formula values';

  @override
  String get m59CacheWarning =>
      'The file contains formulas. Preview uses their cached values only with your approval.';

  @override
  String get m59Preview => 'Import preview';

  @override
  String get m59NewRow => 'New';

  @override
  String get m59Existing => 'Existing, will skip';

  @override
  String get m59Problem => 'Needs correction';

  @override
  String get m59Ready => 'Ready to post';

  @override
  String get m59Commit => 'Post import';

  @override
  String get m59Added => 'Rows posted';

  @override
  String get m59Row => 'Row';

  @override
  String get m59ShowProblems => 'Show problems';

  @override
  String get m59Template => 'Download empty template';

  @override
  String get m59Export => 'Export active catalog';

  @override
  String get m59FileFormat => 'File format';

  @override
  String get m59DataType => 'Data type';

  @override
  String get m59Value => 'Invalid or ambiguous value';

  @override
  String get m59NumericIdentifier =>
      'Excel may have lost leading zeros or digits. Correct the source as text.';

  @override
  String get m59FileDuplicate => 'Repeated identity in file';

  @override
  String get m59Conflict => 'Identity points to different or archived records';

  @override
  String get m59Missing => 'Required field is missing or unmapped';

  @override
  String get m59Unsupported =>
      'The current store configuration cannot represent this field or value';

  @override
  String get m59IdentityRequired =>
      'Provide a SKU or barcode to match a later import';

  @override
  String get m59MasterAmbiguous => 'A related record has multiple matches';

  @override
  String get m59ExplicitUnit =>
      'Confirm stock quantities use the displayed base unit';

  @override
  String get m59ReportIssues => 'Download issue report';

  @override
  String get m59ConfirmImport =>
      'Check the worksheet, prices, units and quantities shown.';

  @override
  String get m59ProfileSave => 'Save local mapping';

  @override
  String get m59ProfileLoad => 'Load local mapping';

  @override
  String get m59ProfileMissing =>
      'There is no saved mapping for this header pattern.';

  @override
  String get m59Formats =>
      'XLSX, CSV and TSV files are read locally. Convert other formats to one of these before importing.';

  @override
  String get m59NoRows => 'There are no rows to process.';

  @override
  String get m59Archived => 'Catalog exports include active records.';

  @override
  String get m59BasicUnits => 'Catalog base units';

  @override
  String get m59UpdateExisting => 'Update matched product attributes';

  @override
  String get m59ExportScope =>
      'Active products and master records. History, financial balances and batches are excluded.';

  @override
  String get m59ConfirmBackup =>
      'Create and verify a local backup before updating existing products.';

  @override
  String get m59FailedRow => 'Posting failed. This group of rows rolled back.';

  @override
  String get m59Updated => 'Will update';

  @override
  String get m59CancelJob => 'Stop import';

  @override
  String get m59CatalogOnly =>
      'Stock is posted only when you select opening stock for new products.';

  @override
  String get m59IdHeader => 'Indonesian headers';

  @override
  String get m59EnHeader => 'English headers';

  @override
  String get m59TypeProducts => 'Products';

  @override
  String get m59TypeCategories => 'Categories';

  @override
  String get m59TypeSuppliers => 'Suppliers';

  @override
  String get m59TypeShelves => 'Shelves';

  @override
  String get m59TypeMembers => 'Members';

  @override
  String get m59TypeGroups => 'Product groups';

  @override
  String get m59ManualMapping => 'Review or choose the mapping manually';

  @override
  String get m59EmptyStock =>
      'I verified that blank opening stock means zero for new tracked products';

  @override
  String get m59NextRows => 'Review next rows';

  @override
  String get m59ApplyHeader => 'Use this header row';

  @override
  String get m59Delimiter => 'CSV delimiter';

  @override
  String get m59AutoDelimiter => 'Detect automatically';

  @override
  String get m59Comma => 'Comma';

  @override
  String get m59Semicolon => 'Semicolon';

  @override
  String get m59Tab => 'Tab';

  @override
  String get m59PostedRows => 'Posted during this import session';

  @override
  String get m59NoImportIssues => 'This page has no issues.';

  @override
  String get m59PagePrevious => 'Previous columns';

  @override
  String get m59PageNext => 'Next columns';

  @override
  String get m59Before => 'Before';

  @override
  String get m59After => 'Reviewed data';

  @override
  String get m59SelectedPage =>
      'Review up to 100 rows on this page before posting.';

  @override
  String get m59CommitGroups =>
      'Rows are saved in groups of up to two. Completed groups stay saved if posting stops. Review this page again to continue.';

  @override
  String get m59FileReadFailed =>
      'Could not open the file. Check its permissions, size and format.';

  @override
  String get m59SelectedInput =>
      'File selected. Open it to review the catalog.';

  @override
  String get m59OpenSelection => 'Open selected file';

  @override
  String get m59FileWriteFailed =>
      'Could not verify the saved file. Choose the destination again.';

  @override
  String get m59FileVerified => 'File written and verified by reading it back.';

  @override
  String get m510Adaptive => 'Adaptive pricing';

  @override
  String get m510TieredWholesale => 'Tiered wholesale';

  @override
  String get m510Categories => 'Customer price categories';

  @override
  String get m510SpecialPrices => 'Category-specific prices';

  @override
  String get m510ProductPromos => 'Adaptive product promotions';

  @override
  String get m510TransactionPromos => 'Minimum-spend promotions';

  @override
  String get m510PackagePromos => 'Bundle and gift promotions';

  @override
  String get m510Scheduling => 'Promotion scheduling';

  @override
  String get m510PricingRange =>
      'The amount exceeds the supported pricing range.';

  @override
  String get m510PricingTooComplex =>
      'The promotion combination is too large. Reduce quantities or limit package uses per sale.';

  @override
  String get m510BelowCost =>
      'The selected price is below cost. Review it before proceeding.';

  @override
  String get m510CategoryConflict =>
      'This price category name is already in use.';

  @override
  String get m510General => 'General customer';

  @override
  String get m510CategoryDiscount => 'Category discount (%)';

  @override
  String get m510Position => 'Sort position';

  @override
  String get m510Overrides => 'Exclusions and SKU prices';

  @override
  String get m510Excluded => 'Excluded';

  @override
  String get m510FixedPrice => 'Fixed price';

  @override
  String get m510Percent => 'Percentage';

  @override
  String get m510Amount => 'Fixed discount';

  @override
  String get m510Gift => 'Buy X get Y';

  @override
  String get m510Bundle => 'Bundle';

  @override
  String get m510Spend => 'Minimum spend';

  @override
  String get m510AmountMinor => 'Amount in currency minor units';

  @override
  String get m510Minimum => 'Minimum units';

  @override
  String get m510MaximumDiscount => 'Maximum discount';

  @override
  String get m510MaximumUses => 'Maximum bundles per sale';

  @override
  String get m510Bought => 'Purchase item';

  @override
  String get m510GiftItem => 'Gift item';

  @override
  String get m510Scope => 'Promotion scope';

  @override
  String get m510AllProducts => 'All products';

  @override
  String get m510BySku => 'Selected SKUs';

  @override
  String get m510ByGroup => 'Product groups';

  @override
  String get m510ByCategory => 'Product categories';

  @override
  String get m510StartDate => 'Start date (YYYY-MM-DD)';

  @override
  String get m510EndDate => 'Inclusive end date (YYYY-MM-DD)';

  @override
  String get m510StartTime => 'Start time (HH:MM)';

  @override
  String get m510EndTime => 'End time (HH:MM)';

  @override
  String get m510ScheduleHelp =>
      'The schedule uses the store time zone. The end time is exclusive.';

  @override
  String get m510Weekdays => 'Start days (Monday–Sunday)';

  @override
  String get m510Mon => 'Mon';

  @override
  String get m510Tue => 'Tue';

  @override
  String get m510Wed => 'Wed';

  @override
  String get m510Thu => 'Thu';

  @override
  String get m510Fri => 'Fri';

  @override
  String get m510Sat => 'Sat';

  @override
  String get m510Sun => 'Sun';

  @override
  String get m510Simulate => 'Simulate promotion';

  @override
  String get m510PreviewBasket => 'Simulation basket';

  @override
  String get m510Normal => 'Effective normal price';

  @override
  String get m510Retail => 'Retail price';

  @override
  String get m510Selected => 'Selected price';

  @override
  String get m510Savings => 'Savings';

  @override
  String get m510PromoSavings => 'Promotion savings';

  @override
  String get m510KnownCost => 'Cost of covered items';

  @override
  String get m510UnknownCost => 'Some or all costs are unknown.';

  @override
  String get m510NormalProfit => 'Normal gross profit';

  @override
  String get m510PromoProfit => 'Promotional gross profit';

  @override
  String get m510Volume =>
      'Equivalent baskets for the profit of 100 normal baskets';

  @override
  String get m510UnavailableVolume => 'Volume estimate unavailable.';

  @override
  String get m510SimAt => 'Simulate at scheduled start';

  @override
  String get m510Publish => 'Save rule';

  @override
  String get m510PublishHelp =>
      'This change can affect open drafts. Cashiers review updated prices before payment.';

  @override
  String get m510Duplicate => 'Duplicate rule';

  @override
  String get m510Archived => 'Archived';

  @override
  String get m510Disabled => 'Disabled';

  @override
  String get m510Scheduled => 'Scheduled or outside schedule';

  @override
  String get m510RestoreRule => 'Restore rule';

  @override
  String get m510ActivationHelp =>
      'Activation can apply an existing wholesale price from one unit unless tiers are configured. Special prices depend on price categories. Scheduling, bundle and spend promotions depend on product promotions.';

  @override
  String get m510LegacyTier =>
      'The existing wholesale price applies from one unit when tiered wholesale is enabled and the tier list is empty.';

  @override
  String get m510MemberChoose => 'Link member';

  @override
  String get m510AddGift => 'Add item to qualify';

  @override
  String get m510Unqualified =>
      'The promotion was not selected. Check the schedule, minimum, scope and competing prices.';

  @override
  String get m510UpdatePrice => 'Review updated prices';

  @override
  String get m510Rule => 'Rule';

  @override
  String get scheduledBackupTitle => 'Scheduled automatic backup';

  @override
  String scheduledBackupDue(String time) {
    return 'The store backup was scheduled for $time.';
  }

  @override
  String get scheduledBackupHint =>
      'Checkout may have to wait while a backup is created. Choose a quiet time for the store.';

  @override
  String scheduledBackupDeadline(String time) {
    return 'Snooze deadline: $time.';
  }

  @override
  String get scheduledBackupSnooze => 'Snooze 1 hour';

  @override
  String scheduledBackupSnoozeUntil(String time) {
    return 'Snooze until $time';
  }

  @override
  String get scheduledBackupNow => 'Back up now';

  @override
  String scheduledBackupPostponed(String time) {
    return 'Backup snoozed until $time.';
  }

  @override
  String get scheduledBackupDecisionChanged =>
      'The backup schedule changed. Your choice was not saved.';

  @override
  String get scheduledBackupRunning => 'Automatic backup in progress';

  @override
  String get scheduledBackupSnapshot =>
      'A store backup is being created. Checkout may wait briefly.';

  @override
  String get scheduledBackupFinishing =>
      'Verifying or uploading the encrypted backup.';

  @override
  String get scheduledBackupCheckoutWaiting => 'Waiting for the store backup…';

  @override
  String get scheduledBackupSettings => 'Automatic backup schedule';

  @override
  String get scheduledBackupDailyTime => 'Daily time in the store timezone';

  @override
  String get scheduledBackupHours => 'Maximum snooze';

  @override
  String scheduledBackupHourCount(int count) {
    return '$count hours';
  }

  @override
  String get m512Title => 'Customer loyalty';

  @override
  String get m512Points => 'Purchase points';

  @override
  String get m512Tiers => 'Automatic loyalty tiers';

  @override
  String get m512EnablePoints => 'Enable purchase points';

  @override
  String get m512EnableTiers => 'Enable automatic tiers';

  @override
  String get m512ControlsHelp =>
      'Programs take effect after the Owner reviews and saves the settings. Existing balances and promised points are retained.';

  @override
  String get m512Step => 'Spend per earning threshold (minor units)';

  @override
  String get m512Earn => 'Points per threshold';

  @override
  String get m512Value => 'Redemption value per point (minor units)';

  @override
  String get m512Minimum => 'Minimum points per redemption';

  @override
  String get m512MaxPoints => 'Maximum points per sale (optional)';

  @override
  String get m512MaxAmount => 'Maximum discount (minor units, optional)';

  @override
  String get m512MaxPercent => 'Maximum percentage of eligible total';

  @override
  String get m512Expiry => 'Expiry';

  @override
  String get m512NoExpiry => 'No expiry';

  @override
  String get m512Months => 'months';

  @override
  String get m512AllowPromo => 'Allow redemption with promotions';

  @override
  String get m512Example => 'Sample spend (minor units)';

  @override
  String get m512Simulate => 'Review impact';

  @override
  String get m512Earned => 'Points earned';

  @override
  String get m512MaxRedeem => 'Redemption limit';

  @override
  String get m512Redeem => 'Redeem points';

  @override
  String get m512RedemptionUnavailable =>
      'Redemption unavailable. Review balance, promotions, expiry and price choices, or remove the redemption.';

  @override
  String get m512Invalid => 'Check rule values, thresholds and tier order.';

  @override
  String get m512Period => 'Evaluation period';

  @override
  String get m512Rolling => 'Rolling months';

  @override
  String get m512Lifetime => 'Lifetime';

  @override
  String get m512CalendarMonth => 'Calendar month';

  @override
  String get m512CalendarYear => 'Calendar year';

  @override
  String get m512HistoryOpt => 'Include eligible historical paid sales';

  @override
  String get m512HistoryHelp =>
      'Evaluation uses recorded sales and does not award historical points.';

  @override
  String get m512Grace => 'Downgrade grace period (days)';

  @override
  String get m512AddTier => 'Add tier';

  @override
  String get m512TierName => 'Tier name';

  @override
  String get m512Spend => 'Net spend (minor units)';

  @override
  String get m512Sales => 'Paid sales';

  @override
  String get m512VisitDays => 'Visit days';

  @override
  String get m512Multiplier => 'Points multiplier (e.g. 1.50)';

  @override
  String get m512Category => 'Price category';

  @override
  String get m512NoTier => 'No tier reached';

  @override
  String get m512Manual => 'Manual category';

  @override
  String get m512AutomaticCategory => 'Automatic category';

  @override
  String get m512NoCategory => 'No price category';

  @override
  String get m512Available => 'Available points';

  @override
  String get m512Pending => 'Points pending payment';

  @override
  String get m512Deficit => 'Points deficit';

  @override
  String get m512PointHistory => 'Points history';

  @override
  String get m512TierHistory => 'Tier history';

  @override
  String get m512Adjustment => 'Adjust points';

  @override
  String get m512Delta => 'Points change (e.g. −10)';

  @override
  String get m512Reason => 'Adjustment reason';

  @override
  String get m512BalanceAfter => 'Balance after adjustment';

  @override
  String get m512Automatic => 'Automatic';

  @override
  String get m512General => 'General customer';

  @override
  String get m512Retail => 'Retail';

  @override
  String get m512PriceChoice => 'Price choice';

  @override
  String get m512RetailHelp =>
      'Retail mode excludes promotions and points discounts.';

  @override
  String get m512CategoryMinimum => 'Minimum base units (optional)';

  @override
  String get m512Discount => 'Points discount';

  @override
  String get m512Balance => 'Points balance';

  @override
  String get m512EarnEvent => 'Earned';

  @override
  String get m512RedeemEvent => 'Redeemed';

  @override
  String get m512ReverseEvent => 'Reversal';

  @override
  String get m512ExpiryEvent => 'Expired';

  @override
  String get m512RestoreEvent => 'Points returned';

  @override
  String get m512AdjustEvent => 'Adjustment';

  @override
  String get m512OffsetEvent => 'Expiry reconciliation';

  @override
  String get m512NextTier => 'Next tier requirements';

  @override
  String get m512ReviewHelp =>
      'The new point value applies to future redemptions. Existing earning commitments and lot expiry use their original rules.';

  @override
  String get m512NoEvents => 'No history yet';

  @override
  String get m512NextPage => 'Load more';

  @override
  String get m512Refresh => 'Reload loyalty';

  @override
  String get m512TierCounts => 'Members by tier';

  @override
  String get m512PointsPerUnit => 'Redemption value per point';

  @override
  String get m513Methods => 'Payment methods';

  @override
  String get m513Admin => 'Administration fee';

  @override
  String get m513Custom => 'Custom payment methods';

  @override
  String get m513Fees => 'Processing fee estimates';

  @override
  String get m513New => 'Add payment method';

  @override
  String get m513Kind => 'Payment type';

  @override
  String get m513Order => 'Display order';

  @override
  String get m513Icon => 'Icon';

  @override
  String get m513Destination => 'Destination label';

  @override
  String get m513Notes => 'Internal notes';

  @override
  String get m513Active => 'Active';

  @override
  String get m513Inactive => 'Inactive';

  @override
  String get m513Invalid => 'Check the payment rule name, scope, and values.';

  @override
  String get m513Changed =>
      'The payment method or total changed. Review the amount and payment selection.';

  @override
  String get m513UnavailableMethod => 'Method unavailable';

  @override
  String get m513AddPayment => 'Add noncash payment';

  @override
  String get m513RemovePayment => 'Remove noncash payment';

  @override
  String get m513debitCard => 'Debit card';

  @override
  String get m513creditCard => 'Credit card';

  @override
  String get m513wallet => 'Digital wallet';

  @override
  String get m513other => 'Other noncash';

  @override
  String get m513qris => 'QRIS';

  @override
  String get m513transfer => 'Bank transfer';

  @override
  String get m513cash => 'Cash';

  @override
  String get m513Mdr => 'Processing fee (MDR)';

  @override
  String get m513MerchantHelp =>
      'The merchant bears processing fees. Estimates follow provider rates and do not change the customer’s bill.';

  @override
  String get m513Unknown => 'Unknown';

  @override
  String get m513Fixed => 'Fixed amount';

  @override
  String get m513Percent => 'Percentage';

  @override
  String get m513Rate => 'Rate (%)';

  @override
  String get m513Bands => 'Add inclusive amount limit';

  @override
  String get m513Through => 'Up to and including';

  @override
  String get m513FinalBand => 'Above the final limit';

  @override
  String get m513NoFee => 'No fee';

  @override
  String get m513TemplateMicro => 'BI · Micro merchant (UMI)';

  @override
  String get m513TemplateRegular => 'BI · Small, medium, or large merchant';

  @override
  String get m513Templates =>
      'BI templates effective 1 October 2026 (release 28/159/DKom). Select the classification confirmed by your provider.';

  @override
  String get m513Simulate => 'Simulate payment amount';

  @override
  String get m513Net => 'Estimated net receipts';

  @override
  String get m513AdminHelp =>
      'Use a disclosed charge for a service the store provides. The charge applies equally across payment methods.';

  @override
  String get m513AdminLabel => 'Name on receipt';

  @override
  String get m513All => 'All qualifying service sales';

  @override
  String get m513Selected => 'Selected products or categories';

  @override
  String get m513Minimum => 'Minimum eligible subtotal';

  @override
  String get m513Maximum => 'Maximum charge';

  @override
  String get m513Basis => 'Eligible subtotal';

  @override
  String get m513ChooseProduct => 'Select product or service';

  @override
  String get m513FeeReports => 'Payments and fees summary';

  @override
  String get m513Gross => 'Gross collections';

  @override
  String get m513AdminReturned => 'Administration fee reductions';

  @override
  String get m513Confirmed => 'Confirm noncash receipt';

  @override
  String get m513RefundOriginal => 'Noncash refund method';

  @override
  String get m513FeeCoverage => 'Payments with unknown fees';

  @override
  String get m513AfterFees =>
      'Merchandise gross profit after estimated payment fees';

  @override
  String get m513NonCashRefund => 'Noncash refunds';

  @override
  String get m513Correction => 'Payment corrections';

  @override
  String get m513Image => 'QRIS image';

  @override
  String get m513ConfirmEach =>
      'I checked receipt and amount for each separate noncash payment';

  @override
  String get m513ActualRefundMethod => 'Actual refund method';

  @override
  String get m513OriginalPaymentSource => 'Original payment source (optional)';

  @override
  String get m513NoOriginalSource => 'No original payment link';

  @override
  String get m513ArchivedOriginal => 'Archived original method';

  @override
  String get m513RefundFee => 'Refund processing fee';

  @override
  String get m513ConfirmedRefundFees => 'Confirmed refund processing fees';

  @override
  String get m513UnknownRefundFees => 'Refunds with unknown processing fees';

  @override
  String get m513RecordRefundFee => 'Record or correct fee';

  @override
  String get m513RefundFeeKnown => 'Fee confirmed by provider';

  @override
  String get m513RefundFeeReason => 'Reason or provider evidence reference';

  @override
  String get m513RefundFeeInvalid => 'Check the refund fee amount and reason.';

  @override
  String get m513RefundFeeHelp =>
      'Use the actual provider fee and a reason. The customer refund amount follows the return.';

  @override
  String get m513RefundFactsCheck => 'Refund method and fee facts';

  @override
  String get m513AfterFeesHelp =>
      'Merchandise gross profit less estimated incoming payment fees. Administration revenue and refund fees are shown separately.';

  @override
  String get settingsStoreOperations => 'Store & Operations';

  @override
  String get settingsCatalogInventory => 'Catalog, Inventory & Features';

  @override
  String get settingsPricingPromotions => 'Pricing & Promotions';

  @override
  String get settingsCustomersLoyalty => 'Customers & Loyalty';

  @override
  String get settingsReceiptsPrinters => 'Receipts & Printers';

  @override
  String get settingsDevicesAppearance => 'Devices & Appearance';

  @override
  String get settingsDataSecurity => 'Data & Security';

  @override
  String get settingsStoreLogo => 'Store logo';

  @override
  String get settingsStorePreset => 'Operating mode';

  @override
  String get settingsTaskPattern => 'Store management pattern';

  @override
  String get settingsCatalogFeatures => 'Catalog features';

  @override
  String get settingsPricingFeatures => 'Pricing and promotion features';

  @override
  String get settingsInventoryAlerts => 'Inventory alerts';

  @override
  String get settingsPrinter => 'Bluetooth and USB printers';

  @override
  String get settingsLabelProfiles => 'Product label settings';

  @override
  String get settingsNotifications => 'Notifications & Reminders';

  @override
  String get settingsPrinterFont => 'Print text size';

  @override
  String get settingsSearch => 'Search settings...';

  @override
  String get settingsNoMatches => 'No settings found';

  @override
  String get settingsClearHistory => 'Clear history';

  @override
  String get settingsReturnResults => 'Return to search results';

  @override
  String get settingsOwnerPin => 'Owner PIN';

  @override
  String get settingsOwnerPinConfigured =>
      'An owner PIN is already configured.';

  @override
  String get settingsAdminType => 'Admin fee calculation type';

  @override
  String get settingsAdminScope => 'Admin fee scope';

  @override
  String get settingsAdminNeedsFixed =>
      'To set a fixed amount, choose Fixed amount as the admin fee calculation type.';

  @override
  String get settingsAdminNeedsPercent =>
      'To set a rate, choose Percentage as the admin fee calculation type.';

  @override
  String get settingsLoyaltyRollingDuration => 'Rolling period duration';

  @override
  String get settingsLoyaltyNeedsRolling =>
      'Duration is available when Evaluation period uses Rolling months.';

  @override
  String get settingsBackupScheduleNeedsDrive =>
      'Connect Google Drive to configure the backup schedule.';

  @override
  String get settingsBackupDriveRetry =>
      'Google Drive settings could not be loaded.';

  @override
  String get settingsBackupNeedsDrive =>
      'Connect Google Drive to use this setting.';

  @override
  String get settingsReceiptPostalNeedsAddress =>
      'Show the store address to configure whether the postal code is included.';

  @override
  String get settingsThemeSchedulePrerequisite =>
      'Choose Automatic by time to set when light and dark modes start.';

  @override
  String get settingsCashierPinNeedsLock =>
      'Enable the cashier lock to choose a PIN source.';

  @override
  String get taxGroup => 'Tax & Finance';

  @override
  String get taxTitle => 'Tax management';

  @override
  String get taxReport => 'Tax';

  @override
  String get taxEnabled => 'Enable tax management';

  @override
  String get taxProfile => 'Store tax status';

  @override
  String get taxLocal => 'PBJT applies under the local regulation I reviewed';

  @override
  String get taxDefault => 'Default rule including new imported products';

  @override
  String get taxRules => 'Tax rules and groups';

  @override
  String get taxProducts => 'Product and category classification';

  @override
  String get taxMode => 'Prices include tax (inclusive)';

  @override
  String get taxFee => 'Administration fee tax';

  @override
  String get taxReceipt => 'Show base factor on receipts';

  @override
  String get taxHistory => 'Tax change history';

  @override
  String get taxInfo => 'Tax guidance and sources';

  @override
  String get taxIncluded => 'Tax included';

  @override
  String get taxAdded => 'Tax added';

  @override
  String get taxPreview => 'Review changes';

  @override
  String get taxReviewRequired =>
      'Check status, dates, rates, classifications and admin fees. Free goods and special schemes require owner review.';

  @override
  String get taxNotice =>
      'Operational records only. No official invoices or filings. Confirm PKP status and eligible items. General PPN at 12% × 11/12 is limited to eligible supplies. Full PPN only where applicable. General PBJT needs a local rate. No PPnBM, special schemes, taxable gifts or stacking.';

  @override
  String get taxConfirm =>
      'I confirm status, scope, rates, prices and seller discounts including points. Catalog prices stay unchanged. Changes apply to future sales. Disabling collection preserves obligations and history.';

  @override
  String get taxRecorded =>
      'Recorded sales tax includes credit sales. Receipts, remittances and input tax are separate.';

  @override
  String get taxGross => 'Gross tax';

  @override
  String get taxReversed => 'Corrections';

  @override
  String get taxNet => 'Net recorded tax';

  @override
  String get taxUnknown => 'Unknown';

  @override
  String get taxDisabled => 'Disabled';

  @override
  String get taxRate => 'Rate (%)';

  @override
  String get taxSource => 'Local regulation or source';

  @override
  String get taxLabel => 'Rule name';

  @override
  String get taxFrom => 'Start (UTC)';

  @override
  String get taxUntil => 'End, exclusive (UTC)';

  @override
  String get taxOutside => 'Outside scope';

  @override
  String get taxZero => 'Zero-rated';

  @override
  String get taxExempt => 'Exempt';

  @override
  String get taxNotCollected => 'Not collected';

  @override
  String get taxCustom => 'Custom sales tax';

  @override
  String get taxInherit => 'Inherit';

  @override
  String get taxBulk => 'Choose products';

  @override
  String get taxCategory => 'Category';

  @override
  String get taxOverride => 'Product override';

  @override
  String get taxProductGroup => 'Product tax group';

  @override
  String get taxExclusive => 'Exclusive';

  @override
  String get taxInclusive => 'Inclusive';

  @override
  String get taxApply => 'Apply';

  @override
  String get taxFactor => 'Base factor (a/b)';

  @override
  String get taxArchive => 'Archive';

  @override
  String get taxSchedule => 'Schedule revision';

  @override
  String get taxImpact => 'Affected products';

  @override
  String get taxSearch => 'Search by name';

  @override
  String get taxNext => 'Next';

  @override
  String get taxOrigin => 'Origin';

  @override
  String get taxNoData => 'No data';

  @override
  String get taxBase => 'Tax base';

  @override
  String get taxSales => 'Pre-tax merchandise';

  @override
  String get taxAll => 'All';

  @override
  String get taxPkpGuide =>
      'PKP can select PPN. Non-PKP cannot collect PPN. Configure PBJT separately.';

  @override
  String get taxNew => 'Add rule';

  @override
  String get taxAdminMode => 'Admin fee includes tax';

  @override
  String get taxMinor => 'Preview in minor units. 1 = retail, ≥ = wholesale.';

  @override
  String get taxKeep => 'Keep unchanged';

  @override
  String get taxVaried => 'Mixed values';

  @override
  String get taxSetupOptions => 'Tax configuration';

  @override
  String get taxStartLocal => 'Start at store-local midnight';

  @override
  String get taxEndLocal => 'End at store-local midnight (exclusive)';

  @override
  String get taxCurrent => 'Currently effective';

  @override
  String get taxUpcoming => 'Scheduled';

  @override
  String get taxUnavailableRule =>
      'Rule unavailable or outside its effective window';

  @override
  String get taxInvalidLocalDate =>
      'Check the dates and effective window in the store time zone.';

  @override
  String get taxImmediate => 'Immediate impact';

  @override
  String get taxCatalogUnchanged =>
      'Catalog prices stay unchanged. Preview shows what the customer would pay before cash rounding.';

  @override
  String get taxPayable => 'Payable';

  @override
  String get taxValueNet => 'Net before tax';

  @override
  String get taxRecordedProceeds => 'Recorded net proceeds';

  @override
  String get taxBeforeRounding => 'Before tax and rounding';

  @override
  String get taxAfterRounding => 'Net after rounding';

  @override
  String get taxReduction => 'Cash rounding reduction';

  @override
  String get taxRecordedNetOnly =>
      'Tax rounding breakdown unavailable. Recorded net proceeds are shown.';

  @override
  String get taxHistoricalReturn => 'Return details';

  @override
  String get taxOriginalSale => 'Original sale';

  @override
  String get taxCorrection => 'Recorded tax correction';

  @override
  String get taxUnsupportedFree =>
      'This free item requires special tax treatment. Review it with the owner.';

  @override
  String get taxExplicitRule => 'Saved rule';

  @override
  String get taxExplicitMode => 'Saved mode';

  @override
  String get taxProposedRule => 'Effective rule';

  @override
  String get taxProposedMode => 'Effective mode';

  @override
  String get taxReturnPaid => 'Refund already paid';

  @override
  String get taxReturnRemaining => 'Refund remaining';

  @override
  String get financeMenu => 'Finance';

  @override
  String get financeTitle => 'Business finance';

  @override
  String get financeAccounts => 'Financial accounts';

  @override
  String get financeOpening => 'Opening balances';

  @override
  String get financeMapping => 'Payment method mapping';

  @override
  String get financeHistory => 'Financial journal';

  @override
  String get financeNewAccount => 'Add financial account';

  @override
  String get financeAccountName => 'Account name';

  @override
  String get financeAccountKind => 'Account type';

  @override
  String get financeSetup => 'Set up opening balances';

  @override
  String get financeSetupHint =>
      'Review opening positions to start the journal.';

  @override
  String get financeAvailable => 'Recorded available funds';

  @override
  String get financePending => 'Funds awaiting settlement';

  @override
  String get financeUnknown => 'Balance unknown';

  @override
  String get financeNetMovement => 'Recorded movement since activation';

  @override
  String get financePartialBalance => 'Some opening balances are unknown.';

  @override
  String get financeUnassigned => 'Unassigned';

  @override
  String get financeUnassignedEvents => 'events with no confirmed fund account';

  @override
  String get financeControls => 'Account and payment settings';

  @override
  String get financeArchived => 'Archived';

  @override
  String get financeArchive => 'Archive account';

  @override
  String get financeArchiveBlocked =>
      'Remove the current mappings. An account with activity can be archived once its opening balance is known and its recorded balance is zero.';

  @override
  String get financeOpeningHint =>
      'Opening balances take effect at confirmation. Leave unknown balances blank. Enter 0 for a confirmed zero.';

  @override
  String get financePreviewAt => 'Positions previewed at';

  @override
  String get financeCutoff => 'Recording started at';

  @override
  String get financeConfirmOpening => 'Confirm and start recording';

  @override
  String get financeMappingHint =>
      'Changes apply to future entries. The destination is a recorded account. Cash uses the drawer account when the transaction identifies the drawer as its source.';

  @override
  String get financeDestination => 'Fund destination';

  @override
  String get financePrevious => 'Previous page';

  @override
  String get financeNext => 'Next page';

  @override
  String get financeEmptyHistory =>
      'There are no recorded financial events yet.';

  @override
  String get financeOpenSource => 'Open source record';

  @override
  String get financeSource => 'Source reference';

  @override
  String get financeRelated => 'Related reference';

  @override
  String get financeInvalid => 'Check the name, account type or amount.';

  @override
  String get financeChanged =>
      'The data changed. Go back and review the latest positions or settings.';

  @override
  String get financeCostPartial =>
      'Inventory cost or cost of sales coverage is incomplete.';

  @override
  String get financeTaxPartial =>
      'Historical tax classification is incomplete.';

  @override
  String get financeFeeUnknown => 'Provider fee unknown.';

  @override
  String get financeFeeEstimated =>
      'Source includes an estimated provider fee.';

  @override
  String get financeDrawerUnknown => 'Drawer count variance is unknown.';

  @override
  String get financeEstimatedCost => 'Estimated provider fee';

  @override
  String get financeEstimatedZero => 'Recorded provider fee estimate is zero.';

  @override
  String get financeActualFee => 'Actual provider fee revision';

  @override
  String get financeName_drawer => 'Cash drawer';

  @override
  String get financeName_reserve => 'Cash reserve';

  @override
  String get financeName_bank => 'Bank account';

  @override
  String get financeName_wallet => 'Digital wallet';

  @override
  String get financeName_pending => 'Pending settlement';

  @override
  String get financeName_other => 'Other fund account';

  @override
  String get financeName_unassigned => 'Unassigned funds';

  @override
  String get financeName_receivable => 'Customer receivables';

  @override
  String get financeName_inventory => 'Recorded inventory value';

  @override
  String get financeName_supplierPayable => 'Supplier payables';

  @override
  String get financeName_supplierCredit => 'Supplier credits';

  @override
  String get financeName_refundPayable => 'Refunds due';

  @override
  String get financeName_tax => 'Recorded pass-through tax';

  @override
  String get financeName_goods => 'Goods proceeds';

  @override
  String get financeName_admin => 'Service charge proceeds';

  @override
  String get financeName_cogs => 'Cost of sales';

  @override
  String get financeName_costBasis => 'Non-stock reference cost';

  @override
  String get financeName_inventoryFunding => 'Unclassified stock funding';

  @override
  String get financeName_stockAdjustment => 'Stock adjustment or loss';

  @override
  String get financeName_providerCost => 'Actual provider cost';

  @override
  String get financeName_providerClearing => 'Recorded provider fee clearing';

  @override
  String get financeName_drawerCounterpart => 'Unclassified drawer counterpart';

  @override
  String get financeName_openingOffset => 'Opening position offset';

  @override
  String get financeName_sale => 'Sale';

  @override
  String get financeName_collection => 'Receivable collection';

  @override
  String get financeName_paymentReversal => 'Payment reversal';

  @override
  String get financeName_saleReversal => 'Sale cancellation';

  @override
  String get financeName_saleReturn => 'Sale return';

  @override
  String get financeName_refund => 'Refund payout';

  @override
  String get financeName_refundFee => 'Refund fee observation';

  @override
  String get financeName_stock => 'Inventory value movement';

  @override
  String get financeName_supplierInvoice => 'Supplier invoice';

  @override
  String get financeName_supplierVoid => 'Supplier invoice cancellation';

  @override
  String get financeName_supplierPayment => 'Supplier payment';

  @override
  String get financeName_supplierPaymentReversal => 'Supplier payment reversal';

  @override
  String get financeName_supplierCreditReversal => 'Supplier credit reversal';

  @override
  String get financeName_supplierAllocation => 'Supplier credit allocation';

  @override
  String get financeName_supplierAllocationReversal =>
      'Supplier credit allocation reversal';

  @override
  String get financeName_supplierRefund => 'Supplier refund';

  @override
  String get financeName_supplierRefundReversal => 'Supplier refund reversal';

  @override
  String get financeName_cashCorrection => 'Cash destination correction';

  @override
  String get financeOpeningZero => 'Confirmed zero';

  @override
  String get financeOpeningAmount => 'Opening amount';

  @override
  String get financeKeepOpening => 'Keep unknown';

  @override
  String get financeName_income => 'Other income';

  @override
  String get financeName_expense => 'Business expense';

  @override
  String get financeName_capital => 'Capital contribution';

  @override
  String get financeName_withdrawal => 'Owner withdrawal';

  @override
  String get financeName_transfer => 'Account transfer';

  @override
  String get financeName_asset => 'Business asset purchase';

  @override
  String get financeName_loan => 'Loan proceeds';

  @override
  String get financeName_principal => 'Loan principal repayment';

  @override
  String get financeName_otherIncome => 'Other income';

  @override
  String get financeName_operatingExpense => 'Paid operating expense';

  @override
  String get financeName_ownerCapital => 'Owner capital';

  @override
  String get financeName_ownerWithdrawal => 'Owner drawings';

  @override
  String get financeName_businessAsset => 'Business asset acquisition';

  @override
  String get financeName_loanPrincipal => 'Loan principal';

  @override
  String get financeSeed_commission => 'Commission';

  @override
  String get financeSeed_services => 'Non-POS services';

  @override
  String get financeSeed_rentIncome => 'Rental income';

  @override
  String get financeSeed_incentive => 'Bonus or incentive';

  @override
  String get financeSeed_interestIncome => 'Interest income';

  @override
  String get financeSeed_otherIncome => 'Other income';

  @override
  String get financeSeed_utilities => 'Utilities and internet';

  @override
  String get financeSeed_wages => 'Salaries and wages';

  @override
  String get financeSeed_rentExpense => 'Rent';

  @override
  String get financeSeed_transport => 'Transport';

  @override
  String get financeSeed_supplies => 'Store supplies';

  @override
  String get financeSeed_maintenance => 'Maintenance and repairs';

  @override
  String get financeSeed_marketing => 'Marketing';

  @override
  String get financeSeed_cleaning => 'Cleaning and security';

  @override
  String get financeSeed_administration => 'Administration and services';

  @override
  String get financeSeed_interestExpense => 'Loan interest';

  @override
  String get financeSeed_otherExpense => 'Other expense';

  @override
  String get financeCategories => 'Transaction categories';

  @override
  String get financeManualActions => 'Income and expenses';

  @override
  String get financeManualSettings => 'Finance settings';

  @override
  String get financeSpecial => 'Other financial transactions';

  @override
  String get financeResolveResidual => 'Record an archived balance transfer';

  @override
  String get financeArchivedResidual =>
      'Recorded balances in archived accounts';

  @override
  String get financeArchivedResidualHelp =>
      'These funds are shown separately and are unavailable for ordinary entries. Figures with an unknown opening show recorded movements only.';

  @override
  String get financeResidualConfirm =>
      'Confirm that the money actually moved and that this transfer has not been recorded or included in an opening balance.';

  @override
  String get financeManualUnavailable =>
      'Enable the feature in finance settings and complete finance setup before recording a transaction.';

  @override
  String get financeManualDrawer =>
      'For a drawer transaction, use today\'s active session and enter the exact cash denominations.';

  @override
  String get financeManualDrawerCorrection =>
      'This transaction is linked to the physical drawer journal. Corrections are restricted to protect the recorded session balance.';

  @override
  String get financeManualNegative =>
      'The recorded balance will go negative. Continue if the transaction actually occurred.';

  @override
  String get financeManualConfirm =>
      'Save this completed financial transaction?';

  @override
  String get financeManualAmount => 'Amount';

  @override
  String get financeManualCategory => 'Category';

  @override
  String get financePaidFrom => 'Paid from';

  @override
  String get financeReceivedTo => 'Received into';

  @override
  String get financeEffectiveDate => 'Effective date';

  @override
  String get financeManualNote => 'Optional note';

  @override
  String get financeManualReason => 'Correction reason';

  @override
  String get financeCashierGrantHelp =>
      'Cashier permissions apply to the mapped drawer account. Balances, history and other accounts are available to the owner.';

  @override
  String get financeCategoryAdd => 'Add category';

  @override
  String get financeManualEdit => 'Correct transaction';

  @override
  String get financeManualReverse => 'Reverse transaction';

  @override
  String get financeManualReverseConfirm =>
      'A reversing entry will be posted. The original stays in history.';

  @override
  String get financeHistoryFilters => 'History filters';

  @override
  String get financeFilterFrom => 'From date';

  @override
  String get financeFilterTo => 'Through date';

  @override
  String get financeFilterKind => 'Transaction type';

  @override
  String get financeFilterSource => 'Source';

  @override
  String get financeFilterActor => 'Actor role';

  @override
  String get financeFilterStatus => 'Status';

  @override
  String get financeFilterAll => 'All';

  @override
  String get financeFilterManual => 'Manual';

  @override
  String get financeFilterAutomatic => 'Automatic';

  @override
  String get financeFilterOwner => 'Owner';

  @override
  String get financeFilterCashier => 'Cashier';

  @override
  String get financeStatusActive => 'Active';

  @override
  String get financeStatusReversed => 'Reversed';

  @override
  String get financeStatusCorrected => 'Corrected';

  @override
  String get financeStatusReversal => 'Reversing entry';

  @override
  String get financeOriginalEntry => 'Original transaction';

  @override
  String get financeReplacementEntry => 'Replacement transaction';

  @override
  String get financePostedAt => 'Posted at';

  @override
  String get financeIncomeHelp =>
      'Record money received outside POS sales. Use the original workflow for sales, receivable collections, returns and supplier credits.';

  @override
  String get financeExpenseHelp =>
      'Record expenses already paid. Use the original workflow for stock purchases and automatically recorded fees.';

  @override
  String get financeDuplicate => 'This category name is already in use.';

  @override
  String get financeManualProceed => 'Continue';

  @override
  String get financeManualSaved => 'Transaction saved.';

  @override
  String get financeRecoveryTitle => 'Recover financial transaction';

  @override
  String get financeRecoveryRequired =>
      'Resolve or discard the previous transaction in recovery.';

  @override
  String get financeRecoveryEmpty => 'There is no transaction to recover.';

  @override
  String get financeRecoveryPending =>
      'Submission was interrupted. Retry with the same transaction identity.';

  @override
  String get financeRecoveryFailed =>
      'The attempt failed. Retry if conditions are correct, or discard it and review the transaction again.';

  @override
  String get financeRecoveryRetry => 'Retry';

  @override
  String get financeRecoveryDiscard => 'Discard attempt';

  @override
  String get financeRecoveryDiscardHelp => 'Discard this unposted submission?';

  @override
  String get financeRecoveryAcknowledge => 'Done';

  @override
  String get financeDrawerMetadata => 'Correct drawer transaction details';

  @override
  String get financeDrawerMetadataHelp =>
      'Edit the category or note. The amount, accounts, time and cash denominations stay the same.';

  @override
  String get financeMetadataHistory => 'Details change history';

  @override
  String get financeManualFilterHelp =>
      'Status and actor filters apply to manual transactions. Automatic entries follow their source documents.';

  @override
  String get financeCashierResolution => 'Resolve blocked cashier transaction';

  @override
  String get financeCashierInspect => 'Review blocked transaction';

  @override
  String get financeCashierResolutionRequired =>
      'Ask the owner to resolve the previous cashier submission in financial recovery.';

  @override
  String get financeCashierResolved =>
      'The cashier recovery result was retired.';

  @override
  String get financeCashierAcknowledgeHelp =>
      'Acknowledge the existing result and keep its posting.';

  @override
  String get financePayout => 'Payouts';

  @override
  String get financeReconciliation => 'Reconciliation';

  @override
  String get financePayoutPolicy => 'Payout and reconciliation settings';

  @override
  String get financePayoutProvider => 'Provider (pending account)';

  @override
  String get financePayoutProviders => 'Provider setup';

  @override
  String get financePayoutDeclared => 'Gross reported by provider';

  @override
  String get financePayoutNet => 'Actual deposit received';

  @override
  String get financePayoutMdr => 'Actual MDR (blank if unknown)';

  @override
  String get financePayoutOtherFee => 'Other withheld fee (blank if unknown)';

  @override
  String get financePayoutEvidence => 'Evidence and explanation';

  @override
  String get financePayoutReference => 'External reference (optional)';

  @override
  String get financePayoutDifference => 'Unexplained difference';

  @override
  String get financePayoutDuplicateReference =>
      'This provider already has a payout with that reference. Check its history.';

  @override
  String get financePayoutDependent =>
      'Correct dependent payouts or provider credit offsets first, starting with the most recent.';

  @override
  String get financePayoutBatch => 'Batch payouts';

  @override
  String get financePayoutPartial => 'Partial payouts';

  @override
  String get financePayoutMatching => 'Detailed matching';

  @override
  String get financePayoutReview => 'Discrepancy review';

  @override
  String get financePayoutExpectation => 'Expected days to payout (optional)';

  @override
  String get financePayoutDue => 'Beyond the owner\'s estimate';

  @override
  String get financePayoutNew => 'Record payout';

  @override
  String get financePayoutRemaining => 'Pending funds';

  @override
  String get financePayoutEstimated => 'Original MDR estimate';

  @override
  String get financePayoutActualHelp =>
      'Enter a payout already received. Enter only documented fees withheld from this payout. Review any fee or transfer already posted before recording.';

  @override
  String get financePayoutAllocated => 'Principal discharged from this receipt';

  @override
  String get financePayoutReverse => 'Reverse erroneous payout record';

  @override
  String get financePayoutDisputed => 'Review refund or reversal evidence';

  @override
  String get financePayoutReverseHelp =>
      'This reverses the bookkeeping entry. It does not move money externally.';

  @override
  String get financeName_settlement => 'Payout';

  @override
  String get financeName_settlementReversal => 'Payout reversal';

  @override
  String get financeReconciliationActual => 'Actual balance (entered by owner)';

  @override
  String get financeReconciliationRecorded =>
      'Recorded balance at observation time';

  @override
  String get financeReconciliationObservation => 'Record a balance observation';

  @override
  String get financeReconciliationDrawerCount =>
      'Choose a count from a closed drawer session.';

  @override
  String get financeReconciliationExpected => 'Expected physical cash';

  @override
  String get financeReconciliationUnknown =>
      'Cannot compare at this cutoff. The opening balance is unknown.';

  @override
  String get financeReconciliationHelp =>
      'Record what you observed. Saving this comparison does not post money.';

  @override
  String get financeReconciliationSame => 'Balances match';

  @override
  String get financeReconciliationChanged =>
      'Recorded balance has changed since the observation';

  @override
  String get financeReconciliationRecordMovement =>
      'Review or record an existing financial movement';

  @override
  String get financePayoutDeduction =>
      'Link an already recorded refund or refund fee';

  @override
  String get financePayoutSelectPage => 'Select eligible receipts on this page';

  @override
  String get financePayoutPostedRefund => 'Recorded refund deduction';

  @override
  String get financePayoutPostedFee => 'Previously recognized refund fee';

  @override
  String get financeStatementEvidence => 'Statement evidence';

  @override
  String get financeStatementAdd => 'Record a statement line';

  @override
  String get financeStatementAmount =>
      'Statement amount (negative for money out)';

  @override
  String get financeStatementUnmatched => 'Unmatched';

  @override
  String get financeStatementMatched => 'Matched to SkyBee records';

  @override
  String get financeStatementPartial => 'Partially matched';

  @override
  String get financeStatementReview => 'Source changed. Review this match.';

  @override
  String get financeStatementReopened => 'Match reopened';

  @override
  String get financeStatementMatch => 'Link to a recorded entry';

  @override
  String get financeStatementReopen => 'Reopen match';

  @override
  String get financeStatementCandidates =>
      'Candidate records. Confirm only with evidence.';

  @override
  String get financeStatementLinkAmount => 'Amount to match';

  @override
  String get financeStatementNoJournal =>
      'Recording or matching statement evidence never posts money.';

  @override
  String get financePayoutOpenDifference => 'Outstanding difference';

  @override
  String get financePayoutEntryError => 'Recording error';

  @override
  String get financePayoutRounding => 'Documented rounding';

  @override
  String get financePayoutOtherReason => 'Other reason';

  @override
  String get financePayoutReviewHelp =>
      'A review keeps the difference open unless you link a later payout that already explains it.';

  @override
  String get financePayoutClassification => 'Reason category';

  @override
  String get financePayoutFollowup => 'Already recorded follow-up payout';

  @override
  String get financePayoutReviewOnly => 'Record review only';

  @override
  String get financeReconciliationLink =>
      'Link a statement line to this observation';

  @override
  String get financePayoutShowSettled => 'Include settled receipts';

  @override
  String get financePayoutSettled => 'Settled';

  @override
  String get financePayoutPartialStatus => 'Partially settled';

  @override
  String get financePayoutSelectRange =>
      'Select eligible receipts in date range';

  @override
  String get financePayoutSkipped => 'Skipped receipts';

  @override
  String get financePayoutBatchBound =>
      'This payout exceeds the receipt limit. Keep it unposted and retain the statement for review.';

  @override
  String get financePayoutPayloadBound =>
      'This payout exceeds the saved request limit. Keep it unposted and retain the statement for review.';

  @override
  String get financeFeeOffsetHistory => 'Provider credit history';

  @override
  String get financeFeeOffsetUndo => 'Correct a provider credit offset';

  @override
  String get financeFeeSettled => 'Settled fee';

  @override
  String get financePreviousPage => 'Previous page';

  @override
  String get financePayoutSelected => 'Selected receipts';

  @override
  String get financePayoutCompletion =>
      'Complete an existing payout obligation';

  @override
  String get financePayoutDestination =>
      'Account that actually received the payout';

  @override
  String get financePayoutUnsupported => 'Unsupported external gross';

  @override
  String get financePayoutPrior => 'Review existing financial entries';

  @override
  String get financePayoutPriorHelp =>
      'If one of these entries records the same movement, open it and correct the existing record before continuing. Continue only when these are separate movements.';

  @override
  String get financePayoutPriorMatched =>
      'This reference is already matched to a posting. Review the match and correct the existing entry before continuing.';

  @override
  String get financePayoutFeeRecoverable => 'Provider fee to recover';

  @override
  String get financePayoutFeeDue => 'Provider fee still due';

  @override
  String get financePayoutEstimatedShare =>
      'Estimated MDR for the selected share';

  @override
  String get financePayoutEstimatePartial => 'Estimate has incomplete coverage';

  @override
  String get financePayoutEstimateDifference => 'Actual MDR minus estimate';

  @override
  String get financePayoutFeeOffset => 'Apply a confirmed provider credit';

  @override
  String get clear => 'Clear';

  @override
  String get edit => 'Edit';

  @override
  String get remove => 'Remove';

  @override
  String get quantity => 'Quantity';

  @override
  String get reportCurrencyMismatch =>
      'Report data contains different currencies. Review the records included in this period.';

  @override
  String get operationPreparingReport => 'Preparing report…';

  @override
  String get operationWritingReport => 'Writing and verifying report file…';

  @override
  String get operationWorkingOnReceipt => 'Processing receiving document…';

  @override
  String get operationWorkingOnStocktake => 'Processing stocktake…';

  @override
  String get m59PreparingReview => 'Preparing rows for review…';

  @override
  String get m59PreparingFile => 'Preparing catalog file…';

  @override
  String get m59VerifyingFile => 'Writing and verifying catalog file…';

  @override
  String get m59BackingUpChanges => 'Creating the backup required for updates…';

  @override
  String get m59WaitingToSave => 'Waiting to save the next group…';

  @override
  String get m59ValidatingGroup =>
      'Checking the next group against current data…';

  @override
  String get m59SavingGroup => 'Saving reviewed rows…';

  @override
  String get m59PreviouslyStored => 'Already saved on this page';

  @override
  String get m59SkippedFromPosting =>
      'Skipped rows in groups still under review';

  @override
  String get m59StoredOnPage => 'Newly saved / approved on this page';

  @override
  String get m59FailedOnPage => 'Rows with a confirmed write error';

  @override
  String get m59PendingOnPage => 'Approved rows still pending';

  @override
  String get m59PostingInterrupted =>
      'Review this page again before resuming. Groups already saved will be kept.';

  @override
  String get payrollTitle => 'Payroll';

  @override
  String get payrollSettings => 'Payroll settings';

  @override
  String get payrollSettingsHelp =>
      'Enable Employee Management before enabling payroll. Resolve drafts, payments and advances before turning payroll off.';

  @override
  String get payrollInvalid =>
      'Check the payroll dates, amounts and calculation basis.';

  @override
  String get payrollDisabled => 'Payroll is turned off.';

  @override
  String get payrollChanged =>
      'The data or session changed. Reload and review before continuing.';

  @override
  String get payrollUnresolved =>
      'Resolve drafts, payments and advances before turning off payroll.';

  @override
  String get payrollRateMissing => 'Some eligible work dates have no rate.';

  @override
  String get payrollAttendanceDisabled =>
      'Enable attendance or use a pay period with a manual source.';

  @override
  String get payrollAttendanceReview =>
      'Review the attendance session or record a manual replacement with a reason.';

  @override
  String get payrollSourceMissing =>
      'Provide quantities or proration for this part of the period.';

  @override
  String get payrollCommissionMissing =>
      'Record approved commission for this commission-only rate.';

  @override
  String get payrollOvertimeReview =>
      'Overtime requires a current approval and a verifiable source.';

  @override
  String get payrollAdvanceExceeded =>
      'The installment exceeds the remaining advance.';

  @override
  String get payrollNegative =>
      'Deductions exceed earnings. Review the calculation.';

  @override
  String get payrollReviewRequired =>
      'Review payroll and complete the period before finalizing.';

  @override
  String get payrollOverlap =>
      'This work period or source is already used by another payroll slip.';

  @override
  String get payrollPaymentExceeded =>
      'Payment must be positive and within the remaining payroll amount.';

  @override
  String get backupPayrollInvalid =>
      'Payroll history in the backup is inconsistent.';

  @override
  String get payrollBase => 'Base pay';

  @override
  String get payrollOvertime => 'Overtime';

  @override
  String get payrollPremium => 'Overtime premium';

  @override
  String get payrollAdvance => 'Employee Advances';

  @override
  String get payrollRates => 'Pay rates';

  @override
  String get payrollComponents => 'Pay components';

  @override
  String get payrollSlip => 'Payslip';

  @override
  String get payrollPeriod => 'Payroll period';

  @override
  String get payrollNewPeriod => 'Create period';

  @override
  String get payrollFrequency => 'Frequency';

  @override
  String get payrollSource => 'Source';

  @override
  String get payrollBasis => 'Calculation basis';

  @override
  String get payrollAmount => 'Amount';

  @override
  String get payrollInstallment => 'Planned installment';

  @override
  String get payrollAllocated => 'Allocated through payroll';

  @override
  String get payrollBalance => 'Balance';

  @override
  String get payrollGross => 'Gross earnings';

  @override
  String get payrollDeductions => 'Deductions';

  @override
  String get payrollNet => 'Net pay';

  @override
  String get payrollPaid => 'Paid amount';

  @override
  String get payrollPayment => 'Record payment';

  @override
  String get payrollIssuedOn => 'Issued on';

  @override
  String get payrollCurrency => 'Currency';

  @override
  String get payrollDate => 'Date';

  @override
  String get payrollAdvanceType => 'Advance type';

  @override
  String get payrollReason => 'Reason or source';

  @override
  String get payrollReference => 'Optional reference';

  @override
  String get payrollMethod => 'Method';

  @override
  String get payrollEmployment => 'Employment period';

  @override
  String get payrollProration => 'Proration rule';

  @override
  String get payrollAgreedDays => 'Agreed workday denominator';

  @override
  String get payrollLineType => 'Component type';

  @override
  String get payrollRateOrBps => 'Amount in store currency or percentage';

  @override
  String get payrollRecurring => 'Recurring';

  @override
  String get payrollOneTime => 'One-time';

  @override
  String get payrollEmpty => 'No records yet.';

  @override
  String get payrollFilterEmployee => 'Filter by employee';

  @override
  String get payrollClearEmployee => 'Clear employee filter';

  @override
  String get payrollNewDraft => 'Create drafts';

  @override
  String get payrollBatchResult => 'Draft results';

  @override
  String get payrollDraftSaved => 'Draft saved';

  @override
  String get payrollReview => 'Review and edit sources';

  @override
  String get payrollRecalculate => 'Recalculate';

  @override
  String get payrollFinalize => 'Finalize pay';

  @override
  String get payrollCancelDraft => 'Cancel draft';

  @override
  String get payrollReverse => 'Reverse record';

  @override
  String get payrollAdjust => 'Record adjustment';

  @override
  String get payrollPrevious => 'View previous revision';

  @override
  String get payrollOperational =>
      'Operational payroll payment record. The financial journal is separate.';

  @override
  String get payrollManualDay => 'Manual work quantities';

  @override
  String get payrollDayUnits => 'Work days';

  @override
  String get payrollWorkMinutes => 'Net work minutes';

  @override
  String get payrollMonthlyOverride => 'Manual monthly proration';

  @override
  String get payrollSalesBasis => 'Owner-verified sales basis';

  @override
  String get payrollOvertimeRate => 'Hourly overtime rate or premium';

  @override
  String get payrollRemoveInput => 'Remove source from draft';

  @override
  String get payrollEvent_payment => 'Payment';

  @override
  String get payrollEvent_paymentReversal => 'Payment reversal';

  @override
  String get payrollLine_income => 'Earnings';

  @override
  String get payrollLine_deduction => 'Deduction';

  @override
  String get payrollState_draft => 'DRAFT';

  @override
  String get payrollState_finalized => 'Finalized';

  @override
  String get payrollState_adjusted => 'Adjusted';

  @override
  String get payrollState_cancelled => 'Cancelled';

  @override
  String get payrollState_reversed => 'Reversed';

  @override
  String get payrollState_unpaid => 'Unpaid';

  @override
  String get payrollState_partial => 'Partially paid';

  @override
  String get payrollState_paid => 'Paid in full';

  @override
  String get payrollState_overpaid => 'Overpaid';

  @override
  String get payrollOption_monthly => 'Monthly';

  @override
  String get payrollOption_daily => 'Daily';

  @override
  String get payrollOption_hourly => 'Hourly';

  @override
  String get payrollOption_shift => 'Per shift';

  @override
  String get payrollOption_commission => 'Commission only';

  @override
  String get payrollOption_weekly => 'Weekly';

  @override
  String get payrollOption_fortnightly => 'Fortnightly';

  @override
  String get payrollOption_custom => 'Custom dates';

  @override
  String get payrollOption_manual => 'Manual';

  @override
  String get payrollOption_attendance => 'Attendance';

  @override
  String get payrollOption_review => 'Review incomplete months';

  @override
  String get payrollOption_calendar => 'Calendar days';

  @override
  String get payrollOption_agreedDays => 'Agreed workdays';

  @override
  String get payrollOption_income => 'Earnings';

  @override
  String get payrollOption_deduction => 'Deduction';

  @override
  String get payrollOption_fixed => 'Fixed amount';

  @override
  String get payrollOption_days => 'Per day';

  @override
  String get payrollOption_hours => 'Per hour';

  @override
  String get payrollOption_shifts => 'Per shift';

  @override
  String get payrollOption_basePercent => 'Percent of base pay';

  @override
  String get payrollOption_salesPercent => 'Percent of declared sales';

  @override
  String get payrollOption_cash => 'Cash';

  @override
  String get payrollOption_transfer => 'Transfer';

  @override
  String get payrollOption_other => 'Other';

  @override
  String get payrollOption_advance => 'Advance';

  @override
  String get payrollOption_salaryAdvance => 'Separate salary advance';

  @override
  String get payrollPaidLeave => 'Credit approved paid leave as day pay';

  @override
  String get payrollComponentEffectiveReview =>
      'Choose an effective component revision for this period.';

  @override
  String get payrollConfirmUnitsReview =>
      'Confirm that all relevant work quantities are recorded before finalizing.';

  @override
  String get payrollConfirmUnits =>
      'Confirm work quantities, including intentional zero';

  @override
  String get payrollHistorical => 'Historical revision';

  @override
  String get payrollLatestRevision => 'Open current payslip';

  @override
  String get payrollCorrectAdvance => 'Correct advance deduction';

  @override
  String get payrollIncludeAttendance => 'Include attendance summary';

  @override
  String get payrollLegacyTerms => 'Legacy terms without an effective date';

  @override
  String get payrollEffectiveDay => 'Effective date';

  @override
  String get payrollComponentHistory => 'Component revision history';

  @override
  String get payrollFinanceTitle => 'Payroll finance integration';

  @override
  String get payrollFinanceSetupRequired =>
      'Turn on payroll finance integration and confirm the Finance opening first.';

  @override
  String get payrollFinanceMappingRequired =>
      'Review the accounting classification before posting payroll.';

  @override
  String get payrollFinanceDateReview =>
      'The date is before cutover or belongs to a closed or approved period. Review the posting date.';

  @override
  String get payrollFinanceFundsRequired =>
      'Choose an active source account with a verified balance and sufficient funds.';

  @override
  String get payrollFinanceLegacyReview =>
      'Review the legacy transaction against the opening position before reversing it.';

  @override
  String get payrollFinancePosted => 'Finance posting is active.';

  @override
  String get payrollFinanceFunds => 'Actual source of funds';

  @override
  String get payrollFinanceOccurred => 'Confirm the money movement took place';

  @override
  String get payrollFinanceActualPayment =>
      'Record a payment you already made.';

  @override
  String get payrollFinanceActualReturn =>
      'Record money actually returned to the original source.';

  @override
  String get payrollFinanceDrawerPieces => 'Count the cash that moved';

  @override
  String get payrollFinanceCutover => 'Review and start payroll posting';

  @override
  String get payrollFinanceOpeningConfirmed =>
      'Confirm these opening positions';

  @override
  String get payrollFinanceOpeningHelp =>
      'Review outstanding obligations and advances. Past payments and expenses stay in their original records.';

  @override
  String get payrollFinancePriorExpenses =>
      'Existing expense records to review';

  @override
  String get payrollFinanceClassification => 'Accounting classification';

  @override
  String get payrollOption_labor => 'Labor expense';

  @override
  String get payrollOption_expenseOffset => 'Labor expense reduction';

  @override
  String get payrollOption_otherPayable => 'Separate amount owed';

  @override
  String get employeeAnalyticsTitle => 'Employee analytics';

  @override
  String get employeeAnalyticsDisabled => 'Employee analytics is off.';

  @override
  String get employeeAnalyticsEmployees => 'Employees with approved payroll';

  @override
  String get employeeAnalyticsDraftNet => 'Estimated net pay from drafts';

  @override
  String get employeeAnalyticsLabor =>
      'Posted labor expense · recognition date';

  @override
  String get employeeAnalyticsPreviousLabor =>
      'Posted labor expense · preceding equal-length period';

  @override
  String get employeeAnalyticsLaborSales =>
      'Labor expense as a share of business revenue';

  @override
  String get employeeAnalyticsLaborGross =>
      'Labor expense as a share of business gross profit';

  @override
  String get employeeAnalyticsLate => 'Late attendance sessions';

  @override
  String get employeeAnalyticsEarly => 'Early departures';

  @override
  String get employeeAnalyticsActive => 'Active employees · end date';

  @override
  String get employeeAnalyticsLaborHour =>
      'Posted labor expense per recorded work hour';

  @override
  String get employeeAnalyticsAverageLate =>
      'Average minutes late beyond grace';

  @override
  String get employeeAnalyticsOvertimePending =>
      'Overtime requests awaiting approval';

  @override
  String get employeeAnalyticsLaborTab => 'Labor costs';

  @override
  String get financeSeed_payrollLabor => 'Payroll labor costs';

  @override
  String get employeeAnalyticsAttendanceTab => 'Attendance';

  @override
  String get employeeAnalyticsPaymentsTab => 'Payments';

  @override
  String get employeeAnalyticsActualPaid => 'Actual payments · payment date';

  @override
  String get employeeAnalyticsOvertime => 'Approved overtime minutes';

  @override
  String get employeeAnalyticsCoverage =>
      'Payroll uses work periods. Payments and labor expense use their own dates. Balances are as of the end date.';

  @override
  String get businessReportMetric_payrollPayable => 'Salary payable';

  @override
  String get businessReportMetric_employeeAdvanceReceivable =>
      'Employee advance receivable';

  @override
  String get businessReportMetric_payrollOverpaid => 'Salary overpayments';

  @override
  String get businessReportMetric_payrollOtherPayable =>
      'Other payroll liabilities';

  @override
  String get financeName_payrollOpening => 'Payroll opening position';

  @override
  String get financeName_payrollAccrual => 'Payroll recognition';

  @override
  String get financeName_payrollAdjustment => 'Payroll correction';

  @override
  String get financeName_payrollVoid => 'Payroll reversal';

  @override
  String get financeName_payrollPayment => 'Salary payment';

  @override
  String get financeName_payrollPaymentReversal => 'Salary payment reversal';

  @override
  String get financeName_payrollAdvance => 'Employee advance disbursement';

  @override
  String get payrollFinancePayBatch => 'Record salary payments';

  @override
  String get payrollFinancePayBatchHelp =>
      'Select only payments that were actually made. Each payment is recorded separately.';

  @override
  String get payrollFinanceNoPayable =>
      'There are no slips available for a new payment batch.';

  @override
  String get payrollFinanceSelectAmounts => 'Enter the amounts paid';

  @override
  String get payrollFinanceSelectAll =>
      'Fill all outstanding amounts for review';

  @override
  String get payrollFinanceBatchRetry => 'Retry unrecorded payments';

  @override
  String get payrollFinanceBatchCancel => 'Close batch for unrecorded payments';

  @override
  String get payrollFinanceBatchCancelled =>
      'Unrecorded payment removed from the batch.';

  @override
  String get payrollFinanceOpeningPositions => 'Opening balances to review';

  @override
  String get payrollFinanceRecognizeToday => 'Recognize the obligation today';

  @override
  String get payrollFinancePayBatchNew => 'New payment batch';

  @override
  String get payrollFinancePaymentRecorded => 'Payment recorded';

  @override
  String get payrollFinancePeriodEnd => 'Work period end';

  @override
  String get employeeAnalyticsAttendanceRate =>
      'Attendance on assessed scheduled days';

  @override
  String get employeeAnalyticsAverage => 'Average approved gross per employee';

  @override
  String get employeeAnalyticsIncomplete => 'Incomplete attendance sessions';

  @override
  String get employeeAnalyticsConflicts => 'Attendance anomalies';

  @override
  String get payrollFinanceReconcile => 'Link an old expense';

  @override
  String get payrollFinanceReleaseLink => 'Release reconciliation link';

  @override
  String get payrollFinanceNoLegacyExpenses =>
      'No eligible expense records were found.';

  @override
  String get payrollFinanceReconcileHelp =>
      'Confirm the source against your evidence. This historical link does not record another payment or expense.';

  @override
  String get payrollFinanceExpenseSearch =>
      'Search expense notes, category or reference';

  @override
  String get payrollFinanceExpenseEligible => 'Eligible historical expense';

  @override
  String get payrollFinanceExpensePrevious => 'Previous page';

  @override
  String get payrollFinanceLinkActive => 'Active link';

  @override
  String get payrollFinanceLinkReleased => 'Released link';

  @override
  String get employeeAnalyticsLaborEmployees =>
      'Employees with posted labor expense · recognition date';

  @override
  String get employeeAnalyticsPostedAverage =>
      'Average posted labor expense per employee · recognition date';

  @override
  String get employeeAnalyticsLaborHourCoverage =>
      'Work minutes matched to posted labor expense';

  @override
  String get employeeAnalyticsLaborHourUnknown =>
      'A matching work period and verified hours are required for all included labor costs.';

  @override
  String get employeeAnalyticsScheduledMinutes =>
      'Scheduled span on assessed work days (minutes)';

  @override
  String get employeeAnalyticsUnassessed =>
      'Unassessed days with attendance or schedule evidence';

  @override
  String get employeeAnalyticsNarrowCalendar =>
      'Choose a shorter period or one employee to evaluate the schedule.';

  @override
  String get employeeAnalyticsNoCalendar =>
      'There is no assessable schedule for this selection.';

  @override
  String get employeeAnalyticsPayrollReport => 'Employee payroll recap';

  @override
  String get employeeAnalyticsAttendanceReport => 'Attendance recap';

  @override
  String get employeeAnalyticsReconciliationReport =>
      'Payroll reconciliation recap';

  @override
  String get employeeAnalyticsReportType => 'Export report';

  @override
  String get employeeAnalyticsDetails => 'View details';

  @override
  String get employeeAnalyticsNoDetails =>
      'No details in the selected period and filters.';

  @override
  String get employeeAnalyticsPaidAsOf =>
      'Actual pay for this slip · through end date';

  @override
  String get employeeAnalyticsAdvanceDisbursed => 'Employee advance disbursed';

  @override
  String get employeeAnalyticsAllocationReversal =>
      'Advance allocation reversed';

  @override
  String get employeeAnalyticsAllocationCorrection =>
      'Advance allocation correction';

  @override
  String get employeeAnalyticsAdvanceScope =>
      'Advance payments and payroll allocations use recorded movements. Direct cash repayment outside payroll is unavailable.';

  @override
  String get employeeAnalyticsNarrowReport =>
      'Narrow the dates or employee filter to see all component groups.';

  @override
  String get employeeAnalyticsComponents => 'Payroll components';

  @override
  String get employeeAnalyticsLaborByJob =>
      'Posted labor expense by historical job';

  @override
  String get employeeAnalyticsLaborByEmployee =>
      'Posted labor expense by employee and historical job';

  @override
  String get payrollFinanceReimbursementReview =>
      'Keep business reimbursements under Review. Paid historical expenses can be linked with evidence. New reimbursements and existing business liabilities require their own verified Finance source.';

  @override
  String get productPhotoTake => 'Take product photo';

  @override
  String get productPhotos => 'Product photos';

  @override
  String get productPhoto => 'Product photo';

  @override
  String get productPhotosDescription =>
      'Show photos in the cashier and warehouse. Turning this off keeps the saved photos.';

  @override
  String get productPhotoCaptureHelp =>
      'Frame the product and tap the preview to focus.';

  @override
  String get productPhotoTorch => 'Camera light';

  @override
  String get productPhotoUse => 'Use photo';

  @override
  String get productPhotoChoose => 'Choose photo';

  @override
  String get productPhotoRemove => 'Remove photo';

  @override
  String get productPhotoImportFailed =>
      'Couldn\'t read the photo. Choose a JPEG or PNG up to 10 MB and 12 megapixels.';

  @override
  String get productPhotoSaveFailed =>
      'Couldn\'t save the photo. Check available storage and try again.';

  @override
  String get productPhotoArchiveIncluded => 'Product photos are included.';

  @override
  String get productPhotoArchiveExcluded =>
      'This backup contains business data only.';

  @override
  String get productPhotoBackupInclude => 'Include product photos';

  @override
  String get productPhotoBackupManual =>
      'Applies to manual local and Drive backups. Scheduled backups keep business data only.';

  @override
  String get productPhotoBackupSpace =>
      'Free up storage and try the photo backup or restore again.';

  @override
  String get productPhotoBackupFailed =>
      'Couldn\'t back up every product photo. Check missing or damaged photos and try again.';

  @override
  String get m574Handling => 'Expiry Handling';

  @override
  String get m574Tracking => 'Expiry date tracking';

  @override
  String get m574TrackingHelp =>
      'Record dates, monitor stock and handle expired goods.';

  @override
  String get m574TrackingDisabled =>
      'Enable expiry date tracking in Catalog features to use this action.';

  @override
  String get m574KeepDates =>
      'Existing dates stay on record. Expired stock stays unavailable for sale. Use Stock removal in the product details to handle these batches.';

  @override
  String get m574DatedDraft =>
      'This draft keeps its recorded dates. Re-enable expiry date tracking to post it with those dates, or review and remove the affected lines explicitly.';

  @override
  String get m574ExpiryReminders => 'Expiry notifications';

  @override
  String get m574ReminderHelp =>
      'Uses the store’s notification settings and the device’s permission.';

  @override
  String get m574Expired => 'Expired';

  @override
  String get m574Upcoming => 'Expiring soon';

  @override
  String get m574History => 'History';

  @override
  String get m574Search => 'Product name, code or barcode';

  @override
  String get m574Batches => 'Batches';

  @override
  String get m574EstimatedValue => 'Estimated stock value';

  @override
  String get m574KnownSubtotal => 'Known cost subtotal';

  @override
  String get m574UnknownValue => 'Some inventory costs are unknown.';

  @override
  String get m574SelectPage => 'Select all available batches on this page';

  @override
  String get m574Selected => 'Selected batches';

  @override
  String get m574ClearSelection => 'Clear selection';

  @override
  String get m574NoExpired => 'No expired stock or reference dates.';

  @override
  String get m574NoUpcoming =>
      'No stock or reference dates expiring within this window.';

  @override
  String get m574NoResults => 'No products match your search.';

  @override
  String get m574NoHistory => 'No expiry removals recorded.';

  @override
  String get m574PreviousPage => 'Previous page';

  @override
  String get m574DaysRemaining => 'days remaining';

  @override
  String get m574ProductDetail => 'Product details';

  @override
  String get m574Batch => 'Batch';

  @override
  String get m574Remaining => 'Physical stock remaining';

  @override
  String get m574ReferenceOnly => 'Reference date for an untracked product';

  @override
  String get m574Reserved => 'Reserved for supplier return';

  @override
  String get m574Review => 'Review stock removal';

  @override
  String get m574NoCash =>
      'This reduces inventory. Cash and refunds are handled separately.';

  @override
  String get m574RemovalQuantity => 'Quantity to remove';

  @override
  String get m574Available => 'Available to remove';

  @override
  String get m574QuantityInvalid =>
      'Enter a positive quantity up to the available stock.';

  @override
  String get m574AllAvailable => 'Use all available';

  @override
  String get m574UpdatePreview => 'Update preview';

  @override
  String get m574EstimatedReduction => 'Estimated decrease in inventory value';

  @override
  String get m574DefaultReason => 'Expired goods removed from inventory';

  @override
  String get m574RemovalReason => 'Enter a reason of 1 to 300 characters.';

  @override
  String get m574PhysicalConfirmation =>
      'The goods have been removed from physical inventory.';

  @override
  String get m574ConfirmRemoval => 'Confirm removal';

  @override
  String get m574RemoveStock => 'Remove stock';

  @override
  String get m574StockRemoval => 'Stock removal';

  @override
  String get m574RemovalSaved => 'Stock removal recorded.';

  @override
  String get m574BatchNotExpired => 'The selected batch has not expired.';

  @override
  String get m574InvalidSelection =>
      'Select available batches from the current page.';

  @override
  String get m574HistoryUnavailable =>
      'The stock removal record is unavailable.';

  @override
  String get m574Owner => 'Owner';

  @override
  String get m574Warehouse => 'Warehouse staff';

  @override
  String get m574Saved => 'Settings saved.';

  @override
  String get m574WarningWindow => 'Warning window (calendar days)';

  @override
  String get m574RemovalReasonLabel => 'Reason for stock removal';

  @override
  String get m574LowStockHelp =>
      'Stock warnings follow each product’s minimum stock setting.';
}
