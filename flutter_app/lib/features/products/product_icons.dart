import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// Maps product category strings to consistent icons used across Products,
/// Ready List, Set Prices, Details, and Cart screens.
IconData iconForCategory(String category) {
  final c = category.toLowerCase();
  if (c.contains('kitchen') ||
      c.contains('appliance') ||
      c.contains('cook') ||
      c.contains('utensil')) {
    return Icons.soup_kitchen_outlined;
  }
  if (c.contains('power') ||
      c.contains('inverter') ||
      c.contains('battery') ||
      c.contains('cable') ||
      c.contains('wiring')) {
    return Icons.electrical_services_outlined;
  }
  if (c.contains('electric') ||
      c.contains('groom') ||
      c.contains('fan') ||
      c.contains('light') ||
      c.contains('led')) {
    return Icons.bolt_outlined;
  }
  if (c.contains('mobile') ||
      c.contains('phone') ||
      c.contains('computer') ||
      c.contains('laptop') ||
      c.contains('audio')) {
    return Icons.devices_outlined;
  }
  if (c.contains('rice') ||
      c.contains('grain') ||
      c.contains('pulse') ||
      c.contains('flour') ||
      c.contains('spice')) {
    return Icons.rice_bowl_outlined;
  }
  if (c.contains('milk') ||
      c.contains('dairy') ||
      c.contains('drink') ||
      c.contains('beverage') ||
      c.contains('chai') ||
      c.contains('tea') ||
      c.contains('coffee')) {
    return Icons.local_cafe_outlined;
  }
  if (c.contains('bakery') ||
      c.contains('cake') ||
      c.contains('sweet') ||
      c.contains('snack') ||
      c.contains('food')) {
    return Icons.bakery_dining_outlined;
  }
  if (c.contains('med') ||
      c.contains('pharma') ||
      c.contains('tablet') ||
      c.contains('health') ||
      c.contains('syrup')) {
    return Icons.medication_outlined;
  }
  if (c.contains('cloth') ||
      c.contains('apparel') ||
      c.contains('garment') ||
      c.contains('wear') ||
      c.contains('shirt') ||
      c.contains('fabric') ||
      c.contains('textile') ||
      c == 'men' ||
      c == 'women' ||
      c == 'kids' ||
      c.contains('fashion')) {
    return Icons.checkroom_outlined;
  }
  if (c.contains('shoe') ||
      c.contains('footwear') ||
      c.contains('sandal') ||
      c.contains('boot')) {
    return Icons.hiking_outlined;
  }
  if (c.contains('jewel') ||
      c.contains('gold') ||
      c.contains('silver') ||
      c.contains('diamond') ||
      c.contains('coin')) {
    return Icons.diamond_outlined;
  }
  if (c.contains('frame') ||
      c.contains('lens') ||
      c.contains('optical') ||
      c.contains('sunglass')) {
    return Icons.visibility_outlined;
  }
  if (c.contains('hardware') ||
      c.contains('tool') ||
      c.contains('paint') ||
      c.contains('plumb')) {
    return Icons.handyman_outlined;
  }
  if (c.contains('book') ||
      c.contains('stationery') ||
      c.contains('pen') ||
      c.contains('paper')) {
    return Icons.menu_book_outlined;
  }
  if (c.contains('beauty') ||
      c.contains('cosmetic') ||
      c.contains('salon') ||
      c.contains('care')) {
    return Icons.spa_outlined;
  }
  if (c.contains('auto') ||
      c.contains('spare') ||
      c.contains('tyre') ||
      c.contains('oil')) {
    return Icons.build_circle_outlined;
  }
  return Icons.inventory_2_outlined;
}

class CategoryIconBadge extends StatelessWidget {
  final String category;
  final double size;
  final double iconSize;

  const CategoryIconBadge({
    super.key,
    required this.category,
    this.size = 42,
    this.iconSize = 21,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: KhataColors.softIndigo(isDark),
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      child: Icon(
        iconForCategory(category),
        size: iconSize,
        color: isDark ? KhataColors.navIndigoLight : KhataColors.brandIndigo,
      ),
    );
  }
}
