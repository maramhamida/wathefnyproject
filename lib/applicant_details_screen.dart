// TODO Implement this library.\
import 'package:flutter/material.dart';

const mainColor = Color(0xFF4CA6A8);
const bgColor = Color(0xFFEDF2EC);
const fontFamily = 'JosefinSans';

class ApplicantDetailsScreen extends StatelessWidget {
  final String name;
  final String position;
  final String email;
  final String about;

  const ApplicantDetailsScreen({
    super.key,
    required this.name,
    required this.position,
    required this.email,
    required this.about,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(title: Text(name), backgroundColor: mainColor),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              name,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w600,
                fontFamily: fontFamily,
              ),
            ),

            const SizedBox(height: 10),

            Text("Position: $position"),
            Text("Email: $email"),

            const SizedBox(height: 20),

            const Text(
              "About",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                fontFamily: fontFamily,
              ),
            ),

            const SizedBox(height: 10),

            Text(about),

            const Spacer(),

            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("Applicant Accepted")),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                    ),
                    child: const Text("Accept"),
                  ),
                ),

                const SizedBox(width: 10),

                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("Applicant Rejected")),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                    ),
                    child: const Text("Reject"),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
