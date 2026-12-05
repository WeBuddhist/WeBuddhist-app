import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/config/locale/locale_notifier.dart';
import 'package:flutter_pecha/core/core.dart';
import 'package:flutter_pecha/core/theme/app_colors.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/features/calendar/domain/entities/calendar_day_info.dart';
import 'package:flutter_pecha/features/calendar/domain/entities/personal_astrology.dart';
import 'package:flutter_pecha/features/calendar/domain/entities/tibetan_calendar_day.dart';
import 'package:flutter_pecha/features/calendar/presentation/calendar_colors.dart';
import 'package:flutter_pecha/features/calendar/presentation/calendar_l10n_utils.dart';
import 'package:flutter_pecha/features/calendar/presentation/providers/calendar_type_providers.dart';
import 'package:flutter_pecha/features/calendar/presentation/providers/tibetan_calendar_providers.dart';
import 'package:flutter_pecha/features/calendar/presentation/widgets/birthday_sheet.dart';
import 'package:flutter_pecha/features/group_profile/presentation/widgets/group_event_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

/// Astrology for one day: the date and lunar date, then "Your astrology"
/// (from the viewer's birthday) and "General astrology" (the day's).
/// Tibetan (Vajrayana) calendars only; the data comes from the Nyingma
/// calendar.
class CalendarAstrologyScreen extends ConsumerStatefulWidget {
  const CalendarAstrologyScreen({super.key, this.date});

  /// Defaults to today.
  final DateTime? date;

  @override
  ConsumerState<CalendarAstrologyScreen> createState() =>
      _CalendarAstrologyScreenState();
}

class _CalendarAstrologyScreenState
    extends ConsumerState<CalendarAstrologyScreen> {
  bool _general = false;

  DateTime get _date => dateOnly(widget.date ?? DateTime.now());

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final date = _date;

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
              context.go(AppRoutes.calendar);
            }
          },
        ),
        title: Text(
          l10n.calendar_astrology,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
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
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _DateBlock(date: date),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _TabPill(
                      label: l10n.calendar_astrology_yours,
                      selected: !_general,
                      onTap: () => setState(() => _general = false),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _TabPill(
                      label: l10n.calendar_astrology_general,
                      selected: _general,
                      onTap: () => setState(() => _general = true),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _general
                  ? _GeneralAstrology(date: date)
                  : _YourAstrology(date: date),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Thursday, 19 November 2026", "Day 10 · 10th lunar month", the month's
/// element sign and the Tibetan year.
class _DateBlock extends ConsumerWidget {
  const _DateBlock({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final day = ref.watch(astrologyLunarDayProvider(date));
    final repeated = ref.watch(isRepeatedAstrologyLunarDayProvider(date));
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.7);
    final year = day.tibetanYear;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          DateFormat('EEEE, d MMMM y', dateFormatLocale(context)).format(date),
          style: theme.textTheme.bodyMedium?.copyWith(color: muted),
        ),
        const SizedBox(height: 2),
        Text(
          lunarDateLine(
            context,
            l10n,
            day: day.lunarDay,
            month: day.lunarMonth,
            repeated: repeated,
          ),
          strutStyle: context.tibetanStrutStyle(20),
          style: theme.textTheme.titleLarge?.copyWith(
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        if (day.monthDesignation.isNotEmpty)
          Text(
            l10n.calendar_astrology_month(day.monthDesignation),
            style: theme.textTheme.bodyMedium?.copyWith(color: muted),
          ),
        if (year != null)
          Text(
            [
              l10n.calendar_tibetan_year('$year'),
              if (day.yearDesignation.isNotEmpty) day.yearDesignation,
            ].join(' · '),
            style: theme.textTheme.bodyMedium?.copyWith(color: muted),
          ),
      ],
    );
  }
}

class _TabPill extends StatelessWidget {
  const _TabPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final fill =
        selected
            ? (dark ? AppColors.surfaceWhite : AppColors.textPrimary)
            : CalendarColors.of(context).card(context);
    final text =
        selected
            ? (dark ? AppColors.textPrimary : AppColors.surfaceWhite)
            : theme.colorScheme.onSurface;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: fill,
        shape: StadiumBorder(
          side:
              selected
                  ? BorderSide.none
                  : BorderSide(color: theme.colorScheme.outline),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: text,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// White card around a tab's content.
class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: CalendarColors.of(context).card(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).colorScheme.outline),
      ),
      child: child,
    );
  }
}

// ============ Your astrology ============

class _YourAstrology extends ConsumerWidget {
  const _YourAstrology({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final birthday = ref.watch(birthdayProvider);

    if (!birthday.loaded) return const _Loading();
    if (birthday.date == null) {
      return _Card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.calendar_add_birthday_prompt,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.75),
              ),
            ),
            const SizedBox(height: 16),
            GroupEventSheet.primaryButton(
              context,
              label: l10n.calendar_add_birthday,
              onPressed: () => BirthdaySheet.open(context, ref),
            ),
          ],
        ),
      );
    }

    final astrology = ref.watch(personalAstrologyProvider(date));
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _BirthdayRow(date: birthday.date!),
          const SizedBox(height: 12),
          switch (astrology) {
            AsyncData(value: final value?) => _PersonalDetails(
              astrology: value,
              date: date,
            ),
            AsyncError() => Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Column(
                children: [
                  Text(
                    l10n.calendar_astrology_unavailable,
                    textAlign: TextAlign.center,
                  ),
                  TextButton(
                    onPressed:
                        () => ref.invalidate(personalAstrologyProvider(date)),
                    child: Text(l10n.calendar_try_again),
                  ),
                ],
              ),
            ),
            _ => const _Loading(),
          },
        ],
      ),
    );
  }
}

class _BirthdayRow extends ConsumerWidget {
  const _BirthdayRow({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => BirthdaySheet.open(context, ref),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(
          children: [
            Icon(AppAssets.cake, size: 22, color: theme.colorScheme.onSurface),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                DateFormat('d MMMM y', dateFormatLocale(context)).format(date),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.75),
                ),
              ),
            ),
            Icon(
              AppAssets.caretRight,
              size: 20,
              color: theme.colorScheme.onSurface,
            ),
          ],
        ),
      ),
    );
  }
}

class _PersonalDetails extends StatelessWidget {
  const _PersonalDetails({required this.astrology, required this.date});

  final PersonalAstrology astrology;
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final colors = CalendarColors.of(context);
    final mewa = astrology.birthMewa;
    final locale = dateFormatLocale(context);
    final tiles = [
      (
        l10n.calendar_birth_sign,
        '${capitalize(astrology.birthElement)} ${capitalize(astrology.birthAnimal)}'
            .trim(),
      ),
      if (astrology.age != null)
        (l10n.calendar_tibetan_age, '${astrology.age}'),
      if (mewa != null)
        (l10n.calendar_birth_mewa, '${mewa.number} ${capitalize(mewa.color)}'),
      if (astrology.laLocation case final la? when la.isNotEmpty)
        (l10n.calendar_la_rests_at, capitalize(la)),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _TileGrid(
          children: [
            for (final (label, value) in tiles)
              _InfoTile(label: label, value: value, fill: colors.warmFill),
          ],
        ),
        if (astrology.isGuMigYear) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colors.warmFill.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(10),
              border: Border(left: BorderSide(color: colors.notice, width: 3)),
            ),
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: l10n.calendar_gu_mig_title,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  TextSpan(text: l10n.calendar_gu_mig_body),
                ],
              ),
              style: theme.textTheme.bodyMedium,
            ),
          ),
        ],
        if (astrology.energies.isNotEmpty) ...[
          const SizedBox(height: 20),
          _SectionTitle(l10n.calendar_five_energies),
          const SizedBox(height: 8),
          _EnergyTable(
            energies: astrology.energies,
            dayLabel: DateFormat('MMM d', locale).format(date),
          ),
        ],
        const SizedBox(height: 20),
        _SectionTitle(l10n.calendar_days_of_week),
        const SizedBox(height: 8),
        Row(
          children: [
            for (final (label, day, fill) in [
              (l10n.calendar_soul_day, astrology.soulDay, colors.goldFill),
              (
                l10n.calendar_life_force_day,
                astrology.lifeForceDay,
                colors.goldFill,
              ),
              (
                l10n.calendar_obstacle_day,
                astrology.obstacleDay,
                colors.roseFill,
              ),
            ]) ...[
              Expanded(
                child: _InfoTile(
                  label: label,
                  value: localizedWeekday(day, locale),
                  fill: fill,
                ),
              ),
              if (label != l10n.calendar_obstacle_day) const SizedBox(width: 8),
            ],
          ],
        ),
      ],
    );
  }
}

/// An English weekday name from the API in the app's language.
String localizedWeekday(String? english, String locale) {
  if (english == null || english.isEmpty) return '–';
  const names = [
    'monday',
    'tuesday',
    'wednesday',
    'thursday',
    'friday',
    'saturday',
    'sunday',
  ];
  final index = names.indexOf(english.toLowerCase());
  if (index < 0) return capitalize(english);
  // 2024-01-01 was a Monday.
  return DateFormat.EEEE(locale).format(DateTime(2024, 1, 1 + index));
}

class _TileGrid extends StatelessWidget {
  const _TileGrid({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i += 2) {
      rows.add(
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: children[i]),
            const SizedBox(width: 8),
            Expanded(
              child:
                  i + 1 < children.length ? children[i + 1] : const SizedBox(),
            ),
          ],
        ),
      );
      if (i + 2 < children.length) rows.add(const SizedBox(height: 8));
    }
    return Column(children: rows);
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.label,
    required this.value,
    required this.fill,
  });

  final String label;
  final String value;
  final Color fill;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: 12,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: Theme.of(context).textTheme.titleMedium?.copyWith(
      fontSize: 16,
      fontWeight: FontWeight.w600,
    ),
  );
}

class _EnergyTable extends StatelessWidget {
  const _EnergyTable({required this.energies, required this.dayLabel});

  final List<AstrologyEnergy> energies;
  final String dayLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final header = theme.textTheme.bodySmall?.copyWith(
      fontSize: 12,
      fontWeight: FontWeight.w600,
      color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
    );
    final divider = Divider(
      height: 1,
      color: theme.dividerColor.withValues(alpha: 0.5),
    );

    Widget row(Widget a, Widget b, Widget c) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(flex: 5, child: a),
          Expanded(flex: 4, child: b),
          Expanded(flex: 4, child: c),
        ],
      ),
    );

    return Column(
      children: [
        row(
          Text(l10n.calendar_energy, style: header),
          Text(dayLabel, style: header),
          Text(l10n.calendar_this_year, style: header),
        ),
        for (final (i, energy) in energies.indexed) ...[
          if (i > 0) divider,
          row(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  energyLabel(l10n, energy.name),
                  style: theme.textTheme.bodyMedium,
                ),
                Text(
                  capitalize(energy.element),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: _RatingChip(rating: energy.todayRating),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: _RatingChip(rating: energy.yearRating),
            ),
          ),
        ],
      ],
    );
  }
}

String energyLabel(AppLocalizations l10n, String name) => switch (name) {
  'life_force' => l10n.calendar_energy_life_force,
  'body' => l10n.calendar_energy_body,
  'power' => l10n.calendar_energy_power,
  'wind_horse' => l10n.calendar_energy_wind_horse,
  'soul' => l10n.calendar_energy_soul,
  _ => capitalize(name.replaceAll('_', ' ')),
};

CalendarTone ratingTone(String rating) {
  final r = rating.toLowerCase();
  if (r.contains('bad')) return CalendarTone.bad;
  if (r.contains('good')) return CalendarTone.good;
  return CalendarTone.neutral;
}

String ratingLabel(AppLocalizations l10n, String rating) => switch (rating
    .toLowerCase()
    .replaceAll('_', ' ')) {
  'very good' => l10n.calendar_rating_very_good,
  'good' => l10n.calendar_rating_good,
  'neutral' => l10n.calendar_rating_neutral,
  'bad' => l10n.calendar_rating_bad,
  'very bad' => l10n.calendar_rating_very_bad,
  final other => capitalize(other),
};

class _RatingChip extends StatelessWidget {
  const _RatingChip({required this.rating});

  final String rating;

  @override
  Widget build(BuildContext context) {
    if (rating.isEmpty) return const SizedBox.shrink();
    final colors = CalendarColors.of(context);
    final tone = ratingTone(rating);
    return _Chip(
      label: ratingLabel(context.l10n, rating),
      fill: tone.fill(colors),
      text: tone.text(colors),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.fill, required this.text});

  final String label;
  final Color fill;
  final Color text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: text,
        ),
      ),
    );
  }
}

// ============ General astrology ============

class _GeneralAstrology extends ConsumerWidget {
  const _GeneralAstrology({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final language = ref.watch(contentLanguageProvider);
    final astrologyDay = ref.watch(astrologyDayProvider(date));
    final tibetanDay = ref.watch(astrologyLunarDayProvider(date));
    final loading = ref.watch(astrologyLoadingProvider(date));
    final astrology = astrologyDay?.astrology;

    if (astrology == null) {
      // Loaded or failed without astrology for this day: say so rather than
      // spin for good.
      if (loading) return const _Loading();
      return _Card(
        child: Text(
          l10n.calendar_astrology_unavailable,
          style: theme.textTheme.bodyMedium,
        ),
      );
    }

    String? text(LocalizedText? value) => value?.resolve(language);
    // The lunar mansion and solar term come from whichever calendar serves
    // them: the viewer's Tibetan calendar first, then the astrology calendar.
    String? mansionLine(TibetanCalendarDay? day) {
      final mansion = day?.lunarMansion;
      if (mansion == null) return null;
      final combo = day?.elementCombo;
      return combo == null ? mansion : '$mansion · $combo';
    }

    final rows =
        [
          (
            l10n.calendar_lunar_mansion,
            mansionLine(tibetanDay) ?? mansionLine(astrologyDay),
          ),
          (
            l10n.calendar_solar_term,
            tibetanDay.solarTerm ?? astrologyDay?.solarTerm,
          ),
          (l10n.calendar_auspicious_times, text(astrology.auspiciousTimes)),
          (
            l10n.calendar_torma_offering,
            _cap(text(astrology.tormaOffering), language),
          ),
          (l10n.calendar_empty_vase, _cap(text(astrology.emptyVase), language)),
          (l10n.calendar_avoid, _cap(text(astrology.avoid), language)),
        ].where((r) => r.$2 != null && r.$2!.isNotEmpty).toList();

    final combo = text(astrology.elementCombo);
    final meaning = text(astrology.comboMeaning);
    final verse = text(astrology.verse);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.7);

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (combo != null) ...[
            Text(
              combo,
              strutStyle: context.tibetanStrutStyle(16),
              style: theme.textTheme.titleMedium?.copyWith(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
          ],
          if (meaning != null) ...[
            Text(
              meaning,
              strutStyle: context.tibetanStrutStyle(14),
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
          ],
          if (verse != null) ...[
            Container(
              padding: const EdgeInsets.only(left: 12),
              decoration: BoxDecoration(
                border: Border(
                  left: BorderSide(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.2),
                    width: 2,
                  ),
                ),
              ),
              child: Text(
                verse,
                strutStyle: context.tibetanStrutStyle(14),
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontStyle: FontStyle.italic,
                  color: muted,
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
          if (astrology.guidance.isNotEmpty) ...[
            Text(
              l10n.calendar_daily_guidance,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: muted,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final guidance in astrology.guidance)
                  _GuidanceChip(guidance: guidance, language: language),
              ],
            ),
            const SizedBox(height: 12),
          ],
          for (final (label, value) in rows) ...[
            Divider(
              height: 1,
              color: theme.dividerColor.withValues(alpha: 0.5),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 112,
                    child: Text(
                      label,
                      style: theme.textTheme.bodyMedium?.copyWith(color: muted),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      value!,
                      strutStyle: context.tibetanStrutStyle(14),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  static String? _cap(String? value, String language) =>
      value == null || language == 'bo' ? value : capitalize(value);
}

class _GuidanceChip extends StatelessWidget {
  const _GuidanceChip({required this.guidance, required this.language});

  final AstrologyGuidance guidance;
  final String language;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = CalendarColors.of(context);
    final tone = guidanceTone(guidance.status);
    final status =
        language == 'bo' && (guidance.statusBo?.isNotEmpty ?? false)
            ? guidance.statusBo!
            : guidanceStatusLabel(l10n, guidance.status);
    return _Chip(
      label: l10n.calendar_guidance_tag(
        guidanceTypeLabel(l10n, guidance.type),
        status,
      ),
      fill: tone.fill(colors),
      text: tone.text(colors),
    );
  }
}

String guidanceTypeLabel(AppLocalizations l10n, String type) => switch (type) {
  'naga_day' => l10n.calendar_guidance_naga_day,
  'flag_day' => l10n.calendar_guidance_flag_day,
  'fire_ritual' => l10n.calendar_guidance_fire_ritual,
  'hair_cutting' => l10n.calendar_guidance_hair_cutting,
  'inauspicious_day' => l10n.calendar_guidance_inauspicious_day,
  _ => capitalize(type.replaceAll('_', ' ')),
};

String guidanceStatusLabel(AppLocalizations l10n, String status) {
  if (status.startsWith('extremely_auspicious')) {
    return l10n.calendar_status_very_auspicious;
  }
  return switch (status) {
    'auspicious' => l10n.calendar_status_auspicious,
    'neutral' => l10n.calendar_status_neutral,
    'avoid' => l10n.calendar_status_avoid,
    'caution' => l10n.calendar_status_caution,
    'not_recommended' => l10n.calendar_status_not_recommended,
    _ => status.replaceAll('_', ' '),
  };
}

CalendarTone guidanceTone(String status) {
  if (status.contains('auspicious') && !status.startsWith('in')) {
    return CalendarTone.good;
  }
  if (status == 'neutral') return CalendarTone.neutral;
  return CalendarTone.bad;
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.all(24),
    child: Center(child: CircularProgressIndicator()),
  );
}
