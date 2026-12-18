class Book {
  final int id;
  final String judul;
  final String penulis;
  final String penerbit;
  final int tahunTerbit;
  final int stok;
  final String? coverUrl;

  Book({
    required this.id,
    required this.judul,
    required this.penulis,
    required this.penerbit,
    required this.tahunTerbit,
    required this.stok,
    this.coverUrl,
  });

  Map<String,dynamic> toMap()=>{'id':id,'judul':judul,'penulis':penulis,'penerbit':penerbit,'tahun_terbit':tahunTerbit,'stok':stok,'cover_url':coverUrl};
  factory Book.fromMap(Map<String,dynamic> map)=>Book.fromJson(map);
  factory Book.fromJson(Map<String, dynamic> json) {
    return Book(
      id: json['id'],
      judul: json['judul'],
      penulis: json['penulis'],
      penerbit: json['penerbit'],
      tahunTerbit: int.parse(json['tahun_terbit'].toString()),
      stok: int.parse(json['stok'].toString()),
      coverUrl: json['cover_url'],
    );
  }
}
