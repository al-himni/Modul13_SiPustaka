import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubits/auth_cubit.dart';
import '../cubits/theme_cubit.dart';
import '../cubits/connectivity_cubit.dart';
import '../services/local_database.dart';
import '../cubits/book_cubit.dart';
import '../cubits/book_state.dart';
import '../models/book.dart';
import '../config/api_config.dart';
import 'book_detail_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<BookCubit>().fetchBooks();
    });
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Apakah lu yakin ingin keluar?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      context.read<AuthCubit>().logout();
    }
  }

  Widget _buildBookCard(Book book) {
    final hasCover = book.coverUrl != null && book.coverUrl!.isNotEmpty;

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      elevation: 2,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => BookDetailPage(book: book)),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 90,
                height: 120,
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                clipBehavior: Clip.antiAlias,
                child: hasCover
                    ? Image.network(
                        '${ApiConfig.baseUrl}/books/${book.id}/cover',
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) {
                          return const Icon(
                            Icons.menu_book,
                            size: 45,
                            color: Color(0xFF1565C0),
                          );
                        },
                      )
                    : const Icon(
                        Icons.menu_book,
                        size: 45,
                        color: Color(0xFF1565C0),
                      ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      book.judul,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text('Penulis: ${book.penulis}'),
                    const SizedBox(height: 5),
                    Text('Penerbit: ${book.penerbit}'),
                    const SizedBox(height: 5),
                    Text('Tahun: ${book.tahunTerbit}'),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: book.stok > 0
                            ? Colors.green.shade50
                            : Colors.red.shade50,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'Stok: ${book.stok}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: book.stok > 0
                              ? Colors.green.shade700
                              : Colors.red.shade700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
        title: const Text(
          'SiPustaka',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(tooltip: 'Ganti tema', onPressed: () => context.read<ThemeCubit>().toggle(), icon: Icon(Theme.of(context).brightness == Brightness.dark ? Icons.light_mode : Icons.dark_mode)),
          IconButton(
            onPressed: _logout,
            tooltip: 'Logout',
            icon: const Icon(Icons.logout),
          ),
        ],
      ),

      body: Column(children: [
        BlocBuilder<ConnectivityCubit,bool>(builder:(context,online)=>Container(width:double.infinity,padding:const EdgeInsets.symmetric(horizontal:16,vertical:7),color:online?Colors.green.shade50:Colors.orange.shade100,child:Row(children:[Text(online?'Online • Sinkronisasi aktif':'Offline • Menampilkan cache lokal',style:TextStyle(fontSize:12,color:online?Colors.green.shade800:Colors.orange.shade900)),const Spacer(),FutureBuilder<String?>(future:LocalDatabase.instance.getSetting('last_sync'),builder:(context,snapshot){final v=snapshot.data;return Text(v==null?'':'Sync: ${DateTime.tryParse(v)?.toLocal().toString().substring(0,16)??'-'}',style:const TextStyle(fontSize:10));})]))),
        Expanded(child: RefreshIndicator(
        onRefresh: () => context.read<BookCubit>().fetchBooks(),
        child: BlocBuilder<BookCubit, BookState>(
          builder: (context, state) {
            if (state is BookLoading || state is BookInitial) {
              return const Center(child: CircularProgressIndicator());
            }

            if (state is BookError) {
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  const SizedBox(height: 150),
                  const Icon(Icons.error_outline, size: 60, color: Colors.red),
                  const SizedBox(height: 12),
                  Center(child: Text(state.message)),
                  const SizedBox(height: 12),
                  Center(
                    child: ElevatedButton(
                      onPressed: () {
                        context.read<BookCubit>().fetchBooks();
                      },
                      child: const Text('Coba Lagi'),
                    ),
                  ),
                ],
              );
            }

            if (state is BookLoaded) {
              if (state.books.isEmpty) {
                return ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: const [
                    SizedBox(height: 180),
                    Icon(
                      Icons.library_books_outlined,
                      size: 65,
                      color: Colors.grey,
                    ),
                    SizedBox(height: 12),
                    Center(child: Text('Belum ada buku tersedia.')),
                  ],
                );
              }

              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  const Text(
                    'Selamat Datang di SiPustaka',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),

                  const SizedBox(height: 6),

                  const Text(
                    'Temukan dan pinjam buku favorit lu.',
                    style: TextStyle(color: Colors.grey),
                  ),

                  const SizedBox(height: 24),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Koleksi Buku',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${state.books.length} Buku',
                        style: const TextStyle(
                          color: Color(0xFF1565C0),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  ...state.books.map(_buildBookCard),
                ],
              );
            }

            return const Center(child: Text('Memuat data buku...'));
          },
        ),
      )),
      ]),
    );
  }
}
