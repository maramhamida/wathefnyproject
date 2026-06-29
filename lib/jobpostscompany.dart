import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'editjobcompany.dart';
import 'jobdetailscreen.dart';

const mainColor = Color(0xFF4CA6A8);
const bgColor = Color(0xFFEDF2EC);
const cardColor = Colors.white;
const fontFamily = 'JosefinSans';

class jobpostscompany extends StatefulWidget {
  final bool showOnlyClosed; // متغير الفلتر
  const jobpostscompany({super.key, this.showOnlyClosed = false});

  @override
  State<jobpostscompany> createState() => _CompanyJobsScreenState();
}

class _CompanyJobsScreenState extends State<jobpostscompany> {
  bool isLoading = true;
  List allJobs = [];

  @override
  void initState() {
    super.initState();
    fetchAllJobs();
  }

  Future<void> fetchAllJobs() async {
    setState(() => isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';

      final response = await http.get(
        Uri.parse("http://192.168.137.1:8000/api/company/all-jobs"),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        List fetchedJobs = data['jobs'] ?? [];

        if (widget.showOnlyClosed) {
          fetchedJobs = fetchedJobs
              .where((job) => job['status'] == 'closed')
              .toList();
        }

        setState(() {
          allJobs = fetchedJobs;
          isLoading = false;
        });
      } else {
        setState(() => isLoading = false);
      }
    } catch (e) {
      print("Error fetching all jobs: $e");
      setState(() => isLoading = false);
    }
  }

  Future<void> deleteJob(int jobId) async {
    bool confirm =
        await showDialog(
          context: context,
          builder: (context) => AlertDialog(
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

      final response = await http.delete(
        Uri.parse("http://10.9.1.39:8000/api/jobs/$jobId"),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Job deleted successfully!"),
            backgroundColor: Colors.green,
          ),
        );
        fetchAllJobs();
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

  Future<void> closeJob(int jobId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';

      final response = await http.post(
        Uri.parse("http://192.168.137.1:8000/api/jobs/$jobId/close"),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Job closed successfully!"),
            backgroundColor: Colors.green,
          ),
        );
        fetchAllJobs();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Failed to close job."),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      print("Error closing job: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgColor,

      appBar: AppBar(
        backgroundColor: mainColor,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),

        title: Text(
          widget.showOnlyClosed ? "Closed Jobs" : "Jobs",
          style: const TextStyle(
            fontFamily: fontFamily,
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Expanded(
            child: isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: mainColor),
                  )
                : allJobs.isEmpty
                ? const Center(child: Text("No jobs found."))
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: allJobs.length,
                    itemBuilder: (context, index) {
                      final job = allJobs[index];
                      return _buildJobCard(job, context);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildJobCard(Map job, BuildContext context) {
    bool isClosed = job['status'] == 'closed';

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => JobDetailsCompanyScreen(jobData: job),
          ),
        ).then((value) {
          if (value == true) fetchAllJobs();
        });
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 15),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isClosed ? Colors.grey.shade300 : bgColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.work,
                color: isClosed ? Colors.grey : mainColor,
                size: 28,
              ),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    job['title'] ?? "No Title",
                    style: TextStyle(
                      fontFamily: fontFamily,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      decoration: isClosed ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    job['employment_type'] ?? "Full Time",
                    style: const TextStyle(
                      fontFamily: fontFamily,
                      color: Colors.grey,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isClosed
                        ? "Closed"
                        : "${job['applicants_count'] ?? 0} Applicants",
                    style: TextStyle(
                      fontFamily: fontFamily,
                      color: isClosed ? Colors.red : mainColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert, color: Colors.grey),
              onSelected: (value) {
                if (value == 'edit') {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => EditJobCompanyScreen(jobData: job),
                    ),
                  ).then((val) {
                    if (val == true) fetchAllJobs();
                  });
                } else if (value == 'close') {
                  closeJob(job['id']);
                } else if (value == 'delete') {
                  deleteJob(job['id']);
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(Icons.edit, size: 18, color: mainColor),
                      SizedBox(width: 8),
                      Text("Edit"),
                    ],
                  ),
                ),
                if (!isClosed)
                  const PopupMenuItem(
                    value: 'close',
                    child: Row(
                      children: [
                        Icon(
                          Icons.check_circle_outline,
                          size: 18,
                          color: Colors.orange,
                        ),
                        SizedBox(width: 8),
                        Text("Close Job"),
                      ],
                    ),
                  ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete, size: 18, color: Colors.red),
                      SizedBox(width: 8),
                      Text("Delete"),
                    ],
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
