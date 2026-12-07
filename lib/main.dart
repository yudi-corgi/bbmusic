import 'dart:async';
import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:bbmusic/modules/download/model.dart';
import 'package:bbmusic/modules/open_music_order/model.dart';
import 'package:bbmusic/modules/setting/music_order_origin/model.dart';
import 'package:bbmusic/modules/setting/setting.dart';
import 'package:bbmusic/modules/setting/theme/model.dart';
import 'package:bbmusic/utils/page_transitions.dart';
import 'package:bbmusic/utils/update_version.dart';
import 'package:bbmusic/utils/window_manage.dart';
import 'package:bot_toast/bot_toast.dart';
import 'package:flutter/material.dart';
import 'package:bbmusic/modules/home/home.dart';
import 'package:bbmusic/modules/player/model.dart';
import 'package:bbmusic/modules/player/service.dart';
import 'package:just_audio_media_kit/just_audio_media_kit.dart';
import 'package:provider/provider.dart';
import 'package:bbmusic/modules/data_sync/data_sync.dart';

// toast 初始化
final botToastBuilder = BotToastInit();
// 主题
const primaryColor = Color.fromRGBO(103, 58, 183, 1);

final _playerHandler = AudioPlayerHandler();

void main() async {
  if (Platform.isLinux || Platform.isWindows || Platform.isMacOS) {
    await initWindowManage();
  }
  WidgetsFlutterBinding.ensureInitialized();
  await autoSyncLocalDataToDatabase();

  // Windows 音量合成器里显示的名称
  JustAudioMediaKit.title = '哔哔音乐';
  JustAudioMediaKit.ensureInitialized(
    iOS: false,
    android: false,
    windows: true,
    linux: true,
    macOS: false,
  );
  // init 返回的就是 builder 创建的 handler，也就是 _playerHandler 本身
  await AudioService.init(
    builder: () => _playerHandler,
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.bbmusic.channel.audio',
      androidNotificationChannelName: 'Audio playback',
      androidNotificationOngoing: true,
    ),
  );

  // 先获取主题色
  final themeModel = ThemeModel();
  await themeModel.load();

  runApp(App(themeModel: themeModel));

  // 删除缓存目录里没有记录的文件，在后台进行，不影响启动
  unawaited(localDataManage.cleanOrphanCache());

  // 延迟一秒检查版本号
  Timer(const Duration(seconds: 1), () {
    updateAppVersion();
  });
}

class App extends StatelessWidget {

  final ThemeModel themeModel;

  const App({super.key, required this.themeModel});

  @override
  Widget build(BuildContext context) {
    
    return MultiProvider(
      providers: [
        // 由于父层已传递,这里直接赋值即可,无需构造
        ChangeNotifierProvider.value(value: themeModel),
        ChangeNotifierProvider(
          lazy: false,
          // 直接初始化播放器
          create: (context) => PlayerModel()..init(playerHandler: _playerHandler)),
        ChangeNotifierProvider(create: (context) => OpenMusicOrderModel()),
        ChangeNotifierProvider(
          lazy: false, 
          // 直接初始化歌单源与歌单
          create: (context) => MusicOrderOriginSettingModel()..init()), 
        ChangeNotifierProvider(
          lazy: false, 
          create: (context) => DownloadModel()..init()),
      ],
      child: Consumer<ThemeModel> (
        builder: (context, themeModel, _) {
          return MaterialApp(
            title: '哔哔音乐',
            theme: _buildTheme(themeModel.seedColor, Brightness.light, themeModel.pageTransition),
            darkTheme: _buildTheme(themeModel.seedColor, Brightness.dark, themeModel.pageTransition),
            themeMode: themeModel.themeMode,
            home: const HomeView(),
            navigatorObservers: [BotToastNavigatorObserver()],
            builder: (context, child) {

              final colorScheme = Theme.of(context).colorScheme;
              // 提示框持续时间
              BotToast.defaultOption.text.duration = const Duration(seconds: 5);
              // 提示框位置，(-1, 1)，0 表示垂直居中，1 则是屏幕底端
              BotToast.defaultOption.text.align = const Alignment(0, 0.7);
              BotToast.defaultOption.text.contentColor = colorScheme.inverseSurface;
              BotToast.defaultOption.text.textStyle = TextStyle(
                fontSize: 12,
                color: colorScheme.onInverseSurface,
              );
              
              // 垫在所有页面下面的底色，和页面背景同色：页面切换动画中，
              // 页面转开后露出来的是它，而不是黑色的窗口底色，看起来就像背景不动、只有内容在转
              return botToastBuilder(
                context,
                ColoredBox(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  child: child,
                ),
              );
            },
          );
        },
      )
    );
  }
}

// 构建主题
ThemeData _buildTheme(Color seedColor, Brightness brightness, PageTransitionType pageTransition) {

  final colorScheme = buildColorScheme(seedColor, brightness,);

  return ThemeData(
    useMaterial3: true,
    colorScheme: colorScheme,
    primaryColor: colorScheme.primary,
    pageTransitionsTheme: _buildPageTransitionsTheme(pageTransition),
  );
}

// 页面切换效果：系统默认时各平台用各自的效果；选了某个效果时，所有平台都用它
PageTransitionsTheme _buildPageTransitionsTheme(PageTransitionType type) {
  final builder = type.builder;
  if (builder == null) {
    return const PageTransitionsTheme(
      builders: {
        // 页面简单,不需要截图来进行动画播放
        // 避免主题色切换因为截图效果导致返回首页后会闪烁一下旧主题
        // TargetPlatform.windows: ZoomPageTransitionsBuilder(allowSnapshotting: false),
        // 页面复杂时,可以通过切换为 IOS 的右侧平移滑入的效果,这种不需要截图,就不会有上述问题
        TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),

        // 下述平台之所以重复写,是因为 builders 不会只是替换修改的平台
        // 而是直接将传递的 builders 直接替换原有的映射表(page_transactions_theme.dart#_defaultBuilders)
        // 而没有传递的平台,默认都会变成 ZoomPageTransitionsBuilder
        TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.linux: ZoomPageTransitionsBuilder(allowSnapshotting: false),
      },
    );
  }
  // 每个平台都对应同一个 builder
  return PageTransitionsTheme(
    builders: {for (final platform in TargetPlatform.values) platform: builder},
  );
}

ColorScheme buildColorScheme(Color seedColor, Brightness brightness) {
  return ColorScheme.fromSeed(
    seedColor: seedColor, 
    brightness: brightness, 
    dynamicSchemeVariant: DynamicSchemeVariant.fidelity
  );
}