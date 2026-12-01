import 'package:flutter/material.dart';

class UsageColors extends ThemeExtension<UsageColors> {
  const UsageColors({
    required this.claudeAccent,
    required this.chatGptAccent,
    required this.normal,
    required this.warning,
    required this.critical,
    required this.track,
    required this.messageBackground,
    required this.skeletonBase,
    required this.skeletonHighlight,
    required this.separator,
  });

  static const light = UsageColors(
    claudeAccent: Color(0xFFE8784E),
    chatGptAccent: Color(0xFF2EC4A0),
    normal: Color(0xFF007AFF),
    warning: Color(0xFFFF9500),
    critical: Color(0xFFFF3B30),
    track: Color(0x1F000000),
    messageBackground: Color(0x0F000000),
    skeletonBase: Color(0x14000000),
    skeletonHighlight: Color(0x08000000),
    separator: Color(0x26000000),
  );

  static const dark = UsageColors(
    claudeAccent: Color(0xFFE8784E),
    chatGptAccent: Color(0xFF2EC4A0),
    normal: Color(0xFF0A84FF),
    warning: Color(0xFFFF9F0A),
    critical: Color(0xFFFF453A),
    track: Color(0x29FFFFFF),
    messageBackground: Color(0x14FFFFFF),
    skeletonBase: Color(0x1FFFFFFF),
    skeletonHighlight: Color(0x38FFFFFF),
    separator: Color(0x26FFFFFF),
  );

  static UsageColors of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<UsageColors>() ??
        (theme.brightness == Brightness.dark ? dark : light);
  }

  final Color claudeAccent;
  final Color chatGptAccent;
  final Color normal;
  final Color warning;
  final Color critical;
  final Color track;
  final Color messageBackground;
  final Color skeletonBase;
  final Color skeletonHighlight;
  final Color separator;

  @override
  UsageColors copyWith({
    Color? claudeAccent,
    Color? chatGptAccent,
    Color? normal,
    Color? warning,
    Color? critical,
    Color? track,
    Color? messageBackground,
    Color? skeletonBase,
    Color? skeletonHighlight,
    Color? separator,
  }) {
    return UsageColors(
      claudeAccent: claudeAccent ?? this.claudeAccent,
      chatGptAccent: chatGptAccent ?? this.chatGptAccent,
      normal: normal ?? this.normal,
      warning: warning ?? this.warning,
      critical: critical ?? this.critical,
      track: track ?? this.track,
      messageBackground: messageBackground ?? this.messageBackground,
      skeletonBase: skeletonBase ?? this.skeletonBase,
      skeletonHighlight: skeletonHighlight ?? this.skeletonHighlight,
      separator: separator ?? this.separator,
    );
  }

  @override
  UsageColors lerp(UsageColors? other, double t) {
    if (other == null) return this;
    return UsageColors(
      claudeAccent: Color.lerp(claudeAccent, other.claudeAccent, t)!,
      chatGptAccent: Color.lerp(chatGptAccent, other.chatGptAccent, t)!,
      normal: Color.lerp(normal, other.normal, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      critical: Color.lerp(critical, other.critical, t)!,
      track: Color.lerp(track, other.track, t)!,
      messageBackground: Color.lerp(
        messageBackground,
        other.messageBackground,
        t,
      )!,
      skeletonBase: Color.lerp(skeletonBase, other.skeletonBase, t)!,
      skeletonHighlight: Color.lerp(
        skeletonHighlight,
        other.skeletonHighlight,
        t,
      )!,
      separator: Color.lerp(separator, other.separator, t)!,
    );
  }
}
