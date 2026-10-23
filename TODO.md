# 待办清单

> 完成一项就打勾，并注明所在的提交，方便整理 CHANGELOG。

## 已完成

### 🐛 BUG 修复

- [x] 搜索：加载完成后状态仍为「加载中」，列表底部始终显示「加载中」（5b3e021）
- [x] 搜索：换关键词搜索时页码未重置，新结果从之前的页码开始（5b3e021）
- [x] 搜索：滚动到底部时重复请求同一页（5b3e021）
- [x] 搜索：请求失败后加载状态不恢复，页面关闭后请求返回仍调用 `setState`（9347480）
- [x] 搜索：`User-Agent` 请求头拼写错误，被 B 站风控拦截，搜索无结果（c2a74d9）
- [x] 播放：Cookie 末尾多余的分号导致获取播放地址返回 412，启动和播放时报错（bc9f137）
- [x] 广场：部分封面地址返回空文件，debug 模式下调试器暂停，看起来像应用卡死（5b3e021）
- [x] 主题：切换主题时重复初始化播放器，正在播放的歌曲中断，播放监听重复注册（8ebe77d）
- [x] 主题：切换主题后返回首页，播放控件闪烁一下旧颜色（8ebe77d）
- [x] 主题：深色模式下提示框的文字和背景都看不清（464d7c1）
- [x] 我的歌单：歌单名称为空时，「我的歌单」页面渲染崩溃（464d7c1）
- [x] 我的歌单：修改不存在的歌单时数组越界（本地、GitHub）（464d7c1）
- [x] 我的歌单：GitHub 源首次使用时，歌单文件已创建成功却仍提示失败（464d7c1）
- [x] 我的歌单：GitHub 仓库地址格式不正确时崩溃（464d7c1）
- [x] 我的歌单：GitHub 配置页输入后立即保存，最后的输入会丢失（464d7c1）
- [x] 我的歌单：歌单源未配置时，「请先完善配置」的提示没有显示（464d7c1）
- [x] 我的歌单：`id2OriginInfo` 找不到时抛出异常，而不是返回 null（464d7c1）
- [x] 我的歌单：删除歌单、移除歌曲失败时没有任何处理（0286c24）
- [x] 我的歌单：移除歌曲后页面已关闭时仍调用 `setState`（0286c24）
- [x] 我的歌单：首次加载时刷新图标不旋转、点击会打断加载（0286c24）
- [x] 歌曲列表：正在播放的图标与迷你播放器的按钮含义相反（0286c24）
- [x] 添加到歌单：歌曲已在歌单中仍可再次添加，导致歌曲被移到末尾、GitHub 源多一次提交（未提交）
- [x] 我的歌单：GitHub 网络不通时一直转圈（请求增加超时）（未提交）
- [x] 我的歌单：GitHub 源提交信息写反（修改、删除），歌单 ID 插值缺少花括号导致输出对象描述（未提交）

### ✨ 新功能

- [x] 主题设置：预设颜色、HSV 自定义颜色（实时预览）（8ebe77d）
- [x] 外观模式：跟随系统 / 亮色 / 暗黑（8ebe77d）
- [x] 主题色与外观模式持久化（8ebe77d）
- [x] 我的歌单：远程歌单源支持手动刷新（464d7c1）
- [x] 我的歌单：歌单源未配置时提供「去配置」入口（464d7c1）
- [x] 我的歌单：删除歌单、移除歌曲前弹出确认（0286c24）

### 💄 体验与 UI 优化

- [x] 搜索：结果不足一屏时自动加载下一页（5b3e021）
- [x] 搜索：识别风控响应并给出明确提示（c2a74d9）
- [x] 搜索：点击结果时显示加载状态，防止重复点击（c2a74d9）
- [x] 搜索：搜索历史可滚动，紧贴搜索框（c2a74d9）
- [x] 请求失败的提示只显示状态码，不再输出整段异常（bc9f137）
- [x] 搜索、歌单详情、播放列表的底部菜单补充图标（bc9f137）
- [x] 多处写死的颜色改为使用 `colorScheme`，适配深色模式（8ebe77d）
- [x] 提示框改用反色（`inverseSurface`）（464d7c1）
- [x] 我的歌单：歌单封面占位符取名称中的第一个文字，没有则显示 `#`（464d7c1）
- [x] 我的歌单：歌单名称非空校验（464d7c1）
- [x] 我的歌单：GitHub 请求失败时显示具体原因（Token 无效、仓库不存在、网络失败等）（464d7c1）
- [x] 我的歌单：保存歌单源配置前校验，提示具体原因；输入框增加示例（464d7c1）
- [x] 我的歌单：没有歌单时显示空状态提示（464d7c1）
- [x] 我的歌单：刷新时保留旧数据，不闪烁；刷新中图标旋转（464d7c1、0286c24）
- [x] 我的歌单：本地源标题不再重复显示「本地」（464d7c1）
- [x] 我的歌单：歌单源改为懒加载，启动时不再请求 GitHub，首页不再弹出莫名的错误（0286c24）
- [x] 歌曲列表：正在播放时显示音频波形图标，暂停时显示播放图标（0286c24）
- [x] 添加到歌单：已包含该歌曲的歌单标为「已添加」并禁用（未提交）
- [x] 底部菜单：「添加到歌单」使用深橙色爱心，删除歌单、从歌单中移除使用错误色；歌单菜单补充图标（0286c24、未提交）

### ⚡ 性能优化

- [x] 广场：封面使用 B 站 CDN 缩略图（约 2.3MB → 2.6KB）（5b3e021）
- [x] 我的歌单：标题栏用 `select` 只在名称变化时重建（464d7c1）

### 🔧 代码优化

- [x] 根组件抽成 `App`，`ThemeData` 在 build 中生成，支持热重载（8ebe77d）
- [x] 初始化逻辑从 `MaterialApp.builder` 移到 Provider 的 `create`（8ebe77d）
- [x] 主题与预览共用 `buildColorScheme`（8ebe77d）
- [x] 搜索请求改为 async/await + try/catch/finally（9347480）
- [x] 歌单源统一异常类型 `OriginException`，数据层不再弹窗（464d7c1、0286c24）
- [x] 歌单源接口新增 `checkConfig()`、`isRemote`（464d7c1）
- [x] 歌单源标题栏抽成独立组件 `_OriginHeader`（464d7c1）
- [x] 新增通用确认弹窗 `showConfirmDialog`（0286c24）
- [x] 去掉排查问题时临时加的 `themeAnimationStyle: AnimationStyle.noAnimation`（0286c24）
- [x] 编辑歌单页释放 `TextEditingController`，去掉 `initState` 中多余的 `setState`（未提交）
- [x] GitHub 配置页去掉无用的 `_timer` 字段和 `dart:async` 导入；删除未使用的全局 Dio 实例（未提交）

## 我的歌单

- [ ] GitHub Token 明文存储，并会被「数据导出」写入文件（可考虑 `flutter_secure_storage`）
- [ ] 歌单源「测试连接」：接口新增 `testConnection()`，配置页保存前可测试

## 遗留问题

- [ ] **bug**：广场设置页在回调中使用 `Provider.of(context)` 未加 `listen: false`，增删广场源会报错（`open_music_order/config_view.dart`）
- [ ] 两种「歌单源」同名易混淆：改名为「广场订阅地址」「歌单存储位置」
- [ ] 首页版本号的 `FutureBuilder` 在 build 中创建 Future（`home.dart`）
- [ ] 搜索结果封面使用 `thumbUrl` 缩略图并加 `errorWidget`（`search.dart`）
- [ ] `BiliSearchItem.fromJson` 拆分为解析搜索结果、解析视频详情两个工厂方法（`bili/types.dart`）
- [ ] Dio 统一封装：超时、B 站业务错误码与风控处理，清理重复和未使用的 Dio 实例
- [ ] 旧版 `primaryColor`、`secondaryHeaderColor` 迁移到 `colorScheme`（歌曲列表项已完成，剩播放器等）
- [ ] GitHub 源支持代理（Dart 不走系统代理，国内直连 GitHub API 常常握手失败）
- [ ] 歌单源加载失败时在源下方显示错误，而不是弹出提示（注意未监听的 Future 失败问题）
- [ ] 窗口变高时搜索结果自动补齐（`ScrollMetricsNotification`，可选）

## 播放器

- [ ] 学习 just_audio 的使用
- [ ] `BBMusicSource` 将整首歌缓存在内存中，并以 300ms 轮询等待数据
- [ ] 音频缓存没有大小上限（有效期 100 年）
- [ ] `BBPlayer._updateLocalStorage` 防抖时间写成了微秒
- [ ] `PlayerModel.init` 的 `playerHandler` 与 `playerService` 是同一个对象，重复传入

## 下载

- [ ] 搜索页单曲菜单的「下载」为空函数
- [ ] 下载文件实际为 m4a，却命名为 `.mp3`
- [ ] 下载管理页未完成，首页入口被注释
- [ ] Android 存储权限：`MANAGE_EXTERNAL_STORAGE` 权限过大

## 页面切换动画

- [ ] 学习并尝试自定义 `PageTransitionsBuilder`

## 代码质量

- [ ] 单元测试：WBI 签名、`BiliId`、`clearHtmlTags`、`isUpdateVersion`
- [ ] 清理 `flutter analyze` 的警告

## 发布准备

- [ ] 版本号与更新日志（CHANGELOG）
- [ ] 检查更新的地址改为自己的仓库（`update_version.dart` 目前指向 `bb-music/flutter-app`）
- [ ] `isUpdateVersion` 在两个版本号段数不同时会数组越界
- [ ] 身份信息：Windows `CompanyName` 为 `com.example`，Android 遗留的 `MainActivity.kt`
- [ ] Android 构建：升级 Gradle / AGP / Kotlin，修复 debug 签名配置
- [ ] Android 通知：增加 `POST_NOTIFICATIONS` 权限并在运行时申请
- [ ] 数据导入导出：导出写文件未 `await`；导入会重复添加云端歌单源
- [ ] 推送本地提交到 GitHub
