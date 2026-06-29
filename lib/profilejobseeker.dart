import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'changepassword.dart';
import 'login_screen.dart'; // تأكدي من مسار شاشة تسجيل الدخول

const mainColor = Color(0xFF4CA6A8);
const bgColor = Color(0xFFEDF2EC);

class JobSeekerProfileScreen extends StatefulWidget {
  const JobSeekerProfileScreen({super.key});

  @override
  State<JobSeekerProfileScreen> createState() => _JobSeekerProfileScreenState();
}

class _JobSeekerProfileScreenState extends State<JobSeekerProfileScreen> {
  Map<String, dynamic>? userData;
  bool isLoading = true;
  bool isDarkMode = false;

  @override
  void initState() {
    super.initState();
    _fetchProfile();
  }

  // دالة تسجيل الخروج
  Future<void> _logout() async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) =>
          const Center(child: CircularProgressIndicator(color: mainColor)),
    );

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    if (token != null) {
      try {
        await http.post(
          Uri.parse("http://192.168.137.1:8000/api/logout"),
          headers: {
            'Authorization': 'Bearer $token',
            'Accept': 'application/json',
          },
        );
      } catch (e) {
        debugPrint("Logout error: $e");
      }
    }

    await prefs.remove('token');
    await prefs.clear();

    if (mounted) {
      Navigator.pop(context);
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => const LoginScreen()),
        (Route<dynamic> route) => false,
      );
    }
  }

  // جلب بيانات الباحث عن عمل

  Future<void> _fetchProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    try {
      print("====== بدء جلب بيانات البروفايل ======"); // عشان نتبع
      final response = await http
          .get(
            Uri.parse("http://192.168.137.1:8000/api/jobseeker/profile"),
            headers: {
              'Authorization': 'Bearer $token',
              'Accept': 'application/json',
            },
          )
          .timeout(
            const Duration(seconds: 10),
          ); // راح يوقف تحميل بعد 10 ثواني إذا مافي رد

      print("Profile Status Code: ${response.statusCode}");
      print("Profile Response Body: ${response.body}");

      if (response.statusCode == 200) {
        if (mounted) {
          setState(() {
            userData =
                json.decode(response.body)['data'] ??
                json.decode(response.body);
            isLoading = false;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            isLoading = false;
          });
        }
      }
    } catch (e) {
      print("====== حدث خطأ أثناء الجلب ======");
      print(e.toString());
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  // رفع الصورة
  Future<bool> _uploadImage(File imageFile) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    var request = http.MultipartRequest(
      "POST",
      Uri.parse("http://192.168.137.1:8000/api/jobseeker/update-photo"),
    );

    request.headers['Authorization'] = 'Bearer $token';
    request.headers['Accept'] = 'application/json';
    request.files.add(
      await http.MultipartFile.fromPath('photo', imageFile.path),
    );

    var response = await request.send();
    if (response.statusCode == 200) {
      await _fetchProfile();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Photo updated successfully!")),
        );
      }
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(
        backgroundColor: bgColor,
        body: Center(child: CircularProgressIndicator(color: mainColor)),
      );
    }

    if (userData == null) {
      return const Scaffold(
        backgroundColor: bgColor,
        body: Center(child: Text("Failed to load profile data.")),
      );
    }

    return Scaffold(
      backgroundColor: bgColor,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 250,
            pinned: true,
            automaticallyImplyLeading: false,
            backgroundColor: mainColor,
            title: Text(
              userData!['user']?['name'] ?? "My Profile",
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),

            leading: IconButton(
              icon: const Icon(
                Icons.arrow_back_ios,
                color: Colors.white,
                size: 20,
              ),
              onPressed: () => Navigator.pop(context),
            ),

            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [mainColor, Color(0xFF337D7F)],
                  ),
                ),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 40),
                    child: _ImageHeader(
                      imageUrl: userData!['photo'] != null
                          ? "http://192.168.137.1:8000/storage/${userData!['photo']}"
                          : null,
                      onImagePicked: _uploadImage,
                    ),
                  ),
                ),
              ),
            ),
          ),
          SliverList(
            delegate: SliverChildListDelegate([
              const SizedBox(height: 20),

              _EditableSection("Major", "major", userData!['major'] ?? ""),
              _EditableSection(
                "Experience Area",
                "experience_area",
                userData!['experience_area'] ?? "",
              ),
              _EditableSection(
                "About Me",
                "about_me",
                userData!['about_me'] ?? "",
              ),

              if (userData!['id_number'] != null)
                Container(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.6),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "ID Number",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.grey,
                        ),
                      ),
                      Text(
                        userData!['id_number'],
                        style: const TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                ),

              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                child: Text(
                  "Settings",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
              ),

              _buildSettingTile(Icons.lock, "Change Password", () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ChangePasswordScreen(),
                  ),
                );
              }),
              SwitchListTile(
                secondary: const Icon(Icons.dark_mode, color: mainColor),
                title: const Text("Dark Mode"),
                value: isDarkMode,
                onChanged: (val) => setState(() => isDarkMode = val),
              ),
              _buildSettingTile(
                Icons.logout,
                "Logout",
                _logout,
                isLogout: true,
              ),
              const SizedBox(height: 100),
            ]),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingTile(
    IconData icon,
    String title,
    VoidCallback onTap, {
    bool isLogout = false,
  }) {
    return ListTile(
      leading: Icon(icon, color: isLogout ? Colors.red : mainColor),
      title: Text(
        title,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          color: isLogout ? Colors.red : Colors.black87,
        ),
      ),
      onTap: onTap,
    );
  }
}

class _ImageHeader extends StatefulWidget {
  final String? imageUrl;
  final Future<bool> Function(File) onImagePicked;

  const _ImageHeader({this.imageUrl, required this.onImagePicked});

  @override
  State<_ImageHeader> createState() => _ImageHeaderState();
}

class _ImageHeaderState extends State<_ImageHeader> {
  File? _tempImage;
  bool _isPending = false;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.bottomRight,
      children: [
        CircleAvatar(
          key: ValueKey(widget.imageUrl),
          radius: 55,
          backgroundColor: Colors.white,
          // عرض الصورة من الجهاز إذا تم اختيارها، وإلا نعرضها من الداتا بيز
          backgroundImage: _tempImage != null
              ? FileImage(_tempImage!) as ImageProvider
              : (widget.imageUrl != null
                    ? NetworkImage(
                        widget.imageUrl! +
                            "?t=${DateTime.now().millisecondsSinceEpoch}",
                      )
                    : null),
          child: (_tempImage == null && widget.imageUrl == null)
              ? const Icon(Icons.person, size: 50, color: mainColor)
              : null,
        ),
        GestureDetector(
          onTap: () async {
            if (_isPending && _tempImage != null) {
              bool success = await widget.onImagePicked(_tempImage!);
              if (success) {
                setState(() {
                  _isPending = false;
                  _tempImage = null;
                });
              }
            } else {
              final picked = await ImagePicker().pickImage(
                source: ImageSource.gallery,
              );
              if (picked != null) {
                setState(() {
                  _tempImage = File(picked.path);
                  _isPending = true;
                });
              }
            }
          },
          child: CircleAvatar(
            radius: 18,
            backgroundColor: _isPending ? const Color(0xFF337D7F) : mainColor,
            child: Icon(
              _isPending ? Icons.check : Icons.edit,
              color: Colors.white,
              size: 20,
            ),
          ),
        ),
      ],
    );
  }
}

class _EditableSection extends StatefulWidget {
  final String title;
  final String fieldName;
  final String initialValue;

  const _EditableSection(this.title, this.fieldName, this.initialValue);

  @override
  State<_EditableSection> createState() => _EditableSectionState();
}

class _EditableSectionState extends State<_EditableSection> {
  bool isEditing = false;
  late TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  Future<void> _updateProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    try {
      await http.put(
        Uri.parse("http://192.168.137.1:8000/api/jobseeker/update"),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: json.encode({widget.fieldName: _controller.text}),
      );
    } catch (e) {
      debugPrint("Update error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                widget.title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: mainColor,
                ),
              ),
              IconButton(
                icon: Icon(
                  isEditing ? Icons.check_circle : Icons.edit,
                  color: isEditing ? const Color(0xFF337D7F) : mainColor,
                  size: 24,
                ),
                onPressed: () {
                  if (isEditing && _controller.text != widget.initialValue) {
                    _updateProfile();
                  }
                  setState(() => isEditing = !isEditing);
                },
              ),
            ],
          ),
          isEditing
              ? TextField(
                  controller: _controller,
                  maxLines: null,
                  autofocus: true,
                  decoration: const InputDecoration(
                    border: UnderlineInputBorder(
                      borderSide: BorderSide(color: mainColor),
                    ),
                    focusedBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: mainColor),
                    ),
                  ),
                )
              : Text(
                  _controller.text.isEmpty
                      ? "Not provided yet."
                      : _controller.text,
                  style: TextStyle(
                    fontSize: 14,
                    color: _controller.text.isEmpty
                        ? Colors.grey
                        : Colors.black87,
                    height: 1.5,
                  ),
                ),
        ],
      ),
    );
  }
}
