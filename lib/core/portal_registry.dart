import 'package:flutter/foundation.dart';
import 'supabase_service.dart';

class PortalRegistry extends ChangeNotifier {
  PortalRegistry._();
  static final PortalRegistry instance = PortalRegistry._();

  final List<Map<String, dynamic>> hospitals = [
    {
      'id': 'HOSP-01',
      'name': 'Shifa International',
      'city': 'Islamabad',
      'doctors': 48,
      'ots': '6 OTs',
      'plan': 'Enterprise',
      'status': 'Active',
      'sponsoredBy': 'Dr. Salman Haider',
      'adminEmail': 'shifa.admin@carespectrum.com',
      'adminPassword': 'shifa123',
      'regNo': 'IHRA-2026-1042',
    },
    {
      'id': 'HOSP-02',
      'name': 'Aga Khan Hospital',
      'city': 'Karachi',
      'doctors': 62,
      'ots': '8 OTs',
      'plan': 'Enterprise',
      'status': 'Active',
      'sponsoredBy': 'Dr. Ayesha Tariq',
      'adminEmail': 'akuh.admin@carespectrum.com',
      'adminPassword': 'akuh123',
      'regNo': 'SHCC-2026-8821',
    },
    {
      'id': 'HOSP-03',
      'name': 'Maroof Medical Center',
      'city': 'Islamabad',
      'doctors': 18,
      'ots': '3 OTs',
      'plan': 'Standard',
      'status': 'Pending',
      'sponsoredBy': 'Dr. Salman Haider',
      'adminEmail': 'maroof.admin@carespectrum.com',
      'adminPassword': 'maroof123',
      'regNo': 'IHRA-2026-3391',
    },
    {
      'id': 'HOSP-04',
      'name': 'Hameed Latif Hospital',
      'city': 'Lahore',
      'doctors': 24,
      'ots': '4 OTs',
      'plan': 'Standard',
      'status': 'Pending',
      'sponsoredBy': 'Dr. Ayesha Tariq',
      'adminEmail': 'hameed.admin@carespectrum.com',
      'adminPassword': 'hameed123',
      'regNo': 'PHC-2026-5410',
    },
    {
      'id': 'HOSP-05',
      'name': 'Quaid-e-Azam Intl',
      'city': 'Rawalpindi',
      'doctors': 32,
      'ots': '5 OTs',
      'plan': 'Enterprise',
      'status': 'Active',
      'sponsoredBy': 'Dr. Usman Raza',
      'adminEmail': 'qih.admin@carespectrum.com',
      'adminPassword': 'qih123',
      'regNo': 'PHC-2026-2190',
    },
  ];

  final List<Map<String, dynamic>> doctors = [
    {
      'name': 'Dr. Hamza Qureshi',
      'specialty': 'Orthopedic Surgeon',
      'qualification': 'MBBS, FCPS (Ortho)',
      'experience': '9 Years',
      'pmdc': 'PMDC-84920-P',
      'licenseIssued': '14 Mar 2022',
      'licenseExpiry': '14 Mar 2027',
      'hospital': 'Shifa Intl',
      'fee': 'Rs 3,000',
      'status': 'Pending',
      'active': false,
      'documents': [
        {
          'title': 'PMDC Medical License',
          'file': 'pmdc_license_hamza.pdf',
          'ref': 'LIC-84920-PK',
          'detail': 'Valid Full Registration • General & Orthopedic Surgery',
        },
        {
          'title': 'FCPS Specialty Certificate',
          'file': 'fcps_orthopedic_cert.pdf',
          'ref': 'CPSP-2019-4418',
          'detail': 'College of Physicians & Surgeons Pakistan',
        },
        {
          'title': 'CNIC Identity Scan',
          'file': 'cnic_verified_scan.jpg',
          'ref': '61101-XXXXXXX-1',
          'detail': 'Front & Back Uploaded',
        },
      ],
    },
    {
      'name': 'Dr. Sana Malik',
      'specialty': 'Dermatologist',
      'qualification': 'MBBS, MCPS, FCPS (Derm)',
      'experience': '7 Years',
      'pmdc': 'PMDC-77312-S',
      'licenseIssued': '02 Aug 2023',
      'licenseExpiry': '02 Aug 2028',
      'hospital': 'Maroof Medical',
      'fee': 'Rs 2,500',
      'status': 'Pending',
      'active': false,
      'documents': [
        {
          'title': 'PMDC Medical License',
          'file': 'pmdc_sana_malik.pdf',
          'ref': 'LIC-77312-PK',
          'detail': 'Valid Specialist Registration • Dermatology',
        },
        {
          'title': 'FCPS Dermatology Degree',
          'file': 'fcps_derm_degree.pdf',
          'ref': 'CPSP-2021-1904',
          'detail': 'Verified Postgraduate Fellowship',
        },
      ],
    },
    {
      'name': 'Dr. Bilal Siddiqui',
      'specialty': 'Urologist',
      'qualification': 'MBBS, MS (Urology)',
      'experience': '11 Years',
      'pmdc': 'PMDC-91044-P',
      'licenseIssued': '19 Jan 2021',
      'licenseExpiry': '19 Jan 2026',
      'hospital': 'Aga Khan',
      'fee': 'Rs 2,800',
      'status': 'Pending',
      'active': false,
      'documents': [
        {
          'title': 'PMDC Medical License',
          'file': 'pmdc_bilal_siddiqui.pdf',
          'ref': 'LIC-91044-PK',
          'detail': 'Valid Specialist License • Urology',
        },
        {
          'title': 'MS Urology Certificate',
          'file': 'ms_urology_aku.pdf',
          'ref': 'AKU-2018-0921',
          'detail': 'Aga Khan University Postgraduate Board',
        },
      ],
    },
    {
      'name': 'Dr. Salman Haider',
      'specialty': 'Consultant Surgeon',
      'qualification': 'MBBS, FCPS, FACS',
      'experience': '14 Years',
      'pmdc': 'PMDC-51208-P',
      'licenseIssued': '10 Jun 2022',
      'licenseExpiry': '10 Jun 2027',
      'hospital': 'Shifa Intl',
      'fee': 'Rs 3,500',
      'status': 'Verified',
      'active': true,
      'documents': [
        {
          'title': 'PMDC Medical License',
          'file': 'pmdc_salman_haider.pdf',
          'ref': 'LIC-51208-PK',
          'detail': 'Active Surgical Specialist License',
        },
        {
          'title': 'FACS & FCPS Certificates',
          'file': 'facs_fcps_salman.pdf',
          'ref': 'CPSP-2014-8820',
          'detail': 'Fellowship in Laparoscopic Surgery',
        },
      ],
    },
    {
      'name': 'Dr. Ayesha Tariq',
      'specialty': 'Cardiologist',
      'qualification': 'MBBS, FCPS (Cardiology)',
      'experience': '10 Years',
      'pmdc': 'PMDC-60491-S',
      'licenseIssued': '05 May 2023',
      'licenseExpiry': '05 May 2028',
      'hospital': 'Aga Khan',
      'fee': 'Rs 3,000',
      'status': 'Verified',
      'active': true,
      'documents': [
        {
          'title': 'PMDC Medical License',
          'file': 'pmdc_ayesha_tariq.pdf',
          'ref': 'LIC-60491-PK',
          'detail': 'Active Cardiology Specialist License',
        },
      ],
    },
    {
      'name': 'Dr. Usman Raza',
      'specialty': 'Neurosurgeon',
      'qualification': 'MBBS, FCPS (Neuro)',
      'experience': '12 Years',
      'pmdc': 'PMDC-48122-P',
      'licenseIssued': '12 Nov 2021',
      'licenseExpiry': '12 Nov 2026',
      'hospital': 'Quaid-e-Azam',
      'fee': 'Rs 4,000',
      'status': 'Verified',
      'active': false,
      'documents': [
        {
          'title': 'PMDC Medical License',
          'file': 'pmdc_usman_raza.pdf',
          'ref': 'LIC-48122-PK',
          'detail': 'Neurosurgery Specialist Registration',
        },
      ],
    },
  ];

  void submitHospitalPartnership({
    required String hospitalName,
    required String city,
    required String otCount,
    required String sponsoredByDoctor,
    required String adminEmail,
    required String adminPassword,
  }) {
    final code = 'HOSP-0${hospitals.length + 1}';
    final regNo = 'REG-2026-${1000 + hospitals.length}';
    hospitals.insert(0, {
      'id': code,
      'name': hospitalName.trim(),
      'city': city.trim(),
      'doctors': 1,
      'ots': '${otCount.trim()} OTs',
      'plan': 'Standard',
      'status': 'Pending',
      'sponsoredBy': sponsoredByDoctor,
      'adminEmail': adminEmail.trim().toLowerCase(),
      'adminPassword': adminPassword,
      'regNo': regNo,
    });
    notifyListeners();

    if (SupabaseService.instance.isReady) {
      SupabaseService.instance
          .submitHospitalPartnership(
            code: code,
            name: hospitalName,
            city: city,
            otCount: int.tryParse(otCount.trim()) ?? 2,
            sponsoredByName: sponsoredByDoctor,
            adminEmail: adminEmail,
            regNo: regNo,
          )
          .catchError((e) => debugPrint('Supabase hospital insert error: $e'));
    }
  }

  void setHospitalStatus(Map<String, dynamic> hospital, String status) {
    hospital['status'] = status;
    notifyListeners();

    if (SupabaseService.instance.isReady) {
      SupabaseService.instance
          .updateHospitalStatus(
            adminEmail: hospital['adminEmail'] as String,
            status: status,
          )
          .catchError((e) => debugPrint('Supabase hospital status error: $e'));
    }
  }

  void removeHospital(Map<String, dynamic> hospital) {
    hospitals.remove(hospital);
    notifyListeners();
  }

  void approveDoctor(Map<String, dynamic> doc) {
    doc['status'] = 'Verified';
    doc['active'] = true;
    notifyListeners();

    if (SupabaseService.instance.isReady) {
      SupabaseService.instance
          .updateDoctorStatus(
            pmdcNumber: doc['pmdc'] as String,
            status: 'Verified',
            isActive: true,
          )
          .catchError((e) => debugPrint('Supabase doctor approve error: $e'));
    }
  }

  void rejectDoctor(Map<String, dynamic> doc) {
    doctors.remove(doc);
    notifyListeners();
  }

  void toggleDoctorActive(Map<String, dynamic> doc, bool active) {
    doc['active'] = active;
    notifyListeners();

    if (SupabaseService.instance.isReady) {
      SupabaseService.instance
          .updateDoctorStatus(
            pmdcNumber: doc['pmdc'] as String,
            status: doc['status'] as String,
            isActive: active,
          )
          .catchError((e) => debugPrint('Supabase doctor toggle error: $e'));
    }
  }

  /// Checks whether an entered email belongs to a doctor-created hospital admin login.
  Map<String, dynamic>? findHospitalByEmail(String email) {
    final normalized = email.trim().toLowerCase();
    for (final h in hospitals) {
      if ((h['adminEmail'] as String).toLowerCase() == normalized) {
        return h;
      }
    }
    return null;
  }

  void updateHospitalAdminCredentials({
    required Map<String, dynamic> hospital,
    required String newEmail,
    required String newPassword,
  }) {
    hospital['adminEmail'] = newEmail.trim().toLowerCase();
    hospital['adminPassword'] = newPassword;
    notifyListeners();
  }
}
