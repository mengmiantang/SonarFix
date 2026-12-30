# SonarFix · 赛睿 GG 播放修复助手

**适合只用赛睿 GG 的 Sonar 麦克风功能、不需要 Gaming 和 Chat 虚拟播放设备的用户。**

如果每次开机后，Windows 都把默认输出切换到 Gaming 或 Chat，SonarFix 会在你登录后将播放切回你选定的耳机或扬声器，并禁用这两个虚拟播放设备。Sonar 麦克风的降噪、均衡器等设置保持不变。

**[下载离线包 SonarFix.zip](https://github.com/mengmiantang/SonarFix/releases/latest/download/SonarFix.zip)**　·　[使用说明](使用说明.txt)

## 旧版精简后 GG 无法加载怎么办

即使没有赛睿外设，关闭 Engine 自启也可能导致 GG 一直转圈。新版已移除关闭选项。运行新版 Start.cmd，选 4 检查；若显示已关闭，选 5 并输入 YES，完全退出 GG 后重新打开，再进入 Sonar → 麦克风。无需重装播放修复。

此功能独立于播放修复，默认不改动。修改本机所有用户共用的 GG 内部配置，原值保存在 %LOCALAPPDATA%\SonarFix\Backups。GG 更新可能重置设置。使用赛睿外设时请保持 Engine 开启。

已有播放修复的用户直接运行新版 Start.cmd 即可，无需重新安装。选 3 仅撤销播放修复。

## 安装播放修复

1. 在 Windows 10/11 x64 上启动 SteelSeries GG 并开启 Sonar，连接常用扬声器或耳机。
2. 完整解压 ZIP，双击 **Start.cmd**。选择 **1** 检查播放设备和任务状态。
3. 选择 **2**，指定备用输出，核对设备后输入 **YES**。程序会立即运行，并创建当前用户的登录任务 SonarPlaybackFix。

安装器使用 Windows PowerShell 5.1 和系统自带的 .NET Framework 编译器，在本机生成无控制台窗口的程序。安装文件保存在当前用户的“文档”下的 SonarFix-1.0 目录。请保留此目录。脚本未签名，可先审阅 [安装脚本](Setup.ps1) 和 [后台程序源码](SonarPlaybackFix.cs)。

## 行为与限制

- 仅当备用输出在线时，才禁用名称匹配的 SteelSeries Sonar - Gaming 和 SteelSeries Sonar - Chat。若它们正被用作默认播放设备，对应的默认输出会切换到备用设备。
- 不会一直驻留。若稍后重新启动 GG，可在任务计划程序中再次运行 SonarPlaybackFix。驱动更新或设备编号变化后可能需要重新配置。
- 选择 **3** 撤销本版创建的任务并重新启用 Gaming 和 Chat。此前的默认播放选择不会自动恢复。已存在的同名任务不会被覆盖。
- 使用 Windows 音频接口，系统或 GG 版本变化可能影响兼容性。此工具为独立项目，与 SteelSeries 无隶属关系。
