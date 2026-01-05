class PackageResponse {
  final Map<String, List<Package>> packages;
  final ActivePackage? activePackage; // Make nullable
  final String headerImage;

  PackageResponse({
    required this.packages,
    this.activePackage, // Now nullable
    required this.headerImage,
  });

  factory PackageResponse.fromJson(Map<String, dynamic> json) {
    // Handle packages
    final packagesMap = json['data']['packages'] as Map<String, dynamic>;
    final packages = packagesMap.map<String, List<Package>>(
          (key, value) => MapEntry(
        key,
        (value as List).map<Package>((e) => Package.fromJson(e as Map<String, dynamic>)).toList(),
      ),
    );

    // Handle active package
    ActivePackage? activePackage;
    final activePackageData = json['data']['active_package'];

    if (activePackageData is List && activePackageData.isNotEmpty) {
      activePackage = ActivePackage.fromJson(activePackageData[0] as Map<String, dynamic>);
    } else if (activePackageData is Map) {
      activePackage = ActivePackage.fromJson(activePackageData as Map<String, dynamic>);
    }

    // Handle header image
    final headerImage = json['data']['header_image'] as String? ?? '';

    return PackageResponse(
      packages: packages,
      activePackage: activePackage,
      headerImage: headerImage,
    );
  }
}

class Package {
  final int id;
  final String title;
  final double amount;
  final String description;
  final int timePeriod;
  final String timePeriodType;
  final String packageType;

  Package({
    required this.id,
    required this.title,
    required this.amount,
    required this.description,
    required this.timePeriod,
    required this.timePeriodType,
    required this.packageType,
  });

  factory Package.fromJson(Map<String, dynamic> json) {
    return Package(
      id: json['id'] as int,
      title: json['title'] as String,
      amount: (json['amount'] is String
          ? double.parse(json['amount'])
          : (json['amount'] as num).toDouble()),
      description: json['description'] as String,
      timePeriod: json['time_period'] as int,
      timePeriodType: json['time_period_type'] as String,
      packageType: json['package_type'] as String,
    );
  }
}

class ActivePackage {
  final int id;
  final int packageId;
  final double subscriptionAmount;
  final String startsAt;
  final String endsAt;
  final String title;
  final String timePeriodType;

  ActivePackage({
    required this.id,
    required this.packageId,
    required this.subscriptionAmount,
    required this.startsAt,
    required this.endsAt,
    required this.title,
    required this.timePeriodType,
  });

  factory ActivePackage.fromJson(Map<String, dynamic> json) {
    return ActivePackage(
      id: json['id'] as int,
      packageId: json['package_id'] as int,
      subscriptionAmount: (json['subscription_amount'] is String
          ? double.parse(json['subscription_amount'])
          : (json['subscription_amount'] as num).toDouble()),
      startsAt: json['starts_at'] as String,
      endsAt: json['ends_at'] as String,
      title: json['title'] as String,
      timePeriodType: json['time_period_type'] as String, // Fixed typo from 'time_period_type'
    );
  }
}