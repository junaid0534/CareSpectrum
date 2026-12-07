import 'package:flutter/foundation.dart';
import '../models/doctor.dart';
import 'mock_data.dart';
import 'supabase_service.dart';

class PortalRegistry extends ChangeNotifier {
  PortalRegistry._();
  static final PortalRegistry instance = PortalRegistry._();

  bool isSyncingDoctors = false;
  String? lastDoctorSyncError;
  Map<String, dynamic>? currentDoctor;

  List<Doctor> verifiedDoctors = [];
  bool isLoadingVerifiedDoctors = false;
  bool hasLoadedVerifiedDoctors = false;

  /// Loads active verified doctors from Supabase for patient discovery, falling back to mock data if unavailable.
  Future<void> loadVerifiedDoctors({bool forceRefresh = false}) async {
    if (isLoadingVerifiedDoctors) return;
    if (hasLoadedVerifiedDoctors && !forceRefresh) return;
    isLoadingVerifiedDoctors = true;
    notifyListeners();
    try {
      if (SupabaseService.instance.isReady) {
        final remote = await SupabaseService.instance.fetchVerifiedDoctors();
        verifiedDoctors = remote;
      } else {
        verifiedDoctors = List<Doctor>.from(MockData.doctors);
      }
      hasLoadedVerifiedDoctors = true;
    } catch (e) {
      debugPrint('Supabase fetch verified doctors error: $e');
      if (verifiedDoctors.isEmpty) {
        verifiedDoctors = List<Doctor>.from(MockData.doctors);
      }
    } finally {
      isLoadingVerifiedDoctors = false;
      notifyListeners();
    }
  }

  Map<String, dynamic> get activeDoctor =>
      currentDoctor ??
      doctors.firstWhere(
        (d) => (d['email'] as String?)?.toLowerCase() == 'dr.salman@carespectrum.com',
        orElse: () => doctors.first,
      );

  void setActiveDoctor(Map<String, dynamic> doc) {
    currentDoctor = doc;
    notifyListeners();
  }

  Future<void> loadCurrentDoctorProfile({String? email}) async {
    if (!SupabaseService.instance.isReady) return;
    try {
      final remote =
          await SupabaseService.instance.fetchDoctorVerification(email: email);
      if (remote != null) {
        final hydrated = upsertDoctorFromSupabase(remote);
        currentDoctor = hydrated;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Supabase load active doctor error: $e');
    }
  }

  Future<void> toggleActiveDoctorOnline(bool isOnline) async {
    final doc = activeDoctor;
    doc['active'] = isOnline;
    notifyListeners();

    if (SupabaseService.instance.isReady &&
        (doc['email'] as String?)?.toLowerCase() !=
            'dr.salman@carespectrum.com') {
      try {
        await SupabaseService.instance.updateDoctorStatus(
          pmdcNumber: doc['pmdc'] as String,
          status: (doc['status'] as String?) ?? 'Verified',
          isActive: isOnline,
        );
      } catch (e) {
        debugPrint('Supabase online toggle error: $e');
      }
    }
  }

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
      'email': 'dr.salman@carespectrum.com',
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

  Future<bool> approveDoctor(Map<String, dynamic> doc) async {
    doc['status'] = 'Verified';
    doc['active'] = true;
    notifyListeners();

    if (SupabaseService.instance.isReady) {
      try {
        await SupabaseService.instance.updateDoctorStatus(
          pmdcNumber: doc['pmdc'] as String,
          status: 'Verified',
          isActive: true,
        );
        return true;
      } catch (e) {
        debugPrint('Supabase doctor approve error: $e');
        return false;
      }
    }
    return true;
  }

  Future<bool> rejectDoctor(Map<String, dynamic> doc) async {
    doctors.remove(doc);
    notifyListeners();

    if (SupabaseService.instance.isReady) {
      try {
        await SupabaseService.instance.deleteDoctorByPmdc(
          doc['pmdc'] as String,
        );
        return true;
      } catch (e) {
        debugPrint('Supabase doctor reject error: $e');
        return false;
      }
    }
    return true;
  }

  Future<void> syncDoctorsFromSupabase() async {
    if (!SupabaseService.instance.isReady || isSyncingDoctors) return;
    isSyncingDoctors = true;
    lastDoctorSyncError = null;
    notifyListeners();

    try {
      final rows = await SupabaseService.instance.fetchAllDoctorsWithDocs();
      for (final row in rows) {
        upsertDoctorFromSupabase(row);
      }
    } catch (e) {
      lastDoctorSyncError = e.toString();
      debugPrint('Supabase fetch doctors error: $e');
    } finally {
      isSyncingDoctors = false;
      notifyListeners();
    }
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

  /// Checks whether an entered email belongs to a doctor in the registry.
  Map<String, dynamic>? findDoctorByEmail(String email) {
    final normalized = email.trim().toLowerCase();
    for (final d in doctors) {
      final docEmail = (d['email'] as String?)?.toLowerCase();
      if (docEmail != null && docEmail == normalized) {
        return d;
      }
    }
    return null;
  }

  /// Hydrates local registry with a doctor + single-row document record from Supabase.
  Map<String, dynamic> upsertDoctorFromSupabase(Map<String, dynamic> remote) {
    final email = (remote['email'] as String? ?? '').trim().toLowerCase();
    final pmdc = (remote['pmdc_number'] as String? ?? '').trim();
    final expYears = remote['experience_years'] ?? 5;
    final fee = remote['consultation_fee_pkr'] ?? 3000;

    final rawDocs = remote['doctor_documents'];
    Map<String, dynamic>? docRow;
    if (rawDocs is Map<String, dynamic>) {
      docRow = rawDocs;
    } else if (rawDocs is List && rawDocs.isNotEmpty && rawDocs.first is Map) {
      docRow = Map<String, dynamic>.from(rawDocs.first as Map);
    }

    final List<Map<String, dynamic>> formattedDocs = [];
    if (docRow != null) {
      if (docRow['pmdc_license_file'] != null) {
        formattedDocs.add({
          'title': 'PMDC / PMC License',
          'file': docRow['pmdc_license_file'].toString(),
          'ref': pmdc,
          'detail': 'PMDC Registration Certificate',
          if (docRow['pmdc_license_path'] != null)
            'storage_path': docRow['pmdc_license_path'].toString(),
        });
      }
      if (docRow['degree_certificate_file'] != null) {
        formattedDocs.add({
          'title': 'Degree / FCPS Certificate',
          'file': docRow['degree_certificate_file'].toString(),
          'ref': pmdc,
          'detail': 'Medical Degree / Fellowship',
          if (docRow['degree_certificate_path'] != null)
            'storage_path': docRow['degree_certificate_path'].toString(),
        });
      }
      if (docRow['cnic_document_file'] != null) {
        formattedDocs.add({
          'title': 'CNIC (Front & Back)',
          'file': docRow['cnic_document_file'].toString(),
          'ref': pmdc,
          'detail': 'National Identity Scan',
          if (docRow['cnic_document_path'] != null)
            'storage_path': docRow['cnic_document_path'].toString(),
        });
      }
    }

    final existing = findDoctorByEmail(email);
    if (existing != null) {
      if (remote['id'] != null) existing['id'] = remote['id'].toString();
      if (remote['schedule_config'] != null) {
        existing['schedule_config'] = remote['schedule_config'];
      }
      existing['name'] = (remote['full_name'] as String?) ?? existing['name'];
      existing['specialty'] =
          (remote['specialty'] as String?) ?? existing['specialty'];
      existing['qualification'] =
          (remote['qualification'] as String?) ?? existing['qualification'];
      existing['experience'] = '$expYears Years';
      if (pmdc.isNotEmpty) existing['pmdc'] = pmdc;
      existing['hospital'] =
          (remote['primary_hospital_name'] as String?) ?? existing['hospital'];
      existing['fee'] = 'Rs $fee';
      existing['status'] = (remote['status'] as String?) ?? existing['status'];
      existing['active'] = remote['is_active'] == true;
      if (formattedDocs.isNotEmpty) existing['documents'] = formattedDocs;
      notifyListeners();
      return existing;
    }

    final created = <String, dynamic>{
      if (remote['id'] != null) 'id': remote['id'].toString(),
      if (remote['schedule_config'] != null)
        'schedule_config': remote['schedule_config'],
      'name': (remote['full_name'] as String?) ?? 'Doctor',
      'email': email,
      'specialty': (remote['specialty'] as String?) ?? 'General Surgery',
      'qualification': (remote['qualification'] as String?) ?? 'MBBS, FCPS',
      'experience': '$expYears Years',
      'pmdc': pmdc.isNotEmpty ? pmdc : '—',
      'licenseIssued': 'Submitted',
      'licenseExpiry': 'Under Review',
      'hospital': (remote['primary_hospital_name'] as String?) ?? '—',
      'fee': 'Rs $fee',
      'status': (remote['status'] as String?) ?? 'Pending',
      'active': remote['is_active'] == true,
      'documents': formattedDocs,
    };
    doctors.insert(0, created);
    notifyListeners();
    return created;
  }

  void submitDoctorVerification({
    required String fullName,
    required String email,
    required String specialty,
    required String qualification,
    required int experienceYears,
    required String pmdcNumber,
    required String primaryHospitalName,
    required int consultationFeePkr,
    required List<Map<String, String>> documents,
  }) {
    final normalizedEmail = email.trim().toLowerCase();
    final formattedDocs = documents
        .map((d) => {
              'title': d['title'] ?? 'Document',
              'file': d['file_name'] ?? 'document.pdf',
              'ref': d['reference_number'] ?? pmdcNumber.trim(),
              'detail': d['description'] ?? 'Uploaded by doctor',
              if (d['storage_path'] != null) 'storage_path': d['storage_path']!,
            })
        .toList();

    final existing = findDoctorByEmail(normalizedEmail);
    if (existing != null) {
      existing['name'] = fullName.trim();
      existing['specialty'] = specialty.trim();
      existing['qualification'] = qualification.trim();
      existing['experience'] = '$experienceYears Years';
      existing['pmdc'] = pmdcNumber.trim();
      existing['hospital'] = primaryHospitalName.trim();
      existing['fee'] = 'Rs $consultationFeePkr';
      existing['status'] = 'Pending';
      existing['active'] = false;
      existing['documents'] = formattedDocs;
    } else {
      doctors.insert(0, {
        'name': fullName.trim(),
        'email': normalizedEmail,
        'specialty': specialty.trim(),
        'qualification': qualification.trim(),
        'experience': '$experienceYears Years',
        'pmdc': pmdcNumber.trim(),
        'licenseIssued': 'Submitted Today',
        'licenseExpiry': 'Pending Verification',
        'hospital': primaryHospitalName.trim(),
        'fee': 'Rs $consultationFeePkr',
        'status': 'Pending',
        'active': false,
        'documents': formattedDocs,
      });
    }
    notifyListeners();

    if (SupabaseService.instance.isReady) {
      SupabaseService.instance
          .submitDoctorVerification(
            fullName: fullName,
            email: normalizedEmail,
            specialty: specialty,
            qualification: qualification,
            experienceYears: experienceYears,
            pmdcNumber: pmdcNumber,
            primaryHospitalName: primaryHospitalName,
            consultationFeePkr: consultationFeePkr,
            documents: documents,
          )
          .catchError((e) => debugPrint('Supabase doctor submit error: $e'));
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
