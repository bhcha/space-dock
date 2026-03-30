return {
  bar = {
    bg = 0xf02c2e34,
  },
  bg1 = 0xff363944,
  bg2 = 0xff414550,
  white = 0xffe2e2e3,
  grey = 0xff7f8490,
  highlight = 0xff7aa2f7,
  transparent = 0x00000000,

  with_alpha = function(color, alpha)
    if alpha > 1.0 or alpha < 0.0 then return color end
    return (color & 0x00ffffff) | (math.floor(alpha * 255.0) << 24)
  end,
}
