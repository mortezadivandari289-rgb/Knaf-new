import 'package:flutter/material.dart';

enum IranSaghfIconKind { tracking, cart, home, invoice, profile, tools, boards, profiles, paint, wood }

/// Vector-only glossy 3D illustrations. No screenshot or raster icon is embedded.
class IranSaghf3DIcon extends StatelessWidget {
  final IranSaghfIconKind kind;
  final double size;
  const IranSaghf3DIcon({super.key, required this.kind, this.size = 56});
  @override
  Widget build(BuildContext context) => SizedBox(width:size,height:size,child:CustomPaint(painter:_Painter(kind)));
}

class _Painter extends CustomPainter {
  final IranSaghfIconKind kind;
  const _Painter(this.kind);
  static const w=Color(0xFFF8FBFF), blue=Color(0xFF087DD8), teal=Color(0xFF09B99F);
  Paint grad(Color a,Color b,Rect r)=>Paint()..shader=LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[a,b]).createShader(r);
  void rr(Canvas c,Rect r,double rad,Color a,Color b,{Color? edge}) {
    final p=Path()..addRRect(RRect.fromRectAndRadius(r,Radius.circular(rad)));
    c.drawShadow(p,const Color(0x88001835),4,true); c.drawPath(p,grad(a,b,r));
    c.drawPath(p,Paint()..style=PaintingStyle.stroke..strokeWidth=1.4..color=edge??Colors.white.withOpacity(.8));
  }
  void circ(Canvas c,Offset o,double r,Color a,Color b) {
    final rect=Rect.fromCircle(center:o,radius:r);
    c.drawCircle(o,r,Paint()..shader=RadialGradient(center:const Alignment(-.35,-.45),colors:[Color.lerp(a,Colors.white,.5)!,a,b]).createShader(rect));
    c.drawCircle(o,r,Paint()..style=PaintingStyle.stroke..strokeWidth=1.4..color=Colors.white.withOpacity(.8));
  }
  void line(Canvas c,Offset a,Offset b,Color color,double width)=>c.drawLine(a,b,Paint()..color=color..strokeWidth=width..strokeCap=StrokeCap.round);
  void check(Canvas c,Offset o,double s) {
    final p=Path()..moveTo(o.dx-5*s,o.dy)..lineTo(o.dx-1*s,o.dy+4*s)..lineTo(o.dx+7*s,o.dy-6*s);
    c.drawPath(p,Paint()..color=w..style=PaintingStyle.stroke..strokeWidth=3.5*s..strokeCap=StrokeCap.round..strokeJoin=StrokeJoin.round);
  }
  @override void paint(Canvas c,Size size) {
    c.save(); c.scale(size.width/100,size.height/100);
    switch(kind) {
      case IranSaghfIconKind.tracking: tracking(c); break;
      case IranSaghfIconKind.cart: cart(c); break;
      case IranSaghfIconKind.home: home(c); break;
      case IranSaghfIconKind.invoice: invoice(c); break;
      case IranSaghfIconKind.profile: profile(c); break;
      case IranSaghfIconKind.tools: tools(c); break;
      case IranSaghfIconKind.boards: boards(c); break;
      case IranSaghfIconKind.profiles: profiles(c); break;
      case IranSaghfIconKind.paint: paintCan(c); break;
      case IranSaghfIconKind.wood: wood(c); break;
    }
    c.restore();
  }
  void tracking(Canvas c) {
    rr(c,const Rect.fromLTWH(12,14,62,72),9,const Color(0xFF8FC7FF),const Color(0xFF174F9B),edge:const Color(0xFFBCE6FF));
    rr(c,const Rect.fromLTWH(32,7,27,13),4,const Color(0xFF59B5FF),const Color(0xFF0754B1));
    for(final y in [37.0,54.0,70.0]) { check(c,Offset(25,y),.85); rr(c,Rect.fromLTWH(38,y-3,25,6),3,const Color(0xFF91A7C3),const Color(0xFF5D7699)); }
    circ(c,const Offset(72,68),23,const Color(0xFF5FC6FF),const Color(0xFF0759B8));
    line(c,const Offset(72,68),const Offset(72,54),const Color(0xFF073D83),4); line(c,const Offset(72,68),const Offset(84,68),const Color(0xFF073D83),4);
  }
  void cart(Canvas c) {
    line(c,const Offset(13,17),const Offset(23,17),const Color(0xFFB8DDF8),6); line(c,const Offset(22,18),const Offset(31,61),const Color(0xFF0A4E91),5);
    final p=Path()..moveTo(28,29)..lineTo(91,29)..lineTo(82,60)..lineTo(36,60)..close();
    c.drawShadow(p,const Color(0x88001D45),7,true); c.drawPath(p,grad(const Color(0xFF27B9FF),const Color(0xFF0062C5),const Rect.fromLTWH(28,29,63,31)));
    c.drawPath(p,Paint()..style=PaintingStyle.stroke..strokeWidth=3..color=const Color(0xFF8CE1FF));
    for(final x in [43.0,57.0,71.0]) rr(c,Rect.fromLTWH(x,36,5,19),2,const Color(0xFF034A9B),const Color(0xFF00336F));
    line(c,const Offset(34,65),const Offset(82,65),const Color(0xFFB5D5E9),5);
    circ(c,const Offset(42,79),8,const Color(0xFFBBD8ED),const Color(0xFF334D6D)); circ(c,const Offset(78,79),8,const Color(0xFFBBD8ED),const Color(0xFF334D6D));
  }
  void home(Canvas c) {
    circ(c,const Offset(50,50),47,const Color(0xFF20D7BC),const Color(0xFF006C65));
    final roof=Path()..moveTo(19,47)..lineTo(50,19)..lineTo(81,47)..lineTo(74,54)..lineTo(50,33)..lineTo(26,54)..close();
    c.drawShadow(roof,const Color(0x88004440),5,true); c.drawPath(roof,grad(Colors.white,const Color(0xFFD7F4F1),const Rect.fromLTWH(19,19,62,35)));
    rr(c,const Rect.fromLTWH(28,47,44,31),6,Colors.white,const Color(0xFFBFDCD8)); rr(c,const Rect.fromLTWH(43,58,15,20),4,const Color(0xFF075D59),const Color(0xFF003F3B));
  }
  void invoice(Canvas c) {
    final p=Path()..moveTo(18,10)..lineTo(70,10)..lineTo(84,25)..lineTo(84,83)..quadraticBezierTo(82,91,74,88)..lineTo(22,82)..quadraticBezierTo(13,80,15,71)..close();
    c.drawShadow(p,const Color(0x77001835),6,true); c.drawPath(p,grad(Colors.white,const Color(0xFFDDE5F3),const Rect.fromLTWH(15,10,69,80)));
    c.drawPath(p,Paint()..style=PaintingStyle.stroke..strokeWidth=1.5..color=const Color(0xFFB9C8DD));
    for(final y in [31.0,44.0,57.0,69.0]) rr(c,Rect.fromLTWH(27,y,y==57?31:43,5),2.5,const Color(0xFFA6B7D0),const Color(0xFF778BAA));
    circ(c,const Offset(73,72),20,teal,const Color(0xFF007B70)); check(c,const Offset(73,72),1.25);
  }
  void profile(Canvas c) {
    circ(c,const Offset(51,28),19,const Color(0xFF65C7FF),const Color(0xFF0870C9));
    final p=Path()..moveTo(13,87)..quadraticBezierTo(16,53,51,53)..quadraticBezierTo(87,53,91,87)..quadraticBezierTo(91,95,80,95)..lineTo(24,95)..quadraticBezierTo(11,95,13,87)..close();
    c.drawShadow(p,const Color(0x77001D45),7,true); c.drawPath(p,grad(const Color(0xFF43B9FF),const Color(0xFF0756B6),const Rect.fromLTWH(13,53,78,42)));
    c.drawPath(p,Paint()..style=PaintingStyle.stroke..strokeWidth=2..color=const Color(0xFF9ADFFF));
  }
  void tools(Canvas c) {
    rr(c,const Rect.fromLTWH(8,27,57,34),10,const Color(0xFFFFD34A),const Color(0xFFE78A00),edge:const Color(0xFFFFE8A0));
    rr(c,const Rect.fromLTWH(6,33,19,21),7,const Color(0xFF4B5867),const Color(0xFF101B2B)); rr(c,const Rect.fromLTWH(22,57,23,34),7,const Color(0xFFFFC32B),const Color(0xFFB75D00));
    rr(c,const Rect.fromLTWH(63,35,26,13),5,const Color(0xFF68798B),const Color(0xFF1B2B3B)); line(c,const Offset(89,41),const Offset(99,41),const Color(0xFFB9C8D8),5);
    circ(c,const Offset(25,77),14,const Color(0xFF566A7E),const Color(0xFF172638)); circ(c,const Offset(25,77),7,const Color(0xFFFFC42E),const Color(0xFFDB7D00));
    rr(c,const Rect.fromLTWH(60,61,31,25),8,const Color(0xFFFFD84F),const Color(0xFFD88A00)); rr(c,const Rect.fromLTWH(67,69,18,10),3,const Color(0xFF293A4D),const Color(0xFF0D1928));
  }
  void boards(Canvas c) {
    for(var i=3;i>=0;i--) { final y=18.0+i*16; final r=Rect.fromLTWH(13+i*3,y,73-i*4,17); rr(c,r,3,Colors.white,const Color(0xFFC8D3E2),edge:const Color(0xFFEDF4FF)); line(c,Offset(r.left+7,r.top+4),Offset(r.right-7,r.top+4),Colors.white,1.4); }
  }
  void profiles(Canvas c) {
    for(var i=0;i<3;i++) { final x=12.0+i*25; final p=Path()..moveTo(x,24+i*10)..lineTo(x+16,15+i*10)..lineTo(x+16,65+i*10)..lineTo(x+7,73+i*10)..lineTo(x+7,40+i*10)..lineTo(x,44+i*10)..close(); c.drawShadow(p,const Color(0x88001835),4,true); c.drawPath(p,grad(const Color(0xFFE5F4FF),const Color(0xFF6E91B1),Rect.fromLTWH(x,15+i*10,16,58))); c.drawPath(p,Paint()..style=PaintingStyle.stroke..strokeWidth=1.4..color=const Color(0xFF52718F)); }
    line(c,const Offset(18,26),const Offset(81,62),Colors.white,2);
  }
  void paintCan(Canvas c) {
    rr(c,const Rect.fromLTWH(18,29,53,61),13,const Color(0xFFEAF5FF),const Color(0xFF8DA6C2));
    final rim=Rect.fromLTWH(18,22,53,16); c.drawOval(rim,grad(Colors.white,const Color(0xFF7892B0),rim)); c.drawOval(rim,Paint()..style=PaintingStyle.stroke..strokeWidth=2..color=const Color(0xFFDDEEFF));
    final drip=Path()..moveTo(35,24)..lineTo(35,45)..quadraticBezierTo(41,53,46,44)..lineTo(46,24)..close(); c.drawPath(drip,grad(const Color(0xFF34BFFF),const Color(0xFF0067C7),const Rect.fromLTWH(35,24,11,29)));
    rr(c,const Rect.fromLTWH(68,40,27,13),6,const Color(0xFF4EC6FF),const Color(0xFF0874D0)); line(c,const Offset(81,53),const Offset(71,78),const Color(0xFF0C77C9),5); rr(c,const Rect.fromLTWH(65,75,13,23),5,const Color(0xFF4ABEFF),const Color(0xFF0759B5));
  }
  void wood(Canvas c) {
    for(var i=3;i>=0;i--) { final x=13.0+i*2.5,y=19.0+i*17; final top=Path()..moveTo(x,y+9)..lineTo(x+56,y-7)..lineTo(x+86,y+7)..lineTo(x+29,y+24)..close(); c.drawShadow(top,const Color(0x88001835),4,true); c.drawPath(top,grad(const Color(0xFFFFD18A),const Color(0xFF9A4B16),Rect.fromLTWH(x,y-7,86,31))); final front=Path()..moveTo(x+29,y+24)..lineTo(x+86,y+7)..lineTo(x+86,y+15)..lineTo(x+29,y+32)..close(); c.drawPath(front,grad(const Color(0xFFB76A2B),const Color(0xFF66320F),Rect.fromLTWH(x+29,y+7,57,25))); line(c,Offset(x+12,y+10),Offset(x+63,y-4),const Color(0xFFFFE4B7),1); }
  }
  @override bool shouldRepaint(covariant _Painter old)=>old.kind!=kind;
}
