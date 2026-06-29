import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'CompanyApplicantsScreen.dart';
import 'add_jobcomppany.dart';
import 'companyprofilescreen.dart';
import 'employee.dart';
import 'jobpostscompany.dart';
import 'editjobcompany.dart';
import 'jobdetailscreen.dart';
import 'applicantcard.dart';

const mainColor = Color(0xFF4CA6A8);
const bgColor = Color(0xFFEDF2EC);
const cardColor = Colors.white70;
const fontFamily = 'JosefinSans';

class homescreen_company extends StatefulWidget {
  const homescreen_company({super.key});

  @override
  State<homescreen_company> createState() => _homescreen_companyState();
}

class _homescreen_companyState extends State<homescreen_company> {
  bool isLoading = true;
  String jobsCount = "0",
      applicantsCount = "0",
      employeesCount = "0",
      closedCount = "0";
  List recentJobs = [], recentApplicants = [];
  String? companyPhoto;

  @override
  void initState() {
    super.initState();
    fetchDashboardData();
  }

  Future<void> fetchDashboardData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';
      final response = await http.get(
        Uri.parse("http://192.168.137.1:8000/api/company/dashboard"),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          companyPhoto = data['company_photo'];
          final stats = data['stats'] ?? {};
          jobsCount = stats['jobs']?.toString() ?? "0";
          applicantsCount = stats['applicants']?.toString() ?? "0";
          employeesCount = stats['employees']?.toString() ?? "0";
          closedCount = stats['closed']?.toString() ?? "0";
          recentJobs = data['recent_jobs'] ?? [];
          recentApplicants = data['recent_applicants'] ?? [];
          isLoading = false;
        });
      } else {
        setState(() => isLoading = false);
      }
    } catch (e) {
      setState(() => isLoading = false);
    }
  }

  Future<void> deleteJob(int jobId) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token') ?? '';
    await http.delete(
      Uri.parse("http://192.168.137.1:8000/api/jobs/$jobId"),
      headers: {'Authorization': 'Bearer $token'},
    );
    fetchDashboardData();
  }

  Future<List> fetchEmployees() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token') ?? '';

    final response = await http.get(
      Uri.parse("http://192.168.137.1:8000/api/company/employees"),
      headers: {'Authorization': 'Bearer $token', 'Accept': 'application/json'},
    );

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      return data['data'];
    } else {
      return [];
    }
  }

  Future<void> closeJob(int jobId) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token') ?? '';
    await http.post(
      Uri.parse("http://192.168.137.1:8000/api/jobs/$jobId/close"),
      headers: {'Authorization': 'Bearer $token'},
    );
    fetchDashboardData();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: isLoading
            ? const Center(child: CircularProgressIndicator(color: mainColor))
            : RefreshIndicator(
                color: mainColor,
                onRefresh: fetchDashboardData,
                child: SingleChildScrollView(
                  physics:
                      const AlwaysScrollableScrollPhysics(), // 👈 تفعيل السحب للتحديث دائماً حتى لو كانت القائمة قصيرة
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // الهيدر
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Padding(
                            padding: EdgeInsets.all(8.0),
                            child: Text(
                              "Home",
                              style: TextStyle(
                                fontFamily: fontFamily,
                                fontSize: 26,
                                fontWeight: FontWeight.bold,
                                color: mainColor,
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const companyprofilescreen(),
                                ),
                              );
                              fetchDashboardData(); // تحديث البيانات فور العودة من الملف الشخصي
                            },
                            child: CircleAvatar(
                              radius: 22,
                              backgroundColor: Colors.white,
                              backgroundImage:
                                  (companyPhoto != null &&
                                      companyPhoto!.isNotEmpty)
                                  ? NetworkImage(
                                      companyPhoto!.startsWith('http')
                                          ? "$companyPhoto?t=${DateTime.now().millisecondsSinceEpoch}"
                                          : "http://192.168.137.1:8000/storage/$companyPhoto?t=${DateTime.now().millisecondsSinceEpoch}",
                                    )
                                  : null,
                              child:
                                  (companyPhoto == null ||
                                      companyPhoto!.isEmpty)
                                  ? const Icon(Icons.person, color: mainColor)
                                  : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // الكارد الترحيبي
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(30),
                        decoration: BoxDecoration(
                          color: mainColor,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Welcome Back 👋",
                              style: TextStyle(
                                fontFamily: fontFamily,
                                color: Colors.white,
                                fontSize: 16,
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              "Company Dashboard",
                              style: TextStyle(
                                fontFamily: fontFamily,
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Overview
                      const Text(
                        "Overview",
                        style: TextStyle(
                          fontFamily: fontFamily,
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 15),
                      Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: _buildStatCard(
                                  jobsCount,
                                  "Jobs",
                                  Icons.work,
                                  () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const jobpostscompany(
                                        showOnlyClosed: false,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _buildStatCard(
                                  applicantsCount,
                                  "Applicants",
                                  Icons.people,
                                  () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            const CompanyApplicantsScreen(),
                                      ),
                                    ).then((_) => fetchDashboardData());
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: _buildStatCard(
                                  employeesCount,
                                  "Employees",
                                  Icons.badge,
                                  () async {
                                    final employees = await fetchEmployees();

                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => EmployeesScreen(
                                          employees: employees,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _buildStatCard(
                                  closedCount,
                                  "Closed",
                                  Icons.check_circle,
                                  () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const jobpostscompany(
                                        showOnlyClosed: true,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),

                      const SizedBox(height: 25),
                      ElevatedButton.icon(
                        onPressed: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const AddJobPostScreen(),
                            ),
                          );
                          fetchDashboardData();
                        },
                        icon: const Icon(Icons.add, color: Colors.white),
                        label: const Text(
                          "Add New Job",
                          style: TextStyle(
                            fontFamily: fontFamily,
                            color: Colors.white,
                            fontSize: 18,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: mainColor,
                          minimumSize: const Size(double.infinity, 55),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(40),
                          ),
                        ),
                      ),

                      const SizedBox(height: 25),
                      const Text(
                        "Recent Jobs",
                        style: TextStyle(
                          fontFamily: fontFamily,
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 10),
                      recentJobs.isEmpty
                          ? const Text(
                              "No jobs posted yet.",
                              style: TextStyle(color: Colors.grey),
                            )
                          : ListView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: recentJobs.length,
                              itemBuilder: (context, index) =>
                                  _buildRecentJobCard(recentJobs[index]),
                            ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildStatCard(
    String number,
    String title,
    IconData icon, [
    VoidCallback? onTap,
  ]) => GestureDetector(
    onTap: onTap,
    child: Container(
      height: 110,
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(17),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: mainColor),
          Text(
            number,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          Text(title),
        ],
      ),
    ),
  );

  Widget _buildRecentJobCard(Map job) {
    bool isClosed = job['status'] == 'closed';
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => JobDetailsCompanyScreen(jobData: job),
        ),
      ).then((_) => fetchDashboardData()),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8),
          ],
        ),
        child: Row(
          children: [
            Icon(
              Icons.work,
              color: isClosed ? Colors.grey : mainColor,
              size: 28,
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
                      fontWeight: FontWeight.bold,
                      decoration: isClosed ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  Text(
                    isClosed
                        ? "Closed"
                        : "${job['applicants_count'] ?? 0} Applicants",
                    style: TextStyle(
                      color: isClosed ? Colors.red : mainColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
