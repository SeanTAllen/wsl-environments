if status is-interactive
    function codex
        set -l launcher "$HOME/.local/share/zulip-mention-listener/current/bin/zulip-codex"
        if isatty stdin; and isatty stdout; and test -x "$launcher"
            if test (count $argv) -eq 0
                "$launcher"
                return $status
            end
            if test (count $argv) -eq 2; and test "$argv[1]" = resume; and string match -qr -- '^[[:xdigit:]]{8}(-[[:xdigit:]]{4}){3}-[[:xdigit:]]{12}\z' "$argv[2]"
                "$launcher" $argv
                return $status
            end
        end
        command codex $argv
    end

    function claude
        set -l plugin "$HOME/.local/share/zulip-mention-listener/current"
        if isatty stdin; and isatty stdout; and test -x "$plugin/bin/zulip-mention-listener"
            set -l load_plugin false
            switch (count $argv)
                case 0
                    set load_plugin true
                case 1
                    contains -- "$argv[1]" -c --continue -r --resume; and set load_plugin true
                case 2
                    if contains -- "$argv[1]" -r --resume; and not string match -q -- '-*' "$argv[2]"
                        set load_plugin true
                    end
            end
            if test $load_plugin = true
                env -u CODEX_THREAD_ID claude --plugin-dir "$plugin" $argv
                return $status
            end
        end
        command claude $argv
    end
end
