# Conganeordo-chan

在 Godot 里播放八段角色动画，也可以在 [Anchor 编辑器](https://github.com/Conganeordo/anchor-editor) 中查看她的 23 个图层、62 个锚点和关键帧。

![Conganeordo-chan 挥手、走跑、跳跃和受击演示](previews/animation.webp)

## 运行

[下载工程](https://github.com/Conganeordo/anchor-conganeordochan-example/archive/refs/heads/main.zip)并解压，用 Godot 4.8 导入根目录的 `project.godot`，按 **F5**。工程已包含 [Anchor 播放器](https://github.com/Conganeordo/anchor-godot/tree/e50b5211d2c83679cfa5764ef8c98e0d8577bb0d) 和 Windows x64、Linux x64、macOS Intel 与 Apple Silicon 的原生库。

按 **5** 看一次完整跳跃。起跳后会自动衔接下落和落地。按 **S** 可切换到半速或四分之一速，按 **空格** 暂停或继续。

| 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---|---|---|---|---|---|---|
| 待机 | 挥手 | 走路 | 小跑 | 跳跃 | 下落 | 落地 | 受击 |

右侧的 **Hide fringe** 可以隐藏刘海。点击 **Blink** 观察眼睑变化，用 **Glance / Focus** 切换视线，**Neutral** 恢复默认视线和眨眼状态。

## 编辑和复用

- **编辑角色**　用 Anchor 打开 [Conganeordochan.anchor.json](character/Conganeordochan.anchor.json)。贴图已嵌入，保存后重新运行演示即可查看修改。
- **播放烘焙动作**　为 Godot 的 Node2D 挂载 [motion_player.gd](addons/anchor/playback/motion_player.gd)，将 Source 设为 [baked](baked) 中的一个动作文件，例如 `res://baked/Walk.motion.json`。单次动作可关闭 Loop。

演示直接读取角色工程。[场景脚本](demo/demo.gd) 控制跳跃高度、地面标尺和动作衔接。烘焙文件保存每个片段的局部动画和挂点，编辑角色后需重新导出相应片段。

## 许可

角色与美术、可编辑工程、烘焙动作和预览采用 [CAL 2.0](LICENSE-CAL)。免费再分发素材时须保留完整许可、署名和[原始发布地址](https://github.com/Conganeordo/anchor-conganeordochan-example)，注明是否修改，并遵守撤回条款。符合条件的原创作品适用第 2 节的收益规则。

演示代码采用 [MIT](LICENSE-MIT)。播放器及其依赖见 [Anchor 许可](addons/anchor/LICENSE) 和 [第三方声明](addons/anchor/THIRD_PARTY.txt)。
