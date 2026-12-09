#!/bin/sh
# 白板插件的客户端闸门（PreToolUse，只匹配 code_run）。
#
# Claude Code 把这次调用的 JSON 从标准输入传进来，命令在 tool_input.command 里。
# 这里不解析 JSON（不依赖 jq / node / python，同学电脑上不一定有），直接在原文上匹配。
# 命令里的引号、反斜杠在 JSON 里会被转义成 \" \\，下面要拦的写法都不含这两种字符，不受影响。
#
# 只拦「一跑就收不回来」的命令；机器 CPU 忙不忙由服务端的闸门管。
# 拦下时输出 permissionDecision=deny 和原因，模型看得到原因，会换个做法或去问人。
# 其他情况一律放行（包括读不到输入），不挡正常使用。

input=$(cat)
reason=""

check() {
  [ -n "$reason" ] && return 0
  if printf '%s' "$input" | grep -Eq -- "$1"; then
    reason=$2
  fi
}

# 词的开头：行首，或空白、引号、; & | ( 之后
B='(^|[[:space:]";&|(])'
# 参数的结尾：空白、引号、; & | )，或行尾
E='([[:space:]";&|)]|$)'
# 家目录的几种写法
H='(~|[$]HOME|[$][{]HOME[}])'
# 删了 / 改了就收不回来的位置：根目录、系统目录、家目录、~/project（用户的全部代码）
T="(/|/[*]|/(bin|boot|dev|etc|home|lib|lib64|opt|root|sbin|srv|sys|usr|var)/?|${H}(/|/[*]|/project/?|/project/[*])?)"

check "${B}"'rm[[:space:]]+(-[^[:space:]"]+[[:space:]]+)+'"${T}${E}" \
  "会删掉根目录、系统目录、家目录或 ~/project（用户的全部代码）"
check "${B}"'(chmod|chown|chgrp)[[:space:]]+(-[^[:space:]"]*R|--recursive)[^"]*[[:space:]]'"${T}${E}" \
  "会把根目录、系统目录或家目录整个改掉权限"
check "${B}"'(mkfs([.][a-z0-9]+)?|wipefs|shred)'"${E}" \
  "会直接写坏云端机器的磁盘"
check "${B}"'dd[[:space:]][^"]*of=/dev/(sd|nvme|vd|xvd|hd|mmcblk|disk)' \
  "会直接写坏云端机器的磁盘"
check '>[[:space:]]*/dev/(sd|nvme|vd|xvd|hd|mmcblk)' \
  "会直接写坏云端机器的磁盘"
check "${B}"'(shutdown|reboot|halt|poweroff)'"${E}" \
  "会关掉或重启云端机器"
check "${B}"'((init|telinit)[[:space:]]+[06]|systemctl[[:space:]]+(poweroff|reboot|halt))'"${E}" \
  "会关掉或重启云端机器"
check ':[[:space:]]*[(][)][[:space:]]*[{]' \
  "这是 fork 炸弹，会把云端机器拖死"
check "${B}"'kill[[:space:]]+(-[^[:space:]"]+[[:space:]]+)*-?1'"${E}" \
  "会结束机器上的全部进程（包括 VS Code 和终端）"
check "${B}"'(pkill|killall)[[:space:]][^"|;&]*(code-server|tmux)' \
  "会关掉 VS Code（code-server）或终端（tmux），用户正在用的窗口会断开"
check "${B}"'tmux[[:space:]]+kill-server' \
  "会关掉终端（tmux），用户正在用的窗口会断开"

if [ -n "$reason" ]; then
  printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"白板插件的闸门拦下了这条命令：%s。不要换个写法绕过去；确实需要的话，先向用户说明，由用户自己在 VS Code 终端里执行。"}}\n' "$reason"
fi
exit 0
