import 'package:bbmusic/components/dialog/confirm_dialog.dart';
import 'package:bbmusic/modules/setting/local_data.dart';
import 'package:bbmusic/modules/setting/music_order_origin/list_view.dart';
import 'package:bbmusic/modules/setting/theme/model.dart';
import 'package:bbmusic/modules/setting/theme/view.dart';
import 'package:bbmusic/utils/update_version.dart';
import 'package:bbmusic/utils/logs.dart';
import 'package:bot_toast/bot_toast.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

final LocalDataManage localDataManage = LocalDataManage();

class SettingView extends StatelessWidget {
  const SettingView({super.key});

  @override
  Widget build(BuildContext context) {

    final navigator = Navigator.of(context);
    var colorScheme = Theme.of(context).colorScheme;
    // 泛型一:指查找哪个 model 状态对象
    // 泛型二:指监听的 model 中字段的类型,这里监听 themeMode,类型就是 ThemeMode
    // 编译器通常能自行推断,可以简写位:context.select((ThemeModel m) => m.themeMode)
    // select() 同样会登记依赖,一般在复杂页面组件时才用这种做法
    // 避免 watch 直接监听整个 model,因为无关字段更新而重建整个组件
    var themeMode = context.select<ThemeModel, ThemeMode>((model) => model.themeMode);
    final pageTransition = context.select((ThemeModel model) => model.pageTransition);

    return Scaffold(
      appBar: AppBar(
        title: const Text('设置'),
      ),
      body: Column(
        children: [
          ListTile(
            title: const Text('云端歌单设置'),
            leading: const Icon(Icons.trip_origin_outlined),
            iconColor: colorScheme.primary,
            minTileHeight: 60,
            onTap: () {
              navigator.push(
                MaterialPageRoute(
                  builder: (context) {
                    return const MusicOrderOriginSetting();
                  },
                ),
              );
            },
          ),
          const SizedBox(
            height: 10,
          ),
          ListTile(
            minTileHeight: 30,
            title: Text(
              "其他配置",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          ListTile(
            title: const Text("数据导入"),
            leading: const Icon(Icons.upload),
            iconColor: colorScheme.primary,
            onTap: () {
              localDataManage.import(context);
            },
          ),
          ListTile(
            title: const Text("数据导出"),
            leading: const Icon(Icons.download),
            iconColor: colorScheme.primary,
            onTap: () {
              localDataManage.export(context);
            },
          ),
          ListTile(
            title: const Text("外观模式"),
            // 设置子标题,并监听修改
            subtitle: Text(
              themeModeLabel(themeMode),
              // style: TextStyle(color: colorScheme.outline),
            ),
            leading: const Icon(Icons.brightness_4),
            iconColor: colorScheme.primary,
            onTap: () async {
              // 弹窗选择:跟随系统,亮色模式,暗黑模式
              final themeModel = context.read<ThemeModel>();
              final mode = await showThemeModeDialog(context, themeModel.themeMode);

              // 不为空说明用户有选择,那么就要更新 ThemeModel
              if (mode != null ) {
                themeModel.setThemeMode(mode);
              }
            }
          ),
          ListTile(
            title: const Text("页面切换效果"),
            subtitle: Text(pageTransition.label),
            leading: const Icon(Icons.animation),
            iconColor: colorScheme.primary,
            onTap: () async {
              final themeModel = context.read<ThemeModel>();
              final type = await showPageTransitionDialog(context, themeModel.pageTransition);
              // 不为空说明用户有选择
              if (type != null) {
                themeModel.setPageTransition(type);
              }
            },
          ),
          ListTile(
            title: const Text("设置主题"),
            leading: const Icon(Icons.palette),
            iconColor: colorScheme.primary,
            onTap: () {
              navigator.push(MaterialPageRoute(builder: (context) => const ThemeSettingView()));
            }
          ),
          // ListTile(
          //   title: const Text("清理缓存"),
          //   leading: const Icon(Icons.cleaning_services),
          //   onTap: () {},
          // ),
          ListTile(
            title: const Text("帮助"),
            leading: const Icon(Icons.help),
            iconColor: colorScheme.primary,
            onTap: () {
              launchUrl(
                Uri.parse("https://juejin.cn/post/7431454931264274469"),
              );
            },
          ),
          ListTile(
            title: const Text("关于哔哔音乐"),
            leading: const Icon(Icons.info),
            iconColor: colorScheme.primary,
            onTap: () {
              launchUrl(
                Uri.parse("https://juejin.cn/post/7414129923633905675"),
              );
            },
          ),
          const CheckUpdateTile(),
          const ClearCacheTile(),
          ListTile(
            title: const Text("清除所有数据"),
            leading: const Icon(Icons.delete_forever),
            iconColor: colorScheme.error,
            onTap: () {
              localDataManage.clearAll(context);
            },
          ),
        ],
      ),
    );
  }
}

// 检查更新：副标题显示当前版本；点击后不论结果都给出提示，失败时显示原因
class CheckUpdateTile extends StatefulWidget {
  const CheckUpdateTile({super.key});

  @override
  State<CheckUpdateTile> createState() => _CheckUpdateTileState();
}

class _CheckUpdateTileState extends State<CheckUpdateTile> {
  // 只创建一次，避免每次重建都重新读取
  late final Future<PackageInfo> _packageInfo = PackageInfo.fromPlatform();

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: const Text("检查更新"),
      subtitle: FutureBuilder(
        future: _packageInfo,
        builder: (context, snapshot) => Text(
          snapshot.hasData ? '当前版本 ${snapshot.data!.version}' : '',
        ),
      ),
      leading: const Icon(Icons.system_update),
      iconColor: Theme.of(context).colorScheme.primary,
      onTap: () => updateAppVersion(manual: true),
    );
  }
}

// 清理缓存：右侧显示缓存占用的空间，清理后重新统计
class ClearCacheTile extends StatefulWidget {
  const ClearCacheTile({super.key});

  @override
  State<ClearCacheTile> createState() => _ClearCacheTileState();
}

class _ClearCacheTileState extends State<ClearCacheTile> {
  // 统计目录要读磁盘，是异步的，用 FutureBuilder 显示结果
  late Future<int> _size = localDataManage.cacheSize();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return ListTile(
      title: const Text("清理缓存"),
      leading: const Icon(Icons.cleaning_services),
      iconColor: colorScheme.primary,
      trailing: FutureBuilder<int>(
        future: _size,
        builder: (context, snapshot) {
          return Text(
            snapshot.hasData ? formatSize(snapshot.data!) : "",
            style: TextStyle(color: colorScheme.onSurfaceVariant),
          );
        },
      ),
      onTap: () async {
        final confirmed = await showConfirmDialog(context, title: "清理缓存", content: "已缓存的歌曲和封面需要重新下载，确定清理吗？", confirmText: "清理");
        if (!confirmed) {
          return;
        }

        try {
          await localDataManage.clearCache();
          BotToast.showText(text: '缓存已清理');
        } catch (e) {
          logs.e("缓存清理失败", error: e);
          BotToast.showText(text: "部分缓存正在使用，未能完全清理");
        }
        // 正在播放的歌曲可能删不掉，所以重新统计，而不是直接显示 0
        if (mounted) {
          setState(() {
            _size = localDataManage.cacheSize();
          });
        }
      },
    );
  }
}

// 字节数转成 KB / MB / GB
String formatSize(int bytes) {
  const units = ["B", "KB", "MB", "GB"];
  var size = bytes.toDouble();
  var i = 0;
  while (size >= 1024 && i < units.length - 1) {
    size /= 1024;
    i++;
  }
  return i == 0 ? "$bytes B" : "${size.toStringAsFixed(1)} ${units[i]}";
}
