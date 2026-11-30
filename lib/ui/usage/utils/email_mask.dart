const _maskedPart = '•••';
const _domainSeparator = '@';
const _longLocalPartLength = 4;
const _longLocalPartVisibleCount = 2;
const _shortLocalPartVisibleCount = 1;

String maskEmail(String email) {
  final trimmed = email.trim();
  final separatorIndex = trimmed.lastIndexOf(_domainSeparator);
  if (separatorIndex < 0) return _maskLocalPart(trimmed);

  final localPart = trimmed.substring(0, separatorIndex);
  final domain = trimmed.substring(separatorIndex);
  return '${_maskLocalPart(localPart)}$domain';
}

String _maskLocalPart(String localPart) {
  final visibleCount = _visibleCount(localPart.length);
  return '${localPart.substring(0, visibleCount)}$_maskedPart';
}

int _visibleCount(int length) {
  if (length >= _longLocalPartLength) return _longLocalPartVisibleCount;
  if (length > 1) return _shortLocalPartVisibleCount;
  return 0;
}
