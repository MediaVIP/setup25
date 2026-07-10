#!/bin/sh

# ==============================================================================
# Скрипт автоматизированной настройки OpenWrt 25.xx (TR30)
# ==============================================================================

# Цвета для вывода
GREEN='\033[0;32m'
CYAN='\033[0;36m'
RED='\033[0;31m'
NC='\033[0m' # Без цвета

echo -e "${CYAN}=================================================${NC}"
echo -e "${GREEN}  Мастер настройки роутера TR30 (OpenWrt 25.xx)${NC}"
echo -e "${CYAN}=================================================${NC}"
echo ""

# Обновление пакетов перед началом
echo -e "${CYAN}Обновление списка пакетов (apk update)...${NC}"
apk update

# Функции установки
install_base() {
    echo -e "${GREEN}[+] Установка базовых утилит и файлового менеджера...${NC}"
    apk add luci-app-filemanager luci-i18n-filemanager-ru luci-i18n-base-ru nano-full
}

install_vpn() {
    echo -e "${GREEN}[+] Установка Mihomo + MagiTrickle...${NC}"
    wget -qO- --no-check-certificate https://raw.githubusercontent.com/Internet-Helper/mixomo-openwrt/refs/heads/main/mixomo_openwrt_install.sh | sh
}

install_dns() {
    echo -e "${GREEN}[+] Настройка конфигурации Dnsmasq...${NC}"
    cat >> /etc/dnsmasq.conf << 'EOF'
strict-order
no-resolv
server=127.0.0.1#7880
server=8.8.8.8
server=8.8.4.4
server=1.1.1.1
server=1.0.0.1
server=9.9.9.9
server=149.112.112.112
server=94.140.14.140
server=94.140.14.141
server=77.88.8.8
server=77.88.8.1
EOF
    service dnsmasq restart
    echo -e "${GREEN}Служба dnsmasq перезапущена.${NC}"
}

install_nfqws() {
    echo -e "${GREEN}[+] Установка NFQWS и веб-интерфейса...${NC}"
    apk --update-cache add ca-certificates wget-ssl
    apk del wget-nossl
    
    # Ядро
    wget -O "/etc/apk/keys/nfqws2-keenetic.pem" "https://nfqws.github.io/nfqws2-keenetic/openwrt/nfqws2-keenetic.pem"
    echo "https://nfqws.github.io/nfqws2-keenetic/openwrt/packages.adb" > /etc/apk/repositories.d/nfqws2-keenetic.list
    apk --update-cache add nfqws2-keenetic
    
    # Веб-интерфейс
    wget -O "/etc/apk/keys/nfqws-keenetic-web.pem" "https://nfqws.github.io/nfqws-keenetic-web/openwrt/nfqws-keenetic-web.pem"
    echo "https://nfqws.github.io/nfqws-keenetic-web/openwrt/packages.adb" > /etc/apk/repositories.d/nfqws-keenetic-web.list
    apk --update-cache add nfqws-keenetic-web
}

install_theme() {
    echo -e "${GREEN}[+] Установка темы Proton2025...${NC}"
    cd /tmp
    URL=$(wget -qO- https://api.github.com/repos/ChesterGoodiny/luci-theme-proton2025/releases/latest | grep "browser_download_url" | grep "\.apk" | cut -d '"' -f 4)
    if [ -n "$URL" ]; then
        wget --no-check-certificate "$URL"
        apk add --allow-untrusted luci-theme-proton2025*.apk
    else
        echo -e "${RED}Не удалось найти ссылку на скачивание темы. Установка скриптом по умолчанию...${NC}"
        wget -qO- https://raw.githubusercontent.com/ChesterGoodiny/luci-theme-proton2025/main/install.sh | sh
    fi
}

install_samba() {
    echo -e "${GREEN}[+] Установка Samba Share...${NC}"
    apk add kmod-usb3 kmod-usb-storage-uas usbutils block-mount mount-utils kmod-fs-ext4 kmod-fs-exfat kmod-fs-ntfs3 luci-app-samba4 wsdd2
}

apply_ui_fixes() {
    echo -e "${GREEN}[+] Добавление сервисов во вкладку 'Службы' и исправление UI...${NC}"
    
    # Интеграция NFQWS2
    mkdir -p /www/luci-static/resources/view/nfqws2
    cat > /www/luci-static/resources/view/nfqws2/nfqws2.js <<'EOF'
'use strict';
'require view';

return view.extend({
    handleSave: null,
    handleSaveApply: null,
    handleReset: null,

    render: function() {
        var hostname = window.location.hostname;
        var port = '90';
        var url = 'http://' + hostname + ':' + port;

        if (window.location.protocol === 'https:') {
            return E('div', { style: 'padding: 20px; text-align: center;' }, [
                E('p', _('HTTPS соединение блокирует встроенный интерфейс NFQWS2 через LuCI.')),
                E('p', { style: 'margin-bottom: 20px;' }, _('Пожалуйста, откройте NFQWS2 в новой вкладке для полноценного управления.')),
                E('a', {
                    'class': 'btn cbi-button-action',
                    'href': url,
                    'target': '_blank',
                    'style': 'padding: 10px 20px; font-size: 1.1em;'
                }, _('Открыть NFQWS2'))
            ]);
        }

        return E('div', {
            style: 'position: relative; left: -20px; width: calc(100% + 40px); height: 92vh; overflow: hidden;'
        }, E('iframe', {
            src: url,
            style: 'width: 100%; height: 100%; border: none;'
        }));
    }
});
EOF

    cat > /usr/share/luci/menu.d/luci-app-nfqws2.json <<'EOF'
{
    "admin/services/nfqws2": {
        "title": "NFQWS2",
        "order": 61,
        "action": {
            "type": "view",
            "path": "nfqws2/nfqws2"
        }
    }
}
EOF

    # Интеграция DashboardXD
    mkdir -p /www/luci-static/resources/view/dashboardxd
    cat > /www/luci-static/resources/view/dashboardxd/dashboardxd.js <<'EOF'
'use strict';
'require view';

return view.extend({
    handleSave: null,
    handleSaveApply: null,
    handleReset: null,

    render: function() {
        var hostname = window.location.hostname;
        var port = '9090';
        var url = 'http://' + hostname + ':' + port + '/ui';

        if (window.location.protocol === 'https:') {
            return E('div', { style: 'padding: 20px; text-align: center;' }, [
                E('p', _('HTTPS соединение блокирует встроенный интерфейс DashboardXD через LuCI.')),
                E('p', { style: 'margin-bottom: 20px;' }, _('Пожалуйста, откройте DashboardXD в новой вкладке для полноценного управления.')),
                E('a', {
                    'class': 'btn cbi-button-action',
                    'href': url,
                    'target': '_blank',
                    'style': 'padding: 10px 20px; font-size: 1.1em;'
                }, _('Открыть DashboardXD'))
            ]);
        }

        return E('div', {
            style: 'position: relative; left: -20px; width: calc(100% + 40px); height: 92vh; overflow: hidden;'
        }, E('iframe', {
            src: url,
            style: 'width: 100%; height: 100%; border: none;'
        }));
    }
});
EOF

    cat > /usr/share/luci/menu.d/luci-app-dashboardxd.json <<'EOF'
{
    "admin/services/dashboardxd": {
        "title": "DashboardXD",
        "order": 62,
        "action": {
            "type": "view",
            "path": "dashboardxd/dashboardxd"
        }
    }
}
EOF

    # Автоматический фикс интерфейса для MagiTrickle, если файл существует
    MAGI_FILE="/www/luci-static/resources/view/magitrickle/magitrickle.js"
    if [ -f "$MAGI_FILE" ]; then
        echo -e "${CYAN}Применение фикса отображения для MagiTrickle...${NC}"
        sed -i "s/return E('iframe'/return E('div', { style: 'position: relative; left: -20px; width: calc(100% + 40px); height: 92vh; overflow: hidden;' }, E('iframe'/g" "$MAGI_FILE"
    fi

    # Очистка кеша LuCI
    rm -rf /tmp/luci-indexcache /tmp/luci-modulecache/
    echo -e "${GREEN}Кеш LuCI очищен.${NC}"
}

# ==========================================
# ИНТЕРАКТИВНОЕ МЕНЮ
# ==========================================
echo -e "Выберите компоненты для установки (введите номера через пробел, например: ${GREEN}1 2 4 7${NC}):"
echo "1) Файловый менеджер и nano"
echo "2) VPN: Mihomo + MagiTrickle"
echo "3) DNS: Быстрая настройка Dnsmasq"
echo "4) Обход блокировок: NFQWS + Web-интерфейс"
echo "5) Внешний вид: Тема LuCI Proton2025"
echo "6) Сетевое хранилище: Samba Share + зависимости"
echo "7) Системное: Добавить DashboardXD и NFQWS2 (в Службы) + фикс UI MagiTrickle"
echo "8) Установить ВСЁ сразу"
echo ""

read -p "Ваш выбор: " choices

# Обработка выбора пользователя
if echo "$choices" | grep -q "8"; then
    install_base
    install_vpn
    install_dns
    install_nfqws
    install_theme
    install_samba
    apply_ui_fixes
else
    for choice in $choices; do
        case $choice in
            1) install_base ;;
            2) install_vpn ;;
            3) install_dns ;;
            4) install_nfqws ;;
            5) install_theme ;;
            6) install_samba ;;
            7) apply_ui_fixes ;;
            *) echo -e "${RED}Пропущен неизвестный пункт: $choice${NC}" ;;
        esac
    done
fi

echo -e "${CYAN}=================================================${NC}"
echo -e "${GREEN}Установка завершена!${NC}"
echo -e "1. Для запуска VPN зайдите в LuCI -> Службы -> Mihomo и вставьте вашу конфигурацию."
echo -e "2. Самба диск подключается из Windows командой: net use I: \\\\192.168.1.1\\hdd /persistent:yes"
echo -e "${CYAN}=================================================${NC}"
