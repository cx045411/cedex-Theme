# Codex 主题可导入包制作规范

本文档面向自动化 Agent 和主题制作者，描述 `cedex-Theme` 当前支持的 `.codexskin` 格式。遵守这里的素材、清单和压缩规则，即可制作能被应用导入的主题包。

## 1. 需要准备的素材

必须准备：

- 一张纯背景图，格式为 PNG、JPEG 或 WebP。
- 一个 UTF-8 编码的 `theme.json`。

可选准备：

- 一张效果参考图，仅用于确定构图、明暗、焦点和安全区，不得放入最终包。

背景图要求：

- 不要包含 Codex 窗口、侧栏、输入框、按钮、文字或其他假 UI。
- 推荐使用 16:9，建议至少 1920×1080；人物或主视觉应避开实际内容区。
- 单图不得超过 16 MiB；宽和高分别不得超过 16384 像素；总像素不得超过 5000 万。
- 图片扩展名和真实图片格式必须一致，图片必须可完整解码。

## 2. `theme.json` 最终格式

```json
{
  "schemaVersion": 1,
  "id": "theme-example",
  "name": "示例主题",
  "brandSubtitle": "OPTIONAL SUBTITLE",
  "tagline": "可选标语",
  "projectPrefix": "选择项目 · ",
  "projectLabel": "◇  选择项目",
  "statusText": "THEME ONLINE",
  "quote": "OPTIONAL QUOTE",
  "image": "background.png",
  "appearance": "dark",
  "art": {
    "focusX": 0.75,
    "focusY": 0.5,
    "safeArea": "left",
    "taskMode": "ambient"
  },
  "palette": {
    "accent": "#7658F6"
  },
  "typography": {
    "preset": "cinematic",
    "tracking": "wide"
  },
  "effects": {
    "surface": "crystal",
    "glow": "accent"
  }
}
```

字段约束：

- `schemaVersion`：必须是数字 `1`。
- `id`：1–64 位 ASCII 字母、数字、点、下划线或连字符；首位必须是字母或数字。ID 是安装冲突键，发布后不要随意修改。
- `name`：1–80 个可见字符，显示在主题库中。
- `image`：包根目录中的安全文件名，不得包含目录、斜杠、冒号或 Windows 保留名称。
- `appearance`：`auto`、`light`、`dark` 之一。
- `art.focusX`、`art.focusY`：`0` 到 `1`，分别表示背景焦点的横向和纵向比例；也可设为 `null` 让应用自动分析。
- `art.safeArea`：`auto`、`left`、`right`、`center`、`none` 之一。人物在右侧时通常选 `left`，人物在左侧时通常选 `right`。
- `art.taskMode`：`auto`、`ambient`、`banner`、`off` 之一。
- `palette.accent`：可选，必须是 `#RRGGBB`。
- `typography.preset`：`system`、`editorial`、`cinematic`、`technical` 之一。它改变标题和界面字体栈，但只使用接收方 Windows 已安装的系统字体，不随包分发字体文件。
- `typography.tracking`：`normal`、`relaxed`、`wide` 之一。`wide` 主要放大标题字距，正文仍保持可读间距。
- `effects.surface`：`default`、`glass`、`crystal` 之一。`glass` 使用中等模糊的半透明表面；`crystal` 使用更清晰的内边缘、较高饱和度和分层透明度。
- `effects.glow`：`none`、`soft`、`accent` 之一。辉光颜色由 `palette.accent` 计算，不接受任意 CSS。
- `brandSubtitle`、`tagline`、`projectPrefix`、`projectLabel`、`statusText`、`quote`：可选文本，每项最多 200 字符。这些字段是可移植主题元数据，不会替换原生 Codex 文案或添加效果图中虚构的功能。

`typography` 和 `effects` 整体可以省略；一旦提供，则各自示例中的两个子字段都必须提供。这样旧主题仍按默认 Codex 字体与表面渲染，新主题才会启用字体和材质变化。

不要添加未列出的字段，导入器会拒绝未知字段。

## 3. 包根目录结构

`.codexskin` 本质上是受限 ZIP。包根目录必须且只能包含两个文件：

```text
theme.json
background.png
```

图片文件名必须与 `theme.json.image` 完全一致，包括大小写。不能包含子目录、说明文件、效果图、缩略图、重复条目或隐藏文件。

## 4. 制作流程

1. 从效果参考图中确认人物位置、画面焦点、文字安全区、深浅外观、字体气质、表面材质和强调色。
2. 导出纯背景图，不要把参考效果图直接当背景。
3. 创建 `theme.json`，选择排版与材质预设，并确保 `id` 唯一、图片名正确、枚举值合法。
4. 将 `theme.json` 和背景图放在同一个空目录根部。
5. 在该目录中执行：

```powershell
Compress-Archive -LiteralPath .\theme.json, .\background.png -DestinationPath .\theme.zip
Move-Item -LiteralPath .\theme.zip -Destination .\theme.codexskin
```

6. 在 `cedex-Theme` 控制中心选择“导入主题包”。导入只加入本地主题库，不会自动覆盖当前主题；从主题列表选择后再切换。

## 5. 使用项目校验器验证

在仓库 `windows` 目录中执行：

```powershell
. .\scripts\config-utf8.ps1
. .\scripts\common-windows.ps1
. .\scripts\theme-windows.ps1
. .\scripts\theme-package-windows.ps1
$state = Join-Path $env:TEMP ('theme-check-' + [guid]::NewGuid().ToString('N'))
Import-DreamSkinThemePackage -PackagePath 'D:\path\theme.codexskin' -StateRoot $state
```

校验成功后会返回主题目录和清单对象。验证目录应使用临时位置，避免与本机已经安装的相同 ID 冲突。

## 6. 常见失败原因

- ZIP 内多了目录项、效果图、`Thumbs.db` 或 `desktop.ini`。
- 压缩时把外层文件夹一起打包，导致 `theme.json` 不在根目录。
- `theme.json.image` 与图片文件名不一致。
- JSON 不是严格 UTF-8、包含未知字段或尾随逗号。
- 排版或效果对象缺少必填子字段，或包含规范之外的自定义 CSS/字体路径。
- 图片超出大小/尺寸/像素限制或扩展名与内容不匹配。
- `id` 与本地已安装主题重复。导入器不会覆盖同 ID 主题。
