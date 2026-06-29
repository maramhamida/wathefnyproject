import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'changepassword.dart';
import 'login_screen.dart';

const mainColor = Color(0xFF4CA6A8);
const bgColor = Color(0xFFEDF2EC);

class companyprofilescreen extends StatefulWidget {
  const companyprofilescreen({super.key});

  @override
  State<companyprofilescreen> createState() => _companyprofilescreenState();
}

class _companyprofilescreenState extends State<companyprofilescreen> {
  Map<String, dynamic>? companyData;
  bool isLoading = true;
  bool isDarkMode = false;

  @override
  void initState() {
    super.initState();
    _fetchCompanyProfile();
  }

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

  Future<void> _fetchCompanyProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    try {
      final response = await http.get(
        Uri.parse("http://192.168.137.1:8000/api/company/profile"),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (response.statusCode == 200) {
        setState(() {
          companyData = json.decode(response.body);
          isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("Error fetching profile: $e");
    }
  }

  Future<bool> _uploadImage(File imageFile) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    var request = http.MultipartRequest(
      "POST",
      Uri.parse("http://192.168.137.1:8000/api/company/update-photo"),
    );
    request.headers['Authorization'] = 'Bearer $token';
    request.files.add(
      await http.MultipartFile.fromPath('photo_company', imageFile.path),
    );

    var response = await request.send();
    if (response.statusCode == 200) {
      await _fetchCompanyProfile();
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Photo updated!")));
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading)
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: mainColor)),
      );

    return Scaffold(
      backgroundColor: bgColor,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 250,
            pinned: true,
            backgroundColor: mainColor,
            title: Text(
              companyData!['company_name'] ?? "Company Profile",
              style: const TextStyle(fontWeight: FontWeight.bold),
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
                      imageUrl: companyData!['photo_company'],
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
              _EditableSection("About Us", "bio", companyData!['bio'] ?? ""),
              _EditableSection(
                "Services",
                "services",
                companyData!['services'] ?? "",
              ),
              _EditableSection(
                "Address",
                "company_address",
                companyData!['company_address'] ?? "",
              ),

              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                child: Text(
                  "Settings",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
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
              const SizedBox(height: 40),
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
          backgroundImage: _tempImage != null
              ? FileImage(_tempImage!) as ImageProvider
              : (widget.imageUrl != null
                    ? NetworkImage(
                        widget.imageUrl! +
                            "?t=${DateTime.now().millisecondsSinceEpoch}",
                      )
                    : null),
          child: (_tempImage == null && widget.imageUrl == null)
              ? const Icon(Icons.business, size: 50, color: mainColor)
              : null,
        ),
        GestureDetector(
          onTap: () async {
            if (_isPending && _tempImage != null) {
              bool success = await widget.onImagePicked(_tempImage!);
              if (success)
                setState(() {
                  _isPending = false;
                  _tempImage = null;
                });
            } else {
              final picked = await ImagePicker().pickImage(
                source: ImageSource.gallery,
              );
              if (picked != null)
                setState(() {
                  _tempImage = File(picked.path);
                  _isPending = true;
                });
            }
          },
          child: CircleAvatar(
            radius: 18,
            backgroundColor: _isPending ? const Color(0xFF337D7F) : mainColor,
            child: Icon(
              _isPending ? Icons.check : Icons.add,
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
    await http.put(
      Uri.parse("http://192.168.137.1:8000/api/company/update"),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: json.encode({widget.fieldName: _controller.text}),
    );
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
                  if (isEditing) _updateProfile();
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
                )
              : Text(
                  _controller.text,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Colors.black87,
                    height: 1.5,
                  ),
                ),
        ],
      ),
    );
  }
}
