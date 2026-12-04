# 抖音赛道调研 Skill

给 Codex 一个行业词或抖音博主主页，它会自动筛最近 15 天的高赞对标，给出可开拍选题、爆款结构拆解和评论区需求。你也可以指定时间范围或直接贴作品链接。

## 安装与使用

把 [`skills/douyin-niche-research`](skills/douyin-niche-research) 整个目录放进 Codex 的 Skill 目录，例如用户目录下的 `.agents/skills`。打开新聊天后输入下面这句。

> 用 $douyin-niche-research 帮我看看抖音的 AI 编程赛道。

首次使用会检查官方 CLI。Windows 提供 PowerShell 安装辅助脚本，macOS 和 Linux 按抖音官方安装指南操作。需要登录时由你在抖音 App 扫码确认。官方 CLI 的数据范围由账号授权和实际接口返回决定。

## 会交给你什么

1. **可开拍选题**。默认给四条，每条附原作、借鉴结构、原创开场和拍摄要点。
2. **爆款拆解**。给出钩子、转折和结尾。有时间证据才标注秒数。
3. **评论区需求**。按实际评论样本汇总反复被问的问题，附提及次数和出处。

调研是只读操作。你明确交办投稿等写操作时，Skill 先用 `--dry-run` 展示操作，再等你确认同一方案后使用 `--yes`。数据缺失时结果会说明覆盖范围。

## 验证情况

已在 Windows 用官方 CLI 1.0.6 实测全新安装、真实搜索及翻页、作品文本和第三方公开视频评论。一轮 15 天样本筛出 22 条窗内作品，其中 5 条来自窗口较早一周，另从 5 条作品读取了 89 条去重评论。各账号实际可读范围可能不同。投稿只做了本地试运行。

## 许可

本仓库的 Skill、文档和辅助脚本采用 [MIT 许可证](LICENSE)。抖音官方 CLI 由抖音发布和授权，使用前请阅读 [官方安装指南](https://lf-aihub.douyinpic.com/obj/developer/douyin-open-cli/douyin-open-cli-installation-guide.md) 和 [CLI 使用说明](https://lf3-cdn-tos.draftstatic.com/obj/ies-hotsoon-draft/microapp/86028a46-aa98-44d8-96eb-7b6add11cbe9.html)。
