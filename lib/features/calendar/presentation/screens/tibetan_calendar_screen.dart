import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/core.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/features/auth/presentation/providers/state_providers.dart';
import 'package:flutter_pecha/features/auth/presentation/widgets/login_drawer.dart';
import 'package:flutter_pecha/features/calendar/presentation/calendar_colors.dart';
import 'package:flutter_pecha/features/calendar/presentation/providers/calendar_event_sources_providers.dart';
import 'package:flutter_pecha/features/calendar/presentation/providers/calendar_type_providers.dart';
import 'package:flutter_pecha/features/calendar/presentation/providers/tibetan_calendar_providers.dart';
import 'package:flutter_pecha/features/calendar/presentation/utils/calendar_analytics.dart';
import 'package:flutter_pecha/features/calendar/presentation/widgets/birthday_sheet.dart';
import 'package:flutter_pecha/features/calendar/presentation/widgets/calendar_astrology_card.dart';
import 'package:flutter_pecha/features/calendar/presentation/widgets/calendar_date_row.dart';
import 'package:flutter_pecha/features/calendar/presentation/widgets/calendar_events_section.dart';
import 'package:flutter_pecha/features/calendar/presentation/widgets/calendar_header_card.dart';
import 'package:flutter_pecha/features/calendar/presentation/widgets/calendar_intro_card.dart';
import 'package:flutter_pecha/features/calendar/presentation/widgets/calendar_month_nav.dart';
import 'package:flutter_pecha/features/calendar/presentation/widgets/calendar_settings_sheet.dart';
import 'package:flutter_pecha/features/calendar/presentation/widgets/calendar_toast.dart';
import 'package:flutter_pecha/features/calendar/presentation/widgets/choose_calendar_sheet.dart';
import 'package:flutter_pecha/features/calendar/presentation/widgets/personal_event_sheet.dart';
import 'package:flutter_pecha/features/calendar/presentation/widgets/tibetan_calendar_grid.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// The calendar: the selected day (today on open), its astrology or lunar
/// card, its items from every calendar the viewer added, and the month grid.
///
/// Stateful so it can keep "today" current: the selected day and focused month
/// are (re)synced to the real current date when the screen opens and when the
/// app resumes on a later calendar day — so a process left alive across
/// midnight still shows today's lunar date and fetches the current month.
class TibetanCalendarScreen extends ConsumerStatefulWidget {
  const TibetanCalendarScreen({super.key});

  @override
  ConsumerState<TibetanCalendarScreen> createState() =>
      _TibetanCalendarScreenState();
}

class _TibetanCalendarScreenState extends ConsumerState<TibetanCalendarScreen>
    with WidgetsBindingObserver {
  /// The calendar day "today" was last snapped to, to detect a date rollover.
  DateTime? _lastSyncedDay;

  /// Going offline while the screen is open shows the offline toast.
  StreamSubscription<bool>? _connectivity;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ref
        .read(calendarAnalyticsProvider)
        .calendarViewed(calendarType: ref.read(selectedCalendarTypeProvider));
    // Fresh entry to the screen always shows today.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncToToday();
      if (!mounted) return;
      // Events change while the app runs; old ones show until this lands.
      ref.invalidate(calendarFeedProvider);
      // Calendars and birthday saved on another device.
      syncCalendarPreferences(ref);
      _showOfflineToastIfSaved();
      _connectivity = ref
          .read(networkInfoProvider)
          .onConnectivityChanged
          .listen((online) {
            if (!online) _showOfflineToastIfSaved();
          });
    });
  }

  @override
  void dispose() {
    _connectivity?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// "You're offline. Showing saved dates." when the device is offline and
  /// the month on screen comes from what this device saved. With nothing
  /// saved the month fails instead, and [_onMonthStatus] says it couldn't
  /// load.
  void _showOfflineToastIfSaved() {
    if (!mounted || ref.read(networkInfoProvider).isOnline) return;
    final month = ref.read(focusedCalendarMonthProvider);
    // The status itself, not mainMonthReadyProvider: called from the status
    // listener, the derived value hasn't caught up yet.
    final status = ref.read(mainMonthStatusProvider(month));
    if (status.loading || status.failure != null) return;
    showCalendarToast(
      ScaffoldMessenger.of(context),
      context.l10n.calendar_offline_toast,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // On returning to the foreground, refresh only if the calendar day has
    // actually changed — a quick app-switch shouldn't disturb in-session
    // browsing, but resuming on a new day should snap back to today.
    if (state == AppLifecycleState.resumed) {
      final today = dateOnly(DateTime.now());
      if (_lastSyncedDay == null || today != _lastSyncedDay) {
        _syncToToday();
      }
    }
  }

  /// Points the selected day at today and the grid at the current month.
  void _syncToToday() {
    if (!mounted) return;
    final today = dateOnly(DateTime.now());
    _lastSyncedDay = today;
    showCalendarToday(ref);
  }

  bool _signedIn(String feature) {
    final auth = ref.read(authProvider);
    if (auth.isGuest || !auth.isLoggedIn) {
      LoginDrawer.show(context, ref, feature: feature);
      return false;
    }
    return true;
  }

  void _addEvent([DateTime? date]) {
    if (!_signedIn('calendar_add_event')) return;
    PersonalEventSheet.show(
      context,
      date: date ?? ref.read(selectedCalendarDayProvider),
    );
  }

  Future<void> _openMenu() async {
    final action = await CalendarSettingsSheet.show(context);
    if (!mounted || action == null) return;
    switch (action) {
      case CalendarSettingsAction.addEvent:
        _addEvent();
      case CalendarSettingsAction.calendars:
        ChooseCalendarSheet.show(context);
      case CalendarSettingsAction.birthday:
        BirthdaySheet.open(context, ref);
    }
  }

  /// "Couldn't load the calendar" with Try again when the grid's month
  /// fails with nothing saved, offline or not: there are no saved dates to
  /// show then. A month that arrives while offline gets the offline toast.
  void _onMonthStatus(
    ({bool loading, Failure? failure})? previous,
    ({bool loading, Failure? failure}) next,
  ) {
    final failure = next.failure;
    if (failure == null) {
      // A month that just arrived while offline came from this device.
      if (previous != null && previous.loading && !next.loading) {
        _showOfflineToastIfSaved();
      }
      return;
    }
    if (previous?.failure == failure) return;
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final month = ref.read(focusedCalendarMonthProvider);
    showCalendarToast(
      messenger,
      l10n.calendar_load_failed_toast,
      actionLabel: l10n.calendar_try_again,
      duration: const Duration(seconds: 8),
      onAction:
          () => ref.invalidate(
            calendarMonthProvider((
              year: month.year,
              month: month.month,
              calendarType: ref.read(selectedCalendarTypeProvider),
            )),
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final focusedMonth = ref.watch(focusedCalendarMonthProvider);
    ref.listen(mainMonthStatusProvider(focusedMonth), _onMonthStatus);
    final loading = ref.watch(
      mainMonthStatusProvider(focusedMonth).select((s) => s.loading),
    );
    // Failed with nothing saved: no cards, only the dates (and the toast).
    final ready = ref.watch(mainMonthReadyProvider(focusedMonth));
    final showsAstrology = ref.watch(showsAstrologyProvider);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        scrolledUnderElevation: 0,
        centerTitle: true,
        backgroundColor: theme.scaffoldBackgroundColor,
        leading: IconButton(
          icon: const Icon(AppAssets.arrowLeft, size: 24),
          tooltip: l10n.back,
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(AppRoutes.home);
            }
          },
        ),
        title: Text(
          l10n.calendar_title,
          strutStyle: context.tibetanStrutStyle(
            theme.textTheme.titleLarge?.fontSize ?? 22,
            compact: true,
          ),
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(AppAssets.dotsThreeVerticalBold, size: 24),
            tooltip: l10n.calendar_more_options,
            onPressed: _openMenu,
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(
            height: 1,
            color: theme.dividerColor.withValues(alpha: 0.4),
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const CalendarDateRow(),
              const SizedBox(height: 12),
              const CalendarIntroCard(),
              if (loading) ...[
                const _SkeletonBlock(height: 68),
                const SizedBox(height: 12),
                const _SkeletonBlock(height: 84),
              ] else if (ready) ...[
                showsAstrology
                    ? const CalendarAstrologyCard()
                    : const CalendarHeaderCard(),
                const SizedBox(height: 12),
                const CalendarEventsSection(),
              ],
              const SizedBox(height: 12),
              const CalendarMonthNav(),
              const SizedBox(height: 8),
              TibetanCalendarGrid(onDayLongPressed: _addEvent),
            ],
          ),
        ),
      ),
    );
  }
}

/// A gray block where a card goes while the month loads.
class _SkeletonBlock extends StatelessWidget {
  const _SkeletonBlock({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: CalendarColors.of(context).disabledFill.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(16),
      ),
    );
  }
}
