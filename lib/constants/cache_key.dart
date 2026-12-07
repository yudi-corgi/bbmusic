class CacheKey {

  /// 主题种子色
  static String themeSeedColor = 'theme_seed_color';

  /// 深浅模式
  static String themeMode = 'theme_mode';

  /// 页面切换效果
  static String pageTransition = 'page_transition';

  /// 歌单广场
  static String openMusicOrderUrls = 'open_music_order_urls';

  /// 云歌单配置信息
  static String cloudMusicOrderSetting = 'cloud_music_order_setting';

  /// 本地歌单列表
  static String localMusicOrderList = 'local_music_order_list';

  /// 搜索历史
  static String searchHistory = 'search_history';

  /// 当前播放的歌曲
  static String playerCurrent = 'player_current';

  /// 播放列表
  static String playerList = 'player_list';

  /// 播放历史（已停用，启动时清理）
  static String playerHistoryList = 'player_history_list';

  /// 随机播放列表（歌曲 ID 的顺序）
  static String playerShuffleList = 'player_shuffle_list';

  /// 播放模式
  static String playerMode = 'player_mode';

  /// 播放进度
  static String playerPosition = 'player_position';

  /// 播放速度
  static String playerSpeed = 'player_speed';

  /// 未完成的下载任务
  static String downloadTasks = 'download_tasks';

  /// 同时下载数
  static String downloadParallelCount = 'download_parallel_count';

  /// 桌面端的默认保存目录（没有时每次询问）
  static String downloadSaveDir = 'download_save_dir';

  /// 是否已同步数据库
  static String isSyncDB = 'is_sync_db';
}
