import 'package:bbmusic/components/dialog/confirm_dialog.dart';
import 'package:bbmusic/components/music_list_tile/music_list_tile.dart';
import 'package:bbmusic/modules/download/model.dart';
import 'package:bbmusic/modules/music_order/edit_music.dart';
import 'package:bbmusic/modules/music_order/manage.dart';
import 'package:bbmusic/modules/music_order/utils.dart';
import 'package:bbmusic/modules/setting/music_order_origin/model.dart';
import 'package:bot_toast/bot_toast.dart';
import 'package:flutter/material.dart';
import 'package:bbmusic/components/sheet/bottom_sheet.dart';
import 'package:bbmusic/modules/player/player.dart';
import 'package:bbmusic/modules/player/model.dart';
import 'package:bbmusic/modules/user_music_order/common.dart';
import 'package:bbmusic/origin_sdk/origin_types.dart';
import 'package:bbmusic/utils/clear_html_tags.dart';
import 'package:provider/provider.dart';

class MusicOrderDetail extends StatefulWidget {
  final MusicOrderItem data;
  String? originSettingId; // 歌单源配置 ID
  final UserMusicOrderOrigin? umoService;

  MusicOrderDetail(
      {super.key, this.umoService, this.originSettingId, required this.data});

  @override
  _MusicOrderDetailState createState() => _MusicOrderDetailState();
}

class _MusicOrderDetailState extends State<MusicOrderDetail> {
  late MusicOrderItem musicOrder;

  @override
  initState() {
    super.initState();
    musicOrder = widget.data;
  }

  _formItemHandler(MusicItem data) {
    if (widget.umoService == null) {
      return;
    }
    if (!widget.umoService!.canUse()) {
      BotToast.showSimpleNotification(
        title: "该云端歌单暂不可用，请先完善配置",
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) {
          if (widget.umoService == null || widget.originSettingId == null) {
            BotToast.showText(text: "缺少歌单配置参数");
            return const SizedBox();
          }
          return EditMusic(
            musicOrderId: widget.data.id,
            originSettingId: widget.originSettingId!,
            service: widget.umoService!,
            data: data,
            onOk: (music) {
              setState(() {
                final ind = musicOrder.musicList
                    .indexWhere((item) => item.id == data.id);
                if (ind != -1) {
                  musicOrder.musicList[ind] = music;
                }
              });
            },
          );
        },
      ),
    );
  }

  _moreHandler(BuildContext context, MusicItem item) {

    final colorScheme = Theme.of(context).colorScheme;

    openBottomSheet(context, [
      SheetItem(
        title: Text(
          item.name,
          style: TextStyle(
            color: colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.bold,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
      SheetItem(
        title: const Text('播放'),
        icon: Icon(Icons.music_note, color: colorScheme.primary),
        onPressed: () {
          Provider.of<PlayerModel>(context, listen: false).play(music: item);
        },
      ),
      SheetItem(
        title: const Text('下一首播放'),
        icon: Icon(Icons.queue_play_next_rounded, color: colorScheme.primary),
        onPressed: () {
          Provider.of<PlayerModel>(context, listen: false).addPlayerListToNextPlay([item]);
        },
      ),
      SheetItem(
        title: const Text('添加到歌单'),
        icon: const Icon(Icons.favorite_border, color: Colors.deepOrange),
        onPressed: () {
          collectToMusicOrder(context, [item], musicOrder: musicOrder);
        },
      ),
      SheetItem(
        title: const Text('编辑'),
        icon: Icon(Icons.drive_file_rename_outline, color: colorScheme.primary),
        onPressed: () {
          _formItemHandler(item);
        },
        hidden: widget.umoService == null,
      ),
      SheetItem(
        title: const Text('从歌单中移除'),
        icon: Icon(Icons.delete_outline, color: colorScheme.error),
        onPressed: () async {

          final confirmed = await showConfirmDialog(
            context, 
            title: "从歌单中移除", 
            content: "确定要将「${item.name}」从歌单中移除吗？", 
            confirmText: "移除", 
            destructive: true
          );
          if (!confirmed) return;

          final cancel = BotToast.showLoading();
          try {

            await widget.umoService!.deleteMusic(musicOrder.id, [item]);
            if (!mounted) return;
            setState(() {
              musicOrder.musicList.remove(item);
            });
            if (widget.originSettingId != null) {
              Provider.of<MusicOrderOriginSettingModel>(context, listen: false)
                  .loadSignal(widget.originSettingId!);
            }
          } on OriginException catch (e) {
            BotToast.showText(text: e.message);
          } catch (e) {
            BotToast.showText(text: '移除失败，请稍后重试');
          } finally {
            cancel();
          }
        },
        hidden: widget.umoService == null,
      ),
      SheetItem(
        title: const Text('添加到播放列表'),
        icon: Icon(Icons.playlist_add, color: colorScheme.primary),
        onPressed: () {
          Provider.of<PlayerModel>(context, listen: false)
              .addPlayerList([item]);
        },
      ),
      SheetItem(
        title: const Text('下载'),
        icon: Icon(Icons.download, color: colorScheme.primary),
        onPressed: () {
          Provider.of<DownloadModel>(context, listen: false).download([item]);
        },
      ),
    ]);
  }

  // 打开管理页：多选批量操作；自己的歌单还可以排序、移除
  Future<void> _openManage() async {
    final service = widget.umoService;
    final result = await Navigator.of(context).push<List<MusicItem>>(
      MaterialPageRoute(
        builder: (context) => MusicManagePage(
          title: musicOrder.name,
          musics: musicOrder.musicList,
          onSave: service == null
              ? null
              : (musics) => service.replaceMusics(musicOrder.id, musics),
        ),
      ),
    );
    // 没有保存就返回时 result 为 null
    if (result == null || !mounted) return;
    // 刷新数据
    setState(() {
      musicOrder.musicList
        ..clear()
        ..addAll(result);
    });
    if (widget.originSettingId != null) {
      Provider.of<MusicOrderOriginSettingModel>(context, listen: false)
          .loadSignal(widget.originSettingId!);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(musicOrder.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.more_vert_outlined),
            tooltip: '更多操作',
            onPressed: () {
              final player = Provider.of<PlayerModel>(context, listen: false);
              final colorScheme = Theme.of(context).colorScheme;
              openBottomSheet(context, [
                SheetItem(
                  title: const Text('播放全部'),
                  icon: Icon(Icons.play_arrow, color: colorScheme.primary),
                  onPressed: () {
                    player.clearPlayerList();
                    player.addPlayerList(musicOrder.musicList);
                    player.play(music: musicOrder.musicList[0]);
                  },
                ),
                SheetItem(
                  title: const Text('追加到播放列表'),
                  icon: Icon(Icons.playlist_add, color: colorScheme.primary),
                  onPressed: () {
                    player.addPlayerList(musicOrder.musicList);
                  },
                ),
                SheetItem(
                  title: const Text('加入歌单'),
                  icon: const Icon(Icons.favorite_border, color: Colors.deepOrange),
                  // hidden: widget.umoService != null,
                  onPressed: () {
                    collectToMusicOrder(
                      context,
                      musicOrder.musicList,
                      musicOrder: musicOrder,
                    );
                  },
                ),
                SheetItem(
                  title: const Text('下载全部'),
                  icon: Icon(Icons.download, color: colorScheme.primary),
                  onPressed: () {
                    Provider.of<DownloadModel>(context, listen: false).download(musicOrder.musicList);
                  },
                ),
                SheetItem(
                  title: const Text('批量管理'),
                  icon: Icon(Icons.checklist, color: colorScheme.primary),
                  onPressed: _openManage,
                ),
              ]);
            },
          )
        ],
      ),
      floatingActionButton: const PlayerView(),
      body: ListView.builder(
          padding: const EdgeInsets.only(bottom: 100),
          itemCount: musicOrder.musicList.length,
          itemBuilder: (context, index) {
            if (musicOrder.musicList.isEmpty) return null;
            final item = musicOrder.musicList[index];
            final List<String> tags = [
              item.origin.name,
              seconds2duration(item.duration),
            ];
            return MusicListTile(
              item,
              onMore: () {
                _moreHandler(context, item);
              },
            );
          }),
    );
  }
}
