local Assert = require("tests.helpers.assert")
local Wow = require("tests.helpers.wow")
local SliderPanel = require("RaidGroupWrap.EditMode.SliderPanel")

local function setup(perLine, flipFill)
  local W = Wow.Install()
  local db = { perLine = perLine or 8, flipFill = flipFill or false }
  local changes = { count = 0 }
  local panel = SliderPanel.Install(db, function()
    changes.count = changes.count + 1
  end)
  return W, panel, db, changes
end

local function openRaidFrameSettings(W)
  W.dialog.attachedToSystem = W.container
  W.callHooked(W.dialog, "UpdateSettings", W.dialog)
end

local function assertPoint(frame, index, ...)
  local expected = { ... }
  local actual = { frame:GetPoint(index) }
  for i = 1, #expected do
    Assert.equal(actual[i], expected[i], "point " .. index .. " arg " .. i)
  end
end

local function test_panel_is_parented_to_uiparent_not_the_dialog()
  local W, panel = setup()
  Assert.equal(panel:GetParent(), _G.UIParent)
  Assert.equal(panel:GetParent() ~= W.dialog and panel:GetParent() ~= W.dialog.Settings, true)
end

local function test_panel_docks_under_the_dialog()
  local W, panel = setup()
  Assert.equal(panel:GetFrameStrata(), "DIALOG")
  Assert.equal(panel:GetHeight(), 92)
  assertPoint(panel, 1, "TOPLEFT", W.dialog, "BOTTOMLEFT", 0, 4)
  assertPoint(panel, 2, "TOPRIGHT", W.dialog, "BOTTOMRIGHT", 0, 4)
  Assert.equal(panel:IsMouseEnabled(), true, "no click-through")
  Assert.equal(panel:IsShown(), false, "hidden until Edit Mode asks")
end

local function test_panel_has_translucent_dialog_border()
  local W, panel = setup()
  Assert.equal(panel.Border:GetParent(), panel)
  Assert.equal(W.state(panel.Border).template, "DialogBorderTranslucentTemplate")
end

local function test_label_and_slider_match_blizzard_slider_rows()
  local W, panel = setup()
  Assert.equal(W.state(panel.Label).template, "GameFontHighlightMedium")
  Assert.equal(W.state(panel.Label).width, 100)
  Assert.equal(W.state(panel.Label).height, 32)
  Assert.equal(W.state(panel.Label).justifyH, "LEFT")
  assertPoint(panel.Label, 1, "TOPLEFT", 20, -14)
  Assert.equal(W.state(panel.Slider).template, "MinimalSliderWithSteppersTemplate")
  Assert.equal(W.state(panel.Slider).width, 200)
  Assert.equal(W.state(panel.Slider).height, 32)
  assertPoint(panel.Slider, 1, "LEFT", panel.Label, "RIGHT", 5, 0)
end

local function test_odds_evens_row_sits_under_the_slider_row()
  local W, panel = setup()
  Assert.equal(W.state(panel.OddsEvensLabel).template, "GameFontHighlightMedium")
  Assert.equal(W.state(panel.OddsEvensLabel).width, 100)
  Assert.equal(W.state(panel.OddsEvensLabel).height, 32)
  Assert.equal(W.state(panel.OddsEvensLabel).justifyH, "LEFT")
  assertPoint(panel.OddsEvensLabel, 1, "TOPLEFT", panel.Label, "BOTTOMLEFT", 0, 0)
  Assert.equal(panel.OddsEvensCheck:GetParent(), panel)
  Assert.equal(W.state(panel.OddsEvensCheck).frameType, "CheckButton")
  Assert.equal(W.state(panel.OddsEvensCheck).template, "UICheckButtonTemplate")
  assertPoint(panel.OddsEvensCheck, 1, "LEFT", panel.OddsEvensLabel, "RIGHT", 5, 0)
end

local function test_raid_frame_settings_show_the_saved_odds_evens()
  local W, panel = setup(4, true)
  openRaidFrameSettings(W)
  Assert.equal(panel.OddsEvensLabel:GetText(), "Odds / Evens")
  Assert.equal(panel.OddsEvensCheck:GetChecked(), true)
end

local function test_horizontal_groups_also_label_odds_evens()
  local W, panel = setup()
  W.raidGroupDisplayType = _G.Enum.RaidGroupDisplayType.SeparateGroupsHorizontal
  openRaidFrameSettings(W)
  Assert.equal(panel.OddsEvensLabel:GetText(), "Odds / Evens")
end

local function test_odds_evens_click_saves_and_rewraps()
  local W, panel, db, changes = setup(7)
  panel.OddsEvensCheck:SetChecked(true)
  W.fireScript(panel.OddsEvensCheck, "OnClick")
  Assert.equal(db.flipFill, true)
  Assert.equal(changes.count, 1)
end

local function test_odds_evens_click_at_eight_per_line_saves_without_rewrapping()
  local W, panel, db, changes = setup(8)
  panel.OddsEvensCheck:SetChecked(true)
  W.fireScript(panel.OddsEvensCheck, "OnClick")
  Assert.equal(db.flipFill, true)
  Assert.equal(changes.count, 0)
end

local function test_raid_frame_settings_show_the_slider_with_saved_value()
  local W, panel = setup(3)
  openRaidFrameSettings(W)
  Assert.equal(panel:IsShown(), true)
  Assert.equal(panel.Label:GetText(), "Groups Per Row")
  local init = W.state(panel.Slider).init
  Assert.equal(init.value, 3)
  Assert.equal(init.min, 1)
  Assert.equal(init.max, 8)
  Assert.equal(init.steps, 7)
  Assert.equal(type(init.formatters[_G.MinimalSliderWithSteppersMixin.Label.Right]), "function")
end

local function test_horizontal_groups_label_the_slider_per_column()
  local W, panel = setup()
  W.raidGroupDisplayType = _G.Enum.RaidGroupDisplayType.SeparateGroupsHorizontal
  openRaidFrameSettings(W)
  Assert.equal(panel.Label:GetText(), "Groups Per Column")
end

local function test_other_edit_mode_systems_hide_the_panel()
  local W, panel = setup()
  openRaidFrameSettings(W)
  W.dialog.attachedToSystem = {}
  W.callHooked(W.dialog, "UpdateSettings", W.dialog)
  Assert.equal(panel:IsShown(), false)
end

local function test_combined_groups_hide_the_panel()
  local W, panel = setup()
  W.combinedGroups = true
  openRaidFrameSettings(W)
  Assert.equal(panel:IsShown(), false)
end

local function test_closing_the_dialog_hides_the_panel()
  local W, panel = setup()
  openRaidFrameSettings(W)
  W.fireScript(W.dialog, "OnHide")
  Assert.equal(panel:IsShown(), false)
end

local function test_slider_change_saves_rounded_value_and_rewraps()
  local W, panel, db, changes = setup(8)
  W.fireCallback(panel.Slider, _G.MinimalSliderWithSteppersMixin.Event.OnValueChanged, 3.6)
  Assert.equal(db.perLine, 4)
  Assert.equal(changes.count, 1)
end

local function test_unchanged_slider_value_does_nothing()
  local W, panel, db, changes = setup(4)
  W.fireCallback(panel.Slider, _G.MinimalSliderWithSteppersMixin.Event.OnValueChanged, 4.2)
  Assert.equal(db.perLine, 4)
  Assert.equal(changes.count, 0)
end

local function test_slider_is_enabled_when_opened_out_of_combat()
  local W, panel = setup()
  openRaidFrameSettings(W)
  Assert.equal(panel.Slider:IsEnabled(), true)
end

local function test_slider_is_disabled_when_opened_in_combat()
  local W, panel = setup()
  W.inCombat = true
  openRaidFrameSettings(W)
  Assert.equal(panel.Slider:IsEnabled(), false)
  Assert.equal(panel.OddsEvensCheck:IsEnabled(), false)
end

local function test_combat_start_disables_the_open_slider_and_combat_end_enables_it()
  local W, panel = setup()
  openRaidFrameSettings(W)
  W.fireEvent(panel, "PLAYER_REGEN_DISABLED")
  Assert.equal(panel.Slider:IsEnabled(), false)
  Assert.equal(panel.OddsEvensCheck:IsEnabled(), false)
  W.fireEvent(panel, "PLAYER_REGEN_ENABLED")
  Assert.equal(panel.Slider:IsEnabled(), true)
  Assert.equal(panel.OddsEvensCheck:IsEnabled(), true)
end

local WHITE = { 1, 1, 1 }
local GREY = { 0.5, 0.5, 0.5 }

-- Assert.equal compares tables by identity, so lists are compared item by item.
local function assertList(actual, expected, label)
  Assert.equal(type(actual), "table", label)
  for i = 1, #expected do
    Assert.equal(actual[i], expected[i], label .. " " .. i)
  end
end

local function assertLabelColors(W, panel, expected)
  assertList(W.state(panel.Label).textColor, expected, "slider label")
  assertList(W.state(panel.OddsEvensLabel).textColor, expected, "odds / evens label")
end

local function test_odds_evens_label_is_part_of_the_checkbox_click_area()
  local W, panel = setup()
  assertList(W.state(panel.OddsEvensCheck).hitRectInsets, { -105, 0, 0, 0 }, "hit rect")
end

local function test_labels_are_white_when_opened_out_of_combat()
  local W, panel = setup()
  openRaidFrameSettings(W)
  assertLabelColors(W, panel, WHITE)
end

local function test_labels_are_grey_when_opened_in_combat()
  local W, panel = setup()
  W.inCombat = true
  openRaidFrameSettings(W)
  assertLabelColors(W, panel, GREY)
end

local function test_combat_start_greys_the_labels_and_combat_end_whitens_them()
  local W, panel = setup()
  openRaidFrameSettings(W)
  W.fireEvent(panel, "PLAYER_REGEN_DISABLED")
  assertLabelColors(W, panel, GREY)
  W.fireEvent(panel, "PLAYER_REGEN_ENABLED")
  assertLabelColors(W, panel, WHITE)
end

local function test_panel_listens_for_combat_only_while_shown()
  local W, panel = setup()
  Assert.equal(panel:IsEventRegistered("PLAYER_REGEN_DISABLED"), false, "idle before Edit Mode")
  openRaidFrameSettings(W)
  Assert.equal(panel:IsEventRegistered("PLAYER_REGEN_DISABLED"), true)
  Assert.equal(panel:IsEventRegistered("PLAYER_REGEN_ENABLED"), true)
  W.fireScript(W.dialog, "OnHide")
  Assert.equal(panel:IsEventRegistered("PLAYER_REGEN_DISABLED"), false)
  Assert.equal(panel:IsEventRegistered("PLAYER_REGEN_ENABLED"), false)
end

local function test_panel_only_hooks_the_dialog()
  local W = Wow.Install()
  local dialogBefore = W.snapshot(W.dialog)
  local settingsBefore = W.snapshot(W.dialog.Settings)
  SliderPanel.Install({ perLine = 8 }, function() end)
  openRaidFrameSettings(W)
  W.fireScript(W.dialog, "OnHide")
  W.dialog.attachedToSystem = nil
  Assert.equal(W.changedKeys(W.dialog, dialogBefore), "")
  Assert.equal(W.changedKeys(W.dialog.Settings, settingsBefore), "")
  Assert.equal(#W.secureHooks[W.dialog].UpdateSettings, 1)
  Assert.equal(W.state(W.dialog).scripts.OnHide, nil, "HookScript, not SetScript")
  Assert.equal(#W.state(W.dialog).hooks.OnHide, 1)
  Assert.equal(#W.forbiddenCalls, 0, table.concat(W.forbiddenCalls, ","))
end

return function()
  test_panel_is_parented_to_uiparent_not_the_dialog()
  test_panel_docks_under_the_dialog()
  test_panel_has_translucent_dialog_border()
  test_label_and_slider_match_blizzard_slider_rows()
  test_odds_evens_row_sits_under_the_slider_row()
  test_raid_frame_settings_show_the_saved_odds_evens()
  test_horizontal_groups_also_label_odds_evens()
  test_odds_evens_click_saves_and_rewraps()
  test_odds_evens_click_at_eight_per_line_saves_without_rewrapping()
  test_raid_frame_settings_show_the_slider_with_saved_value()
  test_horizontal_groups_label_the_slider_per_column()
  test_other_edit_mode_systems_hide_the_panel()
  test_combined_groups_hide_the_panel()
  test_closing_the_dialog_hides_the_panel()
  test_slider_change_saves_rounded_value_and_rewraps()
  test_unchanged_slider_value_does_nothing()
  test_slider_is_enabled_when_opened_out_of_combat()
  test_slider_is_disabled_when_opened_in_combat()
  test_combat_start_disables_the_open_slider_and_combat_end_enables_it()
  test_odds_evens_label_is_part_of_the_checkbox_click_area()
  test_labels_are_white_when_opened_out_of_combat()
  test_labels_are_grey_when_opened_in_combat()
  test_combat_start_greys_the_labels_and_combat_end_whitens_them()
  test_panel_listens_for_combat_only_while_shown()
  test_panel_only_hooks_the_dialog()
end
