import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../providers/app_auth_provider.dart';
import '../providers/profile_provider.dart';
import 'call_screen.dart';
import 'chat_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _codeController = TextEditingController();

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _link() async {
    final profile = context.read<ProfileProvider>();
    final ok = await profile.linkPartner(_codeController.text);
    if (!mounted) return;

    if (ok) _codeController.clear();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok ? 'You are now partners! 🤝' : profile.error ?? 'Failed'),
      ),
    );
  }

  Future<void> _confirmUnlink() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Unlink partner?'),
        content: const Text('You will both stop seeing each other.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Unlink'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await context.read<ProfileProvider>().unlinkPartner();
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileProvider>();
    final me = profile.me;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Log out',
            onPressed: () => context.read<AppAuthProvider>().signOut(),
          ),
        ],
      ),
      body: me == null
          ? const Center(child: CircularProgressIndicator())
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 500),
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    CircleAvatar(
                      radius: 36,
                      child: Text(
                        me.name.isNotEmpty ? me.name[0].toUpperCase() : '?',
                        style: const TextStyle(fontSize: 28),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      me.name,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text(me.email, textAlign: TextAlign.center),
                    const SizedBox(height: 24),

                    // Invite code card
                    Card(
                      child: ListTile(
                        title: const Text('Your invite code'),
                        subtitle: Text(
                          me.inviteCode,
                          style: TextStyle(
                            fontSize: 24,
                            letterSpacing: 4,
                            fontWeight: FontWeight.bold,
                            color: colors.primary,
                          ),
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.copy),
                          tooltip: 'Copy code',
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: me.inviteCode));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Code copied')),
                            );
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Partner card, fades between "link" and "linked" states
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 400),
                          child: me.partnerId == null
                              ? _buildLinkForm(profile)
                              : _buildPartnerInfo(profile),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildLinkForm(ProfileProvider profile) {
    return Column(
      key: const ValueKey('link-form'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Add your partner', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 4),
        const Text("Enter your partner's invite code."),
        const SizedBox(height: 12),
        TextField(
          controller: _codeController,
          maxLength: 6,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(
            labelText: 'Partner code',
            prefixIcon: Icon(Icons.vpn_key_outlined),
            border: OutlineInputBorder(),
          ),
        ),
        FilledButton.icon(
          onPressed: profile.isBusy ? null : _link,
          icon: profile.isBusy
              ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.link),
          label: const Text('Link partner'),
        ),
      ],
    );
  }

  Widget _buildPartnerInfo(ProfileProvider profile) {
    final partner = profile.partner;
    final me = profile.me!;

    return Column(
      key: const ValueKey('partner-info'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Your partner', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        if (partner == null)
          const Center(child: CircularProgressIndicator())
        else ...[
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(
              child: Text(
                partner.name.isNotEmpty ? partner.name[0].toUpperCase() : '?',
              ),
            ),
            title: Text(partner.name),
            subtitle: Text(partner.email),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ChatScreen(me: me, partner: partner),
                    ),
                  ),
                  icon: const Icon(Icons.chat_bubble_outline),
                  label: const Text('Chat'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => CallScreen(
                        partnerName: partner.name,
                        begin: (session) => session.startCall(
                          myUid: me.uid,
                          myName: me.name,
                          partnerUid: partner.uid,
                        ),
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.videocam_outlined),
                  label: const Text('Video call'),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _confirmUnlink,
          icon: const Icon(Icons.link_off),
          label: const Text('Unlink partner'),
        ),
      ],
    );
  }
}