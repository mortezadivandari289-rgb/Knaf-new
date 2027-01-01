import 'package:flutter/material.dart';

/// Single brand mark used throughout Iran Saghf and generated for the launcher.
class IranSaghfLogo extends StatelessWidget {
  final double size;
  const IranSaghfLogo({super.key, this.size = 48});

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/iransaghf_launcher.png',
    width: size,
    height: size,
    fit: BoxFit.contain,
    semanticLabel: 'لوگوی ایران سقف',
  );
}
