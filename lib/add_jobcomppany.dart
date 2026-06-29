import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

const mainColor = Color(0xFF4CA6A8);
const bgColor = Color(0xFFEDF2EC);
const fontFamily = 'JosefinSans';

class AddJobPostScreen extends StatefulWidget {
  const AddJobPostScreen({super.key});

  @override
  State<AddJobPostScreen> createState() => _AddJobPostScreenState();
}

class _AddJobPostScreenState extends State<AddJobPostScreen> {
  final title = TextEditingController();
  final location = TextEditingController();
  final salary = TextEditingController();
  final type = TextEditingController();

  final QuillController quill = QuillController.basic();
  final FocusNode focus = FocusNode();

  bool loading = false;

  Future<bool> publish() async {
    if (title.text.isEmpty || location.text.isEmpty) return false;

    setState(() => loading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';
      print("🟢 My Token is: $token");
      var req = http.MultipartRequest(
        "POST",
        Uri.parse("http://192.168.137.1:8000/api/jobs"),
      );

      req.headers.addAll({
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      });

      req.fields['title'] = title.text;
      req.fields['location'] = location.text;
      req.fields['salary'] = salary.text;
      req.fields['employment_type'] = type.text;
      req.fields['description'] = quill.document.toPlainText();

      final response = await req.send();

      final responseString = await response.stream.bytesToString();
      print("Status Code: ${response.statusCode}");
      print("Response Body: $responseString");

      setState(() => loading = false);

      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      print("Error during publish: $e");
      setState(() => loading = false);
      return false;
    }
  }

  @override
  void dispose() {
    title.dispose();
    location.dispose();
    salary.dispose();
    type.dispose();
    quill.dispose();
    focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgColor,

      appBar: AppBar(
        backgroundColor: mainColor,
        elevation: 0,

        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () {
            Navigator.pop(context);
          },
        ),

        title: const Text(
          "New Post",
          style: TextStyle(
            fontFamily: fontFamily,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),

        centerTitle: true,
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _headerCard(),
            const SizedBox(height: 15),
            _formCard(),
            const SizedBox(height: 15),
            _previewCard(),
            const SizedBox(height: 15),
            _descriptionCard(),
            const SizedBox(height: 80),
          ],
        ),
      ),

      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: mainColor,
        onPressed: loading
            ? null
            : () async {
                final success = await publish();

                if (!mounted) return;

                if (success) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text("Job published successfully"),
                      backgroundColor: Colors.green,
                    ),
                  );

                  Navigator.pop(context);
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text("Failed to publish job"),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
        icon: const Icon(Icons.send, color: Colors.white),
        label: Text(
          loading ? "Publishing..." : "Publish",
          style: const TextStyle(
            fontFamily: fontFamily,
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _headerCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [mainColor, Color(0xFF3E8E90)]),
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Post a New Job",
            style: TextStyle(
              fontSize: 20,
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontFamily: fontFamily,
            ),
          ),
          SizedBox(height: 5),
          Text(
            "Fill the details carefully to attract candidates",
            style: TextStyle(color: Colors.white70),
          ),
        ],
      ),
    );
  }

  Widget _formCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardStyle(),
      child: Column(
        children: [
          _field("Job Title", title, Icons.work),
          _field("Location", location, Icons.location_on),
          _field("Salary", salary, Icons.attach_money),
          _field("Employment Type", type, Icons.badge),
        ],
      ),
    );
  }

  Widget _previewCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: _cardStyle(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Live Preview",
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: mainColor,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 10),

          _previewRow("Title", title.text),
          _previewRow("Location", location.text),
          _previewRow("Salary", salary.text),
          _previewRow("Type", type.text),
        ],
      ),
    );
  }

  Widget _previewRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Text("$label: ", style: const TextStyle(fontWeight: FontWeight.bold)),
          Expanded(child: Text(value.isEmpty ? "..." : value)),
        ],
      ),
    );
  }

  Widget _descriptionCard() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: _cardStyle(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Job Description",
            style: TextStyle(fontWeight: FontWeight.bold, color: mainColor),
          ),
          const SizedBox(height: 10),

          SizedBox(
            height: 220,
            child: QuillEditor.basic(
              controller: quill,
              focusNode: focus,
              config: const QuillEditorConfig(
                placeholder: "Describe job requirements...",
                expands: true,
              ),
            ),
          ),

          const SizedBox(height: 10),

          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: mainColor),
            ),
            child: QuillSimpleToolbar(controller: quill),
          ),
        ],
      ),
    );
  }

  Widget _field(String hint, TextEditingController c, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: c,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          prefixIcon: Icon(icon, color: mainColor),
          hintText: hint,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Colors.transparent),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: mainColor, width: 2),
          ),
        ),
      ),
    );
  }

  BoxDecoration _cardStyle() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.05),
          blurRadius: 10,
          offset: const Offset(0, 5),
        ),
      ],
    );
  }
}
