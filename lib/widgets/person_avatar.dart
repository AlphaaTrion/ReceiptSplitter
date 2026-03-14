import 'package:flutter/material.dart';

class PersonAvatar extends StatelessWidget {
  final String name;
  final double size;
  final double fontSize;

  const PersonAvatar({
    super.key,
    required this.name,
    this.size = 40,
    this.fontSize = 16,
  });

  static const List<Color> _colors = [
    Color(0xFFE57373),
    Color(0xFF81C784),
    Color(0xFF64B5F6),
    Color(0xFFFFB74D),
    Color(0xFFBA68C8),
    Color(0xFF4DB6AC),
    Color(0xFFF06292),
    Color(0xFFAED581),
    Color(0xFF7986CB),
    Color(0xFFFFD54F),
    Color(0xFF4FC3F7),
    Color(0xFFFF8A65),
  ];

  Color _getColor() {
    final hash = name.hashCode.abs();
    return _colors[hash % _colors.length];
  }

  String _getInitial() {
    if (name.isEmpty) return '?';
    return name[0].toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: _getColor(),
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Text(
          _getInitial(),
          style: TextStyle(
            color: Colors.white,
            fontSize: fontSize,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
