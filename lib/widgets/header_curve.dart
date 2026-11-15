import 'package:flutter/material.dart';

class HeaderCurveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    const double curveDepth = 35;

    final double curveTop = size.height - curveDepth;

    return Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, curveTop)
      ..quadraticBezierTo(size.width / 2, size.height + 15, 0, curveTop)
      ..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) {
    return false;
  }
}
