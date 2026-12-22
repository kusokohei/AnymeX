import 'package:anymex/database/isar_models/episode.dart';
import 'package:anymex/utils/function.dart';
import 'package:anymex/widgets/common/anymex_pills.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:anymex/widgets/anymex_widgets/anymex_text.dart';

export 'package:anymex/utils/function.dart'
    show formatEpisodeNumberLabel, parseEpisodeInfo, EpisodeInfo;

class EpisodeChunkSelector extends StatelessWidget {
  final RxInt selectedChunkIndex;
  final ValueChanged<int> onChunkSelected;
  final List<List<Episode>> chunks;

  const EpisodeChunkSelector({
    super.key,
    required this.selectedChunkIndex,
    required this.onChunkSelected,
    required this.chunks,
  });

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final selected = selectedChunkIndex.value;
      return AnymeXPills(
        scrollPadding: const EdgeInsets.fromLTRB(0, 10, 0, 5),
        items: List.generate(chunks.length, (index) {
          final label = index == 0
              ? 'All'
              : '${formatEpisodeNumberLabel(chunks[index].first.number, title: chunks[index].first.title)} - ${formatEpisodeNumberLabel(chunks[index].last.number, title: chunks[index].last.title)}';
          return PillItem(
            label: label,
            count: chunks[index].length,
            isSelected: selected == index,
            onTap: () => onChunkSelected(index),
          );
        }),
      );
    });
  }
}

class EpisodeSortKeySelector extends StatelessWidget {
  final String title;
  final String labelPrefix;
  final String sectionKey;
  final RxnString selectedSortKey;
  final ValueChanged<String> onSortKeySelected;
  final List<String> sortKeys;

  const EpisodeSortKeySelector({
    super.key,
    required this.title,
    required this.labelPrefix,
    this.sectionKey = '',
    required this.selectedSortKey,
    required this.onSortKeySelected,
    required this.sortKeys,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 10, bottom: 4),
          child: AnymeXText(
            title,
            style: TextStyle(
              fontFamily: 'Linotte',
              fontWeight: FontWeight.w700,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ),
        Obx(() {
          final selected = selectedSortKey.value;
          return AnymeXPills(
            scrollPadding: const EdgeInsets.fromLTRB(0, 6, 0, 5),
            items: sortKeys.map((sortKey) {
              final keyForLabel = sectionKey.isNotEmpty
                  ? sectionKey
                  : labelPrefix;
              return PillItem(
                label: formatEpisodeSortLabel(
                  keyForLabel,
                  labelPrefix,
                  sortKey,
                ),
                isSelected: selected == sortKey,
                onTap: () => onSortKeySelected(sortKey),
              );
            }).toList(),
          );
        }),
      ],
    );
  }
}

class EpisodeSortSection {
  final String key;
  final String title;
  final String labelPrefix;
  final List<String> values;

  const EpisodeSortSection({
    required this.key,
    required this.title,
    required this.labelPrefix,
    required this.values,
  });
}

bool isSpecialSeasonNumber(String? seasonNumber) {
  final parsed = double.tryParse(seasonNumber?.trim() ?? '');
  return parsed != null && parsed == 0;
}

bool isSpecialSeasonTitle(String? title) {
  final normalized = title?.trim().toLowerCase() ?? '';
  return normalized == 'specials' || normalized == 'season 0';
}

String formatSeasonDisplayLabel({
  String? seasonNumber,
  String? title,
}) {
  final trimmedTitle = title?.trim() ?? '';
  if (isSpecialSeasonNumber(seasonNumber) ||
      isSpecialSeasonTitle(trimmedTitle)) {
    return 'Specials';
  }
  if (trimmedTitle.isNotEmpty) return trimmedTitle;
  return 'Season ${seasonNumber ?? ''}'.trim();
}

String? formatSeasonSubtitle({
  String? seasonNumber,
  String? title,
}) {
  if (isSpecialSeasonNumber(seasonNumber) ||
      isSpecialSeasonTitle(title)) {
    return null;
  }
  final trimmedNumber = seasonNumber?.trim() ?? '';
  if (trimmedNumber.isEmpty) return null;
  final label = formatSeasonDisplayLabel(
    seasonNumber: seasonNumber,
    title: title,
  );
  if (label.toLowerCase().contains('season $trimmedNumber'.toLowerCase())) {
    return null;
  }
  return 'Season $trimmedNumber';
}

String formatEpisodeSortValueLabel(String key, String value) {
  final normalizedKey = key.trim().toLowerCase();
  if ((normalizedKey == 'season' || normalizedKey == 'seasons') &&
      isSpecialSeasonNumber(value)) {
    return 'Specials';
  }
  return value;
}

String formatEpisodeSortLabel(String key, String labelPrefix, String value) {
  final displayValue = formatEpisodeSortValueLabel(key, value);
  final prefix = labelPrefix.trim();
  if (prefix.isEmpty || prefix == 'Type') return displayValue;
  if (displayValue == 'Specials') return displayValue;
  return '$prefix $displayValue';
}

String formatEpisodeSortKeyLabel(String key) {
  final normalized = key.replaceAll(RegExp(r'[_-]+'), ' ').trim();
  if (normalized.isEmpty) return key;

  return normalized
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
      .join(' ');
}

List<EpisodeSortSection> buildEpisodeSortSections(List<Episode> episodes) {
  final Map<String, Set<String>> groupedValues = {};

  for (final episode in episodes) {
    episode.sortMap.forEach((key, value) {
      final trimmedKey = key.trim();
      final trimmedValue = value.trim();
      if (trimmedKey.isEmpty || trimmedValue.isEmpty) {
        return;
      }

      groupedValues.putIfAbsent(trimmedKey, () => <String>{}).add(trimmedValue);
    });
  }

  final sections = groupedValues.entries
      .where((entry) => entry.value.length > 1)
      .map(
        (entry) => EpisodeSortSection(
          key: entry.key,
          title: formatEpisodeSortKeyLabel(entry.key),
          labelPrefix: formatEpisodeSortKeyLabel(entry.key),
          values: entry.value.toList()..sort(compareEpisodeSortValues),
        ),
      )
      .toList()
    ..sort((a, b) => a.title.compareTo(b.title));

  return sections;
}

int compareEpisodeSortValues(String first, String second) {
  final firstNumber = double.tryParse(first.trim());
  final secondNumber = double.tryParse(second.trim());

  if (firstNumber != null && secondNumber != null) {
    return firstNumber.compareTo(secondNumber);
  }
  if (firstNumber != null) return -1;
  if (secondNumber != null) return 1;
  return first.compareTo(second);
}

