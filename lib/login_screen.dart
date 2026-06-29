import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'home_company.dart';
import 'homejobseeker.dart';
import 'signup_screen.dart';
import 'ForgetPassword.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  bool _isObscure = true;
  String? emailErrorFromServer;
  String? passwordErrorFromServer;

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: Colors.white.withOpacity(0.7),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      errorStyle: const TextStyle(
        color: Colors.red,
        fontSize: 13,
        fontWeight: FontWeight.bold,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(17),
        borderSide: const BorderSide(color: Color(0xFF4CA6A8)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(17),
        borderSide: const BorderSide(color: Color(0xFF4CA6A8)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(17),
        borderSide: const BorderSide(color: Color(0xFF4CA6A8)),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(17),
        borderSide: const BorderSide(color: Colors.red, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEDF2EC),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 25),
          child: Column(
            children: [
              const SizedBox(height: 50),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.4),
                  shape: BoxShape.circle,
                ),
                child: const CircleAvatar(
                  radius: 50,
                  backgroundColor: Colors.transparent,
                  backgroundImage: AssetImage('assets/images/logo.png'),
                ),
              ),
              const SizedBox(height: 25),
              const Text(
                'wathefny',
                style: TextStyle(
                  fontFamily: 'JosefinSans',
                  fontSize: 34,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF4CA6A8),
                ),
              ),
              const Text(
                'Please sign in to your account',
                style: TextStyle(
                  fontFamily: 'JosefinSans',
                  fontSize: 15,
                  color: Color(0xFF867F7F),
                ),
              ),
              const SizedBox(height: 40),

              Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Username',
                      style: TextStyle(fontFamily: 'JosefinSans', fontSize: 20),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: emailController,
                      onChanged: (val) =>
                          setState(() => emailErrorFromServer = null),
                      decoration: _inputDecoration('Enter your email'),
                      validator: (value) {
                        if (emailErrorFromServer != null) {
                          return emailErrorFromServer;
                        }
                        if (value == null || !value.contains('@')) {
                          return 'Enter a valid email';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Password',
                      style: TextStyle(fontFamily: 'JosefinSans', fontSize: 20),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: passwordController,
                      obscureText: _isObscure,
                      onChanged: (val) =>
                          setState(() => passwordErrorFromServer = null),
                      decoration: _inputDecoration('Enter your password')
                          .copyWith(
                            suffixIcon: IconButton(
                              icon: Icon(
                                _isObscure
                                    ? Icons.visibility_off
                                    : Icons.visibility,
                                color: const Color(0xFF4CA6A8),
                              ),
                              onPressed: () =>
                                  setState(() => _isObscure = !_isObscure),
                            ),
                          ),
                      validator: (value) {
                        if (passwordErrorFromServer != null) {
                          return passwordErrorFromServer;
                        }
                        if (value == null || value.length < 6) {
                          return 'Min 6 characters';
                        }
                        return null;
                      },
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => ForgetPasswordScreen(),
                          ),
                        ),
                        child: const Text(
                          'Forget Password?',
                          style: TextStyle(color: Color(0xFF867F7F)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 30),

                    SizedBox(
                      width: double.infinity,
                      height: 55,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF4CA6A8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(17),
                          ),
                        ),
                        onPressed: () async {
                          if (!_formKey.currentState!.validate()) return;
                          showDialog(
                            context: context,
                            barrierDismissible: false,
                            builder: (context) => const Center(
                              child: CircularProgressIndicator(),
                            ),
                          );

                          try {
                            final response = await http.post(
                              Uri.parse('http://192.168.137.1:8000/api/login'),
                              headers: {
                                'Content-Type': 'application/json',
                                'Accept': 'application/json',
                              },
                              body: jsonEncode({
                                "email": emailController.text.trim(),
                                "password": passwordController.text.trim(),
                              }),
                            );
                            Navigator.pop(context);

                            if (response.statusCode == 200) {
                              final data = jsonDecode(response.body);
                              String role = data['role'];

                              String myToken = data['token'] ?? '';
                              final prefs =
                                  await SharedPreferences.getInstance();
                              await prefs.setString('token', myToken);
                              print("✅ Token saved successfully: $myToken");

                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => role == "company"
                                      ? const homescreen_company()
                                      : const JobSeekerHomeScreen(),
                                ),
                              );
                            } else {
                              final errorData = jsonDecode(response.body);
                              String message = errorData['message'] ?? "Error";
                              setState(() {
                                if (message.toLowerCase().contains(
                                  "password",
                                )) {
                                  passwordErrorFromServer = message;
                                } else {
                                  emailErrorFromServer = message;
                                }
                              });
                              _formKey.currentState!.validate();
                            }
                          } catch (e) {
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text("Connection error")),
                            );
                          }
                        },
                        child: const Text(
                          'Login',
                          style: TextStyle(
                            fontSize: 20,
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 30),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text("Don't have an account? "),
                  TextButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => SignUpScreen()),
                    ),
                    child: const Text(
                      'Sign UP',
                      style: TextStyle(
                        color: Color(0xFF4CA6A8),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }
}
