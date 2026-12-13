# Pixelorama MCP

用 Codex 操作 Pixelorama，逐帧绘制像素动画，导出透明 PNG 序列和精灵图。这个社区扩展通过本机文件与 MCP 服务端通信，无需开放网络端口。

## 安装

**推荐用 Codex 安装。** 在 Windows 上准备好 **Pixelorama 1.2.4** 和 **Codex**。保存工程并退出 Pixelorama，然后把下面整段复制给 Codex。无需提前下载附件或打开 PowerShell。

```text
请在我的 Windows 电脑上安装并测试 Pixelorama MCP v1.0.0。
发布页 https://github.com/yixi0721/pixelorama-mcp/releases/tag/v1.0.0

先检查 Pixelorama、Python 3.12 和已有的 pixelorama MCP 配置，优先复用已有安装。
从该 Release 下载 PixeloramaMCP.zip 和 server.py，按发布页的 SHA-256 校验两个文件。
将 ZIP 原名放入 %APPDATA%\pixelorama\extensions，不要解压。启动 Pixelorama 并启用扩展。
把 server.py 放在固定的用户目录，用 Python 绝对路径和参数 -I、server.py 的绝对路径，
将它注册为 Codex 的 stdio MCP 服务 pixelorama。保留其他配置，不要重复注册。

请实际调用 pixelorama_status 读取画布，再新建独立的 16×16 测试项目，
在 (4, 4) 画一个红色像素，用 pixelorama_read_pixel 回读并用 pixelorama_preview 展示结果。
不要改动原项目。告诉我安装路径和实测结果。若需要我确认启用扩展或重开会话，请说明具体步骤。
```

**怎样确认安装成功？** Pixelorama 会出现一个新的测试标签页，Codex 能显示预览并读回红色像素 `ff0000ff`。如果需要新开 Codex 会话，保持 Pixelorama 运行，在新会话里发送下面这句话。

> 请调用 pixelorama_status 检查连接。如果还没做绘制测试，请在独立的 16×16 新项目中画一个红色像素，回读颜色并显示预览。

[v1.0.0 Release](https://github.com/yixi0721/pixelorama-mcp/releases/tag/v1.0.0) · [下载 PixeloramaMCP.zip](https://github.com/yixi0721/pixelorama-mcp/releases/download/v1.0.0/PixeloramaMCP.zip) · [下载 server.py](https://github.com/yixi0721/pixelorama-mcp/releases/download/v1.0.0/server.py)

<details>
<summary>手动安装与配置（可选）</summary>

以下步骤已在 Windows 11、Pixelorama 1.2.4 stable（扩展 API 10）、Python 3.12 和 Codex 上验证。无需 Git 或第三方 Python 包。

**首次安装需要两个文件。** 请从 [v1.0.0 Release](https://github.com/yixi0721/pixelorama-mcp/releases/tag/v1.0.0) 下载下表中的两个附件，分别用于 Pixelorama 和 Codex。

| 文件 | 用途 | 保存位置 |
| --- | --- | --- |
| [PixeloramaMCP.zip](https://github.com/yixi0721/pixelorama-mcp/releases/download/v1.0.0/PixeloramaMCP.zip) | Pixelorama 启动时加载 | `%APPDATA%\pixelorama\extensions\` |
| [server.py](https://github.com/yixi0721/pixelorama-mcp/releases/download/v1.0.0/server.py) | Codex 自动启动的 MCP 服务端 | 本文使用 `%USERPROFILE%\pixelorama-mcp\` |

### 1. 安装并启用 Pixelorama 扩展

1. 保存工程，退出所有 Pixelorama 窗口。
2. 按 `Win + R`，输入 `%APPDATA%\pixelorama` 并回车。打开 `extensions` 文件夹，如果没有就新建一个。
3. 把 `PixeloramaMCP.zip` 放进该文件夹。**保留原文件名，不要解压**。如果浏览器添加了 `(1)`，请先去掉这个后缀。
4. 启动 Pixelorama，打开 **编辑 → 首选项 → 扩展**。选中 **Pixelorama MCP**，点击 **启用** 并确认。若按钮已显示“禁用”，说明扩展已开启。
5. 保持 Pixelorama 运行，打开或新建一张画布。

### 2. 保存 Codex 服务端

按 `Win + R`，输入 `%USERPROFILE%` 并回车。新建 `pixelorama-mcp` 文件夹，将下载的 `server.py` 移到这个文件夹中，保留原文件名。

请保留这个文件。Codex 每次连接时都会用 Python 启动它，无需双击或手动运行。

### 3. 配置 Codex

下面两种方式任选一种。如果已经注册过 `pixelorama`，先核对现有路径，避免重复配置。

#### 方式 A · 使用 Codex CLI

在 PowerShell 中检查 Python 和 Codex CLI 是否可用。

```powershell
python.exe --version
codex --version
```

确认两个命令均能显示版本后，在同一个 PowerShell 窗口运行以下命令。若把 `server.py` 放在了别处，请修改第一行。

```powershell
$server = Join-Path $HOME 'pixelorama-mcp\server.py'
if (-not (Test-Path -LiteralPath $server -PathType Leaf)) { throw "找不到 $server" }
$python = (python.exe -c "import sys; print(sys.executable)")
if (-not $python) { throw "请检查 Python 安装路径" }
codex mcp add pixelorama -- $python -I $server
codex mcp get pixelorama
```

输出应包含 `enabled: true`、`transport: stdio`，以及指向 `server.py` 的完整路径。若 PowerShell 阻止运行 `codex.ps1`，可将命令中的 `codex` 换成 `codex.cmd`。

#### 方式 B · 手动编辑 Codex 配置文件

如果只使用 Codex 桌面端，可以直接编辑 `%USERPROFILE%\.codex\config.toml`。保留原有配置，在文件末尾添加以下内容。若已有同名配置段，更新该段即可。

```toml
[mcp_servers.pixelorama]
command = 'C:\Python312\python.exe'
args = ['-I', 'C:\Users\YourName\pixelorama-mcp\server.py']
```

**把两个示例路径替换为本机的绝对路径**，保留单引号。可在 PowerShell 运行 `py -3.12 -c "import sys; print(sys.executable)"` 查找 Python 3.12，或直接使用已安装的 `python.exe` 完整路径。

### 4. 验证连接和操作

打开新的 Codex 会话，发送下面这句话。如果工具还没出现，保存当前工作后重启 Codex 再试。

> 请调用 pixelorama_status，告诉我当前项目名、画布尺寸、图层数和帧数，不要修改画布。

核对返回值与 Pixelorama 当前项目是否一致。`codex mcp get` 只能确认注册信息，能读到当前画布才表示连接成功。

如需验证写入，可以再发送下面这句话。它会创建独立的测试项目。

> 用 Pixelorama MCP 新建一个名为 MCP Test 的 16×16 透明项目，在 (4, 4) 画一个红色像素，用 pixelorama_read_pixel 读回颜色，再用 pixelorama_preview 显示预览。保留原项目。

预期会出现新标签页，读回的 RGBA 值为 `ff0000ff`。

</details>

## 日常使用

![通过 MCP 在 Pixelorama 中绘制的六帧弹跳动画](docs/bounce.gif)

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

| 现象 | 处理方法 |
| --- | --- |
| 扩展列表里没有 Pixelorama MCP | 检查文件位置和文件名，应为 `%APPDATA%\pixelorama\extensions\PixeloramaMCP.zip`。退出所有 Pixelorama 窗口后重新打开。 |
| Codex 中看不到工具 | 检查配置中 Python 与 `server.py` 的绝对路径。若使用 CLI，运行 `codex mcp get pixelorama` 确认已启用。 |
| 提示 `Open Pixelorama with PixeloramaMCP enabled` | 启动 Pixelorama，确认扩展已启用，等待几秒后重试。 |
| 提示 `Choose a running Pixelorama PID` | 有多个实例运行。让 Codex 使用提示中的目标进程编号作为 `pid` 再调用 `pixelorama_status`。 |
| 切换标签后提示项目已改变 | 重新调用 `pixelorama_status`，确认目标项目后再操作。 |

卸载时运行 `codex mcp remove pixelorama`，或从配置文件移除对应的 `[mcp_servers.pixelorama]` 段。然后在 Pixelorama 的扩展页禁用并卸载插件。

桥接目录仅适合可信的本机账户使用。对该目录有写权限的程序也能发起操作。服务端没有远程执行脚本或指定任意写入路径的工具。

## 从源码构建

在仓库根目录运行 `python build.py` 即可重新生成 `PixeloramaMCP.zip`。其他支持 stdio 的 MCP 客户端可将命令设为 Python 可执行文件的绝对路径，参数依次填写 `-I` 和 `server.py` 的绝对路径。

## License

[MIT](LICENSE)
