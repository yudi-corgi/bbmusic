import 'dart:math';

import 'package:bbmusic/utils/http.dart';
import 'package:bot_toast/bot_toast.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

// 检查更新版本
updateAppVersion() async {
  final dio = createDio();
  try {
    final resp = await dio.get(
      "https://api.github.com/repos/bb-music/flutter-app/releases/latest",
      options: Options(headers: {
        'Accept': 'application/vnd.github+json',
        'X-GitHub-Api-Version': '2022-11-28'
      }),
    );
    String latestVersion = resp.data['tag_name'];
    latestVersion = latestVersion.replaceFirst('v', '');
    PackageInfo packageInfo = await PackageInfo.fromPlatform();
    String currentVersion = packageInfo.version;
    // 版本号对比
    if (isUpdateVersion(latestVersion, currentVersion)) {
      BotToast.showCustomLoading(
        toastBuilder: (cancelFunc) {
          return AlertDialog(
            title: const Text('发现新版本，是否更新？'),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
            actions: [
              TextButton(
                onPressed: () {
                  cancelFunc();
                },
                child: const Text("取消"),
              ),
              TextButton(
                onPressed: () {
                  cancelFunc();
                  // 打开网址
                  launchUrl(
                    Uri.parse(
                      "https://github.com/bb-music/flutter-app/releases/latest",
                    ),
                  );
                },
                child: const Text("确定"),
              )
            ],
          );
        },
      );
    }
  } catch (e) {
    if (e is DioException) {
      print(e.message);
    }
  }
}

// 比较版本号：newVersion 比 old 新时返回 true。
// 按「.」分段，逐段按数字比较；段数不同时，缺少的段当作 0（1.5 等于 1.5.0）；
// 某一段不是数字（比如 1.6.0-beta 的最后一段）时也当作 0，不抛异常
bool isUpdateVersion(String newVersion, String old) {
  if (newVersion.isEmpty || old.isEmpty) {
    return false;
  }
  final newList = newVersion.split('.');
  final oldList = old.split('.');
  // 第 i 段的数字：超出段数或者不是数字时为 0
  int segment(List<String> list, int i) =>
      i < list.length ? int.tryParse(list[i]) ?? 0 : 0;
  // 按段数多的那个循环，段数少的一方缺少的段当作 0
  final length = max(newList.length, oldList.length);
  for (var i = 0; i < length; i++) {
    final newSegment = segment(newList, i);
    final oldSegment = segment(oldList, i);
    if (newSegment != oldSegment) {
      return newSegment > oldSegment;
    }
  }
  return false;
}
