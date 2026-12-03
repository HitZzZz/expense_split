import 'package:flutter/material.dart';

class ExpenseCategory {
  final String id;
  final String label;
  final IconData icon;
  final Color color;
  final List<String> keywords;
  const ExpenseCategory(this.id, this.label, this.icon, this.color,
      [this.keywords = const []]);
}

const categories = <ExpenseCategory>[
  ExpenseCategory('food', 'Food', Icons.restaurant_rounded, Color(0xFFF97316), [
    'food', 'dinner', 'lunch', 'breakfast', 'restaurant', 'pizza', 'cafe',
    'coffee', 'tea', 'snack', 'swiggy', 'zomato', 'biryani', 'drinks', 'bar',
  ]),
  ExpenseCategory('groceries', 'Groceries', Icons.shopping_basket_rounded,
      Color(0xFF16A34A), [
    'grocery', 'groceries', 'vegetable', 'milk', 'fruit', 'blinkit',
    'zepto', 'bigbasket', 'supermarket', 'mart',
  ]),
  ExpenseCategory('travel', 'Travel', Icons.directions_car_rounded,
      Color(0xFF2563EB), [
    'cab', 'taxi', 'uber', 'ola', 'rapido', 'petrol', 'diesel', 'fuel',
    'train', 'flight', 'bus', 'metro', 'auto', 'toll', 'parking', 'travel',
  ]),
  ExpenseCategory('stay', 'Stay', Icons.hotel_rounded, Color(0xFF7C3AED), [
    'hotel', 'stay', 'airbnb', 'hostel', 'room', 'resort', 'oyo',
  ]),
  ExpenseCategory('home', 'Home', Icons.home_rounded, Color(0xFF0891B2), [
    'rent', 'electricity', 'water', 'wifi', 'internet', 'gas', 'maid',
    'bill', 'maintenance', 'cylinder',
  ]),
  ExpenseCategory('shopping', 'Shopping', Icons.shopping_bag_rounded,
      Color(0xFFDB2777), [
    'shopping', 'clothes', 'amazon', 'flipkart', 'gift', 'myntra', 'shoes',
  ]),
  ExpenseCategory('fun', 'Fun', Icons.celebration_rounded, Color(0xFFCA8A04), [
    'movie', 'party', 'game', 'tickets', 'concert', 'netflix', 'outing',
    'trip', 'club',
  ]),
  ExpenseCategory('other', 'Other', Icons.receipt_long_rounded,
      Color(0xFF64748B)),
];

ExpenseCategory categoryOf(String id) =>
    categories.firstWhere((c) => c.id == id, orElse: () => categories.last);

/// Guesses a category from the description, e.g. "Uber to airport" -> travel.
String? guessCategory(String title) {
  final words = title.toLowerCase().split(RegExp(r'[^a-z]+'));
  for (final c in categories) {
    for (final k in c.keywords) {
      if (words.any((w) => w.startsWith(k))) return c.id;
    }
  }
  return null;
}
