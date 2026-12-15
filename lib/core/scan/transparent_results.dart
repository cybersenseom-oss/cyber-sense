/// Helpers for Phase 13 transparent scan result sections.

typedef ProviderRow = Map<String, String>;

enum AnalysisStatus { complete, partial, failed, unknown }

AnalysisStatus analysisStatusOf(List<ProviderRow> providers) {
  final named = providers.where((item) {
    final name = item['name'] ?? '';
    return name == 'virustotal' || name == 'safe_browsing' || name == 'whois' || name == 'qwen';
  }).toList();
  if (named.isEmpty) return AnalysisStatus.unknown;
  final usable = named.where((item) => _usable(item['status'] ?? '')).toList();
  final failed = named.where((item) => _failed(item['status'] ?? '')).toList();
  if (usable.isNotEmpty && failed.isNotEmpty) return AnalysisStatus.partial;
  if (usable.isNotEmpty) return AnalysisStatus.complete;
  if (failed.isNotEmpty) return AnalysisStatus.failed;
  return AnalysisStatus.unknown;
}

bool providerLooksSuccessfulSafe(ProviderRow item) {
  // Failed/unavailable/error must never be presented as a successful clean hit.
  final status = item['status'] ?? '';
  return status == 'no_detection' || status == 'ok' || status == 'opened' || status == 'harmless';
}

bool _usable(String status) =>
    status == 'ok' ||
    status == 'no_detection' ||
    status == 'malicious' ||
    status == 'suspicious' ||
    status == 'opened' ||
    status == 'pending';

bool _failed(String status) => status == 'error' || status == 'unavailable' || status.isEmpty;

List<ProviderRow> threatIntelProviders(List<ProviderRow> providers) =>
    providers.where((item) => item['name'] == 'virustotal' || item['name'] == 'safe_browsing').toList();

List<ProviderRow> domainProviders(List<ProviderRow> providers) =>
    providers.where((item) => item['name'] == 'whois').toList();

List<ProviderRow> aiProviders(List<ProviderRow> providers) =>
    providers.where((item) => item['name'] == 'qwen').toList();

List<ProviderRow> otherProviders(List<ProviderRow> providers) => providers
    .where((item) {
      final name = item['name'] ?? '';
      return name != 'virustotal' && name != 'safe_browsing' && name != 'whois' && name != 'qwen';
    })
    .toList();
