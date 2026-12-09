import 'package:bbmusic/components/dialog/confirm_dialog.dart';
import 'package:bbmusic/components/music_list_tile/music_list_tile.dart';
import 'package:bbmusic/modules/download/model.dart';
import 'package:bbmusic/modules/music_order/utils.dart';
import 'package:flutter/material.dart';
import 'package:bbmusic/components/sheet/bottom_sheet.dart';
import 'package:bbmusic/modules/player/model.dart';
import 'package:bbmusic/origin_sdk/origin_types.dart';
import 'package:provider/provider.dart';

class PlayerList extends StatelessWidget {
  const PlayerList({super.key});
  @override
  Widget build(BuildContext context) {
    double height = MediaQuery.of(context).size.height - 45;
    double topHeight = 56;
    return Consumer<PlayerModel>(
      builder: (context, player, child) {
        return SizedBox(
          height: height,
          child: Flex(
            direction: Axis.vertical,
            children: [
              Container(
                height: topHeight,
                padding: const EdgeInsets.only(
                  left: 15,
                  right: 15,
                  top: 5,
                  bottom: 5,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          const Text(
                            "播放列表",
                            style: TextStyle(
                              fontSize: 18,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            "${player.activeList.length}首歌曲",
                            style: TextStyle(
                              fontSize: 12,
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                          )
                        ],
                      ),
                    ),
                    Tooltip(
                      message: "清空列表",
                      child: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: player.activeList.isEmpty
                            ? null
                            : () async {
                                final confirmed = await showConfirmDialog(
                                  context,
                                  title: '清空播放列表',
                                  content: '确定要清空 ${player.activeList.length} 首歌曲吗？',
                                  confirmText: '清空',
                                  destructive: true,
                                );
                                if (!confirmed) return;
                                player.clearPlayerList();
                              },
                      ),
                    )
                  ],
                ),
              ),
              player.activeList.isEmpty
                  ? Container(
                      padding: const EdgeInsets.only(top: 100),
                      child: const Text("播放列表中暂时没有歌曲"),
                    )
                  : SizedBox(
                      height: height - topHeight,
                      child: ReorderableListView.builder(
                        padding: const EdgeInsets.only(bottom: 100),
                        buildDefaultDragHandles: false,
                        itemCount: player.activeList.length,
                        onReorder: (oldIndex, newIndex) {
                          if (newIndex > oldIndex) newIndex -= 1;
                          player.movePlayerList(oldIndex, newIndex);
                        },
                        itemBuilder: (context, index) {
                          final item = player.activeList[index];
                          return Row(
                            key: ValueKey(item.id),
                            children: [
                              Expanded(
                                child: MusicListTile(
                                  item,
                                  onMore: () {
                                    showItemSheet(context, item);
                                  },
                                ),
                              ),
                              ReorderableDragStartListener(
                                index: index,
                                child: const Padding(
                                  padding: EdgeInsets.only(right: 12),
                                  child: Icon(Icons.drag_handle_rounded),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
            ],
          ),
        );
      },
    );
  }
}

void showItemSheet(BuildContext context, MusicItem data) {
  final playerModel = Provider.of<PlayerModel>(context, listen: false);
  final downloadModel = Provider.of<DownloadModel>(context, listen: false);
  final colorScheme = Theme.of(context).colorScheme;

  openBottomSheet(context, [
    SheetItem(
      title: Text(
        data.name,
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
        playerModel.play(music: data);
      },
    ),
    SheetItem(
      title: const Text('下一首播放'),
      icon: Icon(Icons.queue_play_next_rounded, color: colorScheme.primary),
      onPressed: () {
        playerModel.addPlayerListToNextPlay([data]);
      },
    ),
    SheetItem(
      title: const Text('添加到歌单'),
      icon: const Icon(Icons.favorite_border, color: Colors.deepOrange),
      onPressed: () {
        collectToMusicOrder(context, [data]);
      },
    ),
    SheetItem(
      title: const Text('在播放列表中移除'),
      icon: Icon(Icons.playlist_remove, color: colorScheme.primary),
      onPressed: () {
        playerModel.removePlayerList([data]);
      },
    ),
    SheetItem(
      title: const Text('下载'),
      icon: Icon(Icons.download, color: colorScheme.primary),
      onPressed: () {
        downloadModel.download([data]);
      },
    ),
  ]);
}
