enum EmploymentStatus { active, inactive, ended }

enum EmploymentType { permanent, contract, daily, partTime }

enum EmployeeFilter { active, inactive, ended, archived, all }

enum EmployeeAction { created, edited, status, archive, rehire, link, unlink }

/// A snapshot is identified by (id, revision). A work period is (id, period).
/// The logical Owner slot belongs to this database and contains no credential.
final class Employee {
  Employee.fromRow(Map<String, Object?> row)
    : id = (row['id'] ?? row['employee_id']) as String,
      code = row['code'] as String,
      name = row['name'] as String,
      phone = row['phone'] as String?,
      job = row['job'] as String?,
      notes = row['notes'] as String?,
      type = row['work_type'] == null
          ? null
          : EmploymentType.values.byName(row['work_type'] as String),
      status = EmploymentStatus.values.byName(row['status'] as String),
      archived = row['archived'] == 1,
      startsOn = row['starts_on'] as String,
      endsOn = row['ends_on'] as String?,
      ownerLinked = row['account'] == 'owner',
      effectiveOn = row['effective_on'] as String,
      period = row['period'] as int,
      revision = row['revision'] as int;

  final String id, code, name, startsOn, effectiveOn;
  final String? phone, job, notes, endsOn;
  final EmploymentType? type;
  final EmploymentStatus status;
  final bool archived, ownerLinked;
  final int period, revision;

  bool eligibleOn(String day) =>
      !archived &&
      status == EmploymentStatus.active &&
      day.compareTo(startsOn) >= 0;
}

final class EmployeeInput {
  const EmployeeInput({
    required this.name,
    this.code = '',
    this.phone = '',
    this.job = '',
    this.notes = '',
    this.type,
    this.startsOn = '',
    this.effectiveOn = '',
    this.reason = '',
  });

  final String name, code, phone, job, notes, startsOn, effectiveOn, reason;
  final EmploymentType? type;
}

typedef EmployeeCursor = ({String nameKey, String id});
typedef EmployeeListRow = ({
  String id,
  String code,
  String name,
  String? job,
  EmploymentStatus status,
  bool archived,
  bool ownerLinked,
});
typedef EmployeePage = ({List<EmployeeListRow> rows, EmployeeCursor? next});
typedef EmployeeRevision = ({
  Employee snapshot,
  EmployeeAction action,
  int recordedAt,
  String actor,
  String? reason,
});
typedef EmployeeHistory = ({List<EmployeeRevision> rows, int? next});
typedef EmployeeAccessReview = ({bool ownerLinked, bool drawerOpen});
