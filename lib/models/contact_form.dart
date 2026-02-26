class ContactForm {
  final String name;
  final String phone;
  final String email;
  final DateTime createdAt;

  ContactForm({
    required this.name,
    required this.phone,
    required this.email,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'phone': phone,
      'email': email,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory ContactForm.fromJson(Map<String, dynamic> json) {
    return ContactForm(
      name: json['name'],
      phone: json['phone'],
      email: json['email'],
      createdAt: DateTime.parse(json['created_at']),
    );
  }
}