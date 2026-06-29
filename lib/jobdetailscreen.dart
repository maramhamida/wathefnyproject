import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:file_picker/file_picker.dart';
import 'package:watheni/upload_cv.dart';

import 'editjobcompany.dart';

const mainColor = Color(0xFF4CA6A8);
const bgColor = Color(0xFFEDF2EC); // نفس لون خلفية شاشة التعديل
const fontFamily = 'JosefinSans';

class JobDetailsCompanyScreen extends StatefulWidget {
  final Map jobData;
  final bool isJobSeeker;

  const JobDetailsCompanyScreen({
    super.key,
    required this.jobData,
    this.isJobSeeker = false,
  });

  @override
  State<JobDetailsCompanyScreen> createState() =>
      _JobDetailsCompanyScreenState();
}

class _JobDetailsCompanyScreenState extends State<JobDetailsCompanyScreen> {
  bool isApplying = false;

  Future<void> _deleteJob() async {
    bool confirm =
        await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            title: const Text(
              "Delete Job",
              style: TextStyle(
                fontFamily: fontFamily,
                fontWeight: FontWeight.bold,
              ),
            ),
            content: const Text(
              "Are you sure you want to delete this job?",
              style: TextStyle(fontFamily: fontFamily),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text(
                  "Cancel",
                  style: TextStyle(color: Colors.grey),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text(
                  "Delete",
                  style: TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ) ??
        false;

    if (!confirm) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';
      final jobId = widget.jobData['id'];

      final response = await http.delete(
        Uri.parse("http://192.168.137.1:8000/api/jobs/$jobId"),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Job deleted successfully!"),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Failed to delete job."),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      print("Error deleting job: $e");
    }
  }

  Future<void> applyForJob() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'doc', 'docx'],
    );

    if (result == null) return;

    setState(() => isApplying = true);

    try {
      File file = File(result.files.single.path!);
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';

      var request = http.MultipartRequest(
        "POST",
        Uri.parse(
          "http://192.168.137.1:8000/api/jobs/${widget.jobData['id']}/apply",
        ),
      );

      request.headers.addAll({
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      });

      request.files.add(await http.MultipartFile.fromPath('cv', file.path));

      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        int score = decoded['ats_score'] ?? 0;
        _showSuccessDialog(score);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Failed to apply, please try again."),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      print("Error applying: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Server connection error"),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => isApplying = false);
    }
  }

  void _showSuccessDialog(int score) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        contentPadding: const EdgeInsets.all(24),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle, color: mainColor, size: 60),
            const SizedBox(height: 16),
            const Text(
              'Congratulations !!',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
                fontFamily: fontFamily,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Your application has been\nsubmitted successfully',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: Colors.black54,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: mainColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'ATS Match Score: $score%',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: mainColor,
                ),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: mainColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.pop(context);
                },
                child: const Text(
                  'Home',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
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

  // ================= WIDGET: الهيدر بالتدرج اللوني =================
  Widget _headerCard(bool isClosed) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: isClosed
            ? const LinearGradient(colors: [Colors.grey, Color(0xFF9E9E9E)])
            : const LinearGradient(colors: [mainColor, Color(0xFF3E8E90)]),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: isClosed
                ? Colors.grey.withOpacity(0.3)
                : mainColor.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: Text(
              widget.jobData['company_name'] != null
                  ? widget.jobData['company_name'][0].toUpperCase()
                  : 'C',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: isClosed ? Colors.grey : mainColor,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.jobData['title'] ?? 'Job Title',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    fontFamily: fontFamily,
                    color: Colors.white,
                    decoration: isClosed ? TextDecoration.lineThrough : null,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  "Company: ${widget.jobData['company_name'] ?? 'Creative Minds'}",
                  style: const TextStyle(
                    color: Colors.white70,
                    fontFamily: fontFamily,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: mainColor, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Colors.grey,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 15,
                    color: Colors.black87,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    bool isClosed = widget.jobData['status'] == 'closed';

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: mainColor,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          "Job Details",
          style: TextStyle(
            fontFamily: fontFamily,
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _headerCard(isClosed),
            const SizedBox(height: 16),

            // كارد About Us
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: _cardStyle(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.info_outline, color: mainColor),
                      SizedBox(width: 8),
                      Text(
                        "About The Job",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: mainColor,
                          fontFamily: fontFamily,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    widget.jobData['description'] ?? 'No description provided.',
                    style: const TextStyle(
                      height: 1.6,
                      color: Colors.black87,
                      fontFamily: fontFamily,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: _cardStyle(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.list_alt, color: mainColor),
                      SizedBox(width: 8),
                      Text(
                        "Job Details",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: mainColor,
                          fontFamily: fontFamily,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _buildDetailRow(
                    'Location',
                    widget.jobData['location'] ?? 'N/A',
                    Icons.location_on,
                  ),
                  _buildDetailRow(
                    'Employment Type',
                    widget.jobData['employment_type'] ?? 'N/A',
                    Icons.work,
                  ),
                  _buildDetailRow(
                    'Salary',
                    widget.jobData['salary'] ?? 'To be determined',
                    Icons.attach_money,
                  ),
                  _buildDetailRow(
                    'Posted',
                    widget.jobData['created_at'] ?? 'Recently',
                    Icons.access_time,
                  ),

                  if (!widget.isJobSeeker) ...[
                    const Divider(height: 30),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              "Applicants",
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              "${widget.jobData['applicants_count'] ?? 0} applied",
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                        OutlinedButton.icon(
                          onPressed: () {
                            /* توجيه لصفحة عرض المتقدمين */
                          },
                          icon: const Icon(
                            Icons.people,
                            color: mainColor,
                            size: 18,
                          ),
                          label: const Text(
                            "View",
                            style: TextStyle(
                              color: mainColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: mainColor),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 100),
          ],
        ),
      ),

      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: widget.isJobSeeker
            ? SizedBox(
                width: double.infinity,
                child: FloatingActionButton.extended(
                  backgroundColor: isClosed ? Colors.grey : mainColor,
                  onPressed: isClosed
                      ? null
                      : () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  UploadCVScreen(jobData: widget.jobData),
                            ),
                          );
                        },
                  icon: isApplying
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : Icon(
                          isClosed ? Icons.block : Icons.upload_file,
                          color: Colors.white,
                        ),
                  label: Text(
                    isClosed ? 'Job Closed' : 'Apply Now',
                    style: const TextStyle(
                      fontFamily: fontFamily,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
              )
            : Row(
                children: [
                  Expanded(
                    child: FloatingActionButton.extended(
                      heroTag: "btn1",
                      backgroundColor: Colors.white,
                      onPressed: _deleteJob,
                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                      label: const Text(
                        "Delete",
                        style: TextStyle(
                          color: Colors.red,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FloatingActionButton.extended(
                      heroTag: "btn2",
                      backgroundColor: mainColor,
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                EditJobCompanyScreen(jobData: widget.jobData),
                          ),
                        ).then((value) {
                          if (value == true) Navigator.pop(context, true);
                        });
                      },
                      icon: const Icon(Icons.edit, color: Colors.white),
                      label: const Text(
                        "Edit",
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
