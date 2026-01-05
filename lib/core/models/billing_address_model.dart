class BillingAddress {
  final String firstName;
  final String lastName;
  final String street;
  final String city;
  final String state;
  final String postalCode;
  final String country;
  final String? email;
  final String phone;

  BillingAddress({
    required this.firstName,
    required this.lastName,
    required this.street,
    required this.city,
    required this.state,
    required this.postalCode,
    required this.country,
    this.email,
    required this.phone,
  });

  Map<String, dynamic> toJson() => {
    'firstName': firstName,
    'lastName': lastName,
    'street': street,
    'city': city,
    'state': state,
    'postalCode': postalCode,
    'country': country,
    'email': email,
    'phone': phone,
  };

  factory BillingAddress.fromJson(Map<String, dynamic> json) => BillingAddress(
    firstName: json['firstName'],
    lastName: json['lastName'],
    street: json['street'],
    city: json['city'],
    state: json['state'],
    postalCode: json['postalCode'],
    country: json['country'],
    email: json['email'],
    phone: json['phone'],
  );
}