local TIER_RANK = {
  small = 1,
  medium = 2,
  big = 3,
  behemoth = 4
}

local NAUVIS_UNIT_TIERS = {
  ["small-biter"] = 1,
  ["small-spitter"] = 1,
  ["medium-biter"] = 2,
  ["medium-spitter"] = 2,
  ["big-biter"] = 3,
  ["big-spitter"] = 3,
  ["behemoth-biter"] = 4,
  ["behemoth-spitter"] = 4
}

local function get_gleba_unit_tier(unit_name)
  if not string.find(unit_name, "pentapod", 1, true) then
    return nil
  end
  if string.sub(unit_name, 1, 6) == "small-" then
    return 1
  elseif string.sub(unit_name, 1, 7) == "medium-" then
    return 2
  elseif string.sub(unit_name, 1, 4) == "big-" then
    return 3
  end
  return nil
end

local max_nauvis_tier = TIER_RANK[settings.startup["cse-max-enemy-tier"].value] or 3
local max_gleba_tier = TIER_RANK[settings.startup["cse-max-gleba-tier"].value] or 2
local miniboss_mode = settings.startup["cse-behemoth-miniboss-mode"].value
local behemoth_weight = settings.startup["cse-behemoth-spawn-weight"].value
local behemoth_hp_mult = settings.startup["cse-behemoth-health-multiplier"].value

local function make_behemoth_miniboss_curve(weight)
  return {
    { 0.54, 0.0 },
    { 0.65, weight },
    { 1.0, math.min(0.5, weight * 1.5) }
  }
end

local function keep_highest_tier_spawnable(entries)
  local fallbacks = {}
  local best_tier = 0
  local latest_cutoff = 0

  for _, entry in ipairs(entries) do
    local points = entry[2] or entry.spawn_points
    local last_point = points[#points]
    if (last_point[2] or last_point.weight) > 0 then
      return
    end

    local name = entry[1] or entry.unit
    local tier = NAUVIS_UNIT_TIERS[name] or get_gleba_unit_tier(name)
    if tier then
      for i = #points - 1, 1, -1 do
        local weight = points[i][2] or points[i].weight
        if weight > 0 then
          local cutoff = points[i + 1][1] or points[i + 1].evolution_factor
          if tier > best_tier or (tier == best_tier and cutoff > latest_cutoff) then
            fallbacks = {}
            best_tier = tier
            latest_cutoff = cutoff
          end
          if tier == best_tier and cutoff == latest_cutoff then
            fallbacks[#fallbacks + 1] = { points = points, start_index = i + 1, weight = weight }
          end
          break
        end
      end
    end
  end

  -- Keep a small relative weight after the last allowed tier would fade out.
  -- Tied units retain the proportions they had immediately before that fade.
  for _, fallback in ipairs(fallbacks) do
    for i = fallback.start_index, #fallback.points do
      local point = fallback.points[i]
      if point[2] ~= nil then
        point[2] = fallback.weight * 0.001
      else
        point.weight = fallback.weight * 0.001
      end
    end
  end
end

if data.raw["unit-spawner"] then
  for _, spawner in pairs(data.raw["unit-spawner"]) do
    if spawner.result_units then
      local filtered = {}
      for _, entry in ipairs(spawner.result_units) do
        local unit_name = entry[1] or entry.unit
        local nauvis_tier = unit_name and NAUVIS_UNIT_TIERS[unit_name] or nil
        local gleba_tier = unit_name and get_gleba_unit_tier(unit_name) or nil

        local allowed = true
        if nauvis_tier and nauvis_tier > max_nauvis_tier then
          allowed = false
        elseif gleba_tier and gleba_tier > max_gleba_tier then
          allowed = false
        end

        if allowed then
          if miniboss_mode and nauvis_tier == 4 then
            filtered[#filtered + 1] = { unit_name, make_behemoth_miniboss_curve(behemoth_weight) }
          else
            filtered[#filtered + 1] = table.deepcopy(entry)
          end
        end
      end

      if #filtered > 0 then
        if #filtered < #spawner.result_units then
          keep_highest_tier_spawnable(filtered)
        end
        spawner.result_units = filtered
      end
    end
  end
end

if miniboss_mode and max_nauvis_tier >= 4 and data.raw["unit"] then
  local behemoth_units = { "behemoth-biter", "behemoth-spitter" }
  for _, unit_name in ipairs(behemoth_units) do
    local unit = data.raw["unit"][unit_name]
    if unit and unit.max_health then
      unit.max_health = math.max(1, math.floor(unit.max_health * behemoth_hp_mult))
    end
  end
end
