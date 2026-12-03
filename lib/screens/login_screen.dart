// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/sign_language_type.dart';
import '../providers/auth_provider.dart';
import '../providers/language_provider.dart';
import '../providers/meeting_provider.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _isRegisterMode = false;
  UserRole _selectedRole = UserRole.participant;
  SignLanguageType _selectedSignLanguage = SignLanguageType.tsl;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final auth = context.read<AuthProvider>();
      if (_isRegisterMode) {
        if (_passwordController.text != _confirmPasswordController.text) {
          throw const AuthException(
            'password_mismatch',
            'Passwords do not match',
          );
        }
        await auth.register(
          name: _nameController.text,
          email: _emailController.text,
          password: _passwordController.text,
          role: _selectedRole,
          signLanguage: _selectedSignLanguage,
        );
      } else {
        await auth.signIn(
          email: _emailController.text,
          password: _passwordController.text,
        );
      }
      if (!mounted) return;
      context.read<MeetingProvider>().updateCurrentUserName(
        auth.currentUser.name,
      );
      Navigator.pushReplacementNamed(context, '/home');
    } catch (error) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          library: 'IDMPHI local profile setup',
        ),
      );
      if (mounted) {
        setState(() {
          _errorMessage = error is AuthException
              ? error.message
              : context.read<LanguageProvider>().t(
                  'Imeshindikana kuingia. Jaribu tena.',
                  'Sign-in could not be completed. Please try again.',
                );
        });
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final languageProvider = context.watch<LanguageProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.border),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.navy.withValues(alpha: 0.08),
                      blurRadius: 28,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: Form(
                  key: _formKey,
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: () async {
                            try {
                              await languageProvider.toggleLanguage();
                            } catch (error) {
                              FlutterError.reportError(
                                FlutterErrorDetails(
                                  exception: error,
                                  library: 'IDMPHI language preference',
                                ),
                              );
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    languageProvider.t(
                                      'Imeshindikana kuhifadhi lugha.',
                                      'Could not save the language preference.',
                                    ),
                                  ),
                                ),
                              );
                            }
                          },
                          icon: const Icon(Icons.language),
                          label: Text(
                            languageProvider.isSwahili
                                ? 'English'
                                : 'Kiswahili',
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [AppColors.navy, AppColors.teal],
                              ),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: const Icon(
                              Icons.back_hand,
                              color: Colors.white,
                              size: 28,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'IDMPHI',
                                  style: Theme.of(context).textTheme.titleLarge
                                      ?.copyWith(
                                        color: AppColors.navy,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 1.1,
                                      ),
                                ),
                                Text(
                                  languageProvider.t(
                                    'Mikutano jumuishi',
                                    'Inclusive meetings',
                                  ),
                                  style: const TextStyle(
                                    color: AppColors.muted,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Text(
                        languageProvider.t('Karibu', 'Welcome'),
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(
                              color: AppColors.ink,
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        languageProvider.t(
                          'Ingia au fungua akaunti salama kwa barua pepe na nenosiri.',
                          'Sign in or create a secure account with email and password.',
                        ),
                        style: const TextStyle(
                          color: AppColors.muted,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 24),
                      SegmentedButton<bool>(
                        segments: [
                          ButtonSegment(
                            value: false,
                            label: Text(languageProvider.t('Ingia', 'Sign in')),
                          ),
                          ButtonSegment(
                            value: true,
                            label: Text(
                              languageProvider.t('Sajili', 'Register'),
                            ),
                          ),
                        ],
                        selected: {_isRegisterMode},
                        onSelectionChanged: (selection) {
                          setState(() => _isRegisterMode = selection.first);
                        },
                      ),
                      const SizedBox(height: 20),
                      if (_isRegisterMode)
                        TextFormField(
                          controller: _nameController,
                          textCapitalization: TextCapitalization.words,
                          validator: (value) =>
                              value == null || value.trim().isEmpty
                              ? languageProvider.t(
                                  'Weka jina lako.',
                                  'Enter your name.',
                                )
                              : null,
                          decoration: InputDecoration(
                            labelText: languageProvider.t(
                              'Jina kamili',
                              'Full name',
                            ),
                            prefixIcon: const Icon(
                              Icons.person,
                              color: AppColors.teal,
                            ),
                          ),
                        ),
                      if (_isRegisterMode) const SizedBox(height: 14),
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        validator: (value) {
                          final email = value?.trim() ?? '';
                          return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                  .hasMatch(email)
                              ? null
                              : languageProvider.t(
                                  'Weka barua pepe sahihi.',
                                  'Enter a valid email.',
                                );
                        },
                        decoration: InputDecoration(
                          labelText: languageProvider.t('Barua pepe', 'Email'),
                          prefixIcon: const Icon(
                            Icons.email_outlined,
                            color: AppColors.teal,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _passwordController,
                        obscureText: true,
                        autofillHints: const [AutofillHints.password],
                        validator: (value) {
                          final password = value ?? '';
                          if (password.isEmpty) {
                            return languageProvider.t(
                              'Weka nenosiri.',
                              'Enter your password.',
                            );
                          }
                          if (_isRegisterMode && password.length < 10) {
                            return languageProvider.t(
                              'Nenosiri liwe na angalau herufi 10.',
                              'Password must contain at least 10 characters.',
                            );
                          }
                          return null;
                        },
                        decoration: InputDecoration(
                          labelText: languageProvider.t('Nenosiri', 'Password'),
                          prefixIcon: const Icon(
                            Icons.lock_outline,
                            color: AppColors.teal,
                          ),
                        ),
                      ),
                      if (_isRegisterMode) ...[
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _confirmPasswordController,
                          obscureText: true,
                          autofillHints: const [AutofillHints.newPassword],
                          validator: (value) =>
                              value == _passwordController.text
                              ? null
                              : languageProvider.t(
                                  'Nenosiri halifanani.',
                                  'Passwords do not match.',
                                ),
                          decoration: InputDecoration(
                            labelText: languageProvider.t(
                              'Thibitisha nenosiri',
                              'Confirm password',
                            ),
                            prefixIcon: const Icon(
                              Icons.lock_reset,
                              color: AppColors.teal,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      if (_isRegisterMode)
                        DropdownButtonFormField<UserRole>(
                          initialValue: _selectedRole,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: languageProvider.t(
                              'Aina ya mshiriki',
                              'Participant role',
                            ),
                          ),
                          items:
                              const [
                                    UserRole.admin,
                                    UserRole.host,
                                    UserRole.interpreter,
                                    UserRole.participant,
                                  ]
                                  .map(
                                    (role) => DropdownMenuItem(
                                      value: role,
                                      child: Text(
                                        role.localizedLabel(
                                          languageProvider.isSwahili,
                                        ),
                                      ),
                                    ),
                                  )
                                  .toList(),
                          onChanged: (role) {
                            if (role != null) {
                              setState(() => _selectedRole = role);
                            }
                          },
                        ),
                      if (_isRegisterMode) const SizedBox(height: 14),
                      if (_isRegisterMode)
                        DropdownButtonFormField<SignLanguageType>(
                          initialValue: _selectedSignLanguage,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: languageProvider.t(
                              'Lugha ya alama unayopendelea',
                              'Preferred sign language',
                            ),
                          ),
                          items:
                              const [
                                SignLanguageType.tsl,
                                SignLanguageType.isl,
                              ].map((signLanguage) {
                                return DropdownMenuItem(
                                  value: signLanguage,
                                  child: Text(
                                    signLanguage.localizedLabel(
                                      languageProvider.isSwahili,
                                    ),
                                  ),
                                );
                              }).toList(),
                          onChanged: (signLanguage) {
                            if (signLanguage != null) {
                              setState(
                                () => _selectedSignLanguage = signLanguage,
                              );
                            }
                          },
                        ),
                      if (_errorMessage != null) ...[
                        const SizedBox(height: 16),
                        Text(
                          _errorMessage!,
                          style: const TextStyle(color: AppColors.danger),
                        ),
                      ],
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.privacy_tip_outlined,
                              color: AppColors.teal,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                languageProvider.t(
                                  'Kwenye kifaa hiki, akaunti na nenosiri huhifadhiwa kwa njia salama; ujumbe pia husimbwa.',
                                  'On this device, accounts and passwords are stored securely, and messages are encrypted.',
                                ),
                                style: const TextStyle(
                                  color: AppColors.muted,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        height: 52,
                        child: ElevatedButton(
                          onPressed: _isSubmitting ? null : _submit,
                          child: _isSubmitting
                              ? const CircularProgressIndicator()
                              : Text(
                                  _isRegisterMode
                                      ? languageProvider.t(
                                          'Sajili akaunti',
                                          'Create account',
                                        )
                                      : languageProvider.t('Ingia', 'Sign in'),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
