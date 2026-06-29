import 'dart:convert';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:watheni/profilejobseeker.dart';
import 'jobdetailscreen.dart';
import 'login_screen.dart';

const mainColor = Color(0xFF4CA6A8);
const bgColor = Color(0xFFFAFAFA);
const fontFamily = 'JosefinSans';

class JobSeekerHomeScreen extends StatefulWidget {
  const JobSeekerHomeScreen({Key? key}) : super(key: key);

  @override
  State<JobSeekerHomeScreen> createState() => _JobSeekerHomeScreenState();
}

class _JobSeekerHomeScreenState extends State<JobSeekerHomeScreen> {
  String selectedQuickFilter = 'All';
  List<dynamic> jobs = [];
  bool isLoading = true;
  Timer? _timer;

  int _selectedIndex = 0;

  List<Map<String, dynamic>> savedJobs = [];

  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    loadSavedJobs();
    fetchUserProfile();

    fetchJobs(filter: selectedQuickFilter, searchText: _searchController.text);
    fetchApplications();
    _timer = Timer.periodic(const Duration(seconds: 10), (timer) {
      fetchJobs(
        filter: selectedQuickFilter,
        searchText: _searchController.text,
        isSilent: true,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  List<dynamic> myApplications = [];

  Future<void> fetchApplications() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';

      final response = await http.get(
        Uri.parse("http://192.168.137.1:8000/api/applications"),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );
      print("Applications Status Code: ${response.statusCode}");
      print("Applications Response Body: ${response.body}");
      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        setState(() {
          myApplications = decoded['data'] ?? decoded;
        });
      }
    } catch (e) {
      print("Error fetching applications: $e");
    }
  }

  Map<String, dynamic>? userProfile;

  Future<void> fetchUserProfile() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';

      final response = await http.get(
        Uri.parse("http://192.168.137.1:8000/api/user"),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        setState(() {
          userProfile = json.decode(response.body);
        });
      }
    } catch (e) {
      print("Error fetching profile: $e");
    }
  }

  Future<void> toggleSaveJob(Map<String, dynamic> job) async {
    final prefs = await SharedPreferences.getInstance();

    setState(() {
      bool isAlreadySaved = savedJobs.any(
        (savedJob) => savedJob['id'] == job['id'],
      );

      if (isAlreadySaved) {
        savedJobs.removeWhere((savedJob) => savedJob['id'] == job['id']);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Job removed from saved list'),
            duration: Duration(milliseconds: 500),
          ),
        );
      } else {
        savedJobs.add(job);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Job saved successfully!'),
            backgroundColor: Colors.green,
            duration: Duration(milliseconds: 500),
          ),
        );
      }

      try {
        prefs.setString('saved_jobs_list', json.encode(savedJobs));
      } catch (e) {
        print("Error saving: $e");
      }
    });
  }

  Future<void> loadSavedJobs() async {
    final prefs = await SharedPreferences.getInstance();
    String? savedData = prefs.getString('saved_jobs_list');

    if (savedData != null && savedData.isNotEmpty) {
      try {
        setState(() {
          List<dynamic> decodedList = json.decode(savedData);
          savedJobs = decodedList
              .map((item) => Map<String, dynamic>.from(item))
              .toList();
        });
      } catch (e) {
        print("Data error, resetting list: $e");
        await prefs.remove('saved_jobs_list');
        setState(() {
          savedJobs = [];
        });
      }
    }
  }

  Future<void> fetchJobs({
    String filter = 'All',
    String searchText = '',
    bool isSilent = false,
  }) async {
    if (!isSilent) setState(() => isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';

      String url = "http://192.168.137.1:8000/api/jobs?filter=$filter";
      if (searchText.isNotEmpty) url += "&search=$searchText";

      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        setState(() {
          jobs = decoded['data'] ?? decoded;
          isLoading = false;
        });
      } else {
        if (!isSilent) setState(() => isLoading = false);
      }
    } catch (e) {
      if (!isSilent) setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEDF2EC),

      appBar: _selectedIndex == 1
          ? AppBar(
              backgroundColor: mainColor,
              elevation: 0,
              leading: IconButton(
                icon: const Icon(
                  Icons.arrow_back_ios,
                  color: Colors.white,
                  size: 20,
                ),
                onPressed: () {
                  setState(() {
                    _selectedIndex = 0;
                  });
                },
              ),
              title: const Text(
                "My Saved Jobs",
                style: TextStyle(
                  fontFamily: fontFamily,
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              centerTitle: true,
            )
          : null,

      body: SafeArea(
        top: _selectedIndex != 1,
        child: IndexedStack(
          index: _selectedIndex == 2 ? 0 : _selectedIndex,
          children: [
            _buildHomeAndSearchTab(),
            _buildSavedJobsTab(),
            const SizedBox.shrink(),
            _buildApplicationsTab(),
            JobSeekerProfileScreen(),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNavigationBar(),
    );
  }

  Widget _buildHomeAndSearchTab() {
    return RefreshIndicator(
      color: mainColor,
      onRefresh: () => fetchJobs(
        filter: selectedQuickFilter,
        searchText: _searchController.text,
      ),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Greeting Ali',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey[600],
                        fontFamily: fontFamily,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Time to find that job',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                        fontFamily: fontFamily,
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.notifications_none,
                        color: mainColor,
                      ),
                      onPressed: () {},
                    ),
                    IconButton(
                      icon: const Icon(Icons.menu, color: Colors.black87),
                      onPressed: () {},
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),

            Row(
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(25),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: TextField(
                      controller: _searchController,
                      focusNode: _searchFocusNode,
                      onChanged: (val) {
                        fetchJobs(
                          filter: selectedQuickFilter,
                          searchText: val,
                          isSilent: true,
                        );
                      },
                      decoration: const InputDecoration(
                        hintText: 'Job title, keywords, company',
                        prefixIcon: Icon(Icons.search, color: Colors.grey),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: mainColor, width: 1.5),
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.tune, color: mainColor),
                    onPressed: () {},
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF62B6B6),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'see how you can\nfind a Job quickly',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            height: 1.3,
                            fontFamily: fontFamily,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: () {},
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: mainColor,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Text(
                            'Read more',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Container(
                      height: 90,
                      alignment: Alignment.bottomCenter,
                      child: const Icon(
                        Icons.person,
                        size: 80,
                        color: Colors.white70,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            const Text(
              'Quick Filters',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
                fontFamily: fontFamily,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                children: [
                  _buildFilterChip('All'),
                  _buildFilterChip('Remote'),
                  _buildFilterChip('Full Time'),
                  _buildFilterChip('Senior'),
                ],
              ),
            ),
            const SizedBox(height: 24),

            const Text(
              'Recent Jobs',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
                fontFamily: fontFamily,
              ),
            ),
            const SizedBox(height: 8),

            isLoading
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(
                      child: CircularProgressIndicator(color: mainColor),
                    ),
                  )
                : jobs.isEmpty
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(
                      child: Text(
                        "No jobs found.",
                        style: TextStyle(color: Colors.grey, fontSize: 16),
                      ),
                    ),
                  )
                : ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: jobs.length,
                    itemBuilder: (context, index) {
                      final job = jobs[index];
                      bool isSaved = savedJobs.any(
                        (savedJob) => savedJob['id'] == job['id'],
                      );

                      return GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => JobDetailsCompanyScreen(
                                jobData: job,
                                isJobSeeker: true,
                              ),
                            ),
                          );
                        },
                        child: JobCard(
                          title: job['title'] ?? 'Unknown Title',
                          company: job['company_name'] ?? 'Company',
                          location: job['location'] ?? 'Unknown',
                          jobType: job['employment_type'] ?? 'Full Time',
                          salary: job['salary'] ?? 'N/A',
                          postedTime: job['created_at'] ?? 'Just now',
                          isSaved: isSaved,
                          onSaveTap: () => toggleSaveJob(job),
                        ),
                      );
                    },
                  ),
          ],
        ),
      ),
    );
  }

  Widget _buildSavedJobsTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: savedJobs.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.bookmark_border,
                        size: 80,
                        color: Colors.grey.shade400,
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        "No saved jobs yet",
                        style: TextStyle(
                          fontSize: 18,
                          color: Colors.grey,
                          fontFamily: fontFamily,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 16.0,
                  ),
                  itemCount: savedJobs.length,
                  itemBuilder: (context, index) {
                    final job = savedJobs[index];
                    return GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => JobDetailsCompanyScreen(
                              jobData: job,
                              isJobSeeker: true,
                            ),
                          ),
                        );
                      },
                      child: JobCard(
                        title: job['title'] ?? 'Unknown Title',
                        company: job['company_name'] ?? 'Company',
                        location: job['location'] ?? 'Unknown',
                        jobType: job['employment_type'] ?? 'Full Time',
                        salary: job['salary'] ?? 'N/A',
                        postedTime: job['created_at'] ?? 'Just now',
                        isSaved: true,
                        onSaveTap: () => toggleSaveJob(job),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildApplicationsTab() {
    return Scaffold(
      backgroundColor: const Color(0xFFEDF2EC),
      appBar: AppBar(
        backgroundColor: mainColor,
        elevation: 0,

        automaticallyImplyLeading: false,
        title: const Text(
          "My Applications",
          style: TextStyle(
            fontFamily: fontFamily,
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        centerTitle: true,
      ),
      body: RefreshIndicator(
        color: mainColor,
        onRefresh: () async {
          await fetchApplications();
        },
        child: myApplications.isEmpty
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  SizedBox(height: MediaQuery.of(context).size.height * 0.25),
                  Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.work_outline,
                          size: 80,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          "No applications yet",
                          style: TextStyle(
                            fontSize: 18,
                            color: Colors.grey,
                            fontFamily: fontFamily,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              )
            : ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16.0,
                  vertical: 14.0,
                ),
                itemCount: myApplications.length,
                itemBuilder: (context, index) {
                  final app = myApplications[index];

                  Color statusBgColor = Colors.orange.withOpacity(0.1);
                  Color statusTextColor = Colors.orange;
                  String statusText = "Pending";

                  if (app['status'] == 'accepted') {
                    statusBgColor = Colors.green.withOpacity(0.1);
                    statusTextColor = Colors.green;
                    statusText = "Accepted";
                  } else if (app['status'] == 'rejected') {
                    statusBgColor = Colors.red.withOpacity(0.1);
                    statusTextColor = Colors.red;
                    statusText = "Rejected";
                  }

                  return Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.03),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 45,
                              height: 45,
                              decoration: BoxDecoration(
                                color: mainColor.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Center(
                                child: Icon(
                                  Icons.business,
                                  color: mainColor,
                                  size: 24,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    app['job_title'] ?? 'Unknown Title',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.black87,
                                      fontFamily: fontFamily,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: statusBgColor,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      statusText,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: statusTextColor,
                                        fontWeight: FontWeight.bold,
                                        fontFamily: fontFamily,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: const Color(0xFF62B6B6).withOpacity(0.1),
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                "${app['ats_score']}%",
                                style: const TextStyle(
                                  color: Color(0xFF62B6B6),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              app['created_at'] != null
                                  ? "Applied recently"
                                  : "Just now",
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[400],
                              ),
                            ),
                            const Text(
                              "ATS Match",
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey,
                                fontFamily: fontFamily,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
      ),
    );
  }

  Widget _buildFilterChip(String label) {
    bool isSelected = selectedQuickFilter == label;
    return GestureDetector(
      onTap: () {
        if (!isSelected) {
          setState(() {
            selectedQuickFilter = label;
          });
          fetchJobs(filter: label, searchText: _searchController.text);
        }
      },
      child: Container(
        margin: const EdgeInsets.only(right: 10),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? mainColor : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? mainColor : Colors.grey.shade300,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? Colors.white : Colors.black54,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomNavigationBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(30),
          topRight: Radius.circular(30),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade200,
            blurRadius: 10,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildNavItem(Icons.home, 'Home', 0),
            _buildNavItem(Icons.bookmark_border, 'My Jobs', 1),

            GestureDetector(
              onTap: () {
                setState(() => _selectedIndex = 2);
                Future.delayed(const Duration(milliseconds: 100), () {
                  FocusScope.of(context).requestFocus(_searchFocusNode);
                });
              },
              child: CircleAvatar(
                radius: 26,
                backgroundColor: _selectedIndex == 2
                    ? mainColor
                    : Colors.grey.shade400,
                child: const Icon(Icons.search, color: Colors.white, size: 28),
              ),
            ),

            _buildNavItem(Icons.work_outline, 'Applications', 3),
            _buildNavItem(Icons.person_outline, 'Profile', 4),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileCard({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: ListTile(
        leading: Icon(icon, color: mainColor),
        title: Text(title),
        subtitle: Text(value),
      ),
    );
  }

  Widget _buildNavItem(IconData icon, String label, int index) {
    bool isActive = _selectedIndex == index;
    return GestureDetector(
      onTap: () {
        if (index == 4) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const JobSeekerProfileScreen(),
            ),
          );
          return;
        }

        setState(() {
          _selectedIndex = index;
          if (index != 2) _searchFocusNode.unfocus();
          if (index == 1) {
            loadSavedJobs();
          }
        });
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: isActive ? mainColor : Colors.grey.shade600,
            size: 26,
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: isActive ? mainColor : Colors.grey.shade600,
            ),
          ),
        ],
      ),
    );
  }
}

class JobCard extends StatelessWidget {
  final String title;
  final String company;
  final String location;
  final String jobType;
  final String postedTime;
  final String salary;
  final bool isSaved;
  final VoidCallback? onSaveTap;

  const JobCard({
    Key? key,
    required this.title,
    required this.company,
    required this.location,
    required this.jobType,
    required this.postedTime,
    required this.salary,
    this.isSaved = false,
    this.onSaveTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 45,
                height: 45,
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    company.isNotEmpty ? company[0].toUpperCase() : 'C',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: mainColor,
                      fontSize: 18,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                        fontFamily: fontFamily,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$company • $location',
                      style: TextStyle(fontSize: 13, color: Colors.grey[500]),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onSaveTap,
                icon: Icon(
                  isSaved ? Icons.bookmark : Icons.bookmark_border,
                  color: mainColor,
                  size: 28,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(spacing: 8, runSpacing: 4, children: [_buildTag(jobType)]),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                postedTime,
                style: TextStyle(fontSize: 12, color: Colors.grey[400]),
              ),
              Text(
                'Salary: $salary',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: mainColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTag(String text) {
    if (text.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          color: Colors.grey[600],
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Color getStatusColor(String status) {
    switch (status) {
      case 'accepted':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      default:
        return Colors.orange; // للـ pending
    }
  }
}
