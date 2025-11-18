import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  } catch (e) {
    // If firebase_options.dart is not configured yet, show a friendly screen.
  }
  runApp(const FirebaseLoginApp());
}

class FirebaseLoginApp extends StatefulWidget {
  const FirebaseLoginApp({super.key});
  @override
  State<FirebaseLoginApp> createState() => _FirebaseLoginAppState();
}

class _FirebaseLoginAppState extends State<FirebaseLoginApp> {
  ThemeMode _mode = ThemeMode.system;
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Firebase Login',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple), useMaterial3: true),
      darkTheme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple, brightness: Brightness.dark), useMaterial3: true),
      themeMode: _mode,
      home: AuthGate(
        isDark: _mode == ThemeMode.dark,
        onToggleTheme: (v) => setState(() => _mode = v ? ThemeMode.dark : ThemeMode.light),
      ),
    );
  }
}

class AuthGate extends StatelessWidget {
  final bool isDark;
  final ValueChanged<bool> onToggleTheme;
  const AuthGate({super.key, required this.isDark, required this.onToggleTheme});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        final user = snapshot.data;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Firebase Login'),
            actions: [
              if (user != null)
                IconButton(onPressed: () => FirebaseAuth.instance.signOut(), icon: const Icon(Icons.logout)),
              Row(children: [
                const Icon(Icons.light_mode, size: 18),
                Switch(value: isDark, onChanged: onToggleTheme),
                const Icon(Icons.dark_mode, size: 18),
                const SizedBox(width: 8),
              ]),
            ],
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: snapshot.connectionState == ConnectionState.waiting
                    ? const CircularProgressIndicator()
                    : (user == null ? const LoginRegisterCard() : UserHome(user: user)),
              ),
            ),
          ),
        );
      },
    );
  }
}

class LoginRegisterCard extends StatefulWidget {
  const LoginRegisterCard({super.key});

  @override
  State<LoginRegisterCard> createState() => _LoginRegisterCardState();
}

class _LoginRegisterCardState extends State<LoginRegisterCard> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _registerMode = false;
  String? _error;
  bool _busy = false;

  Future<void> _submit() async {
    setState(() { _busy = true; _error = null; });
    try {
      final auth = FirebaseAuth.instance;
      if (_registerMode) {
        await auth.createUserWithEmailAndPassword(email: _email.text.trim(), password: _password.text);
        await auth.currentUser?.sendEmailVerification();
      } else {
        await auth.signInWithEmailAndPassword(email: _email.text.trim(), password: _password.text);
      }
    } on FirebaseAuthException catch (e) {
      setState(() => _error = e.message ?? e.code);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resetPassword() async {
    if (_email.text.trim().isEmpty) {
      setState(() => _error = 'Enter your email to reset password');
      return;
    }
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: _email.text.trim());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Password reset email sent.')));
      }
    } catch (e) {
      setState(() => _error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_registerMode ? 'Create account' : 'Sign in', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              TextFormField(
                controller: _email,
                decoration: const InputDecoration(labelText: 'Email'),
                keyboardType: TextInputType.emailAddress,
                validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _password,
                decoration: const InputDecoration(labelText: 'Password'),
                obscureText: true,
                validator: (v) => (v == null || v.length < 6) ? 'At least 6 characters' : null,
              ),
              const SizedBox(height: 12),
              if (_error != null) Text(_error!, style: const TextStyle(color: Colors.red)),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _busy ? null : () { if (_formKey.currentState!.validate()) _submit(); },
                  child: _busy ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)) : Text(_registerMode ? 'Register' : 'Login'),
                ),
              ),
              TextButton(onPressed: _busy ? null : _resetPassword, child: const Text('Forgot password?')),
              TextButton(
                onPressed: _busy ? null : () => setState(() => _registerMode = !_registerMode),
                child: Text(_registerMode ? 'Already have an account? Sign in' : 'Create an account'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class UserHome extends StatelessWidget {
  final User user;
  const UserHome({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('You are logged in!', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Text('UID: ${user.uid}'),
            Text('Email: ${user.email ?? "(none)"}'),
            Text('Verified: ${user.emailVerified}'),
            const SizedBox(height: 12),
            Row(
              children: [
                FilledButton(onPressed: () => FirebaseAuth.instance.signOut(), child: const Text('Sign out')),
                const SizedBox(width: 8),
                if (!(user.emailVerified))
                  OutlinedButton(
                    onPressed: () async {
                      await user.sendEmailVerification();
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Verification email sent.')));
                    },
                    child: const Text('Resend verification email'),
                  ),
              ],
            )
          ],
        ),
      ),
    );
  }
}
