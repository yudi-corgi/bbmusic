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
                Text('已下载'),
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
        final failed = task.status == DownloadStatus.fail;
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
              if (failed)
                IconButton(
                  tooltip: '重试',
                  icon: const Icon(Icons.refresh),
                  onPressed: () => model.retry(task),
                ),
              IconButton(
                tooltip: failed ? '移除' : '取消',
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

// 任务状态：等待中 / 进度条和大小 / 下载失败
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
      DownloadStatus.downloading => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 6),
            LinearProgressIndicator(value: task.progress),
            const SizedBox(height: 4),
            // 左边：已下载 / 总大小；右边：网速
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  task.total > 0
                      ? '${formatSize(task.received)} / ${formatSize(task.total)}'
                      : formatSize(task.received),
                  style: const TextStyle(fontSize: 12),
                ),
                Text(
                  '${formatSize(task.speed)}/s',
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
          ],
        ),
    };
  }
}