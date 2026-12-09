import 'package:bbmusic/components/dialog/confirm_dialog.dart';
import 'package:bbmusic/components/text_tags/tags.dart';
import 'package:bbmusic/modules/download/model.dart';
import 'package:bbmusic/modules/music_order/utils.dart';
import 'package:bbmusic/modules/player/model.dart';
import 'package:bbmusic/modules/user_music_order/common.dart';
import 'package:bbmusic/origin_sdk/origin_types.dart';
import 'package:bbmusic/utils/clear_html_tags.dart';
import 'package:bot_toast/bot_toast.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// 歌曲管理页：多选后批量操作；传入 onSave 时还可以拖动排序、移除。
/// 改动只存在于页面内的临时列表，点保存才写入；
/// 保存成功后，新列表作为返回值带回上一页。
class MusicManagePage extends StatefulWidget {
  final String title;
  final List<MusicItem> musics;

  /// 保存回调。为 null 表示只读列表：只能多选，不能排序和移除
  final Future<void> Function(List<MusicItem> musics)? onSave;

  const MusicManagePage({
    super.key,
    required this.title,
    required this.musics,
    this.onSave,
  });

  @override
  State<MusicManagePage> createState() => _MusicManagePageState();
}

class _MusicManagePageState extends State<MusicManagePage> {
  // 临时列表：页面内的所有改动只作用于它
  late final List<MusicItem> _list = List.of(widget.musics);
  // 已选中的歌曲
  final Set<MusicItem> _selected = {};

  bool get _editable => widget.onSave != null;

  // 临时列表和进入页面时相比是否有变化
  bool get _changed {
    if (_list.length != widget.musics.length) return true;
    for (var i = 0; i < _list.length; i++) {
      if (!identical(_list[i], widget.musics[i])) return true;
    }
    return false;
  }

  // 选中的歌曲，按列表中的顺序
  List<MusicItem> get _selectedMusics {
    return _list.where((m) => _selected.contains(m)).toList();
  }

  void _toggleAll() {
    setState(() {
      if (_selected.length == _list.length) {
        _selected.clear();
      } else {
        _selected.addAll(_list);
      }
    });
  }

  void _addToPlayerList() {
    final musics = _selectedMusics;
    Provider.of<PlayerModel>(context, listen: false).addPlayerList(musics);
    BotToast.showText(text: '已添加到播放列表');
    setState(() {
      _selected.clear();
    });
  }

  void _download() {
    // 不等待：桌面端还要选文件夹，选完会有提示
    Provider.of<DownloadModel>(context, listen: false)
        .download(_selectedMusics);
    setState(() {
      _selected.clear();
    });
  }

  void _remove() {
    setState(() {
      _list.removeWhere((m) => _selected.contains(m));
      _selected.clear();
    });
  }

  Future<void> _save() async {
    final cancel = BotToast.showLoading();
    try {
      await widget.onSave!(_list);
      if (!mounted) return;
      Navigator.of(context).pop(_list);
    } on OriginException catch (e) {
      BotToast.showText(text: e.message);
    } catch (e) {
      BotToast.showText(text: '保存失败，请稍后重试');
    } finally {
      cancel();
    }
  }

  Widget _action(IconData icon, String label, VoidCallback? onPressed) {
    return Expanded(
      child: TextButton(
        onPressed: onPressed,
        // 去掉按钮默认的左右内边距，把宽度留给文字
        style: TextButton.styleFrom(
          padding: EdgeInsets.zero,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon),
            // 只显示一行，不换行撑高底栏
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasSelected = _selected.isNotEmpty;
    final allSelected = _list.isNotEmpty && _selected.length == _list.length;

    return PopScope(
      canPop: !_changed,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final confirmed = await showConfirmDialog(
          context,
          title: '放弃修改',
          content: '有未保存的修改，确定要放弃吗？',
          confirmText: '放弃',
          destructive: true,
        );
        if (confirmed && context.mounted) Navigator.of(context).pop();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(hasSelected ? '已选 ${_selected.length} 首' : widget.title),
          actions: [
            TextButton(
              onPressed: _list.isEmpty ? null : _toggleAll,
              child: Text(allSelected ? '取消全选' : '全选'),
            ),
            if (_editable)
              TextButton(
                onPressed: _changed ? _save : null,
                child: const Text('保存'),
              ),
          ],
        ),
        body: ReorderableListView.builder(
          buildDefaultDragHandles: false,
          itemCount: _list.length,
          onReorder: (oldIndex, newIndex) {
            if (newIndex > oldIndex) newIndex -= 1;
            setState(() {
              final item = _list.removeAt(oldIndex);
              _list.insert(newIndex, item);
            });
          },
          itemBuilder: (context, index) {
            final item = _list[index];
            return CheckboxListTile(
              key: ObjectKey(item),
              controlAffinity: ListTileControlAffinity.leading,
              value: _selected.contains(item),
              onChanged: (checked) {
                setState(() {
                  if (checked == true) {
                    _selected.add(item);
                  } else {
                    _selected.remove(item);
                  }
                });
              },
              title: Text(item.name, overflow: TextOverflow.ellipsis),
              subtitle: TextTags(tags: [
                item.origin.name,
                seconds2duration(item.duration),
              ]),
              secondary: _editable
                  ? ReorderableDragStartListener(
                      index: index,
                      child: const Icon(Icons.drag_handle_rounded),
                    )
                  : null,
            );
          },
        ),
        bottomNavigationBar: BottomAppBar(
          child: Row(
            children: [
              _action(
                Icons.favorite_border,
                '添加到歌单',
                hasSelected
                    ? () => collectToMusicOrder(context, _selectedMusics)
                    : null,
              ),
              _action(
                Icons.playlist_add,
                '加入播放列表',
                hasSelected ? _addToPlayerList : null,
              ),
              _action(
                Icons.download,
                '下载',
                hasSelected ? _download : null,
              ),
              if (_editable)
                _action(
                  Icons.delete_outline,
                  '移除',
                  hasSelected ? _remove : null,
                ),
            ],
          ),
        ),
      ),
    );
  }
}