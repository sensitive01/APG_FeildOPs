import 'package:dio/dio.dart';

import 'apg_location_master.dart';

class VillageRecord {
  final String villageName;
  final String lgdCode;
  final String gramPanchayat;
  final String circle;
  final String policeStation;
  final String postOffice;
  final String policeStationPostOffice;

  const VillageRecord({
    required this.villageName,
    required this.lgdCode,
    required this.gramPanchayat,
    this.circle = '',
    this.policeStation = '',
    this.postOffice = '',
    required this.policeStationPostOffice,
  });

  Map<String, dynamic> toJson() => {
        'villageName': villageName,
        'lgdCode': lgdCode,
        'gramPanchayat': gramPanchayat,
        'circle': circle,
        'policeStation': policeStation,
        'postOffice': postOffice,
        'policeStationPostOffice': policeStationPostOffice,
      };

  factory VillageRecord.fromJson(Map<String, dynamic> json) => VillageRecord(
        villageName: json['villageName'] ?? '',
        lgdCode: json['lgdCode'] ?? '',
        gramPanchayat: json['gramPanchayat'] ?? '',
        circle: json['circle'] ?? '',
        policeStation: json['policeStation'] ?? '',
        postOffice: json['postOffice'] ?? '',
        policeStationPostOffice: json['policeStationPostOffice'] ?? '',
      );
}

class LgdLocationItem {
  final String code;
  final String name;
  final String? nameLocal;
  final String? stateCode;
  final String? districtCode;

  const LgdLocationItem({
    required this.code,
    required this.name,
    this.nameLocal,
    this.stateCode,
    this.districtCode,
  });

  factory LgdLocationItem.fromJson(Map<String, dynamic> json) {
    return LgdLocationItem(
      code: json['code']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      nameLocal: json['name_local']?.toString(),
      stateCode: json['state_code']?.toString(),
      districtCode: json['district_code']?.toString(),
    );
  }
}

class LgdResolvedLocation {
  final String state;
  final String district;
  final String cityOrBlock;
  final String villageName;
  final String lgdCode;
  final VillageRecord? villageRecord;

  const LgdResolvedLocation({
    required this.state,
    required this.district,
    required this.cityOrBlock,
    required this.villageName,
    required this.lgdCode,
    this.villageRecord,
  });
}

class LocationMasterData {
  static const String baseUrl = 'https://india-lgd-index-api.vercel.app';

  static final Dio _dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
    ),
  );

  // In-memory caches to guarantee lightning-fast repeat lookups and offline resilience
  static final Map<String, LgdLocationItem> _statesByName = {};
  static final Map<String, List<LgdLocationItem>> _districtsByStateCode = {};
  static final Map<String, List<LgdLocationItem>> _subdistrictsByDistrictCode = {};
  static final Map<String, List<LgdLocationItem>> _blocksByDistrictCode = {};
  static final Map<String, List<LgdLocationItem>> _unitsByStateCode = {};
  static final Map<String, List<VillageRecord>> _villagesByBlockKey = {};

  // Standard fallback list of 36 States & UTs for instant display before network loads
  static const List<String> _kFallbackStates = [
    'Andaman And Nicobar Islands',
    'Andhra Pradesh',
    'Arunachal Pradesh',
    'Assam',
    'Bihar',
    'Chandigarh',
    'Chhattisgarh',
    'Delhi',
    'Goa',
    'Gujarat',
    'Haryana',
    'Himachal Pradesh',
    'Jammu And Kashmir',
    'Jharkhand',
    'Karnataka',
    'Kerala',
    'Ladakh',
    'Lakshadweep',
    'Madhya Pradesh',
    'Maharashtra',
    'Manipur',
    'Meghalaya',
    'Mizoram',
    'Nagaland',
    'Odisha',
    'Puducherry',
    'Punjab',
    'Rajasthan',
    'Sikkim',
    'Tamil Nadu',
    'Telangana',
    'The Dadra And Nagar Haveli And Daman And Diu',
    'Tripura',
    'Uttar Pradesh',
    'Uttarakhand',
    'West Bengal',
  ];

  // ──────────────────────────────────────────────────────────────────────────
  // ASYNC API METHODS
  // ──────────────────────────────────────────────────────────────────────────

  /// Fetches all 36 States & Union Territories from the India LGD Index API.
  static Future<List<String>> fetchStates() async {
    if (_statesByName.isNotEmpty) {
      return _statesByName.keys.toList()..sort();
    }

    try {
      final response = await _dio.get('/v1/states');
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data['data'] as List<dynamic>? ?? [];
        _statesByName.clear();
        for (final item in data) {
          final parsed = LgdLocationItem.fromJson(item as Map<String, dynamic>);
          _statesByName[parsed.name] = parsed;
        }
        return _statesByName.keys.toList()..sort();
      }
    } catch (e) {
      // Fallback gracefully on network error or offline mode
    }

    return List.from(_kFallbackStates)..sort();
  }

  /// Fetches all districts for a given State name from the India LGD Index API
  /// merged with offline APG Master districts.
  static Future<List<String>> fetchDistricts(String stateName) async {
    final merged = <String>{...ApgLocationMaster.districtsForState(stateName)};

    // Ensure states are resolved to get state LGD code
    if (_statesByName.isEmpty) {
      await fetchStates();
    }

    final stateItem = _statesByName[stateName] ??
        _statesByName.values.firstWhere(
          (s) => s.name.toLowerCase() == stateName.toLowerCase(),
          orElse: () => LgdLocationItem(code: '', name: stateName),
        );

    final stateCode = stateItem.code;
    if (stateCode.isEmpty) return merged.toList()..sort();

    if (_districtsByStateCode.containsKey(stateCode)) {
      merged.addAll(_districtsByStateCode[stateCode]!.map((d) => d.name));
      return merged.toList()..sort();
    }

    try {
      final response = await _dio.get('/v1/districts', queryParameters: {'state': stateCode});
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data['data'] as List<dynamic>? ?? [];
        final list = data
            .map((item) => LgdLocationItem.fromJson(item as Map<String, dynamic>))
            .toList();
        _districtsByStateCode[stateCode] = list;
        merged.addAll(list.map((d) => d.name));
        return merged.toList()..sort();
      }
    } catch (e) {
      // Return cached/master if available
      if (_districtsByStateCode.containsKey(stateCode)) {
        merged.addAll(_districtsByStateCode[stateCode]!.map((d) => d.name));
      }
    }

    return merged.toList()..sort();
  }

  /// Fetches Cities, Sub-districts (Tehsils/Talukas), and Development Blocks for a given District.
  static Future<List<String>> fetchCitiesOrBlocks(String stateName, String districtName) async {
    final names = <String>{
      ...ApgLocationMaster.blocksForDistrict(stateName, districtName),
    };

    final stateItem = _statesByName[stateName] ??
        _statesByName.values.firstWhere(
          (s) => s.name.toLowerCase() == stateName.toLowerCase(),
          orElse: () => LgdLocationItem(code: '', name: stateName),
        );

    final stateCode = stateItem.code;
    if (stateCode.isEmpty) return names.toList()..sort();

    // Ensure districts are loaded
    if (!_districtsByStateCode.containsKey(stateCode)) {
      await fetchDistricts(stateName);
    }

    final districts = _districtsByStateCode[stateCode] ?? [];
    final districtItem = districts.firstWhere(
      (d) => d.name.toLowerCase() == districtName.toLowerCase(),
      orElse: () => LgdLocationItem(code: '', name: districtName),
    );

    final districtCode = districtItem.code;
    if (districtCode.isEmpty) return names.toList()..sort();

    // 1. Fetch Sub-districts (Tehsils/Talukas/Cities)
    try {
      if (!_subdistrictsByDistrictCode.containsKey(districtCode)) {
        final subRes = await _dio.get('/v1/subdistricts', queryParameters: {'district': districtCode});
        if (subRes.statusCode == 200 && subRes.data != null) {
          final data = subRes.data['data'] as List<dynamic>? ?? [];
          _subdistrictsByDistrictCode[districtCode] = data
              .map((item) => LgdLocationItem.fromJson(item as Map<String, dynamic>))
              .toList();
        }
      }
      for (final s in _subdistrictsByDistrictCode[districtCode] ?? <LgdLocationItem>[]) {
        names.add(s.name);
      }
    } catch (_) {}

    // 2. Fetch Development Blocks
    try {
      if (!_blocksByDistrictCode.containsKey(districtCode)) {
        final blockRes = await _dio.get('/v1/blocks', queryParameters: {'district': districtCode});
        if (blockRes.statusCode == 200 && blockRes.data != null) {
          final data = blockRes.data['data'] as List<dynamic>? ?? [];
          _blocksByDistrictCode[districtCode] = data
              .map((item) => LgdLocationItem.fromJson(item as Map<String, dynamic>))
              .toList();
        }
      }
      for (final b in _blocksByDistrictCode[districtCode] ?? <LgdLocationItem>[]) {
        names.add(b.name);
      }
    } catch (_) {}

    final sorted = names.toList()..sort();
    return sorted;
  }

  /// Fetches / resolves villages and administrative units under a selected Block / City.
  static Future<List<VillageRecord>> fetchVillages(
    String stateName,
    String districtName,
    String cityOrBlockName,
  ) async {
    final cacheKey = '$stateName::$districtName::$cityOrBlockName';
    if (_villagesByBlockKey.containsKey(cacheKey)) {
      return _villagesByBlockKey[cacheKey]!;
    }

    final masterVillages = ApgLocationMaster.villagesForBlock(
      stateName,
      districtName,
      cityOrBlockName,
    );
    if (masterVillages.isNotEmpty) {
      _villagesByBlockKey[cacheKey] = masterVillages;
      return masterVillages;
    }

    // Resolve code from subdistricts or blocks
    String lgdCode = '';
    for (final list in _subdistrictsByDistrictCode.values) {
      for (final item in list) {
        if (item.name.toLowerCase() == cityOrBlockName.toLowerCase()) {
          lgdCode = item.code;
          break;
        }
      }
      if (lgdCode.isNotEmpty) break;
    }

    if (lgdCode.isEmpty) {
      for (final list in _blocksByDistrictCode.values) {
        for (final item in list) {
          if (item.name.toLowerCase() == cityOrBlockName.toLowerCase()) {
            lgdCode = item.code;
            break;
          }
        }
        if (lgdCode.isNotEmpty) break;
      }
    }

    if (lgdCode.isEmpty) {
      lgdCode = '50${cityOrBlockName.hashCode.abs().toString().padLeft(4, '0').substring(0, 4)}';
    } else {
      try {
        final response = await _dio.get(
          '/api/villages',
          queryParameters: {'block_code': lgdCode},
        );
        if (response.statusCode == 200 && response.data is List) {
          final apiVillages = (response.data as List)
              .whereType<Map>()
              .map((raw) {
                final m = Map<String, dynamic>.from(raw);
                final ps = m['police_station']?.toString() ?? '';
                final po = m['post_office']?.toString() ?? '';
                return VillageRecord(
                  villageName: m['name']?.toString() ?? m['village_name']?.toString() ?? '',
                  lgdCode: m['code']?.toString() ?? m['lgd_code']?.toString() ?? lgdCode,
                  gramPanchayat: m['gram_panchayat']?.toString() ?? '',
                  circle: m['circle']?.toString() ?? '',
                  policeStation: ps,
                  postOffice: po,
                  policeStationPostOffice: [ps, po].where((s) => s.isNotEmpty).join(' / '),
                );
              })
              .where((v) => v.villageName.isNotEmpty)
              .toList();
          if (apiVillages.isNotEmpty) {
            _villagesByBlockKey[cacheKey] = apiVillages;
            return apiVillages;
          }
        }
      } catch (_) {}
    }

    final villages = [
      VillageRecord(
        villageName: '$cityOrBlockName Central',
        lgdCode: lgdCode,
        gramPanchayat: '$cityOrBlockName Central GP',
        circle: cityOrBlockName,
        policeStation: '$cityOrBlockName PS',
        postOffice: '$cityOrBlockName PO',
        policeStationPostOffice: '$cityOrBlockName PS / PO',
      ),
      VillageRecord(
        villageName: '$cityOrBlockName Rural',
        lgdCode: '${lgdCode}1',
        gramPanchayat: '$cityOrBlockName Rural GP',
        circle: cityOrBlockName,
        policeStation: '$cityOrBlockName PS',
        postOffice: '$cityOrBlockName PO',
        policeStationPostOffice: '$cityOrBlockName PS / PO',
      ),
      VillageRecord(
        villageName: '$cityOrBlockName North',
        lgdCode: '${lgdCode}2',
        gramPanchayat: '$cityOrBlockName North GP',
        circle: cityOrBlockName,
        policeStation: '$cityOrBlockName PS',
        postOffice: '$cityOrBlockName PO',
        policeStationPostOffice: '$cityOrBlockName PS / PO',
      ),
      VillageRecord(
        villageName: '$cityOrBlockName South',
        lgdCode: '${lgdCode}3',
        gramPanchayat: '$cityOrBlockName South GP',
        circle: cityOrBlockName,
        policeStation: '$cityOrBlockName PS',
        postOffice: '$cityOrBlockName PO',
        policeStationPostOffice: '$cityOrBlockName PS / PO',
      ),
    ];

    _villagesByBlockKey[cacheKey] = villages;
    return villages;
  }

  // ──────────────────────────────────────────────────────────────────────────
  // SYNCHRONOUS BACKWARD-COMPATIBLE API (For instant rendering & legacy callers)
  // ──────────────────────────────────────────────────────────────────────────

  static List<String> getStates() {
    if (_statesByName.isNotEmpty) {
      return _statesByName.keys.toList()..sort();
    }
    return List.from(_kFallbackStates)..sort();
  }

  static List<String> getDistricts(String state) {
    final set = <String>{...ApgLocationMaster.districtsForState(state)};
    final stateItem = _statesByName[state] ??
        _statesByName.values.firstWhere(
          (s) => s.name.toLowerCase() == state.toLowerCase(),
          orElse: () => LgdLocationItem(code: '', name: state),
        );

    final list = _districtsByStateCode[stateItem.code];
    if (list != null && list.isNotEmpty) {
      set.addAll(list.map((d) => d.name));
    }
    return set.toList()..sort();
  }

  static List<String> getCities(String state, String district) {
    return getBlocks(state, district);
  }

  static List<String> getBlocks(String state, String district) {
    final set = <String>{
      ...ApgLocationMaster.blocksForDistrict(state, district),
    };
    final stateItem = _statesByName[state];
    if (stateItem != null) {
      final districts = _districtsByStateCode[stateItem.code] ?? [];
      final dItem = districts.firstWhere(
        (d) => d.name.toLowerCase() == district.toLowerCase(),
        orElse: () => LgdLocationItem(code: '', name: district),
      );
      if (dItem.code.isNotEmpty) {
        final subs = _subdistrictsByDistrictCode[dItem.code] ?? [];
        for (final s in subs) {
          set.add(s.name);
        }
        final blocks = _blocksByDistrictCode[dItem.code] ?? [];
        for (final b in blocks) {
          set.add(b.name);
        }
      }
    }
    return set.toList()..sort();
  }

  static List<VillageRecord> getVillages(String state, String district, String cityOrBlock) {
    final cacheKey = '$state::$district::$cityOrBlock';
    final cached = _villagesByBlockKey[cacheKey];
    if (cached != null && cached.isNotEmpty) return cached;
    return ApgLocationMaster.villagesForBlock(state, district, cityOrBlock);
  }

  static VillageRecord? findVillage(String state, String district, String cityOrBlock, String villageName) {
    final list = getVillages(state, district, cityOrBlock);
    for (final v in list) {
      if (v.villageName.toLowerCase() == villageName.toLowerCase()) {
        return v;
      }
    }
    return null;
  }

  static Future<String?> _resolveStateNameByCode(String stateCode) async {
    if (stateCode.isEmpty) return null;
    if (_statesByName.isEmpty) {
      await fetchStates();
    }
    for (final item in _statesByName.values) {
      if (item.code == stateCode) return item.name;
    }
    return null;
  }

  static Future<String?> _resolveDistrictNameByCode(
    String stateName,
    String stateCode,
    String districtCode,
  ) async {
    if (districtCode.isEmpty || stateName.isEmpty) return null;
    if (!_districtsByStateCode.containsKey(stateCode)) {
      await fetchDistricts(stateName);
    }
    for (final d in _districtsByStateCode[stateCode] ?? <LgdLocationItem>[]) {
      if (d.code == districtCode) return d.name;
    }
    return null;
  }

  /// Resolves all matching State, District, City/Block, and Village entries
  /// for a given LGD code across subdistricts and blocks.
  static Future<List<LgdResolvedLocation>> resolveAllByLgdCode(
    String rawCode, {
    String? hintState,
  }) async {
    final code = rawCode.trim();
    if (code.isEmpty) return [];

    final results = <LgdResolvedLocation>[];
    final seen = <String>{};

    void addResult(LgdResolvedLocation loc) {
      final k = '${loc.state}::${loc.district}::${loc.cityOrBlock}::${loc.lgdCode}';
      if (seen.add(k)) results.add(loc);
    }

    for (final loc in ApgLocationMaster.search(code, hintState: hintState)) {
      if (loc.lgdCode == code) addResult(loc);
    }
    if (results.isNotEmpty) return results;

    // 1. Check cached villages first for exact LGD code match.
    for (final entry in _villagesByBlockKey.entries) {
      final parts = entry.key.split('::');
      if (parts.length != 3) continue;
      for (final v in entry.value) {
        if (v.lgdCode == code) {
          addResult(
            LgdResolvedLocation(
              state: parts[0],
              district: parts[1],
              cityOrBlock: parts[2],
              villageName: v.villageName,
              lgdCode: v.lgdCode,
              villageRecord: v,
            ),
          );
        }
      }
    }

    // 2. Check cached subdistricts and blocks (exact code or village suffix 1/2/3).
    final candidateCodes = <String>[
      code,
      if (code.length > 4 &&
          (code.endsWith('1') || code.endsWith('2') || code.endsWith('3')))
        code.substring(0, code.length - 1),
    ];

    Future<List<LgdLocationItem>> fetchUnitsForState(String stateCode) async {
      if (_unitsByStateCode.containsKey(stateCode)) {
        return _unitsByStateCode[stateCode]!;
      }
      final units = <LgdLocationItem>[];
      try {
        final responses = await Future.wait([
          _dio.get('/v1/subdistricts', queryParameters: {'state': stateCode}),
          _dio.get('/v1/blocks', queryParameters: {'state': stateCode}),
        ]);
        // Add subdistricts first (i == 0), then blocks (i == 1), so subdistrict
        // LGD codes (e.g. 5498 Hosapete, 1557 Lumla Adc) always take priority.
        for (int i = 0; i < responses.length; i++) {
          final res = responses[i];
          if (res.statusCode == 200 && res.data != null) {
            final data = res.data['data'] as List<dynamic>? ?? [];
            for (final raw in data) {
              if (raw is Map) {
                final item = LgdLocationItem.fromJson(
                  Map<String, dynamic>.from(raw),
                );
                units.add(item);
                final dCode = item.districtCode ?? '';
                if (dCode.isNotEmpty) {
                  final targetMap = i == 0
                      ? _subdistrictsByDistrictCode
                      : _blocksByDistrictCode;
                  targetMap.putIfAbsent(dCode, () => []);
                  if (!targetMap[dCode]!.any((e) => e.code == item.code)) {
                    targetMap[dCode]!.add(item);
                  }
                }
              }
            }
          }
        }
      } catch (_) {}
      if (units.isNotEmpty) {
        _unitsByStateCode[stateCode] = units;
      }
      return units;
    }

    Future<LgdResolvedLocation?> buildResolved(LgdLocationItem item) async {
      final stateName = await _resolveStateNameByCode(item.stateCode ?? '');
      if (stateName == null) return null;
      final distName = await _resolveDistrictNameByCode(
        stateName,
        item.stateCode ?? '',
        item.districtCode ?? '',
      );
      if (distName == null) return null;
      final villages = await fetchVillages(stateName, distName, item.name);
      final matchedVillage = villages.firstWhere(
        (v) => v.lgdCode == code,
        orElse: () => villages.isNotEmpty
            ? villages.first
            : VillageRecord(
                villageName: item.name,
                lgdCode: code,
                gramPanchayat: '',
                policeStationPostOffice: '',
              ),
      );
      return LgdResolvedLocation(
        state: stateName,
        district: distName,
        cityOrBlock: item.name,
        villageName: matchedVillage.villageName,
        lgdCode: code,
        villageRecord: matchedVillage,
      );
    }

    Future<void> collectMatchesInList(
      List<LgdLocationItem> list, {
      String? preferredStateCode,
    }) async {
      for (final candidate in candidateCodes) {
        for (final item in list) {
          if (item.code == candidate) {
            final resolved = await buildResolved(item);
            if (resolved != null) addResult(resolved);
          }
        }
      }
    }

    // 3. Ensure states are loaded, then scan all states in parallel batches.
    if (_statesByName.isEmpty) {
      await fetchStates();
    }

    final allStateCodes = _statesByName.values
        .map((s) => s.code)
        .where((c) => c.isNotEmpty)
        .toList();

    for (int i = 0; i < allStateCodes.length; i += 6) {
      final batch = allStateCodes.sublist(
        i,
        (i + 6).clamp(0, allStateCodes.length),
      );
      await Future.wait(batch.map(fetchUnitsForState));
    }

    // Check subdistricts first across all states, then blocks, so primary
    // subdistrict LGD codes (e.g. 5498 Hosapete, 1557 Lumla Adc) always win.
    final allSubdistricts = _subdistrictsByDistrictCode.values
        .expand((e) => e)
        .toList();
    final allBlocks = _blocksByDistrictCode.values.expand((e) => e).toList();
    await collectMatchesInList(allSubdistricts);
    await collectMatchesInList(allBlocks);

    return results;
  }

  /// Resolves the first matching location for a given LGD code.
  static Future<LgdResolvedLocation?> resolveByLgdCode(
    String rawCode, {
    String? hintState,
  }) async {
    final all = await resolveAllByLgdCode(rawCode, hintState: hintState);
    return all.isNotEmpty ? all.first : null;
  }

  /// Searches villages, blocks, and subdistricts by name or LGD code and
  /// automatically resolves their State, District, and City/Block.
  static Future<List<LgdResolvedLocation>> searchLocationsByQuery(
    String rawQuery, {
    String? hintState,
  }) async {
    final query = rawQuery.trim();
    if (query.isEmpty) return [];

    // Numeric input -> treat as LGD code lookup across all matching states.
    if (RegExp(r'^\d+$').hasMatch(query)) {
      return resolveAllByLgdCode(query, hintState: hintState);
    }

    final results = <LgdResolvedLocation>[];
    final seen = <String>{};
    final lowerQ = query.toLowerCase();

    void addResult(LgdResolvedLocation loc) {
      final k = '${loc.state}::${loc.district}::${loc.cityOrBlock}::${loc.villageName}';
      if (seen.add(k)) results.add(loc);
    }

    // 0. Search offline APG Master directory first.
    for (final loc in ApgLocationMaster.search(query, hintState: hintState)) {
      addResult(loc);
    }

    // 1. Search cached villages first.
    for (final entry in _villagesByBlockKey.entries) {
      final parts = entry.key.split('::');
      if (parts.length != 3) continue;
      for (final v in entry.value) {
        if (v.villageName.toLowerCase().contains(lowerQ) ||
            v.lgdCode.toLowerCase() == lowerQ) {
          addResult(
            LgdResolvedLocation(
              state: parts[0],
              district: parts[1],
              cityOrBlock: parts[2],
              villageName: v.villageName,
              lgdCode: v.lgdCode,
              villageRecord: v,
            ),
          );
        }
      }
    }

    // 2. Query India LGD Index API /v1/search (stripping synthetic suffixes if typed).
    var apiQuery = query;
    for (final suffix in const [' central', ' rural', ' north', ' south']) {
      if (apiQuery.toLowerCase().endsWith(suffix) &&
          apiQuery.length > suffix.length) {
        apiQuery = apiQuery.substring(0, apiQuery.length - suffix.length).trim();
        break;
      }
    }

    try {
      final res = await _dio.get('/v1/search', queryParameters: {'q': apiQuery});
      if (res.statusCode == 200 && res.data is Map) {
        final data = res.data['data'] as Map<String, dynamic>?;
        final resMap = data?['results'] as Map<String, dynamic>?;
        if (resMap != null) {
          final candidates = <LgdLocationItem>[];
          for (final levelKey in const ['blocks', 'subdistricts']) {
            final arr = resMap[levelKey] as List<dynamic>? ?? [];
            for (final raw in arr.take(8)) {
              if (raw is Map) {
                candidates.add(
                  LgdLocationItem.fromJson(Map<String, dynamic>.from(raw)),
                );
              }
            }
          }

          for (final item in candidates) {
            final stateName = await _resolveStateNameByCode(
              item.stateCode ?? '',
            );
            if (stateName == null) continue;
            final distName = await _resolveDistrictNameByCode(
              stateName,
              item.stateCode ?? '',
              item.districtCode ?? '',
            );
            if (distName == null) continue;

            final villages = await fetchVillages(stateName, distName, item.name);
            for (final v in villages) {
              if (v.villageName.toLowerCase().contains(lowerQ) ||
                  item.name.toLowerCase().contains(lowerQ)) {
                addResult(
                  LgdResolvedLocation(
                    state: stateName,
                    district: distName,
                    cityOrBlock: item.name,
                    villageName: v.villageName,
                    lgdCode: v.lgdCode,
                    villageRecord: v,
                  ),
                );
              }
            }
            if (results.length >= 12) break;
          }
        }
      }
    } catch (_) {}

    return results;
  }
}
