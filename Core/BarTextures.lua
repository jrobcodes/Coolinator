---@class addonTableCoolinator
local addonTable = select(2, ...)

local LSM = LibStub("LibSharedMedia-3.0")

-- Sentinel stored on a widget's foreground/background asset to indicate that
-- the widget wants to inherit whatever the global bar-textures tab specifies.
-- Existing designs (imported before this feature existed) will have real asset
-- names and are treated as per-widget overrides.
addonTable.Core.GLOBAL_BAR_TEXTURE_SENTINEL = ""

local FALLBACK = "Cooli: Solid White"

local function ResolveAsset(assetKey, globalKey)
  if assetKey == nil or assetKey == addonTable.Core.GLOBAL_BAR_TEXTURE_SENTINEL then
    assetKey = globalKey
  end
  return LSM:Fetch("statusbar", assetKey, true) or LSM:Fetch("statusbar", globalKey) or LSM:Fetch("statusbar", FALLBACK)
end

-- Returns the resolved LSM file path for a bar's foreground texture, applying
-- the global default when the widget has none set (or explicitly opts in via
-- the "Use global default" dropdown entry).
function addonTable.Core.GetForegroundAsset(details)
  local globalKey = addonTable.Config.Get(addonTable.Config.Options.BAR_TEXTURE_FOREGROUND_DEFAULT)
  return ResolveAsset(details.foreground and details.foreground.asset, globalKey)
end

-- Same for background texture.
function addonTable.Core.GetBackgroundAsset(details)
  local globalKey = addonTable.Config.Get(addonTable.Config.Options.BAR_TEXTURE_BACKGROUND_DEFAULT)
  return ResolveAsset(details.background and details.background.asset, globalKey)
end

-- True when the widget's stored asset key opts into the global default.
function addonTable.Core.IsUsingGlobalTexture(assetKey)
  return assetKey == nil or assetKey == addonTable.Core.GLOBAL_BAR_TEXTURE_SENTINEL
end

-- Walks a design tree and rewrites every bar widget's foreground/background
-- asset to the global sentinel, so all bars pick up the global default.
local function ApplyToLayout(node)
  if type(node) ~= "table" then
    return
  end
  if node.kind == "bar" then
    if node.foreground then
      node.foreground.asset = addonTable.Core.GLOBAL_BAR_TEXTURE_SENTINEL
    end
    if node.background then
      node.background.asset = addonTable.Core.GLOBAL_BAR_TEXTURE_SENTINEL
    end
  end
  if type(node.entries) == "table" then
    for _, child in ipairs(node.entries) do
      ApplyToLayout(child)
    end
  end
end

-- Applies the global bar-texture default to every bar in every design of every
-- profile. Used by the "Apply to all existing bars" action on the Bar Textures
-- tab.
function addonTable.Core.ApplyGlobalBarTexturesEverywhere()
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
