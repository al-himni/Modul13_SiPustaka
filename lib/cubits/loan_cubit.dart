import 'package:flutter_bloc/flutter_bloc.dart';

import '../services/api_service.dart';
import '../services/local_database.dart';
import '../models/loan.dart';
import 'loan_state.dart';

class LoanCubit extends Cubit<LoanState> {
  final ApiService apiService;

  LoanCubit(this.apiService) : super(LoanInitial());

  // ==========================================
  // GET ALL LOANS
  // ==========================================

  Future<void> fetchLoans() async {
    final cached=await LocalDatabase.instance.getLoans();
    if(cached.isNotEmpty) emit(LoanLoaded(cached.map(Loan.fromMap).toList())); else emit(LoanLoading());

    try {
      final loans = await apiService.getLoans();
      emit(LoanLoaded(loans));
    } on ApiException catch (e) {
      if(cached.isEmpty) emit(LoanError(e.message));
    } catch (e) {
      emit(LoanError('Gagal mengambil daftar peminjaman.'));
    }
  }

  // ==========================================
  // GET LOAN DETAIL
  // ==========================================

  Future<void> fetchLoanDetail(int id) async {
    emit(LoanLoading());

    try {
      final loan = await apiService.getLoanDetail(id);
      emit(LoanDetailLoaded(loan));
    } on ApiException catch (e) {
      emit(LoanError(e.message));
    } catch (e) {
      emit(LoanError('Gagal mengambil detail peminjaman.'));
    }
  }

  // ==========================================
  // CREATE LOAN
  // ==========================================

  Future<void> createLoan({
    required int bookId,
    required String tanggalPinjam,
    String? tanggalKembali,
    String status = 'Dipinjam',
  }) async {
    emit(LoanLoading());

    try {
      await apiService.createLoan(
        bookId: bookId,
        tanggalPinjam: tanggalPinjam,
        tanggalKembali: tanggalKembali,
        status: status,
      );

      emit(LoanOperationSuccess('Peminjaman buku berhasil dibuat.'));

      await fetchLoans();
    } on ApiException catch (e) {
      emit(LoanError(e.message));
    } catch (e) {
      emit(LoanError('Gagal membuat peminjaman.'));
    }
  }

  // ==========================================
  // UPDATE LOAN
  // ==========================================

  Future<void> updateLoan({
    required int id,
    String? tanggalPinjam,
    String? tanggalKembali,
    String? status,
  }) async {
    emit(LoanLoading());

    try {
      await apiService.updateLoan(
        id: id,
        tanggalPinjam: tanggalPinjam,
        tanggalKembali: tanggalKembali,
        status: status,
      );

      emit(LoanOperationSuccess('Peminjaman berhasil diperbarui.'));

      await fetchLoans();
    } on ApiException catch (e) {
      emit(LoanError(e.message));
    } catch (e) {
      emit(LoanError('Gagal memperbarui peminjaman.'));
    }
  }

  // ==========================================
  // DELETE LOAN
  // ==========================================

  Future<void> deleteLoan(int id) async {
    emit(LoanLoading());

    try {
      await apiService.deleteLoan(id);

      emit(LoanOperationSuccess('Peminjaman berhasil dihapus.'));

      await fetchLoans();
    } on ApiException catch (e) {
      emit(LoanError(e.message));
    } catch (e) {
      emit(LoanError('Gagal menghapus peminjaman.'));
    }
  }
}
