# 待办清单

> 完成一项就打勾，并注明所在的提交，方便整理 CHANGELOG。

## 已完成

### 🔀 合并原作者 v1.5.2（9479850）

- [x] 合并原作者 `dev/1.5`（v1.5.2）：drift 数据库存储、启动时数据迁移、数据同步与导入导出重写、`bili_ticket` / `b_nut`、依赖与 Android 构建升级
- [x] 修复上游问题：本地歌单读取歌曲时误用数据库行 ID 作为歌曲 ID，导致歌曲无法播放、无法移除、「已添加」判断失效
- [x] 修复上游问题：默认订阅地址未写入数据库，添加新地址后默认地址消失，且默认地址无法删除
- [x] 合并后 Cookie 改为 `; ` 连接、末尾不带分号；`User-Agent` 拼写修正保留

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
- [x] 添加到歌单：歌曲已在歌单中仍可再次添加，导致歌曲被移到末尾、GitHub 源多一次提交（20562d6）
- [x] 我的歌单：GitHub 网络不通时一直转圈（请求增加超时）（20562d6）
- [x] 广场：订阅设置页在回调中使用 `Provider.of(context)` 未加 `listen: false`，增删订阅地址后广场不刷新（2b7528f）
- [x] 广场：首次新增订阅地址时报错，默认地址列表是 `const` 不可修改（2b7528f）
- [x] 广场：新增订阅地址后返回设置页，列表没有显示新地址（2b7528f）
- [x] 广场：再次新增订阅地址时，输入框残留上次的内容；输入控制器未释放（2b7528f）
- [x] 我的歌单：GitHub 源提交信息写反（修改、删除），歌单 ID 插值缺少花括号导致输出对象描述（20562d6）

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
- [x] 添加到歌单：已包含该歌曲的歌单标为「已添加」并禁用（20562d6）
- [x] 两种「歌单源」同名易混淆：界面文字改为「订阅地址」（广场）和「存储位置」（我的歌单）（2b7528f）
- [x] 「歌单存储」「存储位置」统一改称「云端歌单」，与代码里的 `cloud_music_order` 命名一致：设置入口、设置页标题、未配置提示、导出选项、清除数据的确认文案（a457025）
- [x] 广场订阅设置：输入地址校验、防止重复添加、删除前确认（2b7528f）
- [x] 底部菜单：「添加到歌单」使用深橙色爱心，删除歌单、从歌单中移除使用错误色；歌单菜单补充图标（0286c24、20562d6）

### ⚡ 性能优化

- [x] 广场：封面使用 B 站 CDN 缩略图（约 2.3MB → 2.6KB）（5b3e021）
- [x] 搜索：结果封面使用 B 站 CDN 缩略图，加载失败时显示占位（fb40f75）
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
- [x] 首页版本号抽成独立组件，Future 只创建一次；加载中不再显示变形的转圈，失败时不显示异常信息（fb40f75）
- [x] 去掉排查问题时临时加的 `themeAnimationStyle: AnimationStyle.noAnimation`（0286c24）
- [x] 编辑歌单页释放 `TextEditingController`，去掉 `initState` 中多余的 `setState`（20562d6）
- [x] GitHub 配置页去掉无用的 `_timer` 字段和 `dart:async` 导入；删除未使用的全局 Dio 实例（20562d6）

## 我的歌单

- [x] 导出文件里的 Token 不再是明文：导出时可选是否包含歌单存储位置（默认不包含）；包含时必须设置密码，整个文件用 PBKDF2 + AES-256-GCM 加密，导入时输入密码解密。数据库里的 Token 仍是明文，属于本机数据，不做处理（10c8458）
- [x] 云端歌单配置页增加「测试连接」：用当前填写的配置实际请求一次，显示成功或具体的失败原因；`originInfo` 从每次新建实例的 getter 改为只创建一次的 `late final`；提示框上移，避开底部的按钮和播放条（757d578）

## 合并 v1.5.2 后待处理

- [x] **测试合并结果**（已通过）：启动与数据迁移、搜索、播放（确认无 412）、我的歌单增删改、广场订阅、主题、清理缓存、导入导出
- [x] `AppDatabase()` 在多处各自创建实例，每次都新开连接：改为私有构造器 + `AppDatabase.instance` 静态单例（0ec85ca）
- [x] 本地歌单数据库版 `appendMusic` 不去重：已确认不会重复添加（界面上「已添加」的歌单无法点击）
- [x] 启动迁移成功后删除 SharedPreferences 中 5 个旧 key（已迁移过的老用户下次启动也会清理），`dataSyncDB` 改为事务执行（b186e14）
- [x] 设置页「清理缓存」原本只删除 `isSyncDB` 标记（旧数据删除后已等同空操作）：改为清理图片磁盘缓存、内存图片缓存与音频缓存，带确认和结果提示（0e9ad0e）
- [x] 数据库升级到版本 2：广场订阅地址 `url` 唯一索引、本地歌单歌曲 `(order_id, music_id)` 联合唯一索引；迁移时清理重复数据和旧版带入的「本地」存储位置；入库时过滤「本地」；导出成功后提示文件包含 Token（bb6adc7）
- [x] 新建本地歌单总是提示「歌单已存在」（原作者改写为数据库版时残留了旧代码，实际已插入成功）；歌单内歌曲重复时跳过而不是报错（992cdb9）

## 遗留问题

- [x] `BiliSearchItem.fromJson` 拆分为 `fromSearchJson`（搜索列表项）和 `fromDetailJson`（视频详情，含分 P）两个工厂方法；旧方法保留并标记 `@Deprecated`（d8e8606）
- [x] 搜索结果显示时长；`seconds2duration` 达到 1 小时显示为 `hh:mm:ss`，并更正写反的注释（a839f8d）
- [x] Dio 清理与统一超时：删除两个未使用的实例；新增 `createDio()`（连接 10 秒、接收间隔 15 秒），所有请求改用它；下载用的实例改为私有（1493729）
- [x] B 站拦截器用 `handler.reject` 代替 `throw`，请求失败时不再重复弹提示（7377ac9）；`getBNut`、`getBiliTicket` 的 User-Agent 与主请求统一（751b33a，尝试性改动）
- [x] 旧版 `primaryColor`、`hintColor`、`disabledColor`、`hoverColor`、`cardColor` 迁移到 `colorScheme`：播放器按钮、歌曲菜单标题、播放列表计数、存储位置标题栏、播放卡片背景（200f6c9）
- [x] 歌单存储位置加载失败时，在该位置下方显示具体原因，不再弹提示后显示「还没有歌单」；用标题栏的刷新按钮重试（1f9190a）
- [x] 窗口变高时搜索结果自动补齐（`ScrollMetricsNotification`）；搜索历史增加标题和清空按钮；搜索历史、搜索建议底部留出播放条的高度（45461e5）

## 批量操作与拖动排序（优先）

需求：

- [ ] 歌单内的歌曲、播放列表支持拖动排序
- [ ] 歌单内的歌曲支持多选后批量移除（本地歌单、云端歌单一致）
- [ ] 只读的歌曲列表（搜索结果的分 P 列表、广场歌单）支持多选后一并添加到歌单 / 播放列表，不用一首一首点

现状（可直接复用）：

- `collectToMusicOrder(context, List<MusicItem>)`、`deleteMusic(id, List<MusicItem>)`、`addPlayerList(List)`、`removePlayerList(List)` 的参数本来就是列表，多选只是把选中的子集传进去
- 缺的只有「调整顺序」：云端歌单的接口没有对应方法，播放列表也没有

方案（已确认）：

- 范围：只针对歌单里的歌曲；歌单本身不做批量删除和排序
- 歌单（本地、云端）：不在每首歌前面常驻复选框，而是做一个通用的「管理」页面。进入后可多选、拖动排序，改动只存在于页面的临时列表里；点保存才写入，退出则放弃（有未保存的改动时先确认）。只读列表（搜索结果的分 P 列表、广场歌单）复用同一个页面，只开放多选
- 播放列表：只加拖动排序，不加多选。不走管理页，直接在列表上拖动，松手立即生效并写库（纯本地数据，越快越好）
- 保存：整份歌曲列表覆盖写入，接口新增 `replaceMusics(orderId, musics)`，排序和批量移除都走它。云端歌单一次保存只产生一次提交，以最后一次保存为准（编辑期间别处对同一个歌单的改动会被覆盖）
- 顺序：不新增 sort 字段，用 SQLite 每行自带的 rowid。保存时在事务里删除再按新顺序插入（新行的 rowid 是全表最大值 + 1，插入顺序就是新顺序）；读取时必须显式 `ORDER BY rowid`
- 注意：现在的显示顺序是隐式的，靠全表扫描恰好按 rowid 返回。一旦查询带上 `WHERE order_id = ?`，SQLite 会走 `uk_local_music_list_order_music` 索引，结果变成按 `music_id` 排序（已用 EXPLAIN QUERY PLAN 确认，`getDetail` 就是这种写法，目前没有调用方）
- 已知限制：rowid 不是声明出来的列，SQLite 文档不保证执行 `VACUUM` 后 rowid 不变（应用里没有执行 VACUUM）。以后需要更稳妥时再升级为 sort 字段

步骤：

- [x] 1. 读取顺序显式化：`local.dart` 的 `_loadData` / `getDetail`、`local_data.dart` 的导出（歌单歌曲、播放列表）、`BBPlayer.reloadPlayerList` 都加上 `ORDER BY rowid`（0dc4c25）
- [x] 2. 接口新增 `replaceMusics`：本地实现（事务内删除 + 按顺序插入）、GitHub 实现（一次提交）（c5d782c，要等管理页接入后才能在界面上验证）
- [x] 3. 播放列表拖动排序（`ReorderableListView`，立即生效）；「清空列表」按钮增加确认弹窗（f8759e6）
- [x] 4. 通用管理页：多选、全选、已选数量、拖动排序、保存、有未保存改动时退出确认（dd69d7f）
- [x] 5. 接入：歌单详情页（可排序、可移除）；广场歌单、搜索结果的分 P 列表（只读，只多选）（dd69d7f）
- [x] 6. 「添加到播放列表」不再移动已在列表里的歌曲（原实现是先删后加，会把它们挪到末尾，包括正在播放的那首）（87d3dfa）
- [x] 7. 「下一首播放」（搜索结果、歌单歌曲的菜单）：插到当前歌曲后面，已在列表里的挪过来（26fd797）。随机模式下不保证生效，由第 9 步解决

上一首、下一首统一按列表走（网易云的做法），不按播放历史（酷狗的做法）。自然播放时刚听完的那首就是列表里的上一首；只有手动跳歌、播放中改了顺序后，「上一首」才回不到刚才那首

- [ ] 8. 「上一首」按列表走：非随机模式取列表里的上一首，第一首时跳到最后一首；手动「下一首」在顺序播放时也首尾相接（顺序播放只在自动播完最后一首时停止）。随机模式暂时按播放历史回退，并修掉连续点击在最近两首之间来回跳的问题（原因：回退播放时 `_addPlayerHistory` 又把这首歌挪到历史末尾，手机上已复现）
- [ ] 9. 随机播放改为生成打乱后的播放顺序（参考网易云）：开启随机时生成一份随机顺序，播放列表显示的就是这份顺序；切回其他模式恢复原顺序。「下一首播放」在随机顺序上插入，「上一首」「下一首」也都按它走，播放历史 `_playerHistory` 删除。现在的随机是每次从「本轮没播过的歌」里随机挑一首，不看列表顺序
  - 随机列表持久化到 SharedPreferences（只存歌曲 ID），重启后还在；每次切换到随机模式都重新生成
  - 一轮播完按同一个顺序再来一遍，不重新打乱
  - 随机模式下拖动排序只改随机列表，不影响原始列表
  - 顺带清理：`next` 的 else 分支和 `endNext` 的列表循环分支重复；合并为 `next` 只负责「列表里的下一首，首尾相接」，`endNext` 只处理单曲循环重播、顺序播放到末尾停止，其余调用 `next`。同时修掉单曲循环下只有一首歌时点「下一首」会暂停的问题，去掉从未传过 true 的 `notSeek` 参数

## 待测试

- [ ] B 站风控的原因：先观察、测试，确认原因后再优化。怀疑点：每次请求都重新获取 `b_nut` / `buvid3`，与缓存的 `buvid4`、`bili_ticket` 搭配使用，可能被判定为异常
- [ ] 观察几天：统一 B 站请求的 User-Agent 之后（751b33a），风控出现的频率是否下降；明显变多则 `git revert 751b33a`（改动后 `b_nut`、`buvid3`、`bili_ticket` 均已验证能正常获取，搜索、详情、播放正常）
- [ ] B 站风控解除后：窗口拉高后搜索结果自动补齐；点击单 P / 多 P 视频进入详情（`fromDetailJson`）
- [ ] Android 真机：键盘弹出时搜索历史可以滚动，最后一行不被播放条遮挡（滚动容器是二开时加的，原作者版本没有）

## 播放器

- [ ] 学习 just_audio 的使用
- [ ] `BBMusicSource` 将整首歌缓存在内存中，并以 300ms 轮询等待数据；未缓存的歌曲边下边播时，`request` 只返回当前已下载的部分，但声明的总长度是整个文件，导致 mpv 反复报 `Stream ends prematurely` 并重连
- [ ] 音频缓存没有大小上限（有效期 100 年）
- [ ] `BBPlayer._updateLocalStorage` 防抖时间写成了微秒
- [ ] `PlayerModel.init` 的 `playerHandler` 与 `playerService` 是同一个对象，重复传入
- [ ] `BBPlayer.reset()` 之后，Android 通知栏的播放控件是否还显示旧歌曲（Windows 上 audio_service 不生效，未验证）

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
- [x] Android 构建：升级 Gradle / AGP / Kotlin，修复 debug 签名配置（原作者 v1.5.2 已完成：AGP 8.2.2、Kotlin 2.3.0、Gradle 8.5）
- [ ] Android 通知：增加 `POST_NOTIFICATIONS` 权限并在运行时申请
- [x] 导入去重（合并语义，不覆盖已有数据）：订阅地址和歌单内歌曲靠唯一索引跳过，存储位置按「类型 + 仓库 + 分支 + 文件路径」判断，本地歌单同名则合并歌曲；导入后刷新播放列表、存储位置与广场；文件格式不对时提示导入失败（1b6c9aa）
- [x] 设置页增加「清除所有数据」：重置播放器，清空六张表，清理图片与音频缓存，并刷新相关页面；广场会自动恢复默认订阅（91f9e62）
- [ ] 推送到新仓库：`git push -u origin main`，然后在 GitHub 上把默认分支改为 `main`，按需删除 `master`

## 未来计划

暂不考虑，只做记录。

- [ ] 广场按订阅地址分组显示，标明歌单来自哪个订阅地址。订阅地址没有自定义名称，内容又依赖他人维护的公开地址，实用性有限
- [ ] 播放、搜索根据 `MusicItem.origin` 选择对应的音源。应用本身就是面向 B 站的，目前固定使用 `BiliClient`；`OriginType.youTube` 只有声明没有实现。相关隐患：歌单里出现枚举之外的 `origin` 值时，`OriginType.getByValue` 会抛异常，导致整个歌单解析失败
- [ ] 国内访问 GitHub 不稳定（影响云端歌单、广场的默认订阅地址、检查更新），大概率不做。考虑过的方案：① 代理支持（读环境变量、App 内设置代理地址、读系统代理）：都以用户有代理为前提，而手机上的代理软件一般是 VPN 模式，本来就不需要 App 支持，只对电脑端的「系统代理」模式有用；② 换成 GitHub 的国内镜像地址：访问多了同样会被限制，而且云端歌单的请求带着有写权限的 Token，不能交给第三方镜像

---

## 附录：广场与我的歌单的结构

> 在 VS Code 中预览 Mermaid 图需要安装扩展 **Markdown Preview Mermaid Support**（`bierner.markdown-mermaid`），GitHub 上可以直接显示。

### 名称对照

| 界面上的叫法 | 目录 | 代码里的命名 |
|---|---|---|
| 广场、订阅地址 | `open_music_order/` | `OpenMusicOrder*`、`getMusicOrderUrl` / `setMusicOrderUrl` |
| 我的歌单 | `music_order/` | `UserMusicOrderView`、`UserMusicOrderList`、`MusicOrderDetail` |
| 云端歌单（GitHub 等；另有内置的「本地」） | `user_music_order/`、`setting/music_order_origin/` | `UserMusicOrderOrigin*`、`MusicOrderOriginSetting*`、`OriginSettingItem` |
| 歌单、歌曲 | `origin_sdk/origin_types.dart` | `MusicOrderItem`、`MusicItem` |

`setting/music_order_origin/model.dart` 原名 `mode.dart`，已更正。

### 广场

```mermaid
flowchart TB
    Home["首页 · 广场"] --> List

    subgraph 页面
        List["OpenMusicOrderListView<br/>广场列表页<br/><i>open_music_order/list_view.dart</i>"]
        Config["OpenMusicOrderConfigView<br/>广场订阅设置页<br/><i>open_music_order/config_view.dart</i><br/>局部状态：_list"]
        Detail["MusicOrderDetail<br/>歌单详情（只读）<br/><i>music_order/detail.dart</i>"]
    end

    subgraph 状态
        Model(["OpenMusicOrderModel<br/>dataList · loading<br/>load() · reload()<br/><i>open_music_order/model.dart</i>"])
        Utils["getMusicOrderUrl · setMusicOrderUrl<br/><i>open_music_order/utils.dart</i>"]
    end

    subgraph 数据
        SP[("drift 数据库<br/>open_music_order_url 表")]
        Net[("订阅地址指向的 JSON<br/>默认在 github.io 上")]
    end

    List -- "Consumer 订阅" --> Model
    List -- "右上角设置" --> Config
    List -- "点击歌单，不传 umoService" --> Detail
    Config -- "读写订阅地址" --> Utils
    Config -- "read().reload()" --> Model
    Model -- "读取订阅地址" --> Utils
    Utils --> SP
    Model -- "Dio 请求，合并为 dataList" --> Net
```

### 我的歌单：页面与状态

```mermaid
flowchart TB
    Home["首页 · 我的歌单"] --> View
    Setting["设置 · 云端歌单设置"] --> OriginSetting
    Menu["各处底部菜单 · 添加到歌单"] --> Collect

    subgraph 页面
        View["UserMusicOrderView<br/><i>music_order/list.dart</i>"]
        Collect["collectToMusicOrder<br/>添加到歌单弹窗<br/><i>music_order/utils.dart</i>"]
        UList["UserMusicOrderList<br/>Consumer 订阅"]
        Item["_MusicOrderListItemView<br/>本地和每个云端歌单各一组<br/>FutureBuilder(umo.list)"]
        Header["_OriginHeader<br/>标题栏 · select 订阅名称"]
        Detail["MusicOrderDetail<br/>歌单详情（可编辑）"]
        EditOrder["EditMusicOrder<br/>新建 / 修改歌单"]
        EditMusic["EditMusic<br/>修改歌曲名称"]
        OriginSetting["MusicOrderOriginSetting<br/>云端歌单设置页<br/><i>setting/music_order_origin/list_view.dart</i>"]
        ConfigView["ConfigView<br/>云端歌单配置页"]
        GithubForm["GithubConfigView<br/>GitHub 配置表单"]
    end

    Model(["MusicOrderOriginSettingModel<br/>list：云端歌单配置<br/>userMusicOrderList：运行时对象<br/><i>setting/music_order_origin/model.dart</i>"])

    View --> UList
    Collect -- "collectModalStyle: true" --> UList
    UList --> Item
    Item --> Header
    Item -- "点击歌单，传入 umoService" --> Detail
    Item -- "+ / 编辑歌单" --> EditOrder
    Detail -- "编辑" --> EditMusic
    OriginSetting --> ConfigView
    ConfigView -- "configBuild()" --> GithubForm

    UList -. "watch" .-> Model
    Header -. "select / read" .-> Model
    OriginSetting -. "Consumer" .-> Model
    ConfigView -. "read · add / update" .-> Model
    EditOrder -. "read · loadSignal" .-> Model
    Detail -. "read · loadSignal" .-> Model
```

### 我的歌单：本地与云端歌单的类结构

```mermaid
classDiagram
    class MusicOrderOriginSettingModel {
        List~OriginSettingItem~ list
        List~UserMusicOrderOriginItem~ userMusicOrderList
        init()
        add() update() delete()
        loadSignal(id)
        id2OriginInfo(id)
    }
    class OriginSettingItem {
        String id
        String name  类型：local / github
        String subName  用户起的名字
        Map config
    }
    class UserMusicOrderOriginItem {
        String id
        UserMusicOrderOrigin service
        Future list  懒加载
        reset()
    }
    class UserMusicOrderOrigin {
        <<interface>>
        bool isRemote
        checkConfig() String?
        canUse() bool
        initConfig(config)
        configBuild() Widget?
        getList() / getDetail()
        create() / update() / delete()
        appendMusic() / updateMusic() / deleteMusic()
    }
    class UserMusicOrderForLocal {
        drift 数据库 · local_music_order / local_music_list 表
    }
    class UserMusicOrderForGithub {
        GitHub Contents API
        仓库中的 JSON 文件
    }
    class OriginException {
        String message
    }

    MusicOrderOriginSettingModel "1" *-- "n" OriginSettingItem : 配置，持久化到数据库 cloud_music_order 表
    MusicOrderOriginSettingModel "1" *-- "n" UserMusicOrderOriginItem : 运行时，只在内存中
    OriginSettingItem .. UserMusicOrderOriginItem : 通过 id 对应
    UserMusicOrderOriginItem --> UserMusicOrderOrigin : service
    UserMusicOrderOrigin <|.. UserMusicOrderForLocal
    UserMusicOrderOrigin <|.. UserMusicOrderForGithub
    UserMusicOrderOrigin ..> OriginException : 抛出
```

`userMusicOrderOrigin`（`user_music_order/user_music_order.dart`）是一个注册表：`{ 'local': () => UserMusicOrderForLocal(), 'github': () => UserMusicOrderForGithub() }`，根据 `OriginSettingItem.name` 创建对应的实现。
