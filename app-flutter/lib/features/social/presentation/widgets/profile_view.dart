import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../auth/data/models.dart';
import '../../../auth/presentation/providers/session.dart';
import '../../../core/data/constants/color_constants.dart';
import '../../../core/presentation/widgets/app_avatar.dart';
import '../../../core/presentation/widgets/app_button.dart';
import '../../../core/presentation/widgets/app_skeleton.dart';
import '../../../core/presentation/widgets/paged_view.dart';
import '../../../core/presentation/widgets/run_action.dart';
import '../../../core/presentation/widgets/state_views.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../posts/presentation/widgets/post_grid.dart';
import '../../../reels/presentation/widgets/reel_grid.dart';
import '../../../stories/data/models.dart';
import '../../../stories/presentation/pages/story_viewer.dart';
import '../../../stories/presentation/providers/stories.dart';
import '../../../stories/presentation/widgets/story_ring.dart';
import '../../data/models.dart';
import '../providers/social.dart';
import 'profile_actions.dart';

/// Pages have followers only, on both sides of the button.
bool canBeFriends(WidgetRef ref, ProfileSummary profile) =>
    !profile.isPage && !(ref.watch(meProvider)?.active?.isPage ?? false);

/// The page of a pet or page: the own one with "Edit", any other with follow and friend.
class ProfileView extends ConsumerStatefulWidget {
  const ProfileView({required this.id, this.onGone, this.footer, super.key});

  final String id;

  /// The user has just blocked this profile.
  final VoidCallback? onGone;
  final Widget? footer;

  @override
  ConsumerState<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends ConsumerState<ProfileView> {
  bool _reels = false;

  @override
  Widget build(BuildContext context) {
    final id = widget.id;
    final onGone = widget.onGone;
    final footer = widget.footer;
    final l10n = AppLocalizations.of(context);
    final provider = profileDetailProvider(id);
    final detail = ref.watch(provider);
    final profile = detail.value;
    if (profile == null) {
      return detail.hasError && !detail.isLoading
          ? ErrorView(error: detail.error!, onRetry: () => ref.invalidate(provider))
          : const _Skeleton();
    }

    final text = Theme.of(context).textTheme;
    final own = profile.relation.isOwn;
    final hidden =
        own &&
        (ref.watch(meProvider)?.profiles.any((p) => p.id == id && p.hidden) ?? false);
    final header = [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (hidden)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  l10n.hiddenNote,
                  style: text.titleSmall?.copyWith(color: AppColors.danger),
                ),
              ),
            _Header(profile: profile),
            if (profile.bio case final bio?) ...[const SizedBox(height: 12), Text(bio)],
            const SizedBox(height: 12),
            _Chips(profile: profile),
            const SizedBox(height: 16),
            own ? _OwnButtons(id: id) : _Buttons(profile: profile, onGone: onGone),
          ],
        ),
      ),
      const Divider(color: AppColors.field),
      _Tabs(
        reels: _reels,
        onChanged: (value) => setState(() => _reels = value),
      ),
    ];
    void refresh() => ref
      ..invalidate(provider)
      ..invalidate(profileStoriesProvider(id));
    if (!profile.canSeeContent) {
      return RefreshIndicator(
        onRefresh: () => ref.refreshQuietly(provider.future),
        child: ListView(
          children: [
            ...header,
            EmptyView(icon: Iconsax.lock_1, title: l10n.privateTitle, body: l10n.privateBody),
          ],
        ),
      );
    }
    return _reels
        ? ReelGrid(
            path: '/profiles/$id/reels',
            header: header,
            footer: footer,
            onRefresh: refresh,
          )
        : PostGrid(
            path: '/profiles/$id/posts',
            header: header,
            footer: footer,
            onRefresh: refresh,
          );
  }
}

/// The Posts / Reels switch above the grid.
class _Tabs extends StatelessWidget {
  const _Tabs({required this.reels, required this.onChanged});

  final bool reels;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    Widget tab(IconData icon, String label, bool isReels) {
      final selected = reels == isReels;
      return Expanded(
        child: InkWell(
          onTap: () => onChanged(isReels),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Icon(
              icon,
              color: selected ? AppColors.primary : AppColors.textMuted,
              semanticLabel: label,
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        tab(reels ? Iconsax.gallery_copy : Iconsax.gallery, l10n.posts, false),
        tab(reels ? Iconsax.video_square : Iconsax.video_square_copy, l10n.tabReels, true),
      ],
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header({required this.profile});

  final Profile profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final stories = ref.watch(profileStoriesProvider(profile.id)).value ?? const [];
    void play() => openStories(context, [StoryGroup(author: profile, stories: stories)], 0);
    Widget count(int value, String label, String? list) {
      final open = list != null && profile.canSeeContent;
      return Semantics(
        button: open,
        child: InkWell(
          onTap: open ? () => context.push(Routes.listOf(profile.id, list)) : null,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$value', style: text.titleSmall),
                Text(label, style: text.bodySmall),
              ],
            ),
          ),
        ),
      );
    }

    final under = [
      profile.isPage
          ? l10n.categoryName(profile.category ?? '')
          : switch (profile.ownerName) {
              final name? => l10n.petOwner(name),
              null => null,
            },
      '@${profile.handle}',
    ].nonNulls.join(' · ');

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 16,
      children: [
        if (stories.isEmpty)
          AppAvatar(name: profile.name, size: 84, imageUrl: profile.avatarUrl)
        else
          Semantics(
            button: true,
            label: l10n.storyOf(profile.name),
            excludeSemantics: true,
            onTap: play,
            child: GestureDetector(
              onTap: play,
              child: StoryRing(
                name: profile.name,
                size: 84,
                imageUrl: profile.avatarUrl,
                isNew: stories.any((story) => !story.seen),
              ),
            ),
          ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                spacing: 4,
                children: [
                  Flexible(child: Text(profile.name, style: text.titleMedium)),
                  if (profile.verified)
                    const Icon(Iconsax.verify, size: 18, color: AppColors.primary),
                  if (profile.isPrivate)
                    const Icon(Iconsax.lock_1, size: 16, color: AppColors.textMuted),
                ],
              ),
              Text(under, style: text.bodySmall),
              if (profile.relation.followsMe) Text(l10n.followsYou, style: text.labelSmall),
              const SizedBox(height: 4),
              Wrap(
                spacing: 20,
                children: [
                  count(profile.postCount, l10n.posts, null),
                  count(profile.followerCount, l10n.followers, 'followers'),
                  count(profile.followingCount, l10n.following, 'following'),
                  if (!profile.isPage) count(profile.friendCount, l10n.friends, 'friends'),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Chips extends StatelessWidget {
  const _Chips({required this.profile});

  final Profile profile;

  String? _age(AppLocalizations l10n) {
    final born = profile.birthDate;
    if (born == null) return null;
    final now = DateTime.now();
    var months = (now.year - born.year) * 12 + now.month - born.month;
    if (now.day < born.day) months--;
    if (months < 0) months = 0;
    return months < 12 ? l10n.monthsOld(months) : l10n.yearsOld(months ~/ 12);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final facts = [
      if (profile.species case final species?) l10n.speciesName(species),
      ?profile.breed,
      ?_age(l10n),
      if (profile.gender case final gender? when gender != PetGender.unknown.code)
        l10n.genderName(gender),
      ...profile.traits,
      ?profile.place,
    ];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final fact in facts)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: const ShapeDecoration(
              color: AppColors.primary50,
              shape: StadiumBorder(side: BorderSide(color: AppColors.primary)),
            ),
            child: Text(fact, style: Theme.of(context).textTheme.labelSmall),
          ),
      ],
    );
  }
}

class _OwnButtons extends StatelessWidget {
  const _OwnButtons({required this.id});

  final String id;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(
      spacing: 12,
      children: [
        Expanded(
          child: AppButton(
            label: l10n.editProfile,
            kind: AppButtonKind.secondary,
            onPressed: () => context.push(Routes.editProfile(id)),
          ),
        ),
        Expanded(
          child: AppButton(
            label: l10n.requestsTitle,
            kind: AppButtonKind.secondary,
            onPressed: () => context.push(Routes.requests),
          ),
        ),
      ],
    );
  }
}

class _Buttons extends ConsumerWidget {
  const _Buttons({required this.profile, required this.onGone});

  final Profile profile;
  final VoidCallback? onGone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final actions = ref.read(profileDetailProvider(profile.id).notifier);
    void run(Future<void> Function() action) => runAction(context, action);
    final Relation(:follow, :friend) = profile.relation;

    final followButton = switch (follow) {
      FollowState.none => AppButton(
        label: l10n.follow,
        onPressed: () => run(() => actions.setFollow(follow: true)),
      ),
      FollowState.requested => AppButton(
        label: l10n.requested,
        kind: AppButtonKind.secondary,
        onPressed: () => run(() => actions.setFollow(follow: false)),
      ),
      FollowState.following => AppButton(
        label: '${l10n.followingButton} ▾',
        kind: AppButtonKind.secondary,
        onPressed: () async {
          if (await showFollowingMenu(context, profile)) onGone?.call();
        },
      ),
    };
    // The small button beside "Message"; its label is the tooltip.
    final (friendIcon, friendLabel, onFriend) = switch (friend) {
      FriendState.none => (Iconsax.user_add_copy, l10n.addFriend, () => run(actions.addFriend)),
      FriendState.sent => (
        Iconsax.user_minus_copy,
        l10n.friendCancel,
        () => run(actions.removeFriend),
      ),
      FriendState.received => (
        Iconsax.user_tick,
        l10n.friendAccept,
        () => run(() => actions.answerFriend(accept: true)),
      ),
      FriendState.friends => (
        Iconsax.profile_2user,
        l10n.friendsButton,
        () async {
          if (await showProfileActions(context, profile.id)) onGone?.call();
        },
      ),
    };
    return Row(
      spacing: 8,
      children: [
        Expanded(child: followButton),
        Expanded(
          child: AppButton(
            label: l10n.message,
            kind: AppButtonKind.secondary,
            onPressed: () => context.push(Routes.chat(profile.id)),
          ),
        ),
        if (canBeFriends(ref, profile))
          IconButton.filled(
            tooltip: friendLabel,
            style: IconButton.styleFrom(
              minimumSize: const Size.square(48),
              backgroundColor: friend == FriendState.received
                  ? AppColors.primary
                  : AppColors.buttonSecondary,
              foregroundColor: friend == FriendState.received ? Colors.white : AppColors.text,
            ),
            onPressed: onFriend,
            icon: Icon(friendIcon, size: 22),
          ),
      ],
    );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.all(AppSizes.sidePadding),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 16,
      children: [
        Row(
          spacing: 16,
          children: [
            AppSkeleton(width: 84, height: 84, radius: 42),
            Expanded(child: AppSkeleton(height: 60)),
          ],
        ),
        AppSkeleton(height: 48, radius: 24),
      ],
    ),
  );
}
