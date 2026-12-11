import 'package:flutter/material.dart';

class BannerLogoWidget extends StatelessWidget {
  final double? height;
  final EdgeInsetsGeometry padding;

  const BannerLogoWidget({
    super.key,
    this.height = 70,
    this.padding = const EdgeInsets.only(bottom: 12.0),
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Center(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8.0),
          child: Image.asset(
            'assets/logo_tamagonscrit.jpeg',
            height: height,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) {
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );
  }
}
