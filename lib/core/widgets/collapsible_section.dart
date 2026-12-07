import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../security/hardware_vault_service.dart';
import '../theme/tokens.dart';

/// Smooth, persistent collapsible section that lets users fold away
/// secondary detail while keeping a crisp 1-line summary visible.
class CollapsibleSection extends StatefulWidget {
  final String storageKey;
  final String title;
  final String? collapsedSummary;
  final IconData? icon;
  final Widget? trailing;
  final Widget child;
  final bool initiallyExpanded;
  final EdgeInsetsGeometry? headerPadding;

  const CollapsibleSection({
    super.key,
    required this.storageKey,
    required this.title,
    this.collapsedSummary,
    this.icon,
    this.trailing,
    required this.child,
    this.initiallyExpanded = true,
    this.headerPadding,
  });

  @override
  State<CollapsibleSection> createState() => _CollapsibleSectionState();
}

class _CollapsibleSectionState extends State<CollapsibleSection> {
  late bool _isExpanded;

  String get _prefKey => 'section_open_${widget.storageKey}';

  @override
  void initState() {
    super.initState();
    _isExpanded = widget.initiallyExpanded;
    _loadPersistedState();
  }

  Future<void> _loadPersistedState() async {
    try {
      final stored = await HardwareVaultService.instance.readPreference(_prefKey);
      if (!mounted || stored == null) return;
      final parsed = stored == 'true';
      if (parsed != _isExpanded) {
        setState(() => _isExpanded = parsed);
      }
    } catch (_) {
      // Keep default state if storage is unavailable (e.g. unit tests)
    }
  }

  void _toggle() {
    HapticFeedback.selectionClick();
    final next = !_isExpanded;
    setState(() => _isExpanded = next);
    HardwareVaultService.instance.savePreference(_prefKey, next.toString());
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    final animDuration =
        disableAnim ? Duration.zero : const Duration(milliseconds: 400);
    final fadeDuration =
        disableAnim ? Duration.zero : const Duration(milliseconds: 320);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: widget.headerPadding ?? const EdgeInsets.only(bottom: 8),
          child: Row(
            children: [
              Expanded(
                child: InkWell(
                  key: ValueKey('collapsible_header_${widget.storageKey}'),
                  onTap: _toggle,
                  borderRadius: BorderRadius.circular(tokens.radiusSm),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                    child: Row(
                      children: [
                        if (widget.icon != null) ...[
                          Icon(widget.icon, size: 15, color: tokens.textSecondary),
                          const SizedBox(width: 6),
                        ],
                        Flexible(
                          child: Text(
                            widget.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.spaceGrotesk(
                              color: tokens.textSecondary,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                        if (widget.collapsedSummary != null &&
                            widget.collapsedSummary!.isNotEmpty &&
                            (widget.trailing == null || !_isExpanded)) ...[
                          const SizedBox(width: 8),
                          Flexible(
                            child: AnimatedOpacity(
                              opacity: _isExpanded ? 0.55 : 0.95,
                              duration: fadeDuration,
                              curve: Curves.easeOutQuart,
                              child: Text(
                                '· ${widget.collapsedSummary!}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.mukta(
                                  color: _isExpanded
                                      ? tokens.textTertiary
                                      : tokens.accentGold,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(width: 4),
                        AnimatedRotation(
                          turns: _isExpanded ? 0.0 : -0.25,
                          duration: animDuration,
                          curve: Curves.easeOutQuart,
                          child: Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 18,
                            color: tokens.textTertiary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (widget.trailing != null) ...[
                const SizedBox(width: 6),
                widget.trailing!,
              ],
            ],
          ),
        ),
        AnimatedSize(
          duration: animDuration,
          curve: Curves.easeOutQuart,
          alignment: Alignment.topCenter,
          child: _isExpanded
              ? AnimatedOpacity(
                  opacity: 1.0,
                  duration: fadeDuration,
                  curve: Curves.easeOutQuart,
                  child: widget.child,
                )
              : const SizedBox(width: double.infinity, height: 0),
        ),
      ],
    );
  }
}
