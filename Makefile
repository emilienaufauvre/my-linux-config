####################################################################################################
# Run make as the user being configured. Only APT commands use sudo.                               #
####################################################################################################

.PHONY: packages bash vim gnome theme touchpad

ORCHIS_REV := a4c48a425e63808345e824495964bd9c2f462e04
ORCHIS_NAME := Orchis-Compact
ORCHIS_THEME := $(ORCHIS_NAME)-Dark
ORCHIS_LIBADWAITA ?= 0
TELA_CIRCLE_REV := c0adf1ab92f564e3b83540441921f26d121b09c3
WSF_VERSION := 1.0.4
WSF_DEB_SHA256 := a6da5b79ff1cebb26a41ea96d9d77f0f12504935761d8466cd69a8bae95bcc6d
USER_THEME_UUID := user-theme@gnome-shell-extensions.gcampax.github.com
DOCK_SCHEMA := org.gnome.shell.extensions.dash-to-dock
TOUCHPAD_SCHEMA := org.gnome.desktop.peripherals.touchpad

all: init packages bash vim gnome theme touchpad end

####################################################################################################

init:

	@echo ------------------------------------------------------------------------------------------
	@echo - Starting the setup ---------------------------------------------------------------------
	@echo ------------------------------------------------------------------------------------------

	# Enable the Ubuntu Universe repository...
	@sudo add-apt-repository -y universe

####################################################################################################

bash:

	@echo ------------------------------------------------------------------------------------------
	@echo - Bash -----------------------------------------------------------------------------------
	@echo ------------------------------------------------------------------------------------------
	
	# Runcom file...
	@cp bash/.bashrc ~/.bashrc
	@cp bash/.bash_aliases ~/.bash_aliases
	@cp bash/.bash_colors ~/.bash_colors
	@cp bash/.bash_xserver ~/.bash_xserver

####################################################################################################

vim:

	@echo ------------------------------------------------------------------------------------------
	@echo - Vim ------------------------------------------------------------------------------------
	@echo ------------------------------------------------------------------------------------------

	# Runcom file...
	@cp vim/.vimrc ~/.vimrc

	# Xclip...
	@sudo apt install -y xclip
	
	# Plugins:
	# - Pathogen...
	@mkdir -p ~/.vim/autoload ~/.vim/bundle
	@if [ ! -f ~/.vim/autoload/pathogen.vim ]; then \
		set -eu; \
		pathogen=$$(mktemp "$$HOME/.vim/autoload/.pathogen.vim.XXXXXX"); \
		trap 'rm -f -- "$$pathogen"' EXIT; \
		curl -fLSso "$$pathogen" https://tpo.pe/pathogen.vim; \
		mv -T -- "$$pathogen" ~/.vim/autoload/pathogen.vim; \
	fi
	# -- Nerdtree...
	@./utils.sh install_vim_plugin https://github.com/preservim/nerdtree.git ~/.vim/bundle/nerdtree
	# -- Airline...
	@./utils.sh install_vim_plugin https://github.com/vim-airline/vim-airline ~/.vim/bundle/vim-airline
	# -- Syntastic...
	@./utils.sh install_vim_plugin https://github.com/vim-syntastic/syntastic.git ~/.vim/bundle/syntastic
	# -- Neocomplete...
	@./utils.sh install_vim_plugin https://github.com/shougo/neocomplete.vim ~/.vim/bundle/neocomplete.vim
	# -- Gruvbox (theme)...
	@./utils.sh install_vim_plugin https://github.com/morhetz/gruvbox.git ~/.vim/bundle/gruvbox

	# JetBrains...
	@if [ ! -e ~/.ideavimrc ] && [ ! -L ~/.ideavimrc ]; then \
		ln -s ~/.vimrc ~/.ideavimrc; \
	fi
	
####################################################################################################

gnome:

	@echo ------------------------------------------------------------------------------------------
	@echo - Gnome extension ------------------------------------------------------------------------
	@echo ------------------------------------------------------------------------------------------

	# Installing the gnome extensions:
	# - Net Speed Simplified (v49)...
	@./utils.sh install_gnome_extension \
		netspeedsimplified@prateekmedia.extension 76939 \
		8fc23c6b1bd8bd7dff95db3d6635e453f4106e1646b6cd837bb908b1e7f70d80 \
		simplenetspeed@biji.extension
	# - Grand Theft Focus (v12)...
	@./utils.sh install_gnome_extension \
		grand-theft-focus@zalckos.github.com 76068 \
		8b8ea73e6cc69952862885d9e58f86473932a3108ae9f022e54a0265a90bc1c7 \
		noannoyance@sindex.com

	# Ubuntu Dock:
	# - Bottom, centered, without extending to the edges...
	@gsettings set $(DOCK_SCHEMA) dock-position BOTTOM
	@gsettings set $(DOCK_SCHEMA) extend-height false
	# - Auto-hide and reveal at the screen edge without pressure...
	@gsettings set $(DOCK_SCHEMA) dock-fixed false
	@gsettings set $(DOCK_SCHEMA) manualhide false
	@gsettings set $(DOCK_SCHEMA) autohide true
	@gsettings set $(DOCK_SCHEMA) intellihide true
	@gsettings set $(DOCK_SCHEMA) require-pressure-to-show false

	# Touchpad:
	# - Scroll with two fingers across the whole pad...
	@gsettings set $(TOUCHPAD_SCHEMA) two-finger-scrolling-enabled true
	@gsettings set $(TOUCHPAD_SCHEMA) edge-scrolling-enabled false
	# - Tap-to-click with the standard button mapping...
	@gsettings set $(TOUCHPAD_SCHEMA) tap-to-click true
	@gsettings set $(TOUCHPAD_SCHEMA) click-method fingers
	@gsettings set $(TOUCHPAD_SCHEMA) tap-button-map default

####################################################################################################

theme:

	@echo ------------------------------------------------------------------------------------------
	@echo - Theme ----------------------------------------------------------------------------------
	@echo ------------------------------------------------------------------------------------------

	# Theme dependencies...
	@sudo apt install -y curl sassc gnome-themes-extra gtk2-engines-murrine \
		gtk-update-icon-cache gnome-shell-extensions

	# Installing the themes:
	# - Orchis Dark...
	@./utils.sh install_orchis \
		"https://codeload.github.com/vinceliuice/Orchis-theme/tar.gz/$(ORCHIS_REV)" \
		"$(ORCHIS_THEME)" "$(ORCHIS_LIBADWAITA)" \
		--name "$(ORCHIS_NAME)" --color dark --size standard --tweaks compact macos
	@if [ ! -s "$$HOME/.themes/$(ORCHIS_THEME)/gtk-3.0/gtk.css" ] || \
	   [ ! -s "$$HOME/.themes/$(ORCHIS_THEME)/gnome-shell/gnome-shell.css" ]; then \
		echo "Orchis did not generate the GTK and GNOME Shell stylesheets." >&2; \
		exit 1; \
	fi
	# - Tela Circle icons...
	@set -eu; \
	icons_dir="$${XDG_DATA_HOME:-$$HOME/.local/share}/icons"; \
	./utils.sh install_theme \
		"https://codeload.github.com/vinceliuice/Tela-circle-icon-theme/tar.gz/$(TELA_CIRCLE_REV)" \
		-d "$$icons_dir" standard; \
	if [ ! -s "$$icons_dir/Tela-circle/index.theme" ]; then \
		echo "Tela Circle did not generate its icon theme index." >&2; \
		exit 1; \
	fi

	# Enabling the themes...
	@gsettings set org.gnome.desktop.interface gtk-theme "$(ORCHIS_THEME)"
	@gsettings set org.gnome.desktop.interface icon-theme Tela-circle
	@gsettings set org.gnome.shell.extensions.user-theme name "$(ORCHIS_THEME)"
	@gnome-extensions enable "$(USER_THEME_UUID)" || { \
		echo 'Could not enable User Themes. Log out and back in, then run:' >&2; \
		echo '  gnome-extensions enable "$(USER_THEME_UUID)"' >&2; \
		exit 1; \
	}

####################################################################################################

packages:

	@echo ------------------------------------------------------------------------------------------
	@echo - Packages -------------------------------------------------------------------------------
	@echo ------------------------------------------------------------------------------------------

	# Update...
	@sudo apt update
	
	# Git...
	@sudo apt install -y git
	
	# Vim...
	@sudo apt install -y vim

	# Gnome tweaks...
	@sudo apt install -y gnome-tweaks
	
	# Curl...
	@sudo apt install -y curl

####################################################################################################

touchpad:

	@echo ------------------------------------------------------------------------------------------
	@echo - Touchpad ------------------------------------------------------------------------------
	@echo ------------------------------------------------------------------------------------------

	# Installing Wayland Scroll Factor...
	@set -eu; \
	workdir=$$(mktemp -d); \
	trap 'rm -rf -- "$$workdir"' EXIT; \
	deb="$$workdir/wayland-scroll-factor_$(WSF_VERSION)-1_amd64.deb"; \
	curl --fail --silent --show-error --location --retry 2 \
		"https://github.com/daniel-g-carrasco/wayland-scroll-factor/releases/download/v$(WSF_VERSION)/wayland-scroll-factor_$(WSF_VERSION)-1_amd64.deb" \
		-o "$$deb"; \
	printf '%s  %s\n' "$(WSF_DEB_SHA256)" "$$deb" | sha256sum --check --status || { \
		printf 'Checksum verification failed for Wayland Scroll Factor %s.\n' "$(WSF_VERSION)" >&2; \
		exit 1; \
	}; \
	sudo apt install -y "$$deb"; \
	wsf set 0.75; \
	wsf enable

####################################################################################################

end:

	@echo ------------------------------------------------------------------------------------------
	@echo - Setup finished -------------------------------------------------------------------------
	@echo ------------------------------------------------------------------------------------------

	# Clean...
	@sudo apt autoremove
