import 'package:material_ui/material_ui.dart';

import '../data/local_database.dart';
import '../theme/langkah_theme.dart';
import '../widgets/ui.dart';

/// Gerbang wajib: pengguna harus masuk atau mendaftar terlebih dahulu
/// sebelum dapat membuka jurnal Langkahku.
class AuthScreen extends StatefulWidget {
  const AuthScreen({
    super.key,
    required this.db,
    required this.onAuthenticated,
  });

  final LocalDatabase db;
  final ValueChanged<Account> onAuthenticated;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  late bool _register = !widget.db.hasAccounts;
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  bool _obscure = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _setMode(bool register) {
    if (_register == register) return;
    setState(() {
      _register = register;
      _error = null;
    });
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() => _error = null);
    final email = _email.text.trim();
    final pass = _password.text;

    if (_register) {
      if (_name.text.trim().length < 2) {
        setState(() => _error = 'Nama minimal 2 karakter.');
        return;
      }
      if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
        setState(() => _error = 'Masukkan alamat email yang valid.');
        return;
      }
      if (pass.length < 6) {
        setState(() => _error = 'Kata sandi minimal 6 karakter.');
        return;
      }
      if (_confirm.text != pass) {
        setState(() => _error = 'Konfirmasi kata sandi belum cocok.');
        return;
      }
    } else if (email.isEmpty || pass.isEmpty) {
      setState(() => _error = 'Isi email dan kata sandi terlebih dahulu.');
      return;
    }

    setState(() => _busy = true);
    try {
      final account = _register
          ? await widget.db.register(
              name: _name.text,
              email: email,
              password: pass,
            )
          : await widget.db.login(email: email, password: pass);
      if (!mounted) return;
      widget.onAuthenticated(account);
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Tidak dapat mengakses penyimpanan lokal.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [p.bg, p.primarySoft, p.bg],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              top: -110,
              right: -90,
              child: _Glow(color: p.primary.withValues(alpha: 0.10), size: 300),
            ),
            Positioned(
              bottom: -130,
              left: -100,
              child: _Glow(color: p.indigo.withValues(alpha: 0.55), size: 340),
            ),
            SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 36),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: SoftCard(
                      padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(14),
                                  child: Image.asset(
                                    'assets/logo.png',
                                    width: 46,
                                    height: 46,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Langkahku',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: p.text,
                                          fontSize: 20,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: -0.5,
                                        ),
                                      ),
                                      Text(
                                        'Jurnal langkah & istirahat',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(color: p.muted, fontSize: 11.5),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 24),
                            Text(
                              _register ? 'Buat akunmu' : 'Selamat datang kembali',
                              style: TextStyle(
                                color: p.text,
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.6,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _register
                                  ? 'Catatanmu akan tersimpan di akun ini dan tetap ada saat dibuka lagi.'
                                  : 'Masuk untuk melanjutkan jurnal langkahmu.',
                              style: TextStyle(color: p.muted, fontSize: 13, height: 1.5),
                            ),
                            const SizedBox(height: 22),
                            _ModeSwitch(register: _register, onChanged: _setMode),
                            const SizedBox(height: 20),
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 220),
                              switchInCurve: Curves.easeOutCubic,
                              child: _register
                                  ? _RegisterFields(
                                      key: const ValueKey('register'),
                                      name: _name,
                                      email: _email,
                                      password: _password,
                                      confirm: _confirm,
                                      obscure: _obscure,
                                      onToggleObscure: () =>
                                          setState(() => _obscure = !_obscure),
                                      onSubmit: _submit,
                                    )
                                  : _LoginFields(
                                      key: const ValueKey('login'),
                                      email: _email,
                                      password: _password,
                                      obscure: _obscure,
                                      onToggleObscure: () =>
                                          setState(() => _obscure = !_obscure),
                                      onSubmit: _submit,
                                    ),
                            ),
                            if (_error != null) ...[
                              const SizedBox(height: 14),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 11,
                                ),
                                decoration: BoxDecoration(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .error
                                      .withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  _error!,
                                  style: TextStyle(
                                    color: Theme.of(context).colorScheme.error,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 18),
                            SizedBox(
                              width: double.infinity,
                              height: 50,
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  onTap: _busy ? null : _submit,
                                  borderRadius: BorderRadius.circular(14),
                                  child: Container(
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: p.primary,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: _busy
                                        ? SizedBox(
                                            width: 20,
                                            height: 20,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2.2,
                                              color: p.onPrimary,
                                            ),
                                          )
                                        : Text(
                                            _register ? 'Buat Akun' : 'Masuk',
                                            style: TextStyle(
                                              color: p.onPrimary,
                                              fontSize: 14.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 18),
                            Divider(color: p.divider, height: 1),
                            const SizedBox(height: 14),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 7,
                                  height: 7,
                                  margin: const EdgeInsets.only(top: 6),
                                  decoration: BoxDecoration(
                                    color: p.primary,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Data tersimpan lokal di perangkat ini. Tidak ada unggahan ke server, dan riwayatmu tetap ada saat membuka aplikasi lain kali.',
                                    style: TextStyle(
                                      color: p.muted,
                                      fontSize: 11.5,
                                      height: 1.55,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({required this.color, required this.size});
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

class _ModeSwitch extends StatelessWidget {
  const _ModeSwitch({required this.register, required this.onChanged});
  final bool register;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return LayoutBuilder(
      builder: (context, constraints) {
        final half = constraints.maxWidth / 2;
        return Container(
          height: 44,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: p.surfaceAlt,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Stack(
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                left: register ? half : 0,
                top: 0,
                bottom: 0,
                width: half,
                child: Container(
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(9),
                    boxShadow: [
                      BoxShadow(color: p.shadow, blurRadius: 8, offset: const Offset(0, 2)),
                    ],
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: _ModeTab(
                      label: 'Masuk',
                      selected: !register,
                      onTap: () => onChanged(false),
                    ),
                  ),
                  Expanded(
                    child: _ModeTab(
                      label: 'Daftar',
                      selected: register,
                      onTap: () => onChanged(true),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ModeTab extends StatelessWidget {
  const _ModeTab({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: Center(
        child: Text(
          label,
          style: TextStyle(
            color: selected ? p.primary : p.muted,
            fontSize: 13.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _LoginFields extends StatelessWidget {
  const _LoginFields({
    super.key,
    required this.email,
    required this.password,
    required this.obscure,
    required this.onToggleObscure,
    required this.onSubmit,
  });

  final TextEditingController email;
  final TextEditingController password;
  final bool obscure;
  final VoidCallback onToggleObscure;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      _AuthField(
        controller: email,
        label: 'Email',
        hint: 'nama@email.com',
        keyboard: TextInputType.emailAddress,
        onSubmitted: (_) => onSubmit(),
      ),
      const SizedBox(height: 12),
      _AuthField(
        controller: password,
        label: 'Kata sandi',
        hint: 'Minimal 6 karakter',
        obscure: obscure,
        onToggleObscure: onToggleObscure,
        onSubmitted: (_) => onSubmit(),
      ),
    ],
  );
}

class _RegisterFields extends StatelessWidget {
  const _RegisterFields({
    super.key,
    required this.name,
    required this.email,
    required this.password,
    required this.confirm,
    required this.obscure,
    required this.onToggleObscure,
    required this.onSubmit,
  });

  final TextEditingController name;
  final TextEditingController email;
  final TextEditingController password;
  final TextEditingController confirm;
  final bool obscure;
  final VoidCallback onToggleObscure;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      _AuthField(
        controller: name,
        label: 'Nama',
        hint: 'Nama panggilanmu',
        textCapitalization: TextCapitalization.words,
        onSubmitted: (_) => onSubmit(),
      ),
      const SizedBox(height: 12),
      _AuthField(
        controller: email,
        label: 'Email',
        hint: 'nama@email.com',
        keyboard: TextInputType.emailAddress,
        onSubmitted: (_) => onSubmit(),
      ),
      const SizedBox(height: 12),
      _AuthField(
        controller: password,
        label: 'Kata sandi',
        hint: 'Minimal 6 karakter',
        obscure: obscure,
        onToggleObscure: onToggleObscure,
        onSubmitted: (_) => onSubmit(),
      ),
      const SizedBox(height: 12),
      _AuthField(
        controller: confirm,
        label: 'Konfirmasi kata sandi',
        hint: 'Ulangi kata sandi',
        obscure: obscure,
        onToggleObscure: onToggleObscure,
        onSubmitted: (_) => onSubmit(),
      ),
    ],
  );
}

class _AuthField extends StatelessWidget {
  const _AuthField({
    required this.controller,
    required this.label,
    this.hint,
    this.keyboard,
    this.textCapitalization = TextCapitalization.none,
    this.obscure = false,
    this.onToggleObscure,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final String? hint;
  final TextInputType? keyboard;
  final TextCapitalization textCapitalization;
  final bool obscure;
  final VoidCallback? onToggleObscure;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return TextField(
      controller: controller,
      keyboardType: keyboard,
      textCapitalization: textCapitalization,
      obscureText: obscure,
      onSubmitted: onSubmitted,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        hintStyle: TextStyle(color: p.muted.withValues(alpha: 0.55), fontSize: 12.5),
        labelStyle: TextStyle(color: p.muted, fontSize: 12.5),
        filled: true,
        fillColor: p.surfaceAlt,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: p.primary),
        ),
        suffixIcon: onToggleObscure == null
            ? null
            : IconButton(
                icon: Icon(
                  obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                  size: 19,
                  color: p.muted,
                ),
                onPressed: onToggleObscure,
              ),
      ),
      style: TextStyle(color: p.text, fontSize: 14, fontWeight: FontWeight.w600),
    );
  }
}
