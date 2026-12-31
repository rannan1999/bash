#!/bin/sh

# ========================================
UUID="${UUID:-faacf142-dee8-48c2-8558-641123eb939c}"
PORT="${PORT:-3000}"

# 电报代理 (telemt / MTProxy) 设定
ENABLE_TELEMT="${ENABLE_TELEMT:-1}"
TELEMT_ROOT="/home/container"
TELEMT_PORT="${TELEMT_PORT:-30556}"
TELEMT_SECRET="${TELEMT_SECRET:-b8111f3046a51a434f03135eb36e606b}"
TELEMT_USER="${TELEMT_USER:-theone}"
TELEMT_TLS_DOMAIN="${TELEMT_TLS_DOMAIN:-petrovich.ru}"

# 哪吒探针设定
NEZHA_SERVER="${NEZHA_SERVER:-nezha.mingfei1981.eu.org}"
NEZHA_PORT="${NEZHA_PORT:-443}"
NEZHA_KEY="${NEZHA_KEY:-XJMqht4KlCxablE2PM}"

# ECH / VLESS Cloudflare Argo 隧道 Token 配置
ECH_ARGO_TOKEN="${ECH_ARGO_TOKEN:-eyJhIjoiOTk3ZjY4OGUzZjBmNjBhZGUwMWUxNGRmZTliOTdkMzEiLCJ0IjoiM2M0YmYyYTctM2RiMS00ZDU0LWI2MzUtMjNmM2I0OWU2MTM1IiwicyI6IlpXRTROekJrTWpNdE1tUTJPQzAwWlRVekxXRTBZV1F0TkRCaE5EWm1aREJsTUdNeiJ9}"
VLESS_ARGO_TOKEN="${VLESS_ARGO_TOKEN:-eyJhIjoiOTk3ZjY4OGUzZjBmNjBhZGUwMWUxNGRmZTliOTdkMzEiLCJ0IjoiM2M0YmYyYTctM2RiMS00ZDU0LWI2MzUtMjNmM2I0OWU2MTM1IiwicyI6IlpXRTROekJrTWpNdE1tUTJPQzAwWlRVekxXRTBZV1F0TkRCaE5EWm1aREJsTUdNeiJ9}"

# ECH Server 与 Opera 设定
WSPORT="${WSPORT:-8001}"
VLPORT="${VLPORT:-8002}"
TOKEN="${TOKEN:-babama123}"
OPERA="${OPERA:-0}"
COUNTRY="${COUNTRY:-AM}"

# ---------------- 双栈核心控制 ----------------
ECH_IPS="${ECH_IPS:-4}"
HY_IPS="${HY_IPS:-4}"
# ------------------------------------------------

# Hysteria 2 / VLESS 其他变量
ENABLE_HY2="${ENABLE_HY2:-1}"
HY_PORT="${HY_PORT:-30556}"
NAME="${NAME:-MJJ}"
PASSWORD="$UUID"

export UUID PORT PASSWORD
# ========================================

if [ "$ECH_IPS" != "4" ] && [ "$ECH_IPS" != "6" ]; then exit 1; fi
if [ "$HY_IPS" != "4" ] && [ "$HY_IPS" != "6" ]; then exit 1; fi

CLEANUP_FLAG="/tmp/.cleanup_done"
rm -f "$CLEANUP_FLAG" >/dev/null 2>&1

# 1) 简易 HTTP 保活监听
if command -v nc >/dev/null 2>&1; then
    (
        while true; do
            printf 'HTTP/1.1 200 OK\r\nContent-Type: text/plain; charset=utf-8\r\n\r\nOK' | nc -l -p "$PORT" >/dev/null 2>&1 || sleep 1
        done
    ) >/dev/null 2>&1 &
fi

get_free_port() {
    r1=$(od -An -N2 -tu2 /dev/urandom 2>/dev/null | tr -d ' ')
    [ -n "$r1" ] || r1=$$
    echo $(( (r1 % 20000) + 10000 ))
}

download_file() {
    url="$1"
    dest="$2"
    tmp="${dest}.tmp.$$"
    rm -f "$tmp" >/dev/null 2>&1
    if curl -sL --fail --connect-timeout 10 --max-time 60 "$url" -o "$tmp" >/dev/null 2>&1 \
        || curl -4 -sL --fail --connect-timeout 10 --max-time 60 "$url" -o "$tmp" >/dev/null 2>&1; then
        if [ -s "$tmp" ]; then
            mv -f "$tmp" "$dest" >/dev/null 2>&1
            chmod 755 "$dest" >/dev/null 2>&1
            return 0
        fi
    fi
    rm -f "$tmp" >/dev/null 2>&1
    return 1
}

auto_delete_files() {
    (
        sleep 180
        touch "$CLEANUP_FLAG" >/dev/null 2>&1
        rm -rf /tmp/ech-server-linux /tmp/opera-linux /tmp/cloudflared-linux /tmp/iccagent /tmp/nezha.yaml \
               /tmp/singbox /tmp/server.key /tmp/server.crt /tmp/singbox_config.json /tmp/sub.txt /tmp/sub_base64.txt \
               /tmp/core /tmp/core.* \
               "${TELEMT_ROOT}/mtproxy" "${TELEMT_ROOT}/telemt-x64" "${TELEMT_ROOT}/telemt-arm64" "${TELEMT_ROOT}"/telemt-*.tmp* >/dev/null 2>&1
    ) >/dev/null 2>&1 &
}

# 检测系统架构
ARCH=$(uname -m | tr '[:upper:]' '[:lower:]')
case "$ARCH" in
    arm64|aarch64)
        TELEMT_ARCH="arm64"
        TELEMT_URL="https://btpp.mu2023.eu.org/download/audios%2Ftelemt-arm64"
        ECH_URL="https://github.com/webappstars/ech-hug/releases/download/3.0/ech-tunnel-linux-arm64"
        OPERA_URL="https://github.com/Alexey71/opera-proxy/releases/download/v1.22.0/opera-proxy.freebsd-arm64"
        CLOUDFLARED_URL="https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-arm64"
        NEZHA_URL="https://github.com/babama1001980/good/releases/download/npc/arm64agent"
        SINGBOX_URL="https://github.com/babama1001980/good/releases/download/npc/armsb"
        ;;
    x86_64|amd64|x64)
        TELEMT_ARCH="x64"
        TELEMT_URL="https://btpp.mu2023.eu.org/download/videos%2Ftelemt-x64"
        ECH_URL="https://github.com/webappstars/ech-hug/releases/download/3.0/ech-tunnel-linux-amd64"
        OPERA_URL="https://github.com/Alexey71/opera-proxy/releases/download/v1.22.0/opera-proxy.linux-amd64"
        CLOUDFLARED_URL="https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-amd64"
        NEZHA_URL="https://github.com/babama1001980/good/releases/download/npc/amd64agent"
        SINGBOX_URL="https://github.com/babama1001980/good/releases/download/npc/amdsb"
        ;;
    *)
        exit 1
        ;;
esac

# 静默下载到 /tmp/
download_file "$ECH_URL" "/tmp/ech-server-linux"
download_file "$OPERA_URL" "/tmp/opera-linux"
download_file "$CLOUDFLARED_URL" "/tmp/cloudflared-linux"
download_file "$SINGBOX_URL" "/tmp/singbox"

if [ -n "$NEZHA_SERVER" ] && [ -n "$NEZHA_KEY" ]; then
    download_file "$NEZHA_URL" "/tmp/iccagent"
fi

# 下载并启动电报代理 (telemt)
if [ "$ENABLE_TELEMT" = "1" ]; then
    TELEMT_DATA="${TELEMT_ROOT}/mtproxy"
    TELEMT_BIN="${TELEMT_ROOT}/telemt-${TELEMT_ARCH}"
    mkdir -p "$TELEMT_DATA" >/dev/null 2>&1
    if download_file "$TELEMT_URL" "$TELEMT_BIN"; then
        cat > "${TELEMT_DATA}/config.toml" <<EOF
[general]
use_middle_proxy = true

[general.modes]
classic = true
secure = false
tls = true

[server]
port = ${TELEMT_PORT}

[[server.listeners]]
ip = "0.0.0.0"

[censorship]
tls_domain = "${TELEMT_TLS_DOMAIN}"
mask = true

[access.users]
${TELEMT_USER} = "${TELEMT_SECRET}"
EOF
        "$TELEMT_BIN" stop --pid-file "${TELEMT_DATA}/telemt.pid" --data-path "$TELEMT_DATA" >/dev/null 2>&1 || true
        "$TELEMT_BIN" run --data-path "$TELEMT_DATA" --pid-file "${TELEMT_DATA}/telemt.pid" --log-file "${TELEMT_DATA}/telemt.log" "${TELEMT_DATA}/config.toml" >/dev/null 2>&1 &
    fi
fi

if [ -z "$WSPORT" ]; then
    ECHPORT=$(get_free_port)
else
    ECHPORT="$WSPORT"
fi

if [ -z "$VLPORT" ]; then
    VLESSPORT=$(get_free_port)
else
    VLESSPORT="$VLPORT"
fi

# 1) 哪吒探针
if [ -f "/tmp/iccagent" ] && [ -n "$NEZHA_SERVER" ] && [ -n "$NEZHA_KEY" ]; then
    if [ -n "$NEZHA_PORT" ]; then
        NEZHA_TLS=""
        case " 443 8443 2096 2087 2083 2053 " in
            *" ${NEZHA_PORT} "*) NEZHA_TLS="--tls" ;;
        esac
        /tmp/iccagent -s "${NEZHA_SERVER}:${NEZHA_PORT}" -p "$NEZHA_KEY" $NEZHA_TLS >/dev/null 2>&1 &
    else
        SERVER_HOST_PORT="${NEZHA_SERVER##*:}"
        IS_TLS=false
        case " 443 8443 2096 2087 2083 2053 " in
            *" ${SERVER_HOST_PORT} "*) IS_TLS=true ;;
        esac
        cat > /tmp/nezha.yaml <<EOF
client_secret: ${NEZHA_KEY}
server: ${NEZHA_SERVER}
tls: ${IS_TLS}
uuid: ${UUID}
EOF
        /tmp/iccagent -c /tmp/nezha.yaml >/dev/null 2>&1 &
    fi
fi

# 2) Opera Proxy
if [ "$OPERA" = "1" ] && [ -f "/tmp/opera-linux" ]; then
    COUNTRY_UPPER=$(printf '%s' "$COUNTRY" | tr '[:lower:]' '[:upper:]')
    [ -n "$COUNTRY_UPPER" ] || COUNTRY_UPPER="AM"
    operaport=$(get_free_port)
    /tmp/opera-linux -country "$COUNTRY_UPPER" -socks-mode -bind-address "127.0.0.1:${operaport}" >/dev/null 2>&1 &
fi

# 3) ECH Server
if [ -f "/tmp/ech-server-linux" ]; then
    sleep 1
    set -- -l "ws://0.0.0.0:${ECHPORT}"
    if [ -n "$TOKEN" ]; then set -- "$@" -token "$TOKEN"; fi
    if [ "$OPERA" = "1" ] && [ -n "${operaport:-}" ]; then set -- "$@" -f "socks5://127.0.0.1:${operaport}"; fi
    /tmp/ech-server-linux "$@" >/dev/null 2>&1 &
fi

# 4) sing-box (HY2 + VLESS)
if [ -f "/tmp/singbox" ]; then
    openssl ecparam -name prime256v1 -genkey -noout -out /tmp/server.key >/dev/null 2>&1
    openssl req -new -x509 -key /tmp/server.key -out /tmp/server.crt -subj "/CN=www.bing.com" -days 36500 >/dev/null 2>&1

    cat > /tmp/singbox_config.json <<EOF
{
  "inbounds": [
    {
      "type": "hysteria2",
      "tag": "hy2-in",
      "listen": "::",
      "listen_port": ${HY_PORT},
      "users": [
        {
          "password": "${PASSWORD}"
        }
      ],
      "tls": {
        "enabled": true,
        "certificate_path": "/tmp/server.crt",
        "key_path": "/tmp/server.key"
      }
    },
    {
      "type": "vless",
      "tag": "vless-in",
      "listen": "::",
      "listen_port": ${VLESSPORT},
      "users": [
        {
          "name": "${NAME}",
          "uuid": "${UUID}"
        }
      ],
      "transport": {
        "type": "ws",
        "path": "/vless-argo"
      }
    }
  ],
  "outbounds": [
    {
      "type": "direct"
    }
  ]
}
EOF
    /tmp/singbox run -c /tmp/singbox_config.json >/dev/null 2>&1 &

    (
        sleep 15
        if [ "$HY_IPS" = "6" ]; then
            HOST_IP=$(curl -6 -s --max-time 5 https://v6.ident.me || curl -6 -s --max-time 5 https://api64.ipify.org || curl -6 -s --max-time 5 https://speed.cloudflare.com/meta | grep -oE '([a-fA-F0-9]{1,4}:){1,7}[a-fA-F0-9]{1,4}')
            case "$HOST_IP" in
                *:*) ;;
                *) HOST_IP=$(curl -s --max-time 5 https://ipv6.icanhazip.com) ;;
            esac
            case "$HOST_IP" in
                *:*)
                    case "$HOST_IP" in
                        \[*\]) ;;
                        *) HOST_IP="[${HOST_IP}]" ;;
                    esac
                    ;;
            esac
        else
            HOST_IP=$(curl -4 -s --max-time 5 https://api.ipify.org || curl -4 -s --max-time 5 https://ipv4.icanhazip.com)
        fi

        ISP=$(curl -s https://speed.cloudflare.com/meta | awk -F'"' '{print $26"-"$18}' | sed 's/ /_/g')
        cat > /tmp/sub.txt <<EOF
start install success
=== HY2 ===
hysteria2://${PASSWORD}@${HOST_IP}:${HY_PORT}/?insecure=1&sni=www.bing.com#${NAME}-HY-${ISP}
EOF
        base64 -w0 /tmp/sub.txt > /tmp/sub_base64.txt 2>/dev/null || base64 /tmp/sub.txt > /tmp/sub_base64.txt
    ) >/dev/null 2>&1 &
fi

auto_delete_files

# 5) Cloudflared 隧道
if [ -f "/tmp/cloudflared-linux" ]; then
    /tmp/cloudflared-linux update >/dev/null 2>&1 || true

    if [ -n "$ECH_ARGO_TOKEN" ]; then
        /tmp/cloudflared-linux --edge-ip-version "$ECH_IPS" --protocol http2 tunnel --url "127.0.0.1:${ECHPORT}" run --token "$ECH_ARGO_TOKEN" >/dev/null 2>&1 &
    fi

    if [ -n "$VLESS_ARGO_TOKEN" ]; then
        /tmp/cloudflared-linux --edge-ip-version "$ECH_IPS" --protocol http2 tunnel --url "127.0.0.1:${VLESSPORT}" run --token "$VLESS_ARGO_TOKEN" >/dev/null 2>&1 &
    fi
fi

trap 'exit 0' INT TERM
while true; do
    sleep 3600
done
