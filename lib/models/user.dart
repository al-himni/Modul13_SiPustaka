class User {
  final int id;
  final String name;
  final String email;

  User({required this.id, required this.name, required this.email});

  Map<String,dynamic> toMap()=>{'id':id,'name':name,'email':email};
  factory User.fromMap(Map<String,dynamic> map)=>User.fromJson(map);
  factory User.fromJson(Map<String, dynamic> json) {
    return User(id: json['id'], name: json['name'], email: json['email']);
  }
}
