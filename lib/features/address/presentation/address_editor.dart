import 'package:flutter/foundation.dart';

import '../data/address_lookup.dart';
import '../domain/store_address.dart';

enum AddressLookupIssue {
  postalMissing,
  villageMissing,
  conflict,
  postalChanged,
  unavailable,
}

/// Route-local editing with one revision for all dependent async selections.
/// Free-text detail edits are independent from postal and region requests.
final class AddressEditor extends ChangeNotifier {
  AddressEditor(this.lookup, this.value, this.onChanged);

  final AddressLookup lookup;
  final ValueChanged<StoreAddress> onChanged;
  StoreAddress value;
  AddressLookupIssue? issue;
  List<List<AddressRegion>> districtChoices = const [];
  List<String> postalChoices = const [];
  List<List<AddressRegion>> _postalMatches = const [];
  bool busy = false, _disposed = false;
  int _revision = 0;

  void _publish(StoreAddress next) {
    if (_disposed) return;
    value = next;
    onChanged(value);
    notifyListeners();
  }

  void detailChanged(String detail) => _publish(value.copyWith(detail: detail));

  int _start({bool pending = false}) {
    issue = null;
    busy = pending;
    districtChoices = const [];
    postalChoices = const [];
    return ++_revision;
  }

  bool _current(int request) => !_disposed && request == _revision;

  Future<void> postalChanged(String code) async {
    if (code == value.postalCode) return;
    final complete = StoreAddress.isPostalCode(code);
    final request = _start(pending: complete);
    _postalMatches = const [];
    _publish(value.copyWith(postalCode: code));
    if (!complete) return;
    try {
      final candidates = await lookup.districtsForPostalCode(code);
      if (!_current(request)) return;
      _postalMatches = candidates;
      if (candidates.isEmpty) {
        issue = AddressLookupIssue.postalMissing;
        return;
      }
      final common = <AddressRegion>[];
      for (final region in candidates.first) {
        final level = common.length;
        if (!candidates.every((path) => path[level].id == region.id)) break;
        common.add(region);
      }
      districtChoices = candidates.length > 1 ? candidates : const [];
      final previous = value.regions;
      final sameDistrict =
          common.length == 3 &&
          previous.length >= 3 &&
          previous[2].id == common[2].id;
      if (sameDistrict && previous.length == 4) {
        final village = previous[3];
        final codes = await lookup.postalCodesForVillage(village.id);
        if (!_current(request)) return;
        if (!codes.contains(code)) {
          issue = AddressLookupIssue.conflict;
          postalChoices = codes;
        }
        common.add(village);
      } else if (previous.length == 4) {
        issue = AddressLookupIssue.conflict;
      }
      _publish(value.copyWith(regions: common));
    } on Object {
      if (_current(request)) issue = AddressLookupIssue.unavailable;
    } finally {
      if (_current(request)) {
        busy = false;
        notifyListeners();
      }
    }
  }

  void chooseDistrict(List<AddressRegion> selected) {
    if (!districtChoices.contains(selected)) return;
    _start();
    _publish(value.copyWith(regions: selected));
  }

  Future<void> selectRegion(int level, AddressRegion? selected) async {
    final regions = value.regions;
    if (level > regions.length ||
        (level > 0 &&
            selected != null &&
            !selected.id.startsWith('${regions[level - 1].id}.')) ||
        (selected == null && level == regions.length) ||
        (selected != null &&
            level < regions.length &&
            regions[level].id == selected.id)) {
      return;
    }
    final village = level == 3 && selected != null;
    final request = _start(pending: village);
    final oldPostal = value.postalCode;
    final next = [...regions.take(level), ?selected];
    final matchesPostal =
        level < 3 &&
        _postalMatches.any(
          (path) => selected != null && path[level].id == selected.id,
        );
    if (!village && !matchesPostal) _postalMatches = const [];
    _publish(
      value.copyWith(
        regions: next,
        postalCode: village || matchesPostal ? oldPostal : '',
      ),
    );
    if (!village) return;
    try {
      final codes = await lookup.postalCodesForVillage(selected.id);
      if (!_current(request)) return;
      if (codes.isEmpty) {
        issue = AddressLookupIssue.villageMissing;
      } else if (codes.length == 1) {
        if (oldPostal.isNotEmpty && oldPostal != codes.single) {
          issue = AddressLookupIssue.postalChanged;
        }
        if (oldPostal != codes.single) _postalMatches = const [];
        _publish(value.copyWith(postalCode: codes.single));
      } else {
        postalChoices = codes;
        if (oldPostal.isNotEmpty && !codes.contains(oldPostal)) {
          issue = AddressLookupIssue.conflict;
          _postalMatches = const [];
          _publish(value.copyWith(postalCode: ''));
        }
      }
    } on Object {
      if (_current(request)) issue = AddressLookupIssue.unavailable;
    } finally {
      if (_current(request)) {
        busy = false;
        notifyListeners();
      }
    }
  }

  void choosePostal(String code) {
    if (!postalChoices.contains(code)) return;
    _start();
    _postalMatches = const [];
    _publish(value.copyWith(postalCode: code));
  }

  @override
  void dispose() {
    _disposed = true;
    _revision++;
    super.dispose();
  }
}
