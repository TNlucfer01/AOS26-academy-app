// AOS26: what Profile shows (A-04, ticket #5): the academy's own details,
// read only for now, and the Markitech WhatsApp number for Help.

class AcademyProfile {
  const AcademyProfile({
    required this.id,
    required this.name,
    required this.ownerName,
    required this.phone,
    required this.email,
    required this.loginEmail,
    this.whatsapp,
    this.address,
    this.markitechWhatsapp,
  });

  final int id;
  final String name;
  final String ownerName;
  final String phone;
  final String? whatsapp;
  final String email;
  final String? address;

  /// The email the academy logs in with.
  final String loginEmail;

  /// Where Help goes (the owner's phone in the website's My account).
  final String? markitechWhatsapp;

  factory AcademyProfile.fromJson(Map<String, dynamic> json) {
    final p = json['profile'] as Map<String, dynamic>;
    return AcademyProfile(
      id: (p['id'] as num).toInt(),
      name: p['name'] as String,
      ownerName: p['ownerName'] as String? ?? '',
      phone: p['phone'] as String? ?? '',
      whatsapp: p['whatsapp'] as String?,
      email: p['email'] as String? ?? '',
      address: p['address'] as String?,
      loginEmail: p['loginEmail'] as String? ?? '',
      markitechWhatsapp: json['markitechWhatsapp'] as String?,
    );
  }
}
