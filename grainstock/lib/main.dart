import 'dart:async';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:io';
import 'dart:convert';
import 'api_service.dart';
import 'home_screen.dart';
import 'admin_screen.dart';
import 're_access_screen.dart';
import 'interfaces/dashboard_page.dart';

void main() {
  runApp(const GrainStockApp());
}

class GrainStockApp extends StatelessWidget {
  const GrainStockApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GrainStock',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFC68E17)), // Wheat/Gold color
        useMaterial3: true,
        fontFamily: 'Roboto',
      ),
      home: const SplashScreen(),
    );
  }
}

// --- 1. Splash Screen ---
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    // Transition after 5 seconds
    Timer(const Duration(seconds: 5), () {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const SignInScreen()),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: _buildBackgroundDecoration(),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Logo Placeholder - Replace with Image.asset if available
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.9),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.agriculture, size: 60, color: Color(0xFF8B4513)), // Brownish
              ),
              const SizedBox(height: 20),
              const Text(
                'G-stock',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  shadows: [
                    Shadow(offset: Offset(0, 2), blurRadius: 4, color: Colors.black45),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// --- 2. Sign In Screen ---
class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => SortInScreenState();
}

class SortInScreenState extends State<SignInScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;

  Future<void> _signIn() async {
    setState(() => _isLoading = true);
    final response = await ApiService.signIn(
      _emailController.text.trim(),
      _passwordController.text.trim(),
    );
    setState(() => _isLoading = false);

    if (response['state'] == 'success') {
       if (!mounted) return;
       if (!mounted) return;
       if (response['role'] == 'ADMIN_SYSTEM') {
         Navigator.of(context).pushReplacement(
           MaterialPageRoute(
             builder: (_) => AdminScreen(
               firstName: response['firstName'],
               role: response['role'],
             ),
           ),
         );
       } else if (response['role'] == 'ADMIN_WAREHOUSE') {
         Navigator.of(context).pushReplacement(
           MaterialPageRoute(
             builder: (_) => DashboardPage(
               rcNumber: response['rc_number']?.toString(),
             ),
           ),
         );
       } else {
         Navigator.of(context).pushReplacement(
           MaterialPageRoute(
             builder: (_) => HomeScreen(
               role: response['role'] ?? 'User',
               idFarmer: response['idFarmer'] != null ? int.tryParse(response['idFarmer'].toString()) : null,
               firstName: response['firstName'],
             ),
           ),
         );
       }
    } else {
      if (!mounted) return;
      
      final message = response['message'];
      
      if (message == 'SUSPENDED') {
        final userId = response['idUser'] != null ? int.tryParse(response['idUser'].toString()) : null;
        if (userId == null) {
           ScaffoldMessenger.of(context).showSnackBar(
             const SnackBar(content: Text('Error: User ID not found for suspended account.')),
           );
           return;
        }
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Account Suspended'),
            content: const Text('Your account has been suspended due to 3 absences. Please provide a justification for reactivation.'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ReAccessScreen(idUser: userId),
                    ),
                  );
                },
                child: const Text('Re-access'),
              ),
            ],
          ),
        );
      } else if (message == 'RE_ACCESS_PENDING') {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Request Under Review'),
            content: const Text('Your re-access request has been sent and is currently under review by the administrator. Please wait.'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK')),
            ],
          ),
        );
      } else if (message == 'REJECTED') {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Request Rejected'),
            content: const Text('Your re-access request was rejected and your account has been deleted. You must create a new account.'),
            actions: [
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SignUpScreen()),
                  );
                },
                child: const Text('Go to Sign Up'),
              ),
            ],
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(response['message'] ?? 'Login failed')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: _buildBackgroundDecoration(),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 30),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'Welcome Back',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      shadows: [Shadow(offset: Offset(0,1), blurRadius: 4, color: Colors.black26)],
                    ),
                  ),
                  const Text(
                    'login to your account',
                    style: TextStyle(fontSize: 16, color: Colors.white70),
                  ),
                  const SizedBox(height: 40),
                  
                  _buildTextField(controller: _emailController, hintText: 'user@gmail.com', icon: Icons.email),
                  const SizedBox(height: 15),
                  _buildTextField(controller: _passwordController, hintText: 'password', icon: Icons.lock, isObscure: true),
                  
                  const SizedBox(height: 30),
                  
                  _isLoading 
                    ? const CircularProgressIndicator(color: Colors.white)
                    : ElevatedButton(
                        onPressed: _signIn,
                        style: _primaryButtonStyle(),
                        child: const Text('Sign In'),
                      ),
                  
                  const SizedBox(height: 20),
                  
                  GestureDetector(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const SignUpScreen()),
                      );
                    },
                    child: const Text(
                      "Don't have account? Sign Up",
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        decoration: TextDecoration.underline,
                        decorationColor: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// --- 3, 4, 5. Sign Up Screen (with Conditional Logic) ---
class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

enum UserRole { farmer, warehouseAdmin }

class _SignUpScreenState extends State<SignUpScreen> {
  UserRole _selectedRole = UserRole.farmer;
  
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  
  // Farmer Fields
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _farmerCardController = TextEditingController();
  
  // Admin Fields
  final _rcNumberController = TextEditingController();

  bool _isLoading = false;


  Future<void> _signUp() async {
    setState(() => _isLoading = true);

    String role = _selectedRole == UserRole.farmer ? 'FARMER' : 'ADMIN_WAREHOUSE';
    
    final response = await ApiService.signUp(
      email: _emailController.text.trim(),
      password: _passwordController.text.trim(),
      role: role,
      firstName: _firstNameController.text.trim(),
      lastName: _lastNameController.text.trim(),
      farmerCard: _farmerCardController.text.trim(),
      rcNumber: _rcNumberController.text.trim(),
    );

    setState(() => _isLoading = false);

    if (!mounted) return;

    if (response['state'] == 'success') {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Registration Successful'),
          content: const Text(
            'Please wait for the admin to approve your account before you can sign in.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop(); // Close dialog
                Navigator.of(context).pop(); // Go back to Sign In
              },
              child: const Text('OK'),
            ),
          ],
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(response['message'] ?? 'Registration failed')),
      );
    }
  }
  

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: _buildBackgroundDecoration(),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 30),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                   const Text(
                    'Register',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      shadows: [Shadow(offset: Offset(0,1), blurRadius: 4, color: Colors.black26)],
                    ),
                  ),
                  const Text(
                    'create your new account',
                    style: TextStyle(fontSize: 16, color: Colors.white70),
                  ),
                  const SizedBox(height: 30),

                  _buildTextField(controller: _emailController, hintText: 'user@gmail.com', icon: Icons.email),
                  const SizedBox(height: 15),
                  _buildTextField(controller: _passwordController, hintText: 'password', icon: Icons.lock, isObscure: true),

                  const SizedBox(height: 20),
                  
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'are you farmer or WarehouseAdmin?',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                  
                  Row(
                    children: [
                      Expanded(
                        child: RadioListTile<UserRole>(
                          title: const Text('Farmer', style: TextStyle(color: Colors.white, fontSize: 12)),
                          value: UserRole.farmer,
                          groupValue: _selectedRole,
                          onChanged: (val) => setState(() => _selectedRole = val!),
                          contentPadding: EdgeInsets.zero,
                          activeColor: const Color(0xFF6f4e37),
                        ),
                      ),
                      Expanded(
                        child: RadioListTile<UserRole>(
                          title: const Text('WarehouseAdmin', style: TextStyle(color: Colors.white, fontSize: 12)),
                          value: UserRole.warehouseAdmin,
                          groupValue: _selectedRole,
                          onChanged: (val) => setState(() => _selectedRole = val!),
                          contentPadding: EdgeInsets.zero,
                          activeColor: const Color(0xFF6f4e37),
                        ),
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: 10),

                  if (_selectedRole == UserRole.farmer) ...[
                    Row(
                      children: [
                        Expanded(child: _buildTextField(controller: _firstNameController, hintText: 'First Name', icon: Icons.person)),
                        const SizedBox(width: 10),
                        Expanded(child: _buildTextField(controller: _lastNameController, hintText: 'Last Name', icon: Icons.person_outline)),
                      ],
                    ),
                    const SizedBox(height: 15),
                    
                    _buildTextField(controller: _farmerCardController, hintText: 'Enter your farmer card code', icon: Icons.credit_card),
                  ] else ...[
                    _buildTextField(controller: _rcNumberController, hintText: 'Commercial Registration Number', icon: Icons.numbers),
                  ],

                  const SizedBox(height: 30),

                  _isLoading 
                    ? const CircularProgressIndicator(color: Colors.white)
                    : ElevatedButton(
                        onPressed: _signUp,
                        style: _primaryButtonStyle(),
                        child: const Text('Sign Up'),
                      ),

                  const SizedBox(height: 20),
                  
                  GestureDetector(
                    onTap: () {
                      Navigator.of(context).pop(); 
                    },
                    child: const Text(
                      "I have account already? Sign In",
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        decoration: TextDecoration.underline,
                        decorationColor: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// --- Common UI Helpers ---

BoxDecoration _buildBackgroundDecoration() {
  return const BoxDecoration(
    image: DecorationImage(
      image: NetworkImage(
        'https://images.unsplash.com/photo-1500382017468-9049fed747ef?q=80&w=2832&auto=format&fit=crop', 
      ), // Wheat field placeholder
      fit: BoxFit.cover,
      colorFilter: ColorFilter.mode(Colors.black38, BlendMode.darken), // Darken for readability
    ),
    gradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFFDAA520), Color(0xFF8B4513)], // Fallback Gradient: Goldenrod to SaddleBrown
    ),
  );
}

Widget _buildTextField({required String hintText, required IconData icon, bool isObscure = false, TextEditingController? controller}) {
  return Container(
    decoration: BoxDecoration(
      color: const Color(0xFFFFE4B5).withOpacity(0.9), // Moccasin/Wheat light color
      borderRadius: BorderRadius.circular(30),
      boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))],
    ),
    child: TextField(
      controller: controller,
      obscureText: isObscure,
      decoration: InputDecoration(
        hintText: hintText,
        prefixIcon: Icon(icon, color: Colors.brown),
        border: InputBorder.none,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
      ),
    ),
  );
}

ButtonStyle _primaryButtonStyle() {
  return ElevatedButton.styleFrom(
    backgroundColor: const Color(0xFF5D4037), // Dark Brown
    foregroundColor: Colors.white,
    padding: const EdgeInsets.symmetric(horizontal: 50, vertical: 15),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
    textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
    elevation: 5,
  );
}
