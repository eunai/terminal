#!/usr/bin/env python3
# Auto-swatches: each of the profile's eight Change Style triggers calls hex_sgr(hex: matches[1])
# for each hex code and applies the SGR it returns. Same colors as hexswatch in bash/bashrc.
# Runs from iTerm2's Scripts/AutoLaunch folder (linked there as docs/manual-setup.md says).
import iterm2


async def main(connection):
    @iterm2.RPC
    async def hex_sgr(hex):
        r, g, b = (int(hex[i:i + 2], 16) for i in (0, 2, 4))
        fg = "38:2:1:0:0:0" if 0.299 * r + 0.587 * g + 0.114 * b > 140 else "38:2:1:255:255:255"
        return f"48:2:1:{r}:{g}:{b};{fg}"

    await hex_sgr.async_register(connection)


iterm2.run_forever(main)
