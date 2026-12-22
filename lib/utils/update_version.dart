import 'dart:math';

import 'package:bbmusic/utils/http.dart';
import 'package:bbmusic/utils/logs.dart';
import 'package:bot_toast/bot_toast.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

const _latestReleaseUrl = "https://github.com/yudi-corgi/bbmusic/releases/latest";

// 检查更新。
// 启动时自动检查（manual 为 false）：只在有新版本时弹窗，失败只记日志；
// 设置页手动检查（manual 为 true）：已是最新、检查失败也给出提示，失败时显示原因
Future<void> updateAppVersion({bool manual = false}) async {
  final dio = createDio();
  final cancelLoading = manual ? BotToast.showLoading() : null;
  try {
    // 这个网页会跳转到最新正式版的页面 .../releases/tag/v1.6.1，从跳转后的地址里取版本号。
    // 不用 api.github.com：未登录时每个 IP 每小时只能请求 60 次，开 VPN 或在公司网络下多人共用 IP，很容易超限
    final resp = await dio.head(_latestReleaseUrl);
    final segments = resp.realUri.pathSegments;
    if (!segments.contains('tag')) throw Exception('没有找到已发布的版本');
    final latestVersion = segments.last.replaceFirst('v', '');
    PackageInfo packageInfo = await PackageInfo.fromPlatform();
    String currentVersion = packageInfo.version;
    cancelLoading?.call();
    // 版本号对比
    if (isUpdateVersion(latestVersion, currentVersion)) {
      _showUpdateDialog(latestVersion, currentVersion);
    } else if (manual) {
      BotToast.showText(text: '已是最新版本（$currentVersion）');
    }
  } catch (e) {
    cancelLoading?.call();
    logs.e('检查更新失败', error: e);
    if (manual) _showFailDialog(_failReason(e));
  }
}

void _showUpdateDialog(String latestVersion, String currentVersion) {
  BotToast.showCustomLoading(
    toastBuilder: (cancelFunc) {
      return AlertDialog(
        title: const Text('发现新版本，是否更新？'),
        content: Text('最新版本 $latestVersion，当前版本 $currentVersion'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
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
                Uri.parse(_latestReleaseUrl),
              );
            },
            child: const Text("确定"),
          )
        ],
      );
    },
  );
}

void _showFailDialog(String reason) {
  BotToast.showCustomLoading(
    toastBuilder: (cancelFunc) {
      return AlertDialog(
        title: const Text('检查更新失败'),
        content: Text(reason),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
        actions: [
          TextButton(
            onPressed: () {
              cancelFunc();
            },
            child: const Text("确定"),
          ),
        ],
      );
    },
  );
}

// 失败原因：GitHub 返回了错误时显示状态码，连不上时显示网络错误的类型和详情
String _failReason(Object e) {
  if (e is DioException) {
    final response = e.response;
    if (response != null) {
      return 'GitHub 返回 HTTP ${response.statusCode}';
    }
    final detail = e.error ?? e.message ?? '';
    return switch (e.type) {
      DioExceptionType.connectionTimeout => '连接 GitHub 超时：$detail',
      DioExceptionType.receiveTimeout => '等待 GitHub 响应超时：$detail',
      DioExceptionType.connectionError => '无法连接 GitHub：$detail',
      _ => '${e.type.name}：$detail',
    };
  }
  return e.toString();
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
