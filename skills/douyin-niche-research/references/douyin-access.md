# 官方工具、登录与数据入口

## 首次检查与安装

Windows 上运行 `scripts/ensure-douyin-cli.ps1`。默认从当前工作区的 `work/douyin-open-cli` 查找和存放官方 CLI、原厂说明和临时文件。宿主或用户已有工具目录约定时，传 `-RuntimeRoot` 指向该可写本地目录。脚本优先复用这个目录里的安装，其次检查官方默认目录和 PATH，缺失时从官方 CDN 下载安装。缺命令或版本明显落后时先看实际帮助，需要换新版再加 `-InstallLatest`。安装受网络或路径权限限制时走宿主授权流程。官方脚本受组织策略限制时，可按指南手动校验 ZIP 后安装。

脚本输出 `executable`、`version`、`config_dir`、`temp_dir` 和可用的 `official_skill`。后续全部调用固定这一份已确认的可执行文件，用它的绝对路径，通过同一个系统用户调用。Windows 业务调用前，把进程的 `DOUYIN_OPEN_CLI_CONFIG_DIR` 指向 `config_dir`，把 `TEMP`、`TMP` 指向 `temp_dir`。使用官方账号凭据存储，在业务文件中不保留登录原始响应或凭据。使用 PowerShell 的调用运算符 `& $cli` 加参数，不拼接命令字符串。

非 Windows 的首次安装沿 [官方安装指南](https://lf-aihub.douyinpic.com/obj/developer/douyin-open-cli/douyin-open-cli-installation-guide.md) 检查平台和现有工具，确认目录后用官方 `install.sh` 的 `--bin-dir`、`--skills-dir`，将临时目录设入当前任务授权的工作盘。旧安装缺能力时查看同一官方指南的更新说明。官网和原厂 Skill 的命令细节优先，实际版本的 `--help` 决定参数是否存在。

## 扫码

1. 先 `auth status`。有可用凭据就继续，只在工具确实要求重新授权时开始扫码。已获权但访问某类作品被拒时，先区分作用域与服务端覆盖，别用重复登录解决。
2. 需要登录时运行 `auth login --begin`。可扫码时直接向本次用户展示返回的 `data.qr_image_path` 本地 PNG，Windows Markdown 使用正斜杠路径。说明用抖音「扫一扫」并在手机端确认，发 [抖音 CLI 使用说明](https://lf3-cdn-tos.draftstatic.com/obj/ies-hotsoon-draft/microapp/86028a46-aa98-44d8-96eb-7b6add11cbe9.html)，说明官方登录申请该版本默认权限，用户扫码后回“已确认”。当前宿主无法直接展示时，在本机打开二维码或提供官方返回的核验入口；二维码仅向发起人展示。
3. 扫码后固定同一路径和环境执行 `auth login --complete`。仍待确认就按 `retry_after_seconds` 串行检查同一张码，过期再重开。成功后续做原任务。

## 数据入口

下列为命令形状。先查对应 `--help` 和配套官方 Skill，再使用实际支持的参数。比较业务状态与返回体，避免把请求成功当成读到数据。实测 1.0.6 搜索先检查 `data.err_no`，再从 `data.data.video_list` 取作品。该版本的发布时间 `create_time` 是 Unix 秒，点赞数在 `statistics.digg_count`。作品 ID、评论 ID 和分页游标按原始精度保留，避免经浮点数转换。

| 要做的事 | 官方入口与边界 |
|---|---|
| 按词搜视频 | 按下文的时间窗口取样。1 为点赞、2 为最新。触发下一页时复用本关键词及查询选项、首屏返回的 `search_id` 与实际下一页 `cursor`。游标重复、无后页或预算够即停止。只把真实返回行计入结果。 |
| 对标主页 | 展开官方分享短链到抖音官方页面后核对用户名和主页身份，用已授权、可见的抖音主页列作品；第三方作者没有可用主页入口时用用户提供的作品链接或明确标注为搜索到的该作者子样本。`video list` 只用于已授权的本人作品，`search users` 只作作者消歧。视频链接优先提取核实过的作品 ID。 |
| 详情和作品文本 | `video get --video-id ID`；优先使用视频搜索响应的 `high_quality_text`，不足再用 `video text --video-id ID`。1.0.6 的作品文本在 `data.data.high_quality_text`，可能混有画面摘要和带签名的帧图链接。跳过帧图链接，勿把帧号当秒数。`video parse` 是同接口别名。区分标题、简介、无时间的高质量文本、带时间戳的字幕和原片实看。 |
| 评论与回复 | `comment list --video-id ID --page-size 20 --page-token 0`。1.0.6 实测先查 `data.result.err_no`，再从 `data.result.data.comments` 取评论，用该层的 `has_more` 和 `cursor` 判断续页。按评论 `cid` 去重。只有返回真实下一页游标才续页，重复游标即停止。需要核实原作者是否已回答时，用 `comment reply-list --video-id ID --comment-id ID --page-size 20 --page-token 0` 读取可访问回复。第三方视频的评论访问范围以每次查询的实际返回为准。 |

### 时间窗口取样

官方 CLI 的发布时间预设为不限、1 天、7 天和 180 天。默认 15 天时，取 `--publish-time 180` 的最新结果，按实际发布时间翻查至覆盖第 15 天或合理取样上限。同时取可用的高赞结果。可以用同一预设加 `--sort-type 1` 补高赞样本，近 7 天点赞榜也可以补样。最后统一以实际发布时间筛出滚动 15 天内的作品，再按可核实的点赞数排序。检查第 8–15 天的取样覆盖情况，接口或结果数量不够时据实说明。

默认搜索示例 `search video --keyword 'AI 编程' --count 20 --publish-time 180 --sort-type 2`。用户指定其他时间时，选择能覆盖该区间的最窄官方预设，仍按实际发布时间核对窗口。用户明确指定“最近一周”时可用 `--publish-time 7`。

官方接口缺失、权限不足或内容没返回时，按可见范围用抖音普通公开网页、已授权的正常浏览器登录态或用户提供的链接、字幕、截图、评论导出补证。以界面显示内容为准，注明网页样本的覆盖范围；遇到验证码或平台拒绝时，交给用户通过官方界面处理或继续使用已有材料。至少可取得一部分证据就先交付已有部分。没有授权的付费接口或外部模型不作自动兜底。来源链接优先用原始官方分享链接或核对过的作品链接，评论归纳用匿名例句并保留视频出处。
