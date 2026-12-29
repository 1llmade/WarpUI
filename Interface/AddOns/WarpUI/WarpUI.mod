<?xml version='1.0' encoding='UTF-8'?>
<ModuleFile>
  <UiMod name="WarpUI" version="0.24.0" date="12/29/2026" autoenabled="true">
    <Author name="WarpUI" />
    <Description text="Modular HUD and profile manager. Type /warp to open." />
    <VersionSettings gameVersion="1.4.0" windowsVersion="1.0" savedVariablesVersion="1.0" />
    <Dependencies>
      <Dependency name="EASystem_Utils" />
      <Dependency name="EASystem_LayoutEditor" />
      <Dependency name="EA_ChatWindow" />
      <Dependency name="EASystem_TargetInfo" />
      <Dependency name="EASystem_EventText" optional="true" />
      <Dependency name="ror_PacketHandling" optional="true" />
    </Dependencies>
    <Files>
      <File name="Fonts.xml" />
      <File name="WarpUI.xml" />
      <File name="Extra.xml" />
      <File name="Core.lua" />
      <File name="Media.lua" />
      <File name="Lists.lua" />
      <File name="TipLabels.lua" />
      <File name="SkinList.lua" />
      <File name="Modules/Rules.lua" />
      <File name="Modules/Classic.lua" />
      <File name="Modules/Frames.lua" />
      <File name="Modules/Names.lua" />
      <File name="Modules/Utility.lua" />
      <File name="Modules/Shell.lua" />
      <File name="Modules/Feed.lua" />
      <File name="Modules/Chat.lua" />
      <File name="Modules/Team.lua" />
      <File name="Modules/Link.lua" />
      <File name="Modules/Power.lua" />
      <File name="Modules/Scenario.lua" />
      <File name="Modules/Match.lua" />
      <File name="Modules/Book.lua" />
      <File name="Modules/Sheet.lua" />
      <File name="Modules/Effects.lua" />
      <File name="Modules/Actions.lua" />
      <File name="Modules/Queue.lua" />
      <File name="Modules/Realm.lua" />
      <File name="Modules/Slots.lua" />
      <File name="Modules/Bags.lua" />
      <File name="Modules/Hover.lua" />
      <File name="Modules/Tweaks.lua" />
      <File name="Modules/Quests.lua" />
      <File name="Modules/Notifications.lua" />
      <File name="Modules/Clicks.lua" />
      <File name="Modules/Recap.lua" />
      <File name="Modules/Loot.lua" />
      <File name="Modules/Front.lua" />
      <File name="Modules/Quick.lua" />
      <File name="Modules/Hits.lua" />
      <File name="Modules/Control.lua" />
      <File name="Modules/Skin.lua" />
      <File name="Modules/Setup.lua" />
      <File name="Modules/Keys.lua" />
      <File name="Modules/Edit.lua" />
      <File name="Options.lua" />
    </Files>
    <OnInitialize>
      <CallFunction name="WarpUI.Initialize" />
    </OnInitialize>
    <OnUpdate>
      <CallFunction name="WarpUI.Update" />
    </OnUpdate>
    <OnShutdown>
      <CallFunction name="WarpUI.Shutdown" />
    </OnShutdown>
    <SavedVariables>
      <SavedVariable name="WarpUISettings" global="false" />
      <SavedVariable name="WarpUIShared" global="true" />
    </SavedVariables>
  </UiMod>
</ModuleFile>