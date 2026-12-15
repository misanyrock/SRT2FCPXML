# SRT2FCPXML · 双语字幕转换

把一份中英双语 SRT，或两份时间码一致的单语 SRT，转换为 Final Cut Pro 项目。每句对白生成两个可编辑的 **Basic Title（基本字幕）** 片段，中文和英文可以分别调整。

**macOS 14+**　·　**Apple 芯片**　·　**SwiftUI**　·　**FCPXML 1.10**　·　[Apache-2.0](LICENSE)

![横屏模式下的双语字幕转换器，左侧预览中文在上、英文在下的效果，右侧分别调整字体和字号](docs/screenshots/landscape.jpg)

## 先试一段双语字幕

无需编译即可试用示例项目。下载 [横屏 1920 × 1080](examples/landscape-25fps.fcpxml) 或 [竖屏 1080 × 1920](examples/portrait-25fps.fcpxml) 的原始文件，在 Final Cut Pro 中选择 **文件 → 导入 → XML**。

两个示例均为 25 fps，使用[同一份 6 秒双语 SRT](examples/bilingual.srt)，各含两组对白、四个标题片段。项目只包含字幕，背景留空，方便复制到自己的时间线。

## 从源码运行

在 Apple 芯片 Mac 上安装 Xcode 或 Xcode 命令行工具，确保终端能运行 `swiftc`。项目使用系统框架，无需安装第三方依赖。

```bash
git clone https://github.com/misanyrock/SRT2FCPXML.git
cd SRT2FCPXML
./script/build_and_run.sh --build
open "./双语字幕转换.app"
```

构建脚本在仓库根目录生成本机签名的应用。当前版本未经过 Apple 公证。打开后可直接使用内置示例调整样式。

## 制作自己的双语字幕

1. **匹配视频项目。** 在窗口顶部选择与原项目一致的分辨率和帧率。29.97 fps 和 30 fps 是两个独立选项。
2. **导入 SRT。** 选择文件里的语言顺序，或先后选择中文、英文两份 SRT。工具在本机处理已准备好的译文，不提供语音识别或翻译。
3. **检查画面。** 点选字幕列表中的任意一句，点击「用截图预览」载入视频截图，再用「放大字幕」检查对比度。截图只用于预览，不随 XML 导出。
4. **调整样式。** 中英文可分别设置字体、字形、字号和颜色。切换「中文在上」或「英文在上」，再调行间距、底部留白、描边、阴影和底色。点击「另存预设」保存当前样式。
5. **导出 FCPXML。** 默认保留第一句之前的空白。勾选「将第一条字幕对齐到 0 秒」可整体前移字幕，句间停顿保持不变。

### 竖屏与横屏分别保存样式

切换画幅时，应用会恢复该画幅上一次使用的设置。横屏、竖屏和方形可分别保存多套命名预设。下图为竖屏示例，英文在上，中文使用黄色，两行共用半透明底色。

![竖屏模式下的字幕预览，英文在上，黄色中文在下，启用了半透明底色](docs/screenshots/portrait.jpg)

| 画幅 | 支持的分辨率 |
| --- | --- |
| 横屏 16∶9 | 1280 × 720、1920 × 1080、3840 × 2160 |
| 竖屏 9∶16 | 1080 × 1920、2160 × 3840 |
| 竖屏 4∶5 | 1080 × 1350 |
| 方形 1∶1 | 1080 × 1080 |

支持 23.976、24、25、29.97、30、50、59.94 和 60 fps。字幕起止时间会对齐到最近的视频帧。

## SRT 文件格式

推荐使用 UTF-8 编码，也支持带 BOM 的 UTF-16。每条字幕之间留一个空行。

```srt
1
00:00:00,000 --> 00:00:03,000
大家好，欢迎回来。
Hi everyone, welcome back.

2
00:00:03,000 --> 00:00:06,000
今天我们来学做双语字幕。
Today we'll make bilingual subtitles.
```

- **一份双语 SRT** 建议每条两行。若英文分成多行，请让中文单独占第一行或最后一行，导入时选对应的顺序。成片的上下顺序可另行设置。
- **两份单语 SRT** 两个文件的条数、每条开始和结束时间须完全一致。字幕应按时间排序，不能重叠。
- **长句** 超出预留宽度的文字会自动缩小。如果一行太长，建议先拆成两条时间连续的字幕。

## 把字幕放回原视频

1. 在 Final Cut Pro 中选择 **文件 → 导入 → XML**，打开生成的字幕项目。
2. 框选两层标题和可选的底色层，跳过最下方的 Gap。按 **⌘C** 复制。
3. 打开原剪辑，把播放头放在第一句字幕应出现的位置，按 **⌥V** 粘贴为连接片段。若原项目已有单语字幕，请关闭原字幕以免重复。
4. 抽查开头、中间和结尾，确认时间、字体与位置。预览由 macOS 本地绘制，效果以 Final Cut Pro 实际渲染为准。

> **开启底色时请保留 PNG。** 应用会在 XML 旁生成一张透明底图，各句字幕共用。XML 按本地路径引用它，移动或删除图片会导致媒体离线。未开启底色时，导出的字幕项目不依赖外部图片。

## 开发与验证

```bash
# 构建并启动应用
./script/build_and_run.sh

# 检查预设、排版、透明底图和七种分辨率的导出结果
./Tests/check.sh

# 可选，使用本地的 Apple FCPXML 1.10 DTD 校验项目结构
./Tests/check.sh /path/to/FCPXMLv1_10.dtd
```

[解析和导出](Services/) · [排版模型](Models/Style.swift) · [预设存储](Stores/Presets.swift) · [界面](Views/) · [测试](Tests/Checks.swift)

自动化检查覆盖导出结构和样式数据。当前尚未在 Final Cut Pro 中完成实际导入验证。可参考 Apple 的 [FCPXML 格式定义](https://developer.apple.com/documentation/professional-video-applications/document-type-definition) 和 [XML 项目导入说明](https://support.apple.com/zh-cn/guide/final-cut-pro/verdbd66ae/mac)。

## 许可证

本项目采用 [Apache License 2.0](LICENSE)。版权信息见 [NOTICE](NOTICE)。
