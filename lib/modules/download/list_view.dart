import 'package:bbmusic/modules/download/config_view.dart';
import 'package:bbmusic/modules/download/model.dart';
import 'package:bbmusic/modules/download/types.dart';
import 'package:bbmusic/modules/setting/setting.dart';
import 'package:flutter/material.dart';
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
    final records = context.watch<DownloadModel>().records;
    if (records.isEmpty) {
      return const Center(child: Text('还没有下载过歌曲'));
    }
    final colorScheme = Theme.of(context).colorScheme;
    return ListView.builder(
      itemCount: records.length,
      itemBuilder: (context, index) {
        final record = records[index];
        return ListTile(
          title: Text(
            record.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          // 歌手 · 大小 · 下载时间；没有歌手时不显示
          subtitle: Text(
            [
              if (record.author?.isNotEmpty ?? false) record.author!,
              formatSize(record.size),
              _formatTime(record.createdAt),
            ].join(' · '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12, color: colorScheme.onSurfaceVariant),
          ),
        );
      },
    );
  }
}

// 下载时间，如 2026-11-25 16:20
String _formatTime(DateTime time) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${time.year}-${two(time.month)}-${two(time.day)} '
      '${two(time.hour)}:${two(time.minute)}';
}