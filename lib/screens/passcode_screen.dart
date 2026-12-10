import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../state.dart';

/// Ask for a 4-digit PIN before revealing the app. Shown by [LockGate].
class LockScreen extends StatefulWidget {
  final VoidCallback onUnlocked;

  const LockScreen({super.key, required this.onUnlocked});

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final app = context.read<AppState>();
    if (app.verifyPin(_controller.text)) {
      widget.onUnlocked();
    } else {
      setState(() {
        _error = 'Wrong passcode';
        _controller.clear();
      });
      HapticFeedback.heavyImpact();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Icon(Icons.lock_outline,
                      size: 32, color: theme.colorScheme.primary),
                ),
                const SizedBox(height: 20),
                Text(
                  'InnerForge is locked',
                  style: theme.textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(
                  'Enter your 4-digit passcode',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
                  ),
                ),
                const SizedBox(height: 26),
                SizedBox(
                  width: 200,
                  child: TextField(
                    controller: _controller,
                    autofocus: true,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    maxLength: 4,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: const TextStyle(
                      fontSize: 28,
                      letterSpacing: 14,
                      fontWeight: FontWeight.w700,
                    ),
                    decoration: InputDecoration(
                      counterText: '',
                      errorText: _error,
                      hintText: '••••',
                    ),
                    onChanged: (v) {
                      if (v.length == 4) _submit();
                    },
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: 200,
                  child: FilledButton(
                    onPressed: _submit,
                    child: const Text('Unlock'),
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

/// Used from Settings to set a new passcode.
class SetPasscodeScreen extends StatefulWidget {
  const SetPasscodeScreen({super.key});

  @override
  State<SetPasscodeScreen> createState() => _SetPasscodeScreenState();
}

class _SetPasscodeScreenState extends State<SetPasscodeScreen> {
  final _first = TextEditingController();
  final _second = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _first.dispose();
    _second.dispose();
    super.dispose();
  }

  void _save() {
    if (_first.text.length != 4) {
      setState(() => _error = 'Use exactly 4 digits');
      return;
    }
    if (_first.text != _second.text) {
      setState(() => _error = 'The two PINs do not match');
      return;
    }
    Navigator.of(context).pop(_first.text);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Set passcode')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Choose a 4-digit PIN. There is no recovery — write it down '
            'somewhere safe.',
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _first,
            keyboardType: TextInputType.number,
            obscureText: true,
            maxLength: 4,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              labelText: 'New passcode',
              counterText: '',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _second,
            keyboardType: TextInputType.number,
            obscureText: true,
            maxLength: 4,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              labelText: 'Repeat passcode',
              counterText: '',
              errorText: _error,
            ),
          ),
          const SizedBox(height: 24),
          FilledButton(onPressed: _save, child: const Text('Turn on lock')),
        ],
      ),
    );
  }
}

/// Used from Settings to confirm the PIN before turning the lock off.
class ConfirmPasscodeScreen extends StatefulWidget {
  const ConfirmPasscodeScreen({super.key});

  @override
  State<ConfirmPasscodeScreen> createState() => _ConfirmPasscodeScreenState();
}

class _ConfirmPasscodeScreenState extends State<ConfirmPasscodeScreen> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _check() {
    final app = context.read<AppState>();
    if (app.verifyPin(_controller.text)) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _error = 'Wrong passcode';
        _controller.clear();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Confirm passcode')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text('Enter your current PIN to turn the lock off.'),
          const SizedBox(height: 20),
          TextField(
            controller: _controller,
            keyboardType: TextInputType.number,
            obscureText: true,
            maxLength: 4,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              labelText: 'Passcode',
              counterText: '',
              errorText: _error,
            ),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _check,
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
  }
}
