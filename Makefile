# NwLinux - инкрементальная сборка ISO.
SHELL        := /bin/bash
.SHELLFLAGS  := -eo pipefail -c
.DEFAULT_GOAL := help

VERSION ?= 0.0.1
BUILD   := $(CURDIR)/build
STAMPS  := $(CURDIR)/.stamps
LBDIR   := $(CURDIR)/tools/live-build
ISO     := nwlinux-$(VERSION)-amd64.iso
export VERSION BUILD LBDIR

ifneq ($(words $(CURDIR)),1)
$(error В пути проекта есть пробелы: "$(CURDIR)". Перенеси проект в папку без пробелов)
endif

LBENV := LIVE_BUILD=$(LBDIR) \
         PATH=$(LBDIR)/frontend:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin \
         GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=safe.directory GIT_CONFIG_VALUE_0=$(LBDIR) \
         DEBIAN_FRONTEND=noninteractive
LB := sudo env $(LBENV) $(LBDIR)/frontend/lb

STALE := live-build/config/package-lists/nwos.list.chroot \
         live-build/config/hooks/live/0100-nwos-branding.hook.chroot \
         live-build/config/includes.chroot \
         calamares/branding/nwos \
         overlay/usr/lib/nw/nw-game-watch \
         overlay/etc/nw/games.list \
         overlay/etc/xdg/autostart/nw-game-watch.desktop \
         overlay/usr/share/nw/furry.png \
         overlay/usr/share/nw/logos/furry.txt \
         overlay/usr/share/icons/hicolor/48x48/apps/nwlinux-furry.png \
         overlay/usr/share/icons/hicolor/64x64/nwlinux-furry.png \
         overlay/usr/share/icons/hicolor/128x128/apps/nwlinux-furry.png \
         overlay/usr/share/icons/hicolor/256x256/apps/nwlinux-furry.png
$(foreach f,$(wildcard $(STALE)),$(info >> Удаляю устаревшее: $(f))$(shell rm -rf '$(f)'))

hash = $(shell find $(1) -type f 2>/dev/null | LC_ALL=C sort | xargs -d '\n' -r sha256sum | sha256sum | cut -c1-16)
CFG_ID := $(call hash,scripts/lb-config.sh)
PKG_ID := $(call hash,live-build/config/package-lists live-build/config/archives live-build/config/packages.chroot)
OVL_ID := $(call hash,overlay calamares live-build/config/hooks)

.PHONY: help iso repack run run-disk status clean distclean umount check-lb release

help:
	@echo "NwLinux $(VERSION) - цели make:"
	@echo "  make iso        собрать ISO (инкрементально: только изменённое)"
	@echo "  make repack     пересобрать только сам образ (squashfs+iso)"
	@echo "  make run        запустить ISO в QEMU (установка на qcow2-диск)"
	@echo "  make run-disk   загрузиться с установленного диска (без ISO)"
	@echo "  make status     показать, какие этапы live-build выполнены"
	@echo "  make umount     размонтировать chroot после прерванной сборки"
	@echo "  make clean      убрать chroot и образ, КЕШ СКАЧАННОГО оставить"
	@echo "  make distclean  удалить всё в build/ (полная пересборка с нуля)"

check-lb:
	@[ -x $(LBDIR)/frontend/lb ] || { echo "Нет tools/live-build. Запусти ./scripts/00-setup-host.sh"; exit 1; }

$(STAMPS):
	@mkdir -p $@

$(STAMPS)/config-$(CFG_ID): | check-lb $(STAMPS)
	@./scripts/umount-chroot.sh $(BUILD)
	@sudo rm -rf $(BUILD)/chroot $(BUILD)/.build
	./scripts/lb-config.sh
	@rm -f $(STAMPS)/config-* $(STAMPS)/pkgs-* $(STAMPS)/overlay-*
	@touch $@

$(STAMPS)/pkgs-$(PKG_ID): $(STAMPS)/config-$(CFG_ID)
	@echo ">> Списки пакетов: $$(ls live-build/config/package-lists | tr '\n' ' ')"
	@bad="$$(grep -rnE '^[[:space:]]*(spectacle|libreoffice-kde5)[[:space:]]*$$' live-build/config 2>/dev/null || true)"; \
	  if [ -n "$$bad" ]; then echo "ОШИБКА: устаревшие имена пакетов (spectacle -> kde-spectacle, libreoffice-kde5 -> libreoffice-plasma):"; \
	  echo "$$bad"; echo "Исправь эти строки или удали лишний файл."; exit 1; fi
	@./scripts/umount-chroot.sh $(BUILD)
	@sudo rm -rf $(BUILD)/chroot
	@# сбрасываем все этапы, КРОМЕ config (его создаёт lb config; без него lb build не стартует)
	@sudo find $(BUILD)/.build -mindepth 1 -maxdepth 1 ! -name 'config' -exec rm -rf {} + 2>/dev/null || true
	@for d in package-lists archives packages.chroot; do \
	  sudo mkdir -p $(BUILD)/config/$$d; \
	  sudo rsync -a live-build/config/$$d/ $(BUILD)/config/$$d/; \
	done
	@# удаляем наши устаревшие списки (переименованные/удалённые), lb-шные live.list.chroot не трогаем
	@for f in $(BUILD)/config/package-lists/*.list.chroot; do b=$$(basename $$f); \
	  [ "$$b" = live.list.chroot ] || [ -e live-build/config/package-lists/$$b ] || sudo rm -f $$f; done
	@# проверка: наши списки в build/ совпадают с исходными
	@for f in live-build/config/package-lists/*; do cmp -s $$f $(BUILD)/config/package-lists/$$(basename $$f) \
	  || { echo "ОШИБКА: $$f не скопирован в build/"; exit 1; }; done
	@bad="$$(sudo grep -rnE '^[[:space:]]*(spectacle|libreoffice-kde5)[[:space:]]*$$' $(BUILD)/config 2>/dev/null || true)"; \
	  if [ -n "$$bad" ]; then echo "ОШИБКА: в build/config остались устаревшие имена пакетов:"; echo "$$bad"; exit 1; fi
	@rm -f $(STAMPS)/pkgs-*
	@touch $@
	@echo ">> Список пакетов обновлён ($(PKG_ID)); chroot будет создан заново из кеша"

$(STAMPS)/overlay-$(OVL_ID): $(STAMPS)/config-$(CFG_ID)
	sudo mkdir -p $(BUILD)/config/hooks $(BUILD)/config/includes.chroot
	sudo rsync -a live-build/config/hooks/ $(BUILD)/config/hooks/
	sudo rsync -a --delete overlay/ $(BUILD)/config/includes.chroot/
	sudo mkdir -p $(BUILD)/config/includes.chroot/etc/calamares \
	              $(BUILD)/config/includes.chroot/usr/share/calamares/branding \
	              $(BUILD)/config/includes.chroot/usr/lib/calamares/modules
	sudo mkdir -p $(BUILD)/config/includes.chroot/usr/share/nw/calamares/modules && sudo rsync -a calamares/settings.conf $(BUILD)/config/includes.chroot/usr/share/nw/calamares/
	sudo rsync -a calamares/modules/ $(BUILD)/config/includes.chroot/usr/share/nw/calamares/modules/
	sudo rsync -a calamares/branding/nwlinux $(BUILD)/config/includes.chroot/usr/share/calamares/branding/
	sudo rsync -a calamares/modules/nwconfig $(BUILD)/config/includes.chroot/usr/lib/calamares/modules/
	@# сбрасываем этапы includes/hooks/binary (по шаблону имени - подходит для старых и новых версий)
	@sudo find $(BUILD)/.build -maxdepth 1 \( -name '*include*' -o -name '*hook*' -o -name '*binary*' -o -name '*checksums*' \) -delete 2>/dev/null || true
	@rm -f $(STAMPS)/overlay-*
	@touch $@
	@echo ">> Overlay обновлён ($(OVL_ID))"

umount:
	@./scripts/umount-chroot.sh $(BUILD)

iso: check-lb umount $(STAMPS)/pkgs-$(PKG_ID) $(STAMPS)/overlay-$(OVL_ID)
	@echo ">> live-build: $$($(LB) --version 2>&1 | head -n1)"
	@cd $(BUILD) && { $(LB) build </dev/null 2>&1 | tee $(CURDIR)/build.log; } \
	  || { echo; echo "=== СБОРКА УПАЛА. Ошибки из build.log: ==="; \
	       grep -nE '^(E:|W: .*(fail|error))|dpkg: error|returned error' $(CURDIR)/build.log | tail -25; \
	       echo "Полный лог: $(CURDIR)/build.log"; exit 1; }
	@f="$$(ls -1 $(BUILD)/*.iso 2>/dev/null | head -n1)"; \
	  [ -n "$$f" ] || { echo "ISO не создан - смотри build.log"; exit 1; }; \
	  sudo cp -f "$$f" $(ISO); sudo chown $$(id -u):$$(id -g) $(ISO); \
	  sha256sum $(ISO) > $(ISO).sha256; \
	  echo "ГОТОВО: $(CURDIR)/$(ISO)"

repack: check-lb
	@sudo find $(BUILD)/.build -maxdepth 1 \( -name '*binary*' -o -name '*checksums*' \) -delete 2>/dev/null || true
	@$(MAKE) --no-print-directory iso

run:
	./scripts/run-qemu.sh $(ISO)

run-disk:
	NW_BOOT_DISK=1 ./scripts/run-qemu.sh

status:
	@echo "Выполненные этапы:"; ls $(BUILD)/.build 2>/dev/null || echo "  (ничего)"
	@echo; ls -lh $(BUILD)/cache 2>/dev/null || true

clean: umount
	sudo rm -rf $(BUILD)/chroot $(BUILD)/binary $(BUILD)/.build $(BUILD)/*.iso $(STAMPS)

distclean: umount
	sudo rm -rf $(BUILD) $(STAMPS) build.log

release:
	@VERSION=$(VERSION) ./scripts/release.sh $(ARGS)
