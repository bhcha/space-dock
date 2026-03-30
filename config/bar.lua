local colors = require("colors")

sbar.bar({
  position = "bottom",
  height = 48,
  y_offset = 0,
  color = colors.bar.bg,
  shadow = true,
  sticky = true,
  topmost = "window",
  padding_right = 8,
  padding_left = 8,
})
