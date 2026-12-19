function __ff_kde_accent_hex --description 'Read current KDE Plasma accent color as #rrggbb'
    set -l kdeglobals "$HOME/.config/kdeglobals"
    if test -r "$kdeglobals"
        set -l rgb (awk '
            /^\[/ { section = $0; next }
            section == "[General]" && /^AccentColor=/ { sub(/^AccentColor=/, ""); acc = $0 }
            section == "[Colors:View]" && /^DecorationFocus=/ { sub(/^DecorationFocus=/, ""); dec = $0 }
            section == "[Colors:Window]" && /^ForegroundActive=/ { sub(/^ForegroundActive=/, ""); fg = $0 }
            END {
                val = (acc != "" ? acc : (dec != "" ? dec : fg))
                if (val != "") {
                    n = split(val, c, ",")
                    if (n >= 3) printf "#%02x%02x%02x\n", c[1]+0, c[2]+0, c[3]+0
                }
            }
        ' "$kdeglobals")
        if test -n "$rgb"
            echo "$rgb"
            return 0
        end
    end
    echo "#a79f64"
end

function fastfetch --wraps=fastfetch --description 'Run fastfetch synced to the KDE Plasma accent color'
    # Pass through directly for non-display / custom-config invocations
    for arg in $argv
        switch $arg
            case -h --help -v --version --list-\* --format --gen-config -c --config -s --structure
                command fastfetch $argv
                return $status
        end
    end

    set -l accent (__ff_kde_accent_hex)
    set -l extra_args

    set -l has_color_keys 0
    set -l has_logo 0
    for arg in $argv
        switch $arg
            case --color-keys --color-keys=\*
                set has_color_keys 1
            case -l --logo --logo=\*
                set has_logo 1
        end
    end

    if test $has_color_keys -eq 0
        set -a extra_args --color-keys "$accent"
    end

    if test $has_logo -eq 0
        set -l base_logo "$HOME/.config/fastfetch/mygold-logomark-cropped.png"
        set -l tinter "$HOME/.config/fastfetch/tint-logo.py"
        if test -f "$base_logo" -a -f "$tinter"; and test "$accent" != "#a79f64"
            set -l hex_clean (string replace -a '#' '' "$accent")
            set -l cache_dir "$HOME/.cache/fastfetch"
            set -l tinted_logo "$cache_dir/logo-$hex_clean.png"
            if not test -f "$tinted_logo"
                python3 "$tinter" "$base_logo" "$accent" "$tinted_logo" 2>/dev/null
            end
            if test -f "$tinted_logo"
                set -a extra_args --logo "$tinted_logo"
            end
        end
    end

    command fastfetch $extra_args $argv
end
