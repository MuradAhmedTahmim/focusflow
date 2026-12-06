import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/stats_provider.dart';
import '../providers/subscription_provider.dart';
import '../providers/sync_provider.dart';
import '../providers/task_provider.dart';
import '../providers/timer_provider.dart';
import '../services/audio_service.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../config/constants.dart';
import '../config/theme.dart';
import '../utils/links.dart';
import '../utils/paywall_helper.dart';
import '../widgets/premium_badge.dart';
import 'login_screen.dart';
import 'paywall_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Settings',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      body: Consumer2<AuthProvider, SettingsProvider>(
        builder: (context, auth, settings, child) {
          return ListView(
            padding: EdgeInsets.symmetric(
              horizontal: screenWidth * 0.05,
              vertical: 16,
            ),
            children: [
              _buildAccountSection(context, auth, screenWidth),
              SizedBox(height: screenWidth * 0.06),
              _buildPremiumSection(context, screenWidth),
              SizedBox(height: screenWidth * 0.06),
              _buildTimerSection(context, settings, screenWidth),
              SizedBox(height: screenWidth * 0.06),
              _buildAppearanceSection(context, settings, screenWidth),
              SizedBox(height: screenWidth * 0.06),
              _buildSoundSection(context, screenWidth),
              SizedBox(height: screenWidth * 0.06),
              _buildAboutSection(context, auth, screenWidth),
            ],
          );
        },
      ),
    );
  }

  Widget _buildAccountSection(
      BuildContext context, AuthProvider auth, double screenWidth) {
    final theme = Theme.of(context);
    if (auth.isSignedIn) {
      return _buildCard(
        context: context,
        screenWidth: screenWidth,
        child: Row(
          children: [
            CircleAvatar(
              radius: screenWidth * 0.06,
              backgroundColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
              backgroundImage:
                  auth.photoUrl != null ? NetworkImage(auth.photoUrl!) : null,
              child: auth.photoUrl == null
                  ? Icon(Icons.person,
                      size: screenWidth * 0.06, color: Theme.of(context).colorScheme.primary)
                  : null,
            ),
            SizedBox(width: screenWidth * 0.04),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    auth.displayName ?? 'User',
                    style: TextStyle(
                      fontSize: screenWidth * 0.04,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    auth.email ?? '',
                    style: TextStyle(
                      fontSize: screenWidth * 0.033,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.logout, color: Colors.red),
              onPressed: () => _showSignOutDialog(context, auth),
            ),
          ],
        ),
      );
    }

    return _buildCard(
      context: context,
      screenWidth: screenWidth,
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: CircleAvatar(
          radius: screenWidth * 0.055,
          backgroundColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
          child: Icon(Icons.person_outline,
              color: Theme.of(context).colorScheme.primary, size: screenWidth * 0.055),
        ),
        title: Text(
          'Sign In',
          style: TextStyle(
            fontSize: screenWidth * 0.04,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          'Sync data across devices',
          style: TextStyle(fontSize: screenWidth * 0.032),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const LoginScreen()),
          );
        },
      ),
    );
  }

  Widget _buildPremiumSection(BuildContext context, double screenWidth) {
    return Consumer<SubscriptionProvider>(
      builder: (context, sub, child) {
        if (sub.isPremium) {
          return _buildCard(
            context: context,
            screenWidth: screenWidth,
            child: Row(
              children: [
                Icon(Icons.workspace_premium,
                    color: Colors.amber.shade700, size: screenWidth * 0.07),
                SizedBox(width: screenWidth * 0.04),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'FocusFlow Pro',
                        style: TextStyle(
                          fontSize: screenWidth * 0.04,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'All premium features unlocked',
                        style: TextStyle(
                          fontSize: screenWidth * 0.032,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.check_circle,
                    color: Colors.green, size: screenWidth * 0.06),
              ],
            ),
          );
        }

        return GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const PaywallScreen()),
            );
          },
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.all(screenWidth * 0.045),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Theme.of(context).colorScheme.primary,
                  Theme.of(context).colorScheme.primary.withValues(alpha: 0.75),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Icon(Icons.workspace_premium,
                    color: Colors.white, size: screenWidth * 0.08),
                SizedBox(width: screenWidth * 0.04),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Upgrade to Pro',
                        style: TextStyle(
                          fontSize: screenWidth * 0.045,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Cloud sync, unlimited categories & more',
                        style: TextStyle(
                          fontSize: screenWidth * 0.032,
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right,
                    color: Colors.white, size: screenWidth * 0.06),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTimerSection(
      BuildContext context, SettingsProvider settings, double screenWidth) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            'Timer',
            style: TextStyle(
              fontSize: screenWidth * 0.04,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
            ),
          ),
        ),
        _buildCard(
          context: context,
          screenWidth: screenWidth,
          child: Column(
            children: [
              _buildDurationTile(
                context: context,
                title: 'Focus Duration',
                minutes: settings.workDuration ~/ 60,
                onChanged: (minutes) =>
                    settings.setWorkDuration(minutes * 60),
                min: 1,
                max: 60,
              ),
              const Divider(height: 1),
              _buildDurationTile(
                context: context,
                title: 'Short Break',
                minutes: settings.shortBreakDuration ~/ 60,
                onChanged: (minutes) =>
                    settings.setShortBreakDuration(minutes * 60),
                min: 1,
                max: 30,
              ),
              const Divider(height: 1),
              _buildDurationTile(
                context: context,
                title: 'Long Break',
                minutes: settings.longBreakDuration ~/ 60,
                onChanged: (minutes) =>
                    settings.setLongBreakDuration(minutes * 60),
                min: 1,
                max: 60,
              ),
              const Divider(height: 1),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Auto-start breaks',
                    style: TextStyle(fontSize: screenWidth * 0.038)),
                value: settings.autoStartBreaks,
                onChanged: (v) => settings.setAutoStartBreaks(v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Auto-start focus',
                    style: TextStyle(fontSize: screenWidth * 0.038)),
                value: settings.autoStartWork,
                onChanged: (v) => settings.setAutoStartWork(v),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDurationTile({
    required BuildContext context,
    required String title,
    required int minutes,
    required ValueChanged<int> onChanged,
    required int min,
    required int max,
  }) {
    final screenWidth = MediaQuery.of(context).size.width;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title, style: TextStyle(fontSize: screenWidth * 0.038)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$minutes min',
              style: TextStyle(
                fontSize: screenWidth * 0.036,
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w500,
              )),
          const SizedBox(width: 4),
          const Icon(Icons.chevron_right, size: 20),
        ],
      ),
      onTap: () => _showDurationPicker(context, title, minutes, onChanged, min, max),
    );
  }

  void _showDurationPicker(BuildContext context, String title, int current,
      ValueChanged<int> onChanged, int min, int max) {
    int value = current;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(title),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('$value minutes',
                  style: const TextStyle(
                      fontSize: 24, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              Slider(
                value: value.toDouble(),
                min: min.toDouble(),
                max: max.toDouble(),
                divisions: max - min,
                onChanged: (v) => setState(() => value = v.round()),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                onChanged(value);
                Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppearanceSection(
      BuildContext context, SettingsProvider settings, double screenWidth) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            'Appearance',
            style: TextStyle(
              fontSize: screenWidth * 0.04,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
            ),
          ),
        ),
        _buildCard(
          context: context,
          screenWidth: screenWidth,
          child: Column(
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Dark Mode',
                    style: TextStyle(fontSize: screenWidth * 0.038)),
                subtitle: Text('Switch to dark theme',
                    style: TextStyle(fontSize: screenWidth * 0.032)),
                secondary: Icon(
                  settings.isDarkMode ? Icons.dark_mode : Icons.light_mode,
                  color: Theme.of(context).colorScheme.primary,
                ),
                value: settings.isDarkMode,
                onChanged: (v) => settings.setDarkMode(v),
              ),
              const Divider(height: 1),
              _buildAccentPicker(context, settings, screenWidth),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAccentPicker(
      BuildContext context, SettingsProvider settings, double screenWidth) {
    final isPremium = context.watch<SubscriptionProvider>().isPremium;
    final swatch = screenWidth * 0.09;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(Icons.palette,
              color: Theme.of(context).colorScheme.primary),
          title: Text('Color Theme',
              style: TextStyle(fontSize: screenWidth * 0.038)),
          trailing: isPremium ? null : const PremiumBadge(size: 16),
        ),
        Wrap(
          spacing: screenWidth * 0.03,
          runSpacing: screenWidth * 0.03,
          children: AppTheme.accentColors.entries.map((entry) {
            final isDefault = entry.key == AppTheme.accentColors.keys.first;
            final isSelected = isPremium
                ? settings.accentName == entry.key
                : isDefault;
            return Tooltip(
              message: entry.key,
              child: GestureDetector(
                onTap: () {
                  if (isPremium) {
                    settings.setAccent(entry.key);
                  } else if (!isDefault) {
                    PaywallHelper.showPaywallIfNeeded(context);
                  }
                },
                child: Container(
                  width: swatch,
                  height: swatch,
                  decoration: BoxDecoration(
                    color: entry.value,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isSelected
                          ? Theme.of(context).colorScheme.onSurface
                          : Colors.transparent,
                      width: 2.5,
                    ),
                  ),
                  child: !isPremium && !isDefault
                      ? Icon(Icons.lock,
                          size: swatch * 0.45, color: Colors.white)
                      : isSelected
                          ? Icon(Icons.check,
                              size: swatch * 0.5, color: Colors.white)
                          : null,
                ),
              ),
            );
          }).toList(),
        ),
        SizedBox(height: screenWidth * 0.02),
      ],
    );
  }

  Widget _buildSoundSection(BuildContext context, double screenWidth) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Row(
            children: [
              Text(
                'Ambient Sounds',
                style: TextStyle(
                  fontSize: screenWidth * 0.04,
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
              if (!context.watch<SubscriptionProvider>().isPremium) ...[
                const SizedBox(width: 8),
                const PremiumBadge(size: 14),
              ],
            ],
          ),
        ),
        Consumer2<AudioService, SubscriptionProvider>(
          builder: (context, audioService, sub, child) => _buildCard(
            context: context,
            screenWidth: screenWidth,
            child: Column(
              children: AmbientSound.values.map((sound) {
                final isSelected = audioService.currentSound == sound;
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    sound == AmbientSound.none
                        ? Icons.volume_off
                        : Icons.music_note,
                    color: isSelected ? Theme.of(context).colorScheme.primary : null,
                  ),
                  title: Text(
                    AudioService.getSoundName(sound),
                    style: TextStyle(
                      fontSize: screenWidth * 0.038,
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.normal,
                      color: isSelected ? Theme.of(context).colorScheme.primary : null,
                    ),
                  ),
                  trailing: isSelected
                      ? Icon(Icons.check, color: Theme.of(context).colorScheme.primary)
                      : (!sub.isPremium && sound != AmbientSound.none
                          ? Icon(Icons.lock_outline,
                              size: 18, color: Colors.grey.shade500)
                          : null),
                  onTap: () {
                    if (sound != AmbientSound.none && !sub.isPremium) {
                      PaywallHelper.showPaywallIfNeeded(context);
                      return;
                    }
                    audioService.play(sound);
                  },
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAboutSection(
      BuildContext context, AuthProvider auth, double screenWidth) {
    final titleStyle = TextStyle(fontSize: screenWidth * 0.038);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            'About',
            style: TextStyle(
              fontSize: screenWidth * 0.04,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade600,
            ),
          ),
        ),
        Container(
          padding: EdgeInsets.all(screenWidth * 0.04),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.mail_outline),
                title: Text('Contact Support', style: titleStyle),
                subtitle: const Text(AppConstants.supportEmail),
                onTap: () => openLink(context, AppConstants.supportMailto),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.privacy_tip_outlined),
                title: Text('Privacy Policy', style: titleStyle),
                trailing: const Icon(Icons.open_in_new, size: 18),
                onTap: () => openLink(context, AppConstants.privacyPolicyUrl),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.description_outlined),
                title: Text('Terms of Use', style: titleStyle),
                trailing: const Icon(Icons.open_in_new, size: 18),
                onTap: () => openLink(context, AppConstants.termsUrl),
              ),
              if (context.watch<SubscriptionProvider>().isPremium)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.credit_card),
                  title: Text('Manage Subscription', style: titleStyle),
                  trailing: const Icon(Icons.open_in_new, size: 18),
                  onTap: () =>
                      openLink(context, AppConstants.manageSubscriptionsUrl),
                ),
              if (auth.isSignedIn)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.delete_forever, color: Colors.red),
                  title: Text('Delete Account',
                      style: titleStyle.copyWith(color: Colors.red)),
                  onTap: () => _showDeleteAccountDialog(context, auth),
                ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.info_outline),
                title: Text('Version', style: titleStyle),
                trailing: FutureBuilder<PackageInfo>(
                  future: PackageInfo.fromPlatform(),
                  builder: (context, snap) => Text(
                    snap.hasData ? snap.data!.version : '',
                    style: TextStyle(
                        fontSize: screenWidth * 0.035, color: Colors.grey),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCard({
    required BuildContext context,
    required double screenWidth,
    required Widget child,
  }) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(screenWidth * 0.04),
      decoration: BoxDecoration(
        color: theme.cardTheme.color ?? theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.1),
        ),
      ),
      child: child,
    );
  }

  void _showDeleteAccountDialog(BuildContext context, AuthProvider auth) {
    final isPremium = context.read<SubscriptionProvider>().isPremium;
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Account?'),
        content: Text(
          'This permanently deletes your FocusFlow account and all tasks and '
          'sessions stored in the cloud. Data saved on this device is kept.'
          '${isPremium ? '\n\nDeleting your account does NOT cancel your '
              'subscription. Cancel it in Google Play first to stop future '
              'charges.' : ''}'
          '\n\nYou will be asked to confirm with Google.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              final messenger = ScaffoldMessenger.of(context);
              final sync = context.read<SyncProvider>();
              final error = await auth.deleteAccount();
              // The cloud copy is gone; local data now belongs to no account.
              if (error == null) await sync.forgetSyncedAccount();
              messenger.showSnackBar(SnackBar(
                content: Text(error ?? 'Your account has been deleted.'),
              ));
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _showSignOutDialog(BuildContext context, AuthProvider auth) {
    final sync = context.read<SyncProvider>();
    final uid = auth.user?.uid;
    // Synced data is safe in the cloud, so it's removed from this device on
    // sign-out; otherwise it would be merged into the next account that signs
    // in here.
    final clearsDevice = uid != null && sync.syncedUid == uid;
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sign Out'),
        content: Text(clearsDevice
            ? 'Your tasks and history are saved in your account and will be '
                'removed from this device. Sign in again to get them back.'
            : 'Are you sure you want to sign out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              if (clearsDevice) {
                context.read<TimerProvider>().setActiveTask(null);
                await sync.clearLocalDataFor(
                  uid,
                  context.read<TaskProvider>(),
                  context.read<StatsProvider>(),
                );
              }
              await auth.signOut();
            },
            child: const Text('Sign Out', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
