import 'package:flutter/material.dart';

/// Soft, glossy raised icon treatment shared by navigation and product cards.
class ThreeDIcon extends StatelessWidget {
  final IconData icon;
  final double size;
  final Color color;
  final bool emphasized;

  const ThreeDIcon({
    super.key,
    required this.icon,
    this.size = 30,
    this.color = const Color(0xFF557CA5),
    this.emphasized = false,
  });

  @override
  Widget build(BuildContext context) {
    final extent = size * (emphasized ? 1.72 : 1.42);
    return SizedBox(
      width: extent,
      height: extent,
      child: Center(
        child: Container(
          width: extent * .88,
          height: extent * .88,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              center: const Alignment(-.38, -.48),
              radius: 1.15,
              colors: [
                Color.lerp(color, Colors.white, .72)!,
                Color.lerp(color, Colors.white, .24)!,
                Color.lerp(color, Colors.black, .12)!,
              ],
              stops: const [0, .48, 1],
            ),
            border: Border.all(color: Colors.white.withOpacity(.88), width: 1.6),
            boxShadow: [
              BoxShadow(color: color.withOpacity(.24), blurRadius: emphasized ? 17 : 10, offset: Offset(0, emphasized ? 6 : 4)),
              BoxShadow(color: Colors.white.withOpacity(.95), blurRadius: 3, offset: const Offset(-2, -2)),
              BoxShadow(color: color.withOpacity(.22), blurRadius: 1, offset: const Offset(0, 2)),
            ],
          ),
          child: Center(
            child: Icon(
              icon,
              size: size,
              color: Colors.white,
              shadows: const [
                Shadow(color: Color(0x66304762), blurRadius: 5, offset: Offset(0, 3)),
                Shadow(color: Color(0x55FFFFFF), blurRadius: 2, offset: Offset(-1, -1)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
