import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'cloud_accounts.dart';
import 'design.dart';
import 'language.dart';

enum _AccountAction { signIn, signOut }

/// Opens the same account center on Android and web.
class AccountCenterButton extends StatefulWidget {
  const AccountCenterButton({
    super.key,
    this.cloud,
    required this.onSignIn,
    required this.onSignOut,
  });

  final CloudAccounts? cloud;
  final Future<void> Function() onSignIn, onSignOut;

  @override
  State<AccountCenterButton> createState() => _AccountCenterButtonState();
}

class _AccountCenterButtonState extends State<AccountCenterButton> {
  bool _busy = false;

  Future<void> _open() async {
    setState(() => _busy = true);
    try {
      final action = await showDialog<_AccountAction>(
        context: context,
        builder: (context) => AnimatedBuilder(
          animation: widget.cloud ?? const AlwaysStoppedAnimation(0),
          builder: (context, _) {
            final cloud = widget.cloud;
            return Dialog(
              alignment: Alignment.topRight,
              insetPadding: const EdgeInsets.fromLTRB(12, 68, 12, 12),
              constraints: const BoxConstraints(maxWidth: 400),
              backgroundColor: AppPalette.soft,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(28),
              ),
              clipBehavior: Clip.antiAlias,
              child: AccountCenterPanel(
                user: cloud?.user,
                status: cloud?.accountError ?? cloud?.sync?.status,
                syncing: cloud?.sync?.busy == true,
                onSync: cloud?.sync == null ? null : () => cloud!.sync!.sync(),
                onClose: () => Navigator.pop(context),
                onSignIn: () => Navigator.pop(context, _AccountAction.signIn),
                onSignOut: () => Navigator.pop(context, _AccountAction.signOut),
              ),
            );
          },
        ),
      );
      if (!mounted) return;
      if (action == _AccountAction.signIn) await widget.onSignIn();
      if (action == _AccountAction.signOut) await widget.onSignOut();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: AppText(
              'Could not update your sign-in. Please try again.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.cloud ?? const AlwaysStoppedAnimation(0),
    builder: (context, _) => IconButton(
      key: const ValueKey('account-center-button'),
      tooltip: tr(context, 'Account center'),
      onPressed: _busy || widget.cloud?.switching == true ? null : _open,
      icon: AccountAvatar(user: widget.cloud?.user, size: 34),
    ),
  );
}

String? _metadata(User? user, String key) {
  final value = user?.userMetadata?[key];
  return value is String && value.trim().isNotEmpty ? value.trim() : null;
}

bool _signedIn(User? user) => user != null && !user.isAnonymous;

String? _name(User? user) =>
    _metadata(user, 'full_name') ?? _metadata(user, 'name');

class AccountAvatar extends StatelessWidget {
  const AccountAvatar({super.key, this.user, this.size = 76});
  final User? user;
  final double size;

  @override
  Widget build(BuildContext context) {
    final signedIn = _signedIn(user);
    final name = _name(user) ?? user?.email;
    final photo = _metadata(user, 'avatar_url') ?? _metadata(user, 'picture');
    final uri = photo == null ? null : Uri.tryParse(photo);
    final fallback = Center(
      child: signedIn && name != null && name.isNotEmpty
          ? Text(
              name.characters.first.toUpperCase(),
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                color: Colors.white,
                fontSize: size * .43,
                fontWeight: FontWeight.w600,
              ),
            )
          : Icon(
              Icons.person_outline_rounded,
              color: Colors.white,
              size: size * .6,
            ),
    );
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: AppPalette.primary.withValues(alpha: .3)),
        ),
        child: ClipOval(
          child: ColoredBox(
            color: AppPalette.primary,
            child: signedIn && uri?.scheme == 'https' && uri!.host.isNotEmpty
                ? Image.network(
                    photo!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => fallback,
                    loadingBuilder: (_, child, progress) =>
                        progress == null ? child : fallback,
                  )
                : fallback,
          ),
        ),
      ),
    );
  }
}

class AccountCenterPanel extends StatelessWidget {
  const AccountCenterPanel({
    super.key,
    this.user,
    this.status,
    this.syncing = false,
    this.onSync,
    required this.onClose,
    required this.onSignIn,
    required this.onSignOut,
  });

  final User? user;
  final String? status;
  final bool syncing;
  final VoidCallback? onSync;
  final VoidCallback onClose, onSignIn, onSignOut;

  @override
  Widget build(BuildContext context) {
    final signedIn = _signedIn(user);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: AppText(
                  'Account center',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              IconButton(
                tooltip: tr(context, 'Close'),
                onPressed: onClose,
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Center(child: AccountAvatar(user: user)),
          const SizedBox(height: 14),
          Text(
            signedIn
                ? _name(user) ?? tr(context, 'Your account')
                : tr(context, 'Guest'),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          if (signedIn && user?.email != null) ...[
            const SizedBox(height: 6),
            Text(user!.email!, textAlign: TextAlign.center),
          ],
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(
                  signedIn ? Icons.cloud_outlined : Icons.phone_android_rounded,
                  color: AppPalette.primary,
                  size: 28,
                ),
                const SizedBox(height: 10),
                AppText(
                  signedIn ? 'Your learning progress' : 'Playing as a guest',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                AppText(
                  signedIn ? status ?? 'Progress is saved on this device.' : 'Guest progress stays on this device. Sign in to save your learning progress across devices.',
                  textAlign: TextAlign.center,
                ),
                if (signedIn && onSync != null) ...[
                  const SizedBox(height: 10),
                  TextButton.icon(
                    onPressed: syncing ? null : onSync,
                    icon: syncing
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.sync_rounded),
                    label: AppText(syncing ? 'Syncing progress…' : 'Sync now'),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),
          if (signedIn)
            OutlinedButton.icon(
              onPressed: onSignOut,
              icon: const Icon(Icons.logout_rounded),
              label: const AppText('Sign out'),
            )
          else
            FilledButton.icon(
              onPressed: onSignIn,
              icon: SvgPicture.asset(
                'assets/google-mark.svg',
                width: 20,
                height: 20,
              ),
              label: const AppText('Sign in with Google'),
            ),
          const SizedBox(height: 10),
          AppText(
            signedIn
                ? 'Signing out keeps your saved progress on this device.'
                : 'You can keep playing without an account.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: AppPalette.muted),
          ),
        ],
      ),
    );
  }
}
