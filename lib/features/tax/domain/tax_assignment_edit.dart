import 'adaptive_tax_engine.dart';

const TaxAssignment inheritedTaxAssignment = (rule: null, inclusive: null);

/// A selected null value explicitly clears a field. Omitted fields are
/// applied to each target's own value, including on mixed selections.
class TaxAssignmentEdit {
  const TaxAssignmentEdit({
    this.replaceRule = false,
    this.rule,
    this.replaceMode = false,
    this.inclusive,
  });
  final bool replaceRule, replaceMode;
  final String? rule;
  final bool? inclusive;

  TaxAssignment apply(TaxAssignment previous) => (
    rule: replaceRule ? rule : previous.rule,
    inclusive: replaceMode ? inclusive : previous.inclusive,
  );
}
