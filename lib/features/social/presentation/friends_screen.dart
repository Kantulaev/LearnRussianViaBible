import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/liquid_glass.dart';
import '../../auth/providers/auth_provider.dart';
import '../../share_cards/presentation/friends_verse_share_studio.dart';
import '../data/social_models.dart';
import '../providers/social_providers.dart';

/// Friends & Leaderboard tab for sharing friend codes, managing friend requests,
/// and tracking friends' XP, streaks, and verses practiced.
class FriendsScreen extends ConsumerStatefulWidget {
  const FriendsScreen({super.key});

  @override
  ConsumerState<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends ConsumerState<FriendsScreen> {
  final TextEditingController _codeController = TextEditingController();

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final glass = context.glass;
    final user = ref.watch(authStateProvider).asData?.value;
    final friendsState = ref.watch(friendsControllerProvider);
    final controller = ref.read(friendsControllerProvider.notifier);

    final myCode = user != null ? FriendCodeHelper.fromUid(user.uid) : '------';

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          sliver: SliverList.list(
            children: [
              const FriendsVerseShareStudio(),
              const SizedBox(height: 16),
              // Header + My Friend Code Card
              GlassCard(
                elevated: true,
                tintColor: glass.accentSapphire,
                tintOpacity: 0.16,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(LucideIcons.users,
                            color: glass.accentSapphire, size: 22),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            l10n.friendsTitle,
                            style: AppTypography.uiHeading(
                              color: glass.textPrimary,
                            ),
                          ),
                        ),
                        GlassIconButton(
                          icon: LucideIcons.refreshCw,
                          size: 38,
                          iconSize: 16,
                          onPressed: friendsState.isLoading
                              ? null
                              : () => controller.load(forceRefresh: true),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      l10n.myFriendCodeLabel,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: glass.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: GlassContainer(
                            useBackdropFilter: false,
                            showShadow: false,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            borderRadius: const BorderRadius.all(
                              Radius.circular(GlassTokens.radiusMd),
                            ),
                            tintColor: glass.accentViolet,
                            tintOpacity: 0.12,
                            child: SelectableText(
                              myCode,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.8,
                                    color: glass.textPrimary,
                                  ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        GlassButton(
                          tintColor: glass.accentSapphire,
                          tintOpacity: 0.28,
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: myCode));
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(l10n.codeCopiedMessage)),
                            );
                          },
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(LucideIcons.copy, size: 15),
                              const SizedBox(width: 6),
                              Text(l10n.copyCodeButton),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Add Friend by Code Card
              GlassCard(
                useBackdropFilter: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(LucideIcons.userPlus,
                            size: 18, color: glass.accentEmerald),
                        const SizedBox(width: 8),
                        Text(
                          l10n.addFriendLabel,
                          style:
                              Theme.of(context).textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _codeController,
                            textCapitalization: TextCapitalization.characters,
                            decoration: InputDecoration(
                              hintText: l10n.friendCodeHint,
                              prefixIcon:
                                  const Icon(LucideIcons.search, size: 18),
                              filled: true,
                              fillColor:
                                  glass.innerSpecular.withValues(alpha: 0.12),
                              border: OutlineInputBorder(
                                borderRadius:
                                    BorderRadius.circular(GlassTokens.radiusMd),
                                borderSide: BorderSide.none,
                              ),
                            ),
                            onSubmitted: controller.searchFriendCode,
                          ),
                        ),
                        const SizedBox(width: 10),
                        GlassButton(
                          isLoading: friendsState.isSearching,
                          tintColor: glass.accentEmerald,
                          tintOpacity: 0.28,
                          onPressed: () =>
                              controller.searchFriendCode(_codeController.text),
                          child: Text(l10n.findFriendButton),
                        ),
                      ],
                    ),
                    if (friendsState.searchedProfile case final found?) ...[
                      const SizedBox(height: 12),
                      GlassContainer(
                        useBackdropFilter: false,
                        showShadow: false,
                        tintColor: glass.accentEmerald,
                        tintOpacity: 0.14,
                        padding: const EdgeInsets.all(12),
                        borderRadius: const BorderRadius.all(
                          Radius.circular(GlassTokens.radiusMd),
                        ),
                        child: Row(
                          children: [
                            _AvatarCircle(
                              name: found.displayName,
                              photoUrl: found.photoUrl,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    found.displayName,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                  Text(
                                    '${l10n.levelLabel(found.level)} · ${l10n.xpLabel(found.totalXp)}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(color: glass.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                            GlassButton(
                              tintColor: glass.accentEmerald,
                              tintOpacity: 0.34,
                              onPressed: () async {
                                final res =
                                    await controller.sendRequestTo(found.uid);
                                if (res == FriendActionResult.sent &&
                                    context.mounted) {
                                  _codeController.clear();
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(l10n.requestSentMessage),
                                    ),
                                  );
                                }
                              },
                              child: Text(l10n.sendRequestButton),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (friendsState.searchFeedback != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        _localizeSearchFeedback(
                            l10n, friendsState.searchFeedback!),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: friendsState.searchFeedback == 'sent'
                                  ? glass.accentEmerald
                                  : glass.accentAmber,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ],
                  ],
                ),
              ),

              // Incoming Requests
              if (friendsState.incomingRequests.isNotEmpty) ...[
                const SizedBox(height: 14),
                GlassCard(
                  useBackdropFilter: false,
                  tintColor: glass.accentAmber,
                  tintOpacity: 0.14,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${l10n.pendingRequestsTitle} (${friendsState.incomingRequests.length})',
                        style: Theme.of(context)
                            .textTheme
                            .titleSmall
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 10),
                      for (final req in friendsState.incomingRequests)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            children: [
                              _AvatarCircle(
                                name: req.fromDisplayName,
                                photoUrl: req.fromPhotoUrl,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      req.fromDisplayName,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium
                                          ?.copyWith(
                                              fontWeight: FontWeight.w700),
                                    ),
                                    Text(
                                      l10n.levelLabel(req.fromLevel),
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelSmall
                                          ?.copyWith(
                                              color: glass.textSecondary),
                                    ),
                                  ],
                                ),
                              ),
                              GlassButton(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                tintColor: glass.accentEmerald,
                                tintOpacity: 0.30,
                                onPressed: () => controller.acceptRequest(req),
                                child: Text(l10n.acceptButton),
                              ),
                              const SizedBox(width: 6),
                              GlassIconButton(
                                icon: LucideIcons.x,
                                size: 36,
                                iconSize: 16,
                                tooltip: l10n.declineButton,
                                tintColor: glass.accentCoral,
                                onPressed: () =>
                                    controller.declineRequest(req.fromUid),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Text(
                l10n.leaderboardTitle,
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              if (friendsState.leaderboard.length <= 1) ...[
                const SizedBox(height: 6),
                Text(
                  l10n.noFriendsYet,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: glass.textSecondary),
                ),
              ],
            ],
          ),
        ),

        if (friendsState.isLoading && friendsState.leaderboard.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: CircularProgressIndicator(color: glass.accentSapphire),
              ),
            ),
          )
        else
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              16,
              0,
              16,
              mobileNavScrollBottomPadding(context),
            ),
            sliver: SliverList.separated(
              itemCount: friendsState.leaderboard.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final entry = friendsState.leaderboard[index];
                final isMe = user != null && entry.uid == user.uid;
                return RepaintBoundary(
                  child: _LeaderboardTile(
                    rank: index + 1,
                    profile: entry,
                    isMe: isMe,
                    onRemove: isMe
                        ? null
                        : () => controller.removeFriend(entry.uid),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  String _localizeSearchFeedback(AppLocalizations l10n, String key) {
    return switch (key) {
      'sent' => l10n.requestSentMessage,
      'notFound' => l10n.friendNotFoundMessage,
      'cannotAddSelf' => l10n.cannotAddSelfMessage,
      'alreadyFriends' => l10n.alreadyFriendsMessage,
      _ => l10n.authErrorGeneric,
    };
  }
}

class _LeaderboardTile extends StatelessWidget {
  const _LeaderboardTile({
    required this.rank,
    required this.profile,
    required this.isMe,
    this.onRemove,
  });

  final int rank;
  final PublicFriendProfile profile;
  final bool isMe;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final glass = context.glass;

    final rankColor = switch (rank) {
      1 => glass.accentGold,
      2 => glass.accentSapphire,
      3 => glass.accentAmber,
      _ => glass.textTertiary,
    };

    return GlassCard(
      useBackdropFilter: false,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      tintColor: isMe ? glass.accentSapphire : (rank == 1 ? glass.accentGold : null),
      tintOpacity: isMe ? 0.16 : (rank == 1 ? 0.10 : 0.0),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: rankColor.withValues(alpha: 0.22),
              border: Border.all(color: rankColor.withValues(alpha: 0.55)),
            ),
            alignment: Alignment.center,
            child: rank == 1
                ? Icon(LucideIcons.crown, size: 16, color: rankColor)
                : Text(
                    '$rank',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: glass.textPrimary,
                        ),
                  ),
          ),
          const SizedBox(width: 10),
          _AvatarCircle(name: profile.displayName, photoUrl: profile.photoUrl),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        profile.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: glass.textPrimary,
                            ),
                      ),
                    ),
                    if (isMe) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          borderRadius:
                              BorderRadius.circular(GlassTokens.radiusPill),
                          color: glass.accentSapphire.withValues(alpha: 0.25),
                        ),
                        child: Text(
                          l10n.youLabel,
                          style: Theme.of(context)
                              .textTheme
                              .labelSmall
                              ?.copyWith(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Wrap(
                  spacing: 10,
                  runSpacing: 2,
                  children: [
                    Text(
                      l10n.levelLabel(profile.level),
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: glass.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    Text(
                      '${l10n.streakDays(profile.currentStreak)} 🔥',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: glass.accentAmber,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    Text(
                      '${profile.versesPracticedCount} v.',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: glass.textTertiary,
                          ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                l10n.xpLabel(profile.totalXp),
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: glass.accentSapphire,
                    ),
              ),
              if (profile.todayXp > 0)
                Text(
                  '+${profile.todayXp} today',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: glass.accentEmerald,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                ),
            ],
          ),
          if (onRemove != null) ...[
            const SizedBox(width: 4),
            IconButton(
              icon: Icon(
                LucideIcons.userMinus,
                size: 16,
                color: glass.textTertiary,
              ),
              onPressed: onRemove,
            ),
          ],
        ],
      ),
    );
  }
}

class _AvatarCircle extends StatelessWidget {
  const _AvatarCircle({required this.name, this.photoUrl});

  final String name;
  final String? photoUrl;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final initial = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : 'L';
    final hasPhoto = photoUrl != null && photoUrl!.startsWith('http');

    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [glass.accentSapphire, glass.accentViolet],
        ),
        border: Border.all(
          color: glass.borderHighlight.withValues(alpha: 0.6),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: hasPhoto
          ? Image.network(
              photoUrl!,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Center(
                child: Text(
                  initial,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            )
          : Center(
              child: Text(
                initial,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
    );
  }
}
