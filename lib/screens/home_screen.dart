// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/meeting_model.dart';
import '../providers/auth_provider.dart';
import '../providers/language_provider.dart';
import '../providers/meeting_provider.dart';
import '../theme/app_theme.dart';
import '../utils/meeting_invite.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _meetingIdController = TextEditingController();
  bool _showJoinInput = false;

  @override
  void dispose() {
    _meetingIdController.dispose();
    super.dispose();
  }

  Future<void> _changeLanguage(LanguageProvider language) async {
    try {
      await language.toggleLanguage();
    } catch (error) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          library: 'IDMPHI language preference',
        ),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            language.t(
              'Imeshindikana kuhifadhi lugha.',
              'Could not save the language preference.',
            ),
          ),
        ),
      );
    }
  }

  Future<void> _signOut(AuthProvider auth, LanguageProvider language) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          language.t('Ondoa wasifu wa kifaa?', 'Remove this device profile?'),
        ),
        content: Text(
          language.t(
            'Wasifu wako wa ndani utaondolewa. Historia ya chat haitafutwa.',
            'Your local profile will be removed. Chat history will remain.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(language.t('Ghairi', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(language.t('Ondoa wasifu', 'Remove profile')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await auth.signOut();
      if (mounted) {
        Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
      }
    } catch (error) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          library: 'IDMPHI profile removal',
        ),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            language.t(
              'Imeshindikana kuondoa wasifu.',
              'Could not remove the profile.',
            ),
          ),
        ),
      );
    }
  }

  DateTime? _lastBackPress;

  /// The home screen is the root: ask for a second back press before the app
  /// closes instead of exiting immediately.
  void _handleRootBack() {
    final now = DateTime.now();
    final last = _lastBackPress;
    if (last != null && now.difference(last) < const Duration(seconds: 2)) {
      SystemNavigator.pop();
      return;
    }
    _lastBackPress = now;
    final language = context.read<LanguageProvider>();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          content: Text(
            language.t(
              'Bonyeza tena kurudi nyuma ili kufunga app.',
              'Press back again to close the app.',
            ),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleRootBack();
      },
      child: _buildHome(context),
    );
  }

  Widget _buildHome(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final meetings = context.watch<MeetingProvider>();
    final language = context.watch<LanguageProvider>();
    final user = auth.currentUser;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1080),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 820
                    ? 3
                    : constraints.maxWidth >= 540
                    ? 2
                    : 1;
                final horizontalPadding = constraints.maxWidth < 540
                    ? 16.0
                    : 28.0;
                const gap = 14.0;
                final contentWidth =
                    constraints.maxWidth - horizontalPadding * 2;
                final actionWidth =
                    (contentWidth - gap * (columns - 1)) / columns;

                return SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: horizontalPadding,
                    vertical: 24,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [AppColors.navy, AppColors.teal],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(15),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.navy.withValues(alpha: 0.16),
                                  blurRadius: 12,
                                  offset: const Offset(0, 5),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.back_hand,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'IDMPHI',
                                  style: TextStyle(
                                    color: AppColors.teal,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.4,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  language.t(
                                    'Habari, ${user.name}',
                                    'Welcome, ${user.name}',
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.titleLarge
                                      ?.copyWith(
                                        color: AppColors.ink,
                                        fontWeight: FontWeight.w800,
                                      ),
                                ),
                                Text(
                                  '${user.role.localizedLabel(language.isSwahili)} • '
                                  '${user.preferredSignLanguage.localizedLabel(language.isSwahili)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(color: AppColors.muted),
                                ),
                              ],
                            ),
                          ),
                          PopupMenuButton<String>(
                            tooltip: language.t('Menyu', 'Menu'),
                            icon: const Icon(Icons.more_vert),
                            onSelected: (value) {
                              switch (value) {
                                case 'language':
                                  _changeLanguage(language);
                                case 'settings':
                                  Navigator.pushNamed(context, '/settings');
                                case 'profile':
                                  _signOut(auth, language);
                              }
                            },
                            itemBuilder: (context) => [
                              PopupMenuItem(
                                value: 'language',
                                child: Text(
                                  language.isSwahili
                                      ? 'Switch to English'
                                      : 'Badili kwenda Kiswahili',
                                ),
                              ),
                              PopupMenuItem(
                                value: 'settings',
                                child: Text(
                                  language.t('Mipangilio', 'Settings'),
                                ),
                              ),
                              PopupMenuItem(
                                value: 'profile',
                                child: Text(
                                  language.t(
                                    'Ondoa wasifu wa kifaa',
                                    'Remove device profile',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 26),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppColors.navy, AppColors.teal],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(22),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.navy.withValues(alpha: 0.15),
                              blurRadius: 24,
                              offset: const Offset(0, 12),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              language.t(
                                'Mikutano jumuishi na inayofikika',
                                'Inclusive, accessible meetings',
                              ),
                              style: Theme.of(context).textTheme.headlineSmall
                                  ?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                  ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              language.t(
                                'Anzisha mkutano au jiunge kwa Meeting ID au kiungo.',
                                'Start a meeting or join with a meeting ID or link.',
                              ),
                              style: Theme.of(context).textTheme.bodyLarge
                                  ?.copyWith(color: Colors.white),
                            ),
                            const SizedBox(height: 18),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _heroPill(
                                  Icons.videocam_outlined,
                                  language.t('Sauti na video', 'Audio & video'),
                                ),
                                _heroPill(
                                  Icons.sign_language,
                                  language.t('Lugha ya alama', 'Sign language'),
                                ),
                                _heroPill(
                                  Icons.language,
                                  language.t(
                                    'Kiswahili • English',
                                    'Swahili • English',
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        language.t('Anza hapa', 'Get started'),
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: AppColors.ink,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: gap,
                        runSpacing: gap,
                        children: [
                          SizedBox(
                            width: actionWidth,
                            child: _buildActionButton(
                              title: language.t('Kikao kipya', 'New meeting'),
                              subtitle: language.t(
                                'Anza mkutano sasa',
                                'Start a meeting now',
                              ),
                              icon: Icons.video_call_outlined,
                              color: AppColors.teal,
                              onTap: () {
                                meetings.startInstantMeeting(
                                  language.t('Mkutano mpya', 'New meeting'),
                                  user.name,
                                  hostUserId: user.id,
                                );
                                Navigator.pushNamed(context, '/meeting_room');
                              },
                            ),
                          ),
                          SizedBox(
                            width: actionWidth,
                            child: _buildActionButton(
                              title: language.t('Jiunge', 'Join a meeting'),
                              subtitle: language.t(
                                'Tumia ID au kiungo',
                                'Use an ID or link',
                              ),
                              icon: Icons.login,
                              color: AppColors.navy,
                              onTap: () => setState(
                                () => _showJoinInput = !_showJoinInput,
                              ),
                            ),
                          ),
                          SizedBox(
                            width: actionWidth,
                            child: _buildActionButton(
                              title: language.t('Panga kikao', 'Schedule'),
                              subtitle: language.t(
                                'Weka tarehe na muda',
                                'Choose date and time',
                              ),
                              icon: Icons.calendar_month_outlined,
                              color: AppColors.gold,
                              onTap: () =>
                                  Navigator.pushNamed(context, '/schedule'),
                            ),
                          ),
                          SizedBox(
                            width: actionWidth,
                            child: _buildActionButton(
                              title: language.t(
                                'Mtafsiri wa TSL',
                                'TSL translator',
                              ),
                              subtitle: language.t(
                                'Sauti kwenda alama moja kwa moja',
                                'Live speech-to-sign avatar',
                              ),
                              icon: Icons.sign_language,
                              color: AppColors.teal,
                              onTap: () => Navigator.pushNamed(context, '/tsl'),
                            ),
                          ),
                        ],
                      ),
                      if (_showJoinInput) ...[
                        const SizedBox(height: 14),
                        _buildJoinCard(meetings, language),
                      ],
                      const SizedBox(height: 28),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              language.t(
                                'Mikutano ya hivi karibuni',
                                'Recent meetings',
                              ),
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(
                                    color: AppColors.ink,
                                    fontWeight: FontWeight.w800,
                                  ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (meetings.recentMeetings.isEmpty)
                        _buildEmptyState(language)
                      else
                        ...meetings.recentMeetings.map(
                          (meeting) =>
                              _buildMeetingCard(meeting, meetings, language),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _heroPill(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: Colors.white),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: color),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildJoinCard(MeetingProvider meetings, LanguageProvider language) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final joinButton = FilledButton(
              onPressed: () {
                try {
                  meetings.joinMeeting(_meetingIdController.text);
                  Navigator.pushNamed(context, '/meeting_room');
                } on FormatException {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        language.t(
                          'Weka Meeting ID au kiungo sahihi cha HTTPS.',
                          'Enter a valid meeting ID or HTTPS invite link.',
                        ),
                      ),
                    ),
                  );
                }
              },
              child: Text(language.t('Jiunge', 'Join')),
            );

            final idField = TextField(
              controller: _meetingIdController,
              textInputAction: TextInputAction.join,
              onSubmitted: (_) => joinButton.onPressed?.call(),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.link),
                hintText: language.t(
                  'Meeting ID au kiungo cha HTTPS',
                  'Meeting ID or HTTPS invite link',
                ),
              ),
            );

            return constraints.maxWidth < 480
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [idField, const SizedBox(height: 10), joinButton],
                  )
                : Row(
                    children: [
                      Expanded(child: idField),
                      const SizedBox(width: 12),
                      joinButton,
                    ],
                  );
          },
        ),
      ),
    );
  }

  Widget _buildEmptyState(LanguageProvider language) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: Column(
            children: [
              const Icon(
                Icons.event_available_outlined,
                color: AppColors.teal,
                size: 34,
              ),
              const SizedBox(height: 10),
              Text(
                language.t(
                  'Mikutano utakayounda au kujiunga nayo itaonekana hapa.',
                  'Meetings you create or join will appear here.',
                ),
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMeetingCard(
    Meeting meeting,
    MeetingProvider meetings,
    LanguageProvider language,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.teal.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.video_call_outlined,
                    color: AppColors.teal,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        meeting.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${language.t('ID', 'ID')}: ${meeting.id}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                IconButton(
                  tooltip: language.t('Nakili mwaliko', 'Copy invite'),
                  onPressed: () => copyMeetingInvite(context, meeting),
                  icon: const Icon(Icons.copy_outlined),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: () {
                    meetings.joinMeeting(meeting.id);
                    Navigator.pushNamed(context, '/meeting_room');
                  },
                  child: Text(language.t('Fungua', 'Open')),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
