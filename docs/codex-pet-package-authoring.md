# Codex 宠物可导入包制作规范

本文档面向自动化 Agent 和宠物制作者，描述 `cedex-Theme` 当前支持的 `.codexpet` 格式。

## 1. 需要准备的素材

必须准备：

- 一张宠物图片，格式为 PNG、JPEG 或 WebP；强烈推荐带透明通道的 PNG。
- 一个 UTF-8 编码的 `pet.json`。

宠物图建议：

- 推荐 512–1536 像素，完整主体居中并保留少量安全边距。
- 使用透明背景，不要保留方形底色、场景、地面、文字、水印或大面积投影。
- 主体应有清晰轮廓，避免烟雾、玻璃、细碎毛发等难以抠图的半透明材质。
- 单图不得超过 16 MiB；宽和高分别不得超过 16384 像素；总像素不得超过 5000 万。

如果使用生图制作透明宠物，推荐先生成纯色绿幕，再抠为透明 PNG。生成提示必须要求：纯色背景、无渐变、无地面、无接触阴影、无反射、无文字、主体完整且不裁切。

## 2. `pet.json` 最终格式

```json
{
  "schemaVersion": 1,
  "id": "pet-example",
  "name": "示例宠物",
  "image": "pet.png",
  "position": "bottom-right",
  "size": "medium",
  "motion": "float"
}
```

字段约束：

- `schemaVersion`：必须是数字 `1`。
- `id`：1–64 位 ASCII 字母、数字、点、下划线或连字符；首位必须是字母或数字。ID 是安装冲突键。
- `name`：1–80 个可见字符，显示在宠物库中。
- `image`：包根目录中的安全文件名，不得包含路径、冒号或 Windows 保留名称。
- `position`：`bottom-left` 或 `bottom-right`。
- `size`：`small`、`medium` 或 `large`。
- `motion`：`none` 或 `float`。`float` 是轻微上下悬浮，并会遵守系统“减少动态效果”设置。

不能添加其他字段。

## 3. 包根目录结构

`.codexpet` 本质上是受限 ZIP。包根目录必须且只能包含两个文件：

```text
pet.json
pet.png
```

图片文件名必须与 `pet.json.image` 完全一致。不能包含子目录、绿幕原图、预览图、说明文件、重复条目或隐藏文件。

## 4. 制作流程

1. 准备或生成单个宠物主体图片。
2. 将背景处理为透明，检查四角 Alpha 为透明且主体边缘无明显绿边/白边。
3. 必要时裁掉过多透明边距，但保留 2%–5% 安全空间，避免悬浮时主体显得过小。
4. 创建 `pet.json`，选择默认位置、大小和动画。
5. 将 `pet.json` 和最终透明图片放在同一个空目录根部。
6. 在该目录中执行：

```powershell
Compress-Archive -LiteralPath .\pet.json, .\pet.png -DestinationPath .\pet.zip
Move-Item -LiteralPath .\pet.zip -Destination .\pet.codexpet
```

7. 在 `cedex-Theme` 控制中心打开“Codex 宠物”，点击“导入并启用”。应用会在同一次操作中安装并切换到该宠物。

## 5. 使用项目校验器验证

在仓库 `windows` 目录中执行：

```powershell
. .\scripts\config-utf8.ps1
. .\scripts\common-windows.ps1
. .\scripts\theme-windows.ps1
. .\scripts\pet-windows.ps1
. .\scripts\pet-package-windows.ps1
$state = Join-Path $env:TEMP ('pet-check-' + [guid]::NewGuid().ToString('N'))
$pet = Import-DreamSkinPetPackage -PackagePath 'D:\path\pet.codexpet' -StateRoot $state
Use-DreamSkinSavedPet -PetDirectory $pet.Directory -StateRoot $state
```

第一条操作验证并导入，第二条操作验证该宠物能被激活。

## 6. 常见失败原因

- ZIP 内包含绿幕源图、预览图或外层目录。
- `pet.json` 不在 ZIP 根目录。
- `pet.json.image` 与图片文件名不一致。
- JSON 含未知字段、非法枚举、尾随逗号或不是严格 UTF-8。
- 图片损坏、超限或扩展名与实际格式不一致。
- `id` 与本地已有宠物重复；导入器不会覆盖已安装宠物。
- PNG 看似黑底或白底但实际上没有 Alpha 通道。应检查像素透明度，不要只看图片查看器的背景色。
