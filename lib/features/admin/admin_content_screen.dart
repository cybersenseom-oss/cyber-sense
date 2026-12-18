import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/extensions/context_x.dart';
import '../../core/utils/messages.dart';
import '../../core/widgets/cs_layout.dart';
import '../../state/admin_content_controller.dart';
import '../tips/tips_catalog.dart';
import '../tips/tips_screen.dart';

enum AdminContentKind { tips, news }

class AdminContentScreen extends StatefulWidget {
  const AdminContentScreen({super.key, required this.kind});

  final AdminContentKind kind;

  @override
  State<AdminContentScreen> createState() => _AdminContentScreenState();
}

class _AdminContentScreenState extends State<AdminContentScreen> {
  String _language = 'en';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _language = Localizations.localeOf(context).languageCode == 'ar' ? 'ar' : 'en';
      context.read<AdminContentController>().load(language: _language);
    });
  }

  Future<void> _reload() => context.read<AdminContentController>().load(language: _language);

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final controller = context.watch<AdminContentController>();
    final tips = widget.kind == AdminContentKind.tips;
    return Scaffold(
      body: SafeArea(
        child: CenteredFrame(
          maxWidth: 960,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => context.canPop() ? context.pop() : context.go('/admin/home'),
                    icon: Icon(
                      Directionality.of(context) == TextDirection.rtl
                          ? Icons.arrow_forward_ios_rounded
                          : Icons.arrow_back_ios_new_rounded,
                      size: 18,
                    ),
                  ),
                  Expanded(
                    child: ScreenHeader(
                      title: tips ? s.tipsScreenTitle : s.newsScreenTitle,
                      subtitle: tips ? s.tipsBadge : s.newsScreenIntro,
                    ),
                  ),
                ],
              ),
              if (controller.loading) const LinearProgressIndicator(minHeight: 2),
              if (controller.error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: EmptyPane(message: messageFor(s, controller.error!), onRetry: _reload),
                ),
              Expanded(
                child: tips
                    ? _TipsPane(
                        language: _language,
                        onAdd: () => _editTip(),
                        onEdit: (row) => _editTip(row: row),
                      )
                    : _NewsPane(
                        onAdd: () => _editNews(),
                        onEdit: (row) => _editNews(row: row),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _editTip({Map<String, dynamic>? row}) async {
    final s = context.s;
    final title = TextEditingController(text: '${row?['title'] ?? ''}');
    final body = TextEditingController(text: '${row?['body'] ?? ''}');
    var language = '${row?['language'] ?? _language}';
    if (language != 'ar') language = 'en';
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setLocal) => AlertDialog(
            title: Text(row == null ? s.adminContentAddTip : s.adminContentEditTip),
            content: SizedBox(
              width: 420,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(controller: title, style: context.fieldStyle(), cursorColor: context.ink, decoration: InputDecoration(labelText: s.adminContentTitleField)),
                  const SizedBox(height: 8),
                  TextField(
                    controller: body,
                    style: context.fieldStyle(),
                    cursorColor: context.ink,
                    minLines: 4,
                    maxLines: 8,
                    decoration: InputDecoration(labelText: s.adminContentBodyField),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: language,
                    items: [
                      DropdownMenuItem(value: 'en', child: Text(s.english)),
                      DropdownMenuItem(value: 'ar', child: Text(s.intelLanguageAr)),
                    ],
                    onChanged: (value) => setLocal(() => language = value ?? 'en'),
                    decoration: InputDecoration(labelText: s.adminContentLanguageField),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: Text(s.cancel)),
              TextButton(onPressed: () => Navigator.pop(context, true), child: Text(s.save)),
            ],
          ),
        );
      },
    );
    if (saved != true || !mounted) return;
    final controller = context.read<AdminContentController>();
    try {
      final id = row?['id'];
      if (row == null || id == null || '$id'.isEmpty) {
        await controller.createTip(title: title.text.trim(), body: body.text.trim(), language: language);
      } else {
        await controller.updateTip(
          id: '$id',
          title: title.text.trim(),
          body: body.text.trim(),
          language: language,
        );
      }
      if (mounted) showAppMessage(context, s.adminContentSaved);
    } catch (error) {
      if (mounted) showAppMessage(context, messageFor(s, error), error: true);
    }
  }

  Future<void> _editNews({Map<String, dynamic>? row}) async {
    final s = context.s;
    final title = TextEditingController(text: '${row?['title'] ?? ''}');
    final content = TextEditingController(text: '${row?['content'] ?? row?['description'] ?? row?['body'] ?? ''}');
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(row == null ? s.adminContentAddNews : s.adminContentEditNews),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: title, style: context.fieldStyle(), cursorColor: context.ink, decoration: InputDecoration(labelText: s.adminContentTitleField)),
              const SizedBox(height: 8),
              TextField(
                controller: content,
                style: context.fieldStyle(),
                cursorColor: context.ink,
                minLines: 4,
                maxLines: 10,
                decoration: InputDecoration(labelText: s.adminContentBodyField),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(s.cancel)),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(s.save)),
        ],
      ),
    );
    if (saved != true || !mounted) return;
    final controller = context.read<AdminContentController>();
    try {
      if (row == null) {
        await controller.createNews(title: title.text.trim(), content: content.text.trim());
      } else {
        await controller.updateNews(id: '${row['id']}', title: title.text.trim(), content: content.text.trim());
      }
      if (mounted) showAppMessage(context, s.adminContentSaved);
    } catch (error) {
      if (mounted) showAppMessage(context, messageFor(s, error), error: true);
    }
  }
}

class _TipsPane extends StatelessWidget {
  const _TipsPane({required this.language, required this.onAdd, required this.onEdit});

  final String language;
  final Future<void> Function() onAdd;
  final Future<void> Function(Map<String, dynamic> row) onEdit;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final controller = context.watch<AdminContentController>();
    final published = {for (final row in controller.tips) '${row['id']}': row};
    final live = tipsFromApi(controller.tips);
    final tips = live.isNotEmpty ? live : sampleTips(s);
    return RefreshIndicator(
      onRefresh: () => controller.load(language: language),
      child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              children: [
                _AddButton(label: s.adminContentAddTip, onPressed: onAdd),
                const SizedBox(height: 12),
                for (final tip in tips) ...[
                  TipCard(tip: tip, onTap: () => context.push('/admin/home/tips/tip/${tip.id}')),
                  _ItemActions(
                    editLabel: s.adminContentEditTip,
                    deleteLabel: s.adminContentDeleteAction,
                    onEdit: () => onEdit(published[tip.id] ?? {'title': tip.title, 'body': tip.detail, 'language': language}),
                    onDelete: () async {
                      final row = published[tip.id];
                      if (row == null) {
                        showAppMessage(context, s.adminContentDefaultTip);
                        return;
                      }
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: Text(s.adminContentDeleteTip),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(s.cancel)),
                            TextButton(onPressed: () => Navigator.pop(context, true), child: Text(s.adminContentDeleteAction)),
                          ],
                        ),
                      );
                      if (ok != true || !context.mounted) return;
                      try {
                        await controller.deleteTip(tip.id, language: language);
                        if (context.mounted) showAppMessage(context, s.adminContentDeleted);
                      } catch (error) {
                        if (context.mounted) showAppMessage(context, messageFor(s, error), error: true);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                ],
              ],
            ),
    );
  }
}

class _NewsPane extends StatelessWidget {
  const _NewsPane({required this.onAdd, required this.onEdit});

  final Future<void> Function() onAdd;
  final Future<void> Function(Map<String, dynamic> row) onEdit;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final controller = context.watch<AdminContentController>();
    return RefreshIndicator(
      onRefresh: controller.load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          _AddButton(label: s.adminContentAddNews, onPressed: onAdd),
          const SizedBox(height: 12),
          if (!controller.loading && controller.news.isEmpty) EmptyPane(message: s.intelEmpty),
          for (final item in controller.news) ...[
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('${item['title'] ?? ''}'),
              subtitle: Text('${item['description'] ?? item['content'] ?? item['summary'] ?? ''}', maxLines: 2, overflow: TextOverflow.ellipsis),
            ),
            _ItemActions(
              editLabel: s.adminContentEditNews,
              deleteLabel: s.adminContentDeleteAction,
              onEdit: () => onEdit(item),
              onDelete: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: Text(s.adminContentDeleteNews),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(context, false), child: Text(s.cancel)),
                      TextButton(onPressed: () => Navigator.pop(context, true), child: Text(s.adminContentDeleteAction)),
                    ],
                  ),
                );
                if (ok != true || !context.mounted) return;
                try {
                  await controller.deleteNews('${item['id']}');
                  if (context.mounted) showAppMessage(context, s.adminContentDeleted);
                } catch (error) {
                  if (context.mounted) showAppMessage(context, messageFor(s, error), error: true);
                }
              },
            ),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton({required this.label, required this.onPressed});

  final String label;
  final Future<void> Function() onPressed;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: FilledButton.icon(
        onPressed: () => onPressed(),
        icon: const Icon(Icons.add),
        label: Text(label),
      ),
    );
  }
}

class _ItemActions extends StatelessWidget {
  const _ItemActions({
    required this.editLabel,
    required this.deleteLabel,
    required this.onEdit,
    required this.onDelete,
  });

  final String editLabel;
  final String deleteLabel;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      children: [
        OutlinedButton.icon(
          onPressed: onEdit,
          icon: const Icon(Icons.edit_outlined, size: 18),
          label: Text(editLabel),
        ),
        OutlinedButton.icon(
          onPressed: onDelete,
          style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFFE11D48)),
          icon: const Icon(Icons.delete_outline, size: 18),
          label: Text(deleteLabel),
        ),
      ],
    );
  }
}
