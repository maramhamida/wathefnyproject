import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;

import 'package:watheni/routes.dart';

import 'myappbar.dart';

class comopnycreate extends StatefulWidget {
  const comopnycreate({super.key});

  @override
  State<comopnycreate> createState() => _CompanySignupState();
}

class _CompanySignupState extends State<comopnycreate> {
  final _formKey = GlobalKey<FormState>();

  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final codeController = TextEditingController();
  final addressController = TextEditingController();
  final servicesController = TextEditingController();
  final bioController = TextEditingController();
  final passwordController = TextEditingController();

  String? emailServerError;

  File? profileImageFile;
  Uint8List? profileImageWeb;
  final picker = ImagePicker();

  File? _certificateFile;
  Uint8List? _certificateWeb;

  Future<void> pickImage(FormFieldState<bool> state) async {
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      if (kIsWeb) {
        profileImageWeb = await picked.readAsBytes();
      } else {
        profileImageFile = File(picked.path);
      }
      state.didChange(true);
      setState(() {});
    }
  }

  Future<void> pickCertificate(FormFieldState<bool> state) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'doc', 'docx'],
      withData: kIsWeb,
    );

    if (result != null && result.files.single.path != null) {
      if (kIsWeb) {
        _certificateWeb = result.files.single.bytes!;
      } else {
        _certificateFile = File(result.files.single.path!);
      }
      state.didChange(true); // تحديث حالة التحقق للشهادة
      setState(() {});
    }
  }

  Future<String> uploadDoc(File file) async {
    var request = http.MultipartRequest(
      "POST",
      Uri.parse("https://api.cloudinary.com/v1_1/drrf4akxv/raw/upload"),
    );

    request.fields['upload_preset'] = 'job_upload_new';

    request.files.add(await http.MultipartFile.fromPath('file', file.path));

    var response = await request.send();
    var data = await response.stream.bytesToString();

    final regex = RegExp(r'"secure_url"\s*:\s*"([^"]+)"');
    final match = regex.firstMatch(data);

    return match?.group(1) ?? "";
  }

  Future<String> uploadImage(File file) async {
    var request = http.MultipartRequest(
      "POST",
      Uri.parse("https://api.cloudinary.com/v1_1/drrf4akxv/image/upload"),
    );

    request.fields['upload_preset'] = 'job_upload_new';

    request.files.add(await http.MultipartFile.fromPath('file', file.path));

    var response = await request.send();
    var data = await response.stream.bytesToString();

    final regex = RegExp(r'"secure_url"\s*:\s*"([^"]+)"');
    final match = regex.firstMatch(data);

    return match?.group(1) ?? "";
  }

  Future<void> signUpCompany() async {
    setState(() {
      emailServerError = null;
    });

    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please fix the errors below")),
      );
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF4CA6A8)),
        ),
      ),
    );

    try {
      String photoUrl = await uploadImage(profileImageFile!);
      String certificateUrl = await uploadDoc(_certificateFile!);

      final url = Uri.parse('http://192.168.137.1:8000/api/register/company');

      final response = await http
          .post(
            url,
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({
              "company_name": nameController.text.trim(),
              "email": emailController.text.trim(),
              "password": passwordController.text.trim(),
              "company_email": emailController.text.trim(),
              "company_code": codeController.text.trim(),
              "company_address": addressController.text.trim(),
              "services": servicesController.text.trim(),
              "bio": bioController.text.trim(),
              "photo_company": photoUrl,
              "accreditation_certificate": certificateUrl,
            }),
          )
          .timeout(const Duration(seconds: 20));

      Navigator.of(context, rootNavigator: true).pop();

      if (response.statusCode == 200 || response.statusCode == 201) {
        successDialog();
      } else if (response.statusCode == 422) {
        final errorData = jsonDecode(response.body);
        if (errorData['errors'] != null &&
            errorData['errors']['email'] != null) {
          setState(() {
            emailServerError = "This email is already registered.";
          });
          _formKey.currentState!.validate();
          return;
        } else {
          throw Exception(errorData['message'] ?? 'Invalid data provided');
        }
      } else {
        final errorData = jsonDecode(response.body);
        throw Exception(errorData['message'] ?? 'Registration failed');
      }
    } catch (e) {
      if (Navigator.canPop(context)) {
        Navigator.of(context, rootNavigator: true).pop();
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  void successDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        backgroundColor: Colors.white,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 35),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                "assets/images/Group 124.png",
                height: 130,
                fit: BoxFit.contain,
              ),
              const SizedBox(height: 25),
              const Text(
                "Congratulations !!",
                style: TextStyle(
                  fontFamily: 'JosefinSans',
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 15),
              const Text(
                "Your account is pending\nadmin approval.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'JosefinSans',
                  fontSize: 16,
                  color: Colors.black87,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 35),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    Navigator.pushReplacementNamed(context, Routes.login);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4CA6A8),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  child: const Text(
                    "Go to Login",
                    style: TextStyle(
                      fontFamily: 'JosefinSans',
                      fontSize: 18,
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEDF2EC),
      appBar: MyAppBar(title: "Sign Up"),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              const SizedBox(height: 20),

              FormField<bool>(
                validator: (_) {
                  if ((kIsWeb
                      ? profileImageWeb == null
                      : profileImageFile == null)) {
                    return "Company logo is required";
                  }
                  return null;
                },
                builder: (state) {
                  return Column(
                    children: [
                      Stack(
                        children: [
                          GestureDetector(
                            onTap: () => pickImage(state),
                            child: CircleAvatar(
                              radius: 60,
                              backgroundColor: state.hasError
                                  ? Colors.red.withOpacity(0.2)
                                  : Colors.white,
                              backgroundImage: kIsWeb
                                  ? (profileImageWeb != null
                                        ? MemoryImage(profileImageWeb!)
                                        : const AssetImage(
                                                "assets/images/logo.png",
                                              )
                                              as ImageProvider)
                                  : (profileImageFile != null
                                        ? FileImage(profileImageFile!)
                                        : const AssetImage(
                                                "assets/images/logo.png",
                                              )
                                              as ImageProvider),
                            ),
                          ),
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: GestureDetector(
                              onTap: () => pickImage(state),
                              child: Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: state.hasError
                                      ? Colors.red
                                      : const Color(0xFF4CA6A8),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.add,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (state.hasError)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            state.errorText!,
                            style: const TextStyle(
                              color: Colors.red,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),

              const SizedBox(height: 30),

              _field("Company Name", "Enter company name", nameController),

              _field(
                "Company Email",
                "Enter email",
                emailController,
                type: TextInputType.emailAddress,
                serverError: emailServerError,
                onChanged: (val) {
                  if (emailServerError != null) {
                    setState(() {
                      emailServerError = null;
                    });
                    _formKey.currentState!.validate();
                  }
                },
              ),

              _field("Company Code", "Enter code", codeController),
              _field("Company Address", "Enter address", addressController),
              _field("Services", "Enter services", servicesController),
              _field("Bio", "Enter bio", bioController),

              _field(
                "Password",
                "Enter password",
                passwordController,
                obscure: true,
              ),

              _label("Accreditation Certificate"),
              FormField<bool>(
                validator: (_) {
                  if ((kIsWeb
                      ? _certificateWeb == null
                      : _certificateFile == null)) {
                    return "Accreditation certificate is required";
                  }
                  return null;
                },
                builder: (state) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GestureDetector(
                        onTap: () => pickCertificate(state),
                        child: Container(
                          height: 56,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.7),
                            borderRadius: BorderRadius.circular(17),
                            border: Border.all(
                              color: state.hasError
                                  ? Colors.red
                                  : const Color(0xFF4CA6A8),
                              width: state.hasError ? 1.5 : 1.0,
                            ),
                          ),
                          child: Text(
                            (kIsWeb
                                    ? (_certificateWeb != null)
                                    : (_certificateFile != null))
                                ? "File Selected"
                                : "Upload certificate",
                            style: TextStyle(
                              color: state.hasError
                                  ? Colors.red
                                  : Colors.black87,
                            ),
                          ),
                        ),
                      ),
                      if (state.hasError)
                        Padding(
                          padding: const EdgeInsets.only(top: 8, left: 12),
                          child: Text(
                            state.errorText!,
                            style: const TextStyle(
                              color: Colors.red,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),

              const SizedBox(height: 25),

              ElevatedButton(
                onPressed: signUpCompany,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4CA6A8),
                  minimumSize: const Size(double.infinity, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(40),
                  ),
                ),
                child: const Text(
                  "Sign Up",
                  style: TextStyle(color: Colors.white, fontSize: 18),
                ),
              ),

              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Align(
      alignment: Alignment.centerLeft,
      child: Text(
        text,
        style: const TextStyle(
          fontFamily: 'JosefinSans',
          fontSize: 25,
          fontWeight: FontWeight.w400,
        ),
      ),
    ),
  );

  Widget _field(
    String label,
    String hint,
    TextEditingController c, {
    bool obscure = false,
    TextInputType? type,
    String? serverError,
    Function(String)? onChanged,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 25),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(label),
        TextFormField(
          controller: c,
          obscureText: obscure,
          keyboardType: type,
          onChanged: onChanged,
          validator: (v) {
            if (serverError != null) return serverError;

            if (v == null || v.trim().isEmpty) {
              return "$label is required";
            }
            if (type == TextInputType.emailAddress) {
              final bool emailValid = RegExp(
                r"^[a-zA-Z0-9.a-zA-Z0-9.!#$%&'*+-/=?^_`{|}~]+@[a-zA-Z0-9]+\.[a-zA-Z]+",
              ).hasMatch(v);
              if (!emailValid) {
                return "Please enter a valid email format";
              }
            }
            if (obscure && v.length < 6) {
              return "Password must be at least 6 characters long";
            }
            return null;
          },
          decoration: InputDecoration(
            hintText: hint,
            filled: true,
            fillColor: Colors.white.withOpacity(0.7),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(17)),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(17),
              borderSide: const BorderSide(color: Colors.red, width: 1.5),
            ),
            errorStyle: const TextStyle(
              color: Colors.red,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    ),
  );
}
