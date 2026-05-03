import 'package:flutter/material.dart';

class ServiceEntity {
  final String name;
  final String description;
  final IconData icon;
  final Color color;
  final Color bgColor;
  final double basePrice;

  const ServiceEntity({
    required this.name,
    required this.description,
    required this.icon,
    required this.color,
    required this.bgColor,
    required this.basePrice,
  });
}
