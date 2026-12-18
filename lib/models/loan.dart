class Loan {
  final int id;
  final int bookId;
  final int userId;
  final DateTime tanggalPinjam;
  final DateTime? tanggalKembali;
  final String status;

  Loan({
    required this.id,
    required this.bookId,
    required this.userId,
    required this.tanggalPinjam,
    this.tanggalKembali,
    required this.status,
  });

  Map<String,dynamic> toMap()=>{'id':id,'book_id':bookId,'user_id':userId,'tanggal_pinjam':tanggalPinjam.toIso8601String(),'tanggal_kembali':tanggalKembali?.toIso8601String(),'status':status};
  factory Loan.fromMap(Map<String,dynamic> map)=>Loan.fromJson(map);
  factory Loan.fromJson(Map<String, dynamic> json) {
    return Loan(
      id: json['id'],
      bookId: json['book_id'],
      userId: json['user_id'],
      tanggalPinjam: DateTime.parse(json['tanggal_pinjam']),
      tanggalKembali: json['tanggal_kembali'] != null
          ? DateTime.parse(json['tanggal_kembali'])
          : null,
      status: json['status'],
    );
  }
}
