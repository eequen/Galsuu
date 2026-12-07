import 'package:flutter/material.dart';

import 'table_theme.dart';

enum GalsuuButtonKind { primary, danger, secondary }

class GalsuuButton extends StatelessWidget {
  const GalsuuButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.kind = GalsuuButtonKind.primary,
    this.expand = false,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final GalsuuButtonKind kind;
  final bool expand;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final style = FilledButton.styleFrom(
      backgroundColor: switch (kind) {
        GalsuuButtonKind.primary => TableTheme.brass,
        GalsuuButtonKind.danger => TableTheme.oxblood,
        GalsuuButtonKind.secondary => TableTheme.ink,
      },
      foregroundColor: kind == GalsuuButtonKind.primary
          ? TableTheme.ink
          : TableTheme.cream,
      side: kind == GalsuuButtonKind.secondary
          ? const BorderSide(color: TableTheme.secondaryText)
          : BorderSide.none,
      disabledBackgroundColor:
          (kind == GalsuuButtonKind.primary
                  ? TableTheme.brass
                  : TableTheme.secondaryText)
              .withValues(alpha: 0.45),
      disabledForegroundColor: TableTheme.cream.withValues(alpha: 0.55),
      minimumSize: Size(expand ? double.infinity : 64, 48),
      textStyle: TableTheme.label.copyWith(
        color: kind == GalsuuButtonKind.primary
            ? TableTheme.ink
            : TableTheme.cream,
        fontSize: 12,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );
    final child = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[Icon(icon, size: 18), const SizedBox(width: 8)],
        Flexible(child: Text(label, textAlign: TextAlign.center)),
      ],
    );
    return FilledButton(onPressed: onPressed, style: style, child: child);
  }
}

class MoneyPill extends StatelessWidget {
  const MoneyPill({super.key, required this.balance});

  final int balance;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 40, minWidth: 88),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: TableTheme.ink,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: TableTheme.brass.withValues(alpha: 0.65)),
    ),
    alignment: Alignment.center,
    child: Text(
      TableTheme.formatMoney(balance),
      style: TableTheme.money.copyWith(color: TableTheme.brass, fontSize: 13),
    ),
  );
}

class GameTableHeader extends StatelessWidget {
  const GameTableHeader({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.walletBalance,
    this.onLeave,
  });

  final String eyebrow;
  final String title;
  final String subtitle;
  final int walletBalance;
  final VoidCallback? onLeave;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (onLeave != null)
          IconButton(
            onPressed: onLeave,
            tooltip: 'Leave table',
            icon: const Icon(Icons.arrow_back),
            color: TableTheme.cream,
          ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(eyebrow.toUpperCase(), style: TableTheme.label),
              const SizedBox(height: 3),
              Text(
                title,
                style: TableTheme.display.copyWith(fontSize: 26),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TableTheme.secondary.copyWith(fontSize: 12),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        MoneyPill(balance: walletBalance),
      ],
    ),
  );
}

class PhaseTracker extends StatelessWidget {
  const PhaseTracker({
    super.key,
    required this.steps,
    required this.activeIndex,
  }) : assert(steps.length == 5);

  final List<String> steps;
  final int activeIndex;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
    child: Row(
      children: [
        for (var index = 0; index < steps.length; index++)
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                right: index == steps.length - 1 ? 0 : 4,
              ),
              child: Column(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    height: 4,
                    decoration: BoxDecoration(
                      color: index == activeIndex
                          ? TableTheme.brass
                          : index < activeIndex
                          ? TableTheme.brass.withValues(alpha: 0.55)
                          : TableTheme.feltMuted.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 5),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      steps[index].toUpperCase(),
                      style: TableTheme.label.copyWith(
                        color: index == activeIndex
                            ? TableTheme.brass
                            : index < activeIndex
                            ? TableTheme.secondaryText
                            : TableTheme.feltMuted,
                        fontSize: 9,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    ),
  );
}

class GalsuuPanel extends StatelessWidget {
  const GalsuuPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(12),
    this.borderColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: TableTheme.ink,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(
        color: borderColor ?? TableTheme.secondaryText.withValues(alpha: 0.2),
      ),
    ),
    child: child,
  );
}

class ActionTag extends StatelessWidget {
  const ActionTag({
    super.key,
    required this.label,
    this.tone = GalsuuButtonKind.secondary,
  });

  final String label;
  final GalsuuButtonKind tone;

  @override
  Widget build(BuildContext context) {
    final color = switch (tone) {
      GalsuuButtonKind.primary => TableTheme.brass,
      GalsuuButtonKind.danger => TableTheme.oxblood,
      GalsuuButtonKind.secondary => TableTheme.ink,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        border: Border.all(
          color: tone == GalsuuButtonKind.secondary
              ? TableTheme.secondaryText.withValues(alpha: 0.4)
              : color,
        ),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label.toUpperCase(),
        style: TableTheme.label.copyWith(
          color: tone == GalsuuButtonKind.primary
              ? TableTheme.ink
              : TableTheme.cream,
          fontSize: 9,
        ),
      ),
    );
  }
}
