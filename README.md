# Pixelorama MCP

用自然语言操作 Pixelorama，逐帧绘制像素动画，导出透明 PNG 序列和精灵图。这个社区扩展通过本机文件连接 MCP 客户端与编辑器，无需开放端口。

![用 MCP 绘制的六帧弹跳动画](docs/bounce.gif)

已在 Windows 11、Pixelorama 1.2.4 stable（扩展 API 10）、Python 3.12 和 Codex 上验证。服务端仅使用 Python 标准库。

## 安装

1. 保存工程并退出 Pixelorama。在 Windows PowerShell 中运行以下命令。需要 Git、Python 3.12 和 Codex CLI。
2. 启动 Pixelorama，在首选项的扩展页启用 **Pixelorama MCP**。如果安装前已打开 Codex，请在新会话里检查工具。
3. 让 Codex 调用 `pixelorama_status`。返回当前项目名称、画布大小和帧数即表示连接成功。

```powershell
git clone https://github.com/yixi0721/pixelorama-mcp.git
Set-Location pixelorama-mcp
$extensions = Join-Path $env:APPDATA 'pixelorama\extensions'
New-Item -ItemType Directory -Force -Path $extensions | Out-Null
Copy-Item -LiteralPath .\PixeloramaMCP.zip -Destination $extensions
$python = (Get-Command python.exe).Source
$server = (Resolve-Path .\server.py).Path
codex mcp add pixelorama -- $python -I $server
codex mcp get pixelorama
```

请保留仓库目录。其他支持 stdio 的 MCP 客户端可将命令设为 Python 可执行文件的绝对路径，参数依次填写 `-I` 和 `server.py` 的绝对路径。

## 日常使用

先打开 Pixelorama，再让 Codex “用 pixelorama_status 检查当前项目，另建 32×32、8 FPS 的动画，画好后导出透明序列帧和精灵图”。项目仍需在编辑器里用 Ctrl+Shift+S 或文件菜单另存为 .pxo，保留可编辑图层。导出 PNG 不会保存工程。

| 工具前缀 pixelorama_ | 功能 |
| --- | --- |
| status | 读取活动项目、尺寸、图层、帧数、每帧时长倍数和帧率 |
| new | 单独新建透明项目并切换，可设置 fps |
| add_layer / add_frame | 追加像素图层或一帧并选中 |
| select | 选中指定帧与图层 |
| draw | 批量写入像素或矩形，使用原生撤销记录 |
| read_pixel | 读取单层原始 RGBA |
| preview | 返回指定帧的合成 PNG |
| export | 在 %APPDATA%\pixelorama\pixelorama_mcp\exports 下创建独立目录，输出序列、精灵图和 animation.json |

帧、图层从 0 编号，图层从下向上，原点在画布左上角。先用 status 或 new 取得 project 字符串，其余调用必须传入该值。切换项目后重新读取。多实例时给 status 或 new 指定 pid。编辑前停止播放，避免同时手绘。

draw 的 rects 示例为 `[{"x":2,"y":1,"w":3,"h":2,"color":"FF8040FF"},{"x":3,"y":2,"color":"00000000"}]`。宽高默认 1，颜色直接覆盖，透明色可擦除。仅支持普通像素层，拒绝锁定、链接和索引色写入。每批最多 10000 个矩形。导出最多 256 帧，整图任一边不超过 8192，总面积不超过 16777216 像素。PNG 本身不含时序，每帧秒数为 durations[i] / fps。

## 导入 Unity

将导出的 PNG 序列按编号导入，或将 sheet.png 设为 Sprite (2D and UI) 和 Multiple，在 Sprite Editor 中按单帧宽高使用 Grid By Cell Size 切片。帧顺序为从左到右、从上到下。像素画建议用 Point 过滤和无压缩。动画采样率参考 animation.json 的 fps，变长帧另按 durations 调整。

## 排查与卸载

若没有连接，确认使用已启用扩展的窗口。安装前启动的旧窗口可能在退出时写回旧首选项。若重启后禁用，在扩展页重新勾选。卸载时执行 `codex mcp remove pixelorama`，再用编辑器扩展管理页禁用并卸载。修改 src 后运行 `python build.py` 可重建扩展包。

桥接目录仅供本机可信账户使用，同一账户下有写权限的程序也能发起操作。没有远程执行脚本或指定任意写入路径的工具。

## License

[MIT](LICENSE)
