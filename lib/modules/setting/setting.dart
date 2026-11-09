import 'package:bbmusic/components/dialog/confirm_dialog.dart';
import 'package:bbmusic/modules/player/source.dart';
import 'package:bbmusic/modules/setting/local_data.dart';
import 'package:bbmusic/modules/setting/music_order_origin/list_view.dart';
import 'package:bbmusic/modules/setting/theme/model.dart';
import 'package:bbmusic/modules/setting/theme/view.dart';
import 'package:bbmusic/utils/logs.dart';
import 'package:bot_toast/bot_toast.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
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

    return Scaffold(
      appBar: AppBar(
        title: const Text('设置'),
      ),
      body: Column(
        children: [
          ListTile(
            title: const Text('歌单存储设置'),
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
          ListTile(
            title: const Text("清理缓存"),
            leading: const Icon(Icons.cleaning_services),
            iconColor: colorScheme.primary,
            onTap: () async {

              final confirmed = await showConfirmDialog(context, title: "清理缓存", content: "已缓存的歌曲和封面需要重新下载，确定清理吗？", confirmText: "清理");
              if (!confirmed) {
                return;
              }

              try {
                PaintingBinding.instance.imageCache.clear(); // 清理图片（解码后 Dart 内存）
                await DefaultCacheManager().emptyCache();    // 清理图片（解码前磁盘缓存，CachedNetworkImage）
                await audioCacheManage.emptyCache();         // 清理音频
                
                BotToast.showText(text: '缓存已清理');
              } catch (e) {
                logs.e("缓存清理失败", error: e);
                BotToast.showText(text: "部分缓存正在使用，未能完全清理");
              }
            },
          ),
        ],
      ),
    );
  }
}
