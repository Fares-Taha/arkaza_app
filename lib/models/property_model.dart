import 'package:cloud_firestore/cloud_firestore.dart';

class PropertyModel {
  final String id;
  final String title;
  final String description;
  final double price;
  final String location;
  final String category;
  final List<String> images;
  final int bedrooms;
  final int bathrooms;
  final double area;
  final int floor;
  final String status;
  final DateTime createdAt;

  const PropertyModel({
    required this.id,
    required this.title,
    required this.description,
    required this.price,
    required this.location,
    required this.category,
    required this.images,
    required this.bedrooms,
    required this.bathrooms,
    required this.area,
    required this.floor,
    required this.status,
    required this.createdAt,
  });

  factory PropertyModel.fromJson(Map<String, dynamic> json) {
    return PropertyModel(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      price: (json['price'] as num?)?.toDouble() ??
          double.tryParse(json['price']?.toString() ?? '') ??
          0.0,
      location: json['location'] as String? ?? '',
      category: json['category'] as String? ?? 'Apartment',
      images: (json['images'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      bedrooms: (json['bedrooms'] as num?)?.toInt() ?? 0,
      bathrooms: (json['bathrooms'] as num?)?.toInt() ?? 0,
      area: (json['area'] as num?)?.toDouble() ?? 0.0,
      floor: (json['floor'] as num?)?.toInt() ?? 0,
      status: json['status'] as String? ?? 'Available',
      createdAt: _parseDateTime(json['createdAt']),
    );
  }

  static DateTime _parseDateTime(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    return DateTime.now();
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'price': price,
        'location': location,
        'category': category,
        'images': images,
        'bedrooms': bedrooms,
        'bathrooms': bathrooms,
        'area': area,
        'floor': floor,
        'status': status,
        'createdAt': createdAt.toIso8601String(),
      };

  PropertyModel copyWith({
    String? id,
    String? title,
    String? description,
    double? price,
    String? location,
    String? category,
    List<String>? images,
    int? bedrooms,
    int? bathrooms,
    double? area,
    int? floor,
    String? status,
    DateTime? createdAt,
  }) =>
      PropertyModel(
        id: id ?? this.id,
        title: title ?? this.title,
        description: description ?? this.description,
        price: price ?? this.price,
        location: location ?? this.location,
        category: category ?? this.category,
        images: images ?? this.images,
        bedrooms: bedrooms ?? this.bedrooms,
        bathrooms: bathrooms ?? this.bathrooms,
        area: area ?? this.area,
        floor: floor ?? this.floor,
        status: status ?? this.status,
        createdAt: createdAt ?? this.createdAt,
      );

  bool get isAvailable => status == 'Available';
  bool get isSold => status == 'Sold';
  bool get isReserved => status == 'Reserved';

  static double _parseDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }
}
