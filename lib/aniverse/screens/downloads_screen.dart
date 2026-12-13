import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/models.dart';
import '../services/animestream_bridge.dart';

class DownloadsScreen extends StatelessWidget {
  final List<DownloadItem> downloads;
  final ValueChanged<DownloadItem> onAdd;
  final ValueChanged<String> onRemove;

  const DownloadsScreen({
    super.key,
    required this.downloads,
    required this.onAdd,
    required this.onRemove,
  });

  void _showAddDialog(BuildContext context) {
    final titleCtrl = TextEditingController();
    final urlCtrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Add Direct Media URL'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Title')),
            TextField(controller: urlCtrl, decoration: const InputDecoration(labelText: 'Direct MP4/WebM URL')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              final t = titleCtrl.text.trim();
              final u = urlCtrl.text.trim();
              if (t.isNotEmpty && u.isNotEmpty) {
                await AnimestreamBridge.enqueueDownload(u, t);
                onAdd(DownloadItem(
                  id: 'dl-${DateTime.now().millisecondsSinceEpoch}',
                  title: t,
                  url: u,
                  language: 'English',
                  quality: 'Direct URL',
                  status: 'Queued in DownloadManager',
                ));
              }
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Download'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 10,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text('Downloads & Offline Queue', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
            Wrap(
              spacing: 8,
              children: [
                FilledButton.tonalIcon(
                  onPressed: () => AnimestreamBridge.openNativeDownloads(context),
                  icon: const Icon(Icons.downloading_rounded),
                  label: const Text('Open Download Manager'),
                ),
                FilledButton.icon(
                  onPressed: () => _showAddDialog(context),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Add Direct URL'),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (downloads.isEmpty)
          const Text('No saved bookmarks or direct downloads yet.', style: TextStyle(color: AppColors.textMuted))
        else
          ...downloads.map((d) => Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: const Icon(Icons.download_done_rounded, color: AppColors.success),
                  title: Text(d.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text('${d.status} · ${d.language} · ${d.quality}'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextButton(
                        onPressed: () => launchUrl(Uri.parse(d.url), mode: LaunchMode.externalApplication),
                        child: const Text('Open'),
                      ),
                      IconButton(onPressed: () => onRemove(d.id), icon: const Icon(Icons.delete_outline_rounded)),
                    ],
                  ),
                ),
              )),
      ],
    );
  }
}
