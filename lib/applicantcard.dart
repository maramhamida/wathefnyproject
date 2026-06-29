import 'package:flutter/material.dart';

const mainColor = Color(0xFF4CA6A8);
const fontFamily = 'JosefinSans';

class ApplicantCard extends StatelessWidget {
  final String name;
  final String position;
  final String email;
  final String about;

  const ApplicantCard({
    super.key,
    required this.name,
    required this.position,
    required this.email,
    required this.about,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // أيقونة المستخدم (أو صورته إذا توفرت)
          CircleAvatar(
            radius: 25,
            backgroundColor: mainColor.withOpacity(0.2),
            child: const Icon(Icons.person, color: mainColor, size: 30),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontFamily: fontFamily,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  position,
                  style: const TextStyle(
                    fontFamily: fontFamily,
                    color: mainColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.email, size: 14, color: Colors.grey),
                    const SizedBox(width: 5),
                    Text(
                      email,
                      style: const TextStyle(
                        fontFamily: fontFamily,
                        color: Colors.grey,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  about,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: fontFamily,
                    color: Colors.black87,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
