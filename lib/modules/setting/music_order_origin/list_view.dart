import 'package:bbmusic/components/sheet/bottom_sheet.dart';
import 'package:bbmusic/modules/setting/music_order_origin/model.dart';
import 'package:bbmusic/modules/user_music_order/common.dart';
import 'package:bbmusic/modules/user_music_order/local/constants.dart';
import 'package:bbmusic/modules/user_music_order/user_music_order.dart';
import 'package:bot_toast/bot_toast.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class MusicOrderOriginSetting extends StatefulWidget {
  const MusicOrderOriginSetting({super.key});

  @override
  State<MusicOrderOriginSetting> createState() =>
      _MusicOrderOriginSettingState();
}

class _MusicOrderOriginSettingState extends State<MusicOrderOriginSetting> {
  @override
  Widget build(BuildContext context) {
    final navigator = Navigator.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('云端歌单'),
      ),
      body: Consumer<MusicOrderOriginSettingModel>(
        builder: (context, store, child) {
          return ListView(
            children: store.list
                .where((w) => w.name != LocalOriginConst.name)
                .map((item) {
              moreHandler() {
                openBottomSheet(context, [
                  SheetItem(
                    title: const Text('删除'),
                    onPressed: () {
                      store.delete(item.id);
                    },
                  ),
                ]);
              }

              return ListTile(
                title: Text(item.subName),
                subtitle: Text(item.name),
                trailing: InkWell(
                  borderRadius: BorderRadius.circular(4.0),
                  onTap: moreHandler,
                  child: const Icon(Icons.more_vert),
                ),
                onLongPress: moreHandler,
                onTap: () {
                  navigator.push(
                    MaterialPageRoute(
                      builder: (context) {
                        return ConfigView(name: item.name, value: item);
                      },
                    ),
                  );
                },
              );
            }).toList(),
          );
        },
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(16),
        child: FilledButton(
          child: const Text("新增"),
          onPressed: () {
            openBottomSheet(context, [
              // 「本地」是内置的，不需要添加：先按名称过滤掉，再生成菜单项
              ...userMusicOrderOrigin.entries
                  .where((e) => e.key != LocalOriginConst.name)
                  .map((e) {
                final data = e.value();
                return SheetItem(
                  title: Text('添加 ${data.cname} 云端歌单'),
                  icon: Icon(data.icon),
                  onPressed: () {
                    navigator.push(
                      MaterialPageRoute(
                        builder: (context) {
                          return ConfigView(name: data.name);
                        },
                      ),
                    );
                  },
                );
              })
            ]);
          },
        ),
      ),
    );
  }
}

class ConfigView extends StatefulWidget {
  final OriginSettingItem? value;
  final String name;

  const ConfigView({super.key, required this.name, this.value});

  @override
  State<ConfigView> createState() => _ConfigViewState();
}

class _ConfigViewState extends State<ConfigView> {
  final TextEditingController _subNameController = TextEditingController();
  Map<String, dynamic> _config = {};

  late final UserMusicOrderOrigin originInfo = userMusicOrderOrigin[widget.name]!();

  @override
  void initState() {
    super.initState();
    if (widget.value != null) {
      _subNameController.text = widget.value!.subName;
      _updateConfig(widget.value!.config);
    }
  }

  _saveHandler() async {
    // 获取歌单源
    final service = originInfo;
    await service.initConfig(_config);
    final error = service.checkConfig();
    if (error != null) {
      BotToast.showText(text: error);
      return false;
    }
    return true;
  }

  _updateConfig(Map<String, dynamic> config) {
    _config = config;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(originInfo.cname),
      ),
      body: Container(
        padding: const EdgeInsets.only(
          left: 20,
          right: 20,
          top: 10,
        ),
        child: Column(
          children: [
            TextField(
              controller: _subNameController,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                label: Text("名称"),
              ),
            ),
            const SizedBox(height: 20),
            originInfo.configBuild(onChange: _updateConfig, value: _config) ??
                const SizedBox(),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,    // 横向把子组件拉伸到撑满
          children: [
            OutlinedButton(
              onPressed: () async {
                // 校验配置
                if (!await _saveHandler()) return;

                final cancel = BotToast.showLoading();
                try {
                  await originInfo.getList();
                  BotToast.showText(text: '连接成功');
                } on OriginException catch (e) {
                  BotToast.showText(text: e.message);
                } catch (e) {
                  BotToast.showText(text: '连接失败，请稍后重试');
                } finally {
                  cancel();
                }
              },
              child: const Text("测试连接"),
            ),
            const SizedBox(height: 10),
            FilledButton(
              onPressed: () async {
                // 校验配置
                if (!await _saveHandler()) return;
                if (context.mounted) {
                  final store = Provider.of<MusicOrderOriginSettingModel>(
                    context,
                    listen: false,
                  );
                  if (widget.value == null) {
                    store.add(widget.name, _subNameController.text, _config);
                  } else {
                    store.update(
                        widget.value!.id, _subNameController.text, _config);
                  }
                  Navigator.of(context).pop();
                }
              },
              child: widget.value == null ? const Text("保 存") : const Text("更 新"),
            ),
          ]
        )
      ),
    );
  }
}
