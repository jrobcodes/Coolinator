---@class addonTableCoolinator
local addonTable = select(2, ...)

local LSM = LibStub("LibSharedMedia-3.0")

-- Sentinel stored on a widget's border asset to indicate that the widget wants
-- to inherit whatever the global border-textures tab specifies. Existing
-- designs (imported before this feature existed) will have real asset names
-- and are treated as per-widget overrides.
addonTable.Core.GLOBAL_BORDER_TEXTURE_SENTINEL = ""

local FALLBACK = "Cooli: 1px"

local function ResolveAsset(assetKey, globalKey)
  if assetKey == nil or assetKey == addonTable.Core.GLOBAL_BORDER_TEXTURE_SENTINEL then
    assetKey = globalKey
  end
  return LSM:Fetch("ninesliceborder", assetKey, true) or LSM:Fetch("ninesliceborder", globalKey) or LSM:Fetch("ninesliceborder", FALLBACK)
end

-- Returns the resolved LSM ninesliceborder table for a bar's border, applying
-- the global default when the widget has none set (or explicitly opts in via
-- the "Use global default" dropdown entry).
function addonTable.Core.GetBorderAsset(details)
  local globalKey = addonTable.Config.Get(addonTable.Config.Options.BORDER_TEXTURE_DEFAULT)
  return ResolveAsset(details.border and details.border.asset, globalKey)
end

-- True when the widget's stored asset key opts into the global default.
function addonTable.Core.IsUsingGlobalBorder(assetKey)
  return assetKey == nil or assetKey == addonTable.Core.GLOBAL_BORDER_TEXTURE_SENTINEL
end

-- Walks a design tree and rewrites every bar widget's border asset to the
-- global sentinel, so all bars pick up the global default.
local function ApplyToLayout(node)
  if type(node) ~= "table" then
    return
  end
  if node.kind == "bar" then
    if node.border then
      node.border.asset = addonTable.Core.GLOBAL_BORDER_TEXTURE_SENTINEL
    end
  end
  if type(node.entries) == "table" then
    for _, child in ipairs(node.entries) do
      ApplyToLayout(child)
    end
  end
end

-- Applies the global border-texture default to every bar in every design of
-- every profile. Used by the "Apply to all existing bars" action on the
-- Borders tab.
function addonTable.Core.ApplyGlobalBorderTexturesEverywhere()
  if not COOLINATOR_CONFIG or not COOLINATOR_CONFIG.Profiles then
    return
  end
  for _, profile in pairs(COOLINATOR_CONFIG.Profiles) do
    local designs = profile[addonTable.Config.Options.DESIGNS]
    if type(designs) == "table" then
      for _, specDesigns in pairs(designs) do
        if type(specDesigns) == "table" then
          for _, design in pairs(specDesigns) do
            ApplyToLayout(design)
          end
        end
      end
    end
  end
  addonTable.CallbackRegistry:TriggerEvent("RefreshStateChange", {[addonTable.Constants.RefreshReason.Design] = true})
end
