# Fish loads this by command name from ~/.config/fish/completions/.
# Completions only change what Tab offers. They do not recolor arguments.

complete -c hyprluggage -f

complete -c hyprluggage -n __fish_use_subcommand -a switch -d 'Switch theme'
complete -c hyprluggage -n __fish_use_subcommand -a browse -d 'Browse and import Omarchy themes'
complete -c hyprluggage -n __fish_use_subcommand -a import -d 'Import an Omarchy theme from GitHub'
complete -c hyprluggage -n __fish_use_subcommand -a apply-aether -d 'Convert an Aether theme'
complete -c hyprluggage -n __fish_use_subcommand -a tui -d 'Theme browser'
complete -c hyprluggage -n __fish_use_subcommand -a list -d 'Show all themes'
complete -c hyprluggage -n __fish_use_subcommand -a ls -d 'Show all themes'
complete -c hyprluggage -n __fish_use_subcommand -a current -d 'Print current theme'
complete -c hyprluggage -n __fish_use_subcommand -a reload -d 'Re-apply current theme'
complete -c hyprluggage -n __fish_use_subcommand -a fix -d 'Fix broken symlinks'
complete -c hyprluggage -n __fish_use_subcommand -a doctor -d 'Health report'
complete -c hyprluggage -n __fish_use_subcommand -a appimage -d 'Install, list, remove, or update a user AppImage'
complete -c hyprluggage -n __fish_use_subcommand -a monitors -d 'Save or show host-local monitor layout'
complete -c hyprluggage -n __fish_use_subcommand -a host -d 'Host overlays map'
complete -c hyprluggage -n __fish_use_subcommand -a update -d 'Update hyprluggage to a v* release tag'
complete -c hyprluggage -n __fish_use_subcommand -a rollback -d 'Restore the previous ref'
complete -c hyprluggage -n __fish_use_subcommand -a remove -d 'Delete a theme'
complete -c hyprluggage -n __fish_use_subcommand -a rm -d 'Delete a theme'
complete -c hyprluggage -n __fish_use_subcommand -a uninstall -d 'Delete themes or remove theme config'
complete -c hyprluggage -n __fish_use_subcommand -a help -d 'Show help'
complete -c hyprluggage -n __fish_use_subcommand -a version -d 'Version info'

# Require appimage before these actions, so top-level `hyprluggage update`
# does not offer install/list/remove or AppImage files.
complete -c hyprluggage -n '__fish_seen_subcommand_from appimage; and not __fish_seen_subcommand_from install list remove update' -a install -d 'Install a user AppImage into ~/Applications'
complete -c hyprluggage -n '__fish_seen_subcommand_from appimage; and not __fish_seen_subcommand_from install list remove update' -a list -d 'List installed user AppImages'
complete -c hyprluggage -n '__fish_seen_subcommand_from appimage; and not __fish_seen_subcommand_from install list remove update' -a remove -d 'Remove one installed AppImage'
complete -c hyprluggage -n '__fish_seen_subcommand_from appimage; and not __fish_seen_subcommand_from install list remove update' -a update -d 'Replace an installed AppImage with a newer file'

function __fish_hyprluggage_appimage_file_slot
    set -l cmd (commandline -opc)
    test (count $cmd) -eq 3
    or return 1
    test "$cmd[2]" = appimage
    or return 1
    contains -- "$cmd[3]" install update
end

function __fish_hyprluggage_appimage_name_slot
    set -l cmd (commandline -opc)
    test (count $cmd) -ge 4
    or return 1
    test "$cmd[2]" = appimage
    or return 1
    contains -- "$cmd[3]" install update
end

function __fish_hyprluggage_appimage_names
    hyprluggage appimage list 2>/dev/null | string match -r '^\S+'
end

# Directories, so Tab can move into them, and AppImage files only.
# __fish_complete_suffix also offers every other file, which we do not want.
function __fish_hyprluggage_appimages
    set -l token (commandline -ct)
    __fish_complete_directories "$token"

    # Look up files with a leading ~/ expanded. Print the path with the
    # same ~/ the user typed. Do not expand ~otheruser.
    set -l search "$token"
    if string match -qr '^~(/|$)' -- "$search"
        set search (string replace -r '^~' -- "$HOME" "$search")
    end

    set -l dir .
    set -l base "$search"
    if string match -q '*/*' -- "$search"
        if string match -qr '/$' -- "$search"
            # "~/Downloads/" is the directory itself, not a file prefix
            # named Downloads in its parent. path basename would return
            # Downloads here.
            set dir (string replace -r '/+$' '' -- "$search")
            test -n "$dir"
            or set dir /
            set base ""
        else
            set dir (path dirname -- "$search")
            set base (path basename -- "$search")
        end
    end

    for f in "$dir"/"$base"*.AppImage "$dir"/"$base"*.appimage
        test -f "$f"
        or continue
        set -l shown "$f"
        if string match -qr '^~(/|$)' -- "$token"
            if string match -q -- "$HOME/*" "$f"
                set shown "~"(string replace -- "$HOME" "" "$f")
            end
        end
        printf '%s\n' "$shown"
    end
end

# File slot only. The optional name is not completed with files.
complete -c hyprluggage -n '__fish_hyprluggage_appimage_file_slot' -f -a '(__fish_hyprluggage_appimages)'
complete -c hyprluggage -n '__fish_hyprluggage_appimage_name_slot' -f -a '(__fish_hyprluggage_appimage_names)'

complete -c hyprluggage -n '__fish_seen_subcommand_from appimage; and __fish_seen_subcommand_from remove' -f -a '(__fish_hyprluggage_appimage_names)'

complete -c hyprluggage -n '__fish_seen_subcommand_from monitors; and not __fish_seen_subcommand_from save path' -a save -d 'Save host-local monitor layout'
complete -c hyprluggage -n '__fish_seen_subcommand_from monitors; and not __fish_seen_subcommand_from save path' -a path -d 'Show host-local monitor layout'
complete -c hyprluggage -n '__fish_seen_subcommand_from host; and not __fish_seen_subcommand_from envs monitors' -a envs -d 'Host environment overlays'
complete -c hyprluggage -n '__fish_seen_subcommand_from host; and not __fish_seen_subcommand_from envs monitors' -a monitors -d 'Host monitor layout'
