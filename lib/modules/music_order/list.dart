import 'package:bbmusic/components/dialog/confirm_dialog.dart';
import 'package:bbmusic/components/infinite_rotate/comp.dart';
import 'package:bbmusic/modules/music_order/edit_order.dart';
import 'package:bbmusic/modules/setting/music_order_origin/list_view.dart';
import 'package:bbmusic/modules/setting/music_order_origin/model.dart';
import 'package:bbmusic/modules/user_music_order/common.dart';
import 'package:bbmusic/utils/cover_image.dart';
import 'package:bot_toast/bot_toast.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:bbmusic/components/sheet/bottom_sheet.dart';
import 'package:bbmusic/modules/music_order/detail.dart';
import 'package:bbmusic/origin_sdk/origin_types.dart';
import 'package:provider/provider.dart';

typedef OnItemHandler = void Function(
  UserMusicOrderOriginItem umo,
  MusicOrderItem data,
);

class UserMusicOrderView extends StatelessWidget {
  final MusicOrderItem? musicOrder;
  const UserMusicOrderView({super.key, this.musicOrder});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("我的歌单"),
      ),
      body: UserMusicOrderList(musicOrder: musicOrder),
    );
  }
}

class UserMusicOrderList extends StatelessWidget {
  final MusicOrderItem? musicOrder;
  // 是否为适用于收藏模式的样式
  final bool? collectModalStyle;
  // 点击每个选项时的回调
  final OnItemHandler? onItemTap;
  // 添加到歌单的歌曲
  final List<MusicItem>? collectMusics;

  const UserMusicOrderList({
    super.key,
    this.collectModalStyle,
    this.onItemTap,
    this.musicOrder,
    this.collectMusics,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer<MusicOrderOriginSettingModel>(
      builder: (context, store, child) {
        return ListView(
          children: [
            ...store.userMusicOrderList.map((e) {
              return _MusicOrderListItemView(
                musicOrder: musicOrder,
                umo: e,
                collectModalStyle: collectModalStyle,
                collectMusics: collectMusics, 
                onItemTap: onItemTap,
              );
            }),
            const SizedBox(height: 40),
          ],
        );
      },
    );
  }
}

class _MusicOrderListItemView extends StatefulWidget {
  final MusicOrderItem? musicOrder;
  final UserMusicOrderOriginItem umo;
  // 是否为适用于收藏模式的样式
  final bool? collectModalStyle;
  // 点击每个选项时的回调
  final OnItemHandler? onItemTap;
  // 添加到歌单的歌曲
  final List<MusicItem>? collectMusics;

  const _MusicOrderListItemView({
    this.collectModalStyle,
    this.onItemTap,
    this.musicOrder,
    required this.umo,
    this.collectMusics,
  });

  @override
  _MusicOrderListItemViewState createState() => _MusicOrderListItemViewState();
}

class _MusicOrderListItemViewState extends State<_MusicOrderListItemView> {
  bool get _canUse => widget.umo.service.canUse();

  static const _loading = SizedBox(
    height: 60,
    child: Center(
      child: SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(strokeWidth: 2),
      ),
    ),
  );

  _formItemHandler(MusicOrderItem? data) {
    if (!widget.umo.service.canUse()) {
      BotToast.showSimpleNotification(
        title: "该云端歌单暂不可用，请先完善配置",
      );
      return;
    }
    Navigator.of(context).push(MaterialPageRoute(builder: (context) {
      return EditMusicOrder(
        service: widget.umo.service,
        data: data,
        originSettingId: widget.umo.id,
      );
    }));
  }

  @override
  void initState() {
    super.initState();
  }

  // 跳转歌单详情
  _gotoMusicOrderDetail(MusicOrderItem item) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (BuildContext context) {
        return MusicOrderDetail(
          data: item,
          umoService: widget.umo.service,
          originSettingId: widget.umo.id,
        );
      },
    ));
  }

  // 歌单更多操作
  _moreHandler(MusicOrderItem item) {

    var colorScheme = Theme.of(context).colorScheme;

    if (widget.collectModalStyle == true) return;
    openBottomSheet(context, [
      SheetItem(
        title: const Text('查看歌单'),
        icon: Icon(Icons.read_more, color: colorScheme.primary),
        onPressed: () {
          _gotoMusicOrderDetail(item);
        },
      ),
      SheetItem(
        title: const Text('编辑歌单'),
        icon: Icon(Icons.drive_file_rename_outline, color: colorScheme.primary),
        onPressed: () {
          _formItemHandler(item);
        },
      ),
      SheetItem(
        title: const Text('删除歌单'),
        icon: Icon(Icons.delete_outline, color: colorScheme.error),
        onPressed: () async {
          
          var content = '确定要删除歌单「${item.name}」吗？';
          if (item.musicList.isNotEmpty) {
            content += '歌单中的 ${item.musicList.length} 首歌曲也将一起删除。';
          }

          final confirmed = await showConfirmDialog(
            context,
            title: '删除歌单',
            content: content,
            confirmText: '删除',
            destructive: true,
          );
          if (!confirmed) return;

          final cancel = BotToast.showLoading();
          try {

            await widget.umo.service.delete(item);
            if (!mounted) return;
            BotToast.showText(text: "已删除");

            // 刷新歌单源
            context.read<MusicOrderOriginSettingModel>().loadSignal(widget.umo.id);

          } on OriginException catch (e) {
            BotToast.showText(text: e.message);
          } catch (e) {
            BotToast.showText(text: '删除失败，请稍后重试');
          } finally {
            cancel();
          }
        },
      ),
    ]);
  }

  Widget _cardBuild(List<Widget> children) {
    return SizedBox(
      height: 60,
      child: Center(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: children,
        ),
      ),
    );
  }

  Widget _errorBuild(Object? error) {

    final colorScheme = Theme.of(context).colorScheme;
    // 已知的错误直接显示原因，其他情况给一个通用的说法
    final message = error is OriginException ? error.message : '歌单数据获取失败';

    return _cardBuild([
      Icon(Icons.error_outline, size: 18, color: colorScheme.error),
      const SizedBox(width: 6),
      Flexible(
        child: Text(
          message,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: colorScheme.onSurfaceVariant),
        )
      ),
    ]);
  }

  Widget _emptyBuild() {
    return _cardBuild([
      const Text('该云端歌单还没有配置完成'),
      const SizedBox(width: 12),
      TextButton(
        onPressed: () {
          final info = context.read<MusicOrderOriginSettingModel>().id2OriginInfo(widget.umo.id);
          if (info == null) return;
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) {
                return ConfigView(name: info.name, value: info);
              },
            ),
          );
        },
        child: const Text('去配置'),
      )
    ]);
  }

  // 歌单封面的占位文字：取名称中的第一个文字或数字，没有就显示 #
  String _placeholderOf(String name) {
    final match = RegExp(r'[\p{L}\p{N}]', unicode: true).firstMatch(name);
    return match?.group(0) ?? '#';
  }

  // 列表
  Widget _listBuild(List<MusicOrderItem> list) {
    if (!_canUse) return _emptyBuild();

    if (list.isEmpty) {
      return _cardBuild([
        Text("还没有歌单，点击右上角 + 创建", style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant))
      ]);
    }

    return Column(
      children: [
        const SizedBox(height: 2),
        ...list.map((item) {

          // 是否已经在歌单中
          final alreadyIn = widget.collectModalStyle == true 
            && widget.collectMusics != null 
            && widget.collectMusics!.every((collectMusic) => item.musicList.any((m) => collectMusic.id == m.id));

          return ListTile(
            onTap: () {
              if (widget.collectModalStyle == true) {
                if (widget.onItemTap != null) {
                  widget.onItemTap!(widget.umo, item);
                }
                return;
              }

              _gotoMusicOrderDetail(item);
            },
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: item.cover != null && item.cover!.isNotEmpty
                  ? isEmbeddedCover(item.cover!)
                      ? Image.memory(
                          embeddedCoverBytes(item.cover!),
                          width: 40,
                          height: 40,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const SizedBox(width: 40, height: 40),
                        )
                      : CachedNetworkImage(
                          imageUrl: item.cover!,
                          width: 40,
                          height: 40,
                          fit: BoxFit.cover,
                        )
                  : Container(
                      width: 40,
                      height: 40,
                      color: const Color.fromARGB(179, 209, 205, 205),
                      child: Center(
                        child: Text(_placeholderOf(item.name)),
                      ),
                    ),
            ),
            title: Text(item.name),
            subtitle: item.desc.isNotEmpty ? Text(item.desc) : null,
            minTileHeight: 60,
            enabled: !alreadyIn,
            trailing: widget.collectModalStyle == true
                ? (alreadyIn ? const Text("已添加") : null)
                : InkWell(
                    borderRadius: BorderRadius.circular(4.0),
                    onTap: () {
                      _moreHandler(item);
                    },
                    child: const Icon(Icons.more_vert),
                  ),
            onLongPress: () {
              _moreHandler(item);
            },
          );
        }),
        const SizedBox(height: 15),
      ],
    );
  }

  Widget _container(Widget child, {bool refreshing = false}) {
    return Column(
      children: [
        _OriginHeader(
          umo: widget.umo, 
          refreshing: refreshing,
          onAdd: _canUse ? () => _formItemHandler(widget.musicOrder) : null),
        child,
      ],
    );
  }

  @override 
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: widget.umo.list,
      builder: (context, snap) {
        // 有旧数据、但正在等待新数据，就是「刷新中」
        final refreshing = snap.connectionState == ConnectionState.waiting;
        if (snap.hasData) {
          return _container(_listBuild(snap.data!), refreshing: refreshing);     // 有数据就显示，哪怕正在重新加载
        }
        if (snap.hasError && !refreshing) {
          return _container(_errorBuild(snap.error));
        }
        // 没有数据、正在加载：远程源显示转圈，本地源留出同样的高度，什么都不显示
        return _container(widget.umo.service.isRemote ? _loading : const SizedBox(height: 60), refreshing: refreshing);
      },
    );
  }
}

// 歌单源的标题栏：源类型 + 用户起的名字 + 新建按钮
class _OriginHeader extends StatelessWidget {
  final UserMusicOrderOriginItem umo;
  final bool refreshing;
  final VoidCallback? onAdd;   // 为 null 时不显示「+」按钮

  const _OriginHeader({required this.umo, this.refreshing = false, this.onAdd});

  @override
  Widget build(BuildContext context) {
    // 这里的 context 属于 _OriginHeader 自己，select 就在它自己的 build 中执行
    final subName = context.select<MusicOrderOriginSettingModel, String>(
      (model) => model.id2OriginInfo(umo.id)?.subName ?? '',
    );
    final cname = umo.service.cname;

    return Container(
      width: double.infinity,
      height: 50,
      color: Theme.of(context).colorScheme.surfaceContainer,
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
      child: Row(
        children: [
          Text(cname, style: const TextStyle(fontSize: 18)),
          const SizedBox(width: 10),
          if (subName != cname) Text(subName, style: const TextStyle(fontSize: 14)),
          const Spacer(),
          if (umo.service.isRemote) 
            IconButton(
              icon: refreshing 
                ? const InfiniteRotate(child: Icon(Icons.refresh))   // 加载中：图标旋转
                : const Icon(Icons.refresh),
              onPressed: refreshing ? null : () => context.read<MusicOrderOriginSettingModel>().loadSignal(umo.id), 
            ),
          if (onAdd != null)
            IconButton(icon: const Icon(Icons.add), onPressed: onAdd),
        ],
      ),
    );
  }
}