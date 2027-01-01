/// Risk classification and safety checks before sending remote desktop commands.
enum RiskLevel { low, medium, high, critical }

class PermissionAssessment {
  final RiskLevel risk;
  final String reason;
  final bool blocked;
  final bool requiresConfirmation;

  const PermissionAssessment({
    required this.risk,
    required this.reason,
    this.blocked = false,
    this.requiresConfirmation = false,
  });
}

class PermissionGuard {
  static final List<RegExp> _blockedPatterns = [
    RegExp(r'\bformat\s+[a-z]:', caseSensitive: false),
    RegExp(r'\bdiskpart\b', caseSensitive: false),
    RegExp(r'\bbcdedit\b', caseSensitive: false),
    RegExp(r'\breg\s+delete\s+hklm', caseSensitive: false),
    RegExp(r'\bbypass\s+(password|mfa|2fa|otp|login)\b', caseSensitive: false),
    RegExp(r'\bdisable\s+(defender|firewall)\b', caseSensitive: false),
  ];

  static final List<RegExp> _confirmPatterns = [
    RegExp(r'\bdelete\b|\bremove\b|\brmdir\b|\bdel\s+', caseSensitive: false),
    RegExp(r'\bpurchase\b|\bbuy\b|\bcheckout\b|\bpay\b|\btransfer\b', caseSensitive: false),
    RegExp(r'\bsend\s+(email|mail|message|whatsapp)\b', caseSensitive: false),
    RegExp(r'\binstall\b|\bpip\s+install\b|\bnpm\s+install\b|\bwinget\b', caseSensitive: false),
    RegExp(r'\bshutdown\b|\brestart\b|\breboot\b|\bclose\s+app\b', caseSensitive: false),
    RegExp(r'\bsubmit\b|\bpublish\b|\bpost\b|\bgit\s+push\b', caseSensitive: false),
  ];

  static PermissionAssessment assessDesktopCommand(
    String command, {
    bool requireConfirmations = true,
  }) {
    final text = command.trim();
    for (final p in _blockedPatterns) {
      if (p.hasMatch(text)) {
        return const PermissionAssessment(
          risk: RiskLevel.critical,
          reason:
              'Blocked unsafe action. SKYPILOT AI will not run destructive system commands or bypass security controls.',
          blocked: true,
        );
      }
    }
    for (final p in _confirmPatterns) {
      if (p.hasMatch(text)) {
        return PermissionAssessment(
          risk: RiskLevel.high,
          reason:
              'This desktop action modifies files, installs software, sends messages, or triggers a sensitive operation.',
          requiresConfirmation: requireConfirmations,
        );
      }
    }
    return const PermissionAssessment(
      risk: RiskLevel.medium,
      reason: 'Standard remote desktop action.',
    );
  }

  /// Validates that external URLs only use safe http/https schemes.
  static Uri? normalizeSafeWebUrl(String raw) {
    var trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    if (!trimmed.contains('://')) {
      final schemeLike = RegExp(r'^([a-zA-Z][a-zA-Z0-9+.-]*):').firstMatch(trimmed);
      if (schemeLike != null) return null;
      trimmed = 'https://$trimmed';
    }
    final uri = Uri.tryParse(trimmed);
    if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) return null;
    return uri;
  }

  static String redact(String value) {
    return value.replaceAll(
      RegExp(r'(sk-[a-zA-Z0-9_-]{8,}|AIza[a-zA-Z0-9_-]{12,})'),
      '***REDACTED***',
    );
  }
}
