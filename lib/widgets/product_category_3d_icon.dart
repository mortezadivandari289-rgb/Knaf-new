import 'package:flutter/material.dart';

enum ProductCategoryArt { tools, fasteners, boards, profiles, paint, wood }

/// Individually illustrated, scalable 3D-style category artwork.
/// Drawn entirely with Flutter canvas paths and gradients (no bitmap assets).
class ProductCategory3DIcon extends StatelessWidget {
  final ProductCategoryArt art;
  final double size;
  const ProductCategory3DIcon({super.key, required this.art, this.size = 92});

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size, height: size,
    child: CustomPaint(painter: _CategoryPainter(art)),
  );
}

class _CategoryPainter extends CustomPainter {
  final ProductCategoryArt art;
  const _CategoryPainter(this.art);

  Paint _gradient(Rect r, List<Color> colors, {Alignment begin = Alignment.topLeft, Alignment end = Alignment.bottomRight}) =>
      Paint()..shader = LinearGradient(begin: begin, end: end, colors: colors).createShader(r);
  Paint _solid(Color color, {PaintingStyle style = PaintingStyle.fill, double stroke = 1}) =>
      Paint()..color = color..style = style..strokeWidth = stroke..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round;
  void _shadow(Canvas c, Path p, {double blur = 7, Offset offset = const Offset(1, 4)}) {
    c.save();
    c.translate(offset.dx, offset.dy);
    c.drawShadow(p, const Color(0x9908172A), blur, true);
    c.restore();
  }
  void _shape(Canvas c, Path p, Rect bounds, List<Color> colors, {Color edge = const Color(0x99FFFFFF), double stroke = 1.2}) {
    _shadow(c, p);
    c.drawPath(p, _gradient(bounds, colors));
    c.drawPath(p, _solid(edge, style: PaintingStyle.stroke, stroke: stroke));
  }
  void _round(Canvas c, Rect r, double radius, List<Color> colors, {Color edge = const Color(0xAAFFFFFF)}) {
    final p = Path()..addRRect(RRect.fromRectAndRadius(r, Radius.circular(radius)));
    _shape(c, p, r, colors, edge: edge);
  }
  void _line(Canvas c, Offset a, Offset b, Color color, double width) =>
      c.drawLine(a, b, _solid(color, style: PaintingStyle.stroke, stroke: width));
  void _ellipse(Canvas c, Rect r, List<Color> colors, {Color edge = const Color(0x99FFFFFF)}) {
    c.drawOval(r, _gradient(r, colors));
    c.drawOval(r, _solid(edge, style: PaintingStyle.stroke, stroke: 1.1));
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 120, size.height / 120);
    switch (art) {
      case ProductCategoryArt.tools: _tools(canvas); break;
      case ProductCategoryArt.fasteners: _fasteners(canvas); break;
      case ProductCategoryArt.boards: _boards(canvas); break;
      case ProductCategoryArt.profiles: _profiles(canvas); break;
      case ProductCategoryArt.paint: _paint(canvas); break;
      case ProductCategoryArt.wood: _wood(canvas); break;
    }
    canvas.restore();
  }

  void _tools(Canvas c) {
    // Cordless drill: separate chuck, metal collar, housing, grip and battery.
    final body = Path()..moveTo(26,25)..quadraticBezierTo(25,16,36,15)..lineTo(73,15)..quadraticBezierTo(85,16,86,28)..lineTo(83,54)..lineTo(67,61)..lineTo(38,57)..lineTo(27,47)..close();
    _shape(c, body, const Rect.fromLTWH(25,15,62,46), [const Color(0xFFFFE45C),const Color(0xFFFFA900),const Color(0xFFDB6900)], edge: const Color(0xFFFFE7A0), stroke: 1.8);
    _round(c,const Rect.fromLTWH(35,21,36,8),4,[const Color(0xFFFFF2A5),const Color(0xFFFFC52D)]);
    _round(c,const Rect.fromLTWH(69,24,17,24),5,[const Color(0xFF394B5D),const Color(0xFF101D2A)],edge:const Color(0xFF8394A5));
    _round(c,const Rect.fromLTWH(79,29,17,13),4,[const Color(0xFFB8C9D7),const Color(0xFF53677C)],edge:const Color(0xFFEAF5FF));
    _round(c,const Rect.fromLTWH(94,32,16,7),2,[const Color(0xFFE4EDF5),const Color(0xFF667A90)],edge:const Color(0xFFFFFFFF));
    _line(c,const Offset(110,35.5),const Offset(119,35.5),const Color(0xFFB9C8D8),2.4);
    final grip=Path()..moveTo(44,54)..lineTo(67,55)..lineTo(70,88)..quadraticBezierTo(69,95,62,96)..lineTo(47,91)..lineTo(39,68)..close();
    _shape(c,grip,const Rect.fromLTWH(39,54,31,42),[const Color(0xFFFFD43C),const Color(0xFFEF8B00),const Color(0xFFB94C00)],edge:const Color(0xFFFFE39A));
    _round(c,const Rect.fromLTWH(47,67,17,14),4,[const Color(0xFF34485A),const Color(0xFF101A27)],edge:const Color(0xFF8293A2));
    _round(c,const Rect.fromLTWH(42,88,30,13),5,[const Color(0xFF303F50),const Color(0xFF111B27)],edge:const Color(0xFF9BAAB8));
    _round(c,const Rect.fromLTWH(19,30,12,17),4,[const Color(0xFF4C6074),const Color(0xFF182738)]);
    _line(c,const Offset(31,28),const Offset(31,49),const Color(0xFF202F3E),3);
    // Tape measure, separate from the drill.
    _round(c,const Rect.fromLTWH(5,73,35,30),8,[const Color(0xFFFFD94B),const Color(0xFFEA8A00)],edge:const Color(0xFFFFE7A3));
    _round(c,const Rect.fromLTWH(10,78,24,18),5,[const Color(0xFF3B4B5D),const Color(0xFF121D2A)],edge:const Color(0xFF8597A9));
    _ellipse(c,const Rect.fromLTWH(15,81,14,12),[const Color(0xFFCED9E3),const Color(0xFF65788C)],edge:const Color(0xFFFFFFFF));
    _ellipse(c,const Rect.fromLTWH(18,84,8,6),[const Color(0xFFFFD95C),const Color(0xFFEC9700)]);
  }

  void _fasteners(Canvas c) {
    // Large steel screw at an angle, with a distinct pointed tip and helical thread.
    c.save(); c.translate(52,60); c.rotate(-0.58); c.translate(-52,-60);
    final shaft=Path()..moveTo(45,20)..lineTo(65,20)..lineTo(65,91)..lineTo(55,108)..lineTo(45,91)..close();
    _shape(c,shaft,const Rect.fromLTWH(45,20,20,88),[const Color(0xFFF4FAFF),const Color(0xFF9EADBC),const Color(0xFF536477)],edge:const Color(0xFFFFFFFF),stroke:1.5);
    _line(c,const Offset(51,27),const Offset(51,87),const Color(0xFFFFFFFF),2.2);
    for (var y=42.0;y<88;y+=9) {
      final thread=Path()..moveTo(43,y)..lineTo(66,y+7)..lineTo(66,y+11)..lineTo(43,y+4)..close();
      c.drawPath(thread,_gradient(Rect.fromLTWH(43,y,23,11),[const Color(0xFF718397),const Color(0xFFE8F1F8),const Color(0xFF596B7D)]));
      c.drawPath(thread,_solid(const Color(0xFF536477),style:PaintingStyle.stroke,stroke:.7));
    }
    final head=Path()..moveTo(39,18)..quadraticBezierTo(39,9,48,9)..lineTo(63,9)..quadraticBezierTo(72,9,72,18)..lineTo(69,30)..lineTo(42,30)..close();
    _shape(c,head,const Rect.fromLTWH(39,9,33,21),[const Color(0xFFFFFFFF),const Color(0xFF9EADBC),const Color(0xFF526477)],edge:const Color(0xFFFFFFFF),stroke:1.5);
    _line(c,const Offset(49,18),const Offset(62,18),const Color(0xFF42566B),3);
    c.restore();
    // Separate nail: smooth shank and broad flat head.
    c.save(); c.translate(83,61); c.rotate(0.45); c.translate(-83,-61);
    final nail=Path()..moveTo(81,38)..lineTo(90,38)..lineTo(90,93)..lineTo(85.5,105)..lineTo(81,93)..close();
    _shape(c,nail,const Rect.fromLTWH(81,38,9,67),[const Color(0xFFF8FCFF),const Color(0xFF9AAABC),const Color(0xFF506176)],edge:const Color(0xFFFFFFFF),stroke:1);
    _ellipse(c,const Rect.fromLTWH(76,30,19,11),[const Color(0xFFFFFFFF),const Color(0xFF9AAABC),const Color(0xFF56687B)]);
    _line(c,const Offset(83,42),const Offset(83,89),const Color(0xFFFFFFFF),1.3);
    c.restore();
  }

  void _boards(Canvas c) {
    // Four thick gypsum boards, each with a visible front edge and paper face.
    for (var i=3;i>=0;i--) {
      final x=12.0+i*4, y=20.0+i*19;
      final top=Path()..moveTo(x,y+10)..lineTo(x+63,y-7)..lineTo(x+108,y+8)..lineTo(x+43,y+27)..close();
      _shape(c,top,Rect.fromLTWH(x,y-7,108,34),[const Color(0xFFFFFFFF),const Color(0xFFE6EDF5),const Color(0xFFB8C7D8)],edge:const Color(0xFFFFFFFF),stroke:1.4);
      final front=Path()..moveTo(x+43,y+27)..lineTo(x+108,y+8)..lineTo(x+108,y+16)..lineTo(x+43,y+36)..close();
      _shape(c,front,Rect.fromLTWH(x+43,y+8,65,28),[const Color(0xFFC5D1DF),const Color(0xFF71849A),const Color(0xFF4A5D73)],edge:const Color(0xFFEAF3FC),stroke:1);
      _line(c,Offset(x+10,y+12),Offset(x+58,y),const Color(0xFFFFFFFF),1.8);
    }
  }

  void _profiles(Canvas c) {
    // Two galvanized steel C/U channels, open lips and dark inner web visible.
    for (var i=0;i<2;i++) {
      final x=12.0+i*25, y=31.0+i*29;
      final path=Path()..moveTo(x,y+8)..lineTo(x+66,y-15)..lineTo(x+91,y-7)..lineTo(x+91,y+1)..lineTo(x+70,y-6)..lineTo(x+70,y+37)..lineTo(x+91,y+29)..lineTo(x+91,y+37)..lineTo(x+65,y+48)..lineTo(x+65,y+4)..lineTo(x,y+31)..close();
      _shape(c,path,Rect.fromLTWH(x,y-15,91,63),[const Color(0xFFF3FAFF),const Color(0xFF9AADC0),const Color(0xFF4E6278)],edge:const Color(0xFFEAF6FF),stroke:1.4);
      _line(c,Offset(x+8,y+9),Offset(x+59,y-8),const Color(0xFFFFFFFF),2);
      _line(c,Offset(x+73,y+2),Offset(x+73,y+32),const Color(0xFF34485E),1.8);
    }
  }

  void _paint(Canvas c) {
    // Metal paint can with a curled blue paint drip and a roller.
    _ellipse(c,const Rect.fromLTWH(15,25,61,18),[const Color(0xFFFFFFFF),const Color(0xFF9AAABD),const Color(0xFF526579)],edge:const Color(0xFFFFFFFF));
    _round(c,const Rect.fromLTWH(17,32,57,68),13,[const Color(0xFFEAF2FA),const Color(0xFF9AABBC),const Color(0xFF53677C)],edge:const Color(0xFFFFFFFF));
    _ellipse(c,const Rect.fromLTWH(18,25,55,15),[const Color(0xFFEEF6FF),const Color(0xFF8296AC),const Color(0xFF40546A)]);
    final drip=Path()..moveTo(29,29)..lineTo(29,44)..quadraticBezierTo(34,53,39,44)..lineTo(39,29)..lineTo(49,29)..lineTo(49,52)..quadraticBezierTo(55,61,61,51)..lineTo(61,29)..close();
    _shape(c,drip,const Rect.fromLTWH(29,29,32,31),[const Color(0xFF73D8FF),const Color(0xFF087FDE),const Color(0xFF064FA9)],edge:const Color(0xFFBCEBFF),stroke:1);
    // Roller assembly.
    _round(c,const Rect.fromLTWH(75,41,38,17),8,[const Color(0xFFFFFFFF),const Color(0xFFD7E6F2),const Color(0xFF8298AF)],edge:const Color(0xFFFFFFFF));
    _line(c,const Offset(93,58),const Offset(81,88),const Color(0xFF687F98),4);
    _line(c,const Offset(81,88),const Offset(88,101),const Color(0xFF0878D0),8);
    _round(c,const Rect.fromLTWH(80,88,13,26),5,[const Color(0xFF45BFFF),const Color(0xFF075CB6)],edge:const Color(0xFFBCEBFF));
    _line(c,const Offset(76,39),const Offset(108,39),const Color(0xFFFFFFFF),1.6);
  }

  void _wood(Canvas c) {
    // Warm timber / MDF boards with wood-grain highlights and dark layered edges.
    for (var i=3;i>=0;i--) {
      final x=9.0+i*4, y=19.0+i*20;
      final top=Path()..moveTo(x,y+13)..lineTo(x+66,y-7)..lineTo(x+111,y+8)..lineTo(x+45,y+29)..close();
      _shape(c,top,Rect.fromLTWH(x,y-7,111,36),[const Color(0xFFFFE0A4),const Color(0xFFC47A36),const Color(0xFF854216)],edge:const Color(0xFFFFE5B5),stroke:1.3);
      final side=Path()..moveTo(x+45,y+29)..lineTo(x+111,y+8)..lineTo(x+111,y+17)..lineTo(x+45,y+39)..close();
      _shape(c,side,Rect.fromLTWH(x+45,y+8,66,31),[const Color(0xFFB86C2D),const Color(0xFF71340F),const Color(0xFF48220F)],edge:const Color(0xFFE6A66B),stroke:1);
      _line(c,Offset(x+14,y+13),Offset(x+62,y-1),const Color(0xFFFFEBC8),1.7);
      _line(c,Offset(x+24,y+19),Offset(x+58,y+8),const Color(0xFF9B5726),.8);
    }
  }

  @override
  bool shouldRepaint(covariant _CategoryPainter old) => old.art != art;
}
