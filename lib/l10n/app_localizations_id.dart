// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Indonesian (`id`).
class AppLocalizationsId extends AppLocalizations {
  AppLocalizationsId([String locale = 'id']) : super(locale);

  @override
  String get attendanceAdministration => 'Keputusan izin, cuti, dan lembur';

  @override
  String get attendanceVerify => 'Verifikasi identitas';

  @override
  String get attendanceRecorded => 'Absensi berhasil dicatat';

  @override
  String get attendanceVerificationSucceeded => 'Verifikasi berhasil';

  @override
  String get attendanceVerificationExpired =>
      'Waktu verifikasi habis. Silakan verifikasi ulang.';

  @override
  String attendanceVerificationRemaining(int seconds) {
    return 'Berlaku selama $seconds detik lagi';
  }

  @override
  String get attendanceArrivalRecorded => 'Berhasil absen masuk';

  @override
  String get attendanceDepartureRecorded => 'Berhasil absen pulang';

  @override
  String get attendanceBreakStartRecorded => 'Berhasil mulai istirahat';

  @override
  String get attendanceBreakEndRecorded => 'Berhasil selesai istirahat';

  @override
  String get attendanceSwapRequestedBy => 'Diajukan oleh';

  @override
  String get attendanceSwapOwnerInitiative => 'Inisiatif Pemilik';

  @override
  String get attendanceSwapUnknownRequester => 'Pengaju tidak diketahui';

  @override
  String get attendanceOvertimeOverlap =>
      'Lembur ini mungkin mencakup kegiatan yang sudah disetujui. Tinjau sumber dan masukkan interval terpisah jika sesuai.';

  @override
  String get attendancePartialAbsent => 'Alfa sebagian';

  @override
  String get attendanceLegacyPolicy =>
      'Kebijakan absensi historis tidak tersedia';

  @override
  String get attendanceScheduledDays => 'Hari kerja terjadwal per karyawan';

  @override
  String get attendanceLeaveDays => 'Hari';

  @override
  String get attendanceApprovedRequests => 'pengajuan disetujui';

  @override
  String get attendanceSource => 'Sumber';

  @override
  String get attendanceSourceRevision => 'Revisi sumber';

  @override
  String get attendanceManualDuration => 'Durasi manual';

  @override
  String get attendanceManualIntervalLabel => 'Interval manual terpisah';

  @override
  String get attendancePrevious => 'Halaman sebelumnya';

  @override
  String get attendanceFindShift => 'Cari template shift';

  @override
  String get attendanceFindLeaveType => 'Cari jenis izin atau cuti';

  @override
  String get attendanceAllStates => 'Semua status pengajuan';

  @override
  String get attendanceFilterRequests =>
      'Saring pengajuan menurut tanggal pilihan';

  @override
  String get attendanceIntervalStart => 'Mulai lembur terpisah (JJ:mm)';

  @override
  String get attendanceIntervalEnd => 'Akhir lembur terpisah (JJ:mm)';

  @override
  String get attendanceReplaceWeek =>
      'Konfirmasi penyalinan satu minggu. Setiap baris menampilkan jadwal tujuan saat ini dan penggantinya, termasuk hari kosong.';

  @override
  String get attendancePaid => 'Dibayar';

  @override
  String get attendanceUnpaid => 'Tidak dibayar';

  @override
  String get attendanceManualInterval =>
      'Catat sesi absensi yang sudah selesai';

  @override
  String get attendanceCardUseAttendance =>
      'Scan kartu karyawan ini di layar Absensi.';

  @override
  String get attendanceTitle => 'Absensi';

  @override
  String get attendanceToday => 'Kehadiran Harian';

  @override
  String get attendanceFirstEvent => 'Kejadian awal';

  @override
  String get attendanceLastEvent => 'Kejadian terakhir';

  @override
  String get attendanceHistory => 'Riwayat dan Laporan Absensi';

  @override
  String get attendanceSettings => 'Pengaturan Absensi';

  @override
  String get attendanceMode => 'Mode kerja';

  @override
  String get attendanceSchedules => 'Jadwal Kerja';

  @override
  String get attendanceShifts => 'Shift Kerja';

  @override
  String get attendanceBreaks => 'Istirahat';

  @override
  String get attendanceLeaveRequests => 'Izin, Sakit & Cuti';

  @override
  String get attendanceOvertime => 'Lembur';

  @override
  String get attendanceMode_free => 'Bebas';

  @override
  String get attendanceMode_fixed => 'Jadwal tetap';

  @override
  String get attendanceMode_shift => 'Shift';

  @override
  String get attendanceArrive => 'Absen masuk';

  @override
  String get attendanceLeave => 'Absen pulang';

  @override
  String get attendanceBreakStart => 'Mulai istirahat';

  @override
  String get attendanceBreakEnd => 'Selesai istirahat';

  @override
  String get attendanceAsOwner => 'Absen sebagai Pemilik yang terhubung';

  @override
  String get attendanceCodeOrCard => 'Kode karyawan atau scan kartu';

  @override
  String get attendancePin => 'PIN absensi';

  @override
  String get attendanceCardPin => 'Wajibkan PIN setelah scan kartu';

  @override
  String get attendanceCardHelp =>
      'Kartu mengidentifikasi profil. PIN membuktikan akses absensi.';

  @override
  String get attendanceState_working => 'Sedang bekerja';

  @override
  String get attendanceState_resting => 'Sedang istirahat';

  @override
  String get attendanceState_closed => 'Sesi selesai';

  @override
  String get attendanceState_reversed => 'Sesi dibatalkan';

  @override
  String get attendanceStateLabel => 'Status sesi';

  @override
  String get attendanceShowActions => 'Tampilkan semua tindakan';

  @override
  String get attendanceEmployeeRequired =>
      'Aktifkan Manajemen Karyawan terlebih dahulu.';

  @override
  String get attendanceDisabled => 'Fitur ini belum aktif.';

  @override
  String get attendanceInvalidPolicy =>
      'Pilihan mode dan fitur belum memenuhi dependensi.';

  @override
  String get attendanceChanged =>
      'Data atau akses sudah berubah. Muat ulang dan coba lagi.';

  @override
  String get attendanceEmployeeIneligible =>
      'Karyawan tidak memenuhi syarat pada tanggal kerja tersebut.';

  @override
  String get attendanceFinishOpenSessions =>
      'Selesaikan sesi absensi aktif sebelum menonaktifkan fitur.';

  @override
  String get attendanceResolveRequests =>
      'Selesaikan permohonan yang terbuka sebelum menonaktifkan fitur.';

  @override
  String get attendanceCredentialInvalid =>
      'Kode, kartu, atau PIN tidak sesuai. Tunggu bila percobaan dibatasi.';

  @override
  String get attendancePinFormat =>
      'Gunakan PIN absensi yang terdiri dari 6–10 angka.';

  @override
  String get attendanceReasonRequired =>
      'Masukkan alasan dengan 1–500 karakter.';

  @override
  String get attendanceOwnerReview => 'Perlu tinjauan Pemilik';

  @override
  String get attendanceEventOrder =>
      'Urutan waktu absen tidak valid. Periksa jam atau minta koreksi Pemilik.';

  @override
  String get attendanceEventState =>
      'Tindakan tidak sesuai status saat ini. Selesaikan istirahat sebelum absen pulang.';

  @override
  String get attendanceSessionOverlap => 'Sesi absensi bertumpang tindih.';

  @override
  String get attendanceScheduleOverlap =>
      'Jadwal bertumpang tindih, termasuk lintas hari.';

  @override
  String get attendanceInvalidShift =>
      'Periksa nama, jam, dan kebijakan shift.';

  @override
  String get attendanceInvalidSchedule =>
      'Periksa periode, karyawan, dan shift yang dipilih.';

  @override
  String get attendanceInvalidTime =>
      'Tanggal atau jam tidak valid untuk tindakan ini.';

  @override
  String get attendanceInvalidLeave =>
      'Periksa jenis, rentang, dan bagian hari izin atau cuti.';

  @override
  String get attendanceLeaveOverlap =>
      'Izin atau cuti yang disetujui bertumpang tindih.';

  @override
  String get attendanceInvalidQuota =>
      'Kuota izin atau cuti tidak mencukupi atau tidak valid.';

  @override
  String get attendanceCashierOpen =>
      'Ada sesi kasir yang masih terbuka. Selesaikan di Pencatatan Kas.';

  @override
  String get attendanceCashierMissing =>
      'Profil Pemilik terhubung belum memiliki sesi absensi aktif.';

  @override
  String get attendanceCashierRequired =>
      'Wajib absen sebelum membuka sesi kasir';

  @override
  String get attendanceCashierWarning => 'Peringatkan bila belum absen';

  @override
  String get attendanceCashierShortcut =>
      'Pintasan absensi saat membuka sesi kasir';

  @override
  String get attendanceCashierOverride => 'Alasan pengecualian Pemilik';

  @override
  String get attendanceSharedRole =>
      'Akun bersama tidak mengidentifikasi karyawan. Pemeriksaan individual hanya berlaku untuk profil Pemilik yang terhubung.';

  @override
  String get attendanceFrom => 'Tanggal mulai';

  @override
  String get attendanceTo => 'Tanggal akhir';

  @override
  String get attendanceAllEmployees => 'Semua karyawan';

  @override
  String get attendanceChooseEmployee => 'Pilih karyawan';

  @override
  String get attendanceNoData => 'Belum ada data untuk pilihan ini.';

  @override
  String get attendanceMore => 'Muat berikutnya';

  @override
  String get attendanceManual => 'Input absensi manual';

  @override
  String get attendanceAction => 'Tindakan absensi';

  @override
  String get attendanceActualDate => 'Tanggal kejadian';

  @override
  String get attendanceActualTime => 'Jam kejadian';

  @override
  String get attendanceReason => 'Alasan';

  @override
  String get attendanceCorrectEvent => 'Pilih event yang dikoreksi';

  @override
  String get attendanceReverse => 'Batalkan sesi dengan alasan';

  @override
  String get attendanceMethod_pin => 'PIN absensi';

  @override
  String get attendanceMethod_card => 'Kartu absensi';

  @override
  String get attendanceMethod_ownerAccount => 'Akun Pemilik';

  @override
  String get attendanceMethod_manual => 'Manual oleh Pemilik';

  @override
  String get attendanceCredentials => 'PIN dan Kartu Absensi';

  @override
  String get attendanceCredentialSaved =>
      'Pengaturan absensi karyawan disimpan.';

  @override
  String get attendanceSavePin => 'Simpan PIN absensi';

  @override
  String get attendanceRevokePin => 'Cabut PIN absensi';

  @override
  String get attendanceRotateCard => 'Terbitkan kartu baru';

  @override
  String get attendanceRevokeCard => 'Cabut kartu';

  @override
  String get attendanceSaveCard => 'Ekspor kartu PDF';

  @override
  String get attendanceAssignment => 'Pola, tambahan atau pengecualian';

  @override
  String get attendanceAssign_pattern => 'Pola mingguan';

  @override
  String get attendanceAssign_extra => 'Shift tambahan';

  @override
  String get attendanceAssign_override => 'Override satu tanggal';

  @override
  String get attendanceAssign_holiday => 'Libur';

  @override
  String get attendanceNewShift => 'Tambah template shift';

  @override
  String get attendanceShiftName => 'Nama shift';

  @override
  String get attendanceRetireAssignment => 'Hentikan jadwal';

  @override
  String get attendanceOvernight => 'Jam akhir berada pada hari berikutnya.';

  @override
  String get attendanceBreak_none => 'Tanpa pengurangan';

  @override
  String get attendanceBreak_fixed => 'Durasi tetap';

  @override
  String get attendanceBreak_actual => 'Catat istirahat aktual';

  @override
  String get attendanceBreakMinutes => 'Durasi istirahat (menit)';

  @override
  String get attendanceLateGrace => 'Toleransi terlambat (menit)';

  @override
  String get attendanceEarlyGrace => 'Toleransi pulang awal (menit)';

  @override
  String get attendanceWeek => 'Lihat tujuh hari';

  @override
  String get attendanceCopyWeek => 'Salin minggu sumber';

  @override
  String get attendanceSwap => 'Setujui tukar shift';

  @override
  String get attendancePresence => 'Durasi hadir';

  @override
  String get attendancePresent => 'Hadir';

  @override
  String get attendanceNotYet => 'Belum hadir';

  @override
  String get attendanceAbsent => 'Alfa';

  @override
  String get attendanceIncomplete => 'Absensi belum lengkap';

  @override
  String get attendanceOutsideSchedule => 'Di luar jadwal';

  @override
  String get attendanceLate => 'Terlambat';

  @override
  String get attendanceEarly => 'Pulang lebih awal';

  @override
  String get attendanceNet => 'Durasi kerja bersih';

  @override
  String get attendanceOvertimeApproved => 'Lembur disetujui';

  @override
  String get attendanceOvertimeCandidate => 'Kandidat lembur';

  @override
  String get attendanceReviewLabel => 'Catatan tinjauan';

  @override
  String get attendanceTotal => 'Total sesi efektif';

  @override
  String get attendanceMinutes => 'Durasi (menit)';

  @override
  String get attendanceUseSession => 'Gunakan sesi absensi';

  @override
  String get attendanceRequest => 'Simpan permohonan';

  @override
  String get attendanceLeavePortion => 'Bagian hari';

  @override
  String get attendancePortion_full => 'Sehari penuh';

  @override
  String get attendancePortion_morning => 'Paruh awal';

  @override
  String get attendancePortion_afternoon => 'Paruh akhir';

  @override
  String get attendanceLeaveType => 'Jenis izin atau cuti';

  @override
  String get attendanceLeavePolicy => 'Jenis dan kuota';

  @override
  String get attendanceLeavePaid => 'Metadata dibayar';

  @override
  String get attendanceQuota => 'Kuota izin atau cuti';

  @override
  String get attendanceSaveType => 'Simpan jenis izin atau cuti';

  @override
  String get attendanceYear => 'Tahun kuota';

  @override
  String get attendanceHalfDays => 'Kuota satuan setengah hari';

  @override
  String get attendanceCategory_permission => 'Izin';

  @override
  String get attendanceCategory_sick => 'Sakit';

  @override
  String get attendanceCategory_leave => 'Cuti';

  @override
  String get attendanceCategory_fieldWork => 'Dinas luar';

  @override
  String get attendanceCategory_holiday => 'Libur';

  @override
  String get attendanceDecision_draft => 'Draf';

  @override
  String get attendanceDecision_pending => 'Menunggu persetujuan';

  @override
  String get attendanceDecision_approved => 'Disetujui';

  @override
  String get attendanceDecision_rejected => 'Ditolak';

  @override
  String get attendanceDecision_cancelled => 'Dibatalkan';

  @override
  String get backupAttendanceHistoryInvalid =>
      'Riwayat absensi dalam cadangan tidak konsisten.';

  @override
  String get employeeManagement => 'Manajemen Karyawan';

  @override
  String get employeeSettingsHelp =>
      'Aktifkan daftar karyawan di Pengelolaan. Profil dan riwayat tetap tersimpan saat fitur dimatikan.';

  @override
  String get employeeActive => 'Aktif';

  @override
  String get employeeInactive => 'Nonaktif';

  @override
  String get employeeEnded => 'Berakhir kerja';

  @override
  String get employeeArchived => 'Arsip';

  @override
  String get employeeAll => 'Semua status';

  @override
  String get employeePermanent => 'Tetap';

  @override
  String get employeeContract => 'Kontrak';

  @override
  String get employeeDaily => 'Harian';

  @override
  String get employeePartTime => 'Paruh waktu';

  @override
  String get employeeAllTypes => 'Semua tipe';

  @override
  String get employeeSearch => 'Cari nama, kode, atau jabatan';

  @override
  String get employeeJobFilter => 'Filter jabatan';

  @override
  String get employeeAdd => 'Tambah karyawan';

  @override
  String get employeeRefresh => 'Muat ulang';

  @override
  String get employeeEmpty => 'Tidak ada karyawan yang cocok.';

  @override
  String get employeeMore => 'Muat lagi';

  @override
  String get employeeOwnerLinked => 'Terhubung ke akun Pemilik';

  @override
  String get employeeEdit => 'Ubah profil';

  @override
  String get employeeName => 'Nama karyawan';

  @override
  String get employeeOptionalDetails => 'Detail opsional';

  @override
  String get employeeCodeOptional => 'Kode (kosongkan untuk kode otomatis)';

  @override
  String get employeeCode => 'Kode karyawan';

  @override
  String get employeeStartDate => 'Tanggal mulai bekerja';

  @override
  String get employeeEndDate => 'Tanggal mulai berstatus berakhir kerja';

  @override
  String get employeeProfileEffectiveDate => 'Tanggal efektif perubahan profil';

  @override
  String get employeeDateDefaultToday => 'Hari ini di toko';

  @override
  String get employeeHistoryStartCorrection => 'Tanggal mulai kerja dikoreksi';

  @override
  String get employeeDateCorrectionHelp =>
      'Koreksi tanggal memperbarui periode kerja. Revisi sebelumnya tetap terlihat di Riwayat Kepegawaian.';

  @override
  String get employeeCorrectionOwnDate =>
      'Kosongkan tanggal efektif perubahan profil jika hanya mengoreksi tanggal mulai bekerja.';

  @override
  String get employeePhone => 'Nomor telepon';

  @override
  String get employeeJob => 'Jabatan';

  @override
  String get employeeJobExamples => 'Contoh: Kasir, Gudang, Administrasi';

  @override
  String get employeeWorkType => 'Tipe kerja';

  @override
  String get employeeUnspecified => 'Belum ditentukan';

  @override
  String get employeeNotes => 'Catatan administratif';

  @override
  String get employeeDateCorrectionReason =>
      'Alasan koreksi tanggal kerja atau perubahan bertanggal lampau';

  @override
  String get employeeSaved => 'Perubahan karyawan tersimpan.';

  @override
  String get employeeSaving => 'Menyimpan…';

  @override
  String get employeeDetail => 'Detail Karyawan';

  @override
  String get employeeUnarchive => 'Pulihkan dari arsip';

  @override
  String get employeeDeactivate => 'Jadikan nonaktif';

  @override
  String get employeeReactivate => 'Aktifkan kembali';

  @override
  String get employeeEnd => 'Catat berakhir kerja';

  @override
  String get employeeCorrectEnd => 'Koreksi tanggal berakhir kerja';

  @override
  String get employeeArchive => 'Arsipkan';

  @override
  String get employeeRehire => 'Pekerjakan kembali';

  @override
  String get employeeAccount => 'Hubungan akun pengguna';

  @override
  String get employeeNoAccount => 'Tanpa akun terhubung';

  @override
  String get employeeAccountHelp =>
      'Akun Pemilik dapat dihubungkan jika digunakan oleh satu orang. Akses Kasir dan Gudang bersama tidak dapat dihubungkan. Kelola akses aplikasi melalui Pengaturan toko dan Keamanan.';

  @override
  String get employeeLink => 'Hubungkan akun Pemilik';

  @override
  String get employeeUnlink => 'Lepas hubungan akun';

  @override
  String get employeeHistory => 'Riwayat Kepegawaian';

  @override
  String get employeeHistoryCreated => 'Profil dibuat';

  @override
  String get employeeHistoryStatus => 'Perubahan status atau periode';

  @override
  String get employeeHistoryArchive => 'Perubahan arsip';

  @override
  String get employeeEffectiveDate => 'Tanggal efektif';

  @override
  String get employeeRecordedAt => 'Dicatat (UTC)';

  @override
  String get employeeRecordedBy => 'Dicatat oleh';

  @override
  String get employeeReason => 'Alasan';

  @override
  String get employeeAccessWarning =>
      'Profil ini terhubung ke akun Pemilik yang masih berakses. Tindakan ini mengakhiri hubungan profil. Akses dan kredensial Pemilik tetap berlaku.';

  @override
  String get employeeDrawerWarning =>
      'Ada sesi laci kas toko yang terbuka. Tinjau melalui Riwayat Kas dan selesaikan melalui prosedur kasir.';

  @override
  String get employeeKeepOwnerAccess =>
      'Pertahankan akses Pemilik dan akhiri hubungan profil';

  @override
  String get employeeDisabled =>
      'Manajemen Karyawan sedang nonaktif. Aktifkan melalui Pengaturan toko.';

  @override
  String get employeeNameInvalid =>
      'Masukkan nama karyawan yang terdiri dari 1–120 karakter.';

  @override
  String get employeeChanged =>
      'Data karyawan berubah. Buka kembali profil sebelum mencoba lagi.';

  @override
  String get employeeDateInvalid =>
      'Masukkan tanggal kalender yang sah dan periksa urutan periode kerja. Gunakan format YYYY-MM-DD hingga tanggal hari ini.';

  @override
  String get employeeLifecycleInvalid =>
      'Perubahan status tidak tersedia untuk kondisi profil ini.';

  @override
  String get employeeConfirmAccess =>
      'Konfirmasikan keputusan atas hubungan akun Pemilik sebelum menyimpan.';

  @override
  String get employeeLinkIneligible =>
      'Hubungkan akun hanya ke profil karyawan aktif.';

  @override
  String get employeeOwnerAlreadyLinked =>
      'Akun Pemilik sudah terhubung ke profil lain. Lepaskan hubungan lama terlebih dahulu.';

  @override
  String get employeeEffectiveOrder =>
      'Tanggal efektif mendahului perubahan terakhir. Periksa Riwayat Kepegawaian.';

  @override
  String get employeeMissing => 'Profil karyawan tidak ditemukan.';

  @override
  String get employeeCodeInvalid =>
      'Gunakan 1–32 huruf A–Z, angka, garis bawah, atau tanda hubung untuk kode.';

  @override
  String get employeeCodeDuplicate =>
      'Kode telah digunakan oleh karyawan lain atau tercatat pada riwayatnya.';

  @override
  String get employeePhoneInvalid =>
      'Masukkan nomor telepon yang sah atau kosongkan kolom.';

  @override
  String get employeeDetailsInvalid =>
      'Batas jabatan 80 karakter dan catatan 1.000 karakter.';

  @override
  String get employeeReasonInvalid =>
      'Masukkan alasan yang jelas, maksimal 500 karakter.';

  @override
  String get backupEmployeeHistoryInvalid =>
      'Riwayat karyawan dalam cadangan tidak konsisten.';

  @override
  String get investorTitle => 'Investor & Kemitraan';

  @override
  String get investorStart => 'Tanggal awal periode';

  @override
  String get investorEnd => 'Tanggal akhir periode';

  @override
  String get investorState_determined => 'Ditetapkan';

  @override
  String get investorState_partial => 'Dibayar sebagian';

  @override
  String get investorState_paid => 'Lunas';

  @override
  String get investorState_reversed => 'Dibalik';

  @override
  String get investorSettings => 'Pengaturan Investor & Kemitraan';

  @override
  String get investorUnavailable =>
      'Investor & Kemitraan memerlukan aktivasi Keuangan dan opsi toko yang sesuai.';

  @override
  String get investorHistoricalUnsupported =>
      'Gunakan kesepakatan terdokumentasi untuk periode yang berakhir sebelum tanggal arsip atau perubahan peran tercatat. Periksa versi kesepakatan dan tanggalnya sebelum melanjutkan.';

  @override
  String get investorHistoricalConfirm =>
      'Saya mengonfirmasi peserta ini disertakan hanya untuk menyelesaikan hak pada periode historis berdasarkan kesepakatan yang dipilih.';

  @override
  String get investorUnpaidProfileWarning =>
      'Peserta ini memiliki pembagian keuntungan yang belum lunas. Pembayaran tetap dapat diselesaikan sesudah arsip atau perubahan peran.';

  @override
  String get investorCurrentAgreementWarning =>
      'Kesepakatan yang berlaku masih memuat hak peserta ini. Tinjau atau ganti kesepakatan tersebut secara terpisah. Hak yang belum ditetapkan belum menjadi kewajiban.';

  @override
  String get investorProfileRightsWarning =>
      'Periksa penetapan yang belum lunas dan kesepakatan yang berlaku sebelum menyimpan. Arsip atau perubahan peran mempertahankan kewajiban tercatat dan kesepakatan yang belum diganti. Bagian yang belum ditetapkan belum menjadi kewajiban.';

  @override
  String get investorDetailStatus => 'Rincian menurut status peserta saat ini';

  @override
  String get investorWholeBusinessTotals =>
      'Total usaha dan grafik mencakup semua peserta pada tanggal batas laporan.';

  @override
  String get investorIndividualTotals =>
      'Total dan rincian mencakup peserta yang dipilih pada tanggal batas laporan.';

  @override
  String get investorDependency =>
      'Periksa bukti, saldo, tanggal, atau catatan tertaut sebelum melanjutkan.';

  @override
  String get investorAgreementCoverage =>
      'Pilih periode yang tercakup oleh satu versi kesepakatan, atau gunakan alokasi manual dengan konfirmasi.';

  @override
  String get reportAmountOutOfRange =>
      'Ada nilai laporan yang terlalu besar untuk ditampilkan. Jika nilai dihitung berdasarkan tanggal, coba pilih periode yang lebih pendek.';

  @override
  String get stocktakeCauseAllocation =>
      'Masukkan jumlah bulat yang sesuai dengan selisih terkonfirmasi setiap produk yang diklasifikasikan.';

  @override
  String get stocktakeCauseHelp =>
      'Buka produk yang berubah untuk membagi jumlah berdasarkan penyebab. Kekurangan terkonfirmasi memakai biaya tercatat tanpa mutasi dana. Biarkan kosong jika penyebab belum diketahui.';

  @override
  String get stocktakeCauseTitle => 'Penyebab perubahan stok';

  @override
  String get stocktakeCauseApplySelected =>
      'Terapkan penyebab ke kekurangan terpilih';

  @override
  String get stocktakeCause_damaged => 'Rusak dan tidak dapat digunakan';

  @override
  String get stocktakeCause_expired => 'Kedaluwarsa dan dikeluarkan';

  @override
  String get stocktakeCause_missing => 'Terkonfirmasi hilang';

  @override
  String get stocktakeCause_shortage =>
      'Kekurangan terkonfirmasi, penyebab belum diketahui';

  @override
  String get stocktakeCause_found => 'Barang ditemukan';

  @override
  String get stocktakeCause_unclassified => 'Belum terklasifikasi';

  @override
  String get stockCauseReviewTitle => 'Tinjau penyebab selisih stok';

  @override
  String get stockEvidenceTitle => 'Tautkan bukti perubahan stok';

  @override
  String get stockEvidenceOrigin => 'Operasi stok sebelumnya';

  @override
  String get stockEvidenceOpening => 'Catatan stok awal';

  @override
  String get stockEvidenceEarlierQty => 'Penyesuaian jumlah sebelumnya';

  @override
  String get stockEvidenceCorrection =>
      'Pilih catatan sebelumnya yang menjelaskan kesalahan input atau hitung. Klasifikasi berubah untuk jumlah yang didukung bukti.';

  @override
  String get stockEvidenceFound =>
      'Tautkan jumlah barang temuan ke pengurangan sebelumnya pada barang ini. Asal yang belum terverifikasi tetap belum terselesaikan.';

  @override
  String get stockCauseReviewHelp =>
      'Tinjauan berlaku untuk seluruh selisih yang dikonfirmasi. Laporan terkini diperbarui berdasarkan biaya tercatat. Stok, dana, dan laporan saat tutup periode tetap sesuai catatan.';

  @override
  String get stockCauseReviewReason => 'Alasan perubahan klasifikasi';

  @override
  String get stockCauseReviewInvalid =>
      'Pilih penyebab yang sesuai dan isi alasan. Buka ulang riwayat stok jika perubahan sudah ditinjau.';

  @override
  String get businessReportMetric_stockLoss => 'Kerugian stok tercatat';

  @override
  String get businessReportMetric_unclassifiedStock =>
      'Perubahan stok belum diklasifikasikan';

  @override
  String get businessPeriodClose => 'Tutup periode';

  @override
  String get businessPeriodAtClose => 'Laporan saat tutup periode';

  @override
  String get businessPeriodCurrent => 'Laporan terkini';

  @override
  String get businessReportFeePending =>
      'Sebagian biaya penyedia belum diketahui. Hasil laporan memakai biaya yang sudah tercatat.';

  @override
  String get businessPeriodCloseHelp =>
      'Simpan nilai dan cakupan yang dilaporkan untuk periode ini. Transaksi dan koreksi berizin tetap dapat berjalan.';

  @override
  String get businessPeriodCloseInvalid =>
      'Muat ulang laporan dan pilih periode yang sudah berakhir serta tidak bertumpang tindih dengan penutupan yang ada.';

  @override
  String get financeTaxSettlementTitle => 'Setoran pajak tercatat';

  @override
  String get financeTaxBatchTitle => 'Setoran pajak kolektif';

  @override
  String get financeTaxBatchHistory => 'Riwayat setoran kolektif';

  @override
  String get financeTaxBatchIdentity => 'Identitas dan cakupan pajak';

  @override
  String get financeTaxBatchPeriod => 'Pilih periode penjualan';

  @override
  String get financeTaxBatchHelp =>
      'Memakai nominal tercatat yang memenuhi syarat, mulai dari penjualan tertua. Pajak awal yang belum terverifikasi dikecualikan. Gunakan setoran per sumber untuk laci kas.';

  @override
  String get financeTaxBatchPreview => 'Tinjau nominal yang memenuhi syarat';

  @override
  String financeTaxBatchEligible(String amount, int count, int excluded) {
    return 'Memenuhi syarat: $amount dari $count komponen. $excluded saldo tercatat tidak dapat dialokasikan pada tanggal ini.';
  }

  @override
  String financeTaxOverpayment(String amount) {
    return 'Lebih setor tercatat atau pemulihan belum pasti: $amount. Tinjau sumber sebelum mencatat koreksi.';
  }

  @override
  String get businessReportMetric_taxOverpaid =>
      'Lebih setor pajak atau pemulihan belum pasti';

  @override
  String get financeTaxSettlementHelp =>
      'Catat setoran aktual atas pajak penjualan yang telah diakui. Nilai yang ditampilkan tidak mencakup kewajiban awal yang belum terverifikasi.';

  @override
  String get financeTaxSettlementHistory => 'Tampilkan riwayat setoran';

  @override
  String get financeTaxSettlementReverse => 'Balikkan setoran';

  @override
  String get financeTaxSettlementReference => 'Referensi setoran atau koreksi';

  @override
  String get financeTaxSettlementInvalid =>
      'Periksa saldo pajak tercatat, tanggal, nominal dan akun dana.';

  @override
  String get financeName_taxSettlement => 'Setoran pajak tercatat';

  @override
  String get financeName_taxSettlementReversal => 'Pembalikan setoran pajak';

  @override
  String get receiptFundingTitle => 'Pendanaan barang masuk';

  @override
  String get receiptFundingAdd => 'Tambah alokasi pendanaan';

  @override
  String get receiptFundingUnknown =>
      'Hanya catat stok · pendanaan belum diketahui';

  @override
  String get receiptFundingPaid => 'Pembelian · dibayar sekarang';

  @override
  String get receiptFundingPrior =>
      'Tautkan pembayaran yang sudah dicatat sebagai beban';

  @override
  String get receiptFundingCapital => 'Barang dari setoran modal';

  @override
  String get receiptFundingReclassify =>
      'Pilih pembayaran yang sudah tercatat dan masukkan alokasi sesuai bukti. Tautan mengoreksi beban tercatat tanpa membuat pembayaran kedua.';

  @override
  String get receiptFundingInvalid =>
      'Periksa nilai penerimaan, bukti tertaut, nominal dan akun dana. Balikkan pendanaan tertaut sebelum membalikkan penerimaan.';

  @override
  String get financeName_receiptFunding => 'Pendanaan barang masuk';

  @override
  String get financeName_receiptFundingReversal =>
      'Pembalikan pendanaan barang masuk';

  @override
  String get businessReportMetric_unresolvedReceiptFunding =>
      'Penerimaan dengan pendanaan belum diketahui';

  @override
  String get investorPriorClose => 'Hasil pada penutupan tercatat sebelumnya';

  @override
  String get investorLiquidityWarning =>
      'Alokasi melampaui dana tersedia yang tercatat. Tinjau kewajiban dan sumber dana sebelum membayar.';

  @override
  String get investorOptional =>
      'Siapkan data sesuai kebutuhan. Hak modal, kepemilikan, dan bagi hasil dicatat terpisah.';

  @override
  String get investorOff =>
      'Entri baru dinonaktifkan. Riwayat dan penyelesaian catatan lama tersedia.';

  @override
  String get investorDefault => 'Ikuti profil toko';

  @override
  String get investorOn => 'Aktifkan opsi';

  @override
  String get investorDisable => 'Nonaktifkan opsi';

  @override
  String get investorParticipants => 'Daftar investor dan mitra';

  @override
  String get investorCapital => 'Modal & kepemilikan';

  @override
  String get investorDecisions => 'Pembagian keuntungan';

  @override
  String get investorPayments => 'Riwayat dan pembayaran';

  @override
  String get investorReports => 'Laporan investor';

  @override
  String get investorAddProfile => 'Tambah investor atau mitra';

  @override
  String get investorEditProfile => 'Edit profil';

  @override
  String get investorRole_owner => 'Pemilik usaha';

  @override
  String get investorRole_capitalPartner => 'Mitra pemodal';

  @override
  String get investorRole_managingPartner => 'Mitra pengelola';

  @override
  String get investorRole_lender => 'Pemberi pinjaman';

  @override
  String get investorJoined => 'Tanggal bergabung';

  @override
  String get investorName => 'Nama';

  @override
  String get investorPhone => 'Telepon opsional';

  @override
  String get investorEmail => 'Email opsional';

  @override
  String get investorNote => 'Catatan opsional';

  @override
  String get investorArchive => 'Arsipkan profil';

  @override
  String get investorDuplicateHint =>
      'Nama yang sama diperbolehkan. Periksa identitas agar tidak menduplikasi orang yang sama.';

  @override
  String get investorSelectPerson => 'Pilih peserta';

  @override
  String get investorSearch => 'Cari nama peserta';

  @override
  String get investorStatusAll => 'Semua status';

  @override
  String get investorStatusActive => 'Aktif';

  @override
  String get investorStatusArchived => 'Arsip';

  @override
  String get investorAttribution => 'Alokasi Modal yang Sudah Tercatat';

  @override
  String get investorAttributionHelp =>
      'Pilih sumber modal aktual. Alokasi tidak membuat mutasi dana.';

  @override
  String get investorLoans => 'Buka pinjaman dan pokok pada Keuangan';

  @override
  String get investorAgreement => 'Tetapkan persentase';

  @override
  String get investorAgreementSelect => 'Pilih versi kesepakatan yang berlaku';

  @override
  String get investorProposal => 'Usulkan dari modal tercatat';

  @override
  String get investorPercent => 'Persentase dalam basis poin (10000 = 100%)';

  @override
  String get investorAddAllocation => 'Tambah alokasi peserta';

  @override
  String get investorDecision => 'Simulasi dan penetapan';

  @override
  String get investorPreview => 'Tinjau simulasi';

  @override
  String get investorDraft =>
      'Simulasi belum membuat kewajiban atau mutasi dana.';

  @override
  String get investorConfirm => 'Tetapkan pembagian';

  @override
  String get investorPool => 'Referensi keputusan / sumber dana';

  @override
  String get investorEvidence => 'Alasan dan bukti';

  @override
  String get investorAmount => 'Nominal';

  @override
  String get investorDate => 'Tanggal efektif';

  @override
  String get investorAvailable => 'Dana tersedia tercatat';

  @override
  String get investorBasis_recorded => 'Berdasarkan hasil usaha tercatat';

  @override
  String get investorBasis_external => 'Keputusan eksternal terdokumentasi';

  @override
  String get investorExternal =>
      'Gunakan dasar eksternal yang terdokumentasi bila cakupan hasil usaha tidak lengkap.';

  @override
  String get investorMethod_ownership => 'Berdasarkan kepemilikan';

  @override
  String get investorMethod_profit => 'Berdasarkan kesepakatan bagi hasil';

  @override
  String get investorMethod_manual => 'Alokasi manual';

  @override
  String get investorCorrection => 'Koreksi tertaut';

  @override
  String get investorReverse => 'Catat pembalikan';

  @override
  String get investorActual =>
      'Gerakan dana sudah terjadi dan bukti telah diperiksa';

  @override
  String get investorReturned =>
      'Pembalikan hanya untuk pengembalian dana yang benar-benar terjadi.';

  @override
  String get investorConfirmed =>
      'Konfirmasi catatan ini sebagai keputusan atau peristiwa yang sebenarnya.';

  @override
  String get investorUnknownOpening =>
      'Saldo awal modal individual belum diketahui. Angka hanya mencakup fakta yang didukung.';

  @override
  String get investorCoverage =>
      'Subtotal modal memakai kontribusi dan atribusi yang didukung. Saldo awal yang tidak terbukti tidak diperkirakan.';

  @override
  String get investorPreCutover =>
      'Periode berakhir sebelum jurnal Keuangan aktif. Saldo tidak tersedia.';

  @override
  String get investorActiveCount => 'Jumlah peserta aktif pada cutoff';

  @override
  String get investorReport_summary => 'Ringkasan kemitraan';

  @override
  String get investorReport_capital => 'Riwayat modal';

  @override
  String get investorReport_ownership => 'Riwayat kepemilikan dan hak';

  @override
  String get investorReport_distributions => 'Pembagian keuntungan';

  @override
  String get investorReport_unpaid => 'Kewajiban pembagian keuntungan';

  @override
  String get investorReport_individual => 'Laporan individual investor';

  @override
  String get investorMetric_capital => 'Modal tercatat neto teratribusi';

  @override
  String get investorMetric_initial => 'Setoran awal tercatat';

  @override
  String get investorMetric_additional => 'Setoran tambahan tercatat';

  @override
  String get investorMetric_capitalReturn => 'Pengembalian modal neto bertanda';

  @override
  String get investorMetric_attributed => 'Atribusi historis neto';

  @override
  String get investorMetric_unallocated => 'Modal lama belum teralokasi';

  @override
  String get investorMetric_determined => 'Bagian ditetapkan pada cutoff';

  @override
  String get investorMetric_paid => 'Dibayar pada cutoff';

  @override
  String get investorMetric_unpaid => 'Belum dibayar pada cutoff';

  @override
  String get investorMetric_approved => 'Jumlah disetujui untuk alokasi';

  @override
  String get investorMetric_retained => 'Ditahan di usaha';

  @override
  String get investorCommitted =>
      'Jumlah yang sudah ditetapkan pada cakupan terkait';

  @override
  String get investorRow_share_ownership =>
      'Kepemilikan berdasarkan kesepakatan';

  @override
  String get investorRow_share_profit => 'Hak pembagian keuntungan';

  @override
  String get investorRow_capital_initial => 'Setoran awal modal';

  @override
  String get investorRow_capital_additional => 'Setoran tambahan modal';

  @override
  String get investorRow_capital_capitalReturn => 'Pengembalian modal';

  @override
  String get investorRow_capital_attribution =>
      'Atribusi modal tanpa gerakan dana';

  @override
  String get investorRow_payment => 'Pembayaran pembagian keuntungan';

  @override
  String get investorRow_determination => 'Bagian yang ditetapkan';

  @override
  String get investorRow_participant => 'Modal peserta pada cutoff';

  @override
  String get businessReportMetric_investorDistributionPayable =>
      'Kewajiban pembagian keuntungan';

  @override
  String get financeName_investorDistributionPayable =>
      'Kewajiban pembagian keuntungan';

  @override
  String get financeName_investorEquityDistribution => 'Distribusi ekuitas';

  @override
  String get financeName_investorCapital => 'Kontribusi modal peserta';

  @override
  String get financeName_investorCapitalReturn => 'Pengembalian modal peserta';

  @override
  String get financeName_investorPayment => 'Pembayaran pembagian keuntungan';

  @override
  String get financeName_investorDetermination =>
      'Penetapan pembagian keuntungan';

  @override
  String get financeName_investorDecisionReversal =>
      'Pembalikan penetapan pembagian';

  @override
  String get analyticsProfitSummaryScope =>
      'Total mencakup seluruh periode. Pilihan tampilan dicantumkan sebagai konteks. Rincian kelompok tersaring tidak disertakan.';

  @override
  String get analyticsProfitSearch => 'Pencarian pada tampilan';

  @override
  String get analyticsProfitRank => 'Peringkat tampilan';

  @override
  String get analyticsProfitGrouping => 'Pengelompokan tampilan';

  @override
  String get analyticsCurrent => 'Periode saat ini';

  @override
  String get analyticsFeeExcluded => 'Pencairan yang tidak masuk basis rasio';

  @override
  String get analyticsFeeDenominator =>
      'Basis pencairan terkonfirmasi dalam rasio';

  @override
  String get analyticsFeeNumerator => 'Biaya terkonfirmasi dalam rasio';

  @override
  String get analyticsFeeRecorded => 'Biaya pencairan tercatat';

  @override
  String get analyticsCreditBasis =>
      'Basis bruto atau porsi kredit bersih tidak dapat dibandingkan';

  @override
  String get analyticsCreditUnsupported =>
      'Bukti tender atau pembalikan dalam periode ini tidak lengkap';

  @override
  String get analyticsCreditReturns =>
      'Retur dalam periode ini tidak memiliki alokasi ke porsi kredit penjualan awal';

  @override
  String get analyticsCreditCutover =>
      'Periode belum sepenuhnya tercakup oleh jurnal keuangan';

  @override
  String get analyticsCreditDenominator =>
      'Bruto transaksi penjualan yang didukung';

  @override
  String get analyticsCreditNumerator =>
      'Kredit bersih pada transaksi yang didukung';

  @override
  String get analyticsTitle => 'Analitik Keuangan Usaha';

  @override
  String get analyticsSettings => 'Pengaturan Analitik Keuangan';

  @override
  String get analyticsUnavailable =>
      'Analitik tidak tersedia. Periksa aktivasi Keuangan dan opsi toko.';

  @override
  String get analyticsOverview => 'Ringkasan & perbandingan';

  @override
  String get analyticsProfitability => 'Profitabilitas';

  @override
  String get analyticsExpenses => 'Pengeluaran & efisiensi';

  @override
  String get analyticsCash => 'Arus kas';

  @override
  String get analyticsObligations => 'Piutang, kewajiban & pencairan';

  @override
  String get analyticsTargets => 'Target & proyeksi';

  @override
  String get analyticsDetailsOption => 'Analisis terperinci dan tren';

  @override
  String get analyticsTargetsOption => 'Target usaha bulanan';

  @override
  String get analyticsBudgetOption => 'Batas pengeluaran operasional bulanan';

  @override
  String get analyticsProjectionOption =>
      'Proyeksi penjualan bulanan sederhana';

  @override
  String get analyticsHiddenOption => 'Nonaktifkan analitik keuangan';

  @override
  String get analyticsPrior => 'Periode pembanding';

  @override
  String get analyticsPriorYear => 'Bandingkan dengan tahun sebelumnya';

  @override
  String get analyticsCompletedDays =>
      'Perbandingan hanya memakai hari lokal yang sudah selesai.';

  @override
  String get analyticsNoComparison =>
      'Belum tersedia pembanding dengan cakupan yang setara.';

  @override
  String get analyticsUnequalCalendarPeriods =>
      'Bulan kalender penuh memiliki jumlah hari yang berbeda.';

  @override
  String get analyticsChange => 'Perubahan';

  @override
  String get analyticsZeroBase => 'Basis sebelumnya nol';

  @override
  String get analyticsSigned => 'Perubahan nominal bertanda';

  @override
  String get analyticsGrossMargin => 'Margin kotor';

  @override
  String get analyticsPartialGrossMargin =>
      'Margin kotor dari penjualan dengan HPP diketahui';

  @override
  String get analyticsMarginPoints => 'Perubahan poin persentase';

  @override
  String get analyticsExpenseRatio =>
      'Rasio biaya operasional, di luar biaya penyedia';

  @override
  String get analyticsResultRatio => 'Margin hasil usaha tercatat';

  @override
  String get analyticsFeeRatio =>
      'Rasio biaya terkonfirmasi atas pencairan yang didukung';

  @override
  String get analyticsFeeUnsupported =>
      'Rasio memakai biaya pencairan yang dikonfirmasi dan alokasi terkait. Biaya nol yang dikonfirmasi ikut dihitung. Biaya tak diketahui serta revisi fee refund terpisah.';

  @override
  String get analyticsCosts => 'Biaya operasional dan biaya penyedia tercatat';

  @override
  String get analyticsTrend => 'Tren periode';

  @override
  String get analyticsChartAmount =>
      'Batang melukiskan besaran relatif terhadap titik nol. Nilai tepat tersedia di bawah.';

  @override
  String get analyticsCurrentClassification =>
      'Kategori dan kelompok mengikuti klasifikasi katalog saat ini.';

  @override
  String get analyticsFilteredProfit => 'Kontribusi laba kotor';

  @override
  String get analyticsQuantity => 'Kuantitas bersih dalam satuan dasar';

  @override
  String get analyticsUnitFilter => 'Satuan dasar untuk peringkat kuantitas';

  @override
  String get analyticsProduct => 'Produk';

  @override
  String get analyticsCategory => 'Kategori';

  @override
  String get analyticsProductGroup => 'Kelompok produk';

  @override
  String get analyticsSalesRank => 'Penjualan';

  @override
  String get analyticsQuantityRank => 'Kuantitas';

  @override
  String get analyticsGrossRank => 'Kontribusi laba kotor';

  @override
  String get analyticsMarginRank => 'Margin';

  @override
  String get analyticsLossRank => 'Hasil kotor negatif';

  @override
  String get analyticsCashIn => 'Dana masuk tercatat';

  @override
  String get analyticsCashOut => 'Dana keluar tercatat';

  @override
  String get analyticsCashNet => 'Mutasi bersih dana tercatat';

  @override
  String get analyticsCreditSales => 'Piutang baru dari penjualan';

  @override
  String get analyticsCollections => 'Pelunasan piutang bersih';

  @override
  String get analyticsReceivableAdjustments =>
      'Koreksi dan pengembalian piutang';

  @override
  String get analyticsSupplierPaid => 'Pembayaran tagihan bersih';

  @override
  String get analyticsCreditShare =>
      'Porsi kredit dari bruto transaksi penjualan';

  @override
  String get analyticsCreditShareNote =>
      'Bruto transaksi mencakup pajak dan administrasi. Kredit berasal dari transaksi yang sama. Pelunasan piutang tidak dihitung.';

  @override
  String get analyticsSupplierAging =>
      'Umur tagihan pemasok menurut tanggal sah';

  @override
  String get analyticsFuture => 'Jatuh tempo lebih dari 7 hari lagi';

  @override
  String get analyticsDueWithinWeek => 'Jatuh tempo dalam 1–7 hari';

  @override
  String get analyticsDueToday => 'Jatuh tempo pada tanggal batas';

  @override
  String get analyticsLateWeek => 'Terlambat 1–7 hari';

  @override
  String get analyticsLateMonth => 'Terlambat 8–30 hari';

  @override
  String get analyticsLateOlder => 'Terlambat lebih dari 30 hari';

  @override
  String get analyticsMissing => 'Tanpa tanggal jatuh tempo';

  @override
  String get analyticsReceivableAgeNote =>
      'Sisa piutang pelanggan tidak memiliki alokasi jatuh tempo yang dapat dipastikan.';

  @override
  String get analyticsDelay => 'Rata-rata hari pencairan tertaut';

  @override
  String get analyticsPendingWithoutDate =>
      'Dana tertunda tanpa tanggal pencairan yang didukung';

  @override
  String get analyticsTargetSales => 'Target penjualan bersih bulanan';

  @override
  String get analyticsTargetGross => 'Target laba kotor bulanan';

  @override
  String get analyticsTargetExpenses => 'Batas pengeluaran operasional bulanan';

  @override
  String get analyticsTargetFunds => 'Target minimum dana tersedia';

  @override
  String get analyticsTargetRemaining => 'Selisih terhadap target atau batas';

  @override
  String get analyticsTargetExceeded => 'Melebihi target atau batas';

  @override
  String get analyticsSetTarget => 'Tetapkan nilai bulanan';

  @override
  String get analyticsTargetUnset => 'Belum ditetapkan';

  @override
  String get analyticsTargetMonthOnly =>
      'Pilih satu bulan kalender penuh atau bulan ini untuk melihat target.';

  @override
  String get analyticsProjectionNote => 'Jika rata-rata penjualan tetap sama.';

  @override
  String get analyticsProjectionUnavailable =>
      'Proyeksi memerlukan minimal tujuh hari penuh bulan berjalan dengan cakupan penjualan yang didukung.';

  @override
  String get analyticsProjectionDays => 'Hari selesai / hari dalam bulan';

  @override
  String get analyticsInsights => 'Insight Usaha';

  @override
  String get analyticsRisingSalesFallingResult =>
      'Penjualan naik saat hasil tercatat atau margin turun';

  @override
  String get analyticsSalesChange => 'Penjualan tercatat berubah';

  @override
  String get analyticsMarginDecline => 'Margin kotor turun';

  @override
  String get analyticsExpenseIncrease => 'Biaya operasional tercatat naik';

  @override
  String get analyticsOperatingCash => 'Arus kas operasional tercatat negatif';

  @override
  String get analyticsOverdueSuppliers => 'Ada tagihan pemasok yang terlambat';

  @override
  String get analyticsDiscrepancy =>
      'Ada selisih pencairan yang didukung bukti';

  @override
  String get analyticsCoverage => 'Sebagian hasil memiliki cakupan terbatas';

  @override
  String get analyticsScopeNotes => 'Cakupan dan sumber angka';

  @override
  String get analyticsBudget => 'Pengeluaran melampaui batas yang ditetapkan';

  @override
  String get analyticsSourceUnavailable =>
      'Pilihan laporan toko membatasi rincian sumber ini.';

  @override
  String get analyticsExportSummary => 'Ekspor ringkasan analitik';

  @override
  String get businessReportFundsBreakdown => 'Rincian dana tersedia';

  @override
  String get businessReportPeriodMovement =>
      'Perubahan dana pada periode terpilih';

  @override
  String get businessReportFundsCoverageHelp =>
      'Subtotal saldo hanya mencakup saldo yang diketahui. Jika saldo belum diketahui, perubahan pada periode terpilih tetap dapat ditampilkan.';

  @override
  String get businessReportMetric_payout => 'Pencairan bersih diterima';

  @override
  String get businessReportTitle => 'Laporan Keuangan Usaha';

  @override
  String get businessReportShortcut => 'Buka Laporan Keuangan';

  @override
  String get businessReportSettings => 'Pengaturan Laporan Keuangan';

  @override
  String get businessReportSettingsHint =>
      'Pilihan laporan mengikuti profil toko sampai Anda menyimpan pilihan sendiri. Aktivasi keuangan tetap terpisah.';

  @override
  String get businessReportOption_details => 'Laporan keuangan terperinci';

  @override
  String get businessReportOption_position => 'Posisi Keuangan Usaha';

  @override
  String get businessReportOption_export =>
      'Ekspor laporan keuangan PDF dan CSV';

  @override
  String get businessReportUsePreset => 'Ikuti profil toko';

  @override
  String get businessReport_overview => 'Ringkasan Keuangan Usaha';

  @override
  String get businessReport_profit => 'Laba Rugi';

  @override
  String get businessReport_cash => 'Arus Kas';

  @override
  String get businessReport_position => 'Posisi Keuangan Usaha';

  @override
  String get businessReport_income => 'Pemasukan & Pengeluaran';

  @override
  String get businessReport_obligations =>
      'Rincian Piutang, Kewajiban & Settlement';

  @override
  String get businessReportDisabled =>
      'Laporan ini dinonaktifkan pada pengaturan toko.';

  @override
  String get businessReportChanged =>
      'Data atau sesi berubah. Muat ulang laporan untuk melanjutkan.';

  @override
  String get businessReportInactive =>
      'Belum ada cakupan jurnal keuangan pada tanggal ini. Aktivasi dilakukan dari menu Keuangan.';

  @override
  String get businessReportCutover => 'Jurnal mulai dicatat pada';

  @override
  String get businessReportCutoverGap =>
      'Periode ini mencakup tanggal sebelum aktivasi. Penjualan operasional ditampilkan terpisah.';

  @override
  String get businessReportCostHelp =>
      'HPP adalah harga pokok penjualan. Laba parsial hanya memakai penjualan dengan HPP diketahui. Cakupan diukur dari nilai aktivitas absolut termasuk retur dan pembalikan.';

  @override
  String get businessReportCoverage => 'Cakupan HPP';

  @override
  String get businessReportFundsHelp =>
      'Dana tercatat mencakup laci, cadangan, bank dan dompet digital yang terpetakan. Saldo belum diamati dapat berbeda dari catatan. Dana belum cair terpisah.';

  @override
  String get businessReportPositionHelp =>
      'Posisi bersih memakai subtotal yang didukung. Persediaan memakai nilai jurnal pada batas waktu. Aset memakai perolehan tercatat. Pajak dipungut dan kliring provider ditampilkan terpisah karena catatannya tidak menetapkan seluruh utang yang masih harus dibayar.';

  @override
  String get businessReportCashHelp =>
      'Arus kas memakai kaki akun dana aktual. Pencairan masuk sebesar setoran bersih. Transfer internal terlihat per akun dan netral pada perubahan total. Saldo awal yang dikonfirmasi ditampilkan sebagai penyesuaian pembukaan.';

  @override
  String get businessReportObligationHelp =>
      'Saldo awal dan akhir memakai cakupan jurnal. Selisih yang didukung, klaim bruto eksternal dan pengamatan rekonsiliasi ditampilkan terpisah dari gerakan dana.';

  @override
  String get businessReportIncomeHelp =>
      'Kelompok ini mengikuti kategori historis dan koreksi yang berlaku pada tanggal batas. Filter hanya memengaruhi Pemasukan & Pengeluaran.';

  @override
  String get businessReportProfitHelp =>
      'Hasil usaha memakai penjualan, HPP, pemasukan, biaya dan biaya penyedia aktual yang tercatat. Estimasi MDR, modal, prive, pinjaman dan transfer tidak termasuk.';

  @override
  String get businessReportExact =>
      'Nominal ditampilkan hingga sepersejuta unit minor. Laporan ini untuk penggunaan internal.';

  @override
  String get businessReportPeriod => 'Hasil periode';

  @override
  String get businessReportAsOf => 'Posisi per tanggal';

  @override
  String get businessReportEndExclusive => 'Batas akhir eksklusif';

  @override
  String get businessReportGenerated => 'Dibuat pada';

  @override
  String get businessReportTimeZone => 'Zona waktu toko';

  @override
  String get businessReportDate_today => 'Hari ini';

  @override
  String get businessReportDate_yesterday => 'Kemarin';

  @override
  String get businessReportDate_week => 'Minggu ini';

  @override
  String get businessReportDate_month => 'Bulan ini';

  @override
  String get businessReportDate_previousMonth => 'Bulan lalu';

  @override
  String get businessReportDate_year => 'Tahun ini';

  @override
  String get businessReportDate_custom => 'Rentang khusus';

  @override
  String get businessReportDate_asOf => 'Pilih tanggal posisi';

  @override
  String get businessReportState_empty => 'Belum ada catatan';

  @override
  String get businessReportState_partial => 'Cakupan sebagian';

  @override
  String get businessReportState_unknown => 'Belum diketahui';

  @override
  String get businessReportState_recorded => 'Tercatat';

  @override
  String get businessReportKnownMovement => 'Perubahan tercatat';

  @override
  String get businessReportOpening => 'Saldo awal';

  @override
  String get businessReportClosing => 'Saldo akhir';

  @override
  String get businessReportIncrease => 'Penambahan';

  @override
  String get businessReportDecrease => 'Pengurangan';

  @override
  String get businessReportCount => 'Jumlah catatan';

  @override
  String get businessReportSource => 'Sumber';

  @override
  String get businessReportRelated => 'Referensi asal/koreksi';

  @override
  String get businessReportFilters => 'Filter';

  @override
  String get businessReportClear => 'Reset filter';

  @override
  String get businessReportAll => 'Semua';

  @override
  String get businessReportType => 'Jenis';

  @override
  String get businessReportStatus => 'Status';

  @override
  String get businessReportAccount => 'Akun';

  @override
  String get businessReportCategory => 'Kategori';

  @override
  String get businessReportMore => 'Muat berikutnya';

  @override
  String get businessReportSourceOpen => 'Buka sumber';

  @override
  String get businessReportExportPdf => 'Ekspor PDF';

  @override
  String get businessReportExportCsv => 'Ekspor CSV';

  @override
  String get businessReportSaveFile => 'Simpan laporan';

  @override
  String get businessReportExportFailed =>
      'Laporan gagal diekspor. Muat ulang dan coba lagi.';

  @override
  String get businessReportOpeningAdjustment => 'Penyesuaian pembukaan';

  @override
  String get businessReportMetric_operationalSales =>
      'Penjualan bersih operasional';

  @override
  String get businessReportMetric_sales => 'Penjualan bersih tercatat';

  @override
  String get businessReportMetric_knownSales =>
      'Penjualan dengan HPP diketahui';

  @override
  String get businessReportMetric_unknownSales =>
      'Penjualan dengan HPP belum diketahui';

  @override
  String get businessReportMetric_cost => 'HPP tercatat';

  @override
  String get businessReportMetric_writeDown => 'Kerugian barang retur';

  @override
  String get businessReportMetric_gross => 'Laba Kotor';

  @override
  String get businessReportPartialGross => 'Laba Kotor Parsial';

  @override
  String get businessReportMetric_administration =>
      'Pendapatan biaya administrasi';

  @override
  String get businessReportMetric_income => 'Pemasukan usaha lain';

  @override
  String get businessReportMetric_expense => 'Pengeluaran operasional';

  @override
  String get businessReportMetric_fee => 'Biaya penyedia aktual';

  @override
  String get businessReportMetric_result =>
      'Hasil Usaha Setelah Biaya Tercatat';

  @override
  String get businessReportMetric_funds => 'Dana tersedia tercatat';

  @override
  String get businessReportMetric_operating => 'Arus operasional';

  @override
  String get businessReportMetric_investing => 'Arus investasi';

  @override
  String get businessReportMetric_financing => 'Arus pendanaan';

  @override
  String get businessReportMetric_transfer => 'Transfer internal';

  @override
  String get businessReportMetric_boundaryTransfer =>
      'Transfer melalui akun di luar dana tersedia';

  @override
  String get businessReportMetric_adjustment => 'Penyesuaian dana lain';

  @override
  String get businessReportMetric_netMovement => 'Perubahan bersih dana';

  @override
  String get businessReportMetric_receivable => 'Piutang pelanggan';

  @override
  String get businessReportMetric_supplierPayable => 'Tagihan supplier';

  @override
  String get businessReportMetric_pending => 'Dana menunggu pencairan';

  @override
  String get businessReportMetric_supplierCredit => 'Kredit supplier tercatat';

  @override
  String get businessReportMetric_loan => 'Pokok pinjaman tercatat';

  @override
  String get businessReportMetric_refundPayable => 'Kewajiban refund tercatat';

  @override
  String get businessReportMetric_providerClearing =>
      'Posisi kliring biaya penyedia tercatat';

  @override
  String get businessReportMetric_businessAsset =>
      'Perolehan aset usaha tercatat';

  @override
  String get businessReportMetric_tax => 'Pajak dipungut tercatat';

  @override
  String get businessReportMetric_inventory => 'Nilai persediaan tercatat';

  @override
  String get businessReportMetric_unassigned => 'Gerakan belum terpetakan';

  @override
  String get businessReportMetric_recordedResources =>
      'Subtotal sumber daya tercatat';

  @override
  String get businessReportMetric_recordedObligations =>
      'Subtotal kewajiban tercatat';

  @override
  String get businessReportMetric_recordedPosition =>
      'Posisi Bersih Berdasarkan Catatan';

  @override
  String get businessReportMetric_supportedDifference =>
      'Selisih pokok yang didukung';

  @override
  String get businessReportMetric_unsupportedGross =>
      'Bruto eksternal belum didukung';

  @override
  String get businessReportMetric_observed => 'Pengamatan rekonsiliasi';

  @override
  String get m511Units => 'Multisatuan';

  @override
  String get m511UnitsHelp =>
      'Atur satuan pembelian dan penjualan per barang. Stok dihitung dalam satuan dasar.';

  @override
  String get m511UnitFilter => 'Nama atau alias satuan';

  @override
  String get m511PriceFilter => 'Saring menurut harga normal satuan ini';

  @override
  String get m511UnitsDisabled =>
      'Multisatuan dinonaktifkan di pengaturan toko.';

  @override
  String get m511UnitInvalid =>
      'Isi nama satuan, faktor konversi bulat positif, dan minimal satu penggunaan.';

  @override
  String get m511UnitDuplicate =>
      'Bedakan nama satuan aktif, misalnya Dus 20 dan Dus 24.';

  @override
  String get m511BaseUnit => 'Satuan dasar';

  @override
  String get m511AddUnit => 'Tambah satuan';

  @override
  String get m511AddCount => 'Tambah satuan hitung';

  @override
  String get m511ApplyUnits => 'Terapkan satuan ke kandidat terpilih';

  @override
  String get m511EditUnit => 'Ubah satuan';

  @override
  String get m511UnitName => 'Nama satuan';

  @override
  String get m511UnitAlias => 'Alias satuan';

  @override
  String get m511Factor => 'Isi dalam satuan dasar';

  @override
  String get m511UnitPrice => 'Harga jual khusus per satuan';

  @override
  String get m511PurchaseUnit => 'Untuk pembelian';

  @override
  String get m511SaleUnit => 'Untuk penjualan';

  @override
  String get m511ActiveUnit => 'Aktif';

  @override
  String get m511InactiveUnit => 'Nonaktif';

  @override
  String get m511UnitUnavailable =>
      'Satuan ini nonaktif atau tidak tersedia untuk operasi ini.';

  @override
  String get m511UnitChanged =>
      'Satuan berubah. Tinjau satuan, jumlah, dan harga terkini sebelum menyimpan.';

  @override
  String get m572Province => 'Provinsi';

  @override
  String get m572Regency => 'Kabupaten/Kota';

  @override
  String get m572District => 'Kecamatan';

  @override
  String get m572Village => 'Desa/Kelurahan';

  @override
  String get m572PostalCode => 'Kode Pos';

  @override
  String get m572AddressDetail => 'Detail Alamat';

  @override
  String get m572SelectProvinceFirst => 'Pilih provinsi terlebih dahulu';

  @override
  String get m572SelectRegencyFirst => 'Pilih kabupaten/kota terlebih dahulu';

  @override
  String get m572SelectDistrictFirst => 'Pilih kecamatan terlebih dahulu';

  @override
  String get m572SearchRegion => 'Cari wilayah';

  @override
  String get m572ClearRegion => 'Hapus pilihan wilayah';

  @override
  String get m572NoRegionResults => 'Wilayah tidak ditemukan';

  @override
  String get m572ChoosePostalDistrict => 'Pilih kecamatan untuk kode pos ini';

  @override
  String get m572ChoosePostalCode => 'Pilih kode pos yang sesuai';

  @override
  String get m572PostalMissing =>
      'Kode pos belum ada di referensi. Periksa kodenya atau lanjutkan dengan alamat manual.';

  @override
  String get m572VillagePostalMissing =>
      'Kode pos desa/kelurahan belum tersedia. Anda bisa mengisinya sendiri.';

  @override
  String get m572PostalConflict =>
      'Kode pos dan desa/kelurahan belum cocok. Periksa kembali pilihan alamat.';

  @override
  String get m572PostalChanged =>
      'Kode pos disesuaikan dengan desa/kelurahan yang dipilih.';

  @override
  String get m572AddressUnavailable =>
      'Referensi wilayah belum dapat dibuka. Anda bisa mengisi alamat secara manual.';

  @override
  String get m572AddressManualHelp =>
      'Isi alamat di sini jika wilayah tidak tersedia. Saran kode pos berasal dari referensi komunitas.';

  @override
  String get m572PostalIncomplete =>
      'Isi lima digit kode pos atau kosongkan kolomnya.';

  @override
  String get m572AddressInvalid =>
      'Periksa kembali detail dan pilihan wilayah alamat.';

  @override
  String get m572PinKeypadHint => 'Gunakan papan angka PIN di layar';

  @override
  String get m572PinDeleteDigit => 'Hapus satu digit';

  @override
  String get m572SafeBackupCode => 'Kode pemulihan Backup Aman';

  @override
  String get m572BackupCodeInvalid =>
      'Masukkan kode pemulihan Backup Aman yang valid.';

  @override
  String get archiveCannotBeValidated =>
      'Arsip tidak dapat dipulihkan. Periksa berkas cadangan atau kode pemulihan, lalu coba lagi.';

  @override
  String get m572LoadSelectedArchive => 'Buka arsip terpilih';

  @override
  String get m572PreviewRestore => 'Tinjau pemulihan';

  @override
  String get m572SetupNew => 'Buat Toko Baru';

  @override
  String get m572SetupNewHelp => 'Mulai pembukuan & kasir dari awal.';

  @override
  String get m572SetupExisting => 'Lanjutkan Toko Lama';

  @override
  String get m572SetupExistingHelp => 'Pulihkan data dari cadangan sebelumnya.';

  @override
  String get m572SetupRestoreSource => 'Pilih sumber cadangan';

  @override
  String get m572SetupRestoreUnavailable =>
      'Pemulihan prapenyiapan tersedia di Android dan Web.';

  @override
  String get m572SetupChooseMode => 'Pilih mode operasional';

  @override
  String get m572SetupSaved => 'Kemajuan sudah disimpan';

  @override
  String get m572SetupUnset => 'Belum diisi';

  @override
  String get m572SetupOn => 'Aktif';

  @override
  String get m572SetupOff => 'Nonaktif';

  @override
  String get m572SetupPinReady => 'PIN Pemilik sudah disiapkan.';

  @override
  String get m572SetupBothPinsReady =>
      'PIN Pemilik dan Gudang sudah disiapkan.';

  @override
  String get m572SetupPinDeferred =>
      'Tanpa PIN Pemilik. PIN dapat disiapkan nanti di Pengelolaan.';

  @override
  String get m572SetupPrinterOpened => 'Pengaturan printer telah dibuka.';

  @override
  String get m572ModeCompare => 'Bandingkan mode operasional';

  @override
  String get m5164ModePdfNoViewer =>
      'Penampil PDF tidak tersedia. Anda bisa menyimpan salinan perbandingan di perangkat.';

  @override
  String get m5164ModePdfSave => 'Simpan PDF';

  @override
  String get m5164ModePdfSaved => 'PDF perbandingan disimpan.';

  @override
  String get m5164ModePdfUnavailable =>
      'PDF perbandingan gagal dibuka atau disimpan. Coba lagi.';

  @override
  String get m572ModeWebsite => 'Pelajari selengkapnya di website SkyBee';

  @override
  String get m572ModeWebsitePending =>
      'Tautan website belum tersedia pada versi ini.';

  @override
  String get m572ModeSimpleExample =>
      'Untuk toko yang ingin mulai dengan kasir dan pembukuan dasar.';

  @override
  String get m572ModeGrowingExample =>
      'Untuk toko dengan katalog lebih beragam dan sebagian stok perlu dilacak.';

  @override
  String get m572ModeAdvancedExample =>
      'Untuk toko yang melacak seluruh stok dan memisahkan tugas Gudang.';

  @override
  String get m572ModeCustomExample =>
      'Untuk toko yang ingin mengatur sendiri fitur yang digunakan.';

  @override
  String get m572ModeChanging =>
      'Ubah mode melalui Pengaturan toko → Katalog, Stok & Fitur → Mode operasional. Tinjau dampak sebelum menerapkan. Produk, saldo, dan riwayat transaksi tetap tersimpan.';

  @override
  String get m572PrimaryShortcutHelp =>
      'Pilihan ini hanya mengatur pintasan di layar utama Kasir. Daftar Kasbon dan Retur Penjualan selalu ada di Lainnya. Pembayaran Kasbon diatur terpisah.';

  @override
  String get m572PrinterUnregistered => 'Belum ada printer terdaftar';

  @override
  String get m572PrinterUnselected => 'Printer terdaftar, belum dipilih';

  @override
  String get m572PrinterUnknown =>
      'Status koneksi printer belum dapat dipastikan';

  @override
  String get m572FavoritesEmpty => 'Belum ada barang favorit';

  @override
  String get m572FavoritesEmptyHelp =>
      'Mulai lakukan penjualan. Barang yang sering terjual akan otomatis muncul di sini.';

  @override
  String get m572FavoritesUnavailable =>
      'Barang favorit sedang tidak tersedia untuk dijual';

  @override
  String get m572FavoritesFailed => 'Barang favorit gagal dimuat';

  @override
  String get m572ModePolicies => 'Fitur dan kebijakan';

  @override
  String get m572ModeCreditShortcut => 'Pintasan Kasbon di layar utama Kasir';

  @override
  String get m572ModeReturnsShortcut =>
      'Pintasan Retur Penjualan di layar utama Kasir';

  @override
  String get m572OwnerRecoveryTitle => 'Kode Pemulihan PIN';

  @override
  String get m572OwnerRecoveryDocument =>
      'SkyBee Kasir — Informasi Pemulihan Akses';

  @override
  String get m572OwnerRecoveryDate => 'Tanggal pembuatan';

  @override
  String get m572OwnerRecoveryInstructions => 'Petunjuk pemulihan';

  @override
  String get m572OwnerRecoveryImportant => 'Penting';

  @override
  String get m572OwnerRecoveryPurpose =>
      'Kode pemulihan ini digunakan untuk memulihkan akses Pemilik apabila Anda lupa PIN keamanan SkyBee Kasir.';

  @override
  String get m572OwnerRecoverySteps =>
      '1. Buka aplikasi SkyBee Kasir.\n2. Pada halaman autentikasi PIN, pilih Lupa PIN.\n3. Masukkan kode pemulihan yang tersimpan.\n4. Buat PIN baru.';

  @override
  String get m572OwnerRecoverySafety =>
      'Simpan lembar pemulihan di tempat yang aman.\nJangan meneruskan email ini kepada orang lain.\nKode pemulihan PIN berbeda dengan kode pemulihan Backup Aman.\nPengembang SkyBee tidak akan meminta kode pemulihan Anda.';

  @override
  String get m572OwnerRecoveryWarning =>
      'Siapa pun yang memiliki kode ini dapat memulihkan akses Pemilik. Lanjutkan hanya ke tempat atau penerima yang Anda percayai.';

  @override
  String get m572OwnerRecoveryPrivate =>
      'Rahasia · simpan lembar ini dengan aman.';

  @override
  String get m572OwnerRecoveryCopy => 'Salin';

  @override
  String get m572OwnerRecoveryShare => 'Bagikan';

  @override
  String get m572OwnerRecoveryPrint => 'Cetak';

  @override
  String get m572OwnerRecoveryEmail => 'Email';

  @override
  String get m572OwnerRecoveryDownload => 'Unduh PDF';

  @override
  String get m572OwnerRecoverySavePdf => 'Simpan PDF ke lokasi yang dipilih';

  @override
  String get m572OwnerRecoveryWebShare =>
      'Jika fitur Bagikan tidak tersedia di browser ini, unduh PDF dan bagikan sendiri.';

  @override
  String get m572OwnerRecoveryCopied => 'Kode disalin ke papan klip.';

  @override
  String get m572OwnerRecoveryClipboardNotice =>
      'Hapus salinan dari papan klip dan riwayatnya setelah digunakan.';

  @override
  String get m572OwnerRecoveryEmailNotice =>
      'Aplikasi membuka draf email. Unduh PDF dan pilih sendiri file yang ingin dilampirkan. Periksa alamat tujuan sebelum mengirim.';

  @override
  String get m572OwnerRecoveryEmailAttachment =>
      'Kode pemulihan tersedia dalam lembar pemulihan yang Anda pilih untuk dilampirkan.';

  @override
  String get m572OwnerRecoveryEmailClose =>
      'Email ini disiapkan atas permintaan pengguna melalui aplikasi SkyBee Kasir.';

  @override
  String get m572OwnerRecoveryUnavailable =>
      'Perangkat atau browser ini tidak bisa membuka tindakan tersebut. Gunakan Unduh PDF jika tersedia.';

  @override
  String get m572OwnerRecoveryFileWarning =>
      'PDF dan pratinjau sistem berisi kode. Kendalikan akses dan hapus salinan setelah tidak diperlukan.';

  @override
  String get m572ReceiptContent => 'Isi struk';

  @override
  String get m572ReceiptShowAddress => 'Tampilkan alamat toko';

  @override
  String get m572ReceiptShowPostal => 'Sertakan kode pos';

  @override
  String get m572ReceiptShowContact => 'Tampilkan nomor telepon toko';

  @override
  String get m572ReceiptShowFooter => 'Tampilkan catatan kaki struk';

  @override
  String get m572ReceiptLivePreview => 'Pratinjau perubahan isi struk';

  @override
  String get m572ReceiptLegacyAddress =>
      'Alamat ini tersimpan sebagai teks bebas. Untuk mempertahankan alamat lama, kode pos di dalam teks tetap ikut tercetak.';

  @override
  String get m572ReceiptExampleNumber => 'CONTOH STRUK';

  @override
  String get m572ReceiptExampleItem => 'Barang contoh';

  @override
  String get m572ReceiptContentChanged =>
      'Pengaturan isi struk sudah berubah. Buka kembali halaman untuk memuat pengaturan terbaru.';

  @override
  String get m572ReceiptContentUnavailable =>
      'Pengaturan isi struk belum tersedia untuk skema toko ini.';

  @override
  String get m572DeferPinHelp =>
      'Anda bisa menyiapkan PIN sekarang atau nanti melalui Keamanan Pengelolaan.';

  @override
  String get m571Feedback => 'Suara & Getaran';

  @override
  String get m571OperationSound => 'Suara operasional';

  @override
  String get m571Vibration => 'Getaran';

  @override
  String get m571RequireMember => 'Wajib menghubungkan member';

  @override
  String get m571ReceivablesShortcut => 'Pintasan daftar kasbon';

  @override
  String get m571CreditOption => 'Kasbon semua';

  @override
  String get m571MemberLocked =>
      'Toko mewajibkan member untuk setiap penjualan.';

  @override
  String get m571CashRecording => 'Pencatatan kas';

  @override
  String get m571CashLocked =>
      'Pintasan wajib ditampilkan selama audit kas masih terbuka atau dijadwalkan.';

  @override
  String get m571SelectMember => 'Pilih member atau siapkan member baru.';

  @override
  String get m571MemberPrepared =>
      'Member baru disiapkan dan disimpan saat penjualan berhasil.';

  @override
  String get m571ChangeMember => 'Ganti member';

  @override
  String get m571CreateMember => 'Buat member baru';

  @override
  String get m571PrepareMember => 'Gunakan member baru';

  @override
  String get m571RetainedQris =>
      'QRIS pada draf ini sudah dikonfirmasi. Batalkan centang konfirmasi untuk mengubah metode atau nominal.';

  @override
  String get m571TotalCredit => 'Total kasbon tercatat';

  @override
  String get m571TotalRepayments => 'Total pelunasan';

  @override
  String get m571CreditReturns => 'Pengurangan kasbon dari retur';

  @override
  String get m571CreditVoids => 'Pembatalan penjualan kasbon';

  @override
  String get m571CreditCorrections => 'Koreksi pelunasan';

  @override
  String get m571PayCredit => 'Bayar kasbon';

  @override
  String get m571CreditEvent => 'Kasbon tercatat';

  @override
  String get managementAccess => 'Akses pengelolaan';

  @override
  String get addressOptional => 'Alamat (opsional)';

  @override
  String get correctionReason => 'Alasan koreksi';

  @override
  String get archive => 'Arsip';

  @override
  String get archiveProduct => 'Arsip barang?';

  @override
  String get archiveRecord => 'Arsip data?';

  @override
  String get products => 'Barang';

  @override
  String get receiveStock => 'Barang masuk';

  @override
  String get stockCannotBeSoldFromItsExpiry =>
      'Barang tidak layak jual mulai tanggal kedaluwarsa di zona waktu toko. Aktifkan pemantauan untuk mencatat tanggal; stok tanpa tanggal ditandai belum dicatat.';

  @override
  String get barcodeOptional => 'Barcode (opsional)';

  @override
  String get cancel => 'Batal';

  @override
  String get reverseLatestReceipt => 'Batalkan penerimaan terakhir';

  @override
  String get pay => 'Bayar';

  @override
  String get noProductsYet => 'Belum ada barang.';

  @override
  String get warehouseNoArchivedProducts => 'Belum ada barang yang diarsipkan.';

  @override
  String get warehouseStockUntracked => 'Stok tidak dilacak';

  @override
  String get noRecordsYet => 'Belum ada data.';

  @override
  String get saleHistoryFilteredEmpty =>
      'Tidak ada transaksi yang sesuai dengan filter.';

  @override
  String get memberHistoryPeriodEmpty =>
      'Tidak ada aktivitas member pada periode ini.';

  @override
  String get financeJournalFilteredEmpty =>
      'Tidak ada catatan keuangan yang sesuai dengan filter.';

  @override
  String get payrollAdvanceMissing =>
      'Catatan kasbon karyawan ini tidak ditemukan.';

  @override
  String get goBack => 'Kembali';

  @override
  String get backupSimpleFileAccess =>
      'Siapa pun yang memiliki berkas Backup Sederhana baru dapat membuka data toko di dalamnya.';

  @override
  String get salePaymentUndoNotice =>
      'Pembatalan mengoreksi catatan pembayaran dan memperbarui sisa kasbon. Riwayat pembayaran asli tetap tersimpan.';

  @override
  String get supplierInvoiceVoidNotice =>
      'Tagihan ini akan dibatalkan dan dikeluarkan dari saldo yang terutang. Riwayat tagihan tetap tersimpan.';

  @override
  String get supplierPaymentUndoNotice =>
      'Pembatalan ini mengoreksi pembayaran dan memperbarui sisa tagihan. Riwayat pembayaran tetap tersimpan.';

  @override
  String get payrollCancelDraftAction => 'Batalkan draf slip';

  @override
  String get payrollReversePaymentAction => 'Batalkan pembayaran gaji';

  @override
  String get payrollCancelDraftNotice =>
      'Draf ini akan dibatalkan. Riwayat slip tetap tersimpan.';

  @override
  String get payrollReverseNotice =>
      'SkyBee mencatat pembalikan dan mempertahankan catatan asli dalam riwayat.';

  @override
  String get resetDeviceScopeHelp =>
      'Penghapusan toko tidak mengubah akun Google, biometrik perangkat, atau aplikasi lain.';

  @override
  String get resetDeviceScopeTitle => 'Yang tetap ada di perangkat';

  @override
  String get noHistoryYet => 'Belum ada riwayat.';

  @override
  String get uncategorized => 'Belum dikategorikan';

  @override
  String get createAPinForInventoryAndSettings =>
      'Buat PIN baru untuk gudang dan pengaturan. Simpan kode pemulihan di luar perangkat.';

  @override
  String get createManagementPin => 'Buat PIN pengelolaan';

  @override
  String get generateCode => 'Buat kode';

  @override
  String get openManagement => 'Buka pengelolaan';

  @override
  String get searchOrAddCategory => 'Cari / tambah cepat kategori';

  @override
  String get searchOrAddSupplier => 'Cari / tambah cepat supplier';

  @override
  String get searchProducts => 'Cari barang';

  @override
  String get searchNamePrefix => 'Cari nama (awalan)';

  @override
  String get searchProductNamePrefix => 'Cari nama barang (awalan)';

  @override
  String get writeThisCodeDownAndStoreIt =>
      'Catat kode ini dan simpan di luar perangkat. Kode hanya ditampilkan sekali. Jika PIN dan kode hilang, data lokal tidak dapat dibuka lewat pengelolaan tanpa prosedur pemulihan yang sah.';

  @override
  String get recordDamagedOrExpiredStock => 'Catat rusak / kedaluwarsa';

  @override
  String get tryAgain => 'Coba lagi';

  @override
  String get shoppingList => 'Daftar belanja';

  @override
  String get productDetails => 'Detail barang';

  @override
  String get inventory => 'Gudang';

  @override
  String get useRecoveryCode => 'Gunakan kode pemulihan';

  @override
  String get price => 'Harga';

  @override
  String get purchasePriceWhenStockIsEmpty => 'Harga beli jika stok kosong';

  @override
  String get purchasePricePerUnit => 'Harga beli per pcs';

  @override
  String get priceSaved => 'Harga disimpan.';

  @override
  String get sellingPrice => 'Harga jual';

  @override
  String get debts => 'Kasbon';

  @override
  String get initialQuantity => 'Jumlah awal';

  @override
  String get currentPhysicalQuantity => 'Jumlah fisik sekarang';

  @override
  String get unitQuantity => 'Jumlah unit';

  @override
  String get cashier => 'Kasir';

  @override
  String get checkoutReceivablesReportsPrintingAndBackupsWill =>
      'Kasir, piutang, laporan, printer, dan backup tersedia pada tahap berikutnya.';

  @override
  String get categories => 'Kategori';

  @override
  String get categoryOptional => 'Kategori (opsional)';

  @override
  String get savedCategory => 'Kategori tersimpan';

  @override
  String get expiryYyyyMmDdOptional => 'Kedaluwarsa yyyy-MM-dd (opsional)';

  @override
  String get manage => 'Kelola';

  @override
  String get typeANamePrefixThenSelect => 'Ketik awalan nama lalu pilih';

  @override
  String get recoveryCode => 'Kode pemulihan';

  @override
  String get storeCodeAutomaticIfEmpty => 'Kode toko (otomatis jika kosong)';

  @override
  String get codeBarcodeAndCategory => 'Kode, barcode & kategori';

  @override
  String get confirmNewPin => 'Konfirmasi PIN baru';

  @override
  String get correctLatestReceipt => 'Koreksi penerimaan terakhir';

  @override
  String get clearSelection => 'Kosongkan pilihan';

  @override
  String get lock => 'Kunci';

  @override
  String get continueAction => 'Lanjut';

  @override
  String get enterAValidAmountQuantityAndYyyy =>
      'Lengkapi nominal/jumlah dengan angka dan tanggal yyyy-MM-dd yang valid.';

  @override
  String get forgotPinOrChangeRecoveryCode => 'Lupa PIN / ubah kode pemulihan';

  @override
  String get enterPinAgain => 'Masukkan PIN kembali';

  @override
  String get checking => 'Memeriksa…';

  @override
  String get expiringSoon => 'Mendekati kedaluwarsa';

  @override
  String get preparingStorage => 'Menyiapkan penyimpanan…';

  @override
  String get saving => 'Menyimpan…';

  @override
  String get loadMore => 'Muat berikutnya';

  @override
  String get reload => 'Muat ulang';

  @override
  String get reloadDetails => 'Muat ulang detail';

  @override
  String get name => 'Nama';

  @override
  String get productName => 'Nama barang';

  @override
  String get searchAliasesSeparatedByCommas =>
      'Nama lain pencarian, pisahkan dengan koma';

  @override
  String get storeName => 'Nama toko';

  @override
  String get nameCodeOrBarcode => 'Nama, kode, atau barcode';

  @override
  String get contactNumberOptional => 'Nomor kontak (opsional)';

  @override
  String get operationFailedTryAgainOrCheckDevice =>
      'Operasi gagal. Coba lagi atau periksa penyimpanan perangkat.';

  @override
  String get pin => 'PIN';

  @override
  String get newPin => 'PIN baru';

  @override
  String get theFourDigitPinRestrictsAccessWithin =>
      'PIN empat digit membatasi akses dari aplikasi; database dan perangkat tidak terenkripsi oleh PIN ini. Jangan membagikan kode pemulihan.';

  @override
  String get oldPin => 'PIN lama';

  @override
  String get trackExpiry => 'Pantau kedaluwarsa';

  @override
  String get cashierSearchCartAndPaymentsAreNot =>
      'Pencarian kasir, keranjang dan pembayaran belum tersedia. Pengelolaan dibuka melalui Kelola.';

  @override
  String get nextReceipts => 'Penerimaan berikutnya';

  @override
  String get aReceiptCanBeReversedOnlyIf =>
      'Penerimaan hanya dapat dibalik jika belum ada pergerakan stok yang bergantung padanya. Catatan asli tetap disimpan.';

  @override
  String get settingsSaved => 'Pengaturan disimpan.';

  @override
  String get storeSettings => 'Pengaturan toko';

  @override
  String get management => 'Pengelolaan';

  @override
  String get cannotOpenManagementTryAgain =>
      'Pengelolaan belum dapat dibuka. Coba lagi.';

  @override
  String get managementLocked => 'Pengelolaan terkunci';

  @override
  String get removeStock => 'Pengeluaran stok';

  @override
  String get storeSchemaLineageMismatch =>
      'Basis data ini memakai skema SkyBee yang tidak kompatibel. Data toko yang ada tetap tersimpan.';

  @override
  String get cannotOpenStorage => 'Penyimpanan gagal dibuka.';

  @override
  String get standaloneRecoveryVerification =>
      'Cadangan sudah siap. Menunggu verifikasi salinan pemulihan.';

  @override
  String get cannotOpenStorageTryAgainOrCheck =>
      'Penyimpanan gagal dibuka. Coba lagi atau periksa ruang perangkat.';

  @override
  String get localStorageReady => 'Penyimpanan lokal siap.';

  @override
  String get checkQuantityAmountAndDateUseWhole =>
      'Periksa jumlah, nominal, dan tanggal. Gunakan unit bulat dan tanggal yyyy-MM-dd yang valid.';

  @override
  String get stockAndExpiryWarnings => 'Peringatan stok & kedaluwarsa';

  @override
  String get lowStockWarning => 'Peringatan stok rendah';

  @override
  String get selectCategory => 'Pilih kategori';

  @override
  String get selectSupplier => 'Pilih supplier';

  @override
  String get restore => 'Pulihkan';

  @override
  String get restoreProduct => 'Pulihkan barang?';

  @override
  String get restoreRecord => 'Pulihkan data?';

  @override
  String get productHistory => 'Riwayat barang';

  @override
  String get stockAndPriceHistory => 'Riwayat stok & harga';

  @override
  String get sessionLocked => 'Sesi terkunci';

  @override
  String get save => 'Simpan';

  @override
  String get saveProduct => 'Simpan barang';

  @override
  String get saveRecoveryCode => 'Simpan kode pemulihan';

  @override
  String get saveSettings => 'Simpan pengaturan';

  @override
  String get productStatusUpdated => 'Status barang diperbarui.';

  @override
  String get stock => 'Stok';

  @override
  String get initialStockAndPurchasePrice => 'Stok awal & harga beli';

  @override
  String get initialStock => 'Stok awal';

  @override
  String get minimumStock => 'Stok minimum';

  @override
  String get stockCount => 'Hitung stok fisik';

  @override
  String get stockByReceipt => 'Stok per penerimaan';

  @override
  String get lowStock => 'Stok rendah';

  @override
  String get iHaveSavedIt => 'Sudah saya simpan';

  @override
  String get suppliers => 'Supplier';

  @override
  String get supplierOptional => 'Supplier (opsional)';

  @override
  String get addProduct => 'Tambah barang';

  @override
  String get showPin => 'Tampilkan PIN';

  @override
  String get showArchived => 'Tampilkan arsip';

  @override
  String get dateNotRecorded => 'Tanggal belum dicatat';

  @override
  String get someStockHasNoRecordedExpiryDate =>
      'Tanggal belum dicatat untuk sebagian stok.';

  @override
  String get expiryDateYyyyMmDdOptional =>
      'Tanggal kedaluwarsa yyyy-MM-dd (opsional)';

  @override
  String get noSupplier => 'Tanpa supplier';

  @override
  String get cannotUndo => 'Tidak dapat diurungkan.';

  @override
  String get myStore => 'Toko saya';

  @override
  String get total => 'Total';

  @override
  String get close => 'Tutup';

  @override
  String get closeThisDialogAndEnterYourPin =>
      'Tutup dialog dan masukkan PIN kembali.';

  @override
  String get changePinOrRecovery => 'Ubah PIN / pemulihan';

  @override
  String get changePinOrRenewRecoveryCode =>
      'Ubah PIN / perbarui kode pemulihan';

  @override
  String get editProduct => 'Ubah barang';

  @override
  String get editRecord => 'Ubah data';

  @override
  String get receiptFooterOptional => 'Ucapan pada struk (opsional)';

  @override
  String get undo => 'Urungkan';

  @override
  String get whatsappOrPhoneOptional => 'WA / telepon (opsional)';

  @override
  String get storeTimeZoneEGAsiaJakarta =>
      'Zona waktu toko, contoh Asia/Jakarta';

  @override
  String get productNotFound => 'Barang tidak ditemukan.';

  @override
  String get productIsArchivedRestoreItFirst =>
      'Barang diarsipkan. Pulihkan dahulu.';

  @override
  String get categoryOrSupplierUnavailableSelectAgain =>
      'Kategori atau supplier tidak tersedia. Pilih kembali.';

  @override
  String get productNameIsRequired => 'Nama barang wajib diisi.';

  @override
  String get codeOrBarcodeBelongsToAnArchived =>
      'Kode atau barcode dimiliki barang arsip. Pulihkan barang tersebut atau gunakan kode lain.';

  @override
  String get codeOrBarcodeIsAlreadyUsedBy =>
      'Kode atau barcode sudah digunakan barang lain.';

  @override
  String get purchasePriceIsRequiredForInitialStock =>
      'Harga beli wajib untuk stok awal.';

  @override
  String get datedStockRemainsHandleItBeforeDisabling =>
      'Masih ada stok bertanggal kedaluwarsa. Tangani stok itu sebelum menonaktifkan pemantauan.';

  @override
  String get productChangedReloadBeforeSaving =>
      'Barang sudah berubah. Muat ulang sebelum menyimpan.';

  @override
  String get productChangedReloadFirst =>
      'Barang berubah. Muat ulang terlebih dahulu.';

  @override
  String get cannotUndoTheTimeLimitPassedOr =>
      'Perubahan tidak dapat diurungkan karena sudah lewat atau ada perubahan lain.';

  @override
  String get stockRemainsArchivingIsRefused =>
      'Stok masih tersisa. Arsip ditolak.';

  @override
  String get invalidOperationIdentifier => 'Identitas operasi tidak valid.';

  @override
  String get operationIdentifierAlreadyUsedForDifferentData =>
      'Identitas operasi sudah digunakan untuk data berbeda.';

  @override
  String get enableExpiryTrackingBeforeRecordingDates =>
      'Aktifkan pantau kedaluwarsa sebelum mencatat tanggal.';

  @override
  String get stockChangedRetryWithCurrentData =>
      'Stok sudah berubah. Coba ulang dari data terbaru.';

  @override
  String get correctionReasonIsRequired => 'Alasan koreksi wajib diisi.';

  @override
  String get receiptCannotBeReversedThroughThisFlow =>
      'Penerimaan tidak dapat dibalik melalui alur ini.';

  @override
  String get receiptAlreadyReversed => 'Penerimaan sudah dibalik.';

  @override
  String get stockCountReasonIsRequired => 'Alasan stok opname wajib diisi.';

  @override
  String get physicalQuantityAlreadyMatchesTheRecord =>
      'Jumlah fisik sudah sama dengan catatan.';

  @override
  String get purchasePriceIsRequiredWhenAddingTo =>
      'Harga beli wajib ketika menambah stok kosong.';

  @override
  String get stockRemovalReasonIsRequired => 'Alasan pengeluaran wajib diisi.';

  @override
  String get insufficientBatchQuantity => 'Jumlah batch tidak mencukupi.';

  @override
  String get batchListChangedReload => 'Daftar batch berubah. Muat ulang.';

  @override
  String get nameIsRequired => 'Nama wajib diisi.';

  @override
  String get recordUnavailableReload => 'Data tidak tersedia. Muat ulang.';

  @override
  String get recordNotFound => 'Data tidak ditemukan.';

  @override
  String get historyFilterChangedReload =>
      'Filter riwayat berubah. Muat ulang.';

  @override
  String get filterChangedReloadList => 'Filter berubah. Muat ulang daftar.';

  @override
  String get managementSessionLockedEnterPinAgain =>
      'Sesi pengelolaan terkunci. Masukkan PIN kembali.';

  @override
  String get pinMustContainFourDigits => 'PIN harus empat digit.';

  @override
  String get pinConfirmationDoesNotMatch => 'Konfirmasi PIN tidak sama.';

  @override
  String get storeNameIsRequired => 'Nama toko wajib diisi.';

  @override
  String get createAManagementPinFirst =>
      'Buat PIN pengelolaan terlebih dahulu.';

  @override
  String get unsupportedPinConfiguration => 'Konfigurasi PIN tidak didukung.';

  @override
  String get pinOrRecoveryCodeDoesNotMatch =>
      'PIN atau kode pemulihan tidak cocok.';

  @override
  String get sessionLockedEnterPinAgain =>
      'Sesi dikunci. Masukkan PIN kembali.';

  @override
  String get pinChangeIsInProgress => 'Perubahan PIN sedang berjalan.';

  @override
  String get unknownTimeZoneExampleAsiaJakarta =>
      'Zona waktu tidak dikenal. Contoh: Asia/Jakarta.';

  @override
  String get priceChange => 'Perubahan harga';

  @override
  String get undoPrice => 'Urungkan harga';

  @override
  String get language => 'Bahasa';

  @override
  String get operationFailed =>
      'Operasi gagal. Coba lagi atau periksa penyimpanan perangkat.';

  @override
  String get currencyConversionRequired =>
      'Mata uang tidak dapat diganti karena sudah ada data keuangan. Penggantian memerlukan migrasi/konversi khusus.';

  @override
  String get currency => 'Mata uang';

  @override
  String get currencyMismatch =>
      'Mata uang nominal berbeda dari mata uang toko.';

  @override
  String get currencyScaleHelp =>
      'IDR memakai rupiah bulat. USD, MYR dan EUR memakai dua desimal. Bahasa tidak mengubah mata uang.';

  @override
  String get rupiahCurrency => 'IDR · Rupiah Indonesia';

  @override
  String get dollarCurrency => 'USD · Dolar Amerika';

  @override
  String get ringgitCurrency => 'MYR · Ringgit Malaysia';

  @override
  String get euroCurrency => 'EUR · Euro';

  @override
  String retryAfterSeconds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count detik',
      one: '1 detik',
    );
    return 'Coba lagi dalam $_temp0.';
  }

  @override
  String expiredUnits(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unit kedaluwarsa',
      one: '1 unit kedaluwarsa',
    );
    return '$_temp0';
  }

  @override
  String stockSummary(int physical, int saleable, int expired) {
    return 'Stok fisik $physical • Layak jual $saleable • Kedaluwarsa $expired';
  }

  @override
  String productSummary(String price, int physical, int saleable) {
    return '$price • Stok $physical • Layak jual $saleable';
  }

  @override
  String sellingPriceAmount(String amount) {
    return 'Harga jual $amount';
  }

  @override
  String averageCostAmount(String amount) {
    return 'Harga beli rata-rata $amount';
  }

  @override
  String storeCodeValue(String code) {
    return 'Kode $code';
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
      other: '$count unit',
      one: '1 unit',
    );
    return '$_temp0 • $date';
  }

  @override
  String stockChange(int count, String amount) {
    return '$count unit • $amount';
  }

  @override
  String get stockRemainsHandleBeforeArchive =>
      'Masih ada stok. Catat pengeluaran atau stok opname sebelum arsip.';

  @override
  String get stockDependencyBlocksReversal =>
      'Ada pergerakan stok berikutnya. Gunakan stok opname atau pengeluaran yang benar.';

  @override
  String get batchReconciliationRequired =>
      'Stok batch tidak cocok. Perlu pemeriksaan catatan.';

  @override
  String get categoryStillUsed =>
      'Kategori masih digunakan. Pindahkan barang ke kategori lain terlebih dahulu.';

  @override
  String get pinAlreadyConfigured =>
      'PIN sudah dibuat. Gunakan ubah PIN atau kode pemulihan.';

  @override
  String get listLoadFailed => 'Daftar gagal dimuat. Coba lagi.';

  @override
  String get loading => 'Memuat…';

  @override
  String get addCategory => 'Tambah kategori';

  @override
  String get addSupplier => 'Tambah supplier';

  @override
  String get insufficientStock => 'Jumlah stok tidak mencukupi.';

  @override
  String get insufficientSaleableStock => 'Stok layak jual tidak mencukupi.';

  @override
  String get indonesianLanguage => 'ID · Bahasa Indonesia';

  @override
  String get englishLanguage => 'EN · English';

  @override
  String get m3DraftUnavailable => 'Draft tidak tersedia atau sudah selesai.';

  @override
  String get m3DraftChanged =>
      'Daftar belanja berubah. Periksa kembali sebelum melanjutkan.';

  @override
  String get m3UndoExpired =>
      'Tidak dapat mengurungkan: waktu habis atau daftar belanja sudah berubah.';

  @override
  String get m3SaleUnavailable => 'Penjualan tidak tersedia.';

  @override
  String get m3AttemptChanged =>
      'Upaya ini sudah tersimpan dengan rincian berbeda. Buka hasil tersimpan.';

  @override
  String get m3AmbiguousCode =>
      'Kode cocok dengan lebih dari satu barang. Pilih barang dari hasil pencarian.';

  @override
  String get checkoutBeforeCashRounding => 'Total sebelum pembulatan tunai';

  @override
  String get checkoutPreviousTotal => 'Total sebelumnya';

  @override
  String get checkoutUpdatedTotal => 'Total baru';

  @override
  String get checkoutPriceDifference => 'Selisih';

  @override
  String get checkoutReviewReceivedPayment =>
      'Cocokkan kembali pembayaran yang benar-benar diterima dengan total baru sebelum menyelesaikan penjualan.';

  @override
  String get returnDebtBefore => 'Sisa piutang sebelum retur';

  @override
  String get returnDebtAfter => 'Sisa piutang setelah retur';

  @override
  String get returnRefundAfterSave =>
      'Pengembalian dana yang harus dibayar setelah disimpan';

  @override
  String get checkoutWaitingDatabase => 'Menunggu proses lain selesai…';

  @override
  String get checkoutSavingTender => 'Menyimpan masukan pembayaran…';

  @override
  String get checkoutPreparingBasket => 'Menyiapkan keranjang untuk membayar…';

  @override
  String get checkoutValidating => 'Memeriksa keranjang dan pembayaran…';

  @override
  String get checkoutSaving => 'Menyimpan penjualan…';

  @override
  String get checkoutCheckingResult => 'Memeriksa hasil penjualan semula…';

  @override
  String get checkoutCheckResult => 'Periksa status penjualan';

  @override
  String get checkoutResultUnknown =>
      'Status penjualan belum jelas. Periksa penjualan semula sebelum menerima pembayaran lagi.';

  @override
  String get checkoutExternalEntered => 'Pembayaran nontunai yang dimasukkan';

  @override
  String get checkoutExternalExcess => 'Nominal di atas tagihan';

  @override
  String get checkoutExternalDiscrepancy =>
      'Cocokkan kelebihan nominal sebelum menyimpan. SkyBee belum mengembalikan dana. Masukkan nominal yang benar-benar digunakan untuk penjualan ini.';

  @override
  String get checkoutNotRecorded =>
      'Penjualan belum tersimpan. Cocokkan uang yang sudah diterima sebelum melanjutkan keranjang ini.';

  @override
  String get m3OperationFailed =>
      'Operasi gagal. Coba kembali; data belanja tetap tersimpan.';

  @override
  String get m3SearchFailed => 'Pencarian gagal. Coba ketik kembali.';

  @override
  String get m3StockChanged => 'Stok berubah. Periksa kembali daftar belanja.';

  @override
  String get m3EmptyCart => 'Tambahkan barang sebelum membayar.';

  @override
  String get m3InvalidPayment =>
      'Periksa nominal pembayaran. Pembayaran sebagian harus lebih dari nol dan kurang dari total.';

  @override
  String get m3PricesChanged => 'Harga barang berubah.';

  @override
  String get m3CustomerUnavailable =>
      'Pelanggan tidak tersedia. Pilih kembali.';

  @override
  String get m3CustomerRequired =>
      'Nama pelanggan wajib untuk pencatatan hutang.';

  @override
  String get m3SaleMovement => 'Penjualan';

  @override
  String get m3PaymentTooLarge =>
      'Pembayaran tidak boleh melebihi saldo hutang.';

  @override
  String get m3PaymentPlanChanged =>
      'Saldo hutang berubah sejak pratinjau. Periksa alokasi pembayaran baru.';

  @override
  String get m3RecoveredSale =>
      'Penjualan tersimpan dipulihkan. Belanja ini sudah selesai.';

  @override
  String get m3SaleSaved => 'Penjualan berhasil disimpan.';

  @override
  String get m3ReceiptNumber => 'Nomor penjualan';

  @override
  String get m3Customer => 'Pelanggan';

  @override
  String get m3Paid => 'Pembayaran dicatat';

  @override
  String get m3RemainingDebt => 'Sisa kasbon';

  @override
  String get m3PrintingLater =>
      'Penjualan tersimpan. Pencetakan struk belum tersedia.';

  @override
  String get m3NextSale => 'Belanja berikutnya';

  @override
  String get m3PaidFull => 'Lunas';

  @override
  String get m3PartialDebt => 'Sebagian hutang';

  @override
  String get m3AllDebt => 'Kasbon semua';

  @override
  String get m3PaidExplanation =>
      'Pembayaran dicatat sebesar total. Uang fisik ditangani di toko.';

  @override
  String get m3PaidAmount => 'Nominal dibayar';

  @override
  String get m3CustomerName => 'Nama pelanggan';

  @override
  String get m3PhoneOptional => 'HP pelanggan (opsional)';

  @override
  String get m3SelectedCustomer => 'Pelanggan yang dipilih akan digunakan.';

  @override
  String get m3ChooseCustomer => 'Pilih pelanggan yang sudah ada jika sesuai.';

  @override
  String get m3NoPhone => 'HP belum dicatat';

  @override
  String get m3CreateSeparateCustomer =>
      'Buat pelanggan baru, meskipun namanya sama';

  @override
  String get m3ConfirmSale => 'Simpan penjualan';

  @override
  String get m3AcceptPricesExplanation =>
      'Harga lama tetap ditampilkan pada daftar belanja. Terima harga terbaru untuk melanjutkan pembayaran.';

  @override
  String get m3AcceptPrices => 'Terima harga terbaru';

  @override
  String get m3ClearSearch => 'Bersihkan pencarian';

  @override
  String get m3Available => 'Stok layak jual';

  @override
  String get m3ClearCart => 'Kosongkan';

  @override
  String get m3ClearCartExplanation =>
      'Hapus seluruh barang dari daftar belanja? Perubahan ini dapat diurungkan selama lima detik jika daftar belum berubah.';

  @override
  String get m3CartRemoved => 'Daftar belanja diperbarui.';

  @override
  String get m3Decrease => 'Kurangi jumlah';

  @override
  String get m3Increase => 'Tambah jumlah';

  @override
  String get m3RemoveItem => 'Hapus barang dari belanja';

  @override
  String get m3Quantity => 'Jumlah barang';

  @override
  String get m3SearchCustomers => 'Cari nama pelanggan (Enter)';

  @override
  String get m3NoDebt => 'Tidak ada hutang aktif.';

  @override
  String get m3LoadMore => 'Muat berikutnya';

  @override
  String get m3PaymentPreview => 'Rincian pembayaran hutang';

  @override
  String get m3OldestFirst =>
      'Pembayaran dialokasikan ke transaksi tertua terlebih dahulu.';

  @override
  String get m3ConfirmPayment => 'Catat pembayaran ini';

  @override
  String get m3RepaymentAmount => 'Nominal pelunasan';

  @override
  String get m3RecordPayment => 'Catat pembayaran';

  @override
  String get m3SaleHistory => 'Riwayat penjualan';

  @override
  String get m3CostSnapshot => 'Modal barang (HPP) tersimpan';

  @override
  String get m3LaterFeatures =>
      'Laporan lengkap, koreksi penjualan, printer, dan backup belum tersedia.';

  @override
  String get m31WholeQuantity =>
      'Masukkan bilangan bulat menggunakan digit 0–9.';

  @override
  String get m31PackRequired =>
      'Isi label dus/box dan jumlah pcs per dus/box, atau kosongkan keduanya.';

  @override
  String get m31WholesalePositive =>
      'Harga grosir harus lebih dari nol. Kosongkan jika tidak tersedia.';

  @override
  String get m31ConflictingInput =>
      'Gunakan satu pilihan unit untuk penerimaan ini.';

  @override
  String get m31WholesaleChange => 'Perubahan harga grosir';

  @override
  String get m31WholesaleUnavailable =>
      'Harga grosir sudah tidak tersedia. Pilih harga eceran atau hapus baris ini sebelum membayar.';

  @override
  String get m31Wholesale => 'Grosir';

  @override
  String get m31WholesalePerBase =>
      'Harga per pcs, berlaku untuk seluruh jumlah pada baris ini.';

  @override
  String get m31UseRetail => 'Gunakan harga eceran';

  @override
  String get m31WholesaleOptional => 'Harga grosir — opsional';

  @override
  String get m31WholesalePrice => 'Harga grosir per pcs';

  @override
  String get m31WholesaleHelp =>
      'Kosong berarti tidak tersedia. Kasir memilih Grosir secara manual; harga ini bukan harga per dus.';

  @override
  String get m31PackOptional => 'Kemasan dus/box — opsional';

  @override
  String get m31PackLabel => 'Label dus/box';

  @override
  String get m31PackSize => 'Jumlah pcs per dus/box';

  @override
  String get m31PackConfigHelp =>
      'Kemasan hanya membantu input Gudang. Mengubah isinya tidak mengubah stok atau riwayat lama. Penjualan tetap per pcs.';

  @override
  String get m31InputUnit => 'Unit input';

  @override
  String get m31BaseUnit => 'Satuan dasar (pcs)';

  @override
  String get m31PackUnit => 'Dus/box';

  @override
  String get m31PackCount => 'Jumlah dus/box';

  @override
  String get m31DigitsHelp =>
      'Gunakan digit 0–9; tanda minus, pecahan, dan notasi ilmiah tidak diterima.';

  @override
  String get m31ReceiptOverride =>
      'Boleh berbeda untuk penerimaan/opname ini; konfigurasi barang tidak berubah.';

  @override
  String get m31PreviewInvalid =>
      'Isi jumlah dan isi kemasan yang valid untuk melihat hasil dalam pcs.';

  @override
  String get m31PurchasePerPack => 'Harga beli per dus/box';

  @override
  String get m31PriceWarning => 'Periksa harga grosir';

  @override
  String get m31AboveRetail =>
      'Harga grosir melebihi harga eceran. Lanjutkan hanya jika sesuai keinginan Anda.';

  @override
  String get m31BelowCost =>
      'Harga grosir di bawah harga beli rata-rata. Penjualan dapat menghasilkan kerugian.';

  @override
  String get m31BaseStock => 'Stok satuan dasar';

  @override
  String get m31Unavailable => 'Tidak tersedia';

  @override
  String get m31Retail => 'Eceran';

  @override
  String get m31ReceiptInput => 'Input penerimaan';

  @override
  String get m31InputPrice => 'Harga beli per unit input';

  @override
  String get m31ReceiptValue => 'Total nilai penerimaan';

  @override
  String get m31LegacyInput =>
      'Unit input penerimaan lama tidak tercatat. Jumlah stok tetap dalam satuan dasar.';

  @override
  String m31ConversionPreview(String count, String size, String total) {
    return '$count dus/box × $size pcs = $total pcs';
  }

  @override
  String get m4Reports => 'Laporan';

  @override
  String get m4NetSales => 'Penjualan bersih';

  @override
  String get m4GrossProfit => 'Laba kotor';

  @override
  String get m4NetPayments => 'Pembayaran bersih periode';

  @override
  String get m4CheckoutPayments => 'Pembayaran saat checkout';

  @override
  String get m4Repayments => 'Pelunasan piutang';

  @override
  String get m4UnknownPayments => 'Pembayaran asal belum diketahui';

  @override
  String get m4CurrentReceivables => 'Piutang pelanggan saat ini';

  @override
  String get m4InventoryValue => 'Nilai persediaan saat ini';

  @override
  String get m4PhysicalStock => 'Jumlah stok fisik saat ini';

  @override
  String get m4ExpiredStock => 'Jumlah kedaluwarsa saat ini';

  @override
  String get m4SalesCount => 'Jumlah penjualan pada periode';

  @override
  String get m4ReturnsCount => 'Jumlah pembatalan pada periode';

  @override
  String get m4SelectPeriod => 'Pilih periode';

  @override
  String get m4ThisMonth => 'Bulan ini';

  @override
  String get m4AllTime => 'Semua waktu';

  @override
  String get m4AllStatuses => 'Semua status';

  @override
  String get m4Active => 'Aktif';

  @override
  String get m4Cancelled => 'Dibatalkan';

  @override
  String get m4Reversal => 'Koreksi transaksi';

  @override
  String get m4SaleEvent => 'Penjualan';

  @override
  String get m4SalesEvents => 'Rincian penjualan';

  @override
  String get m4PaymentLedger => 'Riwayat pembayaran';

  @override
  String get m4AllCustomers => 'Semua pelanggan';

  @override
  String get m4CustomerFilter => 'Filter pelanggan';

  @override
  String get m4NoCustomer => 'Tanpa pelanggan';

  @override
  String get m4PeriodPolicy =>
      'Pembatalan mengurangi angka pada tanggal pembalikan. Pelunasan bukan penjualan baru. Laba kotor belum memperhitungkan biaya operasional.';

  @override
  String get m4CurrentSnapshot =>
      'Piutang adalah saldo saat ini untuk pelanggan yang dipilih. Persediaan adalah kondisi seluruh toko saat ini, terpisah dari periode laporan.';

  @override
  String get m4ReloadStart => 'Muat ulang dari awal';

  @override
  String get m4Reconcile => 'Cocokkan catatan';

  @override
  String get m4Consistent => 'Catatan yang diperiksa sesuai.';

  @override
  String get m4Inconsistent =>
      'Ada catatan yang tidak sesuai. Jangan koreksi dengan menghapus riwayat.';

  @override
  String get m4StockCheck => 'Jumlah stok';

  @override
  String get m4ValueCheck => 'Nilai persediaan';

  @override
  String get m4SaleCheck => 'Rincian penjualan';

  @override
  String get m4BatchCheck => 'Alokasi batch';

  @override
  String get m4PaymentCheck => 'Alokasi pembayaran';

  @override
  String get m4DebtCheck => 'Saldo piutang';

  @override
  String get m4ReturnCheck => 'Catatan barang kembali';

  @override
  String get m4RelationsCheck => 'Relasi catatan';

  @override
  String get m4CancelSale => 'Batalkan penjualan';

  @override
  String get m4CancelPayment => 'Batalkan pembayaran';

  @override
  String get m4Reason => 'Alasan koreksi';

  @override
  String get m4GoodsReturned =>
      'Seluruh barang benar-benar sudah kembali ke toko.';

  @override
  String get m4MoneyHandled =>
      'Pengembalian atau penyesuaian dana yang relevan ditangani di toko; aplikasi hanya membalik catatan.';

  @override
  String get m4CorrectionNotice =>
      'Pembatalan mengoreksi catatan penjualan. Riwayat asli tetap tersimpan. Jika ada pelunasan kasbon sesudah penjualan ini, batalkan pelunasan tersebut terlebih dahulu.';

  @override
  String get m4ConfirmCancellation => 'Konfirmasi pembatalan';

  @override
  String get m4ReasonRequired => 'Isi alasan koreksi.';

  @override
  String get m4ReasonTooLong => 'Alasan maksimal 500 karakter.';

  @override
  String get m4ConfirmMoney =>
      'Konfirmasi penanganan dana di toko terlebih dahulu.';

  @override
  String get m4ConfirmGoods =>
      'Pembatalan penuh memerlukan seluruh barang benar-benar kembali.';

  @override
  String get m4AlreadyCancelled =>
      'Catatan ini sudah dibatalkan. Muat ulang untuk melihat hasilnya.';

  @override
  String get m4ActiveRepayment =>
      'Ada pelunasan lanjutan yang masih aktif. Tinjau dan balik pembayaran itu dahulu jika memang keliru; jangan menghapusnya.';

  @override
  String get m4AnonymousPayment =>
      'Pembayaran ini tidak memiliki pelanggan untuk piutang yang dibuka kembali. Gunakan pembatalan penjualan penuh bila seluruh barang benar-benar kembali.';

  @override
  String get m4PaymentUnavailable =>
      'Pembayaran tidak tersedia atau merupakan catatan pembalik.';

  @override
  String get m4InconsistentData =>
      'Catatan terkait tidak sesuai. Periksa rekonsiliasi; tidak ada koreksi yang disimpan.';

  @override
  String get m4DatasetChanged => 'Data telah berubah. Muat ulang dari awal.';

  @override
  String get m4InvalidPeriod => 'Awal periode harus sebelum akhir periode.';

  @override
  String get m4AggregateTooLarge =>
      'Nilai laporan terlalu besar untuk diproses. Pilih periode yang lebih pendek atau persempit filter.';

  @override
  String get m4LaterFeatures =>
      'Printer, notifikasi, serta backup dan restore tersedia pada tahap berikutnya.';

  @override
  String get m5OperationFailed =>
      'Operasi belum berhasil. Periksa izin, koneksi, atau masuk kembali melalui PIN.';

  @override
  String get m5PermissionDenied =>
      'Izin belum diberikan. Peringatan di dalam aplikasi tetap tersedia.';

  @override
  String get m5Printer => 'Printer Bluetooth';

  @override
  String get m5PrinterHelp =>
      'ESC/POS melalui Bluetooth Classic/SPP. Iware MP-581RL biasanya bernama RPP02N. Profil perlu dikalibrasi pada kertas nyata. Masuk kembali melalui PIN setelah dialog izin Android bila terkunci.';

  @override
  String get m5Paired => 'Perangkat berpasangan';

  @override
  String get m5Discover => 'Cari perangkat';

  @override
  String get m5Pair => 'Pasangkan';

  @override
  String get m5PairRequested =>
      'Permintaan pasangan dikirim ke Android; periksa dialog lalu muat perangkat berpasangan.';

  @override
  String get m5SavedPrinters => 'Printer tersimpan';

  @override
  String get m5FirstPage => 'Muat awal';

  @override
  String get m5NextPage => 'Halaman berikutnya';

  @override
  String get m5PrintableDots => 'Lebar area cetak (dots)';

  @override
  String get m5LeftDots => 'Margin kiri (dots)';

  @override
  String get m5RightDots => 'Margin kanan (dots)';

  @override
  String get m5ShiftDots => 'Pergeseran horizontal (dots)';

  @override
  String get m5Feed => 'Ruang kosong akhir struk (0–8 baris)';

  @override
  String get m5TopFeed => 'Ruang kosong sebelum header (0–8 baris)';

  @override
  String get m5Protocol => 'Bahasa perintah printer';

  @override
  String get m5ProtocolRaster => 'ESC/POS Raster (umum)';

  @override
  String get m5ProtocolColumn => 'ESC/POS Kolom (alternatif)';

  @override
  String get m5ProtocolTspl => 'TSPL (kertas gulung)';

  @override
  String get m5ProtocolCpcl => 'CPCL (kertas gulung)';

  @override
  String get m5ProtocolHelp =>
      'Pilih sesuai mode printer atau panduan pabrik, lalu Simpan. Penggantian mode firmware tidak otomatis. TSPL/CPCL memakai kertas gulung 203 dpi; pilih tinggi halaman sesuai kemampuan printer. Uji cetak untuk memastikan hasil kertas.';

  @override
  String get m5PageRows => 'Tinggi halaman maksimum (128–4096 dot)';

  @override
  String get m5TopFeedDecrease => 'Kurangi ruang kosong sebelum header';

  @override
  String get m5TopFeedIncrease => 'Tambah ruang kosong sebelum header';

  @override
  String get m5FeedDecrease => 'Kurangi ruang kosong akhir struk';

  @override
  String get m5FeedIncrease => 'Tambah ruang kosong akhir struk';

  @override
  String get m5GeometryHelp =>
      '203 DPI: 8 dots sekitar 1 mm. Lebar kertas berbeda dari area cetak. Pergeseran harus tetap di dalam area yang aman; -4 mm dari OpenLabel bukan default semua printer. Header/footer diatur pada pengaturan toko.';

  @override
  String get m5Bold => 'Teks tebal';

  @override
  String get m5Logo => 'Cetak logo bila tersedia';

  @override
  String get m5HeaderAlign => 'Perataan header';

  @override
  String get m5FooterAlign => 'Perataan footer';

  @override
  String get m5AlignLeft => 'Kiri';

  @override
  String get m5AlignCenter => 'Tengah';

  @override
  String get m5AlignRight => 'Kanan';

  @override
  String get m5ResetTemplate => 'Reset template profil';

  @override
  String get m5Preview => 'Pratinjau';

  @override
  String get m5ProfileInvalid =>
      'Geometri atau ukuran template tidak valid. Periksa area cetak dan margin.';

  @override
  String get m5PrinterSaved => 'Profil printer disimpan.';

  @override
  String get m5TestPrint => 'Cetak UJI COBA';

  @override
  String get m5ForgetPrinter => 'Lupakan dari aplikasi';

  @override
  String get m5PrinterForgotten => 'Pilihan printer dihapus dari aplikasi.';

  @override
  String get m5Disconnect => 'Putuskan';

  @override
  String get m5Disconnected => 'Koneksi diputuskan.';

  @override
  String get m5PrintReceipt => 'Cetak struk';

  @override
  String get m5PrintCopy => 'Cetak SALINAN';

  @override
  String get m5DataSent => 'Data dikirim. Periksa hasil kertas pada printer.';

  @override
  String get m5DeliveryUnknown =>
      'Hasil pengiriman tidak pasti. Periksa printer dahulu; cetak SALINAN hanya jika diperlukan.';

  @override
  String get m5NotSent =>
      'Data belum terkirim. Periksa printer dan koneksinya.';

  @override
  String get m5PrintPrepared => 'Pekerjaan cetak disiapkan.';

  @override
  String get m5PrintSetupRequired =>
      'Printer belum siap. Buka Pengaturan printer. Penjualan tetap tersimpan.';

  @override
  String get m5ScanCancelled => 'Pencarian dibatalkan.';

  @override
  String get m5ScanTimedOut =>
      'Batas waktu pencarian tercapai; hasil yang ditemukan ditampilkan.';

  @override
  String get m5ScanFinished => 'Pencarian selesai.';

  @override
  String get m5Alerts => 'Peringatan persediaan';

  @override
  String get m5AlertsHelp =>
      'Peringatan stok mengikuti batas minimum barang. Kedaluwarsa dihitung dari batch tersisa dan tanggal toko. Notifikasi bersifat best effort; ketuk untuk membuka daftar melalui PIN.';

  @override
  String get m5ExpiryDays => 'Pengingat sebelum kedaluwarsa (hari, 0–365)';

  @override
  String get m5Notifications => 'Aktifkan notifikasi persediaan';

  @override
  String get m5SettingsSaved => 'Pengaturan disimpan.';

  @override
  String get m5NoAlerts => 'Tidak ada peringatan aktif.';

  @override
  String get m5Expiry => 'Kedaluwarsa';

  @override
  String get m5Saleable => 'Stok layak jual';

  @override
  String get m5Minimum => 'Minimum';

  @override
  String get m5Backup => 'Backup & Google Drive';

  @override
  String get m5BackupHelp =>
      'Backup berisi data toko dan logo dalam arsip terenkripsi. Ekspor melalui pemilih berkas Android untuk menyimpan salinan di luar aplikasi. Pemulihan mengganti seluruh data aktif. Setelah dialog Android, masuk kembali melalui PIN untuk melanjutkan.';

  @override
  String get m5RecoveryConfigured => 'Kode recovery backup sudah disiapkan.';

  @override
  String get m5RecoveryRequired =>
      'Siapkan dan simpan kode recovery sebelum membuat backup.';

  @override
  String get m5GenerateCode => 'Siapkan kode baru';

  @override
  String get m5ShowCode => 'Tampilkan kode tersimpan';

  @override
  String get m5CopyCode => 'Salin ke papan klip';

  @override
  String get m5CodeCopied =>
      'Kode recovery disalin tanpa spasi atau tanda hubung.';

  @override
  String get m5CodeCopyFailed =>
      'Kode belum disalin. Tampilkan kode lengkap dan coba lagi saat aplikasi aktif.';

  @override
  String get m5RecoveryCodeHelp =>
      '24 kata English ini mewakili kunci cadangan 256-bit. Simpan urutannya di tempat aman. Kode hex lama tetap diterima. Kunci cadangan berbeda dari kode pemulihan PIN.';

  @override
  String get m5ConfirmRecoveryCode => 'Masukkan ulang kode yang disimpan';

  @override
  String get m5CodeStored =>
      'Saya telah menyimpan salinan kode di tempat yang dapat saya akses kembali.';

  @override
  String get m5SaveRecoveryCode => 'Konfirmasi dan simpan kode';

  @override
  String get m5LocalBackups => 'Backup lokal terenkripsi';

  @override
  String get m5CreateBackup => 'Buat backup lokal';

  @override
  String get m5Export => 'Ekspor berkas';

  @override
  String get m5SelectRestore => 'Pilih untuk pemulihan';

  @override
  String get m5Restore => 'Pulihkan backup';

  @override
  String get m5ChooseArchive => 'Pilih arsip dari berkas';

  @override
  String get m5ArchiveSelected =>
      'Arsip dipilih. Masuk kembali melalui PIN jika diminta, lalu validasi dengan kode recovery arsip tersebut.';

  @override
  String get m5RecoveryCode => 'Kode recovery backup';

  @override
  String get m5ValidateArchive => 'Validasi arsip';

  @override
  String get m5RestoreWarning =>
      'Seluruh data aktif termasuk draft lokal akan diganti oleh isi backup. Safety backup terenkripsi wajib berhasil terlebih dahulu. PIN setelah pemulihan mengikuti backup yang dipilih. Google, backup otomatis, notifikasi, dan pilihan printer perlu diatur kembali; tidak ada cetak otomatis.';

  @override
  String get m5ReplaceAndDrafts =>
      'Saya menyetujui penggantian seluruh data dan draft lokal dengan isi backup yang dipilih.';

  @override
  String get m5RestoreFinalConfirmation =>
      'Lanjutkan pemulihan penuh sekarang?';

  @override
  String get m5Confirm => 'Konfirmasi';

  @override
  String get m5GoogleDrive => 'Google Drive opsional';

  @override
  String get m5DriveHelp =>
      'Hanya folder data aplikasi di akun yang dipilih. Bukan sinkronisasi stok. Upload manual mengirim arsip terenkripsi; otomatis memerlukan persetujuan terpisah. Tujuh backup berhasil dipertahankan untuk toko dan asal instalasi yang sama. OAuth Testing dapat meminta login ulang sekitar tujuh hari.';

  @override
  String get m5TargetAccount => 'Akun tujuan';

  @override
  String get m5ChooseAccount => 'Pilih atau ganti akun Google';

  @override
  String get m5PendingAccount => 'Pilihan akun belum disimpan';

  @override
  String get m5UseAccount => 'Gunakan akun ini';

  @override
  String get m5AutomaticBackup => 'Backup Drive otomatis';

  @override
  String get m5AutomaticBackupHelp =>
      'Mengikuti waktu yang diatur menurut zona waktu toko. Jaringan, Doze, dan batas perangkat dapat menunda pekerjaan latar belakang.';

  @override
  String get m5AutomaticConsent =>
      'Izinkan pengiriman arsip toko terenkripsi secara otomatis ke akun tujuan yang ditampilkan?';

  @override
  String get m5UploadNow => 'Backup ke Drive sekarang';

  @override
  String get m5DriveVersions => 'Versi backup Drive';

  @override
  String get m5Refresh => 'Muat ulang status';

  @override
  String get m5CodeSaved => 'Kode recovery backup disimpan.';

  @override
  String get m5LocalBackupReady =>
      'Backup lokal tervalidasi tersedia. Ekspor berkas untuk menyimpan salinan di luar aplikasi.';

  @override
  String get m5ExportVerified =>
      'Berkas ekspor ditulis dan diverifikasi kembali.';

  @override
  String get m5Cancelled => 'Dibatalkan.';

  @override
  String get m5ArchiveValidated =>
      'Arsip terautentikasi dan data tervalidasi. Periksa metadata sebelum pemulihan.';

  @override
  String get m5RestoreComplete =>
      'Pemulihan selesai. Gunakan PIN dari backup untuk membuka Kelola.';

  @override
  String get m5RestoreOutcomeCheck =>
      'Pemulihan belum dapat dinyatakan selesai. Data aktif dibuka kembali; periksa status dan isi toko sebelum melanjutkan.';

  @override
  String get m5AccountPending =>
      'Pilihan akun siap. Masuk kembali melalui PIN lalu konfirmasi akun tujuan.';

  @override
  String get m5AccountConnected =>
      'Akun tujuan disimpan. Backup otomatis masih nonaktif.';

  @override
  String get m5DriveBackupReady => 'Upload arsip Drive sudah diverifikasi.';

  @override
  String get m5DriveNeedsAuth =>
      'Google memerlukan otorisasi ulang. Pilih akun melalui layar ini; worker tidak akan membuka dialog login.';

  @override
  String get m5DriveConsentChanged =>
      'Operasi dihentikan karena akun atau persetujuan berubah.';

  @override
  String get m5DriveAccountMismatch =>
      'Identitas akun tidak cocok. Pilih dan konfirmasi kembali akun tujuan.';

  @override
  String get m5DriveQuota => 'Ruang Google Drive tidak mencukupi.';

  @override
  String get m5DriveOffline =>
      'Jaringan belum tersedia atau batas waktu tercapai. Coba kembali.';

  @override
  String get m5DriveFailed =>
      'Operasi Drive belum selesai. Periksa jaringan, otorisasi, dan konfigurasi akun.';

  @override
  String get m5DriveApiNotEnabled =>
      'Google Drive API belum aktif atau dinonaktifkan pada project Google Cloud aplikasi. Aktifkan API tersebut pada project yang memiliki client OAuth, lalu coba lagi.';

  @override
  String get m5DriveForbidden =>
      'Google Drive menolak akses. Periksa izin data Drive aplikasi dan konfigurasi project Google Cloud. Akun dalam daftar pengguna uji saja belum menjamin akses API.';

  @override
  String get m5ArchiveRejected =>
      'Kode atau arsip tidak valid, rusak, atau tidak dapat dibaca. Data aktif tidak diganti.';

  @override
  String get m5CodeRotationWarning =>
      'Kode baru berlaku untuk backup berikutnya. Simpan kode lama untuk membuka backup yang sudah dibuat. Lanjutkan?';

  @override
  String get m5DatabaseKeyMissing =>
      'Kunci keamanan untuk membuka data toko tidak ditemukan. SkyBee belum membuat toko baru. Jika memiliki cadangan yang sudah diperiksa, pulihkan di pemasangan lain.';

  @override
  String get m5DatabaseKeyUnavailable =>
      'Perangkat tidak dapat membuka kunci keamanan data toko. SkyBee belum membuat toko baru.';

  @override
  String get m5DatabaseUnlockFailed =>
      'Data toko tidak dapat dibuka dengan kunci keamanan perangkat. Berkas toko masih ada. Periksa penyimpanan perangkat dan cadangan yang tersedia.';

  @override
  String get m5EncryptedExportFailed =>
      'Ekspor terenkripsi gagal. Sumber data dipertahankan.';

  @override
  String get m5DatabaseInUse =>
      'Data toko masih digunakan. Tunggu proses lain selesai, lalu coba lagi.';

  @override
  String get m5PrintSending => 'Sedang mengirim data cetak';

  @override
  String get m5BackupRunning => 'Berjalan';

  @override
  String get m5BackupFailed => 'Belum berhasil';

  @override
  String get m5BackupSuccess => 'Berhasil';

  @override
  String get m5ChooseLogo => 'Pilih logo toko';

  @override
  String get m5ApplyLogo => 'Gunakan logo terpilih';

  @override
  String get m5RemoveLogo => 'Sembunyikan logo toko';

  @override
  String get m5ReceiptPreview => 'Pratinjau struk';

  @override
  String get m5HideCode => 'Sembunyikan kode pemulihan';

  @override
  String get m5LastAutomaticFailure =>
      'Kegagalan percobaan otomatis terakhir di perangkat ini';

  @override
  String get m5AutomaticFailureHistoryHelp =>
      'Status ini adalah catatan perangkat dan dapat berasal dari akun tujuan sebelumnya.';

  @override
  String get m5LastAttempt => 'Percobaan backup terakhir';

  @override
  String get m5LastSuccess => 'Backup berhasil terakhir';

  @override
  String get m5NextTarget => 'Target backup berikutnya (waktu toko)';

  @override
  String get m5NotScheduled => 'Belum terjadwal';

  @override
  String get m5RunRunning => 'Sedang diproses';

  @override
  String get m5RunCompleted => 'Berhasil diverifikasi';

  @override
  String get m5RunFailed => 'Gagal; belum menjadi backup berhasil';

  @override
  String get m5RunUnknown => 'Status perlu diperiksa';

  @override
  String get m5RestoreContents => 'Isi arsip dan identitas toko';

  @override
  String get m5RestoreCurrent => 'Toko saat ini';

  @override
  String get m5LogoSize => 'Ukuran logo dalam area cetak';

  @override
  String get m5LineGap => 'Jarak antarbaris';

  @override
  String get m5DatabaseNewerSchema =>
      'Data toko ini memerlukan versi SkyBee yang lebih baru. Data toko tidak diganti.';

  @override
  String get m5CopyWarning =>
      'Periksa kertas yang sudah keluar. Data terkirim tidak menjamin hasil cetak, dan cetak ulang bisa menghasilkan struk rangkap. Lanjutkan sebagai SALINAN?';

  @override
  String get m5OpenSourceLicenses => 'Lisensi perangkat lunak';

  @override
  String get m5Connect => 'Hubungkan';

  @override
  String get m5Connecting => 'Menghubungkan printer…';

  @override
  String get m5Connected => 'Terhubung ke printer';

  @override
  String get m5ConnectionFailed =>
      'Koneksi printer gagal. Periksa printer dan coba lagi.';

  @override
  String get m5ConnectionNotChecked => 'Koneksi printer belum diperiksa';

  @override
  String get m5CheckConnection => 'Periksa koneksi';

  @override
  String get m5BluetoothUnavailable =>
      'Bluetooth tidak tersedia pada perangkat ini';

  @override
  String get m5BluetoothDisabled =>
      'Bluetooth mati. Aktifkan melalui pengaturan perangkat.';

  @override
  String get m5BluetoothPermissionHelp =>
      'Izin perangkat sekitar (lokasi pada Android lama) diperlukan saat memakai printer. Jika dialog izin tidak muncul lagi, periksa izin aplikasi di Pengaturan Android.';

  @override
  String get driveRetryLimitReached =>
      'Backup otomatis dihentikan setelah tiga percobaan gagal. Periksa koneksi dan coba backup manual. Jadwal hari berikutnya tetap aktif.';

  @override
  String get m5PrinterPermissionDenied =>
      'Izin Bluetooth belum diberikan. Izinkan Perangkat di sekitar (Lokasi pada Android lama) melalui pengaturan Android aplikasi ini, lalu coba lagi.';

  @override
  String get m5ExportNameTitle => 'Nama berkas ekspor';

  @override
  String get m5ExportNameLabel => 'Nama berkas';

  @override
  String get m5ExportNameHelp =>
      'Ekstensi .kasirbackup ditambahkan otomatis. Pilih lokasi pada langkah berikutnya.';

  @override
  String get m5ExportNameInvalid =>
      'Nama tidak valid. Hindari tanda pemisah folder dan karakter khusus; panjang maksimum 128 karakter termasuk ekstensi.';

  @override
  String get m5ExportChooseLocation => 'Lanjut';

  @override
  String get m5DriveArchiveList => 'Arsip Drive akun tujuan';

  @override
  String get m5DriveArchiveEmpty => 'Tidak ada arsip Drive pada halaman ini.';

  @override
  String get m5RunHistoryTitle => 'Riwayat backup di perangkat ini';

  @override
  String get m5RunHistoryHelp =>
      'Catatan pengiriman ke Drive untuk semua akun di perangkat ini. Arsip lama dapat terhapus oleh retensi; riwayat tetap disimpan.';

  @override
  String get m5RunCurrentAccount => 'Akun tujuan saat ini';

  @override
  String get m5RunOtherAccount => 'Akun tujuan lain atau sebelumnya';

  @override
  String get m5RunUnknownAccount => 'Akun tujuan tidak tercatat';

  @override
  String get m51Attributes => 'Atribut barang opsional';

  @override
  String get m51Size => 'Berat / volume';

  @override
  String get m51SizeHelp =>
      'Maks. 3 desimal, tanpa pemisah ribuan. Contoh: 0,5';

  @override
  String get m51Unit => 'Satuan ukuran';

  @override
  String get m51NoUnit => 'Tanpa satuan';

  @override
  String get m51Liter => 'liter';

  @override
  String get m53Ons => 'ons (100 g)';

  @override
  String get m53LastPurchaseReminder =>
      'Harga ini diambil dari pembelian terakhir. Periksa dan ubah jika harga saat ini berbeda.';

  @override
  String get m53ReceiptReferenceHint =>
      'Biaya acuan, bukan harga pembelian terakhir. Periksa harga saat ini.';

  @override
  String get m53ReceiptUnknownHint =>
      'Harga pembelian terakhir belum diketahui. Masukkan harga saat ini.';

  @override
  String get m53ReceiptInexactHint =>
      'Harga sebelumnya tidak dapat diisikan tepat untuk satuan ini. Masukkan harga saat ini atau ubah satuan.';

  @override
  String get m53ReceiptOriginalPack =>
      'Ukuran kemasan pada pembelian sebelumnya';

  @override
  String get m53ReceiptQuantityInvalid =>
      'Masukkan jumlah penerimaan berupa bilangan bulat lebih dari 0.';

  @override
  String get m53ReceiptPackInvalid =>
      'Masukkan isi kemasan berupa bilangan bulat lebih dari 0.';

  @override
  String get m53ReceiptCostRequired =>
      'Masukkan harga pembelian untuk satuan yang dipilih.';

  @override
  String get m53ReceiptCostInvalid =>
      'Masukkan harga pembelian yang sah untuk satuan yang dipilih.';

  @override
  String get m53WarehouseChanged =>
      'Data atau tanggal gudang berubah. Muat ulang daftar.';

  @override
  String get m53WarehouseStockFilter => 'Kondisi stok';

  @override
  String get m53WarehouseAll => 'Semua kondisi';

  @override
  String get m53WarehouseExpired => 'Ada stok / referensi kedaluwarsa';

  @override
  String get m53WarehouseEmpty => 'Stok dilacak habis';

  @override
  String get m53WarehouseRelations =>
      'Filter kategori, rak dan supplier master';

  @override
  String get m53WarehouseReferenceExpired =>
      'Tanggal acuan kedaluwarsa; jumlah fisik tidak dilacak';

  @override
  String get m53MasterSupplierHelp =>
      'Supplier master opsional untuk pengelompokan produk. Supplier pada setiap penerimaan dicatat terpisah.';

  @override
  String get m53CategoryLongPress =>
      'Tekan lama untuk mengubah nama kategori; tombol edit juga tersedia.';

  @override
  String get m51Shelf => 'Letak rak';

  @override
  String get m51Note => 'Keterangan barang';

  @override
  String get m51AttributesHelp =>
      'Ukuran hanya keterangan; stok tetap pcs. Rak maks. 80 karakter, keterangan maks. 1.000. Kosongkan nilai dan satuan untuk menghapus ukuran.';

  @override
  String get m51AttributesInvalid =>
      'Isi ukuran positif beserta satuannya (maks. 3 desimal tanpa pemisah ribuan). Periksa batas rak 80 dan keterangan 1.000 karakter.';

  @override
  String get m51Security => 'Keamanan pengelolaan';

  @override
  String get m51FreshAuthentication => 'Autentikasi baru diperlukan';

  @override
  String get m51FreshAuthenticationRequired =>
      'Masuk kembali untuk menyetujui tindakan sensitif ini.';

  @override
  String get m51SystemOperationPending =>
      'Selesaikan atau batalkan dialog sistem yang sedang terbuka.';

  @override
  String get m51UseAppPin => 'Gunakan PIN aplikasi';

  @override
  String get m51UseBiometric => 'Gunakan biometrik kuat';

  @override
  String get m51BiometricUnavailable =>
      'Biometrik Class 3 tidak tersedia atau belum terdaftar. Gunakan PIN aplikasi.';

  @override
  String get m51BiometricCancelled =>
      'Biometrik dibatalkan. Anda dapat memakai PIN aplikasi.';

  @override
  String get m51BiometricLockout =>
      'Biometrik dikunci Android sementara. Gunakan PIN aplikasi atau coba nanti.';

  @override
  String get m51BiometricInvalidated =>
      'Binding biometrik berubah. Masuk dengan PIN dan aktifkan lagi jika diinginkan.';

  @override
  String get m51BiometricHelp =>
      'Opsional, hanya biometrik Class 3. Semua biometrik yang terdaftar pada perangkat dapat dipakai; aplikasi tidak mengenali identitas pemilik/karyawan. PIN aplikasi tetap tersedia. Setelah enrollment berubah atau restore, aktifkan ulang melalui PIN.';

  @override
  String get m51SessionPolicy => 'Kebijakan sesi pengelolaan';

  @override
  String get m51CurrentPolicy => 'Kebijakan efektif';

  @override
  String get m51LegacyPolicy =>
      'Default lama dipertahankan: kunci saat diminimalkan, batas diam 5 menit.';

  @override
  String get m51SessionImmediate => 'Kunci segera saat diminimalkan';

  @override
  String get m51Session1 => '1 menit tidak aktif';

  @override
  String get m51Session5 => '5 menit tidak aktif';

  @override
  String get m51Session15 => '15 menit tidak aktif';

  @override
  String get m51SessionHelp =>
      'Pilihan waktu menghitung ketidakaktifan pengelolaan termasuk di latar belakang; kembali tidak memperpanjang sesi. Kunci segera juga memakai batas diam 5 menit. Dialog aplikasi dibatasi 60 detik; pemilih berkas/akun penuh dapat meminta PIN sekali saat kembali. Kunci layar, restart, kunci manual, perubahan PIN dan restore membatalkan sesi. Kasir tetap terbuka. Grace adalah pilihan kenyamanan dengan risiko akses sementara.';

  @override
  String get m51PrintRecovery => 'Cetak kode pemulihan';

  @override
  String get m51RecoveryPrintWarning =>
      'Kertas berisi rahasia untuk membuka backup. Pastikan printer tujuan ini milik Anda, ambil hasilnya dan simpan terpisah dari arsip/perangkat. Transport dan memori printer tidak dijamin rahasia. Tidak ada pengiriman ulang otomatis.';

  @override
  String get m51RecoveryPrintStoredOnly =>
      'Mencetak kode tersimpan. Untuk kode baru atau rotasi, konfirmasikan dan simpan kode dahulu; cetak tetap opsional.';

  @override
  String get m51RecoveryPrinterRequired =>
      'Pilih dan simpan profil printer melalui Pengaturan printer terlebih dahulu.';

  @override
  String get m51RecoveryPrinterChanged =>
      'Profil printer berubah. Periksa dan konfirmasikan tujuan lagi.';

  @override
  String get m51RecoveryPrintSubmitted =>
      'Data cetak dikirim. Periksa hasil kertas dan seluruh 64 karakter; bytes terkirim belum membuktikan kertas lengkap.';

  @override
  String get m51RecoveryPrintNotSent =>
      'Kode belum dikirim. Periksa printer/koneksi. Cetak ulang memerlukan autentikasi dan konfirmasi baru.';

  @override
  String get m51RecoveryPrintUnknown =>
      'Hasil cetak tidak pasti; sebagian kode mungkin sudah tercetak. Tidak diulang otomatis. Amankan kertas, periksa printer, lalu autentikasi baru jika memilih cetak ulang.';

  @override
  String get m51RecoveryPaperStored =>
      'Saya memeriksa seluruh kode di kertas dan menyimpan salinan secara pribadi.';

  @override
  String get m51ConfirmPaperStored => 'Catat konfirmasi salinan disimpan';

  @override
  String get m51RecoveryCopyStored =>
      'Konfirmasi salinan disimpan dicatat, tanpa menyimpan isi salinan.';

  @override
  String get m51PrinterTitle => 'Printer Bluetooth / USB';

  @override
  String get m51UsbHelp =>
      'USB OTG memerlukan USB Host, kabel data, daya, dan printer ESC/POS kelas printer USB. Pilih perangkat sebelum meminta izin. USB serial vendor belum didukung. Jangan mencabut kabel saat mengirim; pengiriman gagal tidak dicetak ulang otomatis.';

  @override
  String get m51UsbLoad => 'Muat perangkat USB';

  @override
  String get m51UsbEmpty =>
      'Tidak ada printer USB kelas 7/1 yang didukung terdeteksi. Periksa OTG, kabel data dan daya.';

  @override
  String get m51UsbSelect =>
      'Pilih printer USB lalu tekan Hubungkan untuk meminta izin perangkat itu saja.';

  @override
  String get m51UsbTemporary =>
      'Identitas sementara: printer tanpa nomor seri unik perlu dipilih kembali setelah kabel dilepas atau aplikasi dimulai ulang. Profil lama tidak dihubungkan otomatis ke printer yang mirip.';

  @override
  String get m51UsbUnavailable =>
      'USB Host tidak tersedia. Kasir dan Bluetooth tetap dapat digunakan.';

  @override
  String get m51UsbPermissionDenied =>
      'Izin USB belum diberikan atau proses izin terhenti. Masuk kembali melalui PIN jika terkunci. Gunakan Coba izin USB lagi hanya untuk meminta ulang secara sengaja.';

  @override
  String get m51UsbRetryPermission => 'Coba izin USB lagi';

  @override
  String get m51UsbSelectAgain =>
      'Printer USB terlepas, identitas berubah atau tidak unik. Muat perangkat dan pilih kembali; tidak ada cetak ulang otomatis.';

  @override
  String get m51UsbBusy =>
      'Interface printer USB sedang dipakai atau tidak dapat dibuka tanpa mengambil alih driver. Tutup koneksi aplikasi lain lalu coba secara eksplisit.';

  @override
  String get m51UsbFailed =>
      'Operasi USB belum berhasil. Periksa daya, OTG, kabel data, izin dan kompatibilitas printer. Tidak ada cetak ulang otomatis.';

  @override
  String get m51Tender => 'Uang diterima';

  @override
  String get m51Applied => 'Pembayaran diterapkan';

  @override
  String get m51Change => 'Kembalian';

  @override
  String get m51Numpad => 'Numpad';

  @override
  String get m51QuickCash => 'Uang cepat';

  @override
  String get m51ExactCash => 'Uang pas';

  @override
  String get m51TenderRequired =>
      'Isi uang diterima, pilih Uang pas, atau pilih Hutang seluruhnya.';

  @override
  String get m51Backspace => 'Hapus satu angka';

  @override
  String get m51ClearTender => 'Bersihkan nominal';

  @override
  String get m51ConfirmTender => 'Konfirmasi nominal';

  @override
  String get m51QuickSettings => 'Nominal uang cepat';

  @override
  String get m51ResetQuick => 'Reset nominal bawaan';

  @override
  String get m51Export => 'Ekspor laporan';

  @override
  String get m51ExportPolicy =>
      'Ekspor seluruh periode dan filter pelanggan yang dipilih. Persediaan dan piutang adalah snapshot saat ini, bukan posisi historis. Berkas berisi data toko. CSV UTF-8: impor barcode, ID dan nominal sebagai teks agar presisi terjaga; teks berisiko formula diawali apostrof. Bukan formulir pajak resmi.';

  @override
  String get m51ExportRows => 'Baris disiapkan';

  @override
  String get m51ExportCreate => 'Siapkan dan pilih lokasi';

  @override
  String get m51ExportSelected =>
      'Lokasi dipilih. Masuk kembali melalui PIN bila diminta, lalu tekan Tulis berkas. Lokasi berlaku dua menit.';

  @override
  String get m51ExportWrite => 'Tulis berkas';

  @override
  String get m51ExportVerified => 'Laporan ditulis dan diverifikasi kembali.';

  @override
  String get m51ExportFailed =>
      'Ekspor belum selesai. Periksa sesi PIN, ruang penyimpanan dan lokasi. Pilih kembali bila lokasi kedaluwarsa.';

  @override
  String get m51MaintenancePolicy =>
      'Pemeliharaan ruang dijadwalkan setelah backup valid, saat perangkat idle dan mengisi daya. Dilewati bila manfaat kecil, sibuk, atau ruang tidak cukup. Tidak menghapus riwayat.';

  @override
  String get m51MaintenanceStatus => 'Pemeliharaan ruang';

  @override
  String get m51MaintenanceAttempt => 'Percobaan terakhir';

  @override
  String get m51MaintenanceSuccess => 'Berhasil terakhir';

  @override
  String get m51Space_databaseBusy =>
      'Database sedang digunakan; pemeliharaan dilewati.';

  @override
  String get m51Space_none => 'Belum dijadwalkan';

  @override
  String get m51Space_pending => 'Menunggu kondisi idle';

  @override
  String get m51Space_running => 'Sedang berjalan';

  @override
  String get m51Space_success => 'Berhasil';

  @override
  String get m51Space_skipped => 'Dilewati';

  @override
  String get m51Space_error => 'Belum berhasil';

  @override
  String get m51Space_cooldown => 'Masih dalam jeda pemeliharaan.';

  @override
  String get m51Space_interrupted =>
      'Proses sebelumnya terhenti; menunggu backup valid berikutnya.';

  @override
  String get m51Space_lowBenefit =>
      'Ruang kosong yang dapat direklamasi belum cukup besar.';

  @override
  String get m51Space_insufficientSpace => 'Ruang sementara tidak cukup.';

  @override
  String get m51Space_deviceInUse =>
      'Perangkat sedang digunakan atau tidak mengisi daya.';

  @override
  String get m51Space_compacted =>
      'Database dipadatkan dan integritas diverifikasi.';

  @override
  String get m51Space_maintenanceFailed =>
      'Pemeliharaan gagal. Backup valid sebelumnya tetap tersedia.';

  @override
  String get m52PayAll => 'Lunas semua';

  @override
  String get m52PhoneInvalid =>
      'Nomor telepon tidak valid untuk negara tersebut. Gunakan digit dan + di awal saja.';

  @override
  String get m52EmailInvalid => 'Format email tidak valid.';

  @override
  String get m52WebsiteInvalid =>
      'Masukkan domain atau URL http/https dengan host yang valid.';

  @override
  String get m52InitialQuantityLimit =>
      'Jumlah awal maksimal 6 digit (0–999999 pcs).';

  @override
  String get m52PurchaseAboveRetail =>
      'Harga beli per pcs harus lebih rendah dari harga jual eceran.';

  @override
  String get m52WholesaleAboveRetail =>
      'Harga grosir harus lebih rendah dari harga jual eceran.';

  @override
  String get m52ReferenceCostRequired =>
      'Isi harga beli acuan per pcs, termasuk 0 bila memang tanpa biaya.';

  @override
  String get m52ShelfDuplicate => 'Rak dengan nama/kode ini sudah ada.';

  @override
  String get m52UnsavedTitle => 'Perubahan belum disimpan';

  @override
  String get m52UnsavedBody =>
      'Perubahan belum disimpan. Jika kembali sekarang, perubahan pada formulir ini akan dibuang. Tetap kembali?';

  @override
  String get m52KeepEditing => 'Lanjutkan mengedit';

  @override
  String get m52Discard => 'Kembali tanpa menyimpan';

  @override
  String get m52PromoInvalid =>
      'Isi produk, nama, minimum pcs positif dan diskon 0,01–100%.';

  @override
  String get m52PromoConflict =>
      'Produk ini sudah mempunyai promo aktif. Nonaktifkan promo lama dahulu.';

  @override
  String get m52Untracked => '999 — Stok fiktif (tidak dilacak)';

  @override
  String get m52UntrackedNote =>
      'Jumlah awal tidak diisi. Sistem akan menyimpan stok fiktif 999 karena stok barang ini tidak dilacak. Angka ini bukan jumlah barang sebenarnya dan tidak dihitung dalam nilai persediaan.';

  @override
  String get m52StockOperationRequiresTracking =>
      'Operasi stok fisik hanya tersedia untuk barang dengan pelacakan stok.';

  @override
  String get m52StockTransition =>
      'Selesaikan stok dan batch nyata sebelum mengubah mode pelacakan.';

  @override
  String get m52ReferenceCost => 'Harga beli acuan per pcs (tanpa pelacakan)';

  @override
  String get m52Tracked => 'Stok dilacak';

  @override
  String get m52CostSource => 'Dasar modal barang (HPP)';

  @override
  String get m52Promo => 'Promo quantity eceran';

  @override
  String get m52PromoName => 'Nama promo';

  @override
  String get m52PromoMinimum => 'Minimum quantity pcs';

  @override
  String get m52PromoPercent => 'Diskon (%)';

  @override
  String get m52PromoActive => 'Aktif';

  @override
  String get m52PromoArchive => 'Hapus/arsip promo ini?';

  @override
  String get m52Gross => 'Sebelum diskon';

  @override
  String get m52Discount => 'Diskon';

  @override
  String get m52PromoLoss =>
      'Harga setelah promo berada di bawah biaya. Periksa margin sebelum mengaktifkan.';

  @override
  String get m52Shelf => 'Rak (opsional)';

  @override
  String get m52Shelves => 'Tambah / edit rak';

  @override
  String get m52ShelfName => 'Kode/nama rak';

  @override
  String get m52Email => 'Email (opsional)';

  @override
  String get m52Website => 'Website (opsional)';

  @override
  String get m52PhoneRegion => 'Negara nomor lokal (kode ISO, mis. ID)';

  @override
  String get m52DateTomorrow =>
      'Tanggal baru paling awal besok berdasarkan kalender perangkat.';

  @override
  String get m52LowPriceTitle => 'Periksa harga rendah';

  @override
  String get m52LowPriceBody =>
      'Harga yang dimasukkan tergolong rendah untuk mata uang ini. Periksa kembali nominalnya. Tetap simpan?';

  @override
  String get m52Review => 'Periksa kembali';

  @override
  String get m52SaveAnyway => 'Tetap simpan';

  @override
  String get m52SuppressLowPrice =>
      'Jangan tampilkan peringatan harga rendah lagi untuk mata uang ini di toko ini';

  @override
  String get m52LowPriceSettings => 'Preferensi peringatan harga rendah';

  @override
  String get m52Threshold => 'Ambang harga rendah';

  @override
  String get m52PaperWidth => 'Lebar kertas';

  @override
  String get m52IwareFeed => 'Coba Iware 58: feed 3 baris (profil ini saja)';

  @override
  String get m52FeedHelp =>
      'Ketik jumlah baris atau gunakan −/+. 0 berarti tanpa tambahan ruang kosong. Tekan Simpan untuk printer ini. Panjang tiap baris bergantung pada printer; jarak kepala cetak ke sobekan tetap ada.';

  @override
  String get m52BatteryHelp =>
      'Waktu backup otomatis mengikuti jadwal toko dan ketersediaan Android. Pembatasan baterai atau aktivitas latar belakang dapat menunda backup. Di HyperOS, pilihan Tidak ada pembatasan (jika tersedia) dapat membantu. Setelah aplikasi dihentikan paksa, Android dapat menunda jadwal sampai aplikasi dibuka kembali.';

  @override
  String get m52AppSettings => 'Buka Info aplikasi / pengaturan baterai';

  @override
  String get m52UntrackedCount => 'Jumlah produk tanpa pelacakan stok';

  @override
  String get m52TrackingChange => 'Ubah mode pelacakan stok';

  @override
  String get m52TrackedOpening =>
      'Aktifkan pelacakan dengan jumlah awal nyata (isi 0 bila kosong) dan harga beli per pcs. Riwayat lama tetap memakai mode dan HPP saat penjualan.';

  @override
  String get m52ContactOpenFailed =>
      'Tidak dapat membuka tujuan. Periksa nomor/alamat dan aplikasi WhatsApp/browser pada perangkat.';

  @override
  String get add => 'Tambah';

  @override
  String get delete => 'Hapus';

  @override
  String get m52LowPriceThreshold => 'Ambang harga rendah tidak boleh negatif.';

  @override
  String get m53Features => 'Fitur dan pelacakan stok';

  @override
  String get m53StockMode => 'Pelacakan stok toko';

  @override
  String get m53Stockoff => 'Tidak melacak stok';

  @override
  String get m53Stockpartial => 'Melacak sebagian barang';

  @override
  String get m53Stockall => 'Melacak semua barang';

  @override
  String get m53TrackThisProduct => 'Lacak stok barang ini';

  @override
  String get m53StockHelp =>
      'Stok yang tidak dilacak tidak menunjukkan jumlah barang di toko dan tidak berkurang saat penjualan. Pastikan barang tersedia. Jika stok dilacak, catat barang masuk, penjualan, retur dan koreksi agar sesuai kondisi fisik. Penjualan di luar aplikasi perlu dicatat kembali atau direkonsiliasi. Untuk mengubah mode, rekonsiliasi barang yang belum sesuai terlebih dahulu.';

  @override
  String get m53PolicyPreview => 'Tinjau perubahan';

  @override
  String get m53PolicyImpact =>
      'Barang yang perlu direkonsiliasi sebelum mengganti mode';

  @override
  String get m53PreserveFeatures =>
      'Menyembunyikan fitur tidak menghapus harga grosir, kemasan, barcode, tanggal atau riwayat yang sudah tersimpan. Aturan kelayakan jual tetap berlaku.';

  @override
  String get m53WholesaleHelp =>
      'Harga grosir dikonfigurasi per barang. Mengaktifkan fitur tidak otomatis memberi semua barang harga grosir.';

  @override
  String get m53BarcodeHelp =>
      'Barcode dapat dipakai dengan kamera atau scanner eksternal yang didukung. Barang tanpa barcode tetap dapat memakai kode internal otomatis.';

  @override
  String get m53ExpiryHelp =>
      'Tanggal dan batch membantu pengingat serta kelayakan jual. Tetap periksa kondisi fisik barang. Menyembunyikan input tidak menghapus tanggal atau membuat stok kedaluwarsa layak jual.';

  @override
  String get m53PolicyChanged =>
      'Pengaturan berubah. Buka ulang untuk meninjau data terbaru.';

  @override
  String get m53StockReconciliationRequired =>
      'Masih ada barang yang tidak sesuai mode stok. Rekonsiliasi melalui perubahan pelacakan per barang, lalu tinjau kembali. Tidak ada saldo yang diubah.';

  @override
  String get m53StockModeConflict =>
      'Pelacakan barang tidak sesuai pengaturan stok toko. Muat ulang pengaturan dan pilih mode yang sesuai.';

  @override
  String get m53InitialQuantityRequired =>
      'Isi jumlah stok awal secara eksplisit, termasuk 0 jika belum ada stok.';

  @override
  String get m53PinRequired72Hours =>
      'Gunakan PIN aplikasi untuk membuka pengelolaan. PIN diwajibkan kembali setelah 72 jam; biometrik tidak memulai ulang interval ini.';

  @override
  String get m53RoleSetupRequired =>
      'Perubahan pembagian tugas memerlukan penyiapan PIN dan akses yang sesuai.';

  @override
  String get m53UnknownCostPending =>
      'Pengaturan ini memerlukan pencatatan status biaya yang belum diketahui. Biaya tersimpan dipertahankan.';

  @override
  String get m53OwnerRequired =>
      'Akses Pemilik/Laporan diperlukan untuk tindakan ini.';

  @override
  String get m53WarehouseNotConfigured =>
      'Akses Gudang belum disiapkan untuk pola tugas ini.';

  @override
  String get m53PinsMustDiffer =>
      'PIN Gudang dan Pemilik/Laporan harus berbeda.';

  @override
  String get m53ChooseAccess => 'Pilih akses yang ingin dibuka';

  @override
  String get m53OwnerRole => 'Pemilik/Laporan';

  @override
  String get m53WarehouseRole => 'Gudang';

  @override
  String get m53TaskPattern => 'Bagaimana toko Anda dikelola?';

  @override
  String get m53TaskHelp =>
      'Ini pembagian tugas dan akses pada aplikasi/perangkat yang sama, bukan batas jumlah karyawan atau akun pribadi. Perubahan mencabut sesi pengelolaan lama.';

  @override
  String get m53Pattern1 => '1 — Pemilik menjalankan kasir dan pengelolaan';

  @override
  String get m53Pattern2 => '2 — Kasir dan pengelola';

  @override
  String get m53Pattern3 => '3 atau lebih — Tugas dipisahkan';

  @override
  String get m53WarehousePinHelp =>
      'Pelacakan semua barang wajib aktif. Rekonsiliasi barang yang belum dilacak sebelum mengubah pola ini. PIN Gudang harus berbeda dari PIN Pemilik/Laporan. Biometrik hanya untuk Pemilik/Laporan; biometrik perangkat tidak membuktikan jabatan pegawai. Pemilik dapat mengatur ulang PIN Gudang melalui halaman ini.';

  @override
  String get m53WarehousePin => 'Buat PIN Gudang';

  @override
  String get m53ZeroCostConfirmation =>
      'Konfirmasikan bahwa barang ini memang tanpa biaya sebelum mencatat harga beli 0.';

  @override
  String get m53ValuationQuantityMismatch =>
      'Jumlah rekonsiliasi biaya harus sama dengan jumlah stok yang dikonfirmasi.';

  @override
  String get m53LockedUnsavedBody =>
      'Ada perubahan pengelolaan yang belum disimpan. Tetap di layar terkunci, atau buang perubahan dan kembali ke Kasir. Buka akses dengan autentikasi yang sesuai untuk melanjutkan pengeditan.';

  @override
  String get m53StayLocked => 'Tetap di layar terkunci';

  @override
  String get m53DiscardToCashier => 'Buang perubahan dan kembali ke Kasir';

  @override
  String get m53CostIncomplete => 'Belum lengkap — biaya belum diketahui';

  @override
  String get m53IncompleteSaleEvents =>
      'Dokumen penjualan/reversal dengan biaya belum lengkap';

  @override
  String get m53IncompleteInventoryProducts =>
      'Produk stok dengan nilai belum lengkap';

  @override
  String get m53CostHelp =>
      'Biaya membantu HPP, nilai persediaan dan estimasi laba. Tanpa biaya, omzet tetap dicatat; HPP/laba ditandai belum lengkap. Biaya kosong berbeda dari biaya nol.';

  @override
  String get m53ConfirmFreeTitle => 'Barang tanpa biaya?';

  @override
  String get m53ConfirmFreeBody =>
      'Saya sengaja mencatat biaya 0. Barang ini diperoleh tanpa biaya, bukan karena harganya belum diketahui.';

  @override
  String get m53ReconcileValuation => 'Lengkapi nilai seluruh stok';

  @override
  String get m53ReconcileValuationHelp =>
      'Masukkan total biaya seluruh saldo fisik saat ini beserta alasannya. HPP penjualan lama tidak berubah.';

  @override
  String get m53PoolTotalCost => 'Total biaya seluruh stok';

  @override
  String get m53ValuationHistory => 'Riwayat nilai stok';

  @override
  String get m53TrackingClosureRequired =>
      'Tinjau saldo dan konfirmasi penghentian pelacakan dengan alasan.';

  @override
  String get m53TrackingClosed =>
      'Pelacakan dihentikan; saldo terakhir dipindahkan ke riwayat, bukan barang hilang';

  @override
  String get m53TrackingChangeRecorded => 'Perubahan pelacakan stok';

  @override
  String get m53TrackingHistory => 'Riwayat pelacakan';

  @override
  String get m53TrackingClosureHelp =>
      'Barang fisik tetap ada. Saldo dan batch terakhir disimpan sebagai riwayat penutupan, lalu dikeluarkan dari stok/nilai yang dilacak. Ini bukan selisih opname atau HPP. Saat dilacak kembali, jumlah fisik harus diisi ulang.';

  @override
  String get m53HistoricalAverageReference =>
      'Gunakan rata-rata biaya terakhir sebagai acuan per pcs';

  @override
  String get m53ConfirmTrackingClosure =>
      'Saya memahami barang tidak dianggap hilang dan menyetujui penutupan pelacakan saldo ini';

  @override
  String get m53TrackingExpiryPreserved =>
      'Tanggal paling awal dari batch yang ditutup dipertahankan. Barang kedaluwarsa tidak menjadi layak jual karena perubahan mode.';

  @override
  String get m53StartPartialTransition =>
      'Mulai rekonsiliasi melalui mode sebagian';

  @override
  String get m53PartialTransitionHelp =>
      'Toko akan memakai pelacakan sebagian agar setiap barang dapat ditinjau. Ubah pelacakan barang dan isi jumlah fisik bila diperlukan, lalu pilih mode tujuan kembali di sini. Saldo tidak diubah massal.';

  @override
  String get m53CorrectionReasonLimit => 'Alasan maksimal 1000 karakter.';

  @override
  String get m53CostKnowledgeCheck => 'Kelengkapan snapshot biaya penjualan';

  @override
  String get m53EmptyCostCheck => 'Nilai saldo stok kosong';

  @override
  String get m53SetupTitle => 'Penyiapan toko';

  @override
  String get m53SetupIdentity => 'Identitas toko';

  @override
  String get m53SetupSecurity => 'Pengamanan pengelolaan';

  @override
  String get m53SetupFeatures => 'Fitur yang ditampilkan';

  @override
  String get m53SetupPrinter => 'Siapkan printer struk sekarang?';

  @override
  String get m53SetupReview => 'Tinjau penyiapan';

  @override
  String get m53SetupStep => 'Langkah';

  @override
  String get m53SetupNext => 'Selanjutnya';

  @override
  String get m53SetupBack => 'Sebelumnya';

  @override
  String get m53SetupFinish => 'Selesai dan buka Kasir';

  @override
  String get m53SetupAddress => 'Alamat (opsional)';

  @override
  String get m53SetupContact => 'WA/telepon (opsional)';

  @override
  String get m53SetupSelfManaged => 'Saya mengelola toko sendiri';

  @override
  String get m53SetupTaskHelp =>
      'Ini pembagian akses pada aplikasi/perangkat yang sama, bukan akun pribadi pegawai. Pola 1: pemilik menangani kasir dan pengelolaan. Pola 2: kasir dan pengelola gudang/laporan. Pola 3 atau lebih: Kasir, Gudang, dan Pemilik/Laporan dipisahkan.';

  @override
  String get m53SetupPinHelp =>
      'PIN mengamankan pengelolaan; Kasir tetap terbuka kecuali kunci kasir opsional diaktifkan. Biometrik pemilik/pengelola dapat diaktifkan nanti pada Keamanan. Biometrik bukan identitas petugas Gudang.';

  @override
  String get m53SetupOwnerPin => 'Buat PIN Pemilik/Pengelolaan';

  @override
  String get m53SetupOwnerConfirm => 'Konfirmasi PIN Pemilik/Pengelolaan';

  @override
  String get m53SetupWarehouseConfirm => 'Konfirmasi PIN Gudang';

  @override
  String get m53SetupPreparePin => 'Simpan pengamanan';

  @override
  String get m53SetupPinsReady =>
      'Pengamanan sudah disiapkan. PIN mentah tidak disimpan dalam draft.';

  @override
  String get m53SetupRedoPin => 'Siapkan ulang PIN';

  @override
  String get m53SetupStockRequired =>
      'Pelacakan stok aktif untuk pembagian tugas gudang.';

  @override
  String get m53SetupPrinterHelp =>
      'Printer dapat diatur nanti. Pilih profil/transport, hubungkan, lalu coba cetak melalui halaman printer. Profil hanya berubah setelah disimpan. Gagal atau batal cetak tidak menghalangi penyiapan.';

  @override
  String get m53SetupOpenPrinter => 'Siapkan printer';

  @override
  String get m53SetupSkipPrinter => 'Lewati';

  @override
  String get m53SetupOffline =>
      'Penyiapan tidak memerlukan internet atau akun Google. Mata uang awal IDR; pengaturan mata uang tersedia pada pengaturan toko.';

  @override
  String get m53SetupVisiblePin => 'Tampilkan PIN';

  @override
  String get m53SetupShowRecovery => 'Tampilkan kode pemulihan';

  @override
  String get m53SetupDraftInvalid =>
      'Draft penyiapan tidak valid. Periksa isian dan coba lagi.';

  @override
  String get m53SetupChanged =>
      'Kemajuan penyiapan berubah. Buka kembali penyiapan untuk memuat kemajuan terakhir.';

  @override
  String get m53SetupUnavailable =>
      'Penyiapan baru tidak tersedia untuk toko yang sudah dikonfigurasi atau berisi data.';

  @override
  String get m53SetupPinsRequired =>
      'Selesaikan pengamanan dan simpan kode pemulihan terlebih dahulu.';

  @override
  String get m53SetupSaved => 'Kemajuan disimpan pada perangkat ini.';

  @override
  String get m53SetupWholesale => 'Harga grosir';

  @override
  String get m53SetupPackaging => 'Kemasan dus/box';

  @override
  String get m53SetupCost => 'Harga beli/biaya';

  @override
  String get m53SetupBarcode => 'Barcode';

  @override
  String get m53SetupExpiry => 'Pelacakan kedaluwarsa';

  @override
  String get m53SetupPackagingHelp =>
      'Masukkan jumlah kemasan dan isi per kemasan. Saldo dasar tetap pcs; perubahan konfigurasi tidak mengubah transaksi lama.';

  @override
  String get m53SetupOptionalFeatures =>
      'Fitur tambahan dapat diaktifkan nanti melalui pengaturan fitur.';

  @override
  String get m53SetupSecurityHidden =>
      'Penyiapan disembunyikan saat aplikasi tidak aktif.';

  @override
  String get m53CashierLockSettings => 'Kunci kasir opsional';

  @override
  String get m53CashierEnable => 'Aktifkan kunci kasir';

  @override
  String get m53CashierLockNow => 'Kunci kasir';

  @override
  String get m53CashierScreenLock => 'Kunci kasir saat layar terkunci';

  @override
  String get m53CashierPinSource => 'PIN untuk membuka Kasir';

  @override
  String get m53CashierOwnerReference => 'Gunakan PIN Pemilik/Pengelolaan';

  @override
  String get m53CashierOwnPin => 'Gunakan PIN kasir tersendiri';

  @override
  String get m53CashierPin => 'PIN kasir';

  @override
  String get m53CashierNewPin => 'PIN kasir baru';

  @override
  String get m53CashierOwnerPin => 'PIN Pemilik/Pengelolaan';

  @override
  String get m53CashierLocked => 'Kasir terkunci';

  @override
  String get m53CashierUnlock => 'Buka Kasir';

  @override
  String get m53CashierUnlockHelp =>
      'Masukkan PIN kasir. Membuka Kasir tidak memberikan akses Kelola. Keranjang dan uang diterima tetap tersimpan.';

  @override
  String get m53CashierOwnerReferenceHelp =>
      'Pengaturan ini menggunakan PIN Pemilik/Pengelolaan untuk membuka Kasir saja. Ini tidak memberikan akses Kelola dan tidak memperbarui interval PIN untuk biometrik pengelolaan.';

  @override
  String get m53CashierPolicyHelp =>
      'Default nonaktif. Pemilik dapat memilih PIN kasir tersendiri atau merujuk PIN pengelolaan. Shortcut Kunci kasir selalu bekerja saat fitur aktif. Opsi layar memakai keadaan terkunci/noninteraktif dari Android; dialog izin, notifikasi, dan pindah aplikasi sesaat bukan pemicu kunci. Tidak menghapus keranjang atau tender.';

  @override
  String get m53CashierOwnPinHelp =>
      'PIN empat digit diperlukan saat mengaktifkan atau beralih ke PIN kasir tersendiri. Saat PIN kasir masih aktif, biarkan kedua isian kosong untuk mempertahankannya. Pemilik dapat menonaktifkan kunci jika PIN kasir terlupa.';

  @override
  String get m53CashierPinRequired =>
      'Siapkan PIN kasir empat digit terlebih dahulu.';

  @override
  String get m53CashierForgotPin => 'Lupa PIN kasir? Bantuan pemilik';

  @override
  String get m53CashierUsePin => 'Kembali ke PIN kasir';

  @override
  String get m53CashierOwnerDisableHelp =>
      'Hanya pemilik dapat menonaktifkan kunci menggunakan PIN Pemilik/Pengelolaan. PIN Gudang atau PIN kasir tidak memberi hak ini. Data toko tetap dipertahankan.';

  @override
  String get m53CashierDisableConsent =>
      'Saya pemilik dan mengonfirmasi menonaktifkan kunci kasir.';

  @override
  String get m53CashierDisable => 'Nonaktifkan kunci kasir';

  @override
  String get m53CashierScreenUnavailable =>
      'Deteksi kunci layar otomatis tidak tersedia saat ini. Gunakan shortcut Kunci kasir; pengamanan PIN kasir manual tetap berlaku.';

  @override
  String get m53QuickAmountsInvalid =>
      'Nominal uang cepat harus positif, berbeda, dan berjumlah 1 sampai 8.';

  @override
  String get m53RemoveDenomination => 'Kurangi satu lembar/koin pecahan ini';

  @override
  String get m53EditQuickAmounts => 'Atur nominal';

  @override
  String get m53UnclassifiedTender => 'Nominal tanpa rincian pecahan';

  @override
  String get m53TenderCompositionRetained =>
      'Rincian pecahan tetap disimpan. Mengubah angka secara manual akan menggantinya dengan nominal tanpa rincian.';

  @override
  String get m53MemberFieldsInvalid =>
      'Nama member wajib diisi (maks. 200 karakter), nomor maks. 128 karakter, dan alamat maks. 4096 karakter.';

  @override
  String get m53MemberPhoneRequired => 'Nomor telepon wajib untuk member baru.';

  @override
  String get m53MemberPhoneUsed =>
      'Nomor ini sudah digunakan member lain. Pilih member yang sesuai atau minta pemilik memperbaiki datanya.';

  @override
  String get m53MemberRepairRequired =>
      'Data member perlu dilengkapi oleh pemilik sebelum transaksi utang baru. Utang lama tetap dapat dilunasi.';

  @override
  String get m53MemberNameRequired => 'Nama member wajib diisi.';

  @override
  String get m53Members => 'Member';

  @override
  String get m53MemberName => 'Nama member';

  @override
  String get m53MemberPhone => 'Nomor telepon member';

  @override
  String get m53MemberAddress => 'Alamat (opsional)';

  @override
  String get m53UseMember => 'Hubungkan dengan member';

  @override
  String get m53MemberVisits => 'Kunjungan belanja';

  @override
  String get m53MemberVisitHelp =>
      'Kunjungan dihitung dari transaksi penjualan selesai yang belum dibatalkan. Pelunasan utang bukan kunjungan belanja baru.';

  @override
  String get m53NoMembers => 'Belum ada member yang cocok.';

  @override
  String get m53ArchivedMembers => 'Member diarsipkan';

  @override
  String get m53ArchiveMember => 'Arsipkan member';

  @override
  String get m53RestoreMember => 'Pulihkan member';

  @override
  String get m53MemberSelected => 'Member dipilih';

  @override
  String get m53ChangeMember => 'Ganti member / buat baru';

  @override
  String get m53MemberSaved => 'Data member disimpan.';

  @override
  String get m53MemberSearch => 'Cari nama atau nomor telepon';

  @override
  String get m53MemberCreate => 'Buat member';

  @override
  String get m53GuestHelp =>
      'Penjualan lunas boleh tanpa member. Transaksi utang wajib memilih atau membuat member.';

  @override
  String get m53MemberPhoneHelp =>
      'Nomor wajib valid dan unik. Gunakan awalan negara, misalnya +62, bila berbeda dari negara nomor toko.';

  @override
  String get m53ArchiveMemberHelp =>
      'Arsip menyembunyikan member dari transaksi baru. Riwayat dan utang tetap disimpan; utang lama tetap dapat dilunasi. Nomor tetap terikat pada profil ini.';

  @override
  String get m53Guest => 'Tanpa member';

  @override
  String get m53SearchFrequent => 'Paling sering terjual';

  @override
  String get m53SearchRelevance => 'Paling sesuai';

  @override
  String get m53SearchOrder => 'Urutan hasil';

  @override
  String get m53SearchHelpTitle => 'Urutan pencarian barang';

  @override
  String get m53SearchHelp =>
      'Barang layak jual didahulukan. Kode atau barcode persis tetap paling atas, termasuk bila tidak layak jual; barang tersebut tidak dapat ditambahkan. Paling sering terjual menghitung jumlah transaksi selesai yang memuat barang dalam 30 hari terakhir, lalu quantity bersih dan kecocokan pencarian. Penjualan yang dibatalkan tidak dihitung. Banyak unit dalam satu transaksi tetap satu transaksi. Pembayaran piutang bukan penjualan baru. Hanya barang yang cocok dengan pencarian yang ditampilkan. Angka berasal dari snapshot yang diperbarui setelah penjualan/pembatalan, saat kembali ke aplikasi, atau ketika pencarian berikutnya melewati 60 detik. Gunakan Muat ulang untuk memperbarui hasil saat ini.';

  @override
  String get m53SearchRefresh => 'Muat ulang hasil';

  @override
  String get m53SearchMore => 'Hasil berikutnya';

  @override
  String get m53CashDrawer => 'Kas dan pecahan uang';

  @override
  String get m53CashPolicy => 'Kebijakan pencatatan kas';

  @override
  String get m53CashOff => 'Nonaktif';

  @override
  String get m53CashNotes => 'Catatan kasir';

  @override
  String get m53CashAudit => 'Audit wajib oleh pemilik';

  @override
  String get m53CashAuditHelp =>
      'Pemilik mewajibkan rincian pecahan untuk uang tunai. Kasir tidak dapat mematikannya. Catatan pecahan adalah pernyataan kasir, bukan jaminan hitungan fisik yang benar. Selisih tidak otomatis berarti kecurangan.';

  @override
  String get m53CashNotesHelp =>
      'Buka sesi untuk mencatat pecahan uang secara sukarela. Kebijakan toko tetap tersimpan terpisah. Catatan tetap ada setelah sesi ditutup atau tanggal berganti.';

  @override
  String get m53CashReasonRequired => 'Isi alasan, maksimal 1.000 karakter.';

  @override
  String get m53CashPolicyChanged =>
      'Kebijakan kas berubah. Muat ulang dan tinjau pilihan Anda.';

  @override
  String get m53CashCloseSessionsFirst =>
      'Tutup sesi kas yang masih terbuka sebelum mengubah kebijakan ini.';

  @override
  String get m53CashAuditRequired =>
      'Pencatatan diwajibkan pemilik dan tidak dapat dimatikan oleh kasir.';

  @override
  String get m53CashRecordingOff => 'Pencatatan kas sedang nonaktif.';

  @override
  String get m53CashSessionChanged =>
      'Sesi, tanggal, atau pengaturan kas berubah. Muat ulang, lalu tinjau isian sebelum mencoba lagi.';

  @override
  String get m53CashSessionAlreadyOpen =>
      'Sesi kas hari ini sudah terbuka. Muat ulang untuk melihatnya.';

  @override
  String get m53CashPreviousUnclosed =>
      'Ada sesi hari lain yang belum ditutup. Tinjau peringatannya sebelum membuka sesi baru.';

  @override
  String get m53CashClockChanged =>
      'Waktu perangkat lebih awal daripada catatan kas terakhir. Periksa waktu perangkat sebelum melanjutkan.';

  @override
  String get m53CashOldSession =>
      'Sesi ini berasal dari tanggal atau pengaturan sebelumnya. Hitungan saat ini tidak dapat dianggap sebagai hitungan fisik saat itu.';

  @override
  String get m53CashCountRequired =>
      'Isi hitungan pecahan fisik sebelum menutup sesi.';

  @override
  String get m53CashPiecesUnavailable =>
      'Pecahan keluar belum tersedia dalam catatan. Hitung ulang laci dengan alasan atau perbaiki rincian pecahan, lalu coba lagi. Saldo tidak dikurangi.';

  @override
  String get m53CashCompositionRequired =>
      'Pencatatan aktif memerlukan rincian lengkap pecahan uang tunai. Nominal saja atau Uang pas tidak cukup.';

  @override
  String get m53CashCompositionMismatch =>
      'Total pecahan harus tepat sama dengan nominal yang diperlukan. Tidak ada pembulatan otomatis.';

  @override
  String get m53CashSessionRequired =>
      'Buka sesi kas hari ini dan tinjau saldo awal sebelum mencatat uang tunai.';

  @override
  String get m53CashCountInvalid =>
      'Periksa jumlah lembar atau koin. Gunakan bilangan bulat 0 sampai 1.000.000.';

  @override
  String get m53CashDeclarationHelp =>
      'Isi jumlah lembar atau koin yang Anda amati untuk tiap pecahan. Tombol + menambah satu lembar atau koin. Ini catatan pernyataan, bukan hasil sensor.';

  @override
  String get m53CashRequiredTotal => 'Total yang diperlukan';

  @override
  String get m53CashClearCounts => 'Kosongkan hitungan';

  @override
  String get m53CashPieceCount => 'Jumlah lembar/koin';

  @override
  String get m53CashAddPiece => 'Tambah satu lembar/koin';

  @override
  String get m53CashIncoming => 'Pecahan uang diterima';

  @override
  String get m53CashChangeCounts => 'Pecahan kembalian';

  @override
  String get m53CashOpeningCounts => 'Hitungan awal sesi';

  @override
  String get m53CashObservedCounts => 'Hitungan fisik sekarang';

  @override
  String get m53CashRefundCounts => 'Pecahan uang dikembalikan';

  @override
  String get m53CashJournalCounts => 'Pecahan uang pada catatan ini';

  @override
  String get m53CashOpeningKnown => 'Saldo awal sudah dihitung';

  @override
  String get m53CashOpeningUnknown => 'Saldo awal belum diketahui';

  @override
  String get m53CashUnknownHelp =>
      'Belum diketahui berbeda dari kosong. Jumlah uang seharusnya belum pasti. Uang keluar dibatasi pada pecahan yang telah dihitung atau dicatat masuk. Hitung ulang dengan alasan untuk memperbaiki catatan.';

  @override
  String get m53CashOpenSession => 'Buka sesi kas';

  @override
  String get m53CashCloseSession => 'Tutup sesi kas';

  @override
  String get m53CashRecount => 'Hitung ulang dan catat koreksi';

  @override
  String get m53CashExpected => 'Pecahan yang diharapkan';

  @override
  String get m53CashLowerBound => 'Minimum pecahan yang sudah tercatat';

  @override
  String get m53CashBalance => 'Nilai pecahan tercatat';

  @override
  String get m53CashSessionDate => 'Tanggal sesi';

  @override
  String get m53CashPendingDays => 'Sesi hari lain belum ditutup';

  @override
  String get m53CashPendingHelp =>
      'Kamu bisa membuka sesi hari ini tanpa menunggu sesi lama ditutup. Tinjau saldo awal sendiri karena saldo lama tidak disalin otomatis.';

  @override
  String get m53CashAcceptPending =>
      'Saya memahami masih ada sesi hari lain yang belum ditutup';

  @override
  String get m53CashNoSession => 'Belum ada sesi kas terbuka untuk hari ini.';

  @override
  String get m53CashSessionClosed =>
      'Sesi sudah ditutup. Catatan dan hitungannya tetap tersimpan.';

  @override
  String get m53CashCashIn => 'Kas masuk nonpenjualan';

  @override
  String get m53CashCashOut => 'Kas keluar';

  @override
  String get m53CashHandover => 'Setoran atau penyerahan uang';

  @override
  String get m53CashReason => 'Alasan';

  @override
  String get m53CashHistory => 'Riwayat sesi dan jurnal';

  @override
  String get m53CashDifference => 'Selisih hitungan';

  @override
  String get m53CashDifferenceHelp =>
      'Selisih membandingkan catatan dengan hitungan yang dinyatakan. Selisih tidak mengubah penjualan dan bukan bukti pencurian.';

  @override
  String get m53CashOwnerException => 'Tutup tanpa hitungan historis — pemilik';

  @override
  String get m53CashOwnerExceptionHelp =>
      'Gunakan bila hitungan fisik pada waktu sesi lama tidak tersedia. PIN pemilik dan alasan diperlukan. Catatan ditandai belum terverifikasi, bukan dianggap selisih nol.';

  @override
  String get m53CashSourceDrawer => 'Tunai dari/ke laci';

  @override
  String get m53CashSourceExternal => 'Di luar laci / nontunai';

  @override
  String get m53CashSourceUnknown => 'Sumber pembayaran lama belum diketahui';

  @override
  String get m53CashEditReceived => 'Isi atau tinjau pecahan diterima';

  @override
  String get m53CashCurrentSession => 'Sesi kas yang digunakan';

  @override
  String get m53CashReviewSession => 'Tinjau dan gunakan sesi ini';

  @override
  String get m53CashMissingDetails =>
      'Rincian pecahan belum lengkap. Nominal sebelumnya tetap tersimpan sampai Anda menggantinya.';

  @override
  String get m53CashPaymentDeclaration => 'Sumber dan rincian pembayaran';

  @override
  String get m53CashRefundPieces => 'Pecahan uang dikembalikan';

  @override
  String get m53CashDetailsUnknown => 'Rincian atau hitungan tidak diketahui';

  @override
  String get m53CashPublicHistoryHelp =>
      'Riwayat mode catatan kasir tetap tersedia di sini. Riwayat mode audit dibuka pemilik dari Kelola.';

  @override
  String get m53CashClosingCounts => 'Hitungan fisik saat penutupan';

  @override
  String get m53CashReference => 'Referensi';

  @override
  String get m53CashSaleAudit => 'Rincian uang transaksi';

  @override
  String get m53CashApplied => 'Pembayaran tagihan';

  @override
  String get m53CashUnclassified => 'Nominal tanpa rincian pecahan';

  @override
  String get m53CameraScan => 'Pindai dengan kamera';

  @override
  String get m53CameraHelp =>
      'Arahkan satu kode ke kamera. Tinjau kode yang terpilih lalu ketuk Gunakan kode. Ketuk Pindai lagi untuk barang berikutnya, termasuk kode yang sama. Barcode produk tidak membuktikan satu pcs hanya dipindai sekali.';

  @override
  String get m53CameraUnavailable =>
      'Kamera tidak tersedia atau tidak dapat dibuka. Gunakan pencarian manual atau scanner eksternal.';

  @override
  String get m53CameraInvalidCode =>
      'Kode tidak valid atau format belum didukung. Gunakan input manual.';

  @override
  String get m53CameraPermissionDenied =>
      'Izin kamera belum diberikan. Pencarian manual dan scanner eksternal tetap tersedia. Anda dapat mencoba lagi setelah mengizinkan kamera.';

  @override
  String get m53CameraStoreChanged =>
      'Data toko telah diganti. Tutup layar scanner lalu buka kembali dari data toko saat ini.';

  @override
  String get m53CameraFeatureOff =>
      'Fitur barcode dinonaktifkan pada preferensi toko. Input manual tetap tersedia.';

  @override
  String get m53CameraLookupFailed =>
      'Kode belum dapat diproses. Periksa hasil lalu coba pindai lagi.';

  @override
  String get m53CameraStart => 'Mulai kamera';

  @override
  String get m53CameraScanAgain => 'Pindai lagi';

  @override
  String get m53CameraAim => 'Kamera aktif. Arahkan kode ke area pindai.';

  @override
  String get m53CameraPaused =>
      'Pemindaian berhenti sampai Anda memulai atau memindai lagi.';

  @override
  String get m53CameraSelectedCode => 'Kode terpilih';

  @override
  String get m53CameraUseCode => 'Gunakan kode';

  @override
  String get m53CameraRegisterProduct => 'Daftarkan barang melalui formulir';

  @override
  String get m53CameraManualFallback =>
      'Kembali ke input manual / scanner eksternal';

  @override
  String get m53CameraAdded => 'Satu pcs ditambahkan ke keranjang.';

  @override
  String get m53CameraProductOpened =>
      'Detail barang dibuka. Stok tidak berubah.';

  @override
  String get m53CameraCodeCopied =>
      'Kode diisi pada formulir. Barang belum disimpan.';

  @override
  String get m53CameraEquivalentCodes =>
      'EAN-13 berawalan nol dan UPC-A dapat memakai pola garis yang sama. Pilih teks kode yang sama dengan data barang Anda; aplikasi tidak mengubah kode secara diam-diam.';

  @override
  String get m53ReceiptDrafts => 'Draft barang masuk';

  @override
  String get m53ReceiptDraftNew => 'Buat draft barang masuk';

  @override
  String get m53ReceiptDraft => 'Draft penerimaan';

  @override
  String get m53ReceiptDraftSaved => 'Draft tersimpan. Stok belum berubah.';

  @override
  String get m53ReceiptDraftNoStockYet =>
      'Scan dan edit hanya mengubah draft. Stok berubah sekali saat seluruh dokumen dikonfirmasi. Barcode produk tidak membuktikan batch fisik.';

  @override
  String get m53ReceiptDraftPosted =>
      'Penerimaan sudah dikonfirmasi. Stok dan riwayat telah dicatat.';

  @override
  String get m53ReceiptDraftChanged =>
      'Draft berubah atau sudah ditutup. Muat ulang dan periksa sebelum melanjutkan.';

  @override
  String get m56ReceiptSupplierLocked =>
      'Supplier untuk draft ini tidak dapat diganti.';

  @override
  String get m53ReceiptDraftLimit =>
      'Satu draft dibatasi 100 baris. Selesaikan atau pisahkan dokumen ini.';

  @override
  String get m53ReceiptChooseLine => 'Pilih baris atau batch penerimaan';

  @override
  String get m53ReceiptSeparateLine =>
      'Ada beberapa baris yang dapat menerima kode ini. Buat baris baru lalu isi quantity dan batch yang benar?';

  @override
  String get m53ReceiptDraftEmpty =>
      'Tambahkan paling sedikit satu barang sebelum konfirmasi.';

  @override
  String get m53ReceiptDraftCode =>
      'Barcode atau SKU persis (scanner eksternal boleh)';

  @override
  String get m53ReceiptDraftAddCode => 'Tambah 1 unit dasar';

  @override
  String get m53ReceiptDraftScanAdded =>
      'Satu unit dasar ditambahkan ke draft. Stok belum berubah.';

  @override
  String get m53ReceiptDraftConfirm => 'Konfirmasi barang masuk';

  @override
  String get m53ReceiptDraftConfirmHelp =>
      'Periksa seluruh quantity, satuan, isi kemasan, biaya, supplier transaksi dan expiry. Konfirmasi mencatat semua baris sekaligus; gagal satu baris membatalkan seluruh pencatatan.';

  @override
  String get m53ReceiptDraftReview => 'Tinjau ulang data barang terbaru';

  @override
  String get m53ReceiptDraftReviewHelp =>
      'Perbarui baseline data barang dan stok ke kondisi saat ini. Input draft dipertahankan; periksa harga, satuan dan quantity sebelum konfirmasi lagi.';

  @override
  String get m53ReceiptDraftCancel => 'Batalkan draft penerimaan';

  @override
  String get m53ReceiptDraftCancelHelp =>
      'Tutup draft ini tanpa menambah stok? Draft yang dibatalkan disimpan sebagai jejak dan tidak dapat diedit lagi.';

  @override
  String get m53ReceiptRegisterUnknown =>
      'Kode belum terdaftar. Buat barang melalui formulir dengan stok awal 0, lalu kembali ke draft?';

  @override
  String get m53ReceiptNewProductZero =>
      'Barang baru untuk draft ini memakai stok awal 0. Quantity barang masuk diisi dan dikonfirmasi pada dokumen penerimaan.';

  @override
  String get m53ReceiptDraftExistingCost =>
      'Biaya yang sudah diisi pada draft ditampilkan agar tidak terhapus saat Anda mengedit satuan atau quantity.';

  @override
  String get m53ReceiptReverseWholeDocument =>
      'Penerimaan ini berisi dokumen lengkap. Buka dokumennya dan tinjau semua baris untuk reversal.';

  @override
  String get m53ReceiptDraftReversed =>
      'Seluruh penerimaan telah direversal; bukti asli tetap tersimpan.';

  @override
  String get m53ReceiptDraftReverse => 'Reversal seluruh penerimaan ini';

  @override
  String get m53ReceiptDraftReverseHelp =>
      'Tindakan ini mengembalikan seluruh baris dokumen, bukan hanya satu produk. Hanya dapat dilakukan jika belum ada mutasi stok/biaya yang bergantung padanya. Riwayat asli dipertahankan.';

  @override
  String get m53ReceiptDraftCancelled =>
      'Draft dibatalkan tanpa pencatatan stok.';

  @override
  String get m53ReceiptStatusPosted => 'Terkonfirmasi';

  @override
  String get m53ReceiptStatusCancelled => 'Dibatalkan';

  @override
  String get m53ReceiptDraftHelp => 'Cara memakai draft';

  @override
  String get m53Stocktakes => 'Sesi stok opname';

  @override
  String get m53Stocktake => 'Hitung stok fisik';

  @override
  String get m53StocktakeNew => 'Buat draft opname';

  @override
  String get m53StocktakeDraft => 'Draft tersimpan · stok belum berubah';

  @override
  String get m53StocktakePosted => 'Hasil opname tersimpan';

  @override
  String get m53StocktakeSystem => 'Stok sistem saat baseline';

  @override
  String get m53StocktakePhysical => 'Jumlah fisik terhitung';

  @override
  String get m53StocktakeDifference => 'Selisih fisik';

  @override
  String get m53StocktakeUncounted => 'Belum dihitung';

  @override
  String get m53StocktakeEdit => 'Ubah hitungan fisik';

  @override
  String get m53StocktakeExpiry => 'Tanggal kedaluwarsa fisik';

  @override
  String get m53StocktakeZeroHelp =>
      'Kosong berarti belum dihitung. Isi 0 hanya jika Anda sudah memeriksa dan barang benar-benar tidak ada.';

  @override
  String get m53StocktakeScan => 'Scan +1 unit dasar';

  @override
  String get m53StocktakeScanAdded => 'Hitungan draft bertambah 1 unit dasar.';

  @override
  String get m53StocktakeInclude => 'Tambahkan untuk dihitung';

  @override
  String get m53StocktakeUndo => 'Urungkan hitungan terakhir';

  @override
  String get m53StocktakePlus => '+1 unit dasar';

  @override
  String get m53StocktakeMinus => '−1 unit dasar';

  @override
  String get m53StocktakeZero => 'Tetapkan fisik 0';

  @override
  String get m53StocktakeReset => 'Kembali belum dihitung';

  @override
  String get m53StocktakeHelp => 'Panduan penghitungan';

  @override
  String get m53StocktakeHelpBody =>
      'Draft tersimpan tanpa mengubah stok. Barcode mengenali jenis barang, bukan tiap pcs unik: barang yang sama dapat terhitung dua kali. Pilih batch fisik bila ada beberapa batch. Belum dihitung bukan 0. Jika terjadi penjualan, penerimaan, perubahan barang atau zona waktu setelah baseline, tinjau dan hitung ulang sebelum finalisasi. Selisih dapat berasal dari salah hitung, transaksi belum dicatat, kerusakan atau sebab lain; bukan bukti pencurian.';

  @override
  String get m53StocktakeBatchHelp =>
      'Pilih batch yang benar dari catatan fisik. Jumlah di sini sudah dalam unit dasar. Tambahan fisik mempertahankan tanggal kedaluwarsa yang diamati, termasuk yang sudah lewat; metode biaya tetap rata-rata produk.';

  @override
  String get m53StocktakeBatches => 'Hitungan per batch';

  @override
  String get m53StocktakeBatchChoice =>
      'Ada beberapa batch. Pilih batch fisik untuk +1; scan ini belum menambah hitungan.';

  @override
  String get m53StocktakeNewBatch => 'Tambah batch fisik yang ditemukan';

  @override
  String get m53StocktakeRecount => 'Ambil baseline baru dan hitung ulang';

  @override
  String get m53StocktakeRecountHelp =>
      'Hitungan, nilai input dan undo barang ini akan dikosongkan. Baseline stok serta batch diambil ulang dari kondisi saat ini. Anda harus menghitung fisik lagi. Stok belum diubah.';

  @override
  String get m53StocktakeRemove => 'Hapus barang dari draft ini';

  @override
  String get m53StocktakeValue => 'Total nilai seluruh fisik yang ditemukan';

  @override
  String get m53StocktakeValueHelp =>
      'Stok sistem awal 0 sehingga belum ada biaya rata-rata. Isi TOTAL nilai untuk seluruh jumlah terhitung, bukan harga per pcs atau per kemasan. Kosong berarti belum diketahui dan hanya diizinkan jika biaya pembelian opsional. Angka 0 memerlukan konfirmasi gratis. Jika hitungan berubah, tinjau nilai lagi. Ini bukan pembelian baru atau utang supplier.';

  @override
  String get m53StocktakeValueDifference => 'Estimasi selisih nilai';

  @override
  String get m53StocktakeFinalize => 'Tinjau dan finalisasi opname';

  @override
  String get m53StocktakeFinalizeHelp =>
      'Periksa baseline, hasil fisik dan selisih setiap barang. Semua stok, batch, nilai serta history akan diperbarui atomik hanya jika baseline masih cocok. Snapshot hasil dan alasan disimpan permanen. Kekurangan bukan bukti pencurian.';

  @override
  String get m53StocktakeCancel => 'Batalkan draft opname';

  @override
  String get m53StocktakeCancelHelp =>
      'Simpan sesi sebagai batal. Stok tidak berubah dan hitungan lama tetap menjadi catatan draft batal.';

  @override
  String get m53StocktakeEmpty =>
      'Belum ada barang. Scan kode atau tambahkan barang tanpa mengisi hitungan.';

  @override
  String get m53StocktakeRegister =>
      'Barang belum terdaftar. Daftarkan dengan stok awal 0, lalu tambahkan ke draft dan hitung fisiknya.';

  @override
  String get m53StocktakeChanged =>
      'Draft atau halaman opname berubah. Muat ulang dan tinjau input sebelum mencoba lagi.';

  @override
  String get m53StocktakeConflict =>
      'Stok, barang, batch atau zona waktu berubah sejak baseline. Buka barang yang konflik, ambil baseline baru dan hitung ulang. Input lama tetap tersimpan sampai Anda memilih hitung ulang.';

  @override
  String get m53StocktakeIncomplete =>
      'Hitung semua batch secara eksplisit sebelum finalisasi. Belum dihitung bukan 0.';

  @override
  String get m53StocktakeLineLimit =>
      'Maksimum 100 barang per draft. Lanjutkan barang berikutnya dalam sesi lain.';

  @override
  String get m53StocktakeUntracked =>
      'Barang ini tidak dilacak; sentinel 999 bukan stok fisik. Gunakan alur resmi pengaktifan tracking bila diperlukan.';

  @override
  String get m53StocktakeFrozenBatch =>
      'Tanggal batch baseline tidak dapat diubah melalui hitungan. Tambahkan batch fisik baru jika berbeda.';

  @override
  String get m53StocktakeNothingUndo =>
      'Tidak ada hitungan yang dapat diurungkan. Maksimum 50 perubahan hitungan terakhir disimpan.';

  @override
  String get m53StocktakeValueRequired =>
      'Isi total nilai fisik yang ditemukan karena biaya pembelian diaktifkan.';

  @override
  String get m53StocktakeValueReview =>
      'Jumlah fisik berubah sejak nilai diisi. Tinjau dan simpan ulang total nilai untuk hitungan saat ini.';

  @override
  String get m53StocktakeValueScope =>
      'Total nilai ini hanya untuk stok sistem awal 0 dengan semua batch sudah dihitung dan hasil fisik positif.';

  @override
  String get m53StocktakeReviewLine => 'Perlu tinjau hitungan atau nilai';

  @override
  String get m53SupplierTerms => 'Syarat pembayaran supplier';

  @override
  String get m53SupplierAllowsCredit => 'Supplier mengizinkan pembayaran tempo';

  @override
  String get m53SupplierTermsHelp =>
      'Pengaturan ini mencatat kesepakatan di toko, bukan persetujuan otomatis supplier. Default nonaktif. Mematikan izin hanya menghentikan tagihan tempo baru; tidak menghapus utang atau pembayaran lama. Penerimaan lama tidak otomatis dianggap lunas ataupun berutang.';

  @override
  String get m53SupplierTermsReadOnly =>
      'Gudang dapat melihat syarat ini. Hanya pemilik dapat mengubahnya.';

  @override
  String get m53SupplierTermsChanged =>
      'Syarat supplier sudah berubah. Muat ulang dan tinjau pilihan sebelum menyimpan.';

  @override
  String get m53SupplierMissing =>
      'Supplier tidak ditemukan. Muat ulang daftar supplier.';

  @override
  String get m53SupplierInputInvalid =>
      'Periksa isian tagihan atau pembayaran.';

  @override
  String get m53SupplierAccessChanged =>
      'Akses berubah saat menyimpan. Buka kembali akses dan tinjau hasil sebelum mencoba lagi.';

  @override
  String get m53SupplierInvoiceMissing => 'Tagihan tidak ditemukan.';

  @override
  String get m53SupplierInvoiceChanged =>
      'Tagihan atau daftar berubah. Muat ulang dan tinjau sebelum melanjutkan.';

  @override
  String get m53SupplierReceiptMissing =>
      'Penerimaan tidak ditemukan atau tidak memiliki barang.';

  @override
  String get m53SupplierReceiptNotPurchase =>
      'Dokumen ini bukan penerimaan pembelian yang dapat ditagihkan.';

  @override
  String get m53SupplierInvoiceSourceMismatch =>
      'Supplier harus sesuai dokumen penerimaan.';

  @override
  String get m53SupplierInvoiceNeedsSupplier =>
      'Pilih supplier pada dokumen sebelum membuat tagihan.';

  @override
  String get m53SupplierArchived =>
      'Supplier diarsipkan. Aktifkan kembali sebelum membuat tagihan baru.';

  @override
  String get m53SupplierCreditNotAllowed =>
      'Supplier belum mengizinkan pembayaran tempo. Pemilik dapat memperbarui syarat supplier.';

  @override
  String get m53SupplierDueInvalid =>
      'Tanggal jatuh tempo wajib untuk tempo dan tidak boleh sebelum tanggal tagihan.';

  @override
  String get m53SupplierInvoiceCostUnknown =>
      'Lengkapi biaya seluruh baris penerimaan untuk membuat tagihan. Pemilik dapat merekonsiliasi total historis terpisah bila biaya lama tidak lengkap.';

  @override
  String get m53SupplierInvoicePrecision =>
      'Total sumber belum tepat pada satuan mata uang terkecil. Tinjau biaya dokumen; jangan membulatkan utang secara diam-diam.';

  @override
  String get m53SupplierPaymentInvalid =>
      'Nominal harus positif, tidak melebihi sisa tagihan, dan rincian kas harus cocok.';

  @override
  String get m53SupplierInvoiceExists =>
      'Penerimaan ini sudah memiliki tagihan aktif. Buka tagihan tersebut.';

  @override
  String get m53SupplierPaymentDateInvalid =>
      'Tanggal pembayaran tidak boleh di masa depan.';

  @override
  String get m53SupplierPaymentMissing => 'Pembayaran tidak ditemukan.';

  @override
  String get m53SupplierPaymentReversed => 'Pembayaran ini sudah dibalik.';

  @override
  String get m53SupplierCashReturnRequired =>
      'Catat uang yang benar-benar kembali ke laci, dengan pecahan tepat dan sesi kas aktif.';

  @override
  String get m53SupplierInvoiceDependencies =>
      'Balik pembayaran atau kredit efektif sebelum membatalkan tagihan.';

  @override
  String get m53SupplierInvoiceBlocksReceiptReversal =>
      'Batalkan tagihan terkait melalui pemilik sebelum membalik penerimaan.';

  @override
  String get backupSupplierFinanceInvalid =>
      'Arsip memiliki tagihan, pembayaran, atau hubungan kas supplier yang tidak konsisten.';

  @override
  String get m53SupplierCashOut => 'Pecahan uang keluar dari laci';

  @override
  String get m53SupplierPaymentConfirm =>
      'Konfirmasi pembayaran yang sudah dilakukan untuk satu tagihan ini. Aplikasi tidak mengeksekusi transfer.';

  @override
  String get m53SupplierSourcedrawer => 'Dari laci kas';

  @override
  String get m53SupplierSourcebank => 'Transfer / bank';

  @override
  String get m53SupplierSourceownerFunds => 'Dana pemilik';

  @override
  String get m53SupplierPay => 'Catat pembayaran';

  @override
  String get m53SupplierPaymentHelp =>
      'Catat pembayaran nyata untuk satu tagihan. Transfer tidak mengubah saldo laci. Jika pencatatan kas aktif, pembayaran dari laci memerlukan sesi dan pecahan uang keluar.';

  @override
  String get m53SupplierPayRemaining => 'Lunasi seluruh sisa';

  @override
  String get m53SupplierPaymentDate => 'Tanggal pembayaran';

  @override
  String get m53SupplierPaymentSource => 'Sumber pembayaran';

  @override
  String get m53SupplierPaymentReference => 'Referensi pembayaran (opsional)';

  @override
  String get m53SupplierPaymentNote => 'Catatan pembayaran (opsional)';

  @override
  String get m53SupplierInitialActual =>
      'Pembayaran awal yang dikonfirmasi pemilik';

  @override
  String get m53SupplierInvoiceConfirm =>
      'Simpan tagihan dari dokumen ini? Stok tidak diterima ulang. Untuk draft baru, penerimaan dan tagihan diposting bersama.';

  @override
  String get m53SupplierInvoiceNew => 'Buat / rekonsiliasi tagihan';

  @override
  String get m53SupplierInvoiceHelp =>
      'Tagihan bersifat opsional. Nilainya mengikuti biaya dokumen. Syarat tunai saja tidak membuktikan pembayaran; hanya pembayaran aktual yang mengurangi saldo.';

  @override
  String get m53SupplierHistoricalHelp =>
      'Dokumen lama belum mencatat supplier atau biaya barangnya belum lengkap. Hanya pemilik dapat mengonfirmasi supplier, total keuangan dan alasan rekonsiliasi. Ini tidak melengkapi HPP atau membagi biaya per barang secara tebakan.';

  @override
  String get m53SupplierInvoiceNumber => 'Nomor faktur (opsional)';

  @override
  String get m53SupplierInvoiceDate => 'Tanggal tagihan';

  @override
  String get m53SupplierInvoiceTerms => 'Kesepakatan pembayaran';

  @override
  String get m53SupplierTermsCash => 'Tunai / dibayar lunas';

  @override
  String get m53SupplierTermsCredit => 'Tempo / bayar sebagian';

  @override
  String get m53SupplierDue => 'Jatuh tempo';

  @override
  String get m53SupplierReportedInitial =>
      'Sudah dibayar menurut catatan (opsional)';

  @override
  String get m53SupplierReportedHelp =>
      'Nominal catatan ini bukan pembayaran aktual dan tidak mengurangi utang. Pemilik harus mengonfirmasi pembayaran nyata secara terpisah.';

  @override
  String get m53SupplierBillingCostsHelp =>
      'Biaya ditampilkan khusus untuk tagihan, walau preferensi harga beli tersembunyi. Ketuk baris untuk melengkapi biaya.';

  @override
  String get m53SupplierReceiveInvoice =>
      'Konfirmasi penerimaan + tagihan (opsional)';

  @override
  String get m53SupplierInvoices => 'Tagihan supplier';

  @override
  String get m53SupplierUnreconciled => 'Penerimaan belum direkonsiliasi';

  @override
  String get m53SupplierFilterall => 'Semua tagihan';

  @override
  String get m53SupplierFilteropen => 'Belum lunas';

  @override
  String get m53SupplierFilterpaid => 'Lunas';

  @override
  String get m53SupplierFilteroverdue => 'Terlambat';

  @override
  String get m53SupplierStatusunpaid => 'Belum dibayar';

  @override
  String get m53SupplierStatuspartial => 'Dibayar sebagian';

  @override
  String get m53SupplierStatuspaid => 'Lunas';

  @override
  String get m53SupplierStatusvoided => 'Dibatalkan';

  @override
  String get m53SupplierNext => 'Halaman berikutnya';

  @override
  String get m53SupplierFirst => 'Kembali ke halaman pertama';

  @override
  String get m53SupplierEmpty => 'Tidak ada dokumen pada filter ini.';

  @override
  String get m53SupplierPaid => 'Pembayaran efektif';

  @override
  String get m53SupplierCredit => 'Kredit diterapkan';

  @override
  String get m53SupplierRemaining => 'Sisa tagihan';

  @override
  String get m53SupplierDueToday => 'Jatuh tempo hari ini';

  @override
  String get m53SupplierNotDue => 'Belum jatuh tempo';

  @override
  String get m53SupplierOverdue => 'Lewat jatuh tempo';

  @override
  String get m53SupplierInvoiceVoid => 'Batalkan tagihan';

  @override
  String get m53SupplierAmendDue => 'Ubah jatuh tempo dengan alasan';

  @override
  String get m53SupplierPayments => 'Riwayat pembayaran';

  @override
  String get m53SupplierReversePayment => 'Batalkan pembayaran supplier';

  @override
  String get m53SupplierPaymentReversedLabel => 'Pembayaran sudah dibalik';

  @override
  String get m53SupplierCashReturned =>
      'Pecahan uang yang benar-benar dikembalikan';

  @override
  String get m53SupplierCorrectionHelp =>
      'Koreksi menyimpan jejak baru. Tulis alasan sebelum membatalkan, membalik pembayaran, atau mengubah jatuh tempo.';

  @override
  String get m53SupplierRetryPayment => 'Coba lagi pembayaran yang sama';

  @override
  String get m53SupplierCancelPendingPayment =>
      'Batalkan isian pembayaran tertunda';

  @override
  String get m53SupplierItems => 'Barang pada dokumen sumber';

  @override
  String get m53SupplierSummaryScope =>
      'Seluruh tagihan aktif supplier ini, saldo saat ini; pembayaran efektif bersih setelah pembalikan. Belum direkonsiliasi terpisah.';

  @override
  String get m53SupplierPurchases => 'Pembelian bruto dalam tagihan';

  @override
  String get m53ReturnSourceUnavailable =>
      'Penerimaan, barang atau batch asal tidak dapat ditelusuri untuk retur ini. Jangan menebak batch; tinjau dokumen asal.';

  @override
  String get m53ReturnSupplierRequired =>
      'Dokumen lama belum memiliki supplier. Pemilik perlu merekonsiliasi supplier secara eksplisit sebelum membuat retur.';

  @override
  String get m53ReturnQuantityInvalid =>
      'Jumlah harus positif dan tidak melebihi jumlah sumber yang masih boleh diretur.';

  @override
  String get m53ReturnStockUnavailable =>
      'Stok fisik pada batch asal tidak cukup untuk jumlah retur ini.';

  @override
  String get m53ReturnChanged =>
      'Draft, dokumen atau daftar retur berubah. Muat ulang dan tinjau sebelum melanjutkan.';

  @override
  String get m53ReturnLimit =>
      'Satu dokumen retur dibatasi 100 baris. Buat dokumen berikutnya untuk barang tambahan.';

  @override
  String get m53ReturnLineExists =>
      'Barang sumber sudah ada di draft. Ketuk baris untuk mengubah jumlahnya.';

  @override
  String get m53ReturnEmpty =>
      'Tambahkan setidaknya satu barang dari penerimaan asal.';

  @override
  String get m53ReturnConflict =>
      'Stok atau data barang berubah sejak baris dipilih. Tinjau jumlah dan saldo lagi sebelum konfirmasi; stok tidak ditimpa.';

  @override
  String get m53ReturnAlreadyReversed => 'Dokumen retur ini sudah dibalik.';

  @override
  String get m53ReturnCreditDependency =>
      'Retur ini memiliki kredit supplier yang disetujui. Pemilik harus menyelesaikan pembalikan kredit dan alokasinya dahulu.';

  @override
  String get m53ReturnReversalDependency =>
      'Ada mutasi stok atau perubahan batch setelah retur. Pembalikan persis tidak dapat dilakukan; tinjau riwayat dan kondisi barang.';

  @override
  String get m53ReturnBlocksReceiptReversal =>
      'Penerimaan ini memiliki retur fisik aktif. Selesaikan pembalikan retur yang sah sebelum membalik penerimaan.';

  @override
  String get backupSupplierReturnsInvalid =>
      'Arsip memiliki sumber, batch, nilai atau urutan retur supplier yang tidak konsisten.';

  @override
  String get m53SupplierReturn => 'Retur ke supplier';

  @override
  String get m53SupplierReturns => 'Retur supplier';

  @override
  String get m53ReturnQuantity => 'Jumlah retur (unit dasar)';

  @override
  String get m53ReturnConfirmHelp =>
      'Konfirmasi seluruh dokumen retur? Stok batch asal akan dikeluarkan memakai nilai rata-rata persediaan saat ini. Retur ini belum menjadi kredit yang disetujui atau uang masuk.';

  @override
  String get m53ReturnUndoHelp =>
      'Balik seluruh retur ini dengan alasan yang ditulis? Hanya dapat dilakukan bila belum ada mutasi stok atau kredit yang bergantung padanya. Tidak menghapus histori atau membatalkan penjualan pelanggan.';

  @override
  String get m53ReturnNoAutomaticCredit =>
      'Retur fisik dan persetujuan nilai kredit supplier adalah kejadian berbeda. Mengembalikan barang tidak otomatis mengurangi utang atau menambah uang laci.';

  @override
  String get m53ReturnStatusdraft => 'Draft retur — stok belum berubah';

  @override
  String get m53ReturnStatusposted => 'Retur diposting';

  @override
  String get m53ReturnStatuscancelled => 'Draft retur dibatalkan';

  @override
  String get m53ReturnUntrackedHelp =>
      'Untracked: saldo fisik tidak divalidasi';

  @override
  String get m53ReturnSaveReason => 'Simpan alasan pada draft';

  @override
  String get m53ReturnConfirm => 'Konfirmasi retur fisik';

  @override
  String get m53ReturnReview => 'Tinjau ulang saldo dan jumlah draft';

  @override
  String get m53ReturnCancel => 'Batalkan draft retur';

  @override
  String get m53ReturnCancelHelp =>
      'Batalkan draft ini? Stok belum berubah dan isian draft tetap tercatat sebagai dibatalkan.';

  @override
  String get m53ReturnSourceItems => 'Pilih barang dari penerimaan asal';

  @override
  String get m53ReturnEligible => 'Masih boleh diretur';

  @override
  String get m53ReturnPhysicalAvailable => 'Tersedia di batch asal';

  @override
  String get m53ReturnReversed => 'Retur sudah dibalik';

  @override
  String get m53ReturnPendingCredit =>
      'Retur fisik tercatat; nilai kredit belum disetujui';

  @override
  String get m53ReturnInventoryValue => 'Nilai persediaan yang keluar';

  @override
  String get m53ReturnUndo => 'Balik retur dengan alasan';

  @override
  String get m53ReturnListdrafts => 'Draft retur';

  @override
  String get m53ReturnListposted => 'Riwayat retur';

  @override
  String get m53ReturnListreceipts => 'Penerimaan asal';

  @override
  String get m53ReturnChooseReceipt => 'Buat draft dari penerimaan ini';

  @override
  String get m53CreditMissing => 'Kredit supplier tidak ditemukan.';

  @override
  String get m53CreditChanged =>
      'Saldo atau riwayat kredit berubah. Muat ulang dan tinjau sebelum melanjutkan.';

  @override
  String get m53CreditReturnUnavailable =>
      'Retur fisik belum tersedia atau sudah dibalik. Kredit baru tidak dapat disetujui.';

  @override
  String get m53CreditAlreadyApproved =>
      'Retur ini sudah memiliki kredit yang disetujui. Buka kredit tersebut.';

  @override
  String get m53CreditDateInvalid =>
      'Periksa tanggal. Tidak boleh di masa depan atau sebelum tanggal persetujuan/kegiatan asal yang dibalik.';

  @override
  String get m53CreditAmountInvalid =>
      'Nominal harus positif dan tidak melebihi kredit tersedia maupun sisa tagihan tujuan.';

  @override
  String get m53CreditTargetInvalid =>
      'Pilih tagihan aktif dari supplier dan mata uang yang sama.';

  @override
  String get m53CreditAllocationMissing => 'Alokasi kredit tidak ditemukan.';

  @override
  String get m53CreditAllocationReversed => 'Alokasi kredit sudah dibalik.';

  @override
  String get m53CreditDependencies =>
      'Balik alokasi dan refund efektif sebelum membalik persetujuan kredit.';

  @override
  String get m53CreditRefundMissing => 'Refund supplier tidak ditemukan.';

  @override
  String get m53CreditRefundReversed => 'Refund ini sudah dibalik.';

  @override
  String get m53CreditCashOutRequired =>
      'Masukkan pecahan uang yang benar-benar dikembalikan ke supplier dari sesi laci aktif.';

  @override
  String get backupSupplierCreditInvalid =>
      'Arsip memiliki persetujuan, alokasi, refund atau saldo kredit supplier yang tidak konsisten.';

  @override
  String get m53CreditApprove => 'Setujui nilai kredit supplier';

  @override
  String get m53CreditApproveConfirm =>
      'Konfirmasi nilai yang benar-benar disetujui supplier? Nilai ini berbeda dari nilai persediaan yang keluar. Alokasi ke tagihan asal dilakukan bersama, tanpa menerima uang otomatis.';

  @override
  String get m53CreditAppliedNow => 'Diterapkan ke tagihan asal sekarang';

  @override
  String get m53CreditAvailable => 'Kredit belum dialokasikan';

  @override
  String get m53CreditApprovalHelp =>
      'Isi nilai dan alasan berdasarkan persetujuan supplier, bukan perkiraan harga barang. Jumlah boleh berbeda dari nilai persediaan yang keluar. Sisa tagihan asal dikurangi paling banyak sebesar saldonya; kelebihan tetap menjadi kredit belum dialokasikan.';

  @override
  String get m53CreditNoInvoice =>
      'Tidak ada tagihan aktif asal. Kredit yang disetujui disimpan terpisah untuk alokasi atau refund berikutnya.';

  @override
  String get m53CreditApprovedValue => 'Nilai kredit disetujui';

  @override
  String get m53CreditApprovalDate => 'Tanggal persetujuan supplier';

  @override
  String get m53CreditAgreementReason => 'Alasan / bukti kesepakatan supplier';

  @override
  String get m53SupplierCredits => 'Kredit dan refund supplier';

  @override
  String get m53CreditRefund => 'Catat refund diterima';

  @override
  String get m53CreditAllocate => 'Terapkan ke satu tagihan';

  @override
  String get m53CreditCashReceived => 'Pecahan refund yang diterima laci';

  @override
  String get m53CreditRefundConfirm =>
      'Catat uang refund yang sudah diterima dari supplier? Ini memakai kredit tersedia, bukan pembayaran supplier baru atau transfer otomatis.';

  @override
  String get m53CreditAllocateConfirm =>
      'Terapkan kredit ke satu tagihan yang dipilih? Tidak ada pergerakan uang atau perubahan stok.';

  @override
  String get m53CreditRefundHelp =>
      'Hanya catat uang yang benar-benar diterima dari supplier. Kredit yang dipakai refund tidak dapat dialokasikan lagi ke tagihan. Transfer/bank tidak mengubah saldo laci.';

  @override
  String get m53CreditAllocateHelp =>
      'Satu alokasi untuk satu tagihan supplier yang sama. Saldo kredit dan tagihan diperiksa ulang saat konfirmasi. Alokasi ini tidak membayar uang dari laci.';

  @override
  String get m53CreditRefundAmount => 'Nominal refund diterima';

  @override
  String get m53CreditAllocationAmount => 'Nominal kredit diterapkan';

  @override
  String get m53CreditFillMaximum => 'Isi batas yang dapat digunakan';

  @override
  String get m53CreditRefundDate => 'Tanggal refund diterima';

  @override
  String get m53CreditAllocationDate => 'Tanggal alokasi kredit';

  @override
  String get m53CreditRefundDestination => 'Tujuan uang yang diterima';

  @override
  String get m53CreditDestinationdrawer => 'Masuk ke laci kas';

  @override
  String get m53CreditDestinationbank => 'Diterima melalui bank';

  @override
  String get m53CreditDestinationownerFunds => 'Diterima pemilik di luar laci';

  @override
  String get m53CreditDrawerOff =>
      'Pencatatan laci nonaktif. Nominal refund tetap dicatat, tetapi rincian dan saldo laci tidak dibuat. Buka pengaturan kas bila ingin mencatat pecahan dan sesi laci.';

  @override
  String get m53CreditSummaryScope =>
      'Seluruh kredit efektif supplier ini, saldo saat ini, terpisah per mata uang. Riwayat persetujuan yang dibalik tetap ada pada daftar.';

  @override
  String get m53CreditSummaryapproved => 'Total kredit efektif disetujui';

  @override
  String get m53CreditSummaryallocated => 'Kredit efektif diterapkan';

  @override
  String get m53CreditSummaryrefunded => 'Refund efektif diterima';

  @override
  String get m53CreditSummaryavailable => 'Kredit belum dialokasikan';

  @override
  String get m53CreditReversed => 'Persetujuan kredit dibalik';

  @override
  String get m53CreditChooseInvoice => 'Pilih satu tagihan tujuan';

  @override
  String get m53CreditReverseAllocation => 'Balik alokasi kredit';

  @override
  String get m53CreditCashSentBack => 'Pecahan uang dikembalikan ke supplier';

  @override
  String get m53CreditReverseRefund => 'Balik refund diterima';

  @override
  String get m53CreditReverse => 'Balik persetujuan kredit';

  @override
  String get m53CreditAllocations => 'Riwayat alokasi kredit';

  @override
  String get m53CreditRefunds => 'Riwayat refund supplier';

  @override
  String get m53CreditRefundReversedLabel => 'Refund sudah dibalik';

  @override
  String get m53CreditApprovedStatus =>
      'Nilai kredit disetujui; lihat alokasi dan saldonya';

  @override
  String get m53VisitMissing => 'Jadwal kunjungan tidak ditemukan.';

  @override
  String get m53VisitInputInvalid =>
      'Periksa jam dan catatan kunjungan (maksimal 1.000 karakter).';

  @override
  String get m53VisitChanged =>
      'Jadwal atau pilihan pengingat berubah. Muat ulang sebelum melanjutkan.';

  @override
  String get backupSupplierScheduleInvalid =>
      'Riwayat jadwal atau pengingat supplier pada arsip tidak konsisten.';

  @override
  String get m53ReminderUnavailable =>
      'Pengingat belum tersedia. Jadwal dan tagihan tetap tersimpan; periksa izin notifikasi dan pembatasan baterai.';

  @override
  String get m53SupplierSchedules => 'Jadwal dan pengingat supplier';

  @override
  String get m53SupplierReminderHelp =>
      'Pengingat H-1 pukul 09.00 waktu toko mengikuti izin dan pembatasan Android; waktunya dapat terlambat. H-1 yang sudah lewat tidak dikirim susulan. Pilihan notifikasi umum ada di Pengaturan pengingat.';

  @override
  String get m53ReminderPermissionSettings => 'Pengaturan pengingat';

  @override
  String get m53DueReminderList => 'Tagihan dengan jatuh tempo';

  @override
  String get m53VisitAdd => 'Tambah jadwal kunjungan';

  @override
  String get m53VisitFilter => 'Status kunjungan';

  @override
  String get m53VisitStatusplanned => 'Direncanakan';

  @override
  String get m53VisitStatuscompleted => 'Selesai';

  @override
  String get m53VisitStatuscancelled => 'Dibatalkan';

  @override
  String get m53VisitStatusall => 'Semua status';

  @override
  String get m53VisitEmpty => 'Tidak ada jadwal pada pilihan ini.';

  @override
  String get m53VisitAttention =>
      'Perlu perhatian: target H-1 sudah lewat. Tinjau tanggal dan status kunjungan.';

  @override
  String get m53VisitReview => 'Tinjau jadwal kunjungan';

  @override
  String get m53VisitNoPosting =>
      'Jadwal kunjungan tidak membuat penerimaan, tagihan atau pembayaran. Tanggal ini terpisah dari jatuh tempo tagihan.';

  @override
  String get m53VisitDate => 'Tanggal kunjungan';

  @override
  String get m53VisitTime => 'Jam kunjungan (opsional)';

  @override
  String get m53VisitNoTime => 'Tanpa jam tertentu';

  @override
  String get m53VisitClearTime => 'Hapus jam kunjungan';

  @override
  String get m53VisitReminder => 'Ingatkan H-1 kunjungan';

  @override
  String get m53VisitNote => 'Catatan kunjungan (opsional)';

  @override
  String get m53DueAttentionHelp =>
      'Tagihan berikut masih bersaldo. Tagihan hari ini atau terlambat tetap perlu ditinjau walau pengingat tidak tampil. Pembayaran sebagian mempertahankan pengingat; pelunasan membatalkannya.';

  @override
  String get m53DueReminderEmpty =>
      'Tidak ada tagihan jatuh tempo yang masih bersaldo.';

  @override
  String get m53DueReminder => 'Ingatkan H-1 jatuh tempo';

  @override
  String get m53ReminderDueTitle => 'Tagihan supplier jatuh tempo besok';

  @override
  String get m53ReminderVisitTitle => 'Kunjungan supplier besok';

  @override
  String m53ReminderPrivateBody(String supplier) {
    return '$supplier · Buka melalui akses Kelola.';
  }

  @override
  String get m53VisitNextDate => 'Tanggal kunjungan berikutnya';

  @override
  String get m53VisitNoFuture => 'Belum ada jadwal hari ini atau mendatang';

  @override
  String get m53Labels => 'Label QR barang';

  @override
  String get m53LabelHelp =>
      'QR berisi identitas barang SkyBee yang tetap sama saat nama, SKU atau harga berubah. Barcode lama tetap dapat dipakai. Scanner fisik harus mendukung QR (2D).';

  @override
  String get m53LabelPrinterSettings => 'Hubungkan atau atur printer';

  @override
  String get m53LabelPrinter => 'Printer label';

  @override
  String get m53LabelProtocol => 'Bahasa perintah yang didukung printer';

  @override
  String get m53LabelwidthMm => 'Lebar label (mm)';

  @override
  String get m53LabelheightMm => 'Tinggi label (mm)';

  @override
  String get m53LabelgapMm => 'Jarak antarkertas label (mm)';

  @override
  String get m53LabeloffsetXmm => 'Geser ke kanan (mm)';

  @override
  String get m53LabeloffsetYmm => 'Geser ke bawah (mm)';

  @override
  String get m53LabelmoduleDots => 'Ukuran modul QR (4–12 titik printer)';

  @override
  String get m53Labelfeed => 'Feed akhir untuk kertas kontinu (0–8 baris)';

  @override
  String get m53Labelcopies => 'Jumlah label (1–100)';

  @override
  String get m53LabelPrice => 'Tampilkan harga eceran saat ini';

  @override
  String get m53LabelGap => 'Gunakan kertas label bercelah';

  @override
  String get m53LabelGapAck =>
      'Saya sudah memastikan printer dapat memajukan label bercelah dengan protokol dan ukuran media yang dipilih.';

  @override
  String get m53LabelMediaHelp =>
      'Profil label terpisah dari struk. QR memakai ruang putih empat modul dan ukuran modul minimal empat titik. Media yang terlalu kecil ditolak. Uji satu label terlebih dahulu; ukuran fisik mengikuti spesifikasi printer. Tidak ada kalibrasi otomatis.';

  @override
  String get m53LabelSaveProfile => 'Simpan pengaturan label';

  @override
  String get m53LabelPreview => 'Pratinjau label';

  @override
  String get m53LabelTotalMedia => 'Media termasuk feed/celah';

  @override
  String get m53LabelPrint => 'Kirim label ke printer';

  @override
  String get m53LabelPaperWarning =>
      'Data terkirim belum membuktikan label tercetak. Periksa kertas dan pindai QR. Membuat pekerjaan baru dapat menghasilkan label tambahan, terutama jika hasil sebelumnya tidak diketahui.';

  @override
  String get m53LabelNewJob => 'Buat pekerjaan label baru';

  @override
  String get m53LabelPrinterMissing =>
      'Pilih dan simpan printer terlebih dahulu.';

  @override
  String get m53LabelProfileChanged =>
      'Pengaturan label berubah. Buka ulang layar untuk memuat versi terbaru.';

  @override
  String get m53LabelProductChanged =>
      'Data barang berubah. Tinjau pratinjau terbaru sebelum mencetak.';

  @override
  String get m53LabelCopiesInvalid => 'Jumlah label harus antara 1 dan 100.';

  @override
  String get m53LabelProfileInvalid =>
      'Ukuran, offset, modul QR atau feed label tidak valid.';

  @override
  String get m53LabelGapUnsupported =>
      'Pilih TSPL atau raster ESC/POS dan pastikan printer mendukung label bercelah dengan protokol tersebut.';

  @override
  String get m53LabelprintableWidthMm => 'Lebar area cetak (mm)';

  @override
  String get m53LabelPrintableWidthHelp =>
      'Kosongkan untuk memakai seluruh lebar label.';

  @override
  String get m53LabelWidthExceeded =>
      'Label atau area cetaknya terlalu lebar untuk printer yang dipilih.';

  @override
  String get m53LabelDoesNotFit =>
      'Isi label tidak muat. Perbesar media atau kurangi offset/harga opsional. Modul QR tidak diperkecil otomatis.';

  @override
  String get m53LabelSnapshotInvalid =>
      'Snapshot label tidak valid. Buat pekerjaan baru dari data barang yang valid.';

  @override
  String get backupLabelProfileInvalid =>
      'Pengaturan label dalam cadangan tidak valid.';

  @override
  String get m53LabelResume => 'Lanjutkan pekerjaan label yang sama';

  @override
  String get m53LabelTspl => 'TSPL (kontinu atau celah terkonfirmasi)';

  @override
  String get m53LabelIdentityInvalid =>
      'Identitas barang ini belum didukung untuk label QR. Data barang tidak diubah.';

  @override
  String get m53ReceiptPolicy => 'Kebijakan struk';

  @override
  String get m53ReceiptPolicyRequired =>
      'Wajib mencetak struk sebelum transaksi berikutnya';

  @override
  String get m53ReceiptPolicyHelp =>
      'Default nonaktif. Jika aktif saat penjualan disimpan, kasir tetap di hasil transaksi sampai struk dikonfirmasi sudah keluar atau pemilik menyetujui pengecualian satu transaksi. Stok, piutang dan uang tetap tersimpan sekali meski printer gagal. Mematikan kebijakan hanya berlaku untuk penjualan berikutnya; kewajiban yang sudah dicatat tetap harus diselesaikan.';

  @override
  String get m53ReceiptRequiredPending =>
      'Struk transaksi ini belum dipenuhi. Periksa kertas dan konfirmasikan, cetak ulang secara eksplisit, atau minta pengecualian pemilik sebelum belanja berikutnya.';

  @override
  String get m53ReceiptPolicyUnavailable =>
      'Perbarui SkyBee untuk mengatur kebijakan struk.';

  @override
  String get m53ReceiptPolicyChanged =>
      'Kebijakan struk berubah. Muat ulang pengaturan sebelum menyimpan.';

  @override
  String get m53ReceiptNotPending =>
      'Transaksi ini tidak lagi menunggu penyelesaian struk. Muat ulang hasil transaksi.';

  @override
  String get m53ReceiptConfirmationUnavailable =>
      'Pekerjaan ini belum dapat menjadi konfirmasi struk. Gunakan pengiriman struk untuk transaksi yang sama; label, kalibrasi dan pengiriman gagal tidak memenuhi syarat.';

  @override
  String get m53ReceiptPaperQuestion => 'Struk sudah tercetak?';

  @override
  String get m53ReceiptPaperInspect =>
      'Periksa kertas struk transaksi ini secara langsung. Sukses menulis byte, ACK atau status terkirim tidak membuktikan kertas keluar. Konfirmasi ini adalah pernyataan operator, bukan verifikasi fisik otomatis dari printer.';

  @override
  String get m53ReceiptPaperYes => 'Ya, saya sudah memeriksa struknya';

  @override
  String get m53ReceiptPaperHelp =>
      'Tidak ada cetak ulang otomatis ketika hasil ambigu. Konfirmasi hanya jika kertas benar-benar sudah keluar, termasuk dari pengiriman sebelumnya. Jika printer rusak atau kertas habis, pemilik dapat menyetujui pengecualian satu transaksi dengan alasan.';

  @override
  String get m53ReceiptOperatorConfirmed =>
      'Struk dikonfirmasi operator setelah pemeriksaan kertas.';

  @override
  String get m53ReceiptOwnerExcepted =>
      'Pengecualian struk satu transaksi telah disetujui pemilik.';

  @override
  String get m53ReceiptException => 'Minta pengecualian struk satu transaksi';

  @override
  String get m53ReceiptExceptionHelp =>
      'Penjualan sudah tersimpan. Pengecualian ini tidak membatalkan, menagih ulang atau mengubah stok/piutang/uang. Tulis alasan, lalu minta pemilik memasukkan ulang PIN untuk menyetujui transaksi ini saja. Alasan dan persetujuan dicatat; sesi pemilik dikunci kembali sesudah tindakan.';

  @override
  String get m53ReceiptExceptionReason => 'Alasan pengecualian';

  @override
  String get m53ReceiptExceptionReasonRequired =>
      'Isi alasan pengecualian, maksimal 1000 karakter.';

  @override
  String get m53ReceiptExceptionAuthenticate =>
      'Minta autentikasi pemilik dan setujui sekali';

  @override
  String get backupReceiptPolicyInvalid =>
      'Kebijakan, kewajiban atau konfirmasi struk dalam cadangan tidak valid.';

  @override
  String get m53OperationalReports => 'Laporan stok dan supplier';

  @override
  String get m53OperationalReportChanged =>
      'Data, akses, atau hari toko berubah. Muat ulang laporan.';

  @override
  String get m53OpInvoiceLevel => 'Per tagihan';

  @override
  String get m53OpSearch => 'Cari teks yang mengandung';

  @override
  String get m53OpApply => 'Terapkan / muat ulang';

  @override
  String get m53OpAllDates => 'Semua tanggal';

  @override
  String get m53OpCaptured => 'Snapshot diambil';

  @override
  String get m53OpWholeScope => 'Ringkasan seluruh scope filter';

  @override
  String get m53OpNoComparison => 'Belum ada data pembanding';

  @override
  String get m53OpEmpty => 'Tidak ada data sesuai filter';

  @override
  String get m53OpUnassigned => 'Tanpa kategori / supplier atau seluruh toko';

  @override
  String get m53OpNextPage => 'Halaman berikutnya (20 baris)';

  @override
  String get m53OpFirstPage => 'Kembali ke halaman pertama';

  @override
  String get m53OpCashAudit => 'Histori dan audit kas';

  @override
  String get m53OpCashPolicy => 'Kebijakan audit kas wajib';

  @override
  String get m53OpAssumptions => 'Dasar, cakupan dan batas perhitungan';

  @override
  String get m53OpNoSupplier => 'Tanpa supplier';

  @override
  String get m53OpNoCategory => 'Tanpa kategori';

  @override
  String get m53OpAppliedSearch => 'Pencarian yang diterapkan';

  @override
  String get m53OpSectionPotential => 'Potensi nilai jual stok';

  @override
  String get m53OpSectionVariance =>
      'Selisih stok / indikasi kekurangan barang';

  @override
  String get m53OpSectionSupplierInvoices => 'Hutang supplier saat ini';

  @override
  String get m53OpSectionSupplierPayments => 'Pembayaran supplier periode';

  @override
  String get m53OpSectionSupplierCredits => 'Saldo kredit supplier';

  @override
  String get m53OpSectionSupplierRefunds => 'Refund supplier periode';

  @override
  String get m53OpSectionUnreconciled => 'Penerimaan belum direkonsiliasi';

  @override
  String get m53OpSectionPendingReturns => 'Retur menunggu persetujuan kredit';

  @override
  String get m53OpHelpPotential =>
      'Stok terlacak yang layak jual × harga eceran saat ini. Estimasi laba kotor stok adalah potensi nilai jual dikurangi alokasi biaya rata-rata. Subtotal biaya/laba diketahui mengecualikan biaya belum lengkap. Produk arsip, kedaluwarsa dan tidak terlacak dipisahkan. Ini bukan ramalan, laba bersih, atau penjualan terealisasi; belum memasukkan promo/grosir, ongkos, pajak dan biaya operasional. Kelompok supplier memakai satu supplier utama opsional per produk. Filter memilih semua relasi master yang cocok. Hasil dari filter supplier berbeda dapat mencakup produk yang sama. Histori penerimaan mencatat supplier aktual. Kuantitas lintas satuan hanya jumlah unit dasar; bandingkan per produk.';

  @override
  String get m53OpHelpVariance =>
      'Hanya snapshot opname yang sudah diposting, bukan saldo hari ini. Kekurangan dapat berasal dari salah hitung, transaksi belum dicatat, kerusakan atau sebab lain; bukan bukti pencurian. Baris belum dihitung dan stok tidak terlacak bukan kehilangan. Nilai penyesuaian terpisah dari omzet/HPP penjualan.';

  @override
  String get m53OpHelpSupplierInvoices =>
      'Saldo SAAT INI, bukan saldo historis per tanggal. Pembelian, pembayaran efektif dan kredit terpakai berasal dari tagihan aktif. Tunggakan adalah bagian saldo belum lunas, bukan jumlah tambahan; tanpa due date bukan terlambat. Currency dipisahkan. Penerimaan belum direkonsiliasi dan retur belum disetujui tampil terpisah, bukan utang/kredit perkiraan. Cari nama supplier atau nomor tagihan.';

  @override
  String get m53OpHelpSupplierPayments =>
      'Pembayaran asli memakai tanggal pembayaran yang dicatat operator. Reversal memakai tanggal waktu pencatatannya dalam timezone toko. Pembayaran lama tetap ada pada periode aslinya meski dibalik kemudian. Dana pemilik/bank/laci dipisahkan; bukan seluruhnya kas toko. Periode ini tidak mengubah saldo utang saat ini atau HPP.';

  @override
  String get m53OpHelpSupplierCredits =>
      'Persetujuan kredit yang masih aktif: alokasi dan refund efektif mengurangi sisa kredit. Sisa kredit bukan pembayaran atau pengurangan utang sebelum dialokasikan.';

  @override
  String get m53OpHelpSupplierRefunds =>
      'Uang refund aktual dan reversal memakai tanggal kejadian yang dicatat operator. Rekening, laci dan dana pemilik dipisahkan. Tidak membuat penjualan atau HPP baru.';

  @override
  String get m53OpHelpUnreconciled =>
      'Penerimaan pembelian aktual yang belum mempunyai tagihan aktif. Stok awal, perubahan mode dan penerimaan dibalik dikecualikan. Jumlah dokumen bukan estimasi utang.';

  @override
  String get m53OpHelpPendingReturns =>
      'Retur fisik aktif tanpa persetujuan kredit aktif. Nilai carrying yang diketahui hanya nilai penyesuaian stok, bukan kredit yang disetujui atau pengurang utang.';

  @override
  String get m53OpGroupProduct => 'Per produk';

  @override
  String get m53OpGroupCategory => 'Per kategori';

  @override
  String get m53OpGroupSupplier => 'Per supplier';

  @override
  String get m53OpGroupStore => 'Seluruh toko';

  @override
  String get m53OpBalanceAll => 'Semua tagihan';

  @override
  String get m53OpBalanceOpen => 'Belum lunas';

  @override
  String get m53OpBalanceFuture => 'Belum jatuh tempo';

  @override
  String get m53OpBalanceToday => 'Jatuh tempo hari ini';

  @override
  String get m53OpBalanceOverdue => 'Terlambat';

  @override
  String get m53OpBalancePaid => 'Lunas';

  @override
  String get m53OpBalanceNoDue => 'Belum lunas tanpa due date';

  @override
  String get m53OpFieldProductCount => 'Jumlah produk';

  @override
  String get m53OpFieldTrackedProductCount => 'Produk terlacak';

  @override
  String get m53OpFieldUntrackedProductCount =>
      'Tidak dapat dihitung: jumlah stok tidak dilacak';

  @override
  String get m53OpFieldSaleableQuantity => 'Jumlah layak jual';

  @override
  String get m53OpFieldExcludedQuantity => 'Jumlah dikecualikan';

  @override
  String get m53OpFieldExpiredQuantity => 'Jumlah kedaluwarsa';

  @override
  String get m53OpFieldArchivedProductCount => 'Produk arsip';

  @override
  String get m53OpFieldPotentialMinor => 'Potensi nilai jual stok';

  @override
  String get m53OpFieldKnownCostMicros =>
      'Subtotal biaya terkait yang diketahui';

  @override
  String get m53OpFieldKnownExcludedCostMicros =>
      'Subtotal biaya stok dikecualikan yang diketahui';

  @override
  String get m53OpFieldKnownCostQuantity =>
      'Jumlah layak jual dengan biaya lengkap';

  @override
  String get m53OpFieldKnownGrossMicros =>
      'Estimasi laba kotor stok: subtotal biaya diketahui';

  @override
  String get m53OpFieldUnknownCostProductCount =>
      'Produk layak jual dengan biaya belum lengkap';

  @override
  String get m53OpFieldUnknownCostQuantity =>
      'Jumlah layak jual dengan biaya belum lengkap';

  @override
  String get m53OpFieldUnknownExcludedQuantity =>
      'Jumlah dikecualikan dengan biaya belum lengkap';

  @override
  String get m53OpFieldUncountedLineCount =>
      'Baris belum dihitung, bukan kehilangan';

  @override
  String get m53OpFieldComparisonLineCount => 'Baris pembanding sah';

  @override
  String get m53OpFieldBaselineQuantity => 'Jumlah sistem pada baseline';

  @override
  String get m53OpFieldPhysicalQuantity => 'Jumlah fisik final';

  @override
  String get m53OpFieldDeltaQuantity => 'Selisih jumlah (fisik − sistem)';

  @override
  String get m53OpFieldShortageQuantity => 'Jumlah kekurangan';

  @override
  String get m53OpFieldSurplusQuantity => 'Jumlah kelebihan';

  @override
  String get m53OpFieldKnownDeltaMicros =>
      'Subtotal selisih nilai yang diketahui';

  @override
  String get m53OpFieldKnownBaselineMicros =>
      'Subtotal nilai baseline diketahui';

  @override
  String get m53OpFieldKnownFinalMicros => 'Subtotal nilai final diketahui';

  @override
  String get m53OpFieldUnknownValueLineCount =>
      'Baris dengan nilai belum lengkap';

  @override
  String get m53OpFieldInvoiceCount => 'Jumlah tagihan';

  @override
  String get m53OpFieldPurchaseMinor => 'Total pembelian tertagih';

  @override
  String get m53OpFieldEffectivePaymentMinor => 'Total pembayaran efektif';

  @override
  String get m53OpFieldAppliedCreditMinor => 'Kredit/retur diterapkan';

  @override
  String get m53OpFieldRemainingMinor => 'Total utang belum lunas';

  @override
  String get m53OpFieldOpenInvoiceCount => 'Tagihan belum lunas';

  @override
  String get m53OpFieldNoDueMinor => 'Saldo tanpa due date';

  @override
  String get m53OpFieldDueTodayMinor => 'Saldo jatuh tempo hari ini';

  @override
  String get m53OpFieldFutureMinor => 'Saldo belum jatuh tempo';

  @override
  String get m53OpFieldOverdueMinor => 'Tunggakan lewat jatuh tempo';

  @override
  String get m53OpFieldOverdue17Minor => 'Tunggakan 1–7 hari';

  @override
  String get m53OpFieldOverdue830Minor => 'Tunggakan 8–30 hari';

  @override
  String get m53OpFieldOverdueOver30Minor => 'Tunggakan >30 hari';

  @override
  String get m53OpFieldPaidInvoiceCount => 'Tagihan lunas';

  @override
  String get m53OpFieldPaymentMinor => 'Pembayaran asli periode';

  @override
  String get m53OpFieldPaymentReversalMinor => 'Reversal pembayaran periode';

  @override
  String get m53OpFieldNetPaymentMinor => 'Pembayaran neto periode';

  @override
  String get m53OpFieldEventCount => 'Jumlah kejadian';

  @override
  String get m53OpFieldRefundMinor => 'Refund asli periode';

  @override
  String get m53OpFieldRefundReversalMinor => 'Reversal refund periode';

  @override
  String get m53OpFieldNetRefundMinor => 'Refund neto periode';

  @override
  String get m53OpFieldCreditCount => 'Persetujuan kredit aktif';

  @override
  String get m53OpFieldApprovedCreditMinor => 'Kredit disetujui';

  @override
  String get m53OpFieldAllocatedCreditMinor => 'Kredit dialokasikan';

  @override
  String get m53OpFieldRefundedCreditMinor => 'Kredit direfund efektif';

  @override
  String get m53OpFieldAvailableCreditMinor => 'Kredit belum dialokasikan';

  @override
  String get m53OpFieldUnreconciledReceiptCount =>
      'Penerimaan belum direkonsiliasi';

  @override
  String get m53OpFieldPendingReturnLineCount => 'Baris retur belum disetujui';

  @override
  String get m53OpFieldPendingReturnQuantity => 'Jumlah retur belum disetujui';

  @override
  String get m53OpFieldKnownPendingCarryingMicros =>
      'Subtotal carrying retur diketahui (bukan kredit)';

  @override
  String get m53OpFieldUnknownPendingValueLineCount =>
      'Baris retur dengan nilai tidak dapat dihitung';

  @override
  String get m53OpFieldPaymentDrawerMinor => 'Pembayaran neto: laci';

  @override
  String get m53OpFieldPaymentBankMinor => 'Pembayaran neto: bank';

  @override
  String get m53OpFieldPaymentOwnerFundsMinor =>
      'Pembayaran neto: dana pemilik';

  @override
  String get m53OpFieldRefundDrawerMinor => 'Refund neto: laci';

  @override
  String get m53OpFieldRefundBankMinor => 'Refund neto: bank';

  @override
  String get m53OpFieldRefundOwnerFundsMinor => 'Refund neto: dana pemilik';

  @override
  String get m53OpDetailProductId => 'ID produk';

  @override
  String get m53OpDetailSku => 'SKU';

  @override
  String get m53OpDetailBarcode => 'Kode lama';

  @override
  String get m53OpDetailCategory => 'Kategori data barang';

  @override
  String get m53OpDetailSupplier => 'Supplier data/dokumen';

  @override
  String get m53OpDetailSupplierId => 'ID supplier';

  @override
  String get m53OpDetailBaseUnit => 'Satuan dasar';

  @override
  String get m53OpDetailRetailPriceMinor => 'Harga eceran';

  @override
  String get m53OpDetailStockTracking => 'Pelacakan stok';

  @override
  String get m53OpDetailArchived => 'Arsip (1=ya)';

  @override
  String get m53OpDetailStocktakeId => 'ID opname';

  @override
  String get m53OpDetailOperationId => 'Dokumen mutasi';

  @override
  String get m53OpDetailPostedAt => 'Waktu posting';

  @override
  String get m53OpDetailReason => 'Alasan';

  @override
  String get m53OpDetailActorRole => 'Peran pencatat';

  @override
  String get m53OpDetailBaselineAt => 'Waktu baseline';

  @override
  String get m53OpDetailBaselineEpoch => 'Versi baseline';

  @override
  String get m53OpDetailBaselineQuantity => 'Jumlah baseline';

  @override
  String get m53OpDetailFinalQuantity => 'Jumlah fisik final';

  @override
  String get m53OpDetailSnapshotZone => 'Timezone snapshot';

  @override
  String get m53OpDetailInvoiceId => 'ID tagihan';

  @override
  String get m53OpDetailInvoiceDate => 'Tanggal tagihan';

  @override
  String get m53OpDetailDueDate => 'Jatuh tempo';

  @override
  String get m53OpDetailDaysOverdue => 'Hari terlambat';

  @override
  String get m53OpDetailStatus => 'Status';

  @override
  String get m53OpDetailCreditId => 'ID kredit';

  @override
  String get m53OpDetailSource => 'Sumber / tujuan dana';

  @override
  String get m53OpDetailKind => 'Jenis kejadian';

  @override
  String get m53OpDetailEventDate => 'Tanggal kejadian';

  @override
  String get m53OpDetailRecordedAt => 'Waktu pencatatan';

  @override
  String get m53OpDetailDateBasis => 'Dasar tanggal';

  @override
  String get m53OpDetailReturnId => 'ID retur';

  @override
  String get m53OpDetailApprovedDate => 'Tanggal persetujuan';

  @override
  String get m53OpDetailReceiptId => 'ID penerimaan';

  @override
  String get m53OpDetailGrouping => 'Tingkat pengelompokan';

  @override
  String get m53OpBasisPotential =>
      'Harga eceran saat ini; biaya rata-rata; hanya stok terlacak layak jual. Laba hanya subtotal dengan biaya lengkap.';

  @override
  String get m53OpBasisVariance =>
      'Snapshot opname selesai; bukan dugaan pencurian atau saldo stok hari ini.';

  @override
  String get m53OpBasisSupplierInvoices =>
      'Saldo saat ini. Tunggakan adalah bagian dari saldo belum lunas.';

  @override
  String get m53OpBasisSupplierPayments =>
      'Tanggal pembayaran operator; reversal menurut tanggal pencatatan toko.';

  @override
  String get m53OpBasisSupplierCredits =>
      'Persetujuan aktif, alokasi dan refund efektif.';

  @override
  String get m53OpBasisSupplierRefunds =>
      'Refund aktual dan reversal menurut tanggal kejadian operator.';

  @override
  String get m53OpBasisUnreconciled =>
      'Penerimaan aktual belum tertagih; jumlah ini bukan nilai utang.';

  @override
  String get m53OpBasisPendingReturns =>
      'Retur fisik belum disetujui bukan pengurang utang.';

  @override
  String get m53OpValueTracked => 'Dilacak';

  @override
  String get m53OpValueUntracked => 'Tidak dilacak';

  @override
  String get m53OpValuePaid => 'Lunas';

  @override
  String get m53OpValueUnpaid => 'Belum dibayar';

  @override
  String get m53OpValuePartial => 'Sebagian';

  @override
  String get m53OpValueDrawer => 'Laci';

  @override
  String get m53OpValueBank => 'Bank';

  @override
  String get m53OpValueOwnerFunds => 'Dana pemilik';

  @override
  String get m53OpValueOriginal => 'Asli';

  @override
  String get m53OpValueReversal => 'Pembalikan';

  @override
  String get m53OpValueRecordedShopDate =>
      'Tanggal pencatatan dalam timezone toko';

  @override
  String get m53OpValueOperatorEventDate =>
      'Tanggal kejadian yang dicatat operator';

  @override
  String get m53OpAllSuppliers => 'Semua supplier';

  @override
  String get m53OpAllCategories => 'Semua kategori';

  @override
  String get m53RetentionTitle => 'Bersihkan cadangan lama';

  @override
  String get m53RetentionHelp =>
      'Hanya arsip cadangan milik toko dan asal instalasi ini yang dibersihkan. Database aktif dan transaksi lama tetap disimpan.';

  @override
  String get m53RetentionOff => 'Nonaktif';

  @override
  String get m53RetentionSeven => 'Simpan minimum 7 versi';

  @override
  String get m53RetentionAge90 => 'Umur lebih dari 90 hari';

  @override
  String get m53RetentionCurrent => 'Kebijakan tersimpan';

  @override
  String get m53RetentionLocalFloor =>
      'Tetap simpan sedikitnya 3 cadangan valid terbaru.';

  @override
  String get m53RetentionDriveFloor =>
      'Tetap simpan sedikitnya 7 cadangan valid terbaru.';

  @override
  String get m53RetentionConnectDrive =>
      'Hubungkan akun Drive di halaman cadangan untuk mengatur retensi Drive.';

  @override
  String get m53RetentionPreview => 'Tinjau kebijakan dan jumlah';

  @override
  String get m53RetentionReviewTitle => 'Tinjau sebelum mengaktifkan';

  @override
  String get m53RetentionTotal => 'Arsip diperiksa';

  @override
  String get m53RetentionEligible => 'Memenuhi syarat pembersihan';

  @override
  String get m53RetentionProtected => 'Tetap disimpan atau dilindungi';

  @override
  String get m53RetentionFloor => 'Minimum cadangan valid terbaru';

  @override
  String get m53RetentionStore => 'ID toko';

  @override
  String get m53RetentionOrigin => 'Asal instalasi';

  @override
  String get m53RetentionAccount => 'Identitas akun Drive';

  @override
  String get m53RetentionNextBackup =>
      'Konfirmasi ini hanya menyimpan kebijakan. Pembersihan berlangsung sesudah cadangan baru berikutnya berhasil dan tervalidasi, maksimal 30 arsip per siklus. Jumlah dapat berubah.';

  @override
  String get m53RetentionConfirm => 'Simpan kebijakan ini';

  @override
  String get m53RetentionSaved =>
      'Kebijakan tersimpan. Belum ada arsip yang dihapus oleh tindakan ini.';

  @override
  String get m53RetentionNeedsBackup =>
      'Buat cadangan lokal pertama terlebih dahulu. Jika cadangan sudah ada, periksa akses Pemilik dan coba muat ulang.';

  @override
  String get m53RetentionReviewFailed =>
      'Pratinjau belum dapat diverifikasi. Periksa akses, kunci pemulihan, dan koneksi Drive bila digunakan.';

  @override
  String get m53RetentionPreviewExpired =>
      'Pratinjau berubah atau akses berakhir. Tinjau kembali sebelum menyimpan.';

  @override
  String get m53RetentionProtectionHelp =>
      'Pembersihan mempertahankan arsip historis, cadangan pengaman, cadangan yang ditandai simpan, arsip yang masih dipakai, serta arsip dengan bukti, umur atau kunci pemulihan yang belum terverifikasi. Status lokal dan Drive terpisah.';

  @override
  String get m53RetentionDeferred =>
      'Cadangan lokal berhasil; pembersihan ditunda karena belum dapat diverifikasi.';

  @override
  String get m53RetentionLastDeleted =>
      'Arsip lokal dibersihkan pada siklus terakhir';

  @override
  String get m53RetentionPin => 'Lindungi arsip dari pembersihan';

  @override
  String get m53RetentionAutoProtected =>
      'Dilindungi otomatis: safety, cadangan masih dipakai, atau bukti/kunci belum terverifikasi.';

  @override
  String get m53RetentionReload => 'Muat ulang';

  @override
  String get m53ResetTitle => 'Hapus seluruh data toko di perangkat ini';

  @override
  String get m53ResetWarning =>
      'Seluruh data toko di perangkat ini akan dihapus, termasuk barang, transaksi, pelanggan, dan pengaturan. Tindakan ini tidak dapat dibatalkan. Buat dan periksa cadangan terlebih dahulu jika data masih diperlukan.';

  @override
  String get m53ResetArchivesKept =>
      'Cadangan lokal dan Google Drive tetap tersedia. Setelah data dihapus, SkyBee kembali ke penyiapan toko.';

  @override
  String get m53ResetRecoveryReminder =>
      'Simpan kode pemulihan cadangan portabel di luar aplikasi dan periksa salinannya sebelum menghapus toko. PIN bukan kode pemulihan cadangan. Cadangan tidak dapat dipulihkan tanpa kode yang sesuai.';

  @override
  String get m53ResetMakeBackup => 'Buat dan periksa cadangan';

  @override
  String get m53ResetSafetyBackup =>
      'Buat cadangan lokal terakhir sebelum menghapus';

  @override
  String get m53ResetRecoveryRequired =>
      'Siapkan kode pemulihan melalui menu cadangan untuk membuat cadangan lokal. Google Drive tersedia sebagai pilihan di menu tersebut.';

  @override
  String get m53ResetRecoveryAcknowledged =>
      'Saya telah menyimpan dan memeriksa salinan kode pemulihan di luar aplikasi.';

  @override
  String get m53ResetNoRecoveryAcknowledged =>
      'Saya memahami belum ada kode pemulihan cadangan aktif. Cadangan lama tetap memerlukan kodenya sendiri.';

  @override
  String get m53ResetNoBackupAcknowledged =>
      'Saya memilih melanjutkan tanpa cadangan lokal terakhir dan memahami data yang belum dicadangkan akan hilang.';

  @override
  String get m53ResetAction => 'Hapus data toko';

  @override
  String get m53ResetFinalTitle => 'Hapus seluruh data toko sekarang?';

  @override
  String get m53ResetChanged =>
      'Toko sudah berubah. Kembali dan tinjau ulang sebelum menghapus.';

  @override
  String get m53ResetConfirmationRequired =>
      'Periksa cadangan, kode pemulihan, dan konfirmasi penghapusan terlebih dahulu.';

  @override
  String get m53ResetComplete =>
      'Data toko telah dihapus. Mulai penyiapan toko baru.';

  @override
  String get m53ResetOutcomeCheck =>
      'Hasil penghapusan belum dapat dipastikan. Periksa apakah toko lama masih terbuka atau penyiapan toko ditampilkan sebelum melanjutkan.';

  @override
  String get m53ResetBack => 'Kembali';

  @override
  String get m53ResetRetry => 'Muat ulang';

  @override
  String get m53SetupRequired => 'Selesaikan penyiapan toko terlebih dahulu.';

  @override
  String get m53BackupResumeInvalid =>
      'Cadangan yang sebelumnya dibuat hilang, berubah, atau tidak dapat diperiksa. Buat cadangan baru. Berkas lama yang masih ada tetap disimpan.';

  @override
  String get m54EmployeeHardLocked =>
      'Akses karyawan terkunci. Hubungi pemilik untuk membuka kunci melalui Pengamanan.';

  @override
  String get m54UnlockCashier => 'Buka blokir percobaan PIN Kasir';

  @override
  String get m54UnlockWarehouse => 'Buka blokir percobaan PIN Gudang';

  @override
  String get m54RecoveryWordCount =>
      'Sertakan tepat 24 kata pemulihan (atau kode lama 64 karakter hex).';

  @override
  String get m54RecoveryWordInvalid =>
      'Ada kata yang tidak terdaftar. Gunakan kata English pada lembar pemulihan.';

  @override
  String get m54RecoveryChecksumInvalid =>
      'Checksum kunci tidak cocok. Periksa urutan dan ejaan semua kata.';

  @override
  String get m54RecoveryQrInvalid =>
      'QR ini bukan QR pemulihan SkyBee yang didukung.';

  @override
  String get m54ShelfNotRegistered =>
      'Rak ini belum terdaftar. Pilih rak yang tersedia atau tambahkan rak baru.';

  @override
  String get m54FieldInvalid => 'Periksa nilai pada kolom ini.';

  @override
  String get m54WarrantyFeature => 'Garansi produk';

  @override
  String get m54WarrantyHelp =>
      'Catat masa garansi produk dalam bulan dan cetak batasnya pada struk penjualan baru.';

  @override
  String get m54WarrantyMonths => 'Masa garansi (bulan, opsional)';

  @override
  String get m54WarrantyMonthsInvalid =>
      'Masukkan 1–1200 bulan atau kosongkan.';

  @override
  String get m54ReceiptCodeFormat => 'Format kode struk';

  @override
  String get m54ReceiptBarcode => 'Barcode 1D (Code 128)';

  @override
  String get m54ReceiptQr => 'Kode QR 2D';

  @override
  String get m54ReceiptCodeHelp =>
      'Code 128 perlu minimal 352 dot cetak. Profil yang lebih sempit mencetak kode QR. Referensi struk selalu bisa diketik manual.';

  @override
  String get m54ReturnQuantity =>
      'Pilih jumlah dalam batas unit yang masih dapat diretur.';

  @override
  String get m54ReturnReason => 'Masukkan alasan retur (1–500 karakter).';

  @override
  String get m54ReturnChanged =>
      'Saldo penjualan atau sisa unit berubah. Tinjau ulang retur.';

  @override
  String get m54ReturnQuarantineRequired =>
      'Barang ini tidak dapat kembali ke stok layak jual. Pilih karantina.';

  @override
  String get m54ReturnDependent =>
      'Retur sudah tercatat. Penjualan asal dan pembayarannya tidak dapat dibatalkan di sini.';

  @override
  String get m54SaleReturnStock => 'Retur penjualan';

  @override
  String get m54RefundUnavailable =>
      'Retur ini tidak memiliki pengembalian dana tertunda.';

  @override
  String get m54RefundSettled => 'Refund dibayarkan';

  @override
  String get m54ReturnConditionRequired => 'Pilih kondisi barang yang diretur.';

  @override
  String get m54ReturnCondition => 'Kondisi barang';

  @override
  String get m54ReturnGood => 'Layak jual';

  @override
  String get m54ReturnQuarantine => 'Rusak / Karantina';

  @override
  String get m54ReturnSold => 'Terjual';

  @override
  String get m54ReturnRemaining => 'Bisa diretur';

  @override
  String get m54WarrantyUntil => 'Garansi s/d';

  @override
  String get m54ReturnQuantityLabel => 'Jumlah diretur';

  @override
  String get m54ReturnLookup => 'Kode atau referensi struk';

  @override
  String get m54ReturnFind => 'Cari penjualan';

  @override
  String get m54ReturnSourceFound => 'Penjualan asal ditemukan.';

  @override
  String get m54ReturnSaved => 'Dokumen retur tersimpan';

  @override
  String get m54ReturnDebtReduction => 'Pengurangan piutang';

  @override
  String get m54ReturnReasonLabel => 'Alasan retur';

  @override
  String get m54ReturnReview => 'Tinjau retur';

  @override
  String get m54ReturnAmount => 'Nilai retur';

  @override
  String get m54ReturnOwnerRequired =>
      'Garansi sudah berakhir. Pemilik perlu menyetujui retur ini.';

  @override
  String get m54ReturnSave => 'Simpan retur';

  @override
  String get m54ReturnAnother => 'Cari struk lain';

  @override
  String get m54RefundPending => 'Menunggu pengembalian dana';

  @override
  String get m54RefundRecord => 'Catat pengembalian dana';

  @override
  String get m54RefundHelp =>
      'Selesaikan pengembalian dana kepada pelanggan, lalu catat metode yang benar-benar dipakai.';

  @override
  String get m54RefundMethod => 'Metode pengembalian dana';

  @override
  String get m54RefundCash => 'Tunai';

  @override
  String get m54RefundQris => 'QRIS di luar aplikasi';

  @override
  String get m54RefundTransfer => 'Transfer di luar aplikasi';

  @override
  String get m54RefundConfirmed =>
      'Saya sudah memberikan pengembalian dana ini kepada pelanggan.';

  @override
  String get m54QrisImageTitle => 'Gambar QRIS toko';

  @override
  String get m54QrisImageHelp =>
      'Pilih gambar QRIS toko yang sudah Anda miliki. Seluruh gambar disimpan secara privat di database toko. Kasir tetap memeriksa pembayaran secara manual.';

  @override
  String get m54QrisImageMissing => 'Gambar QRIS belum diatur.';

  @override
  String get m54QrisImageChoose => 'Pilih gambar QRIS';

  @override
  String get m54QrisImageRemove => 'Hapus gambar QRIS';

  @override
  String get m54QrisImageChanged =>
      'Gambar aktif sudah berubah. Muat ulang pengaturan sebelum menyimpan.';

  @override
  String get m54QrisImageInvalid =>
      'Pilih gambar statis yang dapat dibuka, minimal 64 piksel per sisi dan maksimum 4 MiB.';

  @override
  String get m54RoundingChanged =>
      'Aturan atau potongan pembulatan berubah. Tinjau kembali total dan kembalian.';

  @override
  String get m54RoundingInvalid =>
      'Pilih kelipatan pembulatan yang tersedia untuk mata uang ini.';

  @override
  String get m54NonCashUnconfirmed =>
      'Periksa dan konfirmasi kembali pembayaran nontunai.';

  @override
  String get m54NonCashTooLarge =>
      'Pembayaran nontunai tidak boleh melebihi tagihan.';

  @override
  String get m54UseSaleReturn =>
      'Gunakan Retur penjualan untuk transaksi dengan pembayaran nontunai.';

  @override
  String get m54CheckoutMethod => 'Metode pembayaran';

  @override
  String get m54PayQris => 'QRIS + tunai opsional';

  @override
  String get m54PayTransfer => 'Transfer + tunai opsional';

  @override
  String get m54NonCashAmount => 'Nominal nontunai';

  @override
  String get m54ManualPaymentNotice =>
      'Pembayaran diperiksa manual oleh kasir.';

  @override
  String get m54ManualPaymentConfirm =>
      'Pembayaran sudah saya periksa dan terima.';

  @override
  String get m54ManualPaymentRecorded =>
      'Pembayaran nontunai dikonfirmasi manual oleh kasir.';

  @override
  String get m54BeforeRounding => 'Tagihan sebelum pembulatan';

  @override
  String get m54CashRounding => 'Potongan pembulatan tunai';

  @override
  String get m54CashRoundingHelp =>
      'Potongan membulatkan ke bawah bagian tunai yang dilunasi. Nominal nontunai dan piutang tetap utuh.';

  @override
  String get m54RoundingStep => 'Kelipatan pembulatan';

  @override
  String get m54RoundingOff => 'Nonaktif';

  @override
  String get m54UndoPieces => 'Urungkan perubahan pecahan';

  @override
  String get m54ManualPieces => 'Ketik jumlah per pecahan';

  @override
  String get m54NetCash => 'Tunai bersih';

  @override
  String get m54ReturnByDate => 'Cari menurut tanggal penjualan';

  @override
  String get m54SaleReceiptOnly => 'Gunakan kode struk ini di Retur penjualan.';

  @override
  String get m54WarrantyDisabled =>
      'Fitur garansi sedang nonaktif. Muat ulang formulir.';

  @override
  String get m54RecoveryOnly =>
      'Gunakan QR rahasia ini hanya pada alur pemulihan toko.';

  @override
  String get m54EmployeeUnlocked =>
      'Blokir dicabut. Masukkan PIN Kasir untuk melanjutkan.';

  @override
  String get m54UnblockOwnerHelp =>
      'Masukkan PIN pemilik untuk mencabut blokir percobaan Kasir. Kunci Kasir tetap aktif; sesi lama dicabut.';

  @override
  String get m54CashVoluntaryOpenFirst =>
      'Pencatatan sukarela dimulai lewat Buka sesi kas. Kebijakan toko tidak berubah otomatis.';

  @override
  String get m54CashNextSessionRequired =>
      'Konfirmasikan bahwa perubahan berlaku mulai sesi berikutnya. Sesi terbuka tetap memakai kebijakan semula.';

  @override
  String get m54CashNextSession => 'Berlaku mulai sesi berikutnya?';

  @override
  String get m54CashNextSessionHelp =>
      'Perubahan hanya untuk sesi berikutnya. Mode, saldo awal dan histori sesi yang masih terbuka tidak diubah. Tutup sesi tersebut dengan hitungan fisik yang sebenarnya.';

  @override
  String get m54CashVoluntaryStoredOff =>
      'Kebijakan toko tetap Nonaktif. Sesi sukarela yang terbuka tetap mencatat uang sampai ditutup.';

  @override
  String get m54CashStoredPolicy => 'Kebijakan tersimpan';

  @override
  String get m54CashAuthenticationCancelled =>
      'Autentikasi dibatalkan. Kebijakan belum disimpan; pilihan Anda tetap tersedia.';

  @override
  String get m54CashSessionOpen => 'Sesi kas terbuka — perlu ditutup';

  @override
  String get m54ScanRouteChanged =>
      'Scan dibatalkan karena layar berubah. Pindai ulang pada kolom yang aktif.';

  @override
  String get m54ReceiptScanQueueFull =>
      'Antrean scan penuh. Tunggu pemrosesan selesai, lalu pindai kembali kode terakhir.';

  @override
  String get m54ReceiptDecrease => 'Kurangi jumlah satu unit';

  @override
  String get m54ReceiptQuantityChanged =>
      'Jumlah pada draft dikurangi satu unit.';

  @override
  String get m54SupplierReceiptActual =>
      'Pembayaran awal yang sudah diserahkan';

  @override
  String get m54SupplierLinksHelp =>
      'Pilih supplier dari saran. Ketuk satu chip untuk menandai supplier utama opsional. Nota tetap mencatat supplier setiap penerimaan.';

  @override
  String get m54SupplierLinkArchived => 'Diarsipkan';

  @override
  String get m54StockReservedForSupplier =>
      'Sebagian stok sudah disiapkan untuk retur supplier. Kurangi jumlah atau lepaskan reservasi terlebih dahulu.';

  @override
  String get m54ReturnReviewReservation =>
      'Tinjau draft lama untuk mereservasi jumlah sebelum konfirmasi.';

  @override
  String get m54ReturnCountPhysical => 'Masukkan jumlah fisik yang disiapkan';

  @override
  String get m54PrepareReturn => 'Siapkan retur';

  @override
  String get m54PreparedReturns => 'Retur yang disiapkan';

  @override
  String get m54PrepBatch => 'Batch stok terlacak';

  @override
  String get m54PrepQuarantine => 'Karantina retur pelanggan';

  @override
  String get m54PrepObserved => 'Jumlah fisik yang dihitung';

  @override
  String get m54PrepUnknownOrigin => 'Asal supplier belum diketahui';

  @override
  String get m54PrepReceiptOrigin => 'Batch terkait penerimaan asli';

  @override
  String get m54PrepPhysicalHelp =>
      'Pilih kelompok fisik yang disiapkan. Barcode mengenali produk. Ketersediaan dihitung per batch, karantina, atau hasil hitung fisik.';

  @override
  String get m54PrepProductFound => 'Produk ditemukan';

  @override
  String get m54PrepChooseSource => 'Pilih kelompok fisik';

  @override
  String get m54PrepReason => 'Alasan atau catatan';

  @override
  String get m54PrepObservationHelp =>
      'Hitung kelompok yang benar-benar baru disiapkan. Untuk barang yang sudah dihitung, pilih catatan hitung yang ada.';

  @override
  String get m54PrepObserve => 'Catat kelompok fisik baru';

  @override
  String get m54PrepCostReceipt => 'Biaya acuan per unit dari nota';

  @override
  String get m54PrepCostReturn => 'Biaya acuan per unit dari HPP retur';

  @override
  String get m54PrepCostAverage => 'Biaya acuan per unit dari rata-rata stok';

  @override
  String get m54PrepCostReference => 'Biaya referensi per unit dari produk';

  @override
  String get m54PrepCostUnknown => 'Biaya acuan belum diketahui';

  @override
  String get m54PrepDispatch => 'Catat penyerahan';

  @override
  String get m54PrepDispatched => 'Unit diserahkan';

  @override
  String get m54PrepDispatchHelp =>
      'Masukkan jumlah yang benar-benar diterima supplier pada setiap baris. Jumlah kosong berarti belum diserahkan.';

  @override
  String get m54PrepAcceptAll => 'Isi seluruh jumlah';

  @override
  String get m54PrepRejectRemaining => 'Tolak sisa dan lepaskan reservasinya';

  @override
  String get m54PrepRetainRemaining => 'Sisa tetap disiapkan di draft';

  @override
  String get m54PrepCreditClaim => 'Klaim kredit supplier tertunda';

  @override
  String get m54ReceiptPhotos => 'Foto nota';

  @override
  String get m54ReceiptPhotoTake => 'Ambil foto nota';

  @override
  String get m54ReceiptPhotoStart => 'Buka pratinjau kamera';

  @override
  String get m54ReceiptPhotoCaptureHelp =>
      'Pastikan tulisan dan angka terbaca. Untuk nota panjang, ambil beberapa halaman.';

  @override
  String get m54ReceiptPhotoPage => 'Halaman';

  @override
  String get m54ReceiptPhotoPreview => 'Pratinjau foto nota';

  @override
  String get m54ReceiptPhotoEmpty => 'Belum ada foto pada penerimaan ini.';

  @override
  String get m54ReceiptPhotoRetake => 'Ambil ulang';

  @override
  String get m54ReceiptPhotoRotate => 'Putar 90 derajat';

  @override
  String get m54ReceiptPhotoDeleteHelp =>
      'Hapus halaman foto ini dari draft penerimaan?';

  @override
  String get m54ReceiptPhotoLimit => 'Maksimum delapan foto per penerimaan.';

  @override
  String get m54ReceiptPhotoInvalid =>
      'Foto tidak valid atau terlalu besar. Ambil ulang atau bagi menjadi beberapa halaman.';

  @override
  String get m54ReceiptPhotoUnavailable =>
      'Kamera belum dapat mengambil foto. Coba buka kembali pratinjau.';

  @override
  String get backupReceiptPhotoInvalid =>
      'Cadangan memuat foto nota rusak atau tidak sesuai dengan penerimaannya.';

  @override
  String get m54PurchaseHistory => 'Histori pembelian';

  @override
  String get m54PurchaseNotRecorded => 'Tidak dicatat';

  @override
  String m54PurchaseInputCost(String cost, String unit) {
    return 'Harga beli $cost / $unit';
  }

  @override
  String m54PurchaseSupplier(String name) {
    return 'Supplier $name';
  }

  @override
  String get m54PurchaseReversed => 'Penerimaan telah dibalik';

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
    return 'Kedaluwarsa $value';
  }

  @override
  String get m54PurchaseCostHigher => 'Biaya per pcs naik';

  @override
  String get m54PurchaseCostLower => 'Biaya per pcs turun';

  @override
  String get m54PurchaseCostUnchanged => 'Biaya per pcs tetap';

  @override
  String get m54WarehouseSort => 'Urut berdasarkan';

  @override
  String get m54WarehouseStockPriority => 'Prioritas stok';

  @override
  String get m54WarehouseModified => 'Terakhir dikelola';

  @override
  String get m54WarehousePopularity => 'Paling laku';

  @override
  String get m54SortDescending => 'Urutan menurun';

  @override
  String get m54SortAscending => 'Urutan menaik';

  @override
  String get m54CashierFavorites => 'Barang Favorit';

  @override
  String get m54CashierFavoritesEmpty =>
      'Belum ada barang favorit yang dapat dijual. Barang akan muncul setelah ada penjualan.';

  @override
  String get m54MemberHistory => 'Histori transaksi member';

  @override
  String get m54MemberHistoryDateInvalid =>
      'Tanggal akhir harus sama dengan atau sesudah tanggal mulai.';

  @override
  String get m54MemberNetPurchases => 'Pembelian bersih periode ini';

  @override
  String get m54MemberCurrentDebt => 'Piutang pelanggan saat ini';

  @override
  String get m54MemberSale => 'Penjualan';

  @override
  String get m54MemberSaleReversal => 'Pembalikan penjualan';

  @override
  String get m54MemberSaleReturn => 'Retur penjualan';

  @override
  String get m54MemberRepayment => 'Pembayaran piutang';

  @override
  String get m54MemberRepaymentReversal => 'Pembalikan pembayaran piutang';

  @override
  String get m54MemberRefund => 'Pengembalian dana';

  @override
  String get m54MemberHasDebt => 'Punya utang';

  @override
  String get m54MemberLastAdded => 'Terakhir ditambahkan';

  @override
  String get m54MemberMostVisits => 'Kunjungan terbanyak';

  @override
  String get m54MemberHighestDebt => 'Utang terbanyak';

  @override
  String get m54MemberNameHelp =>
      'Gunakan nama yang mudah Anda kenali. Pelanggan dengan nama sama dibedakan melalui nomor telepon.';

  @override
  String get m54ArchiveSelect => 'Pilih arsip';

  @override
  String get m54ArchiveSelectLoaded => 'Pilih semua item yang dimuat';

  @override
  String get m54ArchiveSelected => 'Dipilih';

  @override
  String get m54ArchiveReview => 'Tinjau penghapusan permanen';

  @override
  String get m54ArchiveDeleteForever => 'Hapus permanen';

  @override
  String get m54ArchiveIrreversible =>
      'Penghapusan tidak dapat diurungkan. Sebaiknya buat cadangan lokal sebelum melanjutkan. Hanya item pada daftar Dapat dihapus yang akan dihapus.';

  @override
  String get m54ArchiveEligible => 'Dapat dihapus';

  @override
  String get m54ArchiveProtected => 'Dipertahankan';

  @override
  String get m54ArchiveStockOrValue =>
      'Masih memiliki stok fisik atau nilai persediaan.';

  @override
  String get m54ArchiveReference =>
      'Dipertahankan karena digunakan pada transaksi atau memiliki catatan terkait.';

  @override
  String get m54ArchiveScopeChanged =>
      'Arsip atau catatan terkait sudah berubah. Kembali, muat ulang daftar, dan tinjau pilihan lagi.';

  @override
  String get m54ArchiveNoEligible =>
      'Tidak ada arsip terpilih yang dapat dihapus.';

  @override
  String get m54ArchiveDeleted => 'Item dihapus';

  @override
  String get m54PrepCreditDeclared => 'Klaim saat penyerahan';

  @override
  String get m54PrepCreditApproved => 'Kredit supplier disetujui';

  @override
  String get m54PrepCreditOpen => 'Buka kredit supplier';

  @override
  String get m54RecoverySheetTitle => 'Lembar Pemulihan Toko';

  @override
  String get m54RecoverySheetSave => 'Simpan lembar pemulihan (PDF)';

  @override
  String get m54RecoverySheetShare => 'Bagikan lembar pemulihan';

  @override
  String get m54RecoverySheetExportWarning =>
      'PDF memuat kunci rahasia yang dapat memulihkan cadangan toko. Simpan atau bagikan hanya ke tujuan yang Anda percayai. SkyBee akan meminta PIN pemilik sebelum menulis PDF.';

  @override
  String get m54RecoverySheetPaperWarning =>
      'RAHASIA. Pemegang lembar ini dapat memulihkan cadangan toko Anda. Simpan di tempat yang hanya dapat Anda akses.';

  @override
  String get m54RecoverySheetWordHeading => '24 kata pemulihan';

  @override
  String get m54RecoverySheetQrHeading => 'QR pemulihan toko';

  @override
  String get m54RecoverySheetInstructions =>
      'Di SkyBee, buka Kelola, Cadangan, lalu Pulihkan. Pilih arsip toko ini. Pindai QR atau masukkan 24 kata sesuai nomor, lalu validasi arsip.';

  @override
  String get m54RecoverySheetFooter =>
      'Simpan lembar ini terpisah dari arsip cadangan toko.';

  @override
  String get m54RecoverySheetSaved =>
      'PDF tersimpan dan hasil tulis terverifikasi.';

  @override
  String get m54RecoverySheetChooserOpened =>
      'Pemilih tujuan berbagi Android dibuka.';

  @override
  String get m54RecoverySheetFailed =>
      'Lembar pemulihan belum berhasil diproses. Coba lagi dari menu Cadangan.';

  @override
  String get m54ScanRecoveryQr => 'Pindai QR pemulihan';

  @override
  String get m54RecoverySheetQrHelp =>
      'Arahkan kamera ke QR pada lembar pemulihan toko yang sesuai dengan arsip yang dipilih.';

  @override
  String get m54RecoveryQrReady => 'QR pemulihan terbaca.';

  @override
  String get m54RecoveryQrStoreMismatch =>
      'QR pemulihan ini milik toko lain. Pilih arsip yang sesuai.';

  @override
  String get m54ProfitTrend => 'Tren laba kotor';

  @override
  String get m54ProfitDaily => 'Harian';

  @override
  String get m54ProfitWeekly => 'Mingguan';

  @override
  String get m54ProfitMonthly => 'Bulanan';

  @override
  String get m54ProfitCalendarPolicy =>
      'Minggu dimulai Senin. Bucket mengikuti rentang terpilih.';

  @override
  String get m54ProfitChartLegend =>
      'Batang menunjukkan laba kotor. Titik menandai batang parsial, × berarti laba belum diketahui, dan ruang kosong berarti belum ada transaksi. Garis pendek pada sumbu berarti laba nol.';

  @override
  String get m54ProfitPrevious => 'Periode sebelumnya';

  @override
  String get m54ProfitNext => 'Periode berikutnya';

  @override
  String get m54ProfitWriteDown => 'Kerugian karantina';

  @override
  String get m54DriveSelectionBusy =>
      'Google masih menyelesaikan permintaan sebelumnya. Tutup dialog Google jika masih terbuka.';

  @override
  String get m54DriveSelectionInterrupted =>
      'Pemilihan akun Google terputus. Buka kembali Cadangan dan coba lagi.';

  @override
  String get m54DriveSelectionNoAccount =>
      'Google tidak mengembalikan akun yang dapat digunakan.';

  @override
  String get m54DriveScopeUnconfirmed =>
      'Izin Drive belum dikonfirmasi untuk akun yang dipilih.';

  @override
  String get m54DriveSelectionUnconfirmed =>
      'Google belum mengonfirmasi pemilihan akun. Jika pesan ini muncul setelah memilih akun, periksa konfigurasi OAuth untuk versi aplikasi ini.';

  @override
  String get m54DriveSelectionOAuth =>
      'Konfigurasi OAuth aplikasi ditolak. Periksa client, ID paket, dan sidik jari sertifikat aplikasi.';

  @override
  String get m54DriveProviderUnavailable =>
      'Layanan masuk Google tidak tersedia atau belum dikonfigurasi pada perangkat ini.';

  @override
  String get m54DriveScopeFailed =>
      'Google gagal memberi izin Drive untuk akun yang dipilih.';

  @override
  String get m54DriveSelectionFailed =>
      'Google gagal menyelesaikan pemilihan akun.';

  @override
  String get m54DriveSelectionTimeout =>
      'Google tidak menyelesaikan pemilihan akun atau izin Drive dalam batas waktu.';

  @override
  String get m54LabelCodeFormat => 'Format kode pada label';

  @override
  String get m54LabelQrFormat => 'QR 2D';

  @override
  String get m54LabelCode128Format => 'Barcode 1D (Code 128)';

  @override
  String get m54LabelCode128Help =>
      'Code 128 mencetak barcode barang yang tersimpan, termasuk nol di depan. Gunakan QR untuk identitas SkyBee yang tetap sama saat barcode barang berubah.';

  @override
  String get m54LabelCode128Media =>
      'Code 128 memakai modul minimal dua titik dan ruang putih sepuluh modul di setiap sisi. Pilih ukuran label yang sesuai dengan printer dan media.';

  @override
  String get m54LabelCode128Unavailable =>
      'Barang belum memiliki barcode yang dapat dicetak dalam Code 128. Isi barcode barang yang sesuai atau pilih QR.';

  @override
  String get m54LabelCode128DoesNotFit =>
      'Barcode terlalu lebar untuk label ini. Gunakan label lebih lebar, kurangi offset, atau pilih QR.';

  @override
  String get m54DrivePlayServicesMissing =>
      'Google Play Services tidak terpasang atau dinonaktifkan. Cadangan lokal tetap tersedia.';

  @override
  String get m55Host => 'Host LAN';

  @override
  String get m55HostHelp =>
      'Pilih alamat Wi-Fi lokal. Kasir tetap di perangkat ini. Setelah aplikasi ditutup atau perangkat dimulai ulang, aktifkan kembali host di sini.';

  @override
  String get m55Warehouse => 'Gudang LAN';

  @override
  String get m55WarehouseHelp =>
      'Draft disimpan di perangkat ini. Host mencatat penerimaan tanpa pemasok dan pembayaran. Kerjakan checkout, retur, karantina, koreksi, pemasok dan pembayaran di host.';

  @override
  String get m55Address => 'Alamat IPv4 lokal';

  @override
  String get m55PrivateAddress =>
      'Gunakan alamat IPv4 privat pada jaringan toko.';

  @override
  String get m55Enable => 'Aktifkan host';

  @override
  String get m55Stop => 'Hentikan host';

  @override
  String get m55Refresh => 'Muat ulang';

  @override
  String get m55Invite => 'Undangan Gudang';

  @override
  String get m55InviteHelp =>
      'Pindai dengan perangkat Gudang di jaringan yang sama. Undangan berlaku dua menit untuk satu perangkat.';

  @override
  String get m55Scan => 'Pindai undangan host';

  @override
  String get m55Pair => 'Pasangkan perangkat';

  @override
  String get m55Revoke => 'Cabut perangkat Gudang';

  @override
  String get m55SlotOccupied =>
      'Satu perangkat Gudang sudah dipasangkan. Periksa operasi tertunda sebelum mencabutnya.';

  @override
  String get m55Access =>
      'Akses Gudang tidak tersedia. Periksa pairing, PIN Gudang dan pola tugas pada host.';

  @override
  String get m55GenerationChanged =>
      'Otoritas host berubah. Minta Pemilik memeriksa operasi sebelum memasangkan kembali.';

  @override
  String get m55Unavailable =>
      'Host tidak dapat dijangkau atau operasi belum dapat dipastikan.';

  @override
  String get m55Online => 'Tersambung';

  @override
  String get m55Offline => 'Terputus · data dapat usang';

  @override
  String get m55Updated => 'Terakhir dimuat';

  @override
  String get m55FreeStock => 'Stok bebas';

  @override
  String get m55Next => 'Halaman berikutnya';

  @override
  String get m55Quantity => 'Jumlah penerimaan';

  @override
  String get m55Cost =>
      'Biaya per unit masukan (boleh kosong jika diizinkan host)';

  @override
  String get m55ConfirmFree => 'Konfirmasi barang gratis';

  @override
  String get m55SaveDraft => 'Simpan draft';

  @override
  String get m55RemoveLine => 'Hapus baris draft';

  @override
  String get m55Checking =>
      'Memeriksa status transaksi. Gunakan operasi yang sama.';

  @override
  String get m55Retry => 'Periksa status atau kirim ulang';

  @override
  String get m55PayloadChanged =>
      'Isi operasi berbeda. Hubungi Pemilik untuk memeriksa status.';

  @override
  String get m55Forget => 'Lepas pairing dan draft';

  @override
  String get m55ForgetHelp =>
      'Pairing dan draft pada perangkat ini akan dihapus. Pemilik dapat mencabut akses dari host.';

  @override
  String get m55ReconcileHelp =>
      'Lanjutkan hanya setelah Pemilik memeriksa ID operasi dan menetapkan hasilnya. Draft dan ID tertunda pada perangkat ini akan dihapus.';

  @override
  String get m55OperationId => 'ID operasi penerimaan LAN';

  @override
  String get m55Lookup => 'Periksa jurnal penerimaan';

  @override
  String get m55Unknown =>
      'Hasil belum diketahui pada arsip host ini. Cocokkan nota dan stok sebelum mencatat penerimaan.';

  @override
  String get m55ReviewHelp =>
      'Stok atau data produk berubah. Periksa data terkini dan simpan ulang baris untuk memakai revisi baru.';

  @override
  String get m55HostActive =>
      'Hentikan host LAN sebelum membuka mode Gudang LAN pada perangkat ini.';

  @override
  String get m55DeviceRevoked =>
      'Perangkat Gudang dicabut. Buat undangan baru untuk memasangkan lagi.';

  @override
  String get m55HostNotificationTitle => 'Host LAN SkyBee';

  @override
  String get m55HostNotificationText =>
      'Host LAN aktif. Buka SkyBee untuk mengelola host.';

  @override
  String get selectionTitle => 'Filter';

  @override
  String get selectionHelp =>
      'Gabungkan pilihan dengan AND dan teks pencarian aktif.';

  @override
  String get selectionSupplier => 'Pemasok';

  @override
  String get selectionCategory => 'Kategori';

  @override
  String get selectionAll => 'Semua';

  @override
  String get selectionChosen => 'Pilihan tersimpan';

  @override
  String get selectionMeasure => 'Berat / volume';

  @override
  String get selectionWeight => 'Berat';

  @override
  String get selectionVolume => 'Volume';

  @override
  String get selectionUnit => 'Satuan atribut';

  @override
  String get selectionMinimum => 'Minimum';

  @override
  String get selectionMaximum => 'Maksimum';

  @override
  String get selectionMinimumPrice => 'Harga minimum';

  @override
  String get selectionMaximumPrice => 'Harga maksimum';

  @override
  String get selectionPriceHelp =>
      'Rentang memakai harga jual eceran per pcs pada katalog. Harga grosir/promo akhir tetap dihitung saat transaksi.';

  @override
  String get selectionApply => 'Terapkan';

  @override
  String get selectionReset => 'Reset draft filter';

  @override
  String get selectionClear => 'Hapus semua filter';

  @override
  String get selectionActive => 'Filter aktif';

  @override
  String get selectionScanHelp =>
      'Filter hanya membatasi hasil katalog. Scan kode persis dan Favorit tetap dapat memilih barang di luar filter.';

  @override
  String get selectionNoResults =>
      'Tidak ada barang yang cocok. Ubah atau hapus filter, atau periksa teks pencarian.';

  @override
  String get selectionInvalid =>
      'Masukkan angka nonnegatif yang valid dengan presisi satuan/mata uang yang sesuai.';

  @override
  String get selectionRangeInvalid => 'Minimum tidak boleh melebihi maksimum.';

  @override
  String get selectionMasterUnavailable =>
      'Pemasok atau kategori terpilih sudah tidak tersedia. Pilih ulang atau hapus filter tersebut.';

  @override
  String get selectionCurrencyChanged =>
      'Mata uang toko berubah. Buka dan simpan ulang rentang harga.';

  @override
  String get selectionOptionsChanged =>
      'Daftar master berubah. Muat ulang pilihan.';

  @override
  String get selectionUnavailable =>
      'Filter membutuhkan pembaruan aplikasi dan host.';

  @override
  String get appearanceTitle => 'Tampilan';

  @override
  String get appearanceTheme => 'Mode tampilan';

  @override
  String get appearanceLight => 'Terang';

  @override
  String get appearanceDark => 'Gelap';

  @override
  String get appearanceSystem => 'Ikuti sistem';

  @override
  String get appearanceScheduled => 'Otomatis berdasarkan waktu';

  @override
  String get appearanceLightStart => 'Mode terang mulai';

  @override
  String get appearanceDarkStart => 'Mode gelap mulai';

  @override
  String get appearanceZone => 'Zona waktu toko';

  @override
  String get appearanceTimeInvalid =>
      'Jam mulai terang dan gelap harus berbeda.';

  @override
  String get appearanceFont => 'Ukuran font';

  @override
  String get appearanceSmall => 'Kecil';

  @override
  String get appearanceMedium => 'Sedang';

  @override
  String get appearanceLarge => 'Besar';

  @override
  String get appearanceLocalDetails =>
      'Memulihkan cadangan toko tidak mengubah pilihan ini. Ukuran teks dari perangkat tetap berlaku. Struk, label, PDF, dan ekspor memakai pengaturannya masing-masing.';

  @override
  String get appearanceLocalDetailsTitle => 'Tentang pengaturan tampilan';

  @override
  String get appearancePalette => 'Palet warna';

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
  String get appearancePreviewAction => 'Contoh tombol';

  @override
  String get appearancePreviewReady => 'Siap';

  @override
  String get appearanceSaving => 'Menyimpan…';

  @override
  String get appearancePreview => 'Pratinjau';

  @override
  String get appearanceLocalHelp => 'Pengaturan berlaku pada perangkat ini.';

  @override
  String get appearanceSaveFailed =>
      'Pilihan tampilan tidak dapat disimpan. Coba lagi.';

  @override
  String get documentationScreenshots => 'Izinkan screenshot untuk dokumentasi';

  @override
  String get documentationHelp =>
      'Khusus paket eksplorasi .skybee debug. Halaman biasa dapat ditangkap; layar rahasia tetap dilindungi.';

  @override
  String get documentationSamples => 'Contoh layar rahasia sintetis';

  @override
  String get documentationDemoOnly =>
      'DEMO SINTETIS - bukan PIN, recovery atau undangan yang aktif.';

  @override
  String get documentationDisabled =>
      'Opsi dokumentasi hanya tersedia pada paket eksplorasi debug.';

  @override
  String get m56More => 'Lainnya';

  @override
  String get m56Lan => 'Koneksi LAN dengan Gudang';

  @override
  String get m56RackInfo => 'Info rak';

  @override
  String get m56RackUnavailable => 'Rak belum tercatat';

  @override
  String get m56Expanded => 'Perluas';

  @override
  String get m56Compact => 'Ringkas';

  @override
  String get m56ScrollMore => 'Geser untuk melihat lainnya';

  @override
  String get m56CashShortfall => 'Kekurangan pembayaran';

  @override
  String get m56AllowDebt => 'Catat sisa sebagai kasbon';

  @override
  String get m56ChooseDebtMember =>
      'Pilih member aktif untuk mencatat sisa kasbon.';

  @override
  String get m56Split => 'Campuran';

  @override
  String get m56ExternalMethod => 'Metode nontunai';

  @override
  String get m56CashTarget => 'Target numpad: Tunai';

  @override
  String get m56ExternalTarget => 'Target numpad: Nontunai';

  @override
  String get m56ChooseTarget => 'Ketuk nominal untuk memilih target numpad.';

  @override
  String get m56CashOnly => 'Tunai';

  @override
  String get m56SaveSale => 'Simpan penjualan';

  @override
  String get m56SaveNeedsAmount => 'Isi nominal pembayaran untuk melanjutkan.';

  @override
  String get m56SaveShortfall =>
      'Lengkapi pembayaran atau catat sisa sebagai kasbon.';

  @override
  String get m56Saleable => 'Layak jual';

  @override
  String get m56Physical => 'Stok fisik';

  @override
  String get m56Held => 'Tertahan / reservasi';

  @override
  String get m56StockAndCost => 'Biaya & stok';

  @override
  String get m56StockActions => 'Stok & tindakan lainnya';

  @override
  String get m56HistoryActions => 'Riwayat & label';

  @override
  String get m56SizePackaging => 'Ukuran & kemasan';

  @override
  String get m56FormPreference => 'Tampilan form barang';

  @override
  String get m56Detailed => 'Lengkap';

  @override
  String get m56Identity => 'Toko & Identitas';

  @override
  String get m56CheckoutSettings => 'Kasir & Pembayaran';

  @override
  String get m56CatalogSettings => 'Katalog, Stok & Fitur';

  @override
  String get m56DeviceSettings => 'Perangkat, Data & Keamanan';

  @override
  String get m56Danger => 'Zona bahaya';

  @override
  String get m56Shortcuts => 'Pintasan kasir';

  @override
  String get m56PeriodTotals => 'Ringkasan periode';

  @override
  String get m56CurrentBalances => 'Posisi saat ini';

  @override
  String get m56ProfitCapital => 'Laba & modal';

  @override
  String get m56OpeningCapital => 'Modal awal';

  @override
  String get m56OpeningCapitalUnavailable =>
      'Belum tersedia. Definisi modal awal per kelompok dan sumber historis perlu ditetapkan.';

  @override
  String get m56CurrentCategory => 'Kategori katalog saat ini';

  @override
  String get m56ReceiptSupplier => 'Supplier dari batch penjualan';

  @override
  String get m56UnattributedSupplier => 'Supplier tidak tercatat';

  @override
  String get m56NoCategory => 'Tanpa kategori';

  @override
  String get m56StockLow => 'Stok rendah';

  @override
  String get m56ExpiryNearOrExpired => 'Mendekati / sudah kedaluwarsa';

  @override
  String get m56ReportProducts => 'Produk';

  @override
  String get m56SearchCategory => 'Cari kategori';

  @override
  String get m56SearchSupplier => 'Cari supplier';

  @override
  String get m56Operations => 'Operasional';

  @override
  String get m56Owner => 'Pemilik';

  @override
  String get m56Optional => 'Opsional';

  @override
  String get m56ReceiptRequired => 'Struk wajib';

  @override
  String get m56ReceiptOptional => 'Struk opsional';

  @override
  String get m56PrinterDisconnected => 'Printer belum terhubung';

  @override
  String get m56CashierHeading => 'Kasir';

  @override
  String get m56EmptyBasket =>
      'Keranjang kosong. Cari barang atau pilih favorit.';

  @override
  String get m56BrowseFavorites => 'Buka daftar favorit';

  @override
  String get m56CatalogHeading => 'Katalog barang';

  @override
  String get m56Placement => 'Identitas & penempatan';

  @override
  String get m56AdditionalDetails => 'Rincian tambahan';

  @override
  String get m56RequiredField => 'Wajib';

  @override
  String get m56LocalWarehouse => 'Gudang lokal';

  @override
  String get m56ShelfTab => 'Rak';

  @override
  String get m56PromoTab => 'Promo';

  @override
  String get m56RequireStock => 'Wajibkan jumlah awal';

  @override
  String get m56RequireCost => 'Wajibkan harga beli';

  @override
  String get m56ManageWarehouseHelp =>
      'Kelola barang, stok, rak, supplier, dan promo.';

  @override
  String get m56ManageMembersHelp =>
      'Buka profil pelanggan, kunjungan, dan riwayat.';

  @override
  String get m56ManageReportsHelp =>
      'Pantau penjualan, laba, piutang, dan persediaan.';

  @override
  String get m56ManageSalesHelp =>
      'Temukan penjualan, struk, dan tindakan koreksi.';

  @override
  String get m56ManageSessionsHelp =>
      'Tinjau sesi laci kas dan perubahan uang tunai.';

  @override
  String get m56ManageSettingsHelp =>
      'Atur kasir, katalog, dan kebijakan toko.';

  @override
  String get m56ReportMethod => 'Aturan perhitungan & catatan';

  @override
  String get m56ReportRecovery => 'Alat pemulihan & audit data';

  @override
  String get m56ReportFilters => 'Filter & tampilan laporan';

  @override
  String get m56MemberCatalog => 'Katalog member';

  @override
  String get m56SearchDebt => 'Cari nama atau no. HP';

  @override
  String get m56ActiveDebt => 'Total Piutang Aktif';

  @override
  String get m56CashDenomination => 'Pecahan';

  @override
  String get m56CashCount => 'Jumlah';

  @override
  String get m56CashNonSaleIn => 'Kas masuk non-penjualan';

  @override
  String m56CustomerCount(int count) {
    return '$count pelanggan';
  }

  @override
  String m56VisitCount(int count) {
    return '$count kunjungan';
  }

  @override
  String get m55Direct => 'Wi-Fi Direct';

  @override
  String get m55DirectHost => 'Aktifkan host Wi-Fi Direct';

  @override
  String get m55DirectHostReady =>
      'Host Wi-Fi Direct siap. Hubungkan Gudang untuk akses toko.';

  @override
  String get m55DirectHelp =>
      'Hubungkan perangkat lewat Android, lalu gunakan undangan SkyBee atau pairing toko yang tersimpan.';

  @override
  String get m55DirectPreparing => 'Menyiapkan Wi-Fi Direct…';

  @override
  String get m55DirectDiscovering =>
      'Mencari perangkat. Pilih perangkat host Kasir.';

  @override
  String get m55DirectApproval => 'Menunggu persetujuan koneksi Android…';

  @override
  String get m55DirectUnsupported =>
      'Wi-Fi Direct tidak tersedia pada perangkat ini.';

  @override
  String get m55DirectWifiOff =>
      'Aktifkan Wi-Fi di pengaturan Android, lalu coba lagi.';

  @override
  String get m55DirectPermission =>
      'Izinkan Perangkat sekitar atau Lokasi sesuai versi Android. Periksa izin aplikasi bila dialog tidak muncul.';

  @override
  String get m55DirectLocation =>
      'Aktifkan layanan Lokasi Android untuk penemuan Wi-Fi Direct.';

  @override
  String get m55DirectBusy =>
      'Koneksi Wi-Fi Direct lain sedang aktif atau sedang ditutup. Putuskan koneksi lama, lalu coba lagi.';

  @override
  String get m55DirectFailed => 'Koneksi Wi-Fi Direct gagal. Coba lagi.';

  @override
  String get m55DirectTimeout =>
      'Waktu koneksi habis. Periksa Wi-Fi dan persetujuan di kedua perangkat.';

  @override
  String get m55DirectWrongOwner =>
      'Perangkat yang tersambung bukan host Wi-Fi Direct yang dipilih.';

  @override
  String get m55DirectDisconnected =>
      'Wi-Fi Direct terputus. Sambungkan kembali untuk melanjutkan.';

  @override
  String get m55DirectReconnect => 'Sambungkan ulang Wi-Fi Direct';

  @override
  String get m55DirectReturnLan => 'Kembali ke LAN router';

  @override
  String get m55DirectBack => 'Kembali ke pilihan koneksi';

  @override
  String get m55DirectPeerName => 'Nama perangkat di daftar Wi-Fi Direct';

  @override
  String get m55DirectNeedsInvitation =>
      'Grup Wi-Fi Direct dipilih. Gunakan undangan SkyBee untuk membuka akses toko.';

  @override
  String get m56GithubDemoLoad => 'Unduh data demo dari GitHub';

  @override
  String get m56GithubDemoHelp =>
      'Muat 12 barang dan 6 penjualan dummy ke ruang uji terpisah. PIN Pengelolaan demo adalah 1111.';

  @override
  String get m56GithubDemoFailed =>
      'Unduhan demo gagal atau tidak cocok. Periksa koneksi dan coba lagi.';

  @override
  String get m56BundledTransfer => 'Gunakan backup dari APK ini';

  @override
  String get m56WebWorkspace => 'SkyBee Kasir Web · Ruang uji mandiri';

  @override
  String get m56WebPinHelp =>
      'PIN membatasi akses Pengelolaan dari aplikasi. Kasir tetap terbuka kecuali kunci kasir opsional diaktifkan. Simpan kode pemulihan di tempat terpisah.';

  @override
  String get m56WebBusy =>
      'Ruang uji sudah terbuka di tab lain. Tutup tab itu, lalu coba lagi.';

  @override
  String get m56WebUnsupported =>
      'Buka melalui HTTPS atau localhost di browser yang mendukung kunci penyimpanan antartab.';

  @override
  String get m56WebStorageFailure =>
      'Penyimpanan browser tidak dapat dibuka. Periksa izin dan ruang penyimpanan situs, lalu coba lagi.';

  @override
  String get m56WebNativeOnly => 'Fitur ini tersedia di edisi Android.';

  @override
  String get m56WebPaper =>
      'Struk transaksi tetap tersedia di layar. Printer toko tersedia di Android.';

  @override
  String get m56WebDownloadStarted =>
      'Unduhan dimulai. Periksa daftar unduhan browser.';

  @override
  String get m56WebCsv => 'Unduh laporan CSV';

  @override
  String get m56WebBackupTitle => 'Cadangan ruang uji web';

  @override
  String get m56WebBackupHelp =>
      'Cadangan ini hanya untuk ruang uji web di browser. Gunakan frasa sandi terpisah.';

  @override
  String get m56WebPassphrase => 'Frasa sandi cadangan (minimal 12 karakter)';

  @override
  String get m56WebBackupFailed =>
      'Cadangan tidak dapat diproses. Periksa frasa sandi atau berkas.';

  @override
  String get m56WebBackupRestore => 'Pulihkan cadangan web';

  @override
  String get m56WebBackupReplace =>
      'Pulihkan dan ganti data ruang uji ini? PIN pada cadangan akan berlaku setelah pemulihan.';

  @override
  String get m57BackupLocalSummary => 'Cadangan lokal';

  @override
  String get m57BackupDriveSummary => 'Google Drive';

  @override
  String get m57BackupLocalEmpty => 'Belum ada backup lokal';

  @override
  String get m57BackupSchema => 'Skema';

  @override
  String get m57DriveConnected => 'Terhubung';

  @override
  String get m57DriveNotConnected => 'Belum terhubung';

  @override
  String get m57BackupLastSuccessful => 'Terakhir berhasil';

  @override
  String get m57BackupScheduledFor => 'Terjadwal';

  @override
  String get m57BackupLocalRestore => 'Cadangan Lokal & Pemulihan';

  @override
  String get m57BackupCreateNow => 'Buat backup lokal sekarang';

  @override
  String get m57BackupRestoreFile => 'Pulihkan dari berkas';

  @override
  String get m57BackupBattery => 'Pengaturan baterai';

  @override
  String get m57BackupRecoveryTitle => 'Kode Pemulihan Backup';

  @override
  String get m57BackupRecoveryReady => 'Sudah disiapkan';

  @override
  String get m57BackupRecoveryPending => 'Belum disiapkan';

  @override
  String get m57BackupMode => 'Mode backup';

  @override
  String get m57BackupSafe => 'Backup Aman';

  @override
  String get m57BackupSimple => 'Backup Sederhana';

  @override
  String get m57BackupModesHelp =>
      'Backup Aman direkomendasikan dan memakai kode pemulihan untuk melindungi salinan lokal, ekspor, dan Google Drive. Backup Sederhana baru bisa dipulihkan di perangkat Android lain tanpa kode. Siapa pun yang mendapatkan berkasnya dapat mengakses data toko. Pilihan berlaku untuk backup berikutnya.';

  @override
  String get m57SimpleConfirmTitle => 'Beralih ke Backup Sederhana?';

  @override
  String get m57SimpleConfirmBody =>
      'Backup Sederhana baru dapat dipulihkan tanpa kode pemulihan, termasuk setelah memasang ulang aplikasi atau pindah perangkat Android. Siapa pun yang mendapatkan berkas backup dapat mengakses data toko. Simpan berkas di tempat yang aman dan bagikan hanya kepada pihak tepercaya. Perubahan berlaku untuk backup berikutnya. Cadangan lama tetap memakai perlindungan asalnya. SkyBee merekomendasikan Backup Aman untuk kerahasiaan yang lebih kuat.';

  @override
  String get m57KeepSafe => 'Tetap gunakan Backup Aman';

  @override
  String get m57ChooseSimple => 'Beralih ke Backup Sederhana';

  @override
  String get m57SimpleKeyUnavailable =>
      'Arsip ini membutuhkan kunci dari pemasangan asal. Kunci tersebut tidak tersedia sehingga arsip ini tidak dapat dipulihkan di sini.';

  @override
  String get m57SimpleRestoreHint =>
      'Backup Sederhana lama ini membutuhkan kunci dari pemasangan asal. Pilih Validasi arsip untuk memeriksa apakah kunci masih dapat membukanya.';

  @override
  String get m572LocalSafetyRestore =>
      'Cadangan keselamatan ini dilindungi kunci dari pemasangan yang membuatnya.';

  @override
  String get m572PortableSimpleRestore =>
      'Arsip Backup Sederhana portabel. Kode pemulihan tidak diperlukan. Pilih validasi atau tinjau untuk memeriksa arsip sebelum memulihkan.';

  @override
  String get m572ReviewPortableSimple => 'Tinjau Backup Sederhana portabel';

  @override
  String get m572PortableSimpleNotice =>
      'Backup Sederhana lama tetap membutuhkan kunci pemasangan asal. Tinjau dan setujui perlindungan baru, lalu buat backup baru agar bisa dipulihkan tanpa kode di perangkat lain.';

  @override
  String get m572PortableSimpleAccept =>
      'Saya memahami dan menerima risiko penggunaan Backup Sederhana.';

  @override
  String get m572ActiveBackupMode => 'Mode backup aktif';

  @override
  String get m572ActiveSimpleBackup =>
      'Pemulihan tanpa kode. Jaga kerahasiaan file cadangan Anda.';

  @override
  String get m572ActiveSafeBackup =>
      'Pemulihan memerlukan kode atau QR pemulihan.';

  @override
  String get m57ScanQr => 'Pindai QR dengan kamera';

  @override
  String get m57CurrencyInfo => 'Informasi mata uang';

  @override
  String get m57ApplyDateRange => 'Terapkan';

  @override
  String get m57TourManagement =>
      'Pembagian akses toko bisa diatur dari Pengaturan toko.';

  @override
  String get m57TourSettings =>
      'Di bagian Perangkat, Data & Keamanan, buka pilihan yang disorot untuk melihat cara membagi tugas.';

  @override
  String get m57TourRoles =>
      'Baca pilihan di bawah. Kamu bisa kembali ke pengaturan ini kapan saja.';

  @override
  String get m57TourNext => 'Lanjutkan tur';

  @override
  String get m57TourDismiss => 'Lewati tur';

  @override
  String get m57TourDone => 'Selesai';

  @override
  String get m57RoleOne =>
      'Satu orang — Pemilik memakai Kasir dan membuka seluruh Pengelolaan dengan PIN Pemilik.';

  @override
  String get m57RoleTwo =>
      'Dua orang — Kasir memakai layar penjualan. Pemilik membuka Pengelolaan dengan PIN Pemilik untuk stok, laporan dan pengaturan.';

  @override
  String get m57RoleThree =>
      'Tiga orang — Kasir tetap berjualan. Petugas Gudang memakai PIN Gudang untuk pekerjaan stok. Pemilik tetap mengelola laporan, pengaturan dan hak akses dengan PIN Pemilik.';

  @override
  String get m57RoleChoice =>
      'Gudang dan Pemilik muncul sebagai pilihan terpisah pada model tiga orang karena PIN dan hak aksesnya berbeda. PIN Gudang tidak membuka laporan atau pengaturan Pemilik.';

  @override
  String get m57SimpleArchiveRejected =>
      'Backup Sederhana ini tidak dapat dibuka dengan kunci pemasangan ini atau berkasnya rusak.';

  @override
  String get m57CashSessionOpen => 'Sesi terbuka';

  @override
  String get m58SearchProducts => 'Cari barang';

  @override
  String get m58DidYouMean => 'Apakah maksud Anda';

  @override
  String get m58SimilarWords => 'Kata yang mirip';

  @override
  String get m58SearchLater => 'Tekan Cari untuk melihat hasil.';

  @override
  String get m58SearchVersion =>
      'Host perlu diperbarui untuk mendukung saran pencarian.';

  @override
  String get m581DuplicateCombination =>
      'Kelompok ini sudah memiliki barang dengan varian, ukuran, dan pembeda yang sama.';

  @override
  String get m581InvalidGroupLabel =>
      'Masukkan nama atau label kelompok yang valid.';

  @override
  String get m581GroupUnavailable => 'Kelompok produk ini tidak tersedia.';

  @override
  String get m581GroupBatchLimit =>
      'Pilih maksimal 50 barang dalam satu kelompok.';

  @override
  String get m581GroupChanged =>
      'Kelompok ini telah berubah. Muat ulang sebelum menyimpan.';

  @override
  String get m581GroupAlreadySaved =>
      'Draft ini sudah tersimpan. Buka kembali kelompok untuk meninjaunya.';

  @override
  String get m581ByGroup => 'Per Kelompok';

  @override
  String get m581Groups => 'Kelompok Produk';

  @override
  String get m581GroupsHelp =>
      'Izinkan pembuatan kelompok baru. Kelompok yang tersimpan tetap tersedia.';

  @override
  String get m581Variants => 'Atribut Varian';

  @override
  String get m581VariantsHelp =>
      'Izinkan nilai varian untuk barang baru dalam kelompok.';

  @override
  String get m581MultiSize => 'Pendataan Banyak Ukuran';

  @override
  String get m581MultiSizeHelp =>
      'Izinkan beberapa ukuran dalam satu pembuatan kelompok.';

  @override
  String get m581AddGroup => 'Tambah kelompok';

  @override
  String get m581EditGroup => 'Edit kelompok';

  @override
  String get m581GroupName => 'Nama kelompok';

  @override
  String get m581Variant => 'Varian';

  @override
  String get m581AddAttribute => 'Tampilkan nama atribut';

  @override
  String get m581RemoveAttribute => 'Kembali ke label Varian';

  @override
  String get m581AttributeName => 'Nama atribut';

  @override
  String get m581Assign => 'Pilih kelompok';

  @override
  String get m581Detach => 'Lepaskan dari kelompok';

  @override
  String get m581Distinction => 'Pembeda (opsional)';

  @override
  String get m581CreationDisabled =>
      'Pengaturan toko membatasi pembuatan kelompok, varian, atau banyak ukuran.';

  @override
  String get m581AddCandidate => 'Tambahkan kandidat SKU';

  @override
  String get m581SelectAll => 'Pilih semua kandidat';

  @override
  String get m581GroupSuggestions => 'Saran barang untuk kelompok ini';

  @override
  String get m581SharedDefaults => 'Atur nilai awal bersama';

  @override
  String get m581GenerateCandidates => 'Buat kandidat kombinasi';

  @override
  String get m581VariantLines => 'Nilai varian, satu per baris';

  @override
  String get m581SizeLines => 'Ukuran dengan satuan, satu per baris';

  @override
  String get m581ReviewGenerated =>
      'Tinjau setiap kandidat terpilih sebelum menyimpan.';

  @override
  String get m581CandidateNeedsReview => 'Perlu ditinjau';

  @override
  String get m581ReviewCandidate => 'Tinjau SKU kandidat';

  @override
  String get m581BulkPrice => 'Ubah harga barang terpilih';

  @override
  String get m581BulkAttributes => 'Ubah atribut barang terpilih';

  @override
  String get m581ClearWholesale => 'Kosongkan harga grosir';

  @override
  String get m581KeepAttributes => 'Pertahankan atribut';

  @override
  String get m581ClearAttribute => 'Kosongkan atribut ini';

  @override
  String get m581ArchivedGroups => 'Tampilkan kelompok arsip';

  @override
  String get m581ArchiveGroup => 'Arsipkan kelompok ini';

  @override
  String get m581ArchiveGroupHelp =>
      'Barang tetap bisa dijual. Pengarsipan mempertahankan kait SKU dan riwayat.';

  @override
  String get storeProfileTitle => 'Mode operasional';

  @override
  String get storeProfileSimple => 'Operasional Sederhana';

  @override
  String get storeProfileGrowing => 'Operasional Berkembang';

  @override
  String get storeProfileAdvanced => 'Operasional Lanjutan';

  @override
  String get storeProfileCustom => 'Custom';

  @override
  String get storeProfileTemplate => 'Pilih mode operasional';

  @override
  String get storeProfileReset => 'Kembalikan ke bawaan mode';

  @override
  String get storeProfileMigrated => 'Pengaturan toko sebelumnya';

  @override
  String get storeProfileAdjusted => 'Disesuaikan';

  @override
  String get storeProfileIdentity => 'Identitas pelanggan Kasbon';

  @override
  String get storeProfileLegacyPhone => 'Kebijakan telepon sebelumnya';

  @override
  String get storeProfileUniqueName => 'Nama unik, telepon opsional';

  @override
  String get storeProfileRequiredPhone => 'Telepon unik wajib';

  @override
  String get storeProfileHiddenRequired =>
      'Tampilkan field sebelum mewajibkannya.';

  @override
  String get storeProfileChooseTemplate =>
      'Pilih mode operasional terlebih dahulu.';

  @override
  String get storeProfileKeepRecords =>
      'Perubahan ini mempertahankan produk, saldo, dan riwayat transaksi.';

  @override
  String get storeProfileCostImpact =>
      'Barang terlacak dengan modal belum diketahui';

  @override
  String get storeProfileIdentityImpact =>
      'Member yang perlu ditinjau identitasnya';

  @override
  String get storeProfileMemberNameUsed =>
      'Nama ini sudah dipakai member lain.';

  @override
  String get storeProfileMemberPhoneOptional =>
      'Opsional. Gunakan nomor yang valid jika diisi.';

  @override
  String get storeProfileLegacyMember =>
      'Member lama. Pastikan data member benar sebelum memilih.';

  @override
  String get storeProfileSingleSize => 'Berat atau volume';

  @override
  String get storeProfilePurchasing => 'Harga modal';

  @override
  String get storeProfileWholesale => 'Harga grosir';

  @override
  String get storeProfilePackaging => 'Multisatuan';

  @override
  String get storeProfileWarranty => 'Garansi';

  @override
  String get storeProfileDebts => 'Kasbon pelanggan';

  @override
  String get storeProfileReturns => 'Retur penjualan';

  @override
  String get storeProfileCashAudit => 'Audit kas terperinci';

  @override
  String get storeProfileSupplierFinance => 'Tagihan dan retur supplier';

  @override
  String get storeProfileOnboardingHelp =>
      'Mode operasional menentukan cara aplikasi bekerja untuk toko Anda. Anda dapat mengubahnya setelah penyiapan.';

  @override
  String get storeProfileLocalOwnerHelp =>
      'Siapa pun yang dapat menggunakan perangkat terbuka ini dapat mengakses pengelolaan rutin toko.';

  @override
  String get storeProfileUseWithoutPin => 'Mulai tanpa PIN';

  @override
  String get storeProfileContinueWithPin => 'Lanjut ke pengaturan PIN';

  @override
  String get storeProfileContinueLocal => 'Lanjut ke pengelolaan toko';

  @override
  String get storeProfileSensitiveNeedsPin =>
      'Siapkan PIN pemilik terlebih dahulu. Setelah itu, kembali dan lakukan autentikasi untuk tindakan ini.';

  @override
  String get storeProfileSetupPin => 'Siapkan PIN pemilik';

  @override
  String get storeProfileRecoverySaved =>
      'Saya sudah menyimpan kode pemulihan.';

  @override
  String get storeProfileConfirmPin => 'Konfirmasi PIN';

  @override
  String get storeProfileSimulation => 'Simulasi';

  @override
  String get storeProfileSimulationHelp =>
      'Coba dengan barang contoh. Perubahan hanya berlaku pada layar ini.';

  @override
  String get storeProfileSimulationSales => 'Transaksi latihan';

  @override
  String get storeProfileLocalOwnerConflict =>
      'Gunakan toko satu peran, lalu nonaktifkan pairing LAN atau kunci kasir yang memakai PIN pemilik terlebih dahulu.';

  @override
  String get managementOwnerStartWithoutPin => 'Mulai tanpa PIN Pemilik';

  @override
  String get managementWarehouseStartWithoutPin => 'Mulai tanpa PIN Gudang';

  @override
  String get managementOwnerRequirePin => 'Wajibkan PIN Pemilik';

  @override
  String get managementWarehouseRequirePin => 'Wajibkan PIN Gudang';

  @override
  String get managementPinFreeActive =>
      'Akses rutin terbuka tanpa PIN atau sidik jari.';

  @override
  String get managementPinFreeConfirmation =>
      'Siapa pun yang bisa memakai perangkat terbuka ini dapat membuka peran tersebut. PIN tersimpan dan pengaturan sidik jari tetap berlaku. Masukkan PIN Pemilik saat ini untuk mengonfirmasi.';

  @override
  String get storeProfileFirstProduct => 'Tambah barang pertama';

  @override
  String get storeProfileFirstSale => 'Selesaikan penjualan pertama di Kasir';

  @override
  String get storeProfileDismissGuide => 'Sembunyikan panduan';

  @override
  String get storeProfileFirstReceiptTip =>
      'Penjualan tersimpan. Printer dan cadangan terenkripsi dapat disiapkan melalui Pengelolaan.';

  @override
  String get storeProfileWebBackupTip =>
      'Penjualan tersimpan. Lindungi data dengan cadangan Web terenkripsi dari Pengelolaan.';

  @override
  String get storeProfileSearchTip =>
      'Cari dengan nama, kode, atau barcode. Periksa pilihan sebelum menambahkan barang.';

  @override
  String get storeProfileDebtTip =>
      'Pilih pelanggan untuk mencatat tagihan. Pembayaran kasbon berikutnya melunasi tagihan yang sama.';

  @override
  String get storeProfileReportTip =>
      'Pilih rentang tanggal untuk melihat penjualan, pembayaran dan laba.';

  @override
  String get storeProfileChecklist => 'Checklist penyiapan';

  @override
  String get storeProfileGuideDone => 'Sudah tersedia';

  @override
  String get storeProfileGuidePending => 'Belum tersedia';

  @override
  String get storeProfileAbout => 'Tentang SkyBee';

  @override
  String get storeProfileFeatureDisabled =>
      'Fitur ini dapat diaktifkan dari Mode operasional.';

  @override
  String get deepGroupAliases => 'Alias kelompok, satu per baris';

  @override
  String get deepAliasInvalid =>
      'Gunakan hingga 20 alias, masing-masing 2–80 karakter.';

  @override
  String get deepAliasConflict => 'Alias ini sudah digunakan pada katalog.';

  @override
  String get deepGlobal => 'Pencarian katalog';

  @override
  String get deepScoped => 'Pencarian kelompok';

  @override
  String get deepAllGroup => 'Seluruh kelompok';

  @override
  String get deepOriginal => 'Pencarian awal';

  @override
  String get deepBackToGroup => 'Kembali ke kelompok';

  @override
  String get deepExpandTypos => 'Periksa lebih banyak barang untuk salah ketik';

  @override
  String get cashierStockEmpty => 'Stok habis';

  @override
  String get cashierStockExpired => 'Stok kedaluwarsa';

  @override
  String get cashierStockReserved => 'Stok dicadangkan';

  @override
  String get deepTypoBudgetNotice =>
      'Pencocokan salah ketik memeriksa sejumlah barang terbatas. Coba pencarian yang lebih spesifik jika barang belum ditemukan.';

  @override
  String get deepLayers => 'Lihat semua varian';

  @override
  String get deepSeeAll => 'Lihat semua hasil';

  @override
  String get deepWithoutValue => 'Tanpa nilai';

  @override
  String get deepNarrowFacet => 'Ketik untuk menemukan pilihan lainnya.';

  @override
  String get deepCart => 'Lihat keranjang';

  @override
  String get storeProfileRestoreDrive => 'Pulihkan dari Google Drive';

  @override
  String get storeProfileMoreArchives => 'Muat arsip berikutnya';

  @override
  String get storeProfileRestoreFile => 'Pulihkan dari file backup';

  @override
  String get m573PartialProfit => 'Laba kotor parsial';

  @override
  String get m573UnknownProfit => 'Laba belum diketahui';

  @override
  String get m573NoActivity => 'Belum ada transaksi';

  @override
  String get m573IncompleteCogs => 'Belum lengkap';

  @override
  String m573KnownCoverage(String percent) {
    return 'HPP diketahui $percent%';
  }

  @override
  String get m573KnownSales => 'Penjualan bersih dengan HPP diketahui';

  @override
  String get m573UnknownSales => 'Penjualan bersih dengan HPP belum diketahui';

  @override
  String get m573KnownCogs => 'HPP yang diketahui';

  @override
  String get m573KnownActivity => 'Aktivitas penjualan dengan HPP diketahui';

  @override
  String get m573SalesActivity => 'Aktivitas penjualan termasuk retur';

  @override
  String get m573PartialExplanation =>
      'Laba dihitung dari penjualan dan retur yang HPP-nya diketahui. Harga modal yang belum diketahui tidak dianggap Rp0.';

  @override
  String get m573ProfitDetails => 'Rincian HPP';

  @override
  String get m573ProfitResult => 'Laba kotor per periode';

  @override
  String get m573CoveragePercent => 'Cakupan HPP (%)';

  @override
  String get m573ProfitStatus => 'Status laba kotor';

  @override
  String get m573GroupSearch => 'Pencarian kelompok';

  @override
  String get m59ShareReceipt => 'Bagikan struk';

  @override
  String get m59DownloadReceipt => 'Unduh struk';

  @override
  String get m59ReceiptText => 'Teks struk';

  @override
  String get m59ReceiptPdf => 'Struk PDF';

  @override
  String get m59ShareFailed =>
      'Struk digital gagal disiapkan atau dibuka. Coba lagi.';

  @override
  String get m59InvalidFile =>
      'Berkas tidak valid. Gunakan XLSX atau CSV/TSV UTF-8.';

  @override
  String get m59FileLimit =>
      'Berkas atau cakupan melebihi batas. Bagi data menjadi beberapa berkas.';

  @override
  String get m59Encoding =>
      'Simpan salinan berkas sebagai CSV UTF-8, lalu coba lagi.';

  @override
  String get m59ReviewAgain =>
      'Data atau akses berubah. Buka dan tinjau kembali.';

  @override
  String get m59CatalogTransfer => 'Impor dan ekspor katalog';

  @override
  String get m59PickFile => 'Pilih XLSX, CSV, atau TSV';

  @override
  String get m59Worksheet => 'Lembar data';

  @override
  String get m59Header => 'Baris judul kolom';

  @override
  String get m59Mapping => 'Pemetaan kolom';

  @override
  String get m59Ignore => 'Abaikan kolom';

  @override
  String get m59Suggested => 'Saran berdasarkan judul dan contoh';

  @override
  String get m59ReviewMapping => 'Konfirmasi pemetaan dan tinjau data';

  @override
  String get m59NumberFormat => 'Format angka dalam berkas';

  @override
  String get m59Neutral => 'Periksa ambiguitas';

  @override
  String get m59Indonesian => 'Indonesia · 12.500,00';

  @override
  String get m59English => 'Inggris · 12,500.00';

  @override
  String get m59DateOrder => 'Urutan tanggal dalam berkas';

  @override
  String get m59DayFirst => 'Hari / bulan / tahun';

  @override
  String get m59MonthFirst => 'Bulan / hari / tahun';

  @override
  String get m59OpeningStock =>
      'Catat stok awal barang baru dari berkas dalam unit dasar';

  @override
  String get m59ConfirmZero =>
      'Saya telah memeriksa harga beli Rp0 atau biaya nol yang sah';

  @override
  String get m59CacheFormula =>
      'Gunakan nilai tersimpan formula yang telah diperiksa';

  @override
  String get m59CacheWarning =>
      'Ada formula. Pratinjau hanya memakai hasil yang tersimpan apabila Anda mengizinkannya.';

  @override
  String get m59Preview => 'Pratinjau impor';

  @override
  String get m59NewRow => 'Baru';

  @override
  String get m59Existing => 'Sudah ada, akan dilewati';

  @override
  String get m59Problem => 'Perlu diperbaiki';

  @override
  String get m59Ready => 'Siap dicatat';

  @override
  String get m59Commit => 'Catat impor';

  @override
  String get m59Added => 'Baris dicatat';

  @override
  String get m59Row => 'Baris';

  @override
  String get m59ShowProblems => 'Tampilkan masalah';

  @override
  String get m59Template => 'Unduh template kosong';

  @override
  String get m59Export => 'Ekspor katalog aktif';

  @override
  String get m59FileFormat => 'Format berkas';

  @override
  String get m59DataType => 'Jenis data';

  @override
  String get m59Value => 'Nilai tidak valid atau ambigu';

  @override
  String get m59NumericIdentifier =>
      'Kode numerik Excel mungkin kehilangan nol awal atau digit. Perbaiki sumber sebagai teks.';

  @override
  String get m59FileDuplicate => 'Identitas berulang dalam berkas';

  @override
  String get m59Conflict => 'Identitas mengarah ke data berbeda atau arsip';

  @override
  String get m59Missing => 'Field wajib belum terisi atau belum dipetakan';

  @override
  String get m59Unsupported =>
      'Field atau nilai tidak dapat ditampung oleh konfigurasi toko aktif';

  @override
  String get m59IdentityRequired =>
      'Masukkan SKU atau barcode agar impor ulang dapat dicocokkan';

  @override
  String get m59MasterAmbiguous =>
      'Master terkait memiliki lebih dari satu kecocokan';

  @override
  String get m59ExplicitUnit =>
      'Pastikan jumlah stok memakai unit dasar yang ditampilkan';

  @override
  String get m59ReportIssues => 'Unduh laporan masalah';

  @override
  String get m59ConfirmImport =>
      'Pastikan lembar, harga, satuan dan jumlah yang ditampilkan sudah benar.';

  @override
  String get m59ProfileSave => 'Simpan pemetaan lokal';

  @override
  String get m59ProfileLoad => 'Muat pemetaan lokal';

  @override
  String get m59ProfileMissing =>
      'Pemetaan tersimpan untuk pola judul ini belum ada.';

  @override
  String get m59Formats =>
      'Berkas XLSX, CSV atau TSV dibaca secara lokal. Konversi format lain ke salah satu format ini.';

  @override
  String get m59NoRows => 'Tidak ada baris untuk diproses.';

  @override
  String get m59Archived => 'Gunakan daftar aktif pada ekspor katalog.';

  @override
  String get m59BasicUnits => 'Unit dasar katalog';

  @override
  String get m59UpdateExisting => 'Perbarui atribut produk yang cocok';

  @override
  String get m59ExportScope =>
      'Barang dan master aktif. Histori, saldo keuangan dan batch tidak disertakan.';

  @override
  String get m59ConfirmBackup =>
      'Buat dan verifikasi cadangan lokal sebelum memperbarui produk yang sudah ada.';

  @override
  String get m59FailedRow => 'Pencatatan gagal. Kelompok baris ini dibatalkan.';

  @override
  String get m59Updated => 'Akan diperbarui';

  @override
  String get m59CancelJob => 'Hentikan impor';

  @override
  String get m59CatalogOnly =>
      'Stok hanya dicatat jika Anda memilih stok awal untuk produk baru.';

  @override
  String get m59IdHeader => 'Judul kolom Indonesia';

  @override
  String get m59EnHeader => 'Judul kolom Inggris';

  @override
  String get m59TypeProducts => 'Barang';

  @override
  String get m59TypeCategories => 'Kategori';

  @override
  String get m59TypeSuppliers => 'Supplier';

  @override
  String get m59TypeShelves => 'Rak';

  @override
  String get m59TypeMembers => 'Member';

  @override
  String get m59TypeGroups => 'Kelompok barang';

  @override
  String get m59ManualMapping => 'Tinjau atau pilih pemetaan secara manual';

  @override
  String get m59EmptyStock =>
      'Saya telah memastikan stok awal kosong berarti jumlah nol untuk barang terlacak baru';

  @override
  String get m59NextRows => 'Tinjau baris berikutnya';

  @override
  String get m59ApplyHeader => 'Gunakan baris judul ini';

  @override
  String get m59Delimiter => 'Pemisah data CSV';

  @override
  String get m59AutoDelimiter => 'Deteksi otomatis';

  @override
  String get m59Comma => 'Koma';

  @override
  String get m59Semicolon => 'Titik koma';

  @override
  String get m59Tab => 'Tab';

  @override
  String get m59PostedRows => 'Tercatat pada sesi impor ini';

  @override
  String get m59NoImportIssues => 'Tidak ada masalah pada halaman ini.';

  @override
  String get m59PagePrevious => 'Kolom sebelumnya';

  @override
  String get m59PageNext => 'Kolom berikutnya';

  @override
  String get m59Before => 'Sebelum';

  @override
  String get m59After => 'Data yang ditinjau';

  @override
  String get m59SelectedPage =>
      'Tinjau maksimal 100 baris pada halaman ini sebelum mencatat.';

  @override
  String get m59CommitGroups =>
      'Baris dicatat dalam kelompok maksimal dua baris. Kelompok yang selesai tetap tersimpan jika pencatatan terhenti. Tinjau ulang halaman ini untuk melanjutkan.';

  @override
  String get m59FileReadFailed =>
      'Berkas tidak dapat dibuka. Periksa izin, ukuran dan formatnya.';

  @override
  String get m59SelectedInput =>
      'Berkas sudah dipilih. Buka untuk meninjau katalog.';

  @override
  String get m59OpenSelection => 'Buka berkas terpilih';

  @override
  String get m59FileWriteFailed =>
      'Berkas tersimpan tidak dapat diverifikasi. Pilih lokasi lagi.';

  @override
  String get m59FileVerified => 'Berkas ditulis dan diverifikasi kembali.';

  @override
  String get m510Adaptive => 'Harga adaptif';

  @override
  String get m510TieredWholesale => 'Grosir bertingkat';

  @override
  String get m510Categories => 'Kategori harga pelanggan';

  @override
  String get m510SpecialPrices => 'Harga khusus kategori';

  @override
  String get m510ProductPromos => 'Promo produk adaptif';

  @override
  String get m510TransactionPromos => 'Promo minimum transaksi';

  @override
  String get m510PackagePromos => 'Promo paket dan hadiah';

  @override
  String get m510Scheduling => 'Jadwal promo';

  @override
  String get m510PricingRange => 'Nilai harga melebihi batas yang didukung.';

  @override
  String get m510PricingTooComplex =>
      'Kombinasi promo terlalu besar. Kurangi unit atau batasi penggunaan paket per transaksi.';

  @override
  String get m510BelowCost =>
      'Harga terpilih berada di bawah modal. Tinjau sebelum melanjutkan transaksi.';

  @override
  String get m510CategoryConflict => 'Nama kategori harga sudah digunakan.';

  @override
  String get m510General => 'Pelanggan umum';

  @override
  String get m510CategoryDiscount => 'Diskon kategori (%)';

  @override
  String get m510Position => 'Urutan';

  @override
  String get m510Overrides => 'Pengecualian dan harga SKU';

  @override
  String get m510Excluded => 'Dikecualikan';

  @override
  String get m510FixedPrice => 'Harga tetap';

  @override
  String get m510Percent => 'Persentase';

  @override
  String get m510Amount => 'Potongan nominal';

  @override
  String get m510Gift => 'Beli X gratis Y';

  @override
  String get m510Bundle => 'Bundel';

  @override
  String get m510Spend => 'Minimum transaksi';

  @override
  String get m510AmountMinor => 'Nominal dalam unit minor mata uang';

  @override
  String get m510Minimum => 'Minimum unit';

  @override
  String get m510MaximumDiscount => 'Maksimum potongan';

  @override
  String get m510MaximumUses => 'Maksimum paket per transaksi';

  @override
  String get m510Bought => 'Barang yang dibeli';

  @override
  String get m510GiftItem => 'Barang hadiah';

  @override
  String get m510Scope => 'Cakupan promo';

  @override
  String get m510AllProducts => 'Semua barang';

  @override
  String get m510BySku => 'SKU terpilih';

  @override
  String get m510ByGroup => 'Grup barang';

  @override
  String get m510ByCategory => 'Kategori barang';

  @override
  String get m510StartDate => 'Tanggal mulai (YYYY-MM-DD)';

  @override
  String get m510EndDate => 'Tanggal akhir inklusif (YYYY-MM-DD)';

  @override
  String get m510StartTime => 'Jam mulai (HH:MM)';

  @override
  String get m510EndTime => 'Jam akhir (HH:MM)';

  @override
  String get m510ScheduleHelp =>
      'Jadwal memakai zona waktu toko. Waktu akhir tidak termasuk.';

  @override
  String get m510Weekdays => 'Hari mulai (Senin–Minggu)';

  @override
  String get m510Mon => 'Sen';

  @override
  String get m510Tue => 'Sel';

  @override
  String get m510Wed => 'Rab';

  @override
  String get m510Thu => 'Kam';

  @override
  String get m510Fri => 'Jum';

  @override
  String get m510Sat => 'Sab';

  @override
  String get m510Sun => 'Min';

  @override
  String get m510Simulate => 'Simulasi promo';

  @override
  String get m510PreviewBasket => 'Keranjang simulasi';

  @override
  String get m510Normal => 'Harga normal efektif';

  @override
  String get m510Retail => 'Harga eceran';

  @override
  String get m510Selected => 'Harga terpilih';

  @override
  String get m510Savings => 'Penghematan';

  @override
  String get m510PromoSavings => 'Penghematan dari promo';

  @override
  String get m510KnownCost => 'HPP bagian diketahui';

  @override
  String get m510UnknownCost => 'Sebagian atau seluruh HPP belum diketahui.';

  @override
  String get m510NormalProfit => 'Laba kotor normal';

  @override
  String get m510PromoProfit => 'Laba kotor dengan promo';

  @override
  String get m510Volume => 'Keranjang setara untuk laba 100 keranjang normal';

  @override
  String get m510UnavailableVolume => 'Perkiraan volume tidak tersedia.';

  @override
  String get m510SimAt => 'Simulasikan pada tanggal dan jam mulai';

  @override
  String get m510Publish => 'Simpan aturan';

  @override
  String get m510PublishHelp =>
      'Perubahan dapat mengubah harga draf aktif. Kasir meninjau ulang sebelum bayar.';

  @override
  String get m510Duplicate => 'Duplikat aturan';

  @override
  String get m510Archived => 'Diarsipkan';

  @override
  String get m510Disabled => 'Nonaktif';

  @override
  String get m510Scheduled => 'Terjadwal atau di luar jadwal';

  @override
  String get m510RestoreRule => 'Pulihkan aturan';

  @override
  String get m510ActivationHelp =>
      'Aktivasi dapat menerapkan harga grosir lama mulai satu unit bila belum ada tingkatan. Pengaturan harga khusus bergantung pada kategori harga. Jadwal dan promo paket atau transaksi bergantung pada promo produk.';

  @override
  String get m510LegacyTier =>
      'Harga grosir lama berlaku mulai satu unit saat grosir bertingkat aktif dan daftar tingkatan kosong.';

  @override
  String get m510MemberChoose => 'Hubungkan member';

  @override
  String get m510AddGift => 'Tambah barang agar promo berlaku';

  @override
  String get m510Unqualified =>
      'Promo belum terpilih. Periksa jadwal, minimum, cakupan dan harga lain.';

  @override
  String get m510UpdatePrice => 'Tinjau harga terbaru';

  @override
  String get m510Rule => 'Aturan';

  @override
  String get scheduledBackupTitle => 'Backup otomatis terjadwal';

  @override
  String scheduledBackupDue(String time) {
    return 'Cadangan data toko dijadwalkan pukul $time.';
  }

  @override
  String get scheduledBackupHint =>
      'Pembuatan cadangan dapat membuat pembayaran menunggu. Pilih waktu saat toko sepi.';

  @override
  String scheduledBackupDeadline(String time) {
    return 'Batas penundaan: $time.';
  }

  @override
  String get scheduledBackupSnooze => 'Tunda 1 jam';

  @override
  String scheduledBackupSnoozeUntil(String time) {
    return 'Tunda hingga $time';
  }

  @override
  String get scheduledBackupNow => 'Cadangkan sekarang';

  @override
  String scheduledBackupPostponed(String time) {
    return 'Backup ditunda hingga $time.';
  }

  @override
  String get scheduledBackupDecisionChanged =>
      'Jadwal backup berubah. Pilihan Anda belum tersimpan.';

  @override
  String get scheduledBackupRunning => 'Backup otomatis berlangsung';

  @override
  String get scheduledBackupSnapshot =>
      'Cadangan data toko sedang dibuat. Pembayaran mungkin tertunda sementara.';

  @override
  String get scheduledBackupFinishing =>
      'Backup terenkripsi sedang diperiksa atau diunggah.';

  @override
  String get scheduledBackupCheckoutWaiting =>
      'Menunggu pembuatan cadangan toko…';

  @override
  String get scheduledBackupSettings => 'Jadwal backup otomatis';

  @override
  String get scheduledBackupDailyTime => 'Waktu harian menurut zona waktu toko';

  @override
  String get scheduledBackupHours => 'Batas penundaan';

  @override
  String scheduledBackupHourCount(int count) {
    return '$count jam';
  }

  @override
  String get m512Title => 'Loyalitas pelanggan';

  @override
  String get m512Points => 'Poin belanja';

  @override
  String get m512Tiers => 'Tingkatan loyalitas otomatis';

  @override
  String get m512EnablePoints => 'Aktifkan poin belanja';

  @override
  String get m512EnableTiers => 'Aktifkan tingkatan otomatis';

  @override
  String get m512ControlsHelp =>
      'Program berlaku setelah Pemilik menyimpan dan menyetujui konfigurasi. Saldo dan hak yang sudah dicatat tetap tersimpan.';

  @override
  String get m512Step => 'Nilai belanja per ambang (unit minor)';

  @override
  String get m512Earn => 'Poin per ambang';

  @override
  String get m512Value => 'Nilai tukar per poin (unit minor)';

  @override
  String get m512Minimum => 'Minimum poin untuk ditukar';

  @override
  String get m512MaxPoints => 'Maksimum poin per transaksi (opsional)';

  @override
  String get m512MaxAmount => 'Batas potongan (unit minor, opsional)';

  @override
  String get m512MaxPercent => 'Maksimum persentase tagihan';

  @override
  String get m512Expiry => 'Masa berlaku';

  @override
  String get m512NoExpiry => 'Tanpa kedaluwarsa';

  @override
  String get m512Months => 'bulan';

  @override
  String get m512AllowPromo => 'Izinkan penukaran bersama promo';

  @override
  String get m512Example => 'Contoh nilai belanja (unit minor)';

  @override
  String get m512Simulate => 'Tinjau dampak';

  @override
  String get m512Earned => 'Poin diperoleh';

  @override
  String get m512MaxRedeem => 'Batas penukaran';

  @override
  String get m512Redeem => 'Tukar poin';

  @override
  String get m512RedemptionUnavailable =>
      'Penukaran tidak tersedia. Tinjau saldo, promo, masa berlaku dan pilihan harga, atau hapus penukaran.';

  @override
  String get m512Invalid =>
      'Periksa nilai aturan, ambang dan urutan tingkatan.';

  @override
  String get m512Period => 'Periode evaluasi';

  @override
  String get m512Rolling => 'Bulan berjalan';

  @override
  String get m512Lifetime => 'Seumur hidup';

  @override
  String get m512CalendarMonth => 'Bulan kalender';

  @override
  String get m512CalendarYear => 'Tahun kalender';

  @override
  String get m512HistoryOpt =>
      'Sertakan penjualan lunas historis yang memenuhi syarat';

  @override
  String get m512HistoryHelp =>
      'Evaluasi menggunakan transaksi tercatat dan tidak memberi poin lama.';

  @override
  String get m512Grace => 'Masa tenggang penurunan (hari)';

  @override
  String get m512AddTier => 'Tambah tingkat';

  @override
  String get m512TierName => 'Nama tingkat';

  @override
  String get m512Spend => 'Belanja bersih (unit minor)';

  @override
  String get m512Sales => 'Transaksi lunas';

  @override
  String get m512VisitDays => 'Hari kunjungan';

  @override
  String get m512Multiplier => 'Pengganda poin (contoh 1,50)';

  @override
  String get m512Category => 'Kategori harga';

  @override
  String get m512NoTier => 'Belum mencapai tingkat';

  @override
  String get m512Manual => 'Kategori manual';

  @override
  String get m512AutomaticCategory => 'Kategori otomatis';

  @override
  String get m512NoCategory => 'Tanpa kategori harga';

  @override
  String get m512Available => 'Poin tersedia';

  @override
  String get m512Pending => 'Poin setelah lunas';

  @override
  String get m512Deficit => 'Kekurangan saldo poin';

  @override
  String get m512PointHistory => 'Riwayat poin';

  @override
  String get m512TierHistory => 'Riwayat tingkatan';

  @override
  String get m512Adjustment => 'Penyesuaian poin';

  @override
  String get m512Delta => 'Perubahan poin (contoh −10)';

  @override
  String get m512Reason => 'Alasan penyesuaian';

  @override
  String get m512BalanceAfter => 'Saldo setelah penyesuaian';

  @override
  String get m512Automatic => 'Otomatis';

  @override
  String get m512General => 'Pelanggan umum';

  @override
  String get m512Retail => 'Eceran';

  @override
  String get m512PriceChoice => 'Pilihan harga';

  @override
  String get m512RetailHelp =>
      'Mode Eceran tidak mendapat promo atau potongan poin.';

  @override
  String get m512CategoryMinimum => 'Minimum satuan dasar (opsional)';

  @override
  String get m512Discount => 'Potongan poin';

  @override
  String get m512Balance => 'Saldo poin';

  @override
  String get m512EarnEvent => 'Perolehan';

  @override
  String get m512RedeemEvent => 'Penukaran';

  @override
  String get m512ReverseEvent => 'Pembalikan';

  @override
  String get m512ExpiryEvent => 'Kedaluwarsa';

  @override
  String get m512RestoreEvent => 'Pengembalian poin';

  @override
  String get m512AdjustEvent => 'Penyesuaian';

  @override
  String get m512OffsetEvent => 'Rekonsiliasi kedaluwarsa';

  @override
  String get m512NextTier => 'Syarat tingkat berikutnya';

  @override
  String get m512ReviewHelp =>
      'Nilai tukar baru berlaku untuk penukaran berikutnya. Hak perolehan dan masa berlaku lot lama memakai aturan asal.';

  @override
  String get m512NoEvents => 'Belum ada riwayat';

  @override
  String get m512NextPage => 'Muat berikutnya';

  @override
  String get m512Refresh => 'Muat ulang loyalitas';

  @override
  String get m512TierCounts => 'Jumlah member per tingkat';

  @override
  String get m512PointsPerUnit => 'Nilai tukar per poin';

  @override
  String get m513Methods => 'Metode pembayaran';

  @override
  String get m513Admin => 'Biaya admin';

  @override
  String get m513Custom => 'Metode pembayaran custom';

  @override
  String get m513Fees => 'Estimasi biaya transaksi';

  @override
  String get m513New => 'Tambah metode pembayaran';

  @override
  String get m513Kind => 'Jenis pembayaran';

  @override
  String get m513Order => 'Urutan tampilan';

  @override
  String get m513Icon => 'Ikon';

  @override
  String get m513Destination => 'Tujuan penerimaan';

  @override
  String get m513Notes => 'Catatan internal';

  @override
  String get m513Active => 'Aktif';

  @override
  String get m513Inactive => 'Nonaktif';

  @override
  String get m513Invalid =>
      'Periksa nama, cakupan, dan nilai aturan pembayaran.';

  @override
  String get m513Changed =>
      'Metode pembayaran atau total berubah. Periksa ulang nominal dan pilihan pembayaran.';

  @override
  String get m513UnavailableMethod => 'Metode tidak tersedia';

  @override
  String get m513AddPayment => 'Tambah pembayaran nontunai';

  @override
  String get m513RemovePayment => 'Hapus pembayaran nontunai';

  @override
  String get m513debitCard => 'Kartu debit';

  @override
  String get m513creditCard => 'Kartu kredit';

  @override
  String get m513wallet => 'Dompet digital';

  @override
  String get m513other => 'Nontunai lainnya';

  @override
  String get m513qris => 'QRIS';

  @override
  String get m513transfer => 'Transfer';

  @override
  String get m513cash => 'Tunai';

  @override
  String get m513Mdr => 'Biaya transaksi (MDR)';

  @override
  String get m513MerchantHelp =>
      'Biaya transaksi ditanggung toko. Estimasi mengikuti tarif penyedia dan tidak mengubah tagihan pelanggan.';

  @override
  String get m513Unknown => 'Belum diketahui';

  @override
  String get m513Fixed => 'Nominal tetap';

  @override
  String get m513Percent => 'Persentase';

  @override
  String get m513Rate => 'Tarif (%)';

  @override
  String get m513Bands => 'Tambah batas nominal inklusif';

  @override
  String get m513Through => 'Sampai dengan';

  @override
  String get m513FinalBand => 'Di atas batas terakhir';

  @override
  String get m513NoFee => 'Tanpa biaya';

  @override
  String get m513TemplateMicro => 'BI · Usaha Mikro (UMI)';

  @override
  String get m513TemplateRegular => 'BI · UKE/UME/UBE';

  @override
  String get m513Templates =>
      'Templat BI berlaku 1 Oktober 2026 (Siaran Pers 28/159/DKom). Pilih sesuai kategori yang dikonfirmasi penyedia.';

  @override
  String get m513Simulate => 'Simulasi nominal pembayaran';

  @override
  String get m513Net => 'Estimasi dana bersih';

  @override
  String get m513AdminHelp =>
      'Tetapkan biaya untuk layanan yang benar-benar diberikan dan ungkapkan kepada pelanggan sebelum bayar. Biaya berlaku sama untuk semua metode pembayaran.';

  @override
  String get m513AdminLabel => 'Nama pada struk';

  @override
  String get m513All => 'Semua penjualan layanan yang berlaku';

  @override
  String get m513Selected => 'Produk atau kategori terpilih';

  @override
  String get m513Minimum => 'Minimum subtotal yang memenuhi syarat';

  @override
  String get m513Maximum => 'Batas maksimum biaya';

  @override
  String get m513Basis => 'Subtotal yang memenuhi syarat';

  @override
  String get m513ChooseProduct => 'Pilih produk atau layanan';

  @override
  String get m513FeeReports => 'Ringkasan pembayaran dan biaya';

  @override
  String get m513Gross => 'Penerimaan kotor';

  @override
  String get m513AdminReturned => 'Pengurangan biaya admin';

  @override
  String get m513Confirmed => 'Konfirmasi penerimaan nontunai';

  @override
  String get m513RefundOriginal => 'Metode pengembalian nontunai';

  @override
  String get m513FeeCoverage => 'Pembayaran dengan biaya belum diketahui';

  @override
  String get m513AfterFees =>
      'Laba kotor barang setelah estimasi biaya transaksi';

  @override
  String get m513NonCashRefund => 'Pengembalian nontunai';

  @override
  String get m513Correction => 'Koreksi pembayaran';

  @override
  String get m513Image => 'Gambar QRIS';

  @override
  String get m513ConfirmEach =>
      'Saya sudah memeriksa penerimaan dan nominal setiap pembayaran nontunai';

  @override
  String get m513ActualRefundMethod => 'Metode pengembalian aktual';

  @override
  String get m513OriginalPaymentSource => 'Sumber pembayaran awal (opsional)';

  @override
  String get m513NoOriginalSource => 'Tanpa tautan pembayaran awal';

  @override
  String get m513ArchivedOriginal => 'Metode asal yang diarsipkan';

  @override
  String get m513RefundFee => 'Biaya pemrosesan pengembalian';

  @override
  String get m513ConfirmedRefundFees => 'Biaya pengembalian terkonfirmasi';

  @override
  String get m513UnknownRefundFees =>
      'Pengembalian dengan biaya belum diketahui';

  @override
  String get m513RecordRefundFee => 'Catat atau koreksi biaya';

  @override
  String get m513RefundFeeKnown => 'Biaya dikonfirmasi penyedia';

  @override
  String get m513RefundFeeReason => 'Alasan atau referensi bukti penyedia';

  @override
  String get m513RefundFeeInvalid =>
      'Periksa nominal dan alasan biaya pengembalian.';

  @override
  String get m513RefundFeeHelp =>
      'Gunakan biaya aktual dari penyedia dan alasan pencatatan. Nominal pengembalian pelanggan tetap mengikuti retur.';

  @override
  String get m513RefundFactsCheck => 'Fakta metode dan biaya pengembalian';

  @override
  String get m513AfterFeesHelp =>
      'Laba kotor barang dikurangi estimasi biaya penerimaan. Pendapatan biaya admin dan biaya pengembalian ditampilkan terpisah.';

  @override
  String get settingsStoreOperations => 'Toko & Operasional';

  @override
  String get settingsCatalogInventory => 'Katalog, Stok & Fitur';

  @override
  String get settingsPricingPromotions => 'Harga & Promo';

  @override
  String get settingsCustomersLoyalty => 'Pelanggan & Loyalitas';

  @override
  String get settingsReceiptsPrinters => 'Struk & Printer';

  @override
  String get settingsDevicesAppearance => 'Perangkat & Tampilan';

  @override
  String get settingsDataSecurity => 'Data & Keamanan';

  @override
  String get settingsStoreLogo => 'Logo toko';

  @override
  String get settingsStorePreset => 'Mode Operasional';

  @override
  String get settingsTaskPattern => 'Pola pengelolaan toko';

  @override
  String get settingsCatalogFeatures => 'Fitur katalog';

  @override
  String get settingsPricingFeatures => 'Fitur harga dan promo';

  @override
  String get settingsInventoryAlerts => 'Peringatan persediaan';

  @override
  String get settingsPrinter => 'Printer Bluetooth dan USB';

  @override
  String get settingsLabelProfiles => 'Pengaturan label barang';

  @override
  String get settingsNotifications => 'Notifikasi & Pengingat';

  @override
  String get settingsPrinterFont => 'Ukuran teks cetak';

  @override
  String get settingsSearch => 'Cari pengaturan...';

  @override
  String get settingsNoMatches => 'Pengaturan tidak ditemukan';

  @override
  String get settingsClearHistory => 'Hapus riwayat';

  @override
  String get settingsReturnResults => 'Kembali ke hasil pencarian';

  @override
  String get settingsOwnerPin => 'PIN pemilik';

  @override
  String get settingsOwnerPinConfigured => 'PIN pemilik sudah aktif.';

  @override
  String get settingsAdminType => 'Jenis perhitungan biaya admin';

  @override
  String get settingsAdminScope => 'Cakupan biaya admin';

  @override
  String get settingsAdminNeedsFixed =>
      'Untuk mengatur nominal tetap, pilih Nominal tetap pada jenis perhitungan biaya admin.';

  @override
  String get settingsAdminNeedsPercent =>
      'Untuk mengatur tarif, pilih Persentase pada jenis perhitungan biaya admin.';

  @override
  String get settingsLoyaltyRollingDuration => 'Durasi periode bergulir';

  @override
  String get settingsLoyaltyNeedsRolling =>
      'Durasi tersedia jika Periode evaluasi menggunakan Bulan berjalan.';

  @override
  String get settingsBackupScheduleNeedsDrive =>
      'Hubungkan Google Drive untuk mengatur jadwal backup.';

  @override
  String get settingsBackupDriveRetry =>
      'Pengaturan Google Drive belum tersedia.';

  @override
  String get settingsBackupNeedsDrive =>
      'Hubungkan Google Drive untuk menggunakan pengaturan ini.';

  @override
  String get settingsReceiptPostalNeedsAddress =>
      'Tampilkan alamat toko untuk mengatur penyertaan kode pos.';

  @override
  String get settingsThemeSchedulePrerequisite =>
      'Pilih Otomatis berdasarkan waktu untuk mengatur jam mulai mode terang dan gelap.';

  @override
  String get settingsCashierPinNeedsLock =>
      'Aktifkan kunci kasir untuk memilih sumber PIN.';

  @override
  String get taxGroup => 'Pajak & Keuangan';

  @override
  String get taxTitle => 'Manajemen Pajak';

  @override
  String get taxReport => 'Pajak';

  @override
  String get taxEnabled => 'Aktifkan manajemen pajak';

  @override
  String get taxProfile => 'Status pajak toko';

  @override
  String get taxLocal => 'PBJT berlaku sesuai Perda yang saya periksa';

  @override
  String get taxDefault => 'Aturan bawaan termasuk barang impor baru';

  @override
  String get taxRules => 'Aturan dan kelompok pajak';

  @override
  String get taxProducts => 'Klasifikasi barang dan kategori';

  @override
  String get taxMode => 'Harga termasuk pajak (inklusif)';

  @override
  String get taxFee => 'Pajak biaya admin';

  @override
  String get taxReceipt => 'Tampilkan faktor dasar pajak pada struk';

  @override
  String get taxHistory => 'Riwayat perubahan pajak';

  @override
  String get taxInfo => 'Panduan dan sumber pajak';

  @override
  String get taxIncluded => 'Termasuk pajak';

  @override
  String get taxAdded => 'Tambahan pajak';

  @override
  String get taxPreview => 'Tinjau perubahan';

  @override
  String get taxReviewRequired =>
      'Periksa status, tanggal, tarif, klasifikasi dan biaya admin. Pemberian gratis dan skema khusus memerlukan peninjauan Pemilik.';

  @override
  String get taxNotice =>
      'Catatan operasional, bukan Faktur Pajak atau SPT. Tentukan status PKP dan objek sendiri. PPN umum 12% × 11/12 hanya untuk objek yang memenuhi syarat. PPN penuh hanya bila sesuai. PBJT umum perlu tarif Perda. Tidak mendukung PPnBM, skema khusus, hadiah gratis kena pajak atau pajak bertumpuk.';

  @override
  String get taxConfirm =>
      'Saya mengonfirmasi status, cakupan, tarif, harga dan potongan penjual termasuk poin. Harga katalog tetap. Perubahan berlaku untuk penjualan berikutnya. Menonaktifkan pemungutan tidak menghapus kewajiban atau riwayat.';

  @override
  String get taxRecorded =>
      'Pajak penjualan tercatat termasuk kasbon, sebelum memperhitungkan setoran atau pajak masukan.';

  @override
  String get taxGross => 'Pajak bruto';

  @override
  String get taxReversed => 'Koreksi';

  @override
  String get taxNet => 'Pajak tercatat bersih';

  @override
  String get taxUnknown => 'Belum diketahui';

  @override
  String get taxDisabled => 'Nonaktif';

  @override
  String get taxRate => 'Tarif (%)';

  @override
  String get taxSource => 'Referensi Perda atau sumber';

  @override
  String get taxLabel => 'Nama aturan';

  @override
  String get taxFrom => 'Mulai (UTC)';

  @override
  String get taxUntil => 'Akhir eksklusif (UTC)';

  @override
  String get taxOutside => 'Di luar objek';

  @override
  String get taxZero => 'Tarif nol';

  @override
  String get taxExempt => 'Dibebaskan';

  @override
  String get taxNotCollected => 'Tidak dipungut';

  @override
  String get taxCustom => 'Pajak penjualan lainnya';

  @override
  String get taxInherit => 'Ikuti induk';

  @override
  String get taxBulk => 'Pilih beberapa barang';

  @override
  String get taxCategory => 'Kategori';

  @override
  String get taxOverride => 'Aturan khusus barang';

  @override
  String get taxProductGroup => 'Kelompok barang';

  @override
  String get taxExclusive => 'Eksklusif';

  @override
  String get taxInclusive => 'Inklusif';

  @override
  String get taxApply => 'Terapkan';

  @override
  String get taxFactor => 'Faktor dasar (a/b)';

  @override
  String get taxArchive => 'Arsipkan';

  @override
  String get taxSchedule => 'Jadwalkan revisi';

  @override
  String get taxImpact => 'Barang terdampak';

  @override
  String get taxSearch => 'Cari nama';

  @override
  String get taxNext => 'Berikutnya';

  @override
  String get taxOrigin => 'Asal';

  @override
  String get taxNoData => 'Tidak ada data';

  @override
  String get taxBase => 'DPP';

  @override
  String get taxSales => 'Barang sebelum pajak';

  @override
  String get taxAll => 'Semua';

  @override
  String get taxPkpGuide =>
      'PKP dapat memilih PPN. Non-PKP tidak memungut PPN. PBJT diatur terpisah.';

  @override
  String get taxNew => 'Tambah aturan';

  @override
  String get taxAdminMode => 'Biaya admin sudah termasuk pajak';

  @override
  String get taxMinor => 'Pratinjau dalam unit minor. 1 = eceran, ≥ = grosir.';

  @override
  String get taxKeep => 'Tidak diubah';

  @override
  String get taxVaried => 'Beragam';

  @override
  String get taxSetupOptions => 'Konfigurasi pajak';

  @override
  String get taxStartLocal => 'Mulai pada awal tanggal toko';

  @override
  String get taxEndLocal => 'Berakhir pada awal tanggal toko (eksklusif)';

  @override
  String get taxCurrent => 'Berlaku saat ini';

  @override
  String get taxUpcoming => 'Terjadwal';

  @override
  String get taxUnavailableRule => 'Aturan belum berlaku atau tidak tersedia';

  @override
  String get taxInvalidLocalDate =>
      'Periksa tanggal dan periode efektif dalam zona toko.';

  @override
  String get taxImmediate => 'Dampak langsung';

  @override
  String get taxCatalogUnchanged =>
      'Harga katalog tetap. Pratinjau menunjukkan nominal yang dibayar sebelum pembulatan tunai.';

  @override
  String get taxPayable => 'Tagihan';

  @override
  String get taxValueNet => 'Neto sebelum pajak';

  @override
  String get taxRecordedProceeds => 'Neto tercatat';

  @override
  String get taxBeforeRounding => 'Sebelum pajak dan pembulatan';

  @override
  String get taxAfterRounding => 'Neto setelah pembulatan';

  @override
  String get taxReduction => 'Pengurangan pembulatan tunai';

  @override
  String get taxRecordedNetOnly =>
      'Rincian pembulatan pajak tidak tersedia. Neto tercatat ditampilkan.';

  @override
  String get taxHistoricalReturn => 'Rincian retur';

  @override
  String get taxOriginalSale => 'Penjualan asal';

  @override
  String get taxCorrection => 'Koreksi pajak tercatat';

  @override
  String get taxUnsupportedFree =>
      'Pajak untuk barang gratis ini memerlukan aturan khusus. Tinjau dengan Pemilik.';

  @override
  String get taxExplicitRule => 'Aturan tersimpan';

  @override
  String get taxExplicitMode => 'Mode tersimpan';

  @override
  String get taxProposedRule => 'Aturan efektif';

  @override
  String get taxProposedMode => 'Mode efektif';

  @override
  String get taxReturnPaid => 'Pengembalian sudah dibayar';

  @override
  String get taxReturnRemaining => 'Pengembalian belum dibayar';

  @override
  String get financeMenu => 'Keuangan';

  @override
  String get financeTitle => 'Manajemen Keuangan Usaha';

  @override
  String get financeAccounts => 'Akun keuangan';

  @override
  String get financeOpening => 'Saldo awal';

  @override
  String get financeMapping => 'Pemetaan metode pembayaran';

  @override
  String get financeHistory => 'Riwayat keuangan';

  @override
  String get financeNewAccount => 'Tambah akun keuangan';

  @override
  String get financeAccountName => 'Nama akun';

  @override
  String get financeAccountKind => 'Jenis akun';

  @override
  String get financeSetup => 'Siapkan saldo awal';

  @override
  String get financeSetupHint =>
      'Tinjau posisi awal untuk mulai mencatat. Penjualan tetap bisa berjalan.';

  @override
  String get financeAvailable => 'Saldo tersedia tercatat';

  @override
  String get financePending => 'Dana menunggu pencairan';

  @override
  String get financeUnknown => 'Saldo belum diketahui';

  @override
  String get financeNetMovement => 'Mutasi tercatat sejak aktivasi';

  @override
  String get financePartialBalance => 'Sebagian saldo awal belum diketahui.';

  @override
  String get financeUnassigned => 'Belum terklasifikasi';

  @override
  String get financeUnassignedEvents =>
      'kejadian tanpa tujuan dana yang diketahui';

  @override
  String get financeControls => 'Pengaturan akun dan pembayaran';

  @override
  String get financeArchived => 'Diarsipkan';

  @override
  String get financeArchive => 'Arsipkan akun';

  @override
  String get financeArchiveBlocked =>
      'Lepaskan pemetaan aktif. Akun yang sudah dipakai memerlukan saldo awal diketahui dan saldo tercatat nol sebelum bisa diarsipkan.';

  @override
  String get financeOpeningHint =>
      'Saldo awal berlaku saat dikonfirmasi. Kosong berarti belum diketahui. Masukkan 0 untuk saldo yang dipastikan nol.';

  @override
  String get financePreviewAt => 'Pratinjau posisi pada';

  @override
  String get financeCutoff => 'Mulai dicatat pada';

  @override
  String get financeConfirmOpening => 'Konfirmasi dan mulai pencatatan';

  @override
  String get financeMappingHint =>
      'Perubahan berlaku pada pencatatan berikutnya. Tujuan adalah akun tercatat. Tunai masuk ke akun laci jika sumber transaksi menyatakan laci.';

  @override
  String get financeDestination => 'Tujuan dana';

  @override
  String get financePrevious => 'Halaman sebelumnya';

  @override
  String get financeNext => 'Halaman berikutnya';

  @override
  String get financeEmptyHistory => 'Belum ada kejadian keuangan tercatat.';

  @override
  String get financeOpenSource => 'Buka bukti sumber';

  @override
  String get financeSource => 'Referensi sumber';

  @override
  String get financeRelated => 'Referensi terkait';

  @override
  String get financeInvalid =>
      'Periksa nama, jenis akun atau nominal yang dipilih.';

  @override
  String get financeChanged =>
      'Data telah berubah. Kembali dan tinjau posisi atau pengaturan terbaru.';

  @override
  String get financeCostPartial =>
      'Cakupan biaya persediaan atau HPP belum lengkap.';

  @override
  String get financeTaxPartial => 'Klasifikasi pajak lama belum lengkap.';

  @override
  String get financeFeeUnknown => 'Biaya penyedia belum diketahui.';

  @override
  String get financeFeeEstimated => 'Sumber memuat estimasi biaya penyedia.';

  @override
  String get financeDrawerUnknown => 'Selisih hitung laci belum diketahui.';

  @override
  String get financeEstimatedCost => 'Estimasi biaya penyedia';

  @override
  String get financeEstimatedZero => 'Estimasi biaya penyedia tercatat nol.';

  @override
  String get financeActualFee => 'Revisi biaya aktual penyedia';

  @override
  String get financeName_drawer => 'Laci kasir';

  @override
  String get financeName_reserve => 'Kas cadangan';

  @override
  String get financeName_bank => 'Rekening bank';

  @override
  String get financeName_wallet => 'Dompet digital';

  @override
  String get financeName_pending => 'Menunggu pencairan';

  @override
  String get financeName_other => 'Akun dana lainnya';

  @override
  String get financeName_unassigned => 'Dana belum terklasifikasi';

  @override
  String get financeName_receivable => 'Piutang pelanggan';

  @override
  String get financeName_inventory => 'Nilai persediaan tercatat';

  @override
  String get financeName_supplierPayable => 'Utang supplier';

  @override
  String get financeName_supplierCredit => 'Kredit supplier';

  @override
  String get financeName_refundPayable => 'Kewajiban refund';

  @override
  String get financeName_tax => 'Pajak terusan tercatat';

  @override
  String get financeName_goods => 'Hasil penjualan barang';

  @override
  String get financeName_admin => 'Hasil biaya layanan';

  @override
  String get financeName_cogs => 'Harga pokok penjualan';

  @override
  String get financeName_costBasis => 'HPP referensi di luar stok';

  @override
  String get financeName_inventoryFunding =>
      'Pendanaan stok belum terklasifikasi';

  @override
  String get financeName_stockAdjustment => 'Koreksi atau kehilangan stok';

  @override
  String get financeName_providerCost => 'Biaya aktual penyedia';

  @override
  String get financeName_providerClearing =>
      'Biaya penyedia tercatat untuk rekonsiliasi';

  @override
  String get financeName_drawerCounterpart =>
      'Tujuan gerakan laci belum terklasifikasi';

  @override
  String get financeName_openingOffset => 'Penyeimbang posisi awal';

  @override
  String get financeName_sale => 'Penjualan';

  @override
  String get financeName_collection => 'Pelunasan kasbon';

  @override
  String get financeName_paymentReversal => 'Pembalikan pembayaran';

  @override
  String get financeName_saleReversal => 'Pembatalan penjualan';

  @override
  String get financeName_saleReturn => 'Retur penjualan';

  @override
  String get financeName_refund => 'Pembayaran refund';

  @override
  String get financeName_refundFee => 'Pengamatan biaya refund';

  @override
  String get financeName_stock => 'Gerakan nilai persediaan';

  @override
  String get financeName_supplierInvoice => 'Tagihan supplier';

  @override
  String get financeName_supplierVoid => 'Pembatalan tagihan supplier';

  @override
  String get financeName_supplierPayment => 'Pembayaran supplier';

  @override
  String get financeName_supplierPaymentReversal =>
      'Pembalikan pembayaran supplier';

  @override
  String get financeName_supplierCreditReversal => 'Pembalikan kredit supplier';

  @override
  String get financeName_supplierAllocation =>
      'Alokasi kredit ke utang supplier';

  @override
  String get financeName_supplierAllocationReversal =>
      'Pembalikan alokasi kredit supplier';

  @override
  String get financeName_supplierRefund => 'Refund dari supplier';

  @override
  String get financeName_supplierRefundReversal => 'Pembalikan refund supplier';

  @override
  String get financeName_cashCorrection => 'Koreksi tujuan tunai';

  @override
  String get financeOpeningZero => 'Nol terkonfirmasi';

  @override
  String get financeOpeningAmount => 'Nominal saldo awal';

  @override
  String get financeKeepOpening => 'Biarkan belum diketahui';

  @override
  String get financeName_income => 'Pemasukan lainnya';

  @override
  String get financeName_expense => 'Pengeluaran usaha';

  @override
  String get financeName_capital => 'Penambahan modal';

  @override
  String get financeName_withdrawal => 'Pengambilan pribadi';

  @override
  String get financeName_transfer => 'Transfer antar akun';

  @override
  String get financeName_asset => 'Pembelian aset usaha';

  @override
  String get financeName_loan => 'Penerimaan pinjaman';

  @override
  String get financeName_principal => 'Pembayaran pokok pinjaman';

  @override
  String get financeName_otherIncome => 'Pendapatan lainnya';

  @override
  String get financeName_operatingExpense => 'Beban usaha dibayar';

  @override
  String get financeName_ownerCapital => 'Modal pemilik';

  @override
  String get financeName_ownerWithdrawal => 'Prive';

  @override
  String get financeName_businessAsset => 'Perolehan aset usaha';

  @override
  String get financeName_loanPrincipal => 'Pokok pinjaman';

  @override
  String get financeSeed_commission => 'Komisi';

  @override
  String get financeSeed_services => 'Pendapatan jasa di luar kasir';

  @override
  String get financeSeed_rentIncome => 'Pendapatan sewa';

  @override
  String get financeSeed_incentive => 'Bonus atau insentif';

  @override
  String get financeSeed_interestIncome => 'Pendapatan bunga';

  @override
  String get financeSeed_otherIncome => 'Pendapatan lainnya';

  @override
  String get financeSeed_utilities => 'Listrik, air & internet';

  @override
  String get financeSeed_wages => 'Gaji & upah';

  @override
  String get financeSeed_rentExpense => 'Sewa';

  @override
  String get financeSeed_transport => 'Transportasi';

  @override
  String get financeSeed_supplies => 'Perlengkapan toko';

  @override
  String get financeSeed_maintenance => 'Perawatan & perbaikan';

  @override
  String get financeSeed_marketing => 'Pemasaran';

  @override
  String get financeSeed_cleaning => 'Kebersihan & keamanan';

  @override
  String get financeSeed_administration => 'Administrasi & layanan';

  @override
  String get financeSeed_interestExpense => 'Bunga pinjaman';

  @override
  String get financeSeed_otherExpense => 'Lainnya';

  @override
  String get financeCategories => 'Kategori transaksi';

  @override
  String get financeManualActions => 'Pemasukan & pengeluaran';

  @override
  String get financeManualSettings => 'Pengaturan keuangan';

  @override
  String get financeSpecial => 'Transaksi keuangan lainnya';

  @override
  String get financeResolveResidual => 'Catat transfer saldo arsip';

  @override
  String get financeArchivedResidual => 'Sisa saldo akun arsip';

  @override
  String get financeArchivedResidualHelp =>
      'Dana ini ditampilkan terpisah dan tidak tersedia untuk transaksi biasa. Saldo dengan pembukaan belum diketahui hanya menunjukkan mutasi tercatat.';

  @override
  String get financeResidualConfirm =>
      'Konfirmasi bahwa perpindahan dana benar-benar terjadi, belum tercatat, dan belum termasuk saldo awal akun tujuan.';

  @override
  String get financeManualUnavailable =>
      'Aktifkan fitur di pengaturan keuangan dan selesaikan pengaturan awal sebelum mencatat transaksi.';

  @override
  String get financeManualDrawer =>
      'Untuk transaksi laci, gunakan sesi aktif hari ini dan isi pecahan sesuai nominal.';

  @override
  String get financeManualDrawerCorrection =>
      'Transaksi ini terkait jurnal fisik laci. Koreksi ditahan agar saldo sesi tidak berubah tanpa tindakan fisik yang sah.';

  @override
  String get financeManualNegative =>
      'Saldo tercatat akan menjadi negatif. Lanjutkan jika transaksi benar-benar terjadi.';

  @override
  String get financeManualConfirm =>
      'Simpan transaksi keuangan yang telah terjadi?';

  @override
  String get financeManualAmount => 'Nominal';

  @override
  String get financeManualCategory => 'Kategori';

  @override
  String get financePaidFrom => 'Dibayar dari';

  @override
  String get financeReceivedTo => 'Diterima ke';

  @override
  String get financeEffectiveDate => 'Tanggal transaksi';

  @override
  String get financeManualNote => 'Catatan opsional';

  @override
  String get financeManualReason => 'Alasan koreksi';

  @override
  String get financeCashierGrantHelp =>
      'Izin kasir berlaku untuk akun laci yang dipetakan. Saldo, riwayat dan akun lain hanya untuk Pemilik.';

  @override
  String get financeCategoryAdd => 'Tambah kategori';

  @override
  String get financeManualEdit => 'Ubah transaksi';

  @override
  String get financeManualReverse => 'Batalkan transaksi';

  @override
  String get financeManualReverseConfirm =>
      'Jurnal pembalik dibuat. Transaksi asli tetap di riwayat.';

  @override
  String get financeHistoryFilters => 'Filter riwayat';

  @override
  String get financeFilterFrom => 'Mulai tanggal';

  @override
  String get financeFilterTo => 'Sampai tanggal';

  @override
  String get financeFilterKind => 'Jenis transaksi';

  @override
  String get financeFilterSource => 'Sumber';

  @override
  String get financeFilterActor => 'Peran pencatat';

  @override
  String get financeFilterStatus => 'Status';

  @override
  String get financeFilterAll => 'Semua';

  @override
  String get financeFilterManual => 'Manual';

  @override
  String get financeFilterAutomatic => 'Otomatis';

  @override
  String get financeFilterOwner => 'Pemilik';

  @override
  String get financeFilterCashier => 'Kasir';

  @override
  String get financeStatusActive => 'Aktif';

  @override
  String get financeStatusReversed => 'Dibatalkan';

  @override
  String get financeStatusCorrected => 'Dikoreksi';

  @override
  String get financeStatusReversal => 'Jurnal pembalik';

  @override
  String get financeOriginalEntry => 'Transaksi asli';

  @override
  String get financeReplacementEntry => 'Transaksi pengganti';

  @override
  String get financePostedAt => 'Waktu pencatatan';

  @override
  String get financeIncomeHelp =>
      'Gunakan untuk dana yang benar-benar diterima di luar penjualan kasir. Penjualan, pelunasan kasbon, retur dan kredit supplier dicatat di alur asal.';

  @override
  String get financeExpenseHelp =>
      'Catat pengeluaran yang sudah dibayar. Pembelian stok dan biaya yang tercatat otomatis tetap di alur asal.';

  @override
  String get financeDuplicate => 'Nama kategori sudah dipakai.';

  @override
  String get financeManualProceed => 'Lanjutkan';

  @override
  String get financeManualSaved => 'Transaksi tersimpan.';

  @override
  String get financeRecoveryTitle => 'Pemulihan transaksi keuangan';

  @override
  String get financeRecoveryRequired =>
      'Selesaikan atau buang transaksi sebelumnya dari menu pemulihan.';

  @override
  String get financeRecoveryEmpty =>
      'Tidak ada transaksi yang perlu dipulihkan.';

  @override
  String get financeRecoveryPending =>
      'Pengiriman terputus. Coba lagi dengan identitas transaksi yang sama.';

  @override
  String get financeRecoveryFailed =>
      'Percobaan gagal. Coba lagi jika kondisi telah sesuai, atau buang percobaan dan periksa kembali transaksi.';

  @override
  String get financeRecoveryRetry => 'Coba lagi';

  @override
  String get financeRecoveryDiscard => 'Buang percobaan';

  @override
  String get financeRecoveryDiscardHelp =>
      'Buang pengiriman yang belum tercatat ini?';

  @override
  String get financeRecoveryAcknowledge => 'Selesai';

  @override
  String get financeDrawerMetadata => 'Koreksi keterangan transaksi laci';

  @override
  String get financeDrawerMetadataHelp =>
      'Ubah kategori atau catatan. Nominal, akun, waktu dan pecahan sesi tetap sama.';

  @override
  String get financeMetadataHistory => 'Riwayat perubahan keterangan';

  @override
  String get financeManualFilterHelp =>
      'Filter status dan peran pencatat hanya berlaku untuk transaksi manual. Sumber otomatis mengikuti dokumen asal.';

  @override
  String get financeCashierResolution =>
      'Selesaikan pengiriman kasir yang terhambat';

  @override
  String get financeCashierInspect => 'Periksa pengiriman yang terhambat';

  @override
  String get financeCashierResolutionRequired =>
      'Minta Pemilik menyelesaikan pengiriman kasir sebelumnya di pemulihan keuangan.';

  @override
  String get financeCashierResolved => 'Pengiriman kasir selesai ditangani.';

  @override
  String get financeCashierAcknowledgeHelp =>
      'Akui hasil yang sudah tercatat dan pertahankan postingnya.';

  @override
  String get financePayout => 'Pencairan dana';

  @override
  String get financeReconciliation => 'Rekonsiliasi';

  @override
  String get financePayoutPolicy => 'Pengaturan pencairan dan rekonsiliasi';

  @override
  String get financePayoutProvider => 'Penyedia (akun dana belum cair)';

  @override
  String get financePayoutProviders => 'Pengaturan penyedia';

  @override
  String get financePayoutDeclared => 'Nominal bruto dari penyedia';

  @override
  String get financePayoutNet => 'Dana yang benar-benar masuk';

  @override
  String get financePayoutMdr => 'MDR aktual (kosong jika belum diketahui)';

  @override
  String get financePayoutOtherFee =>
      'Biaya lain yang dipotong (kosong jika belum diketahui)';

  @override
  String get financePayoutEvidence => 'Bukti dan penjelasan';

  @override
  String get financePayoutReference => 'Referensi eksternal (opsional)';

  @override
  String get financePayoutDifference => 'Selisih belum dijelaskan';

  @override
  String get financePayoutDuplicateReference =>
      'Pencairan dengan referensi itu sudah tercatat untuk penyedia ini. Periksa riwayatnya.';

  @override
  String get financePayoutDependent =>
      'Koreksi dulu pencairan atau penggunaan kredit penyedia yang bergantung, mulai dari yang terbaru.';

  @override
  String get financePayoutBatch => 'Pencairan beberapa pembayaran';

  @override
  String get financePayoutPartial => 'Pencairan sebagian';

  @override
  String get financePayoutMatching => 'Pencocokan terperinci';

  @override
  String get financePayoutReview => 'Tinjau selisih';

  @override
  String get financePayoutExpectation =>
      'Perkiraan hari sampai cair (opsional)';

  @override
  String get financePayoutDue => 'Melebihi perkiraan Pemilik';

  @override
  String get financePayoutNew => 'Catat pencairan';

  @override
  String get financePayoutRemaining => 'Dana belum cair';

  @override
  String get financePayoutEstimated => 'Perkiraan MDR dari pembayaran asli';

  @override
  String get financePayoutActualHelp =>
      'Isi pencairan yang sudah diterima. Masukkan hanya biaya yang terbukti dipotong dari pencairan ini. Tinjau biaya atau transfer yang sudah tercatat sebelum menyimpan.';

  @override
  String get financePayoutAllocated => 'Pokok yang selesai dari penerimaan ini';

  @override
  String get financePayoutReverse => 'Balik pencatatan pencairan yang keliru';

  @override
  String get financePayoutDisputed => 'Periksa bukti refund atau pembalikan';

  @override
  String get financePayoutReverseHelp =>
      'Ini membalik catatan pembukuan tanpa perpindahan dana di luar aplikasi.';

  @override
  String get financeName_settlement => 'Pencairan dana';

  @override
  String get financeName_settlementReversal => 'Pembalikan pencairan';

  @override
  String get financeReconciliationActual => 'Saldo aktual (diinput Pemilik)';

  @override
  String get financeReconciliationRecorded =>
      'Saldo tercatat pada waktu pengamatan';

  @override
  String get financeReconciliationObservation => 'Catat pengamatan saldo';

  @override
  String get financeReconciliationDrawerCount =>
      'Pilih hasil hitung dari sesi laci yang telah ditutup.';

  @override
  String get financeReconciliationExpected => 'Kas fisik yang diperkirakan';

  @override
  String get financeReconciliationUnknown =>
      'Belum dapat dicocokkan pada waktu ini. Saldo awal belum diketahui.';

  @override
  String get financeReconciliationHelp =>
      'Catat hasil pengamatan. Penyimpanan perbandingan ini tidak membuat posting dana.';

  @override
  String get financeReconciliationSame => 'Saldo cocok';

  @override
  String get financeReconciliationChanged =>
      'Saldo tercatat berubah sejak pengamatan';

  @override
  String get financeReconciliationRecordMovement =>
      'Tinjau atau catat gerakan dana yang sudah terjadi';

  @override
  String get financePayoutDeduction =>
      'Tautkan refund atau biaya refund yang sudah tercatat';

  @override
  String get financePayoutSelectPage =>
      'Pilih penerimaan yang memenuhi syarat di halaman ini';

  @override
  String get financePayoutPostedRefund => 'Potongan refund yang sudah tercatat';

  @override
  String get financePayoutPostedFee => 'Biaya refund yang sudah diakui';

  @override
  String get financeStatementEvidence => 'Bukti mutasi eksternal';

  @override
  String get financeStatementAdd => 'Catat satu baris mutasi';

  @override
  String get financeStatementAmount =>
      'Nominal mutasi (negatif untuk dana keluar)';

  @override
  String get financeStatementUnmatched => 'Belum dicocokkan';

  @override
  String get financeStatementMatched => 'Cocok dengan catatan SkyBee';

  @override
  String get financeStatementPartial => 'Cocok sebagian';

  @override
  String get financeStatementReview => 'Sumber berubah. Tinjau tautan ini.';

  @override
  String get financeStatementReopened => 'Pencocokan dibuka ulang';

  @override
  String get financeStatementMatch => 'Tautkan ke catatan yang sudah ada';

  @override
  String get financeStatementReopen => 'Buka ulang pencocokan';

  @override
  String get financeStatementCandidates =>
      'Catatan kandidat. Konfirmasikan hanya jika ada bukti.';

  @override
  String get financeStatementLinkAmount => 'Nominal yang dicocokkan';

  @override
  String get financeStatementNoJournal =>
      'Pencatatan atau pencocokan bukti mutasi tidak membuat posting dana.';

  @override
  String get financePayoutOpenDifference => 'Selisih masih terbuka';

  @override
  String get financePayoutEntryError => 'Kesalahan pencatatan';

  @override
  String get financePayoutRounding => 'Pembulatan dengan bukti';

  @override
  String get financePayoutOtherReason => 'Alasan lain';

  @override
  String get financePayoutReviewHelp =>
      'Tinjauan mempertahankan selisih sampai Anda menautkan pencairan berikutnya yang sudah menjelaskannya.';

  @override
  String get financePayoutClassification => 'Kategori alasan';

  @override
  String get financePayoutFollowup => 'Pencairan lanjutan yang sudah tercatat';

  @override
  String get financePayoutReviewOnly => 'Catat tinjauan saja';

  @override
  String get financeReconciliationLink =>
      'Tautkan bukti mutasi ke pengamatan ini';

  @override
  String get financePayoutShowSettled => 'Tampilkan penerimaan yang sudah cair';

  @override
  String get financePayoutSettled => 'Sudah cair';

  @override
  String get financePayoutPartialStatus => 'Cair sebagian';

  @override
  String get financePayoutSelectRange =>
      'Pilih penerimaan yang memenuhi syarat dalam rentang tanggal';

  @override
  String get financePayoutSkipped => 'Penerimaan dilewati';

  @override
  String get financePayoutBatchBound =>
      'Pencairan melebihi batas penerimaan. Jangan catat dulu dan simpan bukti mutasi untuk ditinjau.';

  @override
  String get financePayoutPayloadBound =>
      'Pencairan melebihi batas ukuran pengiriman. Jangan catat dulu dan simpan bukti mutasi untuk ditinjau.';

  @override
  String get financeFeeOffsetHistory => 'Riwayat penggunaan kredit penyedia';

  @override
  String get financeFeeOffsetUndo => 'Koreksi penggunaan kredit penyedia';

  @override
  String get financeFeeSettled => 'Biaya selesai';

  @override
  String get financePreviousPage => 'Halaman sebelumnya';

  @override
  String get financePayoutSelected => 'Penerimaan terpilih';

  @override
  String get financePayoutCompletion =>
      'Selesaikan kewajiban pencairan yang sudah tercatat';

  @override
  String get financePayoutDestination => 'Akun penerima pencairan aktual';

  @override
  String get financePayoutUnsupported => 'Bruto eksternal belum didukung';

  @override
  String get financePayoutPrior => 'Tinjau catatan keuangan yang sudah ada';

  @override
  String get financePayoutPriorHelp =>
      'Jika salah satu catatan memuat gerakan yang sama, buka dan koreksi catatan tersebut sebelum melanjutkan. Lanjutkan hanya jika gerakannya berbeda.';

  @override
  String get financePayoutPriorMatched =>
      'Referensi ini sudah dicocokkan ke suatu posting. Tinjau pencocokan dan koreksi catatan asal sebelum melanjutkan.';

  @override
  String get financePayoutFeeRecoverable =>
      'Biaya penyedia yang perlu dipulihkan';

  @override
  String get financePayoutFeeDue => 'Biaya penyedia yang belum dilunasi';

  @override
  String get financePayoutEstimatedShare =>
      'Perkiraan MDR untuk bagian yang dipilih';

  @override
  String get financePayoutEstimatePartial => 'Cakupan perkiraan belum lengkap';

  @override
  String get financePayoutEstimateDifference =>
      'MDR aktual dikurangi perkiraan';

  @override
  String get financePayoutFeeOffset =>
      'Gunakan kredit penyedia yang telah dikonfirmasi';

  @override
  String get clear => 'Bersihkan';

  @override
  String get edit => 'Ubah';

  @override
  String get remove => 'Hapus';

  @override
  String get quantity => 'Jumlah';

  @override
  String get reportCurrencyMismatch =>
      'Mata uang pada data laporan berbeda. Periksa data yang termasuk dalam periode ini.';

  @override
  String get operationPreparingReport => 'Menyiapkan laporan…';

  @override
  String get operationWritingReport =>
      'Menulis dan memverifikasi file laporan…';

  @override
  String get operationWorkingOnReceipt => 'Memproses dokumen penerimaan…';

  @override
  String get operationWorkingOnStocktake => 'Memproses opname…';

  @override
  String get m59PreparingReview => 'Menyiapkan baris untuk diperiksa…';

  @override
  String get m59PreparingFile => 'Menyiapkan file katalog…';

  @override
  String get m59VerifyingFile => 'Menulis dan memverifikasi file katalog…';

  @override
  String get m59BackingUpChanges => 'Membuat backup sebelum memperbarui data…';

  @override
  String get m59WaitingToSave => 'Menunggu penyimpanan kelompok berikutnya…';

  @override
  String get m59ValidatingGroup =>
      'Memeriksa kelompok berikutnya dengan data terkini…';

  @override
  String get m59SavingGroup => 'Menyimpan baris yang disetujui…';

  @override
  String get m59PreviouslyStored => 'Sudah tersimpan di halaman ini';

  @override
  String get m59SkippedFromPosting =>
      'Baris dilewati pada kelompok yang masih diperiksa';

  @override
  String get m59StoredOnPage => 'Baru tersimpan / disetujui di halaman ini';

  @override
  String get m59FailedOnPage => 'Baris dengan kegagalan tulis yang diketahui';

  @override
  String get m59PendingOnPage => 'Baris disetujui yang masih tertunda';

  @override
  String get m59PostingInterrupted =>
      'Periksa kembali halaman ini sebelum melanjutkan. Kelompok yang sudah disimpan tetap tersimpan.';

  @override
  String get payrollTitle => 'Penggajian';

  @override
  String get payrollSettings => 'Pengaturan penggajian';

  @override
  String get payrollSettingsHelp =>
      'Aktifkan Manajemen Karyawan sebelum mengaktifkan penggajian. Selesaikan draf, pembayaran, dan kasbon sebelum menonaktifkan fitur.';

  @override
  String get payrollInvalid =>
      'Periksa tanggal, nominal, dan dasar penggajian.';

  @override
  String get payrollDisabled => 'Penggajian belum aktif.';

  @override
  String get payrollChanged =>
      'Data atau sesi berubah. Muat dan tinjau kembali sebelum melanjutkan.';

  @override
  String get payrollUnresolved =>
      'Selesaikan draf, pembayaran dan kasbon sebelum menonaktifkan penggajian.';

  @override
  String get payrollRateMissing =>
      'Ada tanggal kerja yang belum mempunyai tarif.';

  @override
  String get payrollAttendanceDisabled =>
      'Aktifkan absensi atau gunakan periode dengan sumber manual.';

  @override
  String get payrollAttendanceReview =>
      'Tinjau sesi absensi atau catat pengganti manual dengan alasan.';

  @override
  String get payrollSourceMissing =>
      'Lengkapi dasar jumlah atau prorata untuk bagian periode ini.';

  @override
  String get payrollCommissionMissing =>
      'Catat komisi yang disetujui untuk skema komisi.';

  @override
  String get payrollOvertimeReview =>
      'Lembur memerlukan persetujuan yang sah dan sumber yang dapat diverifikasi.';

  @override
  String get payrollAdvanceExceeded => 'Angsuran melebihi sisa kasbon.';

  @override
  String get payrollNegative =>
      'Total pengurangan melebihi penghasilan. Tinjau perhitungannya.';

  @override
  String get payrollReviewRequired =>
      'Tinjau data penggajian dan selesaikan periode sebelum mengesahkan.';

  @override
  String get payrollOverlap =>
      'Periode kerja atau sumber sudah digunakan pada penggajian lain.';

  @override
  String get payrollPaymentExceeded =>
      'Nominal pembayaran harus positif dan tidak boleh melebihi sisa gaji.';

  @override
  String get backupPayrollInvalid =>
      'Riwayat penggajian dalam arsip tidak konsisten.';

  @override
  String get payrollBase => 'Gaji pokok';

  @override
  String get payrollOvertime => 'Lembur';

  @override
  String get payrollPremium => 'Premi lembur';

  @override
  String get payrollAdvance => 'Kasbon Karyawan';

  @override
  String get payrollRates => 'Riwayat tarif';

  @override
  String get payrollComponents => 'Komponen gaji';

  @override
  String get payrollSlip => 'Slip gaji';

  @override
  String get payrollPeriod => 'Periode penggajian';

  @override
  String get payrollNewPeriod => 'Buat periode';

  @override
  String get payrollFrequency => 'Frekuensi';

  @override
  String get payrollSource => 'Sumber';

  @override
  String get payrollBasis => 'Dasar hitung';

  @override
  String get payrollAmount => 'Nominal';

  @override
  String get payrollInstallment => 'Rencana angsuran';

  @override
  String get payrollAllocated => 'Dialokasikan lewat gaji';

  @override
  String get payrollBalance => 'Sisa';

  @override
  String get payrollGross => 'Penghasilan bruto';

  @override
  String get payrollDeductions => 'Pengurangan';

  @override
  String get payrollNet => 'Gaji bersih';

  @override
  String get payrollPaid => 'Dibayar';

  @override
  String get payrollPayment => 'Catat pembayaran';

  @override
  String get payrollIssuedOn => 'Diterbitkan pada';

  @override
  String get payrollCurrency => 'Mata uang';

  @override
  String get payrollDate => 'Tanggal';

  @override
  String get payrollAdvanceType => 'Jenis pencairan';

  @override
  String get payrollReason => 'Alasan atau sumber';

  @override
  String get payrollReference => 'Referensi opsional';

  @override
  String get payrollMethod => 'Metode';

  @override
  String get payrollEmployment => 'Masa kerja';

  @override
  String get payrollProration => 'Aturan prorata';

  @override
  String get payrollAgreedDays => 'Penyebut hari kerja yang disepakati';

  @override
  String get payrollLineType => 'Jenis komponen';

  @override
  String get payrollRateOrBps => 'Nominal dalam mata uang toko atau persentase';

  @override
  String get payrollRecurring => 'Rutin';

  @override
  String get payrollOneTime => 'Satu kali';

  @override
  String get payrollEmpty => 'Belum ada catatan.';

  @override
  String get payrollFilterEmployee => 'Filter karyawan';

  @override
  String get payrollClearEmployee => 'Hapus filter karyawan';

  @override
  String get payrollNewDraft => 'Buat draf';

  @override
  String get payrollBatchResult => 'Hasil pembuatan draf';

  @override
  String get payrollDraftSaved => 'Draf tersimpan';

  @override
  String get payrollReview => 'Tinjau dan ubah sumber';

  @override
  String get payrollRecalculate => 'Hitung ulang';

  @override
  String get payrollFinalize => 'Sahkan gaji';

  @override
  String get payrollCancelDraft => 'Batalkan draf';

  @override
  String get payrollReverse => 'Balik catatan';

  @override
  String get payrollAdjust => 'Catat penyesuaian';

  @override
  String get payrollPrevious => 'Lihat versi sebelumnya';

  @override
  String get payrollOperational =>
      'Pencatatan pembayaran penggajian. Jurnal keuangan belum terintegrasi.';

  @override
  String get payrollManualDay => 'Jumlah kerja manual';

  @override
  String get payrollDayUnits => 'Hari kerja';

  @override
  String get payrollWorkMinutes => 'Menit kerja bersih';

  @override
  String get payrollMonthlyOverride => 'Prorata manual bulanan';

  @override
  String get payrollSalesBasis =>
      'Dasar penjualan yang telah diverifikasi Pemilik';

  @override
  String get payrollOvertimeRate => 'Tarif per jam lembur atau premi';

  @override
  String get payrollRemoveInput => 'Keluarkan sumber dari draf';

  @override
  String get payrollEvent_payment => 'Pembayaran';

  @override
  String get payrollEvent_paymentReversal => 'Pembalikan pembayaran';

  @override
  String get payrollLine_income => 'Penghasilan';

  @override
  String get payrollLine_deduction => 'Pengurangan';

  @override
  String get payrollState_draft => 'DRAF';

  @override
  String get payrollState_finalized => 'Disahkan';

  @override
  String get payrollState_adjusted => 'Disesuaikan';

  @override
  String get payrollState_cancelled => 'Dibatalkan';

  @override
  String get payrollState_reversed => 'Dibalik';

  @override
  String get payrollState_unpaid => 'Belum dibayar';

  @override
  String get payrollState_partial => 'Dibayar sebagian';

  @override
  String get payrollState_paid => 'Lunas';

  @override
  String get payrollState_overpaid => 'Lebih bayar';

  @override
  String get payrollOption_monthly => 'Bulanan';

  @override
  String get payrollOption_daily => 'Harian';

  @override
  String get payrollOption_hourly => 'Per jam';

  @override
  String get payrollOption_shift => 'Per shift';

  @override
  String get payrollOption_commission => 'Komisi tanpa gaji pokok';

  @override
  String get payrollOption_weekly => 'Mingguan';

  @override
  String get payrollOption_fortnightly => 'Dua mingguan';

  @override
  String get payrollOption_custom => 'Tanggal khusus';

  @override
  String get payrollOption_manual => 'Manual';

  @override
  String get payrollOption_attendance => 'Absensi';

  @override
  String get payrollOption_review => 'Tinjau jika periode tidak penuh';

  @override
  String get payrollOption_calendar => 'Hari kalender';

  @override
  String get payrollOption_agreedDays => 'Hari kerja yang disepakati';

  @override
  String get payrollOption_income => 'Penghasilan';

  @override
  String get payrollOption_deduction => 'Pengurangan';

  @override
  String get payrollOption_fixed => 'Nominal tetap';

  @override
  String get payrollOption_days => 'Per hari';

  @override
  String get payrollOption_hours => 'Per jam';

  @override
  String get payrollOption_shifts => 'Per shift';

  @override
  String get payrollOption_basePercent => 'Persen dari gaji pokok';

  @override
  String get payrollOption_salesPercent => 'Persen dari dasar penjualan';

  @override
  String get payrollOption_cash => 'Tunai';

  @override
  String get payrollOption_transfer => 'Transfer';

  @override
  String get payrollOption_other => 'Lainnya';

  @override
  String get payrollOption_advance => 'Kasbon';

  @override
  String get payrollOption_salaryAdvance => 'Gaji muka terpisah';

  @override
  String get payrollPaidLeave =>
      'Bayar bagian hari cuti tahunan yang disetujui dan berbayar';

  @override
  String get payrollComponentEffectiveReview =>
      'Pilih revisi komponen yang berlaku untuk periode ini.';

  @override
  String get payrollConfirmUnitsReview =>
      'Konfirmasi bahwa seluruh jumlah kerja yang relevan sudah dicatat sebelum pengesahan.';

  @override
  String get payrollConfirmUnits =>
      'Konfirmasi jumlah kerja, termasuk nol yang disengaja';

  @override
  String get payrollHistorical => 'Revisi historis';

  @override
  String get payrollLatestRevision => 'Buka slip gaji terkini';

  @override
  String get payrollCorrectAdvance => 'Koreksi potongan kasbon';

  @override
  String get payrollIncludeAttendance => 'Sertakan ringkasan absensi';

  @override
  String get payrollLegacyTerms => 'Ketentuan lama tanpa tanggal efektif';

  @override
  String get payrollEffectiveDay => 'Tanggal efektif';

  @override
  String get payrollComponentHistory => 'Riwayat revisi komponen';

  @override
  String get payrollFinanceTitle => 'Integrasi Keuangan penggajian';

  @override
  String get payrollFinanceSetupRequired =>
      'Aktifkan integrasi penggajian dan konfirmasi pembukaan Keuangan terlebih dahulu.';

  @override
  String get payrollFinanceMappingRequired =>
      'Tinjau klasifikasi sebelum membukukan penggajian.';

  @override
  String get payrollFinanceDateReview =>
      'Tanggal sebelum cutover atau berada pada periode yang sudah ditutup atau disahkan. Tinjau tanggal pembukuan.';

  @override
  String get payrollFinanceFundsRequired =>
      'Pilih akun dana aktif dengan saldo terverifikasi yang mencukupi.';

  @override
  String get payrollFinanceLegacyReview =>
      'Tinjau transaksi lama terhadap posisi awal sebelum membaliknya.';

  @override
  String get payrollFinancePosted => 'Pembukuan Keuangan aktif.';

  @override
  String get payrollFinanceFunds => 'Sumber dana aktual';

  @override
  String get payrollFinanceOccurred =>
      'Konfirmasi perpindahan dana sudah terjadi';

  @override
  String get payrollFinanceActualPayment =>
      'Catat pembayaran yang sudah dilakukan.';

  @override
  String get payrollFinanceActualReturn =>
      'Catat dana yang benar-benar dikembalikan ke sumber semula.';

  @override
  String get payrollFinanceDrawerPieces => 'Hitung pecahan uang yang berpindah';

  @override
  String get payrollFinanceCutover => 'Tinjau dan mulai pembukuan penggajian';

  @override
  String get payrollFinanceOpeningConfirmed => 'Konfirmasi posisi awal ini';

  @override
  String get payrollFinanceOpeningHelp =>
      'Tinjau kewajiban dan kasbon tersisa. Pembayaran dan beban lama tetap pada catatan asal.';

  @override
  String get payrollFinancePriorExpenses =>
      'Catatan pengeluaran lama yang perlu ditinjau';

  @override
  String get payrollFinanceClassification => 'Klasifikasi pembukuan';

  @override
  String get payrollOption_labor => 'Beban tenaga kerja';

  @override
  String get payrollOption_expenseOffset => 'Pengurangan beban tenaga kerja';

  @override
  String get payrollOption_otherPayable => 'Kewajiban terpisah';

  @override
  String get employeeAnalyticsTitle => 'Analitik Karyawan';

  @override
  String get employeeAnalyticsDisabled => 'Analitik Karyawan tidak aktif.';

  @override
  String get employeeAnalyticsEmployees => 'Karyawan dengan gaji disahkan';

  @override
  String get employeeAnalyticsDraftNet => 'Estimasi gaji bersih dari draf';

  @override
  String get employeeAnalyticsLabor =>
      'Beban tenaga kerja terposting · tanggal pengakuan';

  @override
  String get employeeAnalyticsPreviousLabor =>
      'Beban tenaga kerja terposting · periode sebelumnya dengan durasi sama';

  @override
  String get employeeAnalyticsLaborSales =>
      'Rasio biaya tenaga kerja terhadap omzet usaha';

  @override
  String get employeeAnalyticsLaborGross =>
      'Rasio biaya tenaga kerja terhadap laba kotor usaha';

  @override
  String get employeeAnalyticsLate => 'Sesi kehadiran terlambat';

  @override
  String get employeeAnalyticsEarly => 'Sesi pulang awal';

  @override
  String get employeeAnalyticsActive => 'Karyawan aktif · tanggal akhir';

  @override
  String get employeeAnalyticsLaborHour =>
      'Beban tenaga kerja terposting per jam kerja tercatat';

  @override
  String get employeeAnalyticsAverageLate =>
      'Rata-rata menit terlambat di luar toleransi';

  @override
  String get employeeAnalyticsOvertimePending =>
      'Pengajuan lembur menunggu persetujuan';

  @override
  String get employeeAnalyticsLaborTab => 'Biaya tenaga kerja';

  @override
  String get financeSeed_payrollLabor => 'Biaya tenaga kerja penggajian';

  @override
  String get employeeAnalyticsAttendanceTab => 'Kehadiran';

  @override
  String get employeeAnalyticsPaymentsTab => 'Pembayaran';

  @override
  String get employeeAnalyticsActualPaid => 'Pembayaran aktual · tanggal bayar';

  @override
  String get employeeAnalyticsOvertime => 'Menit lembur disetujui';

  @override
  String get employeeAnalyticsCoverage =>
      'Gaji mengikuti periode kerja. Pembayaran dan beban memakai tanggal masing-masing. Saldo dihitung hingga tanggal akhir.';

  @override
  String get businessReportMetric_payrollPayable => 'Utang gaji';

  @override
  String get businessReportMetric_employeeAdvanceReceivable =>
      'Piutang kasbon karyawan';

  @override
  String get businessReportMetric_payrollOverpaid =>
      'Kelebihan pembayaran gaji';

  @override
  String get businessReportMetric_payrollOtherPayable =>
      'Kewajiban penggajian lain';

  @override
  String get financeName_payrollOpening => 'Posisi awal penggajian';

  @override
  String get financeName_payrollAccrual => 'Pengakuan gaji';

  @override
  String get financeName_payrollAdjustment => 'Koreksi gaji';

  @override
  String get financeName_payrollVoid => 'Pembalikan gaji';

  @override
  String get financeName_payrollPayment => 'Pembayaran gaji';

  @override
  String get financeName_payrollPaymentReversal => 'Pembalikan pembayaran gaji';

  @override
  String get financeName_payrollAdvance => 'Pencairan kasbon karyawan';

  @override
  String get payrollFinancePayBatch => 'Catat pembayaran kolektif';

  @override
  String get payrollFinancePayBatchHelp =>
      'Pilih pembayaran yang benar-benar sudah dilakukan. Setiap pembayaran disimpan tersendiri.';

  @override
  String get payrollFinanceNoPayable =>
      'Tidak ada slip yang tersedia untuk pembayaran kolektif baru.';

  @override
  String get payrollFinanceSelectAmounts => 'Isi nominal yang sudah dibayar';

  @override
  String get payrollFinanceSelectAll =>
      'Isi semua sisa kewajiban untuk ditinjau';

  @override
  String get payrollFinanceBatchRetry =>
      'Coba lagi pembayaran yang belum tercatat';

  @override
  String get payrollFinanceBatchCancel =>
      'Tutup batch untuk pembayaran yang belum tercatat';

  @override
  String get payrollFinanceBatchCancelled =>
      'Pembayaran yang belum tercatat dikeluarkan dari batch.';

  @override
  String get payrollFinanceOpeningPositions => 'Saldo awal untuk ditinjau';

  @override
  String get payrollFinanceRecognizeToday => 'Akui kewajiban hari ini';

  @override
  String get payrollFinancePayBatchNew => 'Kelompok pembayaran baru';

  @override
  String get payrollFinancePaymentRecorded => 'Pembayaran tercatat';

  @override
  String get payrollFinancePeriodEnd => 'Akhir periode kerja';

  @override
  String get employeeAnalyticsAttendanceRate =>
      'Kehadiran pada hari terjadwal yang bisa dinilai';

  @override
  String get employeeAnalyticsAverage =>
      'Rata-rata bruto disahkan per karyawan';

  @override
  String get employeeAnalyticsIncomplete => 'Sesi absensi belum lengkap';

  @override
  String get employeeAnalyticsConflicts => 'Anomali absensi';

  @override
  String get payrollFinanceReconcile => 'Tautkan pengeluaran lama';

  @override
  String get payrollFinanceReleaseLink => 'Lepas tautan rekonsiliasi';

  @override
  String get payrollFinanceNoLegacyExpenses =>
      'Tidak ada catatan pengeluaran yang memenuhi syarat.';

  @override
  String get payrollFinanceReconcileHelp =>
      'Cocokkan sumber dengan bukti Anda. Tautan historis ini tidak mencatat pembayaran atau beban baru.';

  @override
  String get payrollFinanceExpenseSearch =>
      'Cari catatan, kategori, atau referensi pengeluaran';

  @override
  String get payrollFinanceExpenseEligible =>
      'Pengeluaran historis yang memenuhi syarat';

  @override
  String get payrollFinanceExpensePrevious => 'Halaman sebelumnya';

  @override
  String get payrollFinanceLinkActive => 'Tautan aktif';

  @override
  String get payrollFinanceLinkReleased => 'Tautan dilepas';

  @override
  String get employeeAnalyticsLaborEmployees =>
      'Karyawan dengan beban tenaga kerja terposting · tanggal pengakuan';

  @override
  String get employeeAnalyticsPostedAverage =>
      'Rata-rata beban tenaga kerja terposting per karyawan · tanggal pengakuan';

  @override
  String get employeeAnalyticsLaborHourCoverage =>
      'Menit kerja yang cocok dengan beban tenaga kerja terposting';

  @override
  String get employeeAnalyticsLaborHourUnknown =>
      'Periode kerja harus cocok dan jam kerja harus terverifikasi untuk seluruh biaya yang dipilih.';

  @override
  String get employeeAnalyticsScheduledMinutes =>
      'Durasi jadwal pada hari yang dapat dinilai (menit)';

  @override
  String get employeeAnalyticsUnassessed =>
      'Hari dengan bukti absensi atau jadwal yang belum dinilai';

  @override
  String get employeeAnalyticsNarrowCalendar =>
      'Pilih periode yang lebih singkat atau satu karyawan untuk menilai jadwal.';

  @override
  String get employeeAnalyticsNoCalendar =>
      'Tidak ada jadwal yang dapat dinilai untuk pilihan ini.';

  @override
  String get employeeAnalyticsPayrollReport => 'Rekap penggajian karyawan';

  @override
  String get employeeAnalyticsAttendanceReport => 'Rekap kehadiran';

  @override
  String get employeeAnalyticsReconciliationReport =>
      'Rekap rekonsiliasi penggajian';

  @override
  String get employeeAnalyticsReportType => 'Laporan untuk diekspor';

  @override
  String get employeeAnalyticsDetails => 'Lihat rincian';

  @override
  String get employeeAnalyticsNoDetails =>
      'Tidak ada rincian untuk periode dan filter yang dipilih.';

  @override
  String get employeeAnalyticsPaidAsOf =>
      'Pembayaran aktual slip ini · hingga tanggal akhir';

  @override
  String get employeeAnalyticsAdvanceDisbursed => 'Pencairan kasbon karyawan';

  @override
  String get employeeAnalyticsAllocationReversal => 'Pembalikan alokasi kasbon';

  @override
  String get employeeAnalyticsAllocationCorrection => 'Koreksi alokasi kasbon';

  @override
  String get employeeAnalyticsAdvanceScope =>
      'Pencairan dan alokasi gaji mengikuti mutasi yang tercatat. Pengembalian tunai langsung di luar payroll belum tersedia.';

  @override
  String get employeeAnalyticsNarrowReport =>
      'Persempit tanggal atau pilih karyawan untuk melihat seluruh kelompok komponen.';

  @override
  String get employeeAnalyticsComponents => 'Komponen penggajian';

  @override
  String get employeeAnalyticsLaborByJob =>
      'Beban tenaga kerja terposting per jabatan historis';

  @override
  String get employeeAnalyticsLaborByEmployee =>
      'Beban tenaga kerja terposting per karyawan dan jabatan historis';

  @override
  String get payrollFinanceReimbursementReview =>
      'Biarkan penggantian biaya usaha pada Perlu ditinjau. Pengeluaran lama yang sudah dibayar dapat ditautkan dengan bukti. Penggantian baru dan kewajiban usaha memerlukan sumber Keuangan yang terverifikasi.';

  @override
  String get productPhotoTake => 'Ambil foto produk';

  @override
  String get productPhotos => 'Foto produk';

  @override
  String get productPhoto => 'Foto produk';

  @override
  String get productPhotosDescription =>
      'Tampilkan foto di Kasir dan Gudang. Menonaktifkan pilihan ini tetap menyimpan foto.';

  @override
  String get productPhotoCaptureHelp =>
      'Arahkan kamera ke produk, lalu ketuk pratinjau untuk memfokuskan.';

  @override
  String get productPhotoTorch => 'Lampu kamera';

  @override
  String get productPhotoUse => 'Gunakan foto';

  @override
  String get productPhotoChoose => 'Pilih foto';

  @override
  String get productPhotoRemove => 'Hapus foto';

  @override
  String get productPhotoImportFailed =>
      'Foto tidak dapat dibaca. Pilih JPEG atau PNG hingga 10 MB dan 12 megapiksel.';

  @override
  String get productPhotoSaveFailed =>
      'Foto tidak dapat disimpan. Periksa ruang penyimpanan, lalu coba lagi.';

  @override
  String get productPhotoArchiveIncluded => 'Foto produk disertakan.';

  @override
  String get productPhotoArchiveExcluded =>
      'Cadangan ini hanya berisi data usaha.';

  @override
  String get productPhotoBackupInclude => 'Sertakan foto produk';

  @override
  String get productPhotoBackupManual =>
      'Berlaku untuk cadangan lokal dan Drive manual. Cadangan terjadwal hanya menyimpan data usaha.';

  @override
  String get productPhotoBackupSpace =>
      'Kosongkan ruang penyimpanan, lalu coba lagi pencadangan atau pemulihan foto.';

  @override
  String get productPhotoBackupFailed =>
      'Sebagian foto produk gagal dicadangkan. Periksa foto yang hilang atau rusak, lalu coba lagi.';

  @override
  String get m574Handling => 'Penanganan Kedaluwarsa';

  @override
  String get m574Tracking => 'Pendataan tanggal kedaluwarsa';

  @override
  String get m574TrackingHelp =>
      'Catat tanggal, pantau, dan tangani barang kedaluwarsa.';

  @override
  String get m574TrackingDisabled =>
      'Aktifkan pendataan tanggal kedaluwarsa di Fitur katalog untuk memakai tindakan ini.';

  @override
  String get m574KeepDates =>
      'Tanggal yang sudah tercatat tetap tersimpan. Stok kedaluwarsa tetap tidak layak dijual. Gunakan Pengeluaran stok di Detail barang untuk menangani batch tersebut.';

  @override
  String get m574DatedDraft =>
      'Draft ini menyimpan tanggal yang sudah tercatat. Aktifkan kembali pendataan tanggal untuk mempostingnya dengan tanggal tersebut, atau tinjau dan hapus baris terkait secara sengaja.';

  @override
  String get m574ExpiryReminders => 'Notifikasi kedaluwarsa';

  @override
  String get m574ReminderHelp =>
      'Mengikuti pengaturan notifikasi toko dan izin perangkat.';

  @override
  String get m574Expired => 'Kedaluwarsa';

  @override
  String get m574Upcoming => 'Mendekati kedaluwarsa';

  @override
  String get m574History => 'Riwayat';

  @override
  String get m574Search => 'Nama, kode, atau barcode barang';

  @override
  String get m574Batches => 'Jumlah batch';

  @override
  String get m574EstimatedValue => 'Estimasi nilai persediaan';

  @override
  String get m574KnownSubtotal => 'Subtotal modal diketahui';

  @override
  String get m574UnknownValue => 'Ada nilai modal yang belum diketahui.';

  @override
  String get m574SelectPage => 'Pilih semua batch yang tersedia di halaman ini';

  @override
  String get m574Selected => 'Batch terpilih';

  @override
  String get m574ClearSelection => 'Hapus pilihan';

  @override
  String get m574NoExpired =>
      'Tidak ada stok atau tanggal referensi yang kedaluwarsa.';

  @override
  String get m574NoUpcoming =>
      'Tidak ada stok atau tanggal referensi yang mendekati kedaluwarsa dalam rentang ini.';

  @override
  String get m574NoResults => 'Tidak ada barang yang cocok dengan pencarian.';

  @override
  String get m574NoHistory => 'Belum ada pengeluaran karena kedaluwarsa.';

  @override
  String get m574PreviousPage => 'Halaman sebelumnya';

  @override
  String get m574DaysRemaining => 'hari lagi';

  @override
  String get m574ProductDetail => 'Detail barang';

  @override
  String get m574Batch => 'Batch';

  @override
  String get m574Remaining => 'Sisa stok fisik';

  @override
  String get m574ReferenceOnly =>
      'Tanggal referensi untuk barang tanpa pelacakan stok';

  @override
  String get m574Reserved => 'Dicadangkan untuk retur supplier';

  @override
  String get m574Review => 'Tinjau pengeluaran stok';

  @override
  String get m574NoCash =>
      'Tindakan ini mengurangi persediaan. Kas dan pengembalian dana ditangani secara terpisah.';

  @override
  String get m574RemovalQuantity => 'Jumlah keluar';

  @override
  String get m574Available => 'Tersedia untuk dikeluarkan';

  @override
  String get m574QuantityInvalid =>
      'Masukkan jumlah positif hingga batas stok yang tersedia.';

  @override
  String get m574AllAvailable => 'Gunakan semua yang tersedia';

  @override
  String get m574UpdatePreview => 'Perbarui pratinjau';

  @override
  String get m574EstimatedReduction => 'Estimasi penurunan nilai persediaan';

  @override
  String get m574DefaultReason =>
      'Barang kedaluwarsa dikeluarkan dari persediaan';

  @override
  String get m574RemovalReason =>
      'Masukkan alasan sepanjang 1 sampai 300 karakter.';

  @override
  String get m574PhysicalConfirmation =>
      'Barang tersebut telah dikeluarkan dari persediaan fisik.';

  @override
  String get m574ConfirmRemoval => 'Konfirmasi pengeluaran';

  @override
  String get m574RemoveStock => 'Keluarkan stok';

  @override
  String get m574StockRemoval => 'Pengeluaran stok';

  @override
  String get m574RemovalSaved => 'Pengeluaran stok tercatat.';

  @override
  String get m574BatchNotExpired => 'Batch yang dipilih belum kedaluwarsa.';

  @override
  String get m574InvalidSelection =>
      'Pilih batch yang tersedia pada halaman ini.';

  @override
  String get m574HistoryUnavailable =>
      'Catatan pengeluaran stok tidak tersedia.';

  @override
  String get m574Owner => 'Pemilik';

  @override
  String get m574Warehouse => 'Petugas Gudang';

  @override
  String get m574Saved => 'Pengaturan tersimpan.';

  @override
  String get m574WarningWindow => 'Jendela peringatan (hari kalender)';

  @override
  String get m574RemovalReasonLabel => 'Alasan pengeluaran';

  @override
  String get m574LowStockHelp =>
      'Peringatan stok mengikuti batas minimum setiap barang.';
}
