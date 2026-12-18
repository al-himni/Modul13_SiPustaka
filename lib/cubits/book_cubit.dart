import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:file_picker/file_picker.dart';

import '../services/api_service.dart';
import '../services/local_database.dart';
import '../models/book.dart';
import 'book_state.dart';

class BookCubit extends Cubit<BookState> {
  final ApiService apiService;

  BookCubit(this.apiService) : super(BookInitial());

  // ==========================================
  // GET ALL BOOKS
  // ==========================================

  Future<void> fetchBooks() async {
    final cached=await LocalDatabase.instance.getBooks();
    if(cached.isNotEmpty) emit(BookLoaded(cached.map(Book.fromMap).toList())); else emit(BookLoading());
    try {
      final books = await apiService.getBooks();
      emit(BookLoaded(books));
    } on ApiException catch (e) {
      print('API ERROR: ${e.message}');
      print('STATUS CODE: ${e.statusCode}');
      if(cached.isEmpty) emit(BookError(e.message));
    } catch (e, stackTrace) {
      print('UNKNOWN ERROR: $e');
      print(stackTrace);
      if(cached.isEmpty) emit(BookError('Gagal mengambil daftar buku: $e'));
    }
  }

  // ==========================================
  // GET BOOK DETAIL
  // ==========================================

  Future<void> fetchBookDetail(int id) async {
    emit(BookLoading());

    try {
      final book = await apiService.getBookDetail(id);
      emit(BookDetailLoaded(book));
    } on ApiException catch (e) {
      emit(BookError(e.message));
    } catch (e) {
      emit(BookError('Gagal mengambil detail buku.'));
    }
  }

  // ==========================================
  // CREATE BOOK
  // ==========================================

  Future<void> createBook({
    required String judul,
    required String penulis,
    required String penerbit,
    required int tahunTerbit,
    required int stok,
    PlatformFile? cover,
  }) async {
    emit(BookLoading());

    try {
      await apiService.createBook(
        judul: judul,
        penulis: penulis,
        penerbit: penerbit,
        tahunTerbit: tahunTerbit,
        stok: stok,
        cover: cover,
      );

      emit(BookOperationSuccess('Buku berhasil ditambahkan.'));
      await fetchBooks();
    } on ApiException catch (e) {
      emit(BookError(e.message));
    } catch (e) {
      emit(BookError('Gagal menambahkan buku.'));
    }
  }

  // ==========================================
  // UPDATE BOOK
  // ==========================================

  Future<void> updateBook({
    required int id,
    String? judul,
    String? penulis,
    String? penerbit,
    int? tahunTerbit,
    int? stok,
    PlatformFile? cover,
  }) async {
    emit(BookLoading());

    try {
      await apiService.updateBook(
        id: id,
        judul: judul,
        penulis: penulis,
        penerbit: penerbit,
        tahunTerbit: tahunTerbit,
        stok: stok,
        cover: cover,
      );

      emit(BookOperationSuccess('Buku berhasil diperbarui.'));
      await fetchBooks();
    } on ApiException catch (e) {
      emit(BookError(e.message));
    } catch (e) {
      emit(BookError('Gagal memperbarui buku.'));
    }
  }

  // ==========================================
  // DELETE BOOK
  // ==========================================

  Future<void> deleteBook(int id) async {
    emit(BookLoading());

    try {
      await apiService.deleteBook(id);

      emit(BookOperationSuccess('Buku berhasil dihapus.'));
      await fetchBooks();
    } on ApiException catch (e) {
      emit(BookError(e.message));
    } catch (e) {
      emit(BookError('Gagal menghapus buku.'));
    }
  }
}
