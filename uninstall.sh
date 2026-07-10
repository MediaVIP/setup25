#!/bin/sh

# ==============================================================================
# Скрипт удаления и отката настроек OpenWrt 25.xx (TR30)
# ==============================================================================

GREEN='\033[0;32m'
CYAN='\033[0;36m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "${CYAN}=================================================${NC}"
echo -e "${RED}  Деинсталлятор компонентов TR30 (OpenWrt 25.xx)${NC}"
echo -e "${CYAN}=================================================${NC}"
echo ""

remove_base() {
    echo -e "${GREEN}[+] Удаление базовых утилит и файлового менеджера...${NC}"
    apk del luci-app-filemanager luci-i18n-filemanager-ru luci-i18n-base-ru nano-full
}

remove_vpn() {
    echo -e "${GREEN}[+] Удаление Mihomo и MagiTrickle...${NC}"
    # Удаляем пакеты, которые обычно ставит сторонний скрипт
    apk del mihomo luci-app-mihomo magitrickle luci-app-magitrickle luci-i18n-mihomo-ru
    # Зачищаем конфигурационные файлы
    rm -rf /etc/mihomo /etc/config/mihomo /etc/magitrickle /etc/config/magitrickle
    rm -rf /usr/share/mihomo
}

remove_dns() {
    echo -e "${GREEN}[+] Откат настроек Dnsmasq...${NC}"
    # Удаляем строки, которые мы добавляли в конфигурацию
    sed -i '/strict-order/d' /etc/dnsmasq.conf
    sed -i '/no-resolv/d' /etc/dnsmasq.conf
    sed -i '/server=127.0.0.1#7880/d' /etc/dnsmasq.conf
    sed -i '/server=8.8.8.8/d' /etc/dnsmasq.conf
    sed -i '/server=8.8.4.4/d' /etc/dnsmasq.conf
    sed -i '/server=1.1.1.1/d' /etc/dnsmasq.conf
    sed -i '/server=1.0.0.1/d' /etc/dnsmasq.conf
    sed -i '/server=9.9.9.9/d' /etc/dnsmasq.conf
    sed -i '/server=149.112.112.112/d' /etc/dnsmasq.conf
    sed -i '/server=94.140.14.140/d' /etc/dnsmasq.conf
    sed -i '/server=94.140.14.141/d' /etc/dnsmasq.conf
    sed -i '/server=77.88.8.8/d' /etc/dnsmasq.conf
    sed -i '/server=77.88.8.1/d' /etc/dnsmasq.conf
    
    service dnsmasq restart
    echo -e "${GREEN}Настройки DNS очищены, служба dnsmasq перезапущена.${NC}"
}

remove_nfqws() {
    echo -e "${GREEN}[+] Удаление NFQWS и веб-интерфейса...${NC}"
    # Удаляем пакеты NFQWS
    apk del nfqws2-keenetic nfqws-keenetic-web
    
    # Удаляем ключи и репозитории
    rm -f /etc/apk/keys/nfqws2-keenetic.pem
    rm -f /etc/apk/repositories.d/nfqws2-keenetic.list
    rm -f /etc/apk/keys/nfqws-keenetic-web.pem
    rm -f /etc/apk/repositories.d/nfqws-keenetic-web.list
    
    # Возвращаем стандартный wget без SSL, если нужно (в 25 версии обычно используется uclient-fetch, но вернем для порядка)
    apk del wget-ssl ca-certificates
    apk --update-cache add wget-nossl
}

remove_theme() {
    echo -e "${GREEN}[+] Удаление темы Proton2025...${NC}"
    # Удаляем все пакеты, начинающиеся с luci-theme-proton
    apk info -q | grep luci-theme-proton | xargs apk del
    
    # Очистка кеша LuCI для возврата к стандартной теме
    rm -rf /tmp/luci-indexcache /tmp/luci-modulecache/
}

remove_samba() {
    echo -e "${GREEN}[+] Удаление Samba Share и зависимостей...${NC}"
    apk del kmod-usb3 kmod-usb-storage-uas usbutils block-mount mount-utils kmod-fs-ext4 kmod-fs-exfat kmod-fs-ntfs3 luci-app-samba4 wsdd2
    rm -rf /etc/config/samba4
}

remove_ui_fixes() {
    echo -e "${GREEN}[+] Удаление кастомных вкладок из меню 'Службы'...${NC}"
    
    # Удаляем NFQWS2
    rm -rf /www/luci-static/resources/view/nfqws2
    rm -f /usr/share/luci/menu.d/luci-app-nfqws2.json
    
    # Удаляем DashboardXD
    rm -rf /www/luci-static/resources/view/dashboardxd
    rm -f /usr/share/luci/menu.d/luci-app-dashboardxd.json
    
    # Очистка кеша LuCI
    rm -rf /tmp/luci-indexcache /tmp/luci-modulecache/
    echo -e "${GREEN}Кеш LuCI очищен.${NC}"
}

# ==========================================
# ИНТЕРАКТИВНОЕ МЕНЮ
# ==========================================
echo -e "Выберите компоненты для ${RED}УДАЛЕНИЯ${NC} (введите номера через пробел, например: ${RED}1 2 4${NC}):"
echo "1) Файловый менеджер и nano"
echo "2) VPN: Mihomo + MagiTrickle"
echo "3) DNS: Вернуть стандартные настройки Dnsmasq"
echo "4) Обход блокировок: NFQWS + Web-интерфейс"
echo "5) Внешний вид: Удалить тему LuCI Proton2025"
echo "6) Сетевое хранилище: Samba Share + зависимости"
echo "7) Системное: Удалить вкладки DashboardXD и NFQWS2 из меню"
echo "8) Удалить ВСЁ из этого списка"
echo ""

read -p "Ваш выбор: " choices

if echo "$choices" | grep -q "8"; then
    remove_base
    remove_vpn
    remove_dns
    remove_nfqws
    remove_theme
    remove_samba
    remove_ui_fixes
else
    for choice in $choices; do
        case $choice in
            1) remove_base ;;
            2) remove_vpn ;;
            3) remove_dns ;;
            4) remove_nfqws ;;
            5) remove_theme ;;
            6) remove_samba ;;
            7) remove_ui_fixes ;;
            *) echo -e "${RED}Пропущен неизвестный пункт: $choice${NC}" ;;
        esac
    done
fi

echo -e "${CYAN}=================================================${NC}"
echo -e "${GREEN}Удаление завершено! Рекомендуется перезагрузить роутер (команда: reboot).${NC}"
echo -e "${CYAN}=================================================${NC}"
