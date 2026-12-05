# NestDiary → LifeTool 功能迁移审计与接续任务

审计日期：2026-12-05。结论：**旧版功能尚未完整迁移，旧版数据也没有完整迁移适配器。**

本报告只读取源码、配置和 Git 元数据，未运行应用、测试、构建、依赖安装或分析器。状态“完整”仅表示本报告所列的窄功能在源代码中有入口、处理和持久化链路，不代表已经通过设备验收。所有后续实现交给新工作目录 `E:/MyNewProjects/AppProjects/azurekiln-lifetool` 的 Codex，在分支上修改，通过 GitHub Actions 验证和 PR 合并。

## 1. 目录、基线与范围

| 简写 | 绝对目录 | 审计发现 |
|---|---|---|
| O | `D:/MyOtherNewProj/NestDiary` | 保留 `123pan_client` 云盘代理/OSS 工具及 common 样板；`products/nestdiary` 不存在；`features/adaptiveLayout/Index.ets:1` 导出的 `src/main/ets/pages/AdaptiveLayout` 在当前目录缺失。不是完整主应用源码副本。 |
| C | `D:/MyOtherNewProj/NestDiary - 副本` | 主应用在 `products/nestdiary/src/main/ets`，包含旧版 ArkTS 页面、manager、model，以及独有 `api_client`、`ossweb`。 |
| A | `C/products/nestdiary/src/main/ets` | 下文旧版客户端路径基准。 |
| F | `D:/MyOtherNewProj/lifetool` | 当前 Flutter 工作区，迁移后相同相对路径应位于新工作目录。 |
| N | `E:/MyNewProjects/AppProjects/azurekiln-lifetool` | 后续实现的唯一工作目录；本轮未在此实现旧功能。 |

两个旧目录均无根 `AGENTS.md`、根 `README.md`。已阅读 `C/api_client/README.md`；它只描述账户后端，不能当整个应用的功能说明。该文件含凭据文本，报告不复制其内容。

排除 `.git`、`.hvigor`、`.idea`、`node_modules`、`oh_modules`、`build`、`.preview`、`.cxx` 等缓存后，按 `.ets/.ts/.js/.dart/.md/.html/.css` 计数：O 有 36 个文本源码文件，其中 15 个 ETS、16 个 JS；C 有 233 个文本源码文件，其中 218 个 ETS、5 个 JS。两目录独有内容必须分别保留，不能认为“副本”自动覆盖 O。

对两旧目录的源码/配置做路径和 SHA256 比较（排除缓存、lock 与 build-profile）：28 个公共路径中 27 个内容相同，只有 `AppScope/app.json5` 不同；O 独有顶层 `123pan_client`，C 独有顶层 `api_client/features/hvigor/ossweb/products`。因此两目录不能互相替代。

Flutter 审计时 HEAD：`9099dbd31e0ec7ff42225e94cc728a5ede35e4b5`。源码身份：

- `F/lib/screens/home_page.dart` SHA256 `9ba8ded61806ae850271a20c838ecea4f4a07f7b1b00f622251d672342bf6da4`。
- `F/lib/models/life_workspace.dart` SHA256 `7eebd813c136e00df4d07ed5faf04b587d7989d94a9c2ffbf74dfbc5701ef1b5`。
- `F/lib/services/item_transfer_service.dart` SHA256 `d507601e511f0650c6015739ff617f3f44b964aa5ce9d3340fe7b6f9aa7dcb09`。

### 状态约定

- **完整**：所列窄功能存在对应客户端入口、处理逻辑和存储；不扩大解释到同域所有字段。
- **部分**：有对应功能，但入口、字段、行为、导入兼容或平台能力缺失。
- **缺失**：旧功能有实现证据，Flutter 当前路由/模型/服务没有对应链路。
- **旧版未闭环**：旧代码仅包装 API、样板或存在明确接线错误，不能作为已交付功能声称“完整迁移”；仍列入保存与后续审查。

## 2. 数据兼容和备份：优先级最高

| ID | 功能 | 旧版实际证据 | Flutter 证据 | 状态与缺口 |
|---|---|---|---|---|
| D01 | 房源 JSON 导出/导入，包含网络和收款方式 | `A/common/model/ExportData.ets:7` 定义 `properties/networkInfos/paymentMethods/exportTime/version`；`A/pages/home/PropertyListTab.ets:189` 组包，`:205` 文件选择保存，`:248` 解析，`:284` 合并导入 | `F/lib/services/item_transfer_service.dart:36` 解码 JSON，`:38` 强制 `format=lifetool-item-backup`；`F/lib/models/life_workspace.dart:623` 仅列 items/homes/vehicles/plants/tasks | **缺失**。旧 `property_export_*.json` 不满足格式检查，网络和收款实体也没有新模型。 |
| D02 | 租赁 JSON 导出/导入，包含合同、租客、房源及收款/网络信息 | `A/common/model/ExportData.ets:19`；`A/pages/home/HouseListTab.ets:835` 导出，`:895` 解析，`:931` 执行导入 | 同 D01；`F/lib/data/workspace_repository.dart:147` 的 legacy 读取只认当前项目的列表、lifetool workspace 和 lifetool-item-backup | **缺失**。不能把名为 legacy 的 LifeTool 兼容器当成 NestDiary 兼容器。 |
| D03 | 旧应用持久化数据迁移 | `A/common/pref/StorageKeys.ets:4` 租客、`:5` 合同、`:6` 房源、`:7` 费用、`:8` 抄表、`:13` 网络、`:14` 待办、`:15` 看房预约、`:16` 车辆、`:23` 奖励、`:32` 物品、`:35` 穿搭、`:38` 收款方式、`:41` 维修/验房/搬入搬出记录 | `F/lib/data/workspace_repository.dart:16` 只读 workspace.json、items.json 和 `lifetool.*.v1` preferences；`:60` 加载路径；`F/lib/models/life_workspace.dart:641` 校验当前 schema | **缺失**。旧 key/file schema、ID、关联关系、枚举、日期、单位均未建立转换映射。 |
| D04 | 旧照片资源迁移 | `A/common/utils/PhotoUtils.ets:48` 照片写入 `filesDir/photos/<id>`，`:87` 返回 `photos/<id>/<file>`；旧 Pan 上传有云文件 ID/URL | `F/lib/services/image_asset_store_io.dart:36` 新资源写入 images 目录；`F/lib/services/item_transfer_service.dart:148` 仅收集 ZIP `images/`；`:438` 限制 archive 允许路径 | **缺失**。不能仅搬 JSON；需重映射本地相对路径与照片实体 ID，并对远程 URL/失效资源给出可执行处理。 |
| D05 | UI 导出当前全部领域数据 | 旧应用按房源/合同各自可导出，证据 D01/D02 | `F/lib/services/item_transfer_service.dart:98` 已有 `encodeWorkspaceArchive`，`:154` 已有 `restoreWorkspace`，`:248` 已有 `mergeWorkspaces`，`:262` 已有 `saveWorkspaceBackup`；但 `F/lib/screens/home_page.dart:361` 以 `_items.isEmpty` 判空，`:366` 调用 `saveBackup(_items)` | **部分**。服务能处理 workspace，设置入口仍只导出物品；仅有住家/车辆/植物/任务而无物品时直接拒绝导出。 |
| D06 | UI 导入当前全部领域备份 | 旧房源/合同导入有预览确认与合并，证据 D01/D02 | `F/lib/screens/home_page.dart:385` decodeArchive 后，`:386` 调用 `restoreResources` 只恢复物品；`:407` 仅 merge items，`:410` 只更新 `_items` | **部分**。完整 workspace archive 内 homes/vehicles/plants/tasks 没有通过 UI 恢复；服务层 round-trip 测试不能覆盖该入口缺口。 |
| D07 | 当前 LifeTool 物品 JSON/ZIP 备份 | 与旧版备份同属文件导出能力，旧格式见 D01/D02 | `F/lib/services/item_transfer_service.dart:26` 物品 JSON、`:48` ZIP 资源包、`:102` archive 解码、`:172` 资源恢复、`:229` ID 合并；`F/lib/screens/home_page.dart:359`、`:373` UI 入口 | **完整（限定 LifeTool 物品格式）**。该结论不包括 NestDiary 兼容或全部 workspace 数据。 |
| D08 | 鸿蒙系统备份扩展 | `C/products/nestdiary/src/main/module.json5:68` 注册 RHBackupAbility，`:74` 绑定 backup_config；`C/products/nestdiary/src/main/resources/base/profile/backup_config.json:2` 开启系统备份；`A/ability/rhbackupability/RHBackupAbility.ets:6` 扩展实现 | `F/lifetool_ohos/entry/src/main/module.json5:14` 只有 EntryAbility，至文件结尾无 backup extension | **缺失**。手动 ZIP 导出不等于鸿蒙系统备份/恢复扩展。 |
| D09 | Web 图片持久化 | 旧鸿蒙 `PhotoUtils.ets:48` 为应用目录持久化照片 | `F/lib/services/image_asset_store_stub.dart:8` 不支持存储，`:15` saveBytes 抛 UnsupportedError；`F/lib/data/local_json_file_store_web.dart:2` 不支持文件，文字可由 preferences 另存 | **部分**。Flutter Web 有壳和文字存储路径，当前图片资源能力不能等同鸿蒙/桌面能力。 |

### 数据迁移验收要求

1. 按旧 `StorageKeys.ets` 建立逐实体、逐字段映射表；保留原始 ID、parent ID、关联对象、时间、金额币种、图片和附件。
2. 分别识别房源导出、合同导出和旧应用存储快照；识别失败时不写入任何现有数据。
3. 先预览各域记录数、图片数、冲突和不支持字段，再原子导入；取消不遗留资源；重复导入幂等。
4. 不存在新领域模型的旧实体先扩展 schema，或完整保存为带版本的待迁移数据；不得静默丢字段。
5. 云端测试使用脱敏 fixture，覆盖旧两种导出格式、不同 ID 冲突、中文路径、缺图、关联和全量 ZIP 往返。
6. 补充用户入口测试：无物品但有车辆/植物/住家/任务时仍可导出，UI 导入后每个领域及照片均恢复。

## 3. 原目录 O 独有的云盘/OSS 代码

这些功能是旧配套服务及独立网页；不是 Flutter 当前已有的本地照片/ZIP 功能。客户端对应调用见 `A/managers/Pan123Manager.ets:117` 分片上传，`:238` 创建任务，`:349` 建目录，`:381` 列目录，`:410` 建用户上传目录。

| ID | 功能 | O 旧实现证据 | Flutter 边界证据 | 状态和旧代码限制 |
|---|---|---|---|---|
| O01 | 123 云盘文件上传、下载链接、列表、详情 | `O/123pan_client/routes/fileRoute.js:19` 上传、`:43` 下载、`:59` 列表、`:109` 详情；`O/123pan_client/api/upload.js:86` 实际分片编排 | `F/lib/services/image_picker_service.dart:32` 为本机选择；`F/lib/services/image_asset_store_io.dart:36` 为本地保存；pubspec 无 HTTP 客户端，lib 中无云盘 HTTP 链路 | **缺失**。需新服务契约和客户端入口，不应把服务端凭据移入 app。 |
| O02 | 文件夹与用户上传目录 | `O/123pan_client/routes/fileRoute.js:78`、`:93` 路由；`api/upload.js:77` mkDir | 同 O01，本地图片目录不等于云端目录 | **缺失 / 旧版未闭环**。fileRoute.js:13 只导入 uploadFile/createFile，mkdir 路由调用的 mkDir 未导入。 |
| O03 | 分片上传、秒传、断点续传、合并轮询 | `O/123pan_client/api/upload.js:30` 创建、`:53` 已传分片、`:86` 编排；`:93` 秒传判断；`:122` 已传分片 map；`:173` 轮询 | `F/lib/services/image_asset_store_io.dart:36` 只本地 bytes 写入 | **缺失 / 原 fileRoute 接线不完整**。`routes/fileRoute.js:142/156/170/184` 引用多个未导入 helper；OSS 路由有独立导入，需要按实际客户端路径复核。 |
| O04 | OSS 文件管理 API | `O/123pan_client/routes/ossRoute.js:23` 上传、`:43` 建目录、`:59` 列表、`:73` 详情、`:89` 删除、`:107` 起分片流程 | 同 O01 | **缺失**。必须保留旧服务源文件，迁移应用不代表已迁移服务。 |
| O05 | OSS 浏览器工具：点击/拖拽上传、创建目录、表格列表、刷新、删除确认 | `O/123pan_client/ossweb/index.html:20` 目录、`:30` 上传、`:52` 列表；`script.js:22` 文件选择、`:40` 拖拽、`:54` 上传、`:100` 建目录、`:130` 拉取、`:166` 删除确认、`:188` 刷新 | `F/lib/screens/settings_page.dart:125` 为本地数据设置；Flutter 路由 `home_page.dart:243` 和 `:477` 没有 OSS 管理页 | **缺失**。旧上传进度 `script.js:67` 是模拟 30% 后完成，不应写成已具有真实字节进度。 |
| O06 | 云盘文件重命名/批量重命名、回收、恢复、永久删除、移动 | `O/123pan_client/api/files.js:8/18/26/32/38/60` 已有 SDK 请求函数 | Flutter 只有 `LifeItem.archived`（`life_item.dart:85`）和本地恢复 UI（`settings_page.dart:302`） | **缺失 / 旧版未闭环**。这些 wrapper 未在当前 fileRoute 暴露对应路由，不能计为已交付 app 菜单。 |
| O07 | 分享链接、付费分享、有效期/提取码/流量开关 | `O/123pan_client/api/share.js:7/19/34/45` | Flutter 设置/详情页没有分享链路，`life_item.dart:70` 字段集合无分享元数据 | **缺失 / 旧版未闭环**。index.js 只有 import，无对应 route；保留为后续服务能力，不声称旧 UI 已交付。 |
| O08 | 直链启停与访问日志 | `O/123pan_client/api/direct_link.js:9/21/33/38` | Flutter 无云盘 service | **缺失 / 旧版未闭环**。wrapper 存在，当前 index.js 未暴露 route。 |
| O09 | 离线下载任务与进度 | `O/123pan_client/api/offline_download.js:9` 创建、`:24` 进度；`index.js:67` 创建 route，`:80` 进度 route | Flutter 无网络下载任务模型或服务；`life_workspace.dart:592` 是生活待办 | **缺失 / 旧版进度路由错误**。index.js:80 的处理实际调用 getUserInfo，不是 getOfflineDownloadInfo。 |
| O10 | 云盘账户信息与 token 续期 | `O/123pan_client/index.js:55` 用户信息；`api/auth.js:11` 获取/缓存 token，读取服务端环境并刷新 | Flutter `main.dart:39` 仅 locale 状态，当前无账户/认证 service | **缺失**。凭据只应存在后端安全存储，不迁入公开仓或移动端。 |
| O11 | 公共列表到详情的自适应样板 | `O/common/src/main/ets/pages/ListLongTakeTransitionPageOne.ets:38` 是固定 8 条样板数据，`:50` 跳详情；`:112` 小屏一列/大屏两列 | Flutter 原生 navigation / list 不等于该 ArkUI 样板 | **旧版样板，不计业务功能缺失**。没有用户数据编辑/持久化；保存源代码即可，不应凭“备忘录”文案创造新业务需求。 |

## 4. 副本客户端逐功能对照



副本客户端按 43 个功能单元分解：**完整 3、部分 14、缺失 26**。这是源码覆盖计数；包含下表明确注明的旧端休眠/未闭环实现，不能转换成“26 个旧端可用功能全部丢失”。

`P/` = `C/products/nestdiary/src/main/resources/base/profile/`。缺失功能的共用新侧边界：`F/lib/models/life_workspace.dart:618` 只保存五个实体集合；`F/lib/screens/home_page.dart:243` 仅导航 home、vehicle、plant、task；各表项同时核对了页面逻辑与对应模型。

| ID | 功能和旧工程可达性 | 旧实现证据 | Flutter 对应证据、状态和差距 |
|---|---|---|---|
| C01 | 个人物品新增、编辑、详情、删除；页面已注册，主入口被注释 | `A/pages/items/PersonalItemsPage.ets:43`、`:50`；`A/pages/items/PersonalItemEditPage.ets:61`；`A/managers/PersonalItemManager.ets:83`、`:97`、`:125` | **完整**：基础物品 CRUD 存在，`F/lib/screens/home_page.dart:171`、`:204`；`F/lib/screens/item_editor_page.dart:295`。仅指基本 CRUD。 |
| C02 | 电子产品/家具/家电/收藏品/文档/首饰/车辆/衣服/其他分类和筛选 | `A/common/model/PersonalItemModels.ets:8`；`A/pages/items/PersonalItemsPage.ets:29`、`:138` | **部分**：`F/lib/models/life_item.dart:3` 只有衣食住行四类，`:95` 为扩展字段；`F/lib/screens/home_page.dart:890` 有新分类筛选，缺旧九类无损映射。 |
| C03 | 物品购入价、当前价值、估值总额、通用型号 | `A/common/model/PersonalItemModels.ets:23`；`A/pages/items/PersonalItemEditPage.ets:69`；`A/pages/items/PersonalItemsPage.ets:110` | **部分**：`F/lib/models/life_item.dart:88` 购入价、`:90` 序列号；`:35` 仅出行分类有型号扩展字段；`F/lib/screens/statistics_page.dart:15` 无当前估值汇总。 |
| C04 | 已存物品多图展示 | `A/pages/items/PersonalItemDetailPage.ets:137` | **完整**：`F/lib/screens/item_detail_page.dart:183` 图片轮播；`F/lib/screens/media_preview_page.dart:59`、`:121` 大图缩放。旧编辑页未提供保存 photos 入口，旧照片上传不算已交付。 |
| C05 | 穿搭日志 CRUD、日期/场合/天气/温度/照片/星级/标签、最近和收藏；主入口休眠 | `A/pages/outfit/OutfitEditPage.ets:51`；`A/managers/OutfitManager.ets:23`、`:50`、`:58`、`:70`；`A/pages/outfit/OutfitPage.ets:52` | **缺失**：`F/lib/models/life_workspace.dart:618` 无 OutfitRecord；`F/lib/screens/home_page.dart:243` 无穿搭路由。旧 clothingIds 保存为 []，编辑页 `:55` 留 TODO；`OutfitPage.ets:321` 详情指向不存在文件。 |
| C06 | 房源 CRUD：名称、地址、门牌、面积、户型、朝向、房东、参考租金、状态 | `A/common/model/PropertyInfo.ets:35`；`A/pages/sub/HouseInfoEditPageIndex.ets:244`；`A/managers/PropertyManager.ets:159`、`:184`、`:204` | **部分**：`F/lib/models/life_workspace.dart:249` HomeRecord 只有 name/kind/room/status/cost/notes 等；`F/lib/screens/home_records_page.dart:184` 编辑缺地址、房东、户型等专用字段。 |
| C07 | 房源照片选择、删除、封面及详情 | `A/pages/sub/HouseInfoEditPageIndex.ets:760`、`:835`、`:851`；`A/pages/sub/PropertyDetailPage.ets:476` | **部分**：`F/lib/screens/home_records_page.dart:199` 仅保留 previous.imagePaths；`:383` 详情无住家照片展示。模型已有路径不等于用户能添加和查看。 |
| C08 | 房源搜索、全部/空闲/已出租/维修中筛选、统计卡片跳转 | `A/pages/home/PropertyListTab.ets:59`、`:108`、`:424`、`:481`；`A/managers/PropertyManager.ets:36` | **缺失**：`F/lib/screens/home_records_page.dart:85` 直接列 `_homes`，无对应搜索、状态筛选或卡片跳转。 |
| C09 | 房源选址、打开外部地图 | `A/pages/sub/HouseInfoEditPageIndex.ets:289`；`A/pages/home/PropertyListTab.ets:146` | **缺失**：`F/lib/models/life_workspace.dart:249` 没有地址坐标；`F/lib/screens/home_records_page.dart:214` 无地图入口。 |
| C10 | 房屋设施清单、数量、品牌型号、备注 | `A/common/model/PropertyInfo.ets:16`；`A/pages/sub/HouseInfoEditPageIndex.ets:98`、`:357`、`:620` | **部分**：`F/lib/models/life_workspace.dart:123` HomeAsset 缺数量、品牌型号；`F/lib/screens/home_records_page.dart:346`、`:502` 支持名称/房间/状态/成本/备注。 |
| C11 | 租入/出租/自有合同、租期、租金、房源/房东/租户/收款方式关联 | `A/common/model/RentalInfo.ets:17`；`A/pages/sub/HouseRentInfoEditPageIndex.ets:438`、`:909`、`:1028`；`A/managers/PropertyManager.ets:321` | **缺失**：`F/lib/models/life_workspace.dart:249` HomeRecord 不含合同语义；`:618` 没有租约集合或关联关系。 |
| C12 | 合同搜索、出租中/30天内到期/已到期分类、删除解除房源关联 | `A/pages/home/HouseListTab.ets:237`、`:266`、`:413`、`:657`、`:690` | **缺失**：`F/lib/models/life_workspace.dart:618` 没有租约集合；`F/lib/screens/home_records_page.dart:85` 无租约筛选。 |
| C13 | 合同二维码分享、扫码导入、按联系人身份校验 | `A/pages/home/HouseListTab.ets:98`、`:122`、`:585`、`:625` | **缺失**：`F/lib/screens/home_page.dart:373` 仅文件备份导入；`F/lib/services/image_picker_service.dart:67` 无扫码流程。 |
| C14 | 历史合同列表、搜索、删除、恢复活跃合同、租期统计 | `A/pages/home/HomeTab.ets:88`；`A/pages/sub/HistoryPage.ets:56`、`:86`、`:97`、`:125` | **缺失**：`F/lib/screens/settings_page.dart:282`、`:302` 只恢复归档物品，不是历史合同。 |
| C15 | 租户资料、身份证号/正反面、紧急联系人、职业单位、头像 | `A/pages/HomeIndex.ets:781`；`A/pages/sub/TenantListPageIndex.ets:669`；`A/pages/sub/TenantInfoEditPage.ets:68`、`:443` | **缺失**：`F/lib/models/life_workspace.dart:618` 没有租户或联系人实体；`F/lib/screens/home_page.dart:243` 无对应入口。 |
| C16 | 系统通讯录选择、租约/房东联系人关联 | `A/pages/sub/TenantListPageIndex.ets:75`；`A/pages/sub/HouseRentInfoEditPageIndex.ets:414`、`:490` | **缺失**：`F/lib/screens/home_records_page.dart:214` 没有系统联系人；`F/lib/models/life_workspace.dart:249` 无联系人关联。旧身份证 OCR 组件未接 UI，另记下方。 |
| C17 | 费用分类、日期、金额、已支付状态及 CRUD | `A/pages/home/HomeTab.ets:82`；`A/pages/sub/ExpenseManagementPage.ets:173`、`:232`、`:264`、`:275` | **缺失**：`F/lib/models/life_workspace.dart:249` 住家单项 cost、`:188` 维护条目不含费用账本、支付状态或分类集合。 |
| C18 | 租户费用分摊、参与人、均分/比例金额、持久化 | `A/pages/sub/ExpenseManagementPage.ets:292`、`:319`、`:362`、`:384` | **缺失**：`F/lib/models/life_workspace.dart:618` 没有分摊和参与人模型；`F/lib/screens/home_records_page.dart:383` 无分摊 UI。 |
| C19 | 水/电/气抄表、上次读数、单价、用量费用、自动账单 | `A/pages/home/HomeTab.ets:70`；`A/pages/sub/MeterReadingPage.ets:173`、`:214`、`:257`、`:326`、`:446` | **缺失**：`F/lib/screens/home_records_page.dart:540` 的 utility 仅设施分类；`F/lib/models/life_workspace.dart:123` 没有读数/结算。 |
| C20 | 周/月/年租赁、费用、支付、抄表统计，房源范围过滤 | `A/pages/home/HomeTab.ets:64`；`A/pages/sub/RentStatisticsPage.ets:103`、`:125`、`:158`、`:184` | **缺失**：`F/lib/screens/statistics_page.dart:15` 只统计物品，数据源无租赁/账单。 |
| C21 | 微信/支付宝/银行卡收款方式 CRUD、二维码、敏感字段遮罩 | `A/pages/HomeIndex.ets:806`；`A/pages/sub/PaymentMethodsPage.ets:91`、`:147`、`:206`；`A/pages/sub/PropertyDetailPage.ets:841`、`:865`、`:903` | **缺失**：`F/lib/models/life_workspace.dart:618` 无收款方式；`F/lib/screens/settings_page.dart:33` 无对应页面。 |
| C22 | 房源多个 Wi-Fi、PPPoE/DHCP/静态IP、Portal 配置 | `A/pages/sub/view/HouseInfoQuickItemComponents.ets:92`；`A/pages/sub/NetworkConfigPage.ets:94`、`:151`、`:243`、`:573`；`A/common/model/NetworkInfo.ets:6` | **缺失**：`F/lib/models/life_workspace.dart:249` 房屋无网络配置；`F/lib/screens/home_records_page.dart:383` 无入口。 |
| C23 | 备忘录 CRUD、重要标记、搜索、分类过滤 | `A/pages/home/HomeTab.ets:76`；`A/pages/sub/MemoPage.ets:61`、`:110`、`:146`、`:157` | **缺失**：`F/lib/models/life_workspace.dart:592` LifeTask 和各实体 notes 不等于独立备忘录；`:618` 无 memo 集合。 |
| C24 | 租约提醒 CRUD、完成、类别、临近/逾期 | `A/pages/sub/view/RentInfoQuickItemComponents.ets:78`；`A/pages/sub/ReminderPage.ets:112`、`:159`、`:192`、`:203`、`:220` | **部分**：`F/lib/screens/task_page.dart:50`、`:76` 有通用任务；`F/lib/services/item_insights.dart:33` 有物品到期提示，缺租约关联和旧类别。 |
| C25 | 维修台账、分类/状态筛选、承包商和电话；旧页注册但主入口未找到 | `A/pages/sub/MaintenanceRecordPage.ets:51`、`:77`；`P/main_pages.json` 注册页；RouteConstants 仅声明 | **部分**：`F/lib/models/life_workspace.dart:188`、`F/lib/screens/home_records_page.dart:364`、`:607` 有标题/费用/日期/重复/完成，缺承包商、电话、类别和列表筛选。 |
| C26 | 房屋巡检模板、逐项状态、巡检人、总评；旧入口未连通 | `A/pages/sub/InspectionChecklistPage.ets:18`、`:33`、`:49`；`A/pages/sub/HouseInspectionPage.ets:34` | **缺失**：`F/lib/models/life_workspace.dart:618` 无巡检/模板；`F/lib/screens/home_records_page.dart:383` 无入口。旧端不能标完整交付。 |
| C27 | 入住/退租记录、按房间拍照；旧编辑路由未注册 | `A/pages/sub/view/HouseInfoQuickItemComponents.ets:71`；`A/pages/sub/MoveInOutPage.ets:34`；`A/pages/sub/MoveInOutRecordEditPage.ets:53`、`:88` | **缺失**：`F/lib/models/life_workspace.dart:618` 无迁入迁出实体。旧编辑页存在但 `P/main_pages.json` 无注册，旧操作链不闭合。 |
| C28 | 入住/退租照片对比；旧图像是占位 | `A/pages/sub/PhotoComparisonPage.ets:16`、`:78`、`:125` | **缺失**：`F/lib/screens/media_preview_page.dart:55` 只有单序列 PageView，非双侧对比。旧端仅显示数量和图标并留 TODO，不能称已有真实照片对比。 |
| C29 | 全局待办创建、编辑、完成、删除、类别过滤、可折叠日历 | `A/pages/home/TodoAndAppointmentPage.ets:99`、`:122`、`:130`、`:202`、`:225`、`:692` | **部分**：`F/lib/screens/task_page.dart:33`、`:50`、`:76`、`:241` 有创建/编辑/完成/优先级/重复；缺删除、类别列表过滤和页面日历。 |
| C30 | 看房预约：房东/租户角色、联系人、地址、日期、分类、删除 | `A/pages/home/TodoAndAppointmentPage.ets:146`、`:184`、`:212`、`:273` | **缺失**：`F/lib/models/life_workspace.dart:592` LifeTask 无预约角色和联系人；`F/lib/screens/task_page.dart:241` 无预约表单。 |
| C31 | 车辆 CRUD、车辆类型、车牌/品牌/型号/颜色/购入日期 | `A/pages/sub/view/VehicleListComponents.ets:29`、`:40`、`:74`；`A/common/model/VehicleInfo.ets:4`、`:14`；`A/managers/VehicleManager.ets:77` | **部分**：`F/lib/screens/vehicle_list_page.dart:45`、`:53` 和编辑页 `:148` 有 CRUD；`F/lib/models/life_workspace.dart:496` 缺 electric_bicycle 车辆类型、颜色；energyType 不等于 vehicleType。 |
| C32 | 加油/充电记录新增和查看：数量、金额、日期、里程、地点 | `A/pages/vehicle/VehicleRecordEditPage.ets:154`；`A/pages/vehicle/VehicleDetailPage.ets:379`；`A/managers/VehicleManager.ets:270` | **完整**：`F/lib/models/life_workspace.dart:322`、`:372`；`F/lib/screens/vehicle_detail_page.dart:188`、`:189`；记录编辑 `vehicle_record_editor_page.dart:338` 覆盖这些字段。本单元不含删除。 |
| C33 | 保养和维修独立记录、类型、时间、里程、费用、地点、备注 | `A/pages/vehicle/VehicleRecordEditPage.ets:98`、`:136`；`A/pages/vehicle/VehicleDetailPage.ets:213`、`:323` | **部分**：`F/lib/models/life_workspace.dart:402`、`:453` 有 maintenance/expense；`F/lib/screens/vehicle_detail_page.dart:103` 缺独立 repair 类型和结构化维修分类。 |
| C34 | 保险记录：险种、保险公司、单号、起止日期、保费 | `A/pages/vehicle/VehicleRecordEditPage.ets:117`；`A/pages/vehicle/VehicleDetailPage.ets:269` | **部分**：`F/lib/models/life_workspace.dart:475` VehicleDocument 仅 kind/expiryDate/notes/imagePaths；`F/lib/screens/vehicle_record_editor_page.dart:352`、`:428` 缺公司、单号、开始日、保费。 |
| C35 | 植物列表、类别/位置/名称筛选、健康状态、浇水/施肥标记；旧详情点击空实现 | `A/pages/garden/PlantListTab.ets:22`、`:50`、`:66`、`:238`、`:260`；`A/managers/garden/PlantManager.ets:156` | **部分**：`F/lib/screens/garden_page.dart:82`、`:128`、`:227` 有 CRUD/物种/位置/光照/养护；`F/lib/models/life_workspace.dart:564` 缺分类、搜索和结构化健康状态。 |
| C36 | 养护、肥料/用量、生长测量、病虫害/治愈；旧 manager 存在但记录页目标缺失 | `A/managers/garden/WateringManager.ets:16`、`:113`；`FertilizingManager.ets:14`；`GrowthManager.ets:13`、`:65`；`PestManager.ets:14`、`:88`；`A/pages/garden/GardenHomeTab.ets:429` | **部分**：`F/lib/screens/garden_page.dart:342`、`:384` 仅追加当前时刻 water/fertilize；`F/lib/models/life_workspace.dart:534` 无用量/肥料类型、成长指标和病虫害，记录 CRUD 也未接。 |
| C37 | 租赁知识按租户/房东、类别、全文关键词筛选及 Markdown 详情 | `A/pages/HomeIndex.ets:757`；`A/pages/knowledge/RentalKnowledgePage.ets:57`、`:110`；`A/pages/knowledge/RentalKnowledgeDetailPage.ets:50`、`:60` | **缺失**：`F/lib/screens/home_page.dart:243` 无知识路由；`F/lib/models/life_workspace.dart:618` 无知识域。旧详情实际通过 NavPathStack，不能因旧 router.pushUrl 被注释误判。 |
| C38 | 签到、连续天数、经验/等级、生活币、每日任务、成就、历史及答题奖励 | `A/pages/HomeIndex.ets:616`；`A/pages/reward/RewardCenterPage.ets:22`；`A/managers/RewardManager.ets:177`、`:306`、`:579`、`:752`、`:841`；`A/pages/sub/view/QuizPageComponents.ets:114`、`:123`、`:200`、`:316` | **缺失**：`F/lib/models/life_workspace.dart:592` LifeTask 无奖励字段；`:618` 无奖励/答题集合；`F/lib/screens/home_page.dart:243` 无模块入口。实施时拆为奖励和答题任务。 |
| C39 | 运动/美食/周末/清洁/穿搭随机转盘 | `A/pages/home/HomeTab.ets:604`；`A/pages/fun/WheelCollectionPage.ets:9`、`:103`；`A/common/components/LuckyWheel.ets:13` | **缺失**：`F/lib/screens/home_page.dart:243`、`:477` 无转盘；`F/lib/models/life_workspace.dart:618` 无配置模型。 |
| C40 | 华为登录、资料编辑、头像、手机号授权、退出登录 | `A/pages/HomeIndex.ets:503`；`A/pages/account/LoginPageIndex.ets:35`；`A/managers/AccountManager.ets:69`、`:212`、`:373`、`:456`、`:521` | **缺失**：`F/lib/screens/settings_page.dart:33` 无账户入口；`F/lib/models/life_workspace.dart:618` 无 UserInfo，`F/lib/main.dart:39` 状态仅 locale。 |
| C41 | 植物提醒暂停/延后/完成及系统通知 manager；旧设置 UI 未闭合 | `A/managers/garden/PlantReminderManager.ets:18`、`:250`、`:349`、`:374`；`A/managers/garden/NotificationManager.ets:32`、`:68` | **部分**：`F/lib/screens/garden_page.dart:128`、`F/lib/services/life_assistant_insights.dart:131` 有应用内到期提示；无系统调度、延后和启停。旧 manager 不能当成已有完整提醒设置页。 |
| C42 | 花园养护知识分类/搜索/Markdown；旧卡片详情点击为空 | `A/pages/garden/PlantKnowledgeTab.ets:13`、`:20`、`:117`、`:171` | **缺失**：`F/lib/screens/garden_page.dart:82` 只有植物列表；`F/lib/models/life_workspace.dart:618` 无知识集。旧列表可用、详情未实现，应分开验收。 |
| C43 | 生活币兑换商店、已拥有物品；旧入口被注释 | `A/pages/reward/RewardShopPage.ets:97`；`A/managers/RewardManager.ets:880`、`:903`；`A/pages/reward/RewardCenterPage.ets:90` | **缺失**：`F/lib/models/life_workspace.dart:618` 无兑换库存，`F/lib/screens/settings_page.dart:33` 无入口；列作旧休眠实现。 |

### 旧代码未完成/休眠边界与迁移要求

- 个人物品和穿搭主菜单被整段注释：`A/pages/HomeIndex.ets:685`、`:724`。页面与持久化实现要保存，是否恢复为新入口应作为独立子任务。
- `A/pages/sub/view/CardRecognitionComponent.ets:60`、`:88` 有识别调用，但没有调用页面或注册路由。租户编辑实际仅选身份证照片，不能称已实现身份证 OCR。
- `A/pages/sub/HouseDetailPage.ets:164` 有拨号 handler，但 `:214` 后对应联系人 UI 被注释，不能把 handler 当作可达功能。
- `A/pages/garden/GardenHomeTab.ets:432` 等指向缺失 AddPlantPage、WateringRecordPage、FertilizingRecordPage、AddGrowthRecordPage、PestManagementPage；知识快捷操作只留注释。
- `A/pages/sub/MoveInOutPage.ets:38` 跳转到现存但未注册的 MoveInOutRecordEditPage，完整流程不能验收为可用。
- 维修/巡检/照片对比页虽注册路由，全源码没有主流程调用证据。照片对比仍是图标/数量占位（C28）。
- 云图片有实际接线：`A/components/PanImageUploader.ets:132` 建用户目录并上传；`A/pages/sub/PaymentMethodsPage.ets:491`、`:560` 真正调用它。此范围是收款二维码图片上传，不是完整业务数据云同步；O01–O04 后续应以该真实调用链作为验收入口。

### 字段与功能验收进一步拆分

- C06–C22 不能仅扩大 HomeRecord.notes；必须保留房源/合同/租户/账单/抄表/分摊/收款/网络的独立字段与关联。
- C31–C34 不能把 insurance 公司/单号/保费塞入 notes 或把 vehicleType 映射到 energyType；数据语义不同。
- C29 要保留删除、分类过滤和日历；C02、C08、C12、C20、C35 保留原有筛选和统计范围；每次页面实现对照操作清单。
- C38、C39、C40 是整块缺失模块，需要独立任务和 PR；C05、C26–C28、C41、C43 的旧休眠/未闭合部分单列，避免把“旧源码存在”误当用户已授权改变当前导航。

## 5. 后续实施顺序和分工

### P0：保证旧数据和源码不丢失

- [ ] L01 在新工作区建立长期 Trellis 主任务及功能子任务；把本报告去除临时占位后提交为 research。旧项目源码先做脱敏保留，禁止直接提交 `.env`、签名材料、README 中口令、构建目录、node_modules、oh_modules。
- [ ] L02 完成 D01–D04 的数据 schema/照片兼容层设计与云端 fixture 测试，保留导入回滚和原数据备份。
- [ ] L03 接通 D05–D06 的 workspace 备份 UI，并做无物品时导出和跨域恢复的 GitHub Actions 测试。
- [ ] L04 为所有客户端菜单、列表/网格切换、筛选/排序、导出/导入、批量操作、删除确认建立功能验收清单；迁移一项勾一项，禁止依“有同名页面”判完成。

### P1：按领域补齐应用功能

- [ ] L05 租赁/房源/租客/合同、费用/抄表/水电价格、收款方式/网络、维修/验房/搬入搬出/照片对比、预约和历史。
- [ ] L06 物品细分类及特有字段、穿搭记录、状态/列表操作差异。
- [ ] L07 车辆字段及记录覆盖、花园生长/病虫害/知识/系统通知、全局待办映射。
- [ ] L08 账户登录/资料、后端同步、云图片/OSS 服务及权限契约。先修旧代理明确接线缺口，再以新版本契约接入；不复制旧端点错误。

### P2：交互和附加模块

- [ ] L09 奖励/签到/积分历史/成就/兑换、知识/答题、趣味转盘模块，逐项保持旧功能入口和规则。
- [ ] L10 鸿蒙系统备份、系统通知、暗色/平板适配、Web 图片支持及其他平台差异。各项由云端平台 CI 和目标设备验收形成证据。
- [ ] L11 独立 OSS 网页及旧 SDK wrapper 能力明确产品归属；未使用 wrapper 保留代码和任务，不把它们自动当成需要出现在 LifeTool 首页的功能。

### 推荐四个 Pi 的新目录分工

1. Pi A：数据 schema、旧格式导入和备份 UI；先完成 P0。
2. Pi B：房产/租赁/费用/验房/搬家/预约领域。
3. Pi C：物品/穿搭/车辆/花园，对每个模型字段及页面操作做对照。
4. Pi D：账户/后端/云图片、奖励/知识/转盘，以及跨领域审查。

Codex 维护总清单、整合 PR、查 GitHub Actions。watchdog 只负责存活、429 重试与会话轮数；不得把“请求已经发送”视为任务验收完成。所有 agent 以新目录为实现位置，且不得本机测试/构建/安装；提交遵循 Conventional Commits，无 AI 署名。

## 6. 验证现状、保留决定与交接门槛

- Flutter 当前测试源码包括 `test/workspace_test.dart:37` 模型往返、`:147` service archive 往返、`:160` 不安全路径/checksum；`test/widget_test.dart:35` 物品备份、`:163` 首页入口；`test/vehicle_test.dart:42` 列表、`:91` 油耗表单；`test/home_garden_test.dart:8` 住家、`:35` 植物护理；`test/task_test.dart:25` 助手排序、`:83` 任务持久化。本次没有执行这些测试。
- 上述测试没有证明 NestDiary 原始数据可导入，也没有证明全部旧 UI 功能已迁移。后续必须以新增脱敏测试和云端 run ID 验收。
- **NestDiary 与 NestDiary - 副本两目录现在都不能删除。** O 独有云盘后端，C 独有主应用和账户后端；它们没有被完整保存进 Flutter 仓库，且功能/数据适配未完成。
- `D:/MyOtherNewProj/lifetool` 是否可删除，由主迁移任务的旧/新/GitHub 三方源码一致性、未追踪/忽略文件清单和 worktree 依赖单独决定。不能用 Flutter Git 干净来推导两个 NestDiary 目录可删除。
- 发布前凭据阻断仍适用：历史 `lifetool_ohos/build-profile.json5` 曾含签名口令；旧 `api_client/README.md` 和 `.env` 也有敏感内容。本报告不保存任何值，公开仓只允许脱敏设计、相对路径、接口契约和合法源码。

## 7. 完成记录模板

每个功能项由接手 agent 追加：状态、实现提交 SHA、PR、GitHub Actions run ID、平台/设备验收、旧数据 fixture 名称、未完成字段和下一项。当前报告是源码审计，不改写旧任务完成状态。


