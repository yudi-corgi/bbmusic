import 'package:bbmusic/modules/download/list_view.dart';
import 'package:bbmusic/modules/open_music_order/list_view.dart';
import 'package:flutter/material.dart';
import 'package:bbmusic/modules/music_order/list.dart';
import 'package:bbmusic/modules/player/player.dart';
import 'package:bbmusic/modules/search/search.dart';
import 'package:bbmusic/modules/setting/setting.dart';
import 'package:package_info_plus/package_info_plus.dart';

class HomeView extends StatelessWidget {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("哔哔音乐 - 笑死版"),
        centerTitle: true,
      ),
      floatingActionButton: const PlayerView(),
      body: Container(
        padding: const EdgeInsets.only(bottom: 100),
        child: ListView(
          children: [
            _ItemCard(
              icon: Icons.search,
              title: '搜索',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (BuildContext context) {
                      return const SearchView();
                    },
                  ),
                );
              },
            ),
            _ItemCard(
              icon: Icons.diversity_2,
              title: '广场',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const OpenMusicOrderListView()
                  ),
                );
              },
            ),
            _ItemCard(
              icon: Icons.person_4_outlined,
              title: '我的歌单',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (BuildContext context) {
                      return const UserMusicOrderView();
                    },
                  ),
                );
              },
            ),
            _ItemCard(
              icon: Icons.download,
              title: '下载管理',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (BuildContext context) {
                      return const DownloadListView();
                    },
                  ),
                );
              },
            ),
            _ItemCard(
              icon: Icons.settings,
              title: '设置',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (BuildContext context) {
                      return const SettingView();
                    },
                  ),
                );
              },
            ),
            const _AppVersion(),
          ],
        ),
      ),
    );
  }
}

class _ItemCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Function? onTap;

  const _ItemCard({
    this.onTap,
    required this.title,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(left: 30, right: 30, top: 20),
      child: InkWell(
        onTap: () {
          if (onTap != null) {
            onTap!();
          }
        },
        borderRadius: BorderRadius.circular(12.0),
        child: Container(
          width: MediaQuery.of(context).size.width - 30,
          padding:
              const EdgeInsets.only(top: 30, bottom: 30, left: 20, right: 20),
          child: Row(
            children: [
              Icon(
                icon, 
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: 15),
              Text(
                title,
                style: const TextStyle(fontSize: 20),
              )
            ],
          ),
        ),
      ),
    );
  }
}

class _AppVersion extends StatefulWidget {
  const _AppVersion({super.key});

  @override
  State<_AppVersion> createState() => _AppVersionState();
}

class _AppVersionState extends State<_AppVersion> {

  late final Future<PackageInfo> _packageInfo = PackageInfo.fromPlatform();

  @override
  Widget build(BuildContext context) {

    return SizedBox(
      height: 60,
      child: Center(
        child: FutureBuilder(
          future: _packageInfo, 
          builder: (context, snapshot) {
            final version = snapshot.data?.version;
            // 加载中或者读取失败：不显示，只占位
            if (version == null) return const SizedBox();
            return Text(
              "版本号: $version",
              style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
            );
          }
        )
      ),
    );
  }
}