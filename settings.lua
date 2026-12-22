data:extend({
  -- Startup settings (enemy tier gating & mini-boss tuning)
  {
    type = "string-setting",
    name = "cse-max-enemy-tier",
    setting_type = "startup",
    default_value = "big",
    allowed_values = { "small", "medium", "big", "behemoth" },
    order = "aa"
  },
  {
    type = "bool-setting",
    name = "cse-behemoth-miniboss-mode",
    setting_type = "startup",
    default_value = false,
    order = "ab"
  },
  {
    type = "double-setting",
    name = "cse-behemoth-spawn-weight",
    setting_type = "startup",
    default_value = 0.004,
    minimum_value = 0.001,
    maximum_value = 0.5,
    order = "ac"
  },
  {
    type = "double-setting",
    name = "cse-behemoth-health-multiplier",
    setting_type = "startup",
    default_value = 0.75,
    minimum_value = 0.25,
    maximum_value = 2.0,
    order = "ad"
  },
  {
    type = "string-setting",
    name = "cse-max-gleba-tier",
    setting_type = "startup",
    default_value = "medium",
    allowed_values = { "small", "medium", "big" },
    order = "ae"
  },

  -- Runtime-global settings
  {
    type = "string-setting",
    name = "cse-scaling-mode",
    setting_type = "runtime-global",
    default_value = "science-tiers",
    allowed_values = { "science-tiers", "tech-ratio", "fixed" },
    order = "a"
  },
  {
    type = "double-setting",
    name = "cse-base-cap",
    setting_type = "runtime-global",
    default_value = 0.15,
    minimum_value = 0.0,
    maximum_value = 1.0,
    order = "b"
  },
  {
    type = "double-setting",
    name = "cse-hard-max-cap",
    setting_type = "runtime-global",
    default_value = 0.65,
    minimum_value = 0.0,
    maximum_value = 1.0,
    order = "c"
  },
  {
    type = "double-setting",
    name = "cse-time-factor",
    setting_type = "runtime-global",
    default_value = 0.0,
    minimum_value = 0.0,
    maximum_value = 0.001,
    order = "d"
  },
  {
    type = "double-setting",
    name = "cse-pollution-multiplier",
    setting_type = "runtime-global",
    default_value = 0.45,
    minimum_value = 0.0,
    maximum_value = 5.0,
    order = "e"
  },
  {
    type = "double-setting",
    name = "cse-destroy-multiplier",
    setting_type = "runtime-global",
    default_value = 0.5,
    minimum_value = 0.0,
    maximum_value = 5.0,
    order = "f"
  },
  {
    type = "int-setting",
    name = "cse-max-group-size",
    setting_type = "runtime-global",
    default_value = 40,
    minimum_value = 5,
    maximum_value = 200,
    order = "g"
  },
  {
    type = "double-setting",
    name = "cse-expansion-cooldown-multiplier",
    setting_type = "runtime-global",
    default_value = 1.5,
    minimum_value = 0.5,
    maximum_value = 10.0,
    order = "h"
  },
  {
    type = "bool-setting",
    name = "cse-notify-cap-change",
    setting_type = "runtime-global",
    default_value = true,
    order = "i"
  },
  {
    type = "double-setting",
    name = "cse-attack-pollution-multiplier",
    setting_type = "runtime-global",
    default_value = 1.75,
    minimum_value = 0.5,
    maximum_value = 10.0,
    order = "j"
  },
  {
    type = "int-setting",
    name = "cse-max-expansion-distance",
    setting_type = "runtime-global",
    default_value = 4,
    minimum_value = 3,
    maximum_value = 20,
    order = "k"
  },
  {
    type = "double-setting",
    name = "cse-gleba-cap-offset",
    setting_type = "runtime-global",
    default_value = -0.15,
    minimum_value = -0.5,
    maximum_value = 0.5,
    order = "l"
  }
})
