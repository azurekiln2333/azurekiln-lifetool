# 完整资源备份与生活工具功能升级

## Goal

将当前只能保存单张 Base64 图片和 JSON 的生活物品工具升级为可长期使用的本地资源管理应用：图片真实保存到应用数据目录，支持多图轮播和大图查看，完整备份包含数据与图片资源，OHOS 导入导出统一调用鸿蒙系统 Picker，设置和语言功能进入独立子页面。

## Confirmed Requirements

- 图片资源保存到应用数据目录下的 `images/` 文件夹，不继续把大图长期塞进 JSON/Base64。
- 导入的图片使用物品 ID、时间戳或唯一资源名重命名，避免原文件名冲突。
- 一个物品支持多张图片，编辑页和详情页支持轮播；详情页支持大图预览、缩放和图片文件大小显示。
- “使用说明”等内容支持附加图片，至少覆盖食品/药品的使用说明字段。
- 完整导出不是单独 JSON，而是包含 `items.json` 与 `images/` 资源的 ZIP 备份包；先在应用数据目录生成，再通过 Picker 选择导出位置。
- 完整导入通过 Picker 选择备份包，恢复 JSON 和图片资源，并处理 ID/文件名冲突。
- OHOS 图片、备份包导入和备份包导出使用鸿蒙系统 Picker；非 OHOS 平台保留可用的现有平台实现。
- 删除首页右上角重复的数据操作菜单；数据导入导出移动到设置子页面。
- 第三页设置改为独立设置入口和子页面，不把所有设置内容平铺在首页。
- 所有用户可见文字进入本地化资源，不在页面中直接写中文；至少支持简体中文和英文，并可持久化切换。
- 分类统计显示真实已保存数据；数量/单位为空时不显示多余单位文本。
- 总览第三页增加真实可用的存储、媒体、语言、备份、使用说明/关于等设置入口，不注入虚假业务数据。

## Compatibility

- 继续读取现有 `LifeItem` JSON。
- 现有 `imageBase64` 数据需要在加载或保存时迁移到 `images/`，迁移成功后以资源路径为主；旧字段保留读取兼容，避免已有数据直接丢失。
- 新备份格式升级版本号，旧 JSON 备份仍可被识别并转换为新资源结构。

## Acceptance Criteria

1. 新增或编辑物品后，图片文件出现在应用数据目录的 `lifetool/images/`，JSON 只保存相对资源路径和必要元数据。
2. OHOS 点击添加图片时弹出系统 Photo Picker，可一次选择多张图片；选择后编辑页可看到缩略图并可删除/排序。
3. 详情页可横向轮播全部图片，点击后进入可缩放的大图预览，并显示当前图片文件大小；无资源时显示本地化空状态。
4. 食品/药品的使用说明支持添加图片，并能在详情页查看。
5. 导出会生成 ZIP，至少包含 `items.json`、`images/` 和备份元数据；OHOS 通过 Document Picker 选择目标文件并成功写入。
6. 导入通过 OHOS Document Picker 选择 ZIP，能恢复物品、普通图片和使用说明图片；同名资源不会覆盖错误文件。
7. 删除首页右上角数据菜单后，导入导出仍可从设置子页面完成。
8. 设置页包含独立子页面，语言切换后首页、编辑页、详情页、对话框和错误提示均不再出现硬编码中文。
9. 空数据时分类计数为真实的 0；有数据时衣/食/住/行计数分别准确，数量字段没有单位时不显示多余空格或“单位”。
10. `flutter analyze`、`flutter test` 和 OHOS HAP 构建通过；补充资源迁移、ZIP 往返、冲突重命名和本地化相关测试。

## Out Of Scope

- 不生成 MP4 或其他视频文件；本次“导出完整备份包”只生成包含 JSON 和图片资源的 ZIP。
- 不接入云同步、账号体系或远程数据库。
- 不引入虚构的库存初始数据；统计只来自本地真实记录。

## Open Questions

无。默认使用 ZIP 作为完整备份容器，备份包内资源路径使用相对路径。

## Goal

支持应用目录图片资源、多图轮播、完整ZIP备份、鸿蒙Picker导入导出、设置子页面、多语言和分类统计增强

## Requirements

- TBD

## Acceptance Criteria

- [ ] TBD

## Notes

- Keep `prd.md` focused on requirements, constraints, and acceptance criteria.
- Lightweight tasks can remain PRD-only.
- For complex tasks, add `design.md` for technical design and `implement.md` for execution planning before `task.py start`.
