import 'package:flutter/material.dart';
import 'package:bbmusic/origin_sdk/origin_types.dart';

abstract class UserMusicOrderOrigin {
  String get name => '';
  String get cname => '';
  IconData? get icon => null;
  /// 是否为远程歌单源：远程源需要网络请求，会显示加载状态和刷新按钮
  bool get isRemote;

  /// 初始化歌单源的配置信息
  Widget? configBuild({
    Map<String, dynamic>? value,
    required Function(Map<String, dynamic>) onChange,
  });

  /// 能否使用此歌单源
  bool canUse();

  /// 初始化所需配置
  Future<void> initConfig(Map<String, dynamic> config);

  /// 获取歌单列表
  Future<List<MusicOrderItem>> getList();

  /// 创建歌单
  Future<void> create(MusicOrderItem item);

  /// 更新歌单
  Future<void> update(MusicOrderItem item);

  /// 删除歌单
  Future<void> delete(MusicOrderItem item);

  /// 歌单详情
  Future<MusicOrderItem> getDetail(String id);

  /// 添加歌曲
  /// id: 歌单id
  Future<void> appendMusic(String int, List<MusicItem> musics);

  /// 更新歌曲
  /// id: 歌单id
  Future<void> updateMusic(String id, List<MusicItem> musics);

  /// 移除歌曲
  /// id: 歌单id
  Future<void> deleteMusic(String id, List<MusicItem> musics);

  /// 整体替换歌单内的歌曲（用于排序、批量移除）
  /// id: 歌单id；musics: 新的完整歌曲列表，列表顺序就是显示顺序
  Future<void> replaceMusics(String id, List<MusicItem> musics);

  /// 检查配置是否有效：有效返回 null，无效返回可以展示给用户的错误信息
  String? checkConfig();

}

// 歌单源异常
class OriginException implements Exception {

  final String message;
  const OriginException(this.message);

  @override
  String toString() => message;

}