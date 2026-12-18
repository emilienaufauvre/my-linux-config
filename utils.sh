#!/bin/bash

set -eu

function install_vim_plugin()
{
	if [[ -d "$2" ]]; then
		printf 'Keeping existing plugin: %s\n' "$2"
	else
		git clone "$1" "$2"
	fi
}

function install_gnome_extension()
(
	uuid=$1
	version_tag=$2
	checksum=$3
	old_uuid=$4

	workdir=$(mktemp -d)
	trap 'rm -rf -- "$workdir"' EXIT
	bundle="$workdir/extension.zip"

	curl --fail --silent --show-error --location --retry 2 \
		"https://extensions.gnome.org/download-extension/$uuid.shell-extension.zip?version_tag=$version_tag" \
		-o "$bundle"
	printf '%s  %s\n' "$checksum" "$bundle" | sha256sum --check --status || {
		printf 'Checksum verification failed for %s.\n' "$uuid" >&2
		exit 1
	}
	gnome-extensions install --force "$bundle"

	# Update the extension list even if the running Shell has not discovered the new bundle yet.
	gjs -c '
		const { Gio } = imports.gi;
		const [uuid, oldUuid] = ARGV;
		const settings = new Gio.Settings({ schema_id: "org.gnome.shell" });
		const enabledKey = "enabled-extensions";
		const disabledKey = "disabled-extensions";
		const enabled = settings.get_strv(enabledKey).filter(id => id !== oldUuid);
		const disabled = settings.get_strv(disabledKey).filter(id => id !== uuid);
		if (!enabled.includes(uuid))
			enabled.push(uuid);
		if (!settings.set_strv(disabledKey, disabled) || !settings.set_strv(enabledKey, enabled))
			throw new Error(`Could not enable ${uuid}.`);
		Gio.Settings.sync();
	' "$uuid" "$old_uuid"
)

function install_theme()
(
	archive_url=$1
	shift

	workdir=$(mktemp -d)
	trap 'rm -rf -- "$workdir"' EXIT

	curl --fail --silent --show-error --location -o "$workdir/theme.tar.gz" -- "$archive_url"
	tar -xzf "$workdir/theme.tar.gz" -C "$workdir" --strip-components=1
	(cd "$workdir" && ./install.sh "$@")
)

function install_orchis()
(
	archive_url=$1
	theme_name=$2
	libadwaita=$3
	shift 3
	theme_dir="$HOME/.themes"

	case "$libadwaita" in
		0)
			install_theme "$archive_url" --dest "$theme_dir" "$@"
			exit
			;;
		1) ;;
		*)
			echo 'ORCHIS_LIBADWAITA must be 0 or 1.' >&2
			exit 2
			;;
	esac

	config_dir="${XDG_CONFIG_HOME:-$HOME/.config}/gtk-4.0"
	theme_gtk4="$theme_dir/$theme_name/gtk-4.0"
	files=(assets gtk.css gtk-dark.css)
	for file in "${files[@]}"; do
		path="$config_dir/$file"
		if [[ -L "$path" && "$(readlink -- "$path")" == "$theme_gtk4/$file" ]]; then
			continue
		fi
		if [[ -e "$path" || -L "$path" ]]; then
			printf 'Refusing to overwrite an existing GTK 4 setting: %s\n' "$path" >&2
			exit 1
		fi
	done

	# Let the official installer create links in a temporary home, not replace user files.
	staged_home=$(mktemp -d)
	trap 'rm -rf -- "$staged_home"' EXIT
	HOME="$staged_home" XDG_CONFIG_HOME="$staged_home/.config" XDG_DATA_HOME="$staged_home/.local/share" \
		install_theme "$archive_url" --dest "$theme_dir" "$@" --libadwaita

	for file in "${files[@]}"; do
		link="$staged_home/.config/gtk-4.0/$file"
		if [[ ! -L "$link" || ! -e "$link" || "$(readlink -- "$link")" != "$theme_gtk4/$file" ]]; then
			printf 'Orchis did not create the expected libadwaita link: %s\n' "$file" >&2
			exit 1
		fi
	done

	mkdir -p "$config_dir"
	for file in "${files[@]}"; do
		path="$config_dir/$file"
		if [[ ! -L "$path" || "$(readlink -- "$path")" != "$theme_gtk4/$file" ]]; then
			ln -sT -- "$theme_gtk4/$file" "$path"
		fi
	done
)

function usage()
{
	printf 'Usage: %s install_vim_plugin URL DIRECTORY\n' "$0" >&2
	printf '       %s install_gnome_extension UUID VERSION_TAG SHA256 OLD_UUID\n' "$0" >&2
	printf '       %s install_theme ARCHIVE_URL [OPTIONS...]\n' "$0" >&2
	printf '       %s install_orchis ARCHIVE_URL THEME_NAME LIBADWAITA [OPTIONS...]\n' "$0" >&2
	exit 2
}

case "${1:-}:$#" in
	install_vim_plugin:3)
		shift
		install_vim_plugin "$@"
		;;
	install_gnome_extension:5)
		shift
		install_gnome_extension "$@"
		;;
	install_theme:*)
		[[ $# -ge 2 ]] || usage
		shift
		install_theme "$@"
		;;
	install_orchis:*)
		[[ $# -ge 4 ]] || usage
		shift
		install_orchis "$@"
		;;
	*)
		usage
		;;
esac
