import 'dart:io';

import 'package:bbmusic/database/database.dart';
import 'package:bbmusic/modules/download/config_view.dart';
import 'package:bbmusic/modules/download/manage.dart';
import 'package:bbmusic/modules/download/model.dart';
import 'package:bbmusic/modules/download/types.dart';
import 'package:bbmusic/modules/player/model.dart';
import 'package:bbmusic/modules/setting/setting.dart';
import 'package:bbmusic/origin_sdk/origin_types.dart';
import 'package:bbmusic/utils/clear_html_tags.dart';
import 'package:bbmusic/utils/utils.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as path;
import 'package:provider/provider.dart';

class DownloadListView extends StatefulWidget {
  const DownloadListView({super.key});

  @override
  State<DownloadListView> createState() => _DownloadListViewState();
}

class _DownloadListViewState extends State<DownloadListView>
    with TickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final navigator = Navigator.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('下载管理'), actions: [
        IconButton(
          onPressed: () {
            navigator.push(MaterialPageRoute(
              builder: (BuildContext context) {
                return const DownloadConfigView();
              },
            ));
          },
          icon: const Icon(Icons.settings),
        ),
      ]),
      body: Column(
        children: [
          TabBar(
            controller: _tabController,
            tabs: const [
              Tab(text: '下载中'),
              Tab(text: '已下载'),
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: const [
                _DownloadingList(),
                _DownloadedList(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// 下载中：等待中、下载中、失败的任务
class _DownloadingList extends StatelessWidget {
  const _DownloadingList();

  @override
  Widget build(BuildContext context) {
    // watch：任务列表或进度变化时重建
    final model = context.watch<DownloadModel>();
    final tasks = model.tasks;
    if (tasks.isEmpty) {
      return const Center(child: Text('没有正在下载的歌曲'));
    }
    return ListView.builder(
      itemCount: tasks.length,
      itemBuilder: (context, index) {
        final task = tasks[index];
        return ListTile(
          title: Text(
            task.music.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: _TaskStatus(task),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 等待中、下载中：暂停；已暂停：继续；失败：重试
              switch (task.status) {
                DownloadStatus.waiting || DownloadStatus.downloading => IconButton(
                    tooltip: '暂停',
                    icon: const Icon(Icons.pause),
                    onPressed: () => model.pause(task),
                  ),
                DownloadStatus.paused => IconButton(
                    tooltip: '继续',
                    icon: const Icon(Icons.play_arrow),
                    onPressed: () => model.resume(task),
                  ),
                DownloadStatus.fail => IconButton(
                    tooltip: '重试',
                    icon: const Icon(Icons.refresh),
                    onPressed: () => model.resume(task),
                  ),
              },
              IconButton(
                tooltip: '取消',
                icon: const Icon(Icons.close),
                onPressed: () => model.cancel(task),
              ),
            ],
          ),
        );
      },
    );
  }
}

// 任务状态：等待中 / 进度条、大小和网速 / 已暂停 / 下载失败
class _TaskStatus extends StatelessWidget {
  final DownloadTask task;

  const _TaskStatus(this.task);

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return switch (task.status) {
      DownloadStatus.waiting => const Text('等待中'),
      DownloadStatus.fail => Text(
          '下载失败',
          style: TextStyle(color: colorScheme.error),
        ),
      DownloadStatus.downloading =>
        _progress(task.progress, '${formatSize(task.speed)}/s'),
      // 暂停时总大小未知的话，进度条显示为空，不要来回滚动
      DownloadStatus.paused => _progress(task.progress ?? 0, '已暂停'),
    };
  }

  // 进度条，下面一行：左边是已下载 / 总大小，右边是 right，即对应描述文本
  Widget _progress(double? value, String right) {
    const style = TextStyle(fontSize: 12);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 6),
        LinearProgressIndicator(value: value),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              task.total > 0
                  ? '${formatSize(task.received)} / ${formatSize(task.total)}'
                  : formatSize(task.received),
              style: style,
            ),
            Text(right, style: style),
          ],
        ),
      ],
    );
  }
}

// 已下载：下载完成的记录，最新的在前
class _DownloadedList extends StatelessWidget {
  const _DownloadedList();

  @override
  Widget build(BuildContext context) {
    final model = context.watch<DownloadModel>();
    final records = model.records;
    if (records.isEmpty) {
      return const Center(child: Text('还没有下载过歌曲'));
    }
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      children: [
        // 顶部：共几首、批量管理
        Padding(
          padding: const EdgeInsets.only(left: 16, right: 8),
          child: Row(
            children: [
              Text(
                '共 ${records.length} 首',
                style: TextStyle(color: colorScheme.onSurfaceVariant),
              ),
              const Spacer(),
              TextButton.icon(
                icon: const Icon(Icons.checklist),
                label: const Text('批量管理'),
                onPressed: () {
                  Navigator.of(context).push(MaterialPageRoute(
                    builder: (context) => const DownloadedManagePage(),
                  ));
                },
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: records.length,
            itemBuilder: (context, index) {
              final record = records[index];
              return ListTile(
                title: Text(
                  record.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                // 歌手 · 大小 · 下载时间；没有歌手时不显示。
                subtitle: Text.rich(
                  TextSpan(
                    children: [
                      if (model.missingFiles.contains(record.id))
                        TextSpan(
                          text: '文件已删除 · ',
                          style: TextStyle(color: colorScheme.error),
                        ),
                      TextSpan(
                        text: [
                          if (record.author?.isNotEmpty ?? false) record.author!,
                          formatSize(record.size),
                          _formatTime(record.createdAt),
                        ].join(' · '),
                      ),
                    ]
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: colorScheme.onSurfaceVariant),
                ),
                onTap: () {
                  // 点开时检查文件还在不在，不用等结果，先打开详情
                  model.checkFile(record);
                  _showDetail(context, record);
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

// 下载记录的详情：封面、歌名、歌手，时长、大小、下载时间、保存位置；
// 可以播放，桌面端还可以打开所在文件夹
void _showDetail(BuildContext context, DownloadRecordEntityData record) {
  final desktop = Platform.isWindows || Platform.isMacOS || Platform.isLinux;
  showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (context) {
      final colorScheme = Theme.of(context).colorScheme;
      // watch：检查结果出来后，弹窗跟着刷新
      final missing = context.watch<DownloadModel>().missingFiles.contains(record.id);
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            // 高度跟着内容走，不撑满弹窗的最大高度
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 封面、歌名、歌手
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: CachedNetworkImage(
                      imageUrl: thumbUrl(record.cover ?? ''),
                      width: 64,
                      height: 64,
                      fit: BoxFit.cover,
                      errorWidget: (context, url, error) => Container(
                        width: 64,
                        height: 64,
                        color: colorScheme.surfaceContainerHighest,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          record.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (record.author?.isNotEmpty ?? false)
                          Text(
                            record.author!,
                            style: TextStyle(color: colorScheme.onSurfaceVariant),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _InfoRow('时长', seconds2duration(record.duration)),
              _InfoRow('大小', formatSize(record.size)),
              _InfoRow('下载时间', _formatTime(record.createdAt)),
              _InfoRow('保存位置', record.path),
              if (missing)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    '文件不存在',
                    style: TextStyle(color: colorScheme.error),
                  ),
                ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('播放'),
                      onPressed: () {
                        // 先取到播放器再关闭弹窗：弹窗关闭后它的 context 就不能再用了
                        final player = context.read<PlayerModel>();
                        Navigator.of(context).pop();
                        player.play(music: _record2music(record));
                      },
                    ),
                  ),
                  if (desktop) ...[
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.folder_open),
                        label: const Text('打开所在文件夹'),
                        onPressed: missing ? null : () => _openFolder(record.path),
                      ),
                    ),
                  ],
                  const SizedBox(width: 12),
                  IconButton.outlined(
                    tooltip: '删除',
                    icon: Icon(Icons.delete_outline, color: colorScheme.error),
                    onPressed: () async {
                      final deleted =
                          await deleteDownloadRecords(context, [record]);
                      // 删除成功：这条记录没了，关闭详情
                      if (deleted && context.mounted) {
                        Navigator.of(context).pop();
                      }
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}

// 详情里的一行：左边是标签，右边是内容。内容可以选中复制，比如保存位置
class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 72,
            child: Text(
              label,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(child: SelectableText(value)),
        ],
      ),
    );
  }
}

// 下载记录还原成歌曲：播放时用，按 B 站的 ID 正常在线播放
MusicItem _record2music(DownloadRecordEntityData record) {
  return MusicItem(
    id: record.musicId,
    name: record.name,
    cover: record.cover ?? '',
    author: record.author ?? '',
    duration: record.duration,
    origin: OriginType.getByValue(record.origin),
  );
}

// 打开文件所在的文件夹，并选中这个文件
Future<void> _openFolder(String filePath) async {
  if (Platform.isWindows) {
    // explorer 的 /select 参数：打开文件所在的文件夹，并选中这个文件
    await Process.run('explorer.exe', ['/select,', filePath]);
  } else if (Platform.isMacOS) {
    // -R：在访达中显示（Reveal）
    await Process.run('open', ['-R', filePath]);
  } else {
    // Linux 的文件管理器各不相同，没有统一的「选中文件」参数，只打开文件夹
    await Process.run('xdg-open', [path.dirname(filePath)]);
  }
}

// 下载时间，如 2026-11-25 16:20
String _formatTime(DateTime time) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${time.year}-${two(time.month)}-${two(time.day)} '
      '${two(time.hour)}:${two(time.minute)}';
}