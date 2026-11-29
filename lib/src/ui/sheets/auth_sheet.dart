import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/catalog_data.dart';
import '../../models/gift_mountain_models.dart';
import '../../state/app_controller.dart';
import '../festive_theme.dart';

class AuthAccountSheet extends StatefulWidget {
  const AuthAccountSheet({
    super.key,
    required this.controller,
    this.onMountainActivated,
    this.initialSignUp = false,
  });

  final GiftMountainController controller;
  final ValueChanged<String>? onMountainActivated;
  final bool initialSignUp;

  @override
  State<AuthAccountSheet> createState() => _AuthAccountSheetState();
}

class _AuthAccountSheetState extends State<AuthAccountSheet> {
  late bool _isSignUp;
  bool _obscurePassword = true;
  bool _handleManuallyEdited = false;
  bool _busy = false;
  String? _error;
  String? _info;

  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _displayNameCtrl = TextEditingController();
  final _usernameCtrl = TextEditingController();
  final _profileNameCtrl = TextEditingController();
  final _profileSlugCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _isSignUp = widget.initialSignUp;
    final user = widget.controller.currentUser;
    if (user != null) {
      _profileNameCtrl.text = user.displayName;
      _profileSlugCtrl.text = user.mountainSlug;
    }
    _displayNameCtrl.addListener(_syncSuggestedHandle);
  }

  void _syncSuggestedHandle() {
    if (_isSignUp && !_handleManuallyEdited) {
      final suggested =
          ModerationValidator.sanitizeSlug(_displayNameCtrl.text);
      _usernameCtrl.value = TextEditingValue(
        text: _displayNameCtrl.text.trim().isEmpty ? '' : suggested,
      );
      setState(() {});
    }
  }

  @override
  void dispose() {
    _displayNameCtrl.removeListener(_syncSuggestedHandle);
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _displayNameCtrl.dispose();
    _usernameCtrl.dispose();
    _profileNameCtrl.dispose();
    _profileSlugCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitAuth() async {
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;

    if (email.isEmpty || !email.contains('@')) {
      setState(() => _error = 'Please enter a valid email address.');
      return;
    }
    if (password.length < 6) {
      setState(
        () => _error = 'Password must be at least 6 characters long.',
      );
      return;
    }
    if (_isSignUp && _displayNameCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Please enter your display name.');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
      _info = null;
    });

    try {
      AppUser user;
      if (_isSignUp) {
        final desiredHandle = _usernameCtrl.text.trim().isEmpty
            ? _displayNameCtrl.text.trim()
            : _usernameCtrl.text.trim();
        user = await widget.controller.repository.signUp(
          email: email,
          password: password,
          displayName: _displayNameCtrl.text.trim(),
          username: desiredHandle,
        );
      } else {
        user = await widget.controller.repository.signIn(
          email: email,
          password: password,
        );
      }

      // Guarantee personal Gift Mountain exists in Firestore and activate it
      final mountain =
          await widget.controller.repository.ensureOwnerMountain(user);
      widget.controller.setPreviewAsVisitor(false);
      await widget.controller.openMountainBySlug(mountain.uniqueSlug);
      widget.onMountainActivated?.call(mountain.uniqueSlug);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString().replaceFirst('Bad state: ', '');
          _busy = false;
        });
      }
    }
  }

  Future<void> _openOrRepairMyMountain(AppUser user) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final mountain =
          await widget.controller.repository.ensureOwnerMountain(user);
      widget.controller.setPreviewAsVisitor(false);
      await widget.controller.openMountainBySlug(mountain.uniqueSlug);
      widget.onMountainActivated?.call(mountain.uniqueSlug);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString().replaceFirst('Bad state: ', '');
          _busy = false;
        });
      }
    }
  }

  Future<void> _saveProfileName(AppUser user) async {
    final name = _profileNameCtrl.text.trim();
    final desiredSlug = ModerationValidator.sanitizeSlug(
      _profileSlugCtrl.text.trim().isEmpty
          ? name
          : _profileSlugCtrl.text.trim(),
    );
    if (name.isEmpty) {
      setState(() => _error = 'Display name cannot be empty.');
      return;
    }
    if (desiredSlug.length < 2) {
      setState(
        () => _error = 'Personal link handle must be at least 2 characters.',
      );
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _info = null;
    });
    try {
      final updated = await widget.controller.repository.updateProfile(
        userId: user.userId,
        displayName: name,
      );
      var mtn =
          await widget.controller.repository.ensureOwnerMountain(updated);
      if (mtn.uniqueSlug != desiredSlug || mtn.ownerDisplayName != name) {
        final available = await widget.controller.repository.isSlugAvailable(
          desiredSlug,
          excludeMountainId: mtn.mountainId,
        );
        if (!available) {
          throw StateError(
            'The handle "/m/$desiredSlug" is already taken by another mountain.',
          );
        }
        mtn = await widget.controller.repository.saveMountain(
          mtn.copyWith(
            ownerDisplayName: name,
            uniqueSlug: desiredSlug,
            title: "$name's Gift Mountain",
          ),
        );
      }
      widget.controller.setPreviewAsVisitor(false);
      await widget.controller.openMountainBySlug(mtn.uniqueSlug);
      widget.onMountainActivated?.call(mtn.uniqueSlug);
      if (mounted) {
        setState(() {
          _busy = false;
          _profileSlugCtrl.text = mtn.uniqueSlug;
          _info = 'Saved! Your link is now /m/${mtn.uniqueSlug}';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e.toString().replaceFirst('Bad state: ', '');
        });
      }
    }
  }

  Future<void> _resetPassword() async {
    setState(() {
      _error = null;
      _info = null;
    });
    try {
      await widget.controller.repository.sendPasswordReset(_emailCtrl.text);
      setState(() {
        _info =
            'Password reset email sent to ${_emailCtrl.text.trim()}. Check your inbox!';
      });
    } catch (e) {
      setState(() => _error = e.toString().replaceFirst('Bad state: ', ''));
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.controller.currentUser;
    final repo = widget.controller.repository;
    final previewSlug = _usernameCtrl.text.trim().isEmpty
        ? 'your-name'
        : ModerationValidator.sanitizeSlug(_usernameCtrl.text);

    return SingleChildScrollView(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 22,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: FestiveTheme.cranberry.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.ac_unit_rounded,
                  color: FestiveTheme.starlightGold,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      user != null
                          ? 'My Gift Mountain Account'
                          : (_isSignUp
                              ? 'Create Your Gift Mountain'
                              : 'Welcome Back'),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      user != null
                          ? 'Manage your profile and personal sharing link'
                          : 'Sign in to customize your 3D character & open gifts',
                      style: const TextStyle(
                        fontSize: 13,
                        color: FestiveTheme.frostMuted,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Close',
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
          const SizedBox(height: 18),

          if (_error != null) ...<Widget>[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0x33EF4444),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.redAccent),
              ),
              child: Row(
                children: <Widget>[
                  const Icon(
                    Icons.error_outline_rounded,
                    color: Color(0xFFFCA5A5),
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _error!,
                      style: const TextStyle(
                        color: Color(0xFFFECACA),
                        fontSize: 13.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],

          if (_info != null) ...<Widget>[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0x2810B981),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: FestiveTheme.pineGreen),
              ),
              child: Row(
                children: <Widget>[
                  const Icon(
                    Icons.check_circle_outline_rounded,
                    color: Color(0xFF6EE7B7),
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _info!,
                      style: const TextStyle(
                        color: Color(0xFFA7F3D0),
                        fontSize: 13.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],

          // SIGNED-IN VIEW (only shown when not actively completing the initial sign-up flow)
          if (user != null && !(_busy && _isSignUp)) ...<Widget>[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: FestiveTheme.cranberry,
                          child: Text(
                            user.displayName.isEmpty
                                ? '🎄'
                                : user.displayName.characters.first
                                    .toUpperCase(),
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                user.displayName,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${user.email} • ${user.isAdmin ? "Administrator" : "Mountain Owner"}',
                                style: const TextStyle(
                                  color: FestiveTheme.frostMuted,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Personal link preview + copy
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: FestiveTheme.midnightBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: Row(
                        children: <Widget>[
                          const Icon(
                            Icons.link_rounded,
                            size: 18,
                            color: FestiveTheme.starlightGold,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Personal Link: /m/${user.mountainSlug}',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: FestiveTheme.starlightGold,
                              ),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () {
                              final base = Uri.base;
                              final url =
                                  (base.scheme == 'http' || base.scheme == 'https')
                                      ? '${base.origin}/mountain/#/m/${user.mountainSlug}'
                                      : 'https://gifting-app-a790f.web.app/mountain/#/m/${user.mountainSlug}';
                              Clipboard.setData(ClipboardData(text: url));
                              setState(() => _info = 'Copied link: $url');
                            },
                            icon: const Icon(Icons.copy_rounded, size: 16),
                            label: const Text('Copy'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _profileNameCtrl,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Your Display Name',
                        prefixIcon: Icon(Icons.badge_outlined),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _profileSlugCtrl,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _saveProfileName(user),
                      decoration: const InputDecoration(
                        labelText: 'Personal Link Handle',
                        prefixText: '/m/',
                        prefixIcon: Icon(Icons.link_rounded),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: <Widget>[
                        FilledButton.icon(
                          onPressed: _busy
                              ? null
                              : () => _openOrRepairMyMountain(user),
                          icon: _busy
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.landscape_rounded),
                          label: const Text('Open My Mountain'),
                        ),
                        OutlinedButton.icon(
                          onPressed:
                              _busy ? null : () => _saveProfileName(user),
                          icon: const Icon(Icons.check_rounded),
                          label: const Text('Save Name & Handle'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (!repo.isLiveFirebase) ...<Widget>[
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      const Text(
                        'Demo Mode Role:',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: FestiveTheme.starlightGold,
                        ),
                      ),
                      ActionChip(
                        avatar: const Icon(Icons.person, size: 18),
                        label: const Text('Owner (Klint)'),
                        onPressed: () async {
                          await repo.signInAsDemoRole(UserRole.owner);
                          if (context.mounted) Navigator.of(context).pop();
                        },
                      ),
                      ActionChip(
                        avatar:
                            const Icon(Icons.admin_panel_settings, size: 18),
                        label: const Text('Platform Admin'),
                        onPressed: () async {
                          await repo.signInAsDemoRole(UserRole.admin);
                          if (context.mounted) Navigator.of(context).pop();
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: _busy
                  ? null
                  : () async {
                      await repo.signOut();
                      if (context.mounted) Navigator.of(context).pop();
                    },
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Sign Out'),
            ),
          ] else ...<Widget>[
            // SIGN IN / CREATE ACCOUNT VIEW
            SegmentedButton<bool>(
              segments: const <ButtonSegment<bool>>[
                ButtonSegment<bool>(
                  value: false,
                  icon: Icon(Icons.login_rounded),
                  label: Text('Sign In'),
                ),
                ButtonSegment<bool>(
                  value: true,
                  icon: Icon(Icons.auto_awesome_rounded),
                  label: Text('Create Account'),
                ),
              ],
              selected: <bool>{_isSignUp},
              onSelectionChanged: _busy
                  ? null
                  : (s) {
                      setState(() {
                        _isSignUp = s.first;
                        _error = null;
                        _info = null;
                      });
                    },
            ),
            const SizedBox(height: 18),
            if (_isSignUp) ...<Widget>[
              TextField(
                controller: _displayNameCtrl,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Your Display Name',
                  hintText: 'e.g. Klint',
                  prefixIcon: Icon(Icons.person_outline_rounded),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _usernameCtrl,
                textInputAction: TextInputAction.next,
                onChanged: (_) {
                  _handleManuallyEdited = true;
                  setState(() {});
                },
                decoration: InputDecoration(
                  labelText: 'Personal Sharing Link Handle',
                  hintText: 'e.g. klint',
                  helperText: 'Friends will visit: /m/$previewSlug',
                  helperStyle: const TextStyle(
                    color: FestiveTheme.starlightGold,
                    fontSize: 12.5,
                  ),
                  prefixIcon: const Icon(Icons.link_rounded),
                ),
              ),
              const SizedBox(height: 12),
            ],
            TextField(
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Email Address',
                hintText: 'you@example.com',
                prefixIcon: Icon(Icons.email_outlined),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _passwordCtrl,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submitAuth(),
              decoration: InputDecoration(
                labelText: 'Password',
                hintText: _isSignUp ? 'At least 6 characters' : 'Your password',
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                suffixIcon: IconButton(
                  tooltip:
                      _obscurePassword ? 'Show password' : 'Hide password',
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: _busy ? null : _submitAuth,
              icon: _busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Icon(
                      _isSignUp
                          ? Icons.celebration_rounded
                          : Icons.login_rounded,
                    ),
              label: Text(
                _busy
                    ? (_isSignUp
                        ? 'Building Your 3D Mountain...'
                        : 'Signing In...')
                    : (_isSignUp
                        ? 'Create Account & Build Mountain'
                        : 'Sign In to My Mountain'),
              ),
            ),
            if (!_isSignUp) ...<Widget>[
              const SizedBox(height: 8),
              Center(
                child: TextButton(
                  onPressed: _busy ? null : _resetPassword,
                  child: const Text('Forgot password? Send reset link'),
                ),
              ),
            ],
            if (!repo.isLiveFirebase) ...<Widget>[
              const Divider(height: 24),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: <Widget>[
                  OutlinedButton.icon(
                    onPressed: () async {
                      await repo.signInAsDemoRole(UserRole.owner);
                      if (context.mounted) Navigator.of(context).pop();
                    },
                    icon: const Icon(Icons.bolt_rounded),
                    label: const Text('Demo Sign-In (Klint)'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () async {
                      await repo.signInAsDemoRole(UserRole.admin);
                      if (context.mounted) Navigator.of(context).pop();
                    },
                    icon: const Icon(Icons.shield_outlined),
                    label: const Text('Demo Admin'),
                  ),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }
}
