import 'package:bbmusic/database/database.dart';
import 'package:bbmusic/modules/download/model.dart';
import 'package:bbmusic/modules/setting/setting.dart';
import 'package:bbmusic/utils/logs.dart';
import 'package:bot_toast/bot_toast.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

// 删除下载记录：先弹窗确认，可勾选「同时删除文件」。全部删除成功返回 true
Future<bool> deleteDownloadRecords(
  BuildContext context,
  List<DownloadRecordEntityData> list,
) async {
  // 先取到 model：await 之后 context 可能已经失效
  final model = context.read<DownloadModel>();
  final deleteFile = await _showDeleteDialog(context, list.length);
  // null：点了取消、点击遮罩或按返回键
  if (deleteFile == null) return false;
  try {
    final failed = await model.deleteRecords(list, deleteFile: deleteFile);
    BotToast.showText(
      text: failed > 0 ? '${failed > 1 ? '$failed 个文件' : ''}删除失败，已保留记录' : '已删除',
    );
    return failed == 0;
  } catch (e) {
    logs.e('删除下载记录失败', error: e);
    BotToast.showText(text: '删除失败');
    return false;
  }
}

// 删除确认弹窗：取消返回 null；点「删除」返回是否同时删除文件
Future<bool?> _showDeleteDialog(BuildContext context, int count) {
  // 放在 builder 外面：StatefulBuilder 每次 setState 都会重新执行 builder，
  // 放在里面的话，每次都被重置为 false，勾选不上
  var deleteFile = false;
  return showDialog<bool>(
    context: context,
    builder: (context) {
      final colorScheme = Theme.of(context).colorScheme;
      // StatefulBuilder：让弹窗里的勾选框能刷新，不用为它单独写一个 StatefulWidget
      return StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: const Text('删除下载记录'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(count == 1 ? '确定删除这条下载记录吗？' : '确定删除选中的 $count 条下载记录吗？'),
                const SizedBox(height: 8),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: const Text('同时删除文件'),
                  value: deleteFile,
                  onChanged: (checked) {
                    setState(() => deleteFile = checked ?? false);
                  },
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('取消'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(deleteFile),
                style: TextButton.styleFrom(foregroundColor: colorScheme.error),
                child: const Text('删除'),
              ),
            ],
          );
        },
      );
    },
  );
}

// 已下载的批量管理页：多选后删除
class DownloadedManagePage extends StatefulWidget {
  const DownloadedManagePage({super.key});

  @override
  State<DownloadedManagePage> createState() => _DownloadedManagePageState();
}

class _DownloadedManagePageState extends State<DownloadedManagePage> {
  // 选中的记录 id
  final Set<int> _selected = {};

  Future<void> _delete(List<DownloadRecordEntityData> records) async {
    final list = records.where((r) => _selected.contains(r.id)).toList();
    await deleteDownloadRecords(context, list);
    // 删掉的记录已经不在列表里了；删除失败、保留下来的也取消选中
    if (mounted) setState(() => _selected.clear());
  }

  @override
  Widget build(BuildContext context) {
    // watch：删除后列表跟着刷新
    final records = context.watch<DownloadModel>().records;
    final allSelected = records.isNotEmpty && _selected.length == records.length;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(_selected.isEmpty ? '批量管理' : '已选 ${_selected.length} 首'),
        actions: [
          TextButton(
            onPressed: records.isEmpty
                ? null
                : () => setState(() {
                      if (allSelected) {
                        _selected.clear();
                      } else {
                        _selected.addAll(records.map((r) => r.id));
                      }
                    }),
            child: Text(allSelected ? '取消全选' : '全选'),
          ),
        ],
      ),
      body: ListView.builder(
        itemCount: records.length,
        itemBuilder: (context, index) {
          final record = records[index];
          return CheckboxListTile(
            controlAffinity: ListTileControlAffinity.leading,
            value: _selected.contains(record.id),
            onChanged: (checked) => setState(() {
              if (checked == true) {
                _selected.add(record.id);
              } else {
                _selected.remove(record.id);
              }
            }),
            title: Text(
              record.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              [
                if (record.author?.isNotEmpty ?? false) record.author!,
                formatSize(record.size),
              ].join(' · '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style:
                  TextStyle(fontSize: 12, color: colorScheme.onSurfaceVariant),
            ),
          );
        },
      ),
      bottomNavigationBar: BottomAppBar(
        child: TextButton(
          onPressed: _selected.isEmpty ? null : () => _delete(records),
          style: TextButton.styleFrom(foregroundColor: colorScheme.error),
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.delete_outline),
              Text('删除', style: TextStyle(fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }
}