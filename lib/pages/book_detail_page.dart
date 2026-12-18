import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/book.dart';
import '../cubits/loan_cubit.dart';
import '../cubits/loan_state.dart';
import '../config/api_config.dart';

class BookDetailPage extends StatelessWidget {
  final Book book;

  const BookDetailPage({super.key, required this.book});

  void _borrowBook(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Konfirmasi Peminjaman'),
          content: Text('Apakah lu yakin ingin meminjam buku "${book.judul}"?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext);

                context.read<LoanCubit>().createLoan(
                  bookId: book.id,
                  tanggalPinjam: DateTime.now()
                      .toIso8601String()
                      .split('T')
                      .first,
                );
              },
              child: const Text('Pinjam'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasCover = book.coverUrl != null && book.coverUrl!.isNotEmpty;

    return BlocListener<LoanCubit, LoanState>(
      listener: (context, state) {
        if (state is LoanOperationSuccess) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: Colors.green,
            ),
          );

          Navigator.pop(context);
        }

        if (state is LoanError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.message), backgroundColor: Colors.red),
          );
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Detail Buku'),
          backgroundColor: const Color(0xFF1565C0),
          foregroundColor: Colors.white,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                height: 280,
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(12),
                ),
                clipBehavior: Clip.antiAlias,
                child: hasCover
                    ? Image.network(
                        '${ApiConfig.baseUrl}/books/${book.id}/cover',
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) {
                          return const Icon(
                            Icons.menu_book,
                            size: 100,
                            color: Color(0xFF1565C0),
                          );
                        },
                      )
                    : const Icon(
                        Icons.menu_book,
                        size: 100,
                        color: Color(0xFF1565C0),
                      ),
              ),

              const SizedBox(height: 24),

              Text(
                book.judul,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 20),

              _buildInfo('Penulis', book.penulis),
              _buildInfo('Penerbit', book.penerbit),
              _buildInfo('Tahun Terbit', '${book.tahunTerbit}'),
              _buildInfo('Stok Buku', '${book.stok}'),

              const SizedBox(height: 28),

              BlocBuilder<LoanCubit, LoanState>(
                builder: (context, state) {
                  final isLoading = state is LoanLoading;

                  return SizedBox(
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: book.stok > 0 && !isLoading
                          ? () => _borrowBook(context)
                          : null,
                      icon: isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.bookmark_add),
                      label: Text(
                        book.stok > 0 ? 'Pinjam Buku' : 'Stok Tidak Tersedia',
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1565C0),
                        foregroundColor: Colors.white,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfo(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 115,
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.grey,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const Text(': '),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
