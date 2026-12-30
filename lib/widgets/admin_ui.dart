import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../utils/constants.dart';
import 'sapience_ui.dart';

/// Shared currency formatter (INR) for Sapience LMS Admin.
String formatInr(num? amount) {
  final val = amount ?? 0;
  return NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: val == val.roundToDouble() ? 0 : 2,
  ).format(val);
}

/// Safe date formatter for ISO strings returned by MongoDB/Express.
String formatDateShort(dynamic value, {String fallback = '—'}) {
  if (value == null) return fallback;
  try {
    final dt = value is DateTime ? value : DateTime.parse(value.toString());
    return DateFormat('dd MMM yyyy').format(dt.toLocal());
  } catch (_) {
    return fallback;
  }
}

/// Safe date+time formatter for logs/sessions/events.
String formatDateTimeShort(dynamic value, {String fallback = '—'}) {
  if (value == null) return fallback;
  try {
    final dt = value is DateTime ? value : DateTime.parse(value.toString());
    return DateFormat('dd MMM, hh:mm a').format(dt.toLocal());
  } catch (_) {
    return fallback;
  }
}

/// Reusable KPI metric card for Dashboard & Hub headers.
class AdminKpiCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String? badge;
  final Color accentColor;
  final Color? badgeColor;
  final VoidCallback? onTap;

  const AdminKpiCard({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.badge,
    this.accentColor = AppColors.primary,
    this.badgeColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final effectiveBadgeColor = badgeColor ?? AppColors.success;

    return SapienceCard(
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: isDark ? 0.22 : 0.11),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, size: 19, color: accentColor),
              ),
              const Spacer(),
              if (badge != null && badge!.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: effectiveBadgeColor.withValues(alpha: isDark ? 0.2 : 0.11),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    badge!,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: effectiveBadgeColor,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: isDark ? Colors.white : AppColors.navy,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isDark ? Colors.white60 : AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact pill for status badges across all admin modules.
class AdminStatusPill extends StatelessWidget {
  final String status;
  final String? label;

  const AdminStatusPill({
    super.key,
    required this.status,
    this.label,
  });

  @override
  Widget build(BuildContext context) {
    final s = status.toLowerCase().trim();
    Color fg;
    if ({
      'active',
      'published',
      'paid',
      'approved',
      'accepted',
      'verified',
      'completed',
      'live',
      'success',
      'enabled',
    }.contains(s)) {
      fg = const Color(0xFF0E7C4A);
    } else if ({
      'pending',
      'processing',
      'created',
      'draft',
      'upcoming',
      'warning',
      'unverified',
    }.contains(s)) {
      fg = const Color(0xFFB45309);
    } else if ({
      'blocked',
      'rejected',
      'suspended',
      'expired',
      'revoked',
      'failed',
      'inactive',
      'error',
      'disabled',
      'cancelled',
    }.contains(s)) {
      fg = const Color(0xFFC62828);
    } else {
      fg = AppColors.primary;
    }

    final display = label ??
        (s.isEmpty
            ? 'Unknown'
            : s[0].toUpperCase() + s.substring(1).replaceAll('_', ' '));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
      decoration: BoxDecoration(
        color: fg.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: fg.withValues(alpha: 0.25), width: 0.8),
      ),
      child: Text(
        display,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}

/// Reusable horizontal search input + filter chip row.
class AdminSearchFilterBar extends StatelessWidget {
  final TextEditingController controller;
  final String hintText;
  final ValueChanged<String> onChanged;
  final List<({String id, String label})> filters;
  final String selectedFilter;
  final ValueChanged<String> onFilterSelected;

  const AdminSearchFilterBar({
    super.key,
    required this.controller,
    required this.hintText,
    required this.onChanged,
    this.filters = const [],
    this.selectedFilter = 'all',
    required this.onFilterSelected,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: controller,
          onChanged: onChanged,
          style: TextStyle(
            fontSize: 14,
            color: isDark ? Colors.white : AppColors.navy,
          ),
          decoration: InputDecoration(
            hintText: hintText,
            prefixIcon: const Icon(Icons.search_rounded, size: 20),
            suffixIcon: controller.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: () {
                      controller.clear();
                      onChanged('');
                    },
                  )
                : null,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          ),
        ),
        if (filters.isNotEmpty) ...[
          const SizedBox(height: 10),
          SizedBox(
            height: 34,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: filters.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final f = filters[index];
                final active = f.id == selectedFilter;
                return ChoiceChip(
                  label: Text(f.label),
                  selected: active,
                  onSelected: (_) => onFilterSelected(f.id),
                  selectedColor: AppColors.primary,
                  backgroundColor: isDark ? const Color(0xFF222240) : Colors.white,
                  side: BorderSide(
                    color: active
                        ? AppColors.primary
                        : (isDark ? Colors.white12 : AppColors.cardBorder),
                  ),
                  labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: active
                        ? Colors.white
                        : (isDark ? Colors.white70 : AppColors.textSecondary),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  visualDensity: VisualDensity.compact,
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}

/// Quota usage bar handling `-1` as unlimited.
class AdminQuotaBar extends StatelessWidget {
  final String label;
  final int current;
  final int max;
  final Color color;
  final bool onDark;

  const AdminQuotaBar({
    super.key,
    required this.label,
    required this.current,
    required this.max,
    this.color = AppColors.primary,
    this.onDark = false,
  });

  @override
  Widget build(BuildContext context) {
    final isUnlimited = max < 0;
    final ratio = isUnlimited || max == 0
        ? 0.0
        : (current / max).clamp(0.0, 1.0);
    final isNearCap = !isUnlimited && max > 0 && ratio >= 0.85;
    final barColor = isNearCap ? const Color(0xFFF59E0B) : color;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: onDark ? Colors.white70 : AppColors.textSecondary,
              ),
            ),
            Text(
              isUnlimited ? '$current / Unlimited' : '$current / $max',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: onDark ? Colors.white : AppColors.navy,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: isUnlimited ? 0.25 : ratio,
            minHeight: 7,
            backgroundColor: onDark
                ? Colors.white.withValues(alpha: 0.16)
                : AppColors.trackBlue,
            valueColor: AlwaysStoppedAnimation<Color>(barColor),
          ),
        ),
      ],
    );
  }
}

/// Compact initials avatar with optional network image.
class AdminAvatar extends StatelessWidget {
  final String name;
  final String? imageUrl;
  final double radius;
  final Color color;

  const AdminAvatar({
    super.key,
    required this.name,
    this.imageUrl,
    this.radius = 22,
    this.color = AppColors.primary,
  });

  String get _initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'A';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final url = (imageUrl ?? '').trim();
    final hasValidImage = url.startsWith('http://') || url.startsWith('https://');

    return CircleAvatar(
      radius: radius,
      backgroundColor: color.withValues(alpha: 0.14),
      backgroundImage: hasValidImage ? NetworkImage(url) : null,
      onBackgroundImageError: hasValidImage ? (_, __) {} : null,
      child: hasValidImage
          ? null
          : Text(
              _initials,
              style: TextStyle(
                fontSize: radius * 0.72,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
    );
  }
}

/// Standard modal bottom sheet wrapper with handle, title, and keyboard inset.
Future<T?> showAdminSheet<T>(
  BuildContext context, {
  required String title,
  String? subtitle,
  required Widget child,
}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: isDark ? const Color(0xFF1A1A2E) : Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      return Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: DraggableScrollableSheet(
          initialChildSize: 0.72,
          minChildSize: 0.4,
          maxChildSize: 0.94,
          expand: false,
          builder: (_, scrollController) {
            return Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white24 : Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 12, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: isDark ? Colors.white : AppColors.navy,
                              ),
                            ),
                            if (subtitle != null && subtitle.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                subtitle,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isDark ? Colors.white54 : AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => Navigator.of(ctx).pop(),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: SingleChildScrollView(
                    controller: scrollController,
                    padding: const EdgeInsets.all(20),
                    child: child,
                  ),
                ),
              ],
            );
          },
        ),
      );
    },
  );
}

/// Reusable confirmation dialog for destructive or important actions.
Future<bool> showAdminConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Confirm',
  String cancelLabel = 'Cancel',
  bool destructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
      ),
      content: Text(message, style: const TextStyle(fontSize: 14, height: 1.4)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(cancelLabel),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          style: ElevatedButton.styleFrom(
            backgroundColor: destructive ? AppColors.error : AppColors.primary,
            foregroundColor: Colors.white,
          ),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result == true;
}

/// Convenient snackbar helper.
void showAdminSnack(BuildContext context, String message, {bool isError = false}) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        message,
        style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.white),
      ),
      backgroundColor: isError ? const Color(0xFFC62828) : const Color(0xFF0E7C4A),
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.all(14),
    ),
  );
}

/// Compact mini KPI strip used inside hub tabs (Students, Tutors, Courses, etc.).
class AdminMiniStatsRow extends StatelessWidget {
  final List<({String label, String value, Color color})> items;

  const AdminMiniStatsRow({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      children: [
        for (int i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF222240) : Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isDark ? Colors.white10 : AppColors.cardBorder,
                ),
              ),
              child: Column(
                children: [
                  Text(
                    items[i].value,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: items[i].color,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    items[i].label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white60 : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
