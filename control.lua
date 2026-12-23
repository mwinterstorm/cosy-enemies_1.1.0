local BASE_POLLUTION_FACTOR = 0.0000009
local BASE_DESTROY_FACTOR = 0.002
local BASE_MIN_EXPANSION_COOLDOWN = 36000
local BASE_MAX_EXPANSION_COOLDOWN = 216000
local CLAMP_INTERVAL_TICKS = 600
local NOTIFY_THRESHOLD = 0.0005

local SCIENCE_TIER_CAPS = {
  { tech = "logistic-science-pack", cap = 0.25 },
  { tech = "military-science-pack", cap = 0.35 },
  { tech = "chemical-science-pack", cap = 0.45 },
  { tech = "space-science-pack", cap = 0.50 },
  { tech = "production-science-pack", cap = 0.55 },
  { tech = "utility-science-pack", cap = 0.55 },
  { tech = "metallurgic-science-pack" },
  { tech = "electromagnetic-science-pack" },
  { tech = "agricultural-science-pack" },
  { tech = "cryogenic-science-pack" }
}

local PLANETARY_PACK_BONUS = 0.025

local function get_setting(name)
  return settings.global[name].value
end

local function apply_map_settings()
  local ms = game.map_settings
  local pollution_mult = get_setting("cse-pollution-multiplier")
  local destroy_mult = get_setting("cse-destroy-multiplier")
  local expansion_mult = get_setting("cse-expansion-cooldown-multiplier")

  ms.enemy_evolution.time_factor = get_setting("cse-time-factor")
  ms.enemy_evolution.pollution_factor = BASE_POLLUTION_FACTOR * pollution_mult
  ms.enemy_evolution.destroy_factor = BASE_DESTROY_FACTOR * destroy_mult

  ms.pollution.enemy_attack_pollution_consumption_modifier = get_setting("cse-attack-pollution-multiplier")

  ms.unit_group.max_unit_group_size = get_setting("cse-max-group-size")

  ms.enemy_expansion.min_expansion_cooldown = math.floor(BASE_MIN_EXPANSION_COOLDOWN * expansion_mult)
  ms.enemy_expansion.max_expansion_cooldown = math.floor(BASE_MAX_EXPANSION_COOLDOWN * expansion_mult)
  ms.enemy_expansion.max_expansion_distance = math.max(
    ms.enemy_expansion.min_expansion_distance,
    get_setting("cse-max-expansion-distance")
  )
end

local function calculate_evo_cap(assumed_researched)
  local mode = get_setting("cse-scaling-mode")
  local base_cap = get_setting("cse-base-cap")
  local hard_max_cap = get_setting("cse-hard-max-cap")
  local cap = base_cap
  local next_cap
  local player_force = game.forces["player"]

  if mode == "fixed" then
    cap = hard_max_cap
  elseif player_force then
    local technologies = player_force.technologies

    if mode == "science-tiers" then
      local planetary_bonus = 0
      for _, tier in ipairs(SCIENCE_TIER_CAPS) do
        local tech = technologies[tier.tech]
        if tech and (tech.researched or tech.name == assumed_researched) then
          if tier.cap then
            cap = math.max(cap, tier.cap)
          else
            planetary_bonus = planetary_bonus + PLANETARY_PACK_BONUS
          end
        end
      end
      cap = cap + planetary_bonus
    elseif mode == "tech-ratio" then
      local total = 0
      local researched = 0

      for _, tech in pairs(technologies) do
        if tech.enabled and not tech.research_unit_count_formula then
          total = total + 1
          if tech.researched then
            researched = researched + 1
          end
        end
      end

      if total > 0 then
        local step = (hard_max_cap - base_cap) / total
        cap = base_cap + step * researched
        if researched < total and step > 0 then
          next_cap = math.min(hard_max_cap, cap + step)
        end
      end
    end
  end

  return math.min(cap, hard_max_cap), next_cap
end

local function has_earlier_milestone(tech, upcoming, visited)
  for _, prerequisite in pairs(tech.prerequisites) do
    local name = prerequisite.name
    if not prerequisite.researched and not visited[name] then
      visited[name] = true
      if upcoming[name] or has_earlier_milestone(prerequisite, upcoming, visited) then
        return true
      end
    end
  end
  return false
end

local function next_science_milestone(current_cap)
  local player_force = game.forces["player"]
  if not player_force then
    return nil
  end

  local technologies = player_force.technologies
  local upcoming = {}
  for _, tier in ipairs(SCIENCE_TIER_CAPS) do
    local tech = technologies[tier.tech]
    if tech and tech.enabled and not tech.researched then
      local cap = calculate_evo_cap(tech.name)
      if cap > current_cap then
        upcoming[tech.name] = cap
      end
    end
  end

  local milestone
  local milestone_cap
  for _, tier in ipairs(SCIENCE_TIER_CAPS) do
    local cap = upcoming[tier.tech]
    if cap and (not milestone_cap or cap < milestone_cap) then
      local tech = technologies[tier.tech]
      if not has_earlier_milestone(tech, upcoming, {}) then
        milestone = tech
        milestone_cap = cap
      end
    end
  end

  return milestone, milestone_cap
end

local function get_surface_cap(surface, base_evo_cap)
  local cap = base_evo_cap
  if surface and string.lower(surface.name) == "gleba" then
    cap = cap + get_setting("cse-gleba-cap-offset")
  end
  if cap < 0.0 then
    cap = 0.0
  elseif cap > 1.0 then
    cap = 1.0
  end
  return cap
end

local function print_setup_notice(message)
  game.print(message)
  log(message)
end

local function surface_display_name(surface)
  if surface.planet then
    return surface.planet.prototype.localised_name
  end
  return surface.localised_name or surface.name
end

local function clamp_all_surfaces(report)
  local enemy_force = game.forces["enemy"]
  if not enemy_force then
    return
  end

  if storage.evo_cap == nil then
    storage.evo_cap = calculate_evo_cap()
  end

  local base_cap = storage.evo_cap
  for _, surface in pairs(game.surfaces) do
    local surface_cap = get_surface_cap(surface, base_cap)
    local previous = enemy_force.get_evolution_factor(surface)
    if previous > surface_cap then
      enemy_force.set_evolution_factor(surface_cap, surface)
      if report then
        print_setup_notice({
          "cosy-enemies-message.setup-reduced",
          surface_display_name(surface),
          string.format("%.1f", previous * 100),
          string.format("%.1f", surface_cap * 100)
        })
      end
    elseif report and (surface.planet or surface.name == "nauvis" or previous > 0) then
      print_setup_notice({
        "cosy-enemies-message.setup-within-cap",
        surface_display_name(surface),
        string.format("%.1f", previous * 100),
        string.format("%.1f", surface_cap * 100)
      })
    end
  end
end

local function update_evo_cap(notify, report)
  local old_cap = storage.evo_cap
  local new_cap = calculate_evo_cap()
  storage.evo_cap = new_cap

  clamp_all_surfaces(report)

  if notify and old_cap ~= nil and get_setting("cse-notify-cap-change") then
    if math.abs(new_cap - old_cap) >= NOTIFY_THRESHOLD then
      game.print({
        "cosy-enemies-message.cap-changed",
        string.format("%.2f", old_cap * 100),
        string.format("%.2f", new_cap * 100)
      })
    end
  end
end

local function sync_all(notify, report)
  apply_map_settings()
  if report then
    print_setup_notice({ "cosy-enemies-message.setup" })
  end
  update_evo_cap(notify, report)
end

script.on_init(function()
  sync_all(false, game.tick > 0)
end)

script.on_configuration_changed(function(event)
  local change = event.mod_changes["cosy-enemies"]
  local upgraded = change and change.old_version and change.old_version ~= change.new_version
  sync_all(false, upgraded)
end)

script.on_event(defines.events.on_runtime_mod_setting_changed, function(event)
  if event.setting and string.sub(event.setting, 1, 4) == "cse-" then
    sync_all(true)
  end
end)

local function on_research_changed(event)
  if event.research and event.research.force and event.research.force.name == "player" then
    update_evo_cap(true)
  end
end

script.on_event(defines.events.on_research_finished, on_research_changed)
script.on_event(defines.events.on_research_reversed, on_research_changed)

script.on_nth_tick(CLAMP_INTERVAL_TICKS, function()
  clamp_all_surfaces()
end)

local function print_evo_cap(out)
  local mode = get_setting("cse-scaling-mode")
  local base_cap, next_cap = calculate_evo_cap()
  local enemy_force = game.forces["enemy"]

  out({
    "cosy-enemies-message.command-cap",
    string.format("%.1f", base_cap * 100),
    { "string-mod-setting.cse-scaling-mode-" .. mode }
  })

  if mode == "science-tiers" then
    local tech, milestone_cap = next_science_milestone(base_cap)
    if tech then
      out({
        "cosy-enemies-message.next-science",
        tech.localised_name,
        string.format("%.1f", milestone_cap * 100)
      })
    else
      out({ "cosy-enemies-message.no-milestone" })
    end
  elseif mode == "tech-ratio" then
    if next_cap then
      out({ "cosy-enemies-message.next-research", string.format("%.2f", next_cap * 100) })
    else
      out({ "cosy-enemies-message.no-milestone" })
    end
  else
    out({ "cosy-enemies-message.fixed" })
  end

  if not enemy_force then
    out({ "cosy-enemies-message.no-enemy" })
    return
  end

  local surface_names = {}
  for name in pairs(game.surfaces) do
    surface_names[#surface_names + 1] = name
  end
  table.sort(surface_names)

  for _, name in ipairs(surface_names) do
    local surface = game.surfaces[name]
    local evo = enemy_force.get_evolution_factor(surface)
    local surface_cap = get_surface_cap(surface, base_cap)
    out({
      "cosy-enemies-message.surface-cap",
      surface_display_name(surface),
      string.format("%.1f", evo * 100),
      string.format("%.1f", surface_cap * 100)
    })
  end
end

commands.add_command("evo-cap", { "cosy-enemies-message.command-help" }, function(command)
  if not command.player_index then
    print_evo_cap(rcon.print)
    return
  end

  local player = game.get_player(command.player_index)
  if player then
    print_evo_cap(player.print)
  end
end)
