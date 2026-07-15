import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../services/libre_link_service.dart';
import 'dashboard_screen.dart';

/// Simple login form. Only the resulting session token is kept around
/// in memory for the app's lifetime — the password itself is never
/// written to disk.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  LibreRegion _region = LibreRegion.ap;
  bool _loading = false;
  String? _error;

  static const _storage = FlutterSecureStorage();

  @override
  void initState() {
    super.initState();
    _restoreSavedEmail();
  }

  Future<void> _restoreSavedEmail() async {
    final savedEmail = await _storage.read(key: 'libre_email');
    if (savedEmail != null) {
      setState(() => _emailController.text = savedEmail);
    }
  }

  Future<void> _submit() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    final service = LibreLinkService(region: _region);

    try {
      await service.login(_emailController.text.trim(), _passwordController.text);
      await _storage.write(key: 'libre_email', value: _emailController.text.trim());

      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => DashboardScreen(service: service)),
      );
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1C1B29),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(Icons.bloodtype_rounded, color: Color(0xFFB37FEB), size: 56),
                const SizedBox(height: 16),
                const Text(
                  'SugarDash',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Sign in with your LibreLinkUp account',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white54, fontSize: 13),
                ),
                const SizedBox(height: 32),
                _buildTextField(_emailController, 'Email', false),
                const SizedBox(height: 12),
                _buildTextField(_passwordController, 'Password', true),
                const SizedBox(height: 12),
                DropdownButtonFormField<LibreRegion>(
                  value: _region,
                  dropdownColor: const Color(0xFF2A2840),
                  style: const TextStyle(color: Colors.white),
                  decoration: _fieldDecoration('Region'),
                  items: LibreRegion.values
                      .map((r) => DropdownMenuItem(value: r, child: Text(r.name.toUpperCase())))
                      .toList(),
                  onChanged: (r) => setState(() => _region = r ?? LibreRegion.ap),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!, style: const TextStyle(color: Colors.redAccent, fontSize: 13)),
                ],
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: _loading ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFB37FEB),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: _loading
                      ? const SizedBox(
                          height: 20, width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('Sign in', style: TextStyle(fontSize: 16, color: Colors.white)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _fieldDecoration(String label) => InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white54),
        filled: true,
        fillColor: const Color(0xFF2A2840),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      );

  Widget _buildTextField(TextEditingController controller, String label, bool obscure) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      style: const TextStyle(color: Colors.white),
      decoration: _fieldDecoration(label),
    );
  }
}
