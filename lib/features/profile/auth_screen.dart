import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/constants/colors.dart';
import '../../core/constants/text_styles.dart';

import '../../core/widgets/eco_button.dart';
import '../../services/auth_service.dart';

class AuthScreen extends StatefulWidget {
  final bool isRegistration;
  final VoidCallback onLogin;

  const AuthScreen({
    super.key,
    this.isRegistration = false,
    required this.onLogin,
  });

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  
  late bool _isRegistration;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _isRegistration = widget.isRegistration;
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    // Валидация
    if (_emailController.text.trim().isEmpty) {
      setState(() => _errorMessage = 'Введите email');
      return;
    }
    
    if (_passwordController.text.isEmpty) {
      setState(() => _errorMessage = 'Введите пароль');
      return;
    }
    
    if (_passwordController.text.length < 6) {
      setState(() => _errorMessage = 'Пароль должен содержать минимум 6 символов');
      return;
    }

    if (_isRegistration && _nameController.text.trim().isEmpty) {
      setState(() => _errorMessage = 'Введите имя');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      if (_isRegistration) {
        // Регистрация
        await AuthService.instance.signUp(
          email: _emailController.text.trim(),
          password: _passwordController.text,
          displayName: _nameController.text.trim(),
        );
      } else {
        // Вход
        await AuthService.instance.signIn(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );
      }

      // Успех
      if (mounted) {
        widget.onLogin();
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_isRegistration ? 'Регистрация успешна!' : 'Вход выполнен!'),
            backgroundColor: AppColors.primaryGreen,
          ),
        );
      }
    } on AuthException catch (e) {
      setState(() {
        _errorMessage = e.message;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Произошла ошибка: $e';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _toggleMode() {
    setState(() {
      _isRegistration = !_isRegistration;
      _errorMessage = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: Text(
          _isRegistration ? 'Регистрация' : 'Вход',
          style: AppTextStyles.h2,
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 20),
          
          // Поле имени (только при регистрации)
          if (_isRegistration) ...[
            TextField(
              controller: _nameController,
              decoration: InputDecoration(
                labelText: 'Имя',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                prefixIcon: const Icon(Icons.person),
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Поле email
          TextField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            decoration: InputDecoration(
              labelText: 'Email',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              prefixIcon: const Icon(Icons.email),
            ),
          ),
          const SizedBox(height: 16),

          // Поле пароля
          TextField(
            controller: _passwordController,
            obscureText: true,
            decoration: InputDecoration(
              labelText: 'Пароль',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              prefixIcon: const Icon(Icons.lock),
            ),
          ),
          const SizedBox(height: 24),

          // Сообщение об ошибке
          if (_errorMessage != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.error),
              ),
              child: Row(
                children: [
                   Icon(Icons.error_outline, color: AppColors.error),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _errorMessage!,
                      style:  TextStyle(color: AppColors.error),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Кнопка отправки
          EcoButton(
            text: _isLoading 
                ? 'Подождите...' 
                : (_isRegistration ? 'Создать аккаунт' : 'Войти'),
            icon: _isRegistration ? Icons.person_add : Icons.login,
            onPressed: _isLoading ? () {} : () { _submit(); },
          ),
          const SizedBox(height: 16),

          // Переключение между входом и регистрацией
          Center(
            child: TextButton(
              onPressed: _toggleMode,
              child: Text(
                _isRegistration 
                    ? 'Уже есть аккаунт? Войти' 
                    : 'Нет аккаунта? Зарегистрироваться',
                style: AppTextStyles.body.copyWith(
                  color: AppColors.primaryGreen,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}