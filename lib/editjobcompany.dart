import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

const mainColor = Color(0xFF4CA6A8);
const bgColor = Color(0xFFEDF2EC);
const fontFamily = 'JosefinSans';

class EditJobCompanyScreen extends StatefulWidget {
  final Map jobData;

  const EditJobCompanyScreen({super.key, required this.jobData});

  @override
  State<EditJobCompanyScreen> createState() => _EditJobCompanyScreenState();
}

class _EditJobCompanyScreenState extends State<EditJobCompanyScreen> {
  final title = TextEditingController();
  final location = TextEditingController();
  final salary = TextEditingController();
  final type = TextEditingController();

  late QuillController quill;
  final FocusNode focus = FocusNode();

  bool loading = false;

  @override
  void initState() {
    super.initState();
    title.text = widget.jobData['title'] ?? '';
    location.text = widget.jobData['location'] ?? '';
    salary.text = widget.jobData['salary'] ?? '';
    type.text = widget.jobData['employment_type'] ?? '';

    String oldDescription = widget.jobData['description'] ?? '';
    final doc = Document();
    if (oldDescription.isNotEmpty) {
      doc.insert(0, oldDescription);
    }
    quill = QuillController(
      document: doc,
      selection: const TextSelection.collapsed(offset: 0),
    );
  }

  Future<bool> updateJob() async {
    if (title.text.isEmpty || location.text.isEmpty) return false;

    setState(() => loading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';
      final jobId = widget.jobData['id'];

      final response = await http.put(
        Uri.parse("http://192.168.137.1:8000/api/jobs/$jobId"),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          "title": title.text,
          "location": location.text,
          "salary": salary.text,
          "employment_type": type.text,
          "description": quill.document.toPlainText().trim(),
        }),
      );

      setState(() => loading = false);

      return response.statusCode == 200;
    } catch (e) {
      print("Error updating job: $e");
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
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          "Edit Post",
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
                final success = await updateJob();

                if (!mounted) return;

                if (success) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text("Job updated successfully"),
                      backgroundColor: Colors.green,
                    ),
                  );
                  Navigator.pop(context, true);
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text("Failed to update job"),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
        icon: const Icon(Icons.save, color: Colors.white),
        label: Text(
          loading ? "Saving..." : "Save Changes",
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
            "Update Job Details",
            style: TextStyle(
              fontSize: 20,
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontFamily: fontFamily,
            ),
          ),
          SizedBox(height: 5),
          Text(
            "Modify the fields below to update your job post",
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
