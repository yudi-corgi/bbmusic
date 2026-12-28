# 待办清单

> 完成一项就打勾，并注明所在的提交，方便整理 CHANGELOG。

## 已完成

### 🔀 合并原作者 v1.5.2（a387e48）

- [x] 合并原作者 `dev/1.5`（v1.5.2）：drift 数据库存储、启动时数据迁移、数据同步与导入导出重写、`bili_ticket` / `b_nut`、依赖与 Android 构建升级
- [x] 修复上游问题：本地歌单读取歌曲时误用数据库行 ID 作为歌曲 ID，导致歌曲无法播放、无法移除、「已添加」判断失效
- [x] 修复上游问题：默认订阅地址未写入数据库，添加新地址后默认地址消失，且默认地址无法删除
- [x] 合并后 Cookie 改为 `; ` 连接、末尾不带分号；`User-Agent` 拼写修正保留

### 🐛 BUG 修复

- [x] 搜索：加载完成后状态仍为「加载中」，列表底部始终显示「加载中」（7e68b30）
- [x] 搜索：换关键词搜索时页码未重置，新结果从之前的页码开始（7e68b30）
- [x] 搜索：滚动到底部时重复请求同一页（7e68b30）
- [x] 搜索：请求失败后加载状态不恢复，页面关闭后请求返回仍调用 `setState`（b1cc608）
- [x] 搜索：`User-Agent` 请求头拼写错误，被 B 站风控拦截，搜索无结果（3a70747）
- [x] 播放：Cookie 末尾多余的分号导致获取播放地址返回 412，启动和播放时报错（f820c70）
- [x] 广场：部分封面地址返回空文件，debug 模式下调试器暂停，看起来像应用卡死（7e68b30）
- [x] 播放：中途出错（如断网）后静默停住，不提示；改为加载失败自动切下一首，连续 3 首失败或中途出错时停住，底部播放条和播放卡片显示出错提示，点播放从原进度重试（9d8bd80）
- [x] 清理缓存：只删了记录、没删文件（flutter_cache_manager 删除文件时没拼缓存目录），自动清理（超过 200 个、30 天未使用）同样不生效；改为直接删除缓存目录里的文件，启动时删除没有记录的文件（f29cf71）
- [x] 下载：搜索页单曲菜单的「下载」为空函数；文件实际为 m4a 却命名为 `.mp3`；文件名含非法字符时保存失败；重复点击重复下载；桌面端取消保存提示「下载失败」；Android 从缓存复制未 await、同名文件被覆盖（5010558）
- [x] 主题：切换主题时重复初始化播放器，正在播放的歌曲中断，播放监听重复注册（da5e0a9）
- [x] 主题：切换主题后返回首页，播放控件闪烁一下旧颜色（da5e0a9）
- [x] 主题：深色模式下提示框的文字和背景都看不清（6f8dc65）
- [x] 我的歌单：歌单名称为空时，「我的歌单」页面渲染崩溃（6f8dc65）
- [x] 我的歌单：修改不存在的歌单时数组越界（本地、GitHub）（6f8dc65）
- [x] 我的歌单：GitHub 源首次使用时，歌单文件已创建成功却仍提示失败（6f8dc65）
- [x] 我的歌单：GitHub 仓库地址格式不正确时崩溃（6f8dc65）
- [x] 我的歌单：GitHub 配置页输入后立即保存，最后的输入会丢失（6f8dc65）
- [x] 我的歌单：歌单源未配置时，「请先完善配置」的提示没有显示（6f8dc65）
- [x] 我的歌单：`id2OriginInfo` 找不到时抛出异常，而不是返回 null（6f8dc65）
- [x] 我的歌单：删除歌单、移除歌曲失败时没有任何处理（c1a74ec）
- [x] 我的歌单：移除歌曲后页面已关闭时仍调用 `setState`（c1a74ec）
- [x] 我的歌单：首次加载时刷新图标不旋转、点击会打断加载（c1a74ec）
- [x] 歌曲列表：正在播放的图标与迷你播放器的按钮含义相反（c1a74ec）
- [x] 添加到歌单：歌曲已在歌单中仍可再次添加，导致歌曲被移到末尾、GitHub 源多一次提交（675ddcb）
- [x] 我的歌单：GitHub 网络不通时一直转圈（请求增加超时）（675ddcb）
- [x] 广场：订阅设置页在回调中使用 `Provider.of(context)` 未加 `listen: false`，增删订阅地址后广场不刷新（ef8d1ee）
- [x] 广场：首次新增订阅地址时报错，默认地址列表是 `const` 不可修改（ef8d1ee）
- [x] 广场：新增订阅地址后返回设置页，列表没有显示新地址（ef8d1ee）
- [x] 广场：再次新增订阅地址时，输入框残留上次的内容；输入控制器未释放（ef8d1ee）
- [x] 我的歌单：GitHub 源提交信息写反（修改、删除），歌单 ID 插值缺少花括号导致输出对象描述（675ddcb）
- [x] 添加到歌单：失败时加载提示一直不关闭（ef2f247）
- [x] 播放列表：添加已在列表里的歌曲时，会把它们（包括正在播放的那首）挪到末尾（ef73fe9）
- [x] 播放：「上一首」连续点击在最近两首之间来回跳；改为按列表取上一首，与「下一首」一致（051f9ef）
- [x] 播放：单曲循环下只有一首歌时，点「下一首」会暂停（e631cbe）
- [x] 播放：随机模式下「下一首播放」会挪动原始列表里已有的歌曲（68f88dd）
- [x] 播放：`PlayerModel.togglePlayerMode` 没有把 `mode` 参数传给播放器（f1d8765）
- [x] 播放：自动切歌时进度条在 0 和末尾之间来回闪；播完后要等 1 秒才切歌（5193925、e91a896）
- [x] 播放：新歌加载中进度条停留在上一首的满格，时间显示 00:00 / 00:00（d96d33e）
- [x] 播放进度：暂停时不保存；换歌后重启会从上一首的进度开始；启动恢复失败时产生未处理的异步异常（c52e479）
- [x] 通知栏：定时关闭、播完再关闭、播放失败后仍显示「正在播放」，耳机按键的播放/暂停判断相反；重置后仍显示旧歌曲（3f150fc）
- [x] 边下边播：每次请求只返回已下载的部分，mpv 反复报 `Stream ends prematurely` 并重连；拖到未下载的位置时越界报错；并发请求重复写入数据；下载不完整也写入缓存；连接卡住时一直挂起（ae73cd9）
- [x] 歌单「播放全部」偶尔报 `UNIQUE constraint failed: player_list.id`：清空和添加的数据库操作没有互相等待，改为在一个事务里替换播放列表；随机模式下重新打乱（3d2b800）
- [x] 检查更新：`isUpdateVersion` 在版本号段数不同（如 1.5.1 与 1.5）时数组越界、含非数字段时解析异常，检查更新静默失败；补充单元测试（0ceb6d1）
- [x] 暂停时切到无法播放的歌曲，App 在后台不会自动切歌、锁屏和通知栏闪回这首歌：播放器先报告 idle，系统停掉媒体服务又重建；新增 `playPending`，从开始加载到开始播放都按「正在播放」报告。时长变化时按当前歌曲生成通知栏信息，不再沿用上一首（d45c28e）
- [x] 检查更新：开 VPN 等多人共用 IP 时 `api.github.com` 限流返回 403，收不到更新提示；改为从 `releases/latest` 跳转后的地址取版本号（6208def）
- [x] 搜索：加载下一页失败时显示「到底了」，无法继续加载；改为底部显示「加载失败，点击重试」，每页数量的参数名改为 `page_size`（3caab5b）
- [x] macOS：没有缓存的歌曲首次播放失败，音频类型固定为 `video/mp4`（9469bda）
- [x] 标题中的引号等字符显示成 `&quot;`（61cd63c）
- [x] 本地歌单的封面保存后不显示，再次编辑会被清空（b152134）
- [x] macOS：文件选择窗口被主窗口挡住，`file_picker` 升级到 8.3.2（632db90）

### ✨ 新功能

- [x] 主题设置：预设颜色、HSV 自定义颜色（实时预览）（da5e0a9）
- [x] 外观模式：跟随系统 / 亮色 / 暗黑（da5e0a9）
- [x] 主题色与外观模式持久化（da5e0a9）
- [x] 我的歌单：远程歌单源支持手动刷新（6f8dc65）
- [x] 我的歌单：歌单源未配置时提供「去配置」入口（6f8dc65）
- [x] 我的歌单：删除歌单、移除歌曲前弹出确认（c1a74ec）
- [x] 播放列表：拖动排序；清空前弹出确认（8458a8f）
- [x] 歌单详情：「批量管理」页，可多选、全选、拖动排序、批量移除，保存时一次写入（云端歌单只产生一次提交）；广场歌单、搜索结果的分 P 列表可多选后一并添加到歌单或播放列表（0baf39b）
- [x] 搜索结果、歌单歌曲的菜单：「下一首播放」（0696ddb）
- [x] 播放列表的歌曲菜单：「下一首播放」（92cbf32）
- [x] 播放速度：0.5x ~ 2.0x，步长 0.1，重启后保留（f7f244a）
- [x] 下载管理页「下载中」：下载队列，同时下载 3 首；进度、网速；取消、暂停、继续、失败重试；断点续传；重启后恢复未完成的任务（c6408f9、f88fb32）
- [x] 下载管理页「已下载」：下载记录存数据库，一首歌只保留一条；已下载过且文件还在的不重复下载（8bfa042）
- [x] 下载管理页「已下载」歌曲详情：歌曲信息、保存位置（可复制）、播放；桌面端可打开所在文件夹并选中文件（35f9227）
- [x] 下载管理页「已下载」删除：详情里单个删除、批量管理页多选删除；确认弹窗可勾选「同时删除文件」，文件删不掉的保留记录（0f97b30）
- [x] 下载管理页「已下载」文件被外部删除：点开记录时才检查，不存在则在列表和详情中标记，桌面端「打开所在文件夹」置灰（70e5e0b）
- [x] 下载设置：同时下载数 1~5，改了立即生效；桌面端保存位置可选每次询问 / 默认目录，默认目录不存在时改为询问（e822a70）
- [x] 批量下载：歌单详情「下载全部」、批量管理页「下载」；桌面端只选一次文件夹，提示合并为一条（3008bdc）
- [x] 设置页「清理缓存」显示缓存占用的空间（d3b04e8）
- [x] 随机播放：改为生成随机列表，播放列表显示打乱后的顺序，上一首、下一首、下一首播放都按它走；重启后保留，每次切换到随机模式重新生成（e631cbe）
- [x] 导出数据：可选择要导出的数据项（本地歌单、播放列表、广场订阅地址、搜索历史、云端歌单配置），默认只勾选本地歌单，提供全选（3a077cf）
- [x] 设置页「检查更新」：显示当前版本，已是最新、发现新版本、检查失败都给出提示（6208def）
- [x] 歌单封面可以从本地选择图片，编辑时点击可放大查看（ef5d82f）

### 💄 体验与 UI 优化

- [x] 搜索：结果不足一屏时自动加载下一页（7e68b30）
- [x] 搜索：识别风控响应并给出明确提示（3a70747）
- [x] 搜索：点击结果时显示加载状态，防止重复点击（3a70747）
- [x] 搜索：搜索历史可滚动，紧贴搜索框（3a70747）
- [x] 搜索：搜索历史的标题和删除按钮固定在顶部，只滚动历史关键词（5a8e6d7）
- [x] 歌单批量管理：底栏文字只显示一行，不再换行撑高底栏；「添加到播放列表」改为「加入播放列表」（0501d19）
- [x] 请求失败的提示只显示状态码，不再输出整段异常（f820c70）
- [x] 搜索、歌单详情、播放列表的底部菜单补充图标（f820c70）
- [x] 多处写死的颜色改为使用 `colorScheme`，适配深色模式（da5e0a9）
- [x] 提示框改用反色（`inverseSurface`）（6f8dc65）
- [x] 我的歌单：歌单封面占位符取名称中的第一个文字，没有则显示 `#`（6f8dc65）
- [x] 我的歌单：歌单名称非空校验（6f8dc65）
- [x] 我的歌单：GitHub 请求失败时显示具体原因（Token 无效、仓库不存在、网络失败等）（6f8dc65）
- [x] 我的歌单：保存歌单源配置前校验，提示具体原因；输入框增加示例（6f8dc65）
- [x] 我的歌单：没有歌单时显示空状态提示（6f8dc65）
- [x] 我的歌单：刷新时保留旧数据，不闪烁；刷新中图标旋转（6f8dc65、c1a74ec）
- [x] 我的歌单：本地源标题不再重复显示「本地」（6f8dc65）
- [x] 我的歌单：歌单源改为懒加载，启动时不再请求 GitHub，首页不再弹出莫名的错误（c1a74ec）
- [x] 歌曲列表：正在播放时显示音频波形图标，暂停时显示播放图标（c1a74ec）
- [x] 添加到歌单：已包含该歌曲的歌单标为「已添加」并禁用（675ddcb）
- [x] 两种「歌单源」同名易混淆：界面文字改为「订阅地址」（广场）和「存储位置」（我的歌单）（ef8d1ee）
- [x] 「歌单存储」「存储位置」统一改称「云端歌单」，与代码里的 `cloud_music_order` 命名一致：设置入口、设置页标题、未配置提示、导出选项、清除数据的确认文案（05081c6）
- [x] 广场订阅设置：输入地址校验、防止重复添加、删除前确认（ef8d1ee）
- [x] 底部菜单：「添加到歌单」使用深橙色爱心，删除歌单、从歌单中移除使用错误色；歌单菜单补充图标；歌单详情「更多操作」菜单补充图标（c1a74ec、675ddcb、3008bdc）
- [x] 播放按钮：歌曲加载或缓冲时外圈转圈（ae0d06f）
- [x] 歌曲列表：正在播放的歌曲前显示跳动的竖条动画，暂停时显示播放图标（946747b）
- [x] Windows 音量合成器中显示「哔哔音乐」，而不是 `JustAudioMediaKit`（5cf29a6）
- [x] 添加到播放列表、下一首播放后给出提示，提示统一放在 `PlayerModel`（ba82747）
- [x] 广场订阅地址加载失败时，提示失败原因（状态码 / 网络错误 / 返回的不是歌单数据）和出错的地址（b7cada3）

### ⚡ 性能优化

- [x] 广场：封面使用 B 站 CDN 缩略图（约 2.3MB → 2.6KB）（7e68b30）
- [x] 搜索：结果封面使用 B 站 CDN 缩略图，加载失败时显示占位（2ff1c09）
- [x] 我的歌单：标题栏用 `select` 只在名称变化时重建（6f8dc65）
- [x] 边下边播：按文件总长度一次性分配缓冲区，读取时不复制数据，去掉 300ms 轮询（ae73cd9）
- [x] 导入数据后只刷新文件里包含的数据，不再每次都重新加载广场（0837258）

### 🔧 代码优化

- [x] 根组件抽成 `App`，`ThemeData` 在 build 中生成，支持热重载（da5e0a9）
- [x] 初始化逻辑从 `MaterialApp.builder` 移到 Provider 的 `create`（da5e0a9）
- [x] 主题与预览共用 `buildColorScheme`（da5e0a9）
- [x] 搜索请求改为 async/await + try/catch/finally（b1cc608）
- [x] 歌单源统一异常类型 `OriginException`，数据层不再弹窗（6f8dc65、c1a74ec）
- [x] 歌单源接口新增 `checkConfig()`、`isRemote`（6f8dc65）
- [x] 歌单源标题栏抽成独立组件 `_OriginHeader`（6f8dc65）
- [x] 新增通用确认弹窗 `showConfirmDialog`（c1a74ec）
- [x] 首页版本号抽成独立组件，Future 只创建一次；加载中不再显示变形的转圈，失败时不显示异常信息（2ff1c09）
- [x] 去掉排查问题时临时加的 `themeAnimationStyle: AnimationStyle.noAnimation`（c1a74ec）
- [x] 编辑歌单页释放 `TextEditingController`，去掉 `initState` 中多余的 `setState`（675ddcb）
- [x] GitHub 配置页去掉无用的 `_timer` 字段和 `dart:async` 导入；删除未使用的全局 Dio 实例（675ddcb）
- [x] 歌单歌曲、播放列表的读取显式按 rowid 排序，不再依赖默认顺序（f04b29f）
- [x] 云端歌单接口新增 `replaceMusics`，整体替换歌单内的歌曲（7556b45）
- [x] 播放器：`next` / `endNext` 去掉重复代码；删除播放历史和未使用的 `notSeek` 参数（e631cbe）
- [x] 播放器：通知栏 handler 去掉未被读取的进度副本和无效的微秒防抖；`PlayerModel.init` 去掉重复传入的参数；`_updateLocalStorage` 防抖改为 500 毫秒（3f150fc）

## 我的歌单

- [x] 导出文件里的 Token 不再是明文：导出时可选是否包含歌单存储位置（默认不包含）；包含时必须设置密码，整个文件用 PBKDF2 + AES-256-GCM 加密，导入时输入密码解密。数据库里的 Token 仍是明文，属于本机数据，不做处理（2997114）
- [x] 云端歌单配置页增加「测试连接」：用当前填写的配置实际请求一次，显示成功或具体的失败原因；`originInfo` 从每次新建实例的 getter 改为只创建一次的 `late final`；提示框上移，避开底部的按钮和播放条（14c7c23）

## 合并 v1.5.2 后待处理

- [x] **测试合并结果**（已通过）：启动与数据迁移、搜索、播放（确认无 412）、我的歌单增删改、广场订阅、主题、清理缓存、导入导出
- [x] `AppDatabase()` 在多处各自创建实例，每次都新开连接：改为私有构造器 + `AppDatabase.instance` 静态单例（a6ec2c5）
- [x] 本地歌单数据库版 `appendMusic` 不去重：已确认不会重复添加（界面上「已添加」的歌单无法点击）
- [x] 启动迁移成功后删除 SharedPreferences 中 5 个旧 key（已迁移过的老用户下次启动也会清理），`dataSyncDB` 改为事务执行（c54a3a2）
- [x] 设置页「清理缓存」原本只删除 `isSyncDB` 标记（旧数据删除后已等同空操作）：改为清理图片磁盘缓存、内存图片缓存与音频缓存，带确认和结果提示（855124a）
- [x] 数据库升级到版本 2：广场订阅地址 `url` 唯一索引、本地歌单歌曲 `(order_id, music_id)` 联合唯一索引；迁移时清理重复数据和旧版带入的「本地」存储位置；入库时过滤「本地」；导出成功后提示文件包含 Token（98b7230）
- [x] 新建本地歌单总是提示「歌单已存在」（原作者改写为数据库版时残留了旧代码，实际已插入成功）；歌单内歌曲重复时跳过而不是报错（e9387aa）

## 遗留问题

- [x] `BiliSearchItem.fromJson` 拆分为 `fromSearchJson`（搜索列表项）和 `fromDetailJson`（视频详情，含分 P）两个工厂方法；旧方法保留并标记 `@Deprecated`（d2e3b14）
- [x] 搜索结果显示时长；`seconds2duration` 达到 1 小时显示为 `hh:mm:ss`，并更正写反的注释（0a58fe7）
- [x] Dio 清理与统一超时：删除两个未使用的实例；新增 `createDio()`（连接 10 秒、接收间隔 15 秒），所有请求改用它；下载用的实例改为私有（22195b3）
- [x] B 站拦截器用 `handler.reject` 代替 `throw`，请求失败时不再重复弹提示（8479091）；`getBNut`、`getBiliTicket` 的 User-Agent 与主请求统一（9dc55d9，尝试性改动）
- [x] 降低 B 站风控概率：风控收紧时，获取播放地址不带 `buvid3`、搜索带 `bili_ticket` 都容易被拦；改为所有接口都带 Cookie，Cookie 不再带 `bili_ticket`（cc5e777）
- [x] 旧版 `primaryColor`、`hintColor`、`disabledColor`、`hoverColor`、`cardColor` 迁移到 `colorScheme`：播放器按钮、歌曲菜单标题、播放列表计数、存储位置标题栏、播放卡片背景（5a4511e）
- [x] 歌单存储位置加载失败时，在该位置下方显示具体原因，不再弹提示后显示「还没有歌单」；用标题栏的刷新按钮重试（ddb1a20）
- [x] 窗口变高时搜索结果自动补齐（`ScrollMetricsNotification`）；搜索历史增加标题和清空按钮；搜索历史、搜索建议底部留出播放条的高度（55a9f1a）

## 待测试

- [x] B 站风控的原因：先观察、测试，确认原因后再优化。怀疑点：每次请求都重新获取 `b_nut` / `buvid3`，与缓存的 `buvid4`、`bili_ticket` 搭配使用，可能被判定为异常。已观察到：手动滚动连续翻页 3～4 次后再搜索立即触发，过一会儿自动解除；也出现过还没搜索就触发。结论：主要和 Cookie 的写法有关，改用新写法（cc5e777）后很少触发
- [x] 观察风控频率：新写法（所有接口都带 Cookie，不带 `bili_ticket`，cc5e777）对比旧写法共 20 轮，搜索成功 194/200（旧 90/200），播放地址 200/200（旧 190/200）；不间断搜索约 580 次才触发，1 分钟后恢复
- [x] 点击单 P / 多 P 视频进入详情（`fromDetailJson`）
- [x] Windows：窗口拉高后搜索结果自动补齐（55a9f1a）
- [x] Android 真机：键盘弹出时搜索历史可以滚动，最后一行不被播放条遮挡（滚动容器是二开时加的，原作者版本没有）
- [x] Android 真机：未缓存的歌，播放后立即拖到接近末尾，等下载到该位置后继续播放（ae73cd9）
- [x] Android 真机，通知栏（3f150fc）：按钮随播放/暂停切换，上一首/暂停/下一首可用；定时关闭后变为「播放」按钮；耳机或蓝牙按键暂停/播放；清除所有数据后通知消失，再播放时重新出现；启动后未播放时不显示通知
- [x] Android 真机，倍速（f7f244a）：音调不变；通知栏进度条按倍速推进，与 App 内一致
- [x] 未缓存的歌边下边播时断网：约 15 秒后报错停止，不写入缓存；恢复网络后再次播放能重新下载（ae73cd9，Windows 和 Android 都要测）
- [x] 播放出错（9d8bd80，Windows 和 Android 都要测）：断网点未缓存的歌，提示后 2 秒切下一首，连续 3 首失败后停住并显示红字；播放中途断网停住并显示红字（Windows 上 mpv 可能当作播完，确认实际表现）；恢复网络后点播放从原进度继续、红字消失；断网启动 App 后点播放能正常恢复
- [x] Android 真机，下载（5010558、c6408f9、f88fb32、35f9227、0f97b30、e822a70、3008bdc）：保存到「下载/哔哔音乐」，音乐 App 能播放；从缓存复制完成后才提示下载完成；同名文件加序号「歌名(1).m4a」；临时文件在内部存储、保存位置在共享存储，完成时跨分区移动正常；划掉 App 后重新打开，任务恢复为已暂停并能断点续传；已下载歌曲详情不显示「打开所在文件夹」，能播放；删除记录时勾选「同时删除文件」能删掉共享存储里的文件；下载设置只显示同时下载数和固定的保存位置；歌单「下载全部」不弹窗，全部保存到「下载/哔哔音乐」

## 播放器

- [x] 学习 just_audio 的使用：加载与播放、状态监听、播放进度、自定义音源、audio_service、桌面端 media_kit
- [x] `AudioPlayer.play()` 的 Future 在 Android 上要等到暂停或播完才完成（Windows 的 media_kit 立即完成）；目前没有实际影响，已在 `_play` 加注释
- [x] Android 锁屏时，一首播完偶尔停住，解锁打开 App 后才继续播放下一首：歌曲加载失败时向系统报告了 idle，前台服务被结束，App 被挂起（ec415a2、d45c28e）

## 页面切换动画

- [x] 学习并尝试自定义 `PageTransitionsBuilder`：Windows 改为以竖直中线为轴的翻转动画，页面下垫一层同色背景（604c162）
- [x] 设置页增加「页面切换效果」选项：系统默认、翻转、抛卡片、音符揭幕、斜切彩条，用户可动态切换（d2ab852）

## 代码质量

- [ ] 单元测试：WBI 签名、`BiliId`、`clearHtmlTags`（`isUpdateVersion` 已补，0ceb6d1）
- [ ] 清理 `flutter analyze` 的警告

## 发布准备

- [x] 版本号与更新日志（CHANGELOG）：1.6.0+13（3b31eaf），更新日志（73f2b10）
- [x] 版本号与更新日志：1.6.1+14（ac5bcd7）
- [x] 检查更新的地址改为自己的仓库 `yudi-corgi/bbmusic`（3ec5c5b）
- [x] Android 构建：升级 Gradle / AGP / Kotlin，修复 debug 签名配置（原作者 v1.5.2 已完成：AGP 8.2.2、Kotlin 2.3.0、Gradle 8.5）
- [x] 导入去重（合并语义，不覆盖已有数据）：订阅地址和歌单内歌曲靠唯一索引跳过，存储位置按「类型 + 仓库 + 分支 + 文件路径」判断，本地歌单同名则合并歌曲；导入后刷新播放列表、存储位置与广场；文件格式不对时提示导入失败（fb41ce9）
- [x] 设置页增加「清除所有数据」：重置播放器，清空六张表，清理图片与音频缓存，并刷新相关页面；广场会自动恢复默认订阅（ed0002d）
- [x] Android 打包可用：Gradle 依赖走阿里云镜像；升级 shared_preferences、sqflite（旧版依赖已删除的 v1 embedding，无法编译）（b76550f）
- [x] profile 包名加 `.debug` 后缀，覆盖安装 debug 版，不与正式版冲突（187ad01）
- [x] 发布 workflow：Flutter 改为 3.38.5，补上传 Release 的写权限，`action-gh-release` 升级到 v2，macOS 改为只能手动触发（222a954）
- [x] 发布 workflow：使用与 `pubspec.lock` 一致的国内 pub 镜像，避免依赖被重新解析（a3b795a）；Windows 固定使用 `windows-2022` 镜像，避免 VS 2026 编译 `permission_handler_windows` 报错（ea3e5cd）
- [x] 正式签名：生成 release 密钥，仓库 Secrets 添加 `KEYSTORE_BASE64`、`KEY_PROPERTIES`，手动跑一次 Android workflow 试水
- [ ] 升级 AGP 8.2.2 / Gradle 8.5（Flutter 提示即将不再支持，要求 AGP ≥ 8.6.0、Gradle ≥ 8.7.0）
- [ ] 推送到新仓库：`git push -u origin main`，然后在 GitHub 上把默认分支改为 `main`，按需删除 `master`

## 未来计划

暂不考虑，只做记录。

- [ ] 广场按订阅地址分组显示，标明歌单来自哪个订阅地址。订阅地址没有自定义名称，内容又依赖他人维护的公开地址，实用性有限
- [ ] 播放、搜索根据 `MusicItem.origin` 选择对应的音源。应用本身就是面向 B 站的，目前固定使用 `BiliClient`；`OriginType.youTube` 只有声明没有实现。相关隐患：歌单里出现枚举之外的 `origin` 值时，`OriginType.getByValue` 会抛异常，导致整个歌单解析失败
- [ ] 如果要增加执行 `VACUUM` 的功能（如清理数据库、释放空间），需先把歌曲顺序改用 sort 字段。目前顺序靠 SQLite 的 rowid，SQLite 不保证 `VACUUM` 后 rowid 不变
- [ ] 拖动到未下载的位置要等下载追上（B 站 CDN 约 100KB/s，拖到 3MB 处等了 20 多秒；Windows 上 mpv 的网络超时只有 5 秒，超时后报 `Seek failed`）：可对该位置单独发 Range 请求，需先确认 B 站 CDN 支持 Range；要同时管理两路下载和缓冲区里的空洞，对听歌来说过于复杂
- [ ] 播放本地音乐文件：目前只能播放 B 站音源，下载到本地的文件、其他本地歌曲（非 m4a）无法在 App 里播放；需要给播放器增加本地文件音源
- [ ] Android 存储权限：`MANAGE_EXTERNAL_STORAGE` 权限过大（App 未上架商店，暂时保留；Android 10 及以下该权限不存在，下载必然失败，不考虑）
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
