hl.monitor({
    output   = "DP-1",
    mode     = "3440x1440@180.00Hz",
    position = "0x0",
    scale    = 1
})

-- Disable automatic HDR switching for fullscreen apps (monitor runs 8-bit)
hl.config({ render = { cm_auto_hdr = 0 } })
