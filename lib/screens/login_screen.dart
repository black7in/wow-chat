import 'package:flutter/material.dart';
import 'package:dart_wotlk_client/authserver.dart';
import '../theme/wow_colors.dart';
import 'realm_list_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _realmlistController = TextEditingController();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isLoading = false;
  bool _obscurePassword = true;
  String? _errorMessage;

  static const int _authPort = 3724;

  @override
  void dispose() {
    _realmlistController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final host = _realmlistController.text.trim();
    final username = _usernameController.text.trim();
    final password = _passwordController.text;

    try {
      final authClient = WowAuthClient(host: host, port: _authPort);

      final result = await authClient.authenticate(
        username: username,
        password: password,
        requestRealms: true,
      );

      if (!mounted) return;

      if (result.success) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => RealmListScreen(
              realms: result.realms ?? [],
              sessionKey: result.sessionKey!,
              username: username,
            ),
          ),
        );
      } else {
        setState(() => _errorMessage = _mapErrorCode(result.errorCode));
      }
    } catch (e) {
      setState(() => _errorMessage = 'No se pudo conectar al servidor: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _mapErrorCode(int code) {
    switch (code) {
      case 0x04:
        return 'Cuenta desconocida.';
      case 0x05:
        return 'Usuario o contraseña incorrectos.';
      case 0x06:
        return 'La cuenta ya está conectada.';
      case 0x09:
        return 'Versión del cliente no válida.';
      case 0x0C:
        return 'Cuenta suspendida.';
      default:
        return 'Error de autenticación (código $code).';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: WowColors.bg,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 48),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildLogo(),
              const SizedBox(height: 40),
              _buildForm(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLogo() {
    return const Column(
      children: [
        Image(
          image: AssetImage('assets/images/logo.png'),
          width: 280,
        ),
        SizedBox(height: 4),
        Text(
          'Wrath of the Lich King',
          style: TextStyle(
            fontSize: 13,
            color: WowColors.textMuted,
            letterSpacing: 1.5,
          ),
        ),
      ],
    );
  }

  Widget _buildForm() {
    return Container(
      constraints: const BoxConstraints(maxWidth: 400),
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: WowColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: WowColors.border),
        boxShadow: [
          BoxShadow(
            color: WowColors.primary.withValues(alpha: 0.08),
            blurRadius: 24,
            spreadRadius: 4,
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildField(
              controller: _realmlistController,
              label: 'Realmlist',
              hint: 'logon.servidor.com',
              icon: Icons.dns_outlined,
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Ingresa el realmlist' : null,
            ),
            const SizedBox(height: 16),
            _buildField(
              controller: _usernameController,
              label: 'Usuario',
              hint: 'nombre de cuenta',
              icon: Icons.person_outline,
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Ingresa tu usuario' : null,
            ),
            const SizedBox(height: 16),
            _buildField(
              controller: _passwordController,
              label: 'Contraseña',
              hint: '••••••••',
              icon: Icons.lock_outline,
              obscureText: _obscurePassword,
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePassword ? Icons.visibility_off : Icons.visibility,
                  color: WowColors.textMuted,
                  size: 20,
                ),
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
              ),
              validator: (v) =>
                  (v == null || v.isEmpty) ? 'Ingresa tu contraseña' : null,
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 16),
              _buildErrorBanner(_errorMessage!),
            ],
            const SizedBox(height: 24),
            _buildLoginButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    bool obscureText = false,
    Widget? suffixIcon,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      style: const TextStyle(color: Colors.white),
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, color: WowColors.primary, size: 20),
        suffixIcon: suffixIcon,
        labelStyle: const TextStyle(color: WowColors.textMuted),
        hintStyle: const TextStyle(color: Color(0xFF3A3A3A)),
        filled: true,
        fillColor: WowColors.bg,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: WowColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: WowColors.primary),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: WowColors.errorBorder),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: WowColors.errorBorder),
        ),
        errorStyle: const TextStyle(color: WowColors.errorText),
      ),
    );
  }

  Widget _buildErrorBanner(String message) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: WowColors.errorBg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: WowColors.errorBorder),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded,
              color: WowColors.errorText, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: WowColors.errorText, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoginButton() {
    return SizedBox(
      height: 48,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _login,
        style: ElevatedButton.styleFrom(
          backgroundColor: WowColors.primary,
          foregroundColor: WowColors.bg,
          disabledBackgroundColor: const Color(0xFF252525),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          elevation: 0,
        ),
        child: _isLoading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: WowColors.bg,
                ),
              )
            : const Text(
                'CONECTAR',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  letterSpacing: 2,
                ),
              ),
      ),
    );
  }
}
