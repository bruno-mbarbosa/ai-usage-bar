abstract final class UsageStrings {
  static const title = 'AI usage';
  static const refresh = 'Refresh';
  static const quit = 'Quit AI Usage Bar';
  static const quitShortcut = '⌘Q';
  static const limitReached = 'Limit reached';
  static const resetting = 'Resetting…';
  static const noWindows = 'No usage limits reported.';
  static const justNow = 'just now';
  static const claudeLoginExpired =
      'Login expired. Open Claude Code to refresh it.';
  static const chatGptLoginExpired =
      'Login expired. Run `codex` to refresh it.';
  static const offlineWithData = 'Offline. Showing last data.';
  static const offline = 'Offline.';
  static const rateLimitedRetryingNow = 'Rate limited. Retrying now…';
  static const unexpected = "Couldn't read usage";

  static String usedPercent(int percent) => '$percent% used';

  static String resetsIn(String countdown) => 'Resets in $countdown';

  static String updated(String elapsed) => 'Updated $elapsed';

  static String ago(String elapsed) => '$elapsed ago';

  static String rateLimitedRetryingIn(String countdown) =>
      'Rate limited. Retrying in $countdown';

  static String unexpectedWithStatus(int statusCode) =>
      '$unexpected (HTTP $statusCode)';
}
