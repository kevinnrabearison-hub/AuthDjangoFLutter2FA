

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

// === CONFIG ===
// Desktop Linux/Windows
// main.dart
const String BACKEND_URL = 'http://127.0.0.1:8000/api/auth/';
// Android Emulator
// const String BACKEND_URL = 'http://10.0.2.2:8000/api/';
// Vrai appareil / réseau local
// const String BACKEND_URL = 'http://192.168.x.x:8000/api/';

void main() {
  runApp(BandLandApp());
}

class BandLandApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'BandLand Auth',
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: Color(0xFF0B0B0F),
        colorScheme: ColorScheme.dark(primary: Color(0xFF7C4DFF)),
      ),
      initialRoute: '/login',
      routes: {
        '/login': (_) => LoginPage(),
        '/signup': (_) => SignUpPage(),
        '/otp': (_) => OTPPage(),
        '/home': (_) => HomePage(),
      },
    );
  }
}

// ================= AUTH SERVICE =================
class AuthService {
  // 🔹 Envoi JSON + header Content-Type corrigé
  static Future<http.Response> register({
    required String nom,
    required String prenom,
    required String email,
    required String password,
  }) async {
    final uri = Uri.parse(BACKEND_URL + 'register/');
    return await http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'nom': nom,
        'prenom': prenom,
        'email': email,
        'password': password,
      }),
    );
  }

  static Future<http.Response> login({
    required String email,
    required String password,
  }) async {
    final uri = Uri.parse(BACKEND_URL + 'login/');
    return await http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': email,
        'password': password,
      }),
    );
  }

  static Future<http.Response> verifyOtp({
    required String email,
    required String otp,
  }) async {
    final uri = Uri.parse(BACKEND_URL + 'verify-otp/');
    return await http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': email,
        'otp': otp,
      }),
    );
  }
}

// Parse les erreurs venant du backend
String parseError(http.Response resp) {
  try {
    final data = json.decode(resp.body);
    if (data is Map && data.isNotEmpty) {
      final first = data.values.first;
      if (first is List && first.isNotEmpty) return first.join(' ');
      return first.toString();
    }
    return resp.body;
  } catch (e) {
    return resp.body;
  }
}

// ================= LOGIN PAGE =================
class LoginPage extends StatefulWidget {
  @override
  _LoginPageState createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    final resp = await AuthService.login(
        email: _emailCtrl.text.trim(), password: _passwordCtrl.text);
    setState(() => _loading = false);

    if (resp.statusCode == 200) {
      final data = json.decode(resp.body);
      final email = data['email'] ?? _emailCtrl.text.trim();
      Navigator.pushReplacementNamed(context, '/otp', arguments: {'email': email});
    } else {
      final err = parseError(resp);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $err')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
          child: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(height: 40),
              Icon(Icons.music_note, size: 72, color: Color(0xFF7C4DFF)),
              SizedBox(height: 16),
              Text('BandLand',
                  style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.white)),
              SizedBox(height: 28),
              Form(
                key: _formKey,
                child: Column(
                  children: [
                    TextFormField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: InputDecoration(labelText: 'Email'),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return 'Entrez votre email';
                        if (!RegExp(r"^[^@\s]+@[^@\s]+\.[^@\s]+").hasMatch(v.trim()))
                          return 'Email invalide';
                        return null;
                      },
                    ),
                    SizedBox(height: 12),
                    TextFormField(
                      controller: _passwordCtrl,
                      obscureText: true,
                      decoration: InputDecoration(labelText: 'Mot de passe'),
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Entrez votre mot de passe';
                        if (v.length < 6) return 'Au moins 6 caractères';
                        return null;
                      },
                    ),
                    SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _loading ? null : _submit,
                        child: _loading
                            ? SizedBox(
                                height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : Text('Se connecter'),
                      ),
                    ),
                    SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text("Pas de compte? ", style: TextStyle(color: Colors.white70)),
                        GestureDetector(
                          onTap: () => Navigator.pushReplacementNamed(context, '/signup'),
                          child: Text('Inscription',
                              style: TextStyle(color: Color(0xFF7C4DFF), fontWeight: FontWeight.bold)),
                        )
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      )),
    );
  }
}

// ================= SIGNUP PAGE =================
class SignUpPage extends StatefulWidget {
  @override
  _SignUpPageState createState() => _SignUpPageState();
}

class _SignUpPageState extends State<SignUpPage> {
  final _formKey = GlobalKey<FormState>();
  final _nomCtrl = TextEditingController();
  final _prenomCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _nomCtrl.dispose();
    _prenomCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    final resp = await AuthService.register(
        nom: _nomCtrl.text.trim(),
        prenom: _prenomCtrl.text.trim(),
        email: _emailCtrl.text.trim(),
        password: _passwordCtrl.text);
    setState(() => _loading = false);

    if (resp.statusCode == 201 || resp.statusCode == 200) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Inscription réussie — connecte toi')));
      Navigator.pushReplacementNamed(context, '/login');
    } else {
      final err = parseError(resp);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $err')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0, title: Text('Inscription')),
      body: SafeArea(
          child: SingleChildScrollView(
        padding: EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _nomCtrl,
                decoration: InputDecoration(labelText: 'Nom'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Entrez votre nom' : null,
              ),
              SizedBox(height: 12),
              TextFormField(
                controller: _prenomCtrl,
                decoration: InputDecoration(labelText: 'Prénom'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Entrez votre prénom' : null,
              ),
              SizedBox(height: 12),
              TextFormField(
                controller: _emailCtrl,
                decoration: InputDecoration(labelText: 'Email'),
                keyboardType: TextInputType.emailAddress,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Entrez votre email';
                  if (!RegExp(r"^[^@\s]+@[^@\s]+\.[^@\s]+").hasMatch(v.trim()))
                    return 'Email invalide';
                  return null;
                },
              ),
              SizedBox(height: 12),
              TextFormField(
                controller: _passwordCtrl,
                decoration: InputDecoration(labelText: 'Mot de passe', helperText: 'Au moins 6 caractères'),
                obscureText: true,
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Entrez votre mot de passe';
                  if (v.length < 6) return 'Minimum 6 caractères';
                  return null;
                },
              ),
              SizedBox(height: 18),
              SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _loading ? null : _submit,
                    child: _loading
                        ? SizedBox(
                            height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : Text("S'inscrire"),
                  )),
              SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('Déjà un compte? ', style: TextStyle(color: Colors.white70)),
                  GestureDetector(
                    onTap: () => Navigator.pushReplacementNamed(context, '/login'),
                    child: Text('Se connecter', style: TextStyle(color: Color(0xFF7C4DFF), fontWeight: FontWeight.bold)),
                  )
                ],
              ),
            ],
          ),
        ),
      )),
    );
  }
}

// ================= OTP PAGE =================
class OTPPage extends StatefulWidget {
  @override
  _OTPPageState createState() => _OTPPageState();
}

class _OTPPageState extends State<OTPPage> {
  final _formKey = GlobalKey<FormState>();
  final _otpCtrl = TextEditingController();
  bool _loading = false;
  String? email;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)!.settings.arguments as Map?;
    email = args?['email'];
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || email == null) return;
    setState(() => _loading = true);

    final resp = await AuthService.verifyOtp(email: email!, otp: _otpCtrl.text.trim());
    setState(() => _loading = false);

    if (resp.statusCode == 200) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('OTP vérifié !')));
      Navigator.pushReplacementNamed(context, '/home');
    } else {
      final err = parseError(resp);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $err')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Vérification OTP')),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                Text('Code OTP envoyé à $email', style: TextStyle(fontSize: 18)),
                SizedBox(height: 12),
                TextFormField(
                  controller: _otpCtrl,
                  decoration: InputDecoration(labelText: 'Entrez le code OTP'),
                  keyboardType: TextInputType.number,
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Entrez le code OTP' : null,
                ),
                SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _loading ? null : _submit,
                    child: _loading
                        ? SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : Text('Vérifier'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ================= HOME PAGE =================
class HomePage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Accueil')),
      body: Center(child: Text('Connecté !', style: TextStyle(fontSize: 24))),
    );
  }
}
