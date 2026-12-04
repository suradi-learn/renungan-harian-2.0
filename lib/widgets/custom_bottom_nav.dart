import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class CustomBottomNav extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onTap;

  const CustomBottomNav({
    super.key,
    required this.selectedIndex,
    required this.onTap,
  });

  static const Color darkGreen = Color(0xFF00513C);
  static const Color gold = Color(0xFFE9C46A);
  static const Color backgroundCream = Color(0xFFF8F5EE);

  @override
  Widget build(BuildContext context) {
    const List<IconData> icons = [
      Icons.home_rounded,
      Icons.book,
      Icons.edit_note_rounded,
      Icons.person_outline_rounded,
    ];

    const labels = ['Beranda', 'Alkitab', 'Jurnal', 'Profil'];

    return Container(
      color: backgroundCream,

      child: SafeArea(
        top: false,

        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),

          child: Container(
            clipBehavior: Clip.antiAlias,

            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF07583F), Color(0xFF003D2D)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),

              borderRadius: BorderRadius.circular(28),

              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.18),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),

            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),

            child: SizedBox(
              height: 60,

              child: Row(
                children: List.generate(labels.length, (index) {
                  final isSelected = selectedIndex == index;

                  final itemColor = isSelected ? darkGreen : Colors.white;

                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),

                      child: Material(
                        color: Colors.transparent,

                        child: InkWell(
                          onTap: () => onTap(index),

                          borderRadius: BorderRadius.circular(20),

                          child: Container(
                            decoration: BoxDecoration(
                              color: isSelected ? gold : Colors.transparent,

                              borderRadius: BorderRadius.circular(20),

                              border: isSelected
                                  ? Border.all(
                                      color: const Color(0xFFFFD77A),
                                      width: 1.2,
                                    )
                                  : null,
                            ),

                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,

                              children: [
                                // Ikon navigasi.
                                if (index == 1)
                                  FaIcon(
                                    FontAwesomeIcons.cross,
                                    size: 25,
                                    color: itemColor,
                                  )
                                else
                                  Icon(
                                    icons[index],
                                    size: 25,
                                    color: itemColor,
                                  ),

                                const SizedBox(height: 3),

                                // Label navigasi.
                                Text(
                                  labels[index],

                                  style: TextStyle(
                                    fontSize: 11,

                                    fontWeight: isSelected
                                        ? FontWeight.bold
                                        : FontWeight.w500,

                                    color: itemColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
