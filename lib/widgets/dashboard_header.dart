import 'package:flutter/material.dart';

import 'header_curve.dart';

import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class DashboardHeader extends StatelessWidget {
  const DashboardHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 270,
      width: double.infinity,
      child: Stack(
        alignment: Alignment.topCenter,
        clipBehavior: Clip.none,
        children: [
          // BACKGROUND PEGUNUNGAN
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SizedBox(
              height: 190,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // GAMBAR DENGAN BATAS LENGKUNG
                  ClipPath(
                    clipper: HeaderCurveClipper(),
                    child: Image.asset(
                      'assets/images/dashboard/header_background.jpeg',
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: 175,
                    ),
                  ),

                  // GRADASI GELAP
                  ClipPath(
                    clipper: HeaderCurveClipper(),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.10),
                            Colors.black.withValues(alpha: 0.35),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // LOGO DAN JUDUL
                  Positioned(
                    top: 15,
                    left: 0,
                    right: 0,
                    child: Column(
                      children: [
                        Image.asset(
                          'assets/images/dashboard/IconHP.png',
                          width: 50,
                          height: 50,
                          fit: BoxFit.contain,
                        ),

                        SizedBox(height: 6),

                        Text(
                          'Renungan Harian 2.0',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 25,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFFE9C46A),
                          ),
                        ),

                        SizedBox(height: 4),

                        Text(
                          'Tumbuh dalam Kasih',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            fontStyle: FontStyle.italic,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // FOTO FOUNDER
          Positioned(
            top: 135,
            child: Column(
              children: [
                Container(
                  width: 100,
                  height: 100,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFFF8F5EE),
                    border: Border.all(
                      color: const Color(0xFFD4A017),
                      width: 4,
                    ),
                  ),
                  child: const CircleAvatar(
                    backgroundColor: Colors.white,
                    backgroundImage: AssetImage(
                      'assets/images/dashboard/founder.jpeg',
                    ),
                  ),
                ),

                const SizedBox(height: 5),

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const FaIcon(
                      FontAwesomeIcons.github,
                      size: 15,
                      color: Color(0xFF00513C),
                    ),
                    const SizedBox(width: 10),
                    const Text(
                      'suradi.learn@gmail.com',
                      style: TextStyle(fontSize: 13, color: Color(0xFF00513C)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
