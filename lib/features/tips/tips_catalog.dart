import 'package:flutter/material.dart';

import '../../core/localization/generated/app_localizations.dart';

class TipItem {
  const TipItem({
    required this.id,
    required this.icon,
    required this.iconColor,
    required this.background,
    required this.title,
    required this.summary,
    required this.detail,
    required this.actions,
  });

  final String id;
  final IconData icon;
  final Color iconColor;
  final Color background;
  final String title;
  final String summary;
  final String detail;
  final List<String> actions;
}

List<String> _lines(String value) {
  return value.split('\n').where((line) => line.trim().isNotEmpty).toList();
}

const _palettes = <(IconData, Color, Color)>[
  (Icons.mail_outline_rounded, Color(0xFF16CFB6), Color(0xFFE5FAF5)),
  (Icons.link_rounded, Color(0xFF16CFB6), Color(0xFFE3F7FC)),
  (Icons.lock_outline_rounded, Color(0xFF8460DC), Color(0xFFF0EAFE)),
  (Icons.download_rounded, Color(0xFF16CFB6), Color(0xFFE5FAF5)),
  (Icons.sync_rounded, Color(0xFF16CFB6), Color(0xFFE3F7FC)),
  (Icons.chat_outlined, Color(0xFF16CFB6), Color(0xFFE5FAF5)),
];

/// Local preview catalog used when the API is offline (mock / no base URL).
List<TipItem> sampleTips(S s) {
  return [
    TipItem(
      id: 'email',
      icon: Icons.mail_outline_rounded,
      iconColor: const Color(0xFF16CFB6),
      background: const Color(0xFFE5FAF5),
      title: s.tipEmailTitle,
      summary: s.tipEmailBody,
      detail: s.tipEmailDetail,
      actions: _lines(s.tipEmailActions),
    ),
    TipItem(
      id: 'links',
      icon: Icons.link_rounded,
      iconColor: const Color(0xFF16CFB6),
      background: const Color(0xFFE3F7FC),
      title: s.tipLinkTitle,
      summary: s.tipLinkBody,
      detail: s.tipLinkDetail,
      actions: _lines(s.tipLinkActions),
    ),
    TipItem(
      id: 'private',
      icon: Icons.lock_outline_rounded,
      iconColor: const Color(0xFF8460DC),
      background: const Color(0xFFF0EAFE),
      title: s.tipPrivateTitle,
      summary: s.tipPrivateBody,
      detail: s.tipPrivateDetail,
      actions: _lines(s.tipPrivateActions),
    ),
    TipItem(
      id: 'download',
      icon: Icons.download_rounded,
      iconColor: const Color(0xFF16CFB6),
      background: const Color(0xFFE5FAF5),
      title: s.tipDownloadTitle,
      summary: s.tipDownloadBody,
      detail: s.tipDownloadDetail,
      actions: _lines(s.tipDownloadActions),
    ),
    TipItem(
      id: 'updates',
      icon: Icons.sync_rounded,
      iconColor: const Color(0xFF16CFB6),
      background: const Color(0xFFE3F7FC),
      title: s.tipUpdateTitle,
      summary: s.tipUpdateBody,
      detail: s.tipUpdateDetail,
      actions: _lines(s.tipUpdateActions),
    ),
    TipItem(
      id: 'whatsapp',
      icon: Icons.chat_outlined,
      iconColor: const Color(0xFF16CFB6),
      background: const Color(0xFFE5FAF5),
      title: s.tipWhatsappTitle,
      summary: s.tipWhatsappBody,
      detail: s.tipWhatsappDetail,
      actions: _lines(s.tipWhatsappActions),
    ),
  ];
}

TipItem tipFromApi(Map<String, dynamic> row, {int index = 0}) {
  final palette = _palettes[index % _palettes.length];
  final title = '${row['title'] ?? ''}'.trim();
  final body = '${row['body'] ?? ''}'.trim();
  final parts = body.split(RegExp(r'\n\s*\n'));
  final summary = (parts.isNotEmpty ? parts.first : body).trim();
  final detail = body.isEmpty ? summary : body;
  final actionBlock = parts.length > 1 ? parts.sublist(1).join('\n') : '';
  return TipItem(
    id: '${row['id']}',
    icon: palette.$1,
    iconColor: palette.$2,
    background: palette.$3,
    title: title,
    summary: summary.length > 160 ? '${summary.substring(0, 157)}…' : summary,
    detail: detail,
    actions: _lines(actionBlock),
  );
}

List<TipItem> tipsFromApi(List<Map<String, dynamic>> rows) {
  return [for (var i = 0; i < rows.length; i++) tipFromApi(rows[i], index: i)];
}

TipItem? findTip(S s, String id, {List<TipItem>? live}) {
  final pool = live ?? sampleTips(s);
  for (final tip in pool) {
    if (tip.id == id) return tip;
  }
  return null;
}
