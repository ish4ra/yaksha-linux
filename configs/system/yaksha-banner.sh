# shellcheck shell=sh
# Yaksha Linux: show the system summary when an interactive terminal opens.
#
# Login shells read this through /etc/profile. Other Bash shells, such as the
# ones in Alacritty, read it through ~/.bashrc. The variable holds the terminal
# that already has the summary, so subshells stay quiet and new windows do not.
case $- in
    *i*)
        if [ -z "${TMUX:-}" ] && [ "${YAKSHA_BANNER:-}" != "$(tty)" ] \
            && command -v yaksha-fetch >/dev/null; then
            YAKSHA_BANNER=$(tty)
            export YAKSHA_BANNER
            yaksha-fetch
        fi
        ;;
esac
