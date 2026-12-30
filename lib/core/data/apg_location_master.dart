import 'location_master_data.dart';

class ApgLocationEntry {
  final String state;
  final String district;
  final String districtCode;
  final String cluster;
  final String subDistrictCode;
  final String villageName;
  final String lgdCode;
  final String circle;
  final String block;
  final String postOffice;
  final String pincode;
  final String policeStation;
  final String gramPanchayat;

  const ApgLocationEntry({
    required this.state,
    required this.district,
    required this.districtCode,
    required this.cluster,
    required this.subDistrictCode,
    required this.villageName,
    required this.lgdCode,
    required this.circle,
    required this.block,
    required this.postOffice,
    required this.pincode,
    required this.policeStation,
    required this.gramPanchayat,
  });

  VillageRecord toVillageRecord() {
    final psPo = [
      if (policeStation.isNotEmpty) policeStation,
      if (postOffice.isNotEmpty)
        pincode.isNotEmpty ? '$postOffice ($pincode)' : postOffice,
    ].join(' / ');
    return VillageRecord(
      villageName: villageName,
      lgdCode: lgdCode,
      gramPanchayat: gramPanchayat,
      circle: circle,
      policeStation: policeStation,
      postOffice: pincode.isNotEmpty && postOffice.isNotEmpty
          ? '$postOffice ($pincode)'
          : postOffice,
      policeStationPostOffice: psPo,
    );
  }
}

class ApgLocationMaster {
  static const List<ApgLocationEntry> entries = [
    // ── ARUNACHAL PRADESH · TAWANG · LUMLA (rows 3–13) ──────────────────────
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Tawang', districtCode: '238', cluster: 'Lumla', subDistrictCode: '1557', villageName: 'HOONGLA', lgdCode: '261403', circle: 'Lumla Adc', block: 'Lumla', postOffice: 'LUMLA', pincode: '790106', policeStation: 'LUMLA', gramPanchayat: 'Hoongla'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Tawang', districtCode: '238', cluster: 'Lumla', subDistrictCode: '1557', villageName: 'SAZO', lgdCode: '261408', circle: 'Lumla Adc', block: 'Lumla', postOffice: 'LUMLA', pincode: '790106', policeStation: 'LUMLA', gramPanchayat: 'Sazo Poito'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Tawang', districtCode: '238', cluster: 'Lumla', subDistrictCode: '1557', villageName: 'KHUMINTHANG', lgdCode: '261405', circle: 'Lumla Adc', block: 'Lumla', postOffice: 'LUMLA', pincode: '790106', policeStation: 'LUMLA', gramPanchayat: 'Hoongla'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Tawang', districtCode: '238', cluster: 'Lumla', subDistrictCode: '1557', villageName: 'KHARTENG', lgdCode: '261410', circle: 'Lumla Adc', block: 'Lumla', postOffice: 'LUMLA', pincode: '790106', policeStation: 'LUMLA', gramPanchayat: 'Kharteng'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Tawang', districtCode: '238', cluster: 'Lumla', subDistrictCode: '1557', villageName: 'LUMLA', lgdCode: '261395', circle: 'Lumla Adc', block: 'Lumla', postOffice: 'LUMLA', pincode: '790106', policeStation: 'LUMLA', gramPanchayat: 'Lumla'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Tawang', districtCode: '238', cluster: 'Lumla', subDistrictCode: '1557', villageName: 'DUGUMBA', lgdCode: '261406', circle: 'Lumla Adc', block: 'Lumla', postOffice: 'LUMLA', pincode: '790106', policeStation: 'LUMLA', gramPanchayat: 'Dugumba'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Tawang', districtCode: '238', cluster: 'Lumla', subDistrictCode: '1557', villageName: 'PHARMEY', lgdCode: '261404', circle: 'Lumla Adc', block: 'Lumla', postOffice: 'LUMLA', pincode: '790106', policeStation: 'LUMLA', gramPanchayat: 'Phermey'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Tawang', districtCode: '238', cluster: 'Lumla', subDistrictCode: '1557', villageName: 'BAGHAR', lgdCode: '261412', circle: 'Lumla Adc', block: 'Lumla', postOffice: 'LUMLA', pincode: '790106', policeStation: 'LUMLA', gramPanchayat: 'BAGHAR'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Tawang', districtCode: '238', cluster: 'Lumla', subDistrictCode: '1557', villageName: 'PHOMANG', lgdCode: '261411', circle: 'Lumla Adc', block: 'Lumla', postOffice: 'LUMLA', pincode: '790106', policeStation: 'LUMLA', gramPanchayat: 'PHOMANG'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Tawang', districtCode: '238', cluster: 'Lumla', subDistrictCode: '1557', villageName: 'MANGNAM', lgdCode: '261399', circle: 'Lumla Adc', block: 'Lumla', postOffice: 'LUMLA', pincode: '790106', policeStation: 'LUMLA', gramPanchayat: 'MANGNAM'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Tawang', districtCode: '238', cluster: 'Lumla', subDistrictCode: '1557', villageName: 'THRILLAM', lgdCode: '261400', circle: 'Lumla Adc', block: 'Lumla', postOffice: 'LUMLA', pincode: '790106', policeStation: 'LUMLA', gramPanchayat: 'Thrilam'),

    // ── ARUNACHAL PRADESH · UPPER SIANG · TUTING / SINGA / PALLING (rows 14–27) ─
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Upper Siang', districtCode: '240', cluster: 'Tuting', subDistrictCode: '1658', villageName: 'TUTING', lgdCode: '263940', circle: 'Tuting', block: 'Tuting', postOffice: 'Tuting Sub PO', pincode: '791105', policeStation: 'Tuting', gramPanchayat: 'old tuting -purong-ongkong'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Upper Siang', districtCode: '240', cluster: 'Tuting', subDistrictCode: '1658', villageName: 'RISHING', lgdCode: '263946', circle: 'Tuting', block: 'Tuting', postOffice: 'Tuting Sub PO', pincode: '791105', policeStation: 'Tuting', gramPanchayat: 'old tuting -purong-ongkong'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Upper Siang', districtCode: '240', cluster: 'Tuting', subDistrictCode: '1658', villageName: 'NINGGING', lgdCode: '263937', circle: 'Tuting', block: 'Tuting', postOffice: 'Tuting Sub PO', pincode: '791105', policeStation: 'Tuting', gramPanchayat: 'Ningging Gram Panchayat'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Upper Siang', districtCode: '240', cluster: 'Tuting', subDistrictCode: '1658', villageName: 'MAYUM', lgdCode: '263958', circle: 'Tuting', block: 'Singa Gelling', postOffice: 'Gelling', pincode: '791105', policeStation: 'Tuting', gramPanchayat: 'payindem'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Upper Siang', districtCode: '240', cluster: 'Tuting', subDistrictCode: '1658', villageName: 'BONA', lgdCode: '263960', circle: 'Tuting', block: 'Singa Gelling', postOffice: 'Bona Sub PO', pincode: '791105', policeStation: 'Gelling', gramPanchayat: 'payindem'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Upper Siang', districtCode: '240', cluster: 'Tuting', subDistrictCode: '1658', villageName: 'KOPU', lgdCode: '263961', circle: 'Tuting', block: 'Tuting', postOffice: 'Tuting S.O', pincode: '791105', policeStation: 'Gelling', gramPanchayat: 'Bishing-Mayung-Bona-Kopu'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Upper Siang', districtCode: '239', cluster: 'Singa', subDistrictCode: '1662', villageName: 'PAYINDEM', lgdCode: '263965', circle: 'Tuting', block: 'Singa Gelling', postOffice: 'Tuting S.O', pincode: '791105', policeStation: 'Gelling', gramPanchayat: 'Bishing-Mayung-Bona-Kopu'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Upper Siang', districtCode: '240', cluster: 'Singa', subDistrictCode: '1662', villageName: 'KUGGING', lgdCode: '263931', circle: 'Tuting', block: 'Singa Gelling', postOffice: 'Tuting S.O', pincode: '791105', policeStation: 'Singa', gramPanchayat: 'Nyering-kugging'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Upper Siang', districtCode: '240', cluster: 'Singa', subDistrictCode: '1662', villageName: 'NGAMING', lgdCode: '263934', circle: 'Tuting', block: 'Singa Gelling', postOffice: 'Tuting', pincode: '791105', policeStation: 'Tuting', gramPanchayat: 'Ngaming'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Upper Siang', districtCode: '240', cluster: 'Singa', subDistrictCode: '1662', villageName: 'SINGGING', lgdCode: '263955', circle: 'Tuting', block: 'Singa Gelling', postOffice: 'Tuting', pincode: '791105', policeStation: 'Tuting', gramPanchayat: 'Singging'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Upper Siang', districtCode: '240', cluster: 'Singa', subDistrictCode: '1662', villageName: 'ZIDO', lgdCode: '263928', circle: 'Tuting', block: 'Singa Gelling', postOffice: 'Tuting', pincode: '791105', policeStation: 'Tuting', gramPanchayat: 'Zido'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Upper Siang', districtCode: '240', cluster: 'Palling', subDistrictCode: '1662', villageName: 'ANGGING', lgdCode: '263953', circle: 'Tuting', block: 'Singa Gelling', postOffice: 'Tuting', pincode: '791105', policeStation: 'Tuting', gramPanchayat: 'Angging'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Upper Siang', districtCode: '240', cluster: 'Palling', subDistrictCode: '1662', villageName: 'AMGING', lgdCode: '263953', circle: 'Tuting', block: 'Singa Gelling', postOffice: 'Amging Sub PO', pincode: '791105', policeStation: 'Palling', gramPanchayat: 'Palling-singging-angging'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Upper Siang', districtCode: '240', cluster: 'Palling', subDistrictCode: '1662', villageName: 'LIKOR', lgdCode: '263956', circle: 'Tuting', block: 'Tuting', postOffice: 'Tuting S.O', pincode: '791105', policeStation: 'Palling', gramPanchayat: 'Likor'),

    // ── ARUNACHAL PRADESH · SHI YOMI · MECHUKA (rows 28–38) ─────────────────
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Shi Yomi', districtCode: '725', cluster: 'Mechuka', subDistrictCode: '1662', villageName: 'BOMJIPANGA', lgdCode: '263330', circle: 'Mechuka Adc', block: 'Mechuka-Tato', postOffice: 'MECHUKA', pincode: '791003', policeStation: 'MECHUKA', gramPanchayat: 'Bumjipanga-Baragang'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Shi Yomi', districtCode: '725', cluster: 'Mechuka', subDistrictCode: '1662', villageName: 'YORKO', lgdCode: '263318', circle: 'Mechuka Adc', block: 'Mechuka-Tato', postOffice: 'MECHUKA', pincode: '791003', policeStation: 'MECHUKA', gramPanchayat: 'Thargeling'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Shi Yomi', districtCode: '725', cluster: 'Mechuka', subDistrictCode: '1662', villageName: 'DORJEELING', lgdCode: '263336', circle: 'Mechuka Adc', block: 'Mechuka-Tato', postOffice: 'MECHUKA', pincode: '791003', policeStation: 'MECHUKA', gramPanchayat: 'Dorjeling'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Shi Yomi', districtCode: '725', cluster: 'Mechuka', subDistrictCode: '1662', villageName: 'YORNI', lgdCode: '263328', circle: 'Mechuka Adc', block: 'Mechuka-Tato', postOffice: 'MECHUKA', pincode: '791003', policeStation: 'MECHUKA', gramPanchayat: 'Singbir-Yornyi'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Shi Yomi', districtCode: '725', cluster: 'Mechuka', subDistrictCode: '1662', villageName: 'RAPUM', lgdCode: '263339', circle: 'Mechuka Adc', block: 'Mechuka-Tato', postOffice: 'MECHUKA', pincode: '791003', policeStation: 'MECHUKA', gramPanchayat: 'Rego/Rapum/Chingpong'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Shi Yomi', districtCode: '725', cluster: 'Mechuka', subDistrictCode: '1662', villageName: 'LHALUNG', lgdCode: '263319', circle: 'Mechuka Adc', block: 'Mechuka-Tato', postOffice: 'MECHUKA', pincode: '791003', policeStation: 'MECHUKA', gramPanchayat: 'Lhalung'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Shi Yomi', districtCode: '725', cluster: 'Mechuka', subDistrictCode: '1662', villageName: 'SINGBIR', lgdCode: '263323', circle: 'Mechuka Adc', block: 'Mechuka-Tato', postOffice: 'MECHUKA', pincode: '791003', policeStation: 'MECHUKA', gramPanchayat: 'Singbir-Yornyi'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Shi Yomi', districtCode: '725', cluster: 'Mechuka', subDistrictCode: '1662', villageName: 'DECHENGTUNG-EAST', lgdCode: '263321', circle: 'Mechuka Adc', block: 'Mechuka-Tato', postOffice: 'MECHUKA', pincode: '791003', policeStation: 'MECHUKA', gramPanchayat: 'Dechenthang'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Shi Yomi', districtCode: '725', cluster: 'Mechuka', subDistrictCode: '1662', villageName: 'DECHENGTUNG-WEST', lgdCode: '263322', circle: 'Mechuka Adc', block: 'Mechuka-Tato', postOffice: 'MECHUKA', pincode: '791003', policeStation: 'MECHUKA', gramPanchayat: 'Dechenthang'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Shi Yomi', districtCode: '725', cluster: 'Mechuka', subDistrictCode: '1662', villageName: 'REGO', lgdCode: '263338', circle: 'Mechuka Adc', block: 'Mechuka-Tato', postOffice: 'MECHUKA', pincode: '791003', policeStation: 'MECHUKA', gramPanchayat: 'Rego/Rapum/Chingpong'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Shi Yomi', districtCode: '725', cluster: 'Mechuka', subDistrictCode: '1662', villageName: 'GYANANAG', lgdCode: '263329', circle: 'Mechuka Adc', block: 'Mechuka-Tato', postOffice: 'MECHUKA', pincode: '791003', policeStation: 'MECHUKA', gramPanchayat: 'Pharge'),

    // ── ARUNACHAL PRADESH · UPPER SUBANSIRI · SIYUM (rows 39–58) ────────────
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Upper Subansiri', districtCode: '241', cluster: 'Siyum', subDistrictCode: '1610', villageName: 'ZINGMURING', lgdCode: '262859', circle: 'Siyum', block: 'Siyum', postOffice: 'Siyum', pincode: '791122', policeStation: 'Taliha', gramPanchayat: 'ZINGPURING Panchayat Segment 1 and Zingpuring Panchayat Segment 2'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Upper Subansiri', districtCode: '241', cluster: 'Siyum', subDistrictCode: '1610', villageName: 'REGULINGTON', lgdCode: '262851', circle: 'Siyum', block: 'Siyum', postOffice: 'Siyum', pincode: '791122', policeStation: 'Taliha', gramPanchayat: 'Takiong Poring'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Upper Subansiri', districtCode: '241', cluster: 'Siyum', subDistrictCode: '1610', villageName: 'TAKIONGPORING', lgdCode: '262858', circle: 'Siyum', block: 'Siyum', postOffice: 'Siyum', pincode: '791122', policeStation: 'Taliha', gramPanchayat: 'Takiong Poring'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Upper Subansiri', districtCode: '241', cluster: 'Siyum', subDistrictCode: '1610', villageName: 'BYAMMER', lgdCode: '262850', circle: 'Siyum', block: 'Siyum', postOffice: 'Siyum', pincode: '791122', policeStation: 'Taliha', gramPanchayat: 'BYAMMER'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Upper Subansiri', districtCode: '241', cluster: 'Siyum', subDistrictCode: '1610', villageName: 'LINGI', lgdCode: '262852', circle: 'Siyum', block: 'Siyum', postOffice: 'Siyum', pincode: '791122', policeStation: 'Taliha', gramPanchayat: 'LINGI'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Upper Subansiri', districtCode: '241', cluster: 'Siyum', subDistrictCode: '1610', villageName: 'PAGENALO', lgdCode: '262857', circle: 'Siyum', block: 'Siyum', postOffice: 'Siyum', pincode: '791122', policeStation: 'Taliha', gramPanchayat: 'Page Nalo'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Upper Subansiri', districtCode: '241', cluster: 'Siyum', subDistrictCode: '1610', villageName: 'BYACHNG', lgdCode: '262864', circle: 'Siyum', block: 'Siyum', postOffice: 'Siyum', pincode: '791122', policeStation: 'Taliha', gramPanchayat: 'Jenering Yorbe'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Upper Subansiri', districtCode: '241', cluster: 'Siyum', subDistrictCode: '1610', villageName: 'KARAM', lgdCode: '262853', circle: 'Siyum', block: 'Siyum', postOffice: 'Siyum', pincode: '791122', policeStation: 'Taliha', gramPanchayat: 'KARAM'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Upper Subansiri', districtCode: '241', cluster: 'Siyum', subDistrictCode: '', villageName: '***POYAMOR', lgdCode: '', circle: 'Siyum', block: 'Siyum', postOffice: 'Siyum', pincode: '791122', policeStation: 'Taliha', gramPanchayat: ''),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Upper Subansiri', districtCode: '241', cluster: 'Siyum', subDistrictCode: '1610', villageName: 'BAKI', lgdCode: '', circle: 'Siyum', block: 'Siyum', postOffice: 'Siyum', pincode: '791122', policeStation: 'Taliha', gramPanchayat: ''),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Upper Subansiri', districtCode: '241', cluster: 'Siyum', subDistrictCode: '1610', villageName: 'MOSU', lgdCode: '', circle: 'Siyum', block: 'Siyum', postOffice: 'Siyum', pincode: '791122', policeStation: 'Taliha', gramPanchayat: ''),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Upper Subansiri', districtCode: '241', cluster: 'Siyum', subDistrictCode: '1610', villageName: 'DILLING', lgdCode: '262855', circle: 'Siyum', block: 'Siyum', postOffice: 'Siyum', pincode: '791122', policeStation: 'Taliha', gramPanchayat: 'Dilling Yorbe'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Upper Subansiri', districtCode: '241', cluster: 'Siyum', subDistrictCode: '1610', villageName: 'EKKE', lgdCode: '262884', circle: 'Siyum', block: 'Siyum', postOffice: 'Siyum', pincode: '791122', policeStation: 'Taliha', gramPanchayat: 'EKKE'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Upper Subansiri', districtCode: '241', cluster: 'Siyum', subDistrictCode: '1610', villageName: 'ERU', lgdCode: '262877', circle: 'Siyum', block: 'Siyum', postOffice: 'Siyum', pincode: '791122', policeStation: 'Taliha', gramPanchayat: 'ERU'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Upper Subansiri', districtCode: '241', cluster: 'Siyum', subDistrictCode: '', villageName: '***GAMMNU', lgdCode: '', circle: 'Siyum', block: 'Siyum', postOffice: 'Siyum', pincode: '791122', policeStation: 'Taliha', gramPanchayat: ''),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Upper Subansiri', districtCode: '241', cluster: 'Siyum', subDistrictCode: '1609', villageName: 'MAYABA RAI/MEDAMBA RAI', lgdCode: '262822/262820', circle: 'Siyum', block: 'Siyum', postOffice: 'Siyum', pincode: '791122', policeStation: 'Taliha', gramPanchayat: ''),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Upper Subansiri', districtCode: '241', cluster: 'Siyum', subDistrictCode: '1610', villageName: 'PAPI', lgdCode: '262865', circle: 'Siyum', block: 'Siyum', postOffice: 'Siyum', pincode: '791122', policeStation: 'Taliha', gramPanchayat: 'PAPI'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Upper Subansiri', districtCode: '241', cluster: 'Siyum', subDistrictCode: '1609', villageName: 'RAVA', lgdCode: '262814', circle: 'Siyum', block: 'Siyum', postOffice: 'Siyum', pincode: '791122', policeStation: 'Taliha', gramPanchayat: 'RAVA'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Upper Subansiri', districtCode: '241', cluster: 'Siyum', subDistrictCode: '1609 or 1610', villageName: '***EYUM', lgdCode: '262801', circle: 'Siyum', block: 'Siyum', postOffice: 'Siyum', pincode: '791122', policeStation: 'Taliha', gramPanchayat: 'Paying-I or Singdak Yorbe'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Upper Subansiri', districtCode: '241', cluster: 'Siyum', subDistrictCode: '1610', villageName: 'GYATE', lgdCode: '262875', circle: 'Siyum', block: 'Siyum', postOffice: 'Siyum', pincode: '791122', policeStation: 'Taliha', gramPanchayat: 'Singdak Yorbe'),

    // ── ARUNACHAL PRADESH · DIBANG VALLEY (rows 59–85) ──────────────────────
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Dibang Valley', districtCode: '230', cluster: 'Dambuen', subDistrictCode: '6591', villageName: 'AROPO', lgdCode: '265932', circle: 'Anini', block: 'Mipi-anini-aliney', postOffice: 'Anini sub PO', pincode: '792101', policeStation: 'Anini PS', gramPanchayat: 'Mihundo'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Dibang Valley', districtCode: '230', cluster: 'Dambuen', subDistrictCode: '6591', villageName: 'SINGO', lgdCode: '265935', circle: 'Dambuen', block: 'Anini-Mipi', postOffice: 'Anini S.O', pincode: '792101', policeStation: 'Anini PS', gramPanchayat: 'Mihundo'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Dibang Valley', districtCode: '230', cluster: 'Dambuen', subDistrictCode: '6591', villageName: 'ANGRIM VALLLEY', lgdCode: '265921', circle: 'Anini', block: 'Anini-Mipi', postOffice: 'Anini S.O', pincode: '792102', policeStation: 'Anini PS', gramPanchayat: 'Angrim Valley'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Dibang Valley', districtCode: '230', cluster: 'Dambuen', subDistrictCode: '6591', villageName: 'MIHUNDO-A', lgdCode: '265933', circle: 'Dambuen', block: 'Anini-Mipi', postOffice: 'Anini S.O', pincode: '792103', policeStation: 'Anini PS', gramPanchayat: 'Mihundo'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Dibang Valley', districtCode: '230', cluster: 'Dambuen', subDistrictCode: '6591', villageName: 'ACHESO', lgdCode: '265936', circle: 'Dambuen', block: 'Anini-Mipi', postOffice: 'Anini S.O', pincode: '792104', policeStation: 'Anini PS', gramPanchayat: 'Angrim Valley'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Dibang Valley', districtCode: '230', cluster: 'Dambuen', subDistrictCode: '6591', villageName: 'GIPULIN', lgdCode: '265923', circle: 'Anini', block: 'Anini-Mipi', postOffice: 'Anini S.O', pincode: '792101', policeStation: 'Anini PS', gramPanchayat: 'Gipulin'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Dibang Valley', districtCode: '230', cluster: 'Dambuen', subDistrictCode: '6591', villageName: 'AMULI', lgdCode: '265943', circle: 'Dambuen', block: 'Anini-Mipi', postOffice: 'Anini S.O', pincode: '792101', policeStation: 'Anini PS', gramPanchayat: 'Etabe'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Dibang Valley', districtCode: '230', cluster: 'Dambuen', subDistrictCode: '6591', villageName: 'ETABE', lgdCode: '265941', circle: 'Dambuen', block: 'Anini-Mipi', postOffice: 'Anini S.O', pincode: '792101', policeStation: 'Anini PS', gramPanchayat: 'Etabe'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Dibang Valley', districtCode: '230', cluster: 'Dambuen', subDistrictCode: '6591', villageName: 'BARO', lgdCode: '265942', circle: 'Dambuen', block: 'Anini-Mipi', postOffice: 'Anini S.O', pincode: '792101', policeStation: 'Anini PS', gramPanchayat: 'Etabe'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Dibang Valley', districtCode: '230', cluster: 'Kronli (Arzoo Circle)', subDistrictCode: '1721', villageName: 'ALINEY', lgdCode: '266022', circle: 'Kronli (Arzoo circle)', block: 'Anelih- arzoo', postOffice: 'Anini S.O', pincode: '792101', policeStation: 'Arzoo PS', gramPanchayat: 'Awali'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Dibang Valley', districtCode: '230', cluster: 'Mipi', subDistrictCode: '1717', villageName: 'EMULI', lgdCode: '265907', circle: 'Mipi', block: 'Anini-Mipi', postOffice: 'mipi', pincode: '792101', policeStation: 'Anini PS', gramPanchayat: 'Mipi'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Dibang Valley', districtCode: '230', cluster: 'Mipi', subDistrictCode: '1717', villageName: 'MIPI', lgdCode: '265920', circle: 'Mipi', block: 'Anini-Mipi', postOffice: 'Anini S.O', pincode: '792101', policeStation: 'Anini PS', gramPanchayat: 'Mipi'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Dibang Valley', districtCode: '230', cluster: 'Mipi', subDistrictCode: '1717', villageName: 'MARONLI', lgdCode: '265906', circle: 'Mipi', block: 'Anini-Mipi', postOffice: 'No post office', pincode: '792101', policeStation: 'Anini PS', gramPanchayat: 'Mipi'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Dibang Valley', districtCode: '230', cluster: 'Mipi', subDistrictCode: '1717', villageName: 'BRANGO', lgdCode: '265912', circle: 'Mipi', block: 'Anini-Mipi', postOffice: 'Anini S.O', pincode: '792101', policeStation: 'Anini PS', gramPanchayat: 'Mipi'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Dibang Valley', districtCode: '230', cluster: 'Mipi', subDistrictCode: '1717', villageName: 'ALOMBRO', lgdCode: '265910', circle: 'mipi', block: 'Anini-Mipi', postOffice: 'No post office', pincode: '792101', policeStation: 'Anini PS', gramPanchayat: 'Mipi'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Dibang Valley', districtCode: '230', cluster: 'Etalin', subDistrictCode: '1719', villageName: 'PUNLI', lgdCode: '265983', circle: 'Etalin', block: 'Etalin-Malinye', postOffice: 'Anini S.O', pincode: '792101', policeStation: 'Etalin P.S', gramPanchayat: 'New Aropo'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Dibang Valley', districtCode: '230', cluster: 'Etalin', subDistrictCode: '1719', villageName: 'ANGOLIN', lgdCode: '265974', circle: 'Etalin', block: 'Etalin-Malinye', postOffice: 'Etalin', pincode: '792101', policeStation: 'Etalin P.S', gramPanchayat: 'Angulin'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Dibang Valley', districtCode: '230', cluster: 'Others', subDistrictCode: '', villageName: '***KONGO', lgdCode: '', circle: '', block: 'Others', postOffice: '', pincode: '', policeStation: '', gramPanchayat: ''),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Dibang Valley', districtCode: '230', cluster: 'Others', subDistrictCode: '1718', villageName: '***KONGO-I', lgdCode: '', circle: 'Anini', block: 'Anini-Mipi', postOffice: 'Anini S.O', pincode: '792101', policeStation: 'Anini PS', gramPanchayat: ''),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Dibang Valley', districtCode: '230', cluster: 'Others', subDistrictCode: '1718', villageName: '***KONGO-II', lgdCode: '', circle: 'Anini', block: 'Anini-Mipi', postOffice: 'Anini S.O', pincode: '792101', policeStation: 'Anini PS', gramPanchayat: ''),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Dibang Valley', districtCode: '230', cluster: 'Others', subDistrictCode: '', villageName: '***PRABAYA', lgdCode: '', circle: '', block: 'Others', postOffice: '', pincode: '', policeStation: '', gramPanchayat: ''),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Dibang Valley', districtCode: '230', cluster: 'Others', subDistrictCode: '1718', villageName: '***EYENGO', lgdCode: '265953', circle: 'Anini', block: 'Anini-Mipi', postOffice: 'Anini S.O', pincode: '792101', policeStation: 'Anini PS', gramPanchayat: 'Matoli'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Dibang Valley', districtCode: '230', cluster: 'Others', subDistrictCode: '', villageName: '***RAJI', lgdCode: '', circle: '', block: 'Others', postOffice: '', pincode: '', policeStation: '', gramPanchayat: ''),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Dibang Valley', districtCode: '230', cluster: 'Anini', subDistrictCode: '1718', villageName: '***NUIMBO', lgdCode: '265960', circle: 'Anini', block: 'Anini-Mipi-Aliney', postOffice: 'Nuimbo Branch P.O', pincode: '792101', policeStation: 'Anini PS', gramPanchayat: 'Anini-1'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Dibang Valley', districtCode: '230', cluster: 'Others', subDistrictCode: '1718', villageName: '***KAJI', lgdCode: '', circle: 'Anini', block: 'Anini-Mipi', postOffice: 'Anini S.O', pincode: '792101', policeStation: 'Anini PS', gramPanchayat: 'Not independtly verified'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Dibang Valley', districtCode: '230', cluster: 'Anini', subDistrictCode: '1718', villageName: 'MATOLI', lgdCode: '265952', circle: 'Anini', block: 'Anini-Mipi-Aliney', postOffice: 'Anini S.O', pincode: '792101', policeStation: 'Anini PS', gramPanchayat: 'Matoli'),
    ApgLocationEntry(state: 'Arunachal Pradesh', district: 'Dibang Valley', districtCode: '230', cluster: 'Anini', subDistrictCode: '1718', villageName: 'ANGULIN', lgdCode: '265962', circle: 'Anini', block: 'Anini-Mipi', postOffice: 'Anini S.O', pincode: '792101', policeStation: 'Anini PS', gramPanchayat: 'Anini-II Not independtly verified'),

    // ── SIKKIM · MANGAN · CHUNGTHANG (rows 86–98) ───────────────────────────
    ApgLocationEntry(state: 'Sikkim', district: 'Mangan', districtCode: '226', cluster: 'Chungthang', subDistrictCode: '1547', villageName: 'BOP', lgdCode: '', circle: '', block: 'Chungthang', postOffice: 'CHUNGTHANG', pincode: '737120', policeStation: 'CHUNGTHANG', gramPanchayat: 'CHUNGTHANG'),
    ApgLocationEntry(state: 'Sikkim', district: 'Mangan', districtCode: '226', cluster: 'Chungthang', subDistrictCode: '1547', villageName: 'PEGONG', lgdCode: '', circle: '', block: 'Chungthang', postOffice: 'CHUNGTHANG', pincode: '737120', policeStation: 'CHUNGTHANG', gramPanchayat: 'CHUNGTHANG'),
    ApgLocationEntry(state: 'Sikkim', district: 'Mangan', districtCode: '226', cluster: 'Chungthang', subDistrictCode: '1547', villageName: 'THENG', lgdCode: '', circle: '', block: 'Chungthang', postOffice: 'CHUNGTHANG', pincode: '737120', policeStation: 'CHUNGTHANG', gramPanchayat: 'CHUNGTHANG'),
    ApgLocationEntry(state: 'Sikkim', district: 'Mangan', districtCode: '226', cluster: 'Chungthang', subDistrictCode: '1547', villageName: 'CHOTEN', lgdCode: '', circle: '', block: 'Chungthang', postOffice: 'CHUNGTHANG', pincode: '737120', policeStation: 'CHUNGTHANG', gramPanchayat: 'CHUNGTHANG'),
    ApgLocationEntry(state: 'Sikkim', district: 'Mangan', districtCode: '226', cluster: 'Chungthang', subDistrictCode: '1547', villageName: 'CHUNGTHANG', lgdCode: '260927', circle: '', block: 'Chungthang', postOffice: 'CHUNGTHANG', pincode: '737120', policeStation: 'CHUNGTHANG', gramPanchayat: 'CHUNGTHANG'),
    ApgLocationEntry(state: 'Sikkim', district: 'Mangan', districtCode: '226', cluster: 'Chungthang', subDistrictCode: '1547', villageName: 'LOWER GYER', lgdCode: '', circle: '', block: 'Chungthang', postOffice: 'Shipgyer', pincode: '737120', policeStation: 'CHUNGTHANG', gramPanchayat: 'Shipgyer'),
    ApgLocationEntry(state: 'Sikkim', district: 'Mangan', districtCode: '226', cluster: 'Chungthang', subDistrictCode: '1547', villageName: 'NEGO', lgdCode: '', circle: '', block: 'Chungthang', postOffice: 'Shipgyer', pincode: '737120', policeStation: 'CHUNGTHANG', gramPanchayat: 'Shipgyer'),
    ApgLocationEntry(state: 'Sikkim', district: 'Mangan', districtCode: '226', cluster: 'Chungthang', subDistrictCode: '1547', villageName: 'SHIPGYER', lgdCode: '260928', circle: '', block: 'Chungthang', postOffice: '', pincode: '', policeStation: '', gramPanchayat: ''),
    ApgLocationEntry(state: 'Sikkim', district: 'Mangan', districtCode: '226', cluster: 'Chungthang', subDistrictCode: '1547', villageName: 'SHIP', lgdCode: '', circle: '', block: 'Chungthang', postOffice: '', pincode: '', policeStation: '', gramPanchayat: ''),
    ApgLocationEntry(state: 'Sikkim', district: 'Mangan', districtCode: '226', cluster: 'Chungthang', subDistrictCode: '1547', villageName: 'GYER', lgdCode: '', circle: '', block: 'Chungthang', postOffice: '', pincode: '', policeStation: '', gramPanchayat: ''),
    ApgLocationEntry(state: 'Sikkim', district: 'Mangan', districtCode: '226', cluster: 'Chungthang', subDistrictCode: '1547', villageName: 'LOWER SHIP', lgdCode: '', circle: '', block: 'Chungthang', postOffice: '', pincode: '', policeStation: '', gramPanchayat: ''),
    ApgLocationEntry(state: 'Sikkim', district: 'Mangan', districtCode: '226', cluster: 'Chungthang', subDistrictCode: '1547', villageName: 'MAROKCHU', lgdCode: '', circle: '', block: 'Chungthang', postOffice: 'Shipgyer', pincode: '737120', policeStation: 'CHUNGTHANG', gramPanchayat: 'Shipgyer'),
    ApgLocationEntry(state: 'Sikkim', district: 'Mangan', districtCode: '226', cluster: 'Chungthang', subDistrictCode: '1547', villageName: 'RAMON', lgdCode: '', circle: '', block: 'Chungthang', postOffice: 'Shipgyer', pincode: '737120', policeStation: 'CHUNGTHANG', gramPanchayat: 'Shipgyer'),

    // ── SIKKIM · SORENG · SORENG / RUMBUK / OKHREY (rows 99–108) ────────────
    ApgLocationEntry(state: 'Sikkim', district: 'Soreng', districtCode: '742', cluster: 'Soreng', subDistrictCode: '1550', villageName: 'UPPER RIBDI', lgdCode: '261083', circle: '', block: 'okhrey', postOffice: 'Ribdi', pincode: '737121', policeStation: 'Ribdi', gramPanchayat: 'Ribdi'),
    ApgLocationEntry(state: 'Sikkim', district: 'Soreng', districtCode: '742', cluster: 'Soreng', subDistrictCode: '1550', villageName: 'UPPER BHARENG', lgdCode: '261082', circle: '', block: 'Bhareng', postOffice: 'Okhrey', pincode: '737121', policeStation: 'Okhrey', gramPanchayat: 'Ribdi'),
    ApgLocationEntry(state: 'Sikkim', district: 'Soreng', districtCode: '742', cluster: 'Rumbuk', subDistrictCode: '1550', villageName: 'UPPER RUMBUK', lgdCode: '261081', circle: '', block: 'Rumbuk', postOffice: 'Okhrey', pincode: '737121', policeStation: 'Sombari', gramPanchayat: 'Rumbuk'),
    ApgLocationEntry(state: 'Sikkim', district: 'Soreng', districtCode: '742', cluster: 'Rumbuk', subDistrictCode: '1550', villageName: 'TAREYBHIR', lgdCode: '', circle: '', block: 'Rumbuk', postOffice: 'Sombari', pincode: '737121', policeStation: 'Sombari', gramPanchayat: 'Rumbuk'),
    ApgLocationEntry(state: 'Sikkim', district: 'Soreng', districtCode: '742', cluster: 'Okhrey', subDistrictCode: '1550', villageName: 'SAPRENAGI', lgdCode: '', circle: '', block: 'Tikpur', postOffice: 'Tikpur', pincode: '737121', policeStation: 'Sombari', gramPanchayat: 'Tikpur'),
    ApgLocationEntry(state: 'Sikkim', district: 'Soreng', districtCode: '742', cluster: 'Okhrey', subDistrictCode: '1550', villageName: 'UPPER OKHREY', lgdCode: '261084', circle: '', block: 'okhrey', postOffice: 'okhrey', pincode: '737121', policeStation: 'Ribdi', gramPanchayat: 'okhrey'),
    ApgLocationEntry(state: 'Sikkim', district: 'Soreng', districtCode: '742', cluster: 'Soreng', subDistrictCode: '1550', villageName: 'MIDDLE OKHREY', lgdCode: '261084', circle: '', block: 'okhrey', postOffice: 'okhrey', pincode: '737121', policeStation: 'Ribdi', gramPanchayat: 'okhrey'),
    ApgLocationEntry(state: 'Sikkim', district: 'Soreng', districtCode: '742', cluster: 'Okhrey', subDistrictCode: '1550', villageName: 'LATTEYTAAR', lgdCode: '', circle: '', block: 'okhrey', postOffice: 'okhrey', pincode: '737121', policeStation: 'okhrey', gramPanchayat: 'okhrey'),
    ApgLocationEntry(state: 'Sikkim', district: 'Soreng', districtCode: '742', cluster: 'Okhrey', subDistrictCode: '1550', villageName: 'CHANGBAGOAN', lgdCode: '', circle: '', block: 'okhrey', postOffice: 'okhrey', pincode: '737121', policeStation: 'Ribdi', gramPanchayat: 'okhrey'),
    ApgLocationEntry(state: 'Sikkim', district: 'Soreng', districtCode: '742', cluster: 'Soreng', subDistrictCode: '1550', villageName: 'KHOPIKHARKA', lgdCode: '', circle: '', block: 'Ribdi', postOffice: 'okhrey', pincode: '737121', policeStation: 'Ribdi', gramPanchayat: 'Ribdi'),
  ];

  static List<String> districtsForState(String state) {
    final lowerS = state.trim().toLowerCase();
    final set = <String>{};
    for (final e in entries) {
      if (e.state.toLowerCase() == lowerS) set.add(e.district);
    }
    return set.toList()..sort();
  }

  static List<String> blocksForDistrict(String state, String district) {
    final lowerS = state.trim().toLowerCase();
    final lowerD = district.trim().toLowerCase();
    final set = <String>{};
    for (final e in entries) {
      if (e.state.toLowerCase() == lowerS &&
          e.district.toLowerCase() == lowerD) {
        if (e.block.isNotEmpty) set.add(e.block);
        if (e.cluster.isNotEmpty) set.add(e.cluster);
      }
    }
    return set.toList()..sort();
  }

  static List<VillageRecord> villagesForBlock(
    String state,
    String district,
    String blockOrCluster,
  ) {
    final lowerS = state.trim().toLowerCase();
    final lowerD = district.trim().toLowerCase();
    final lowerB = blockOrCluster.trim().toLowerCase();
    final seen = <String>{};
    final result = <VillageRecord>[];
    for (final e in entries) {
      if (e.state.toLowerCase() == lowerS &&
          e.district.toLowerCase() == lowerD &&
          (e.block.toLowerCase() == lowerB ||
              e.cluster.toLowerCase() == lowerB)) {
        if (seen.add(e.villageName.toLowerCase())) {
          result.add(e.toVillageRecord());
        }
      }
    }
    return result;
  }

  static List<LgdResolvedLocation> search(String rawQuery, {String? hintState}) {
    final q = rawQuery.trim().toLowerCase();
    if (q.isEmpty) return [];
    final results = <LgdResolvedLocation>[];
    final seen = <String>{};
    for (final e in entries) {
      if (hintState != null &&
          hintState.isNotEmpty &&
          e.state.toLowerCase() != hintState.trim().toLowerCase()) {
        // Still allow matching if no hint match, or include all
      }
      final matches =
          e.villageName.toLowerCase().contains(q) ||
          (e.lgdCode.isNotEmpty && e.lgdCode.toLowerCase().contains(q)) ||
          e.cluster.toLowerCase().contains(q) ||
          e.block.toLowerCase().contains(q);
      if (matches) {
        final key = '${e.state}::${e.district}::${e.block}::${e.villageName}';
        if (seen.add(key)) {
          results.add(
            LgdResolvedLocation(
              state: e.state,
              district: e.district,
              cityOrBlock: e.cluster.isNotEmpty ? e.cluster : e.block,
              villageName: e.villageName,
              lgdCode: e.lgdCode,
              villageRecord: e.toVillageRecord(),
            ),
          );
        }
      }
    }
    return results;
  }
}
