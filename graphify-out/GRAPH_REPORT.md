# Graph Report - projectDoom  (2026-12-03)

## Corpus Check
- 211 files · ~85,144 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 5 file(s) not represented in the graph (top: .toml 4, (none) 1)

## Summary
- 753 nodes · 1115 edges · 66 communities (28 shown, 38 thin omitted)
- Extraction: 92% EXTRACTED · 8% INFERRED · 0% AMBIGUOUS · INFERRED: 94 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Community Hubs (Navigation)
- Community 0
- Community 1
- Community 2
- Community 3
- Community 4
- Community 5
- Community 6
- Community 7
- Community 8
- Community 9
- Community 11
- Community 12
- Community 13
- Community 14
- Community 15
- Community 16
- Community 17
- Community 18
- Community 20
- Community 22
- Community 23
- Community 24
- Community 25
- Community 27
- Community 28
- Community 29
- Community 31
- Community 32
- Community 34
- Community 36
- Community 38
- Community 39
- Community 40
- Community 42

## God Nodes (most connected - your core abstractions)
1. `Icon:modifyTheme()` - 13 edges
2. `Icon.new()` - 12 edges
3. `Helper.absoluteToScale()` - 10 edges
4. `change()` - 9 edges
5. `doCleanup()` - 9 edges
6. `processSchema()` - 8 edges
7. `Themes.modify()` - 7 edges
8. `Icon.getIconByUID()` - 7 edges
9. `unpackType()` - 6 edges
10. `Themes.apply()` - 6 edges

## Surprising Connections (you probably didn't know these)
- `Icon.new()` --calls--> `Signal.new()`  [INFERRED]
  src/ReplicatedStorage/Packages/Icon/init.luau → src/ReplicatedStorage/Packages/Icon/Packages/GoodSignal.luau
- `QuickNet:register()` --calls--> `getSchema()`  [INFERRED]
  src/ReplicatedStorage/NetWorking/QuickNet/init.luau → src/ReplicatedStorage/NetWorking/QuickNet/Parser.luau
- `onDragStart()` --calls--> `Helper.absoluteToScale()`  [INFERRED]
  src/ReplicatedStorage/Packages/Drag/Behaviors/Default.luau → src/ReplicatedStorage/Packages/Drag/Helper.luau
- `onDragMove()` --calls--> `Helper.absoluteToScale()`  [INFERRED]
  src/ReplicatedStorage/Packages/Drag/Behaviors/Default.luau → src/ReplicatedStorage/Packages/Drag/Helper.luau
- `onDragEnd()` --calls--> `Helper.absoluteToScale()`  [INFERRED]
  src/ReplicatedStorage/Packages/Drag/Behaviors/Default.luau → src/ReplicatedStorage/Packages/Drag/Helper.luau

## Import Cycles
- None detected.

## Communities (66 total, 38 thin omitted)

### Community 0 - "Community 0"
Cohesion: 0.06
Nodes (22): CharacterController.init(), CharacterController:_step(), RocketManager.new(), replicaChanged(), setTimer(), setUI(), EasyTimer.new(), Trove.AttachToInstance() (+14 more)

### Community 1 - "Community 1"
Cohesion: 0.06
Nodes (15): MovementHandler.accelerate(), MovementHandler.decelerate(), MovementHandler.step(), StateManager.determineMovementState(), StateManager.onJump(), StateManager.setSurface(), StateManager.stamina(), StateManager.step() (+7 more)

### Community 2 - "Community 2"
Cohesion: 0.07
Nodes (31): getCaptionPosition(), setCaptionEnabled(), updateHotkey(), updatePosition(), checkInset(), getTweenInfo(), updateChildSize(), updateMaxIcons() (+23 more)

### Community 3 - "Community 3"
Cohesion: 0.08
Nodes (20): DataServiceServer.asyncGetProfile(), DataServiceServer._getDataPrefix(), DataServiceServer._getProfileKey(), DataServiceServer:init(), DataServiceServer._initPlayer(), DataServiceServer:_playerAdded(), DataServiceServer._playerRemoving(), DataServiceServer.resetData() (+12 more)

### Community 5 - "Community 5"
Cohesion: 0.07
Nodes (6): Icon:bindToggleItem(), Icon:bindToggleKey(), Icon:setCaption(), Icon:setCaptionHint(), Icon:unbindToggleItem(), Icon:_updateSelectionInstances()

### Community 7 - "Community 7"
Cohesion: 0.10
Nodes (17): acquireRunnerThreadAndCallEventHandler(), Connection.new(), runEventHandlerInFreeThread(), Signal:Connect(), Signal.new(), Signal:Once(), Signal:Wait(), getPromiseReference() (+9 more)

### Community 8 - "Community 8"
Cohesion: 0.09
Nodes (4): GetInternalReplica(), RemoteSignalHandle(), DestroyReplica(), Replica:Destroy()

### Community 9 - "Community 9"
Cohesion: 0.10
Nodes (15): getTweenDuration(), getTweenRatio(), lerpType(), packType(), class._evaluate(), springCoefficients(), class._evaluate(), Oklab.fromLinear() (+7 more)

### Community 11 - "Community 11"
Cohesion: 0.13
Nodes (14): arrayDynamic(), arrayStatic(), checkSameTypes(), dict(), dictDynamic(), dictStatic(), getDictId(), getSchema() (+6 more)

### Community 12 - "Community 12"
Cohesion: 0.15
Nodes (14): onDragEnd(), onDragMove(), onDragStart(), onDragEnd(), onDragMove(), onDragStart(), getProgress(), onDragEnd() (+6 more)

### Community 13 - "Community 13"
Cohesion: 0.14
Nodes (4): class.get(), class.get(), class:get(), never()

### Community 14 - "Community 14"
Cohesion: 0.13
Nodes (12): NetworkerClient.destroy(), NetworkerClient.new(), NetworkerServer.addClientAccess(), NetworkerServer.destroy(), NetworkerServer.fire(), NetworkerServer.fireAll(), NetworkerServer.fireAllExcept(), NetworkerServer.fireRecipients() (+4 more)

### Community 15 - "Community 15"
Cohesion: 0.12
Nodes (8): AcquireRunnerThreadAndCallEventHandler(), Profile:EndSession(), Profile:IsActive(), Profile:MessageHandler(), ProfileStore:VersionQuery(), ProfileVersionQuery.New(), RunEventHandlerInFreeThread(), RunEventHandlerInFreeThread()

### Community 16 - "Community 16"
Cohesion: 0.21
Nodes (11): doCleanup(), legacyCleanup(), poisonScope(), Computed(), For(), ForKeys(), SubObject(), ForPairs() (+3 more)

### Community 17 - "Community 17"
Cohesion: 0.14
Nodes (10): class.addVelocity(), class.setPosition(), class.setVelocity(), class.pause(), class.unpause(), class.zero(), unpackType(), change() (+2 more)

### Community 18 - "Community 18"
Cohesion: 0.15
Nodes (12): DataServiceServer.waitForData(), NetworkerClient.getServerChangedSignal(), acquireRunnerThreadAndCallEventHandler(), runEventHandlerInFreeThread(), Signal:Connect(), Signal:ConnectOnce(), Signal:Destroy(), Signal:DisconnectAll() (+4 more)

### Community 20 - "Community 20"
Cohesion: 0.16
Nodes (6): applyInstanceProps(), bindProperty(), setProperty(), Hydrate(), New(), xtypeof()

### Community 22 - "Community 22"
Cohesion: 0.19
Nodes (7): Overflow.getAvailableIcons(), Overflow.getWidth(), Overflow.start(), Overflow.updateAvailableIcons(), Utility.copyTable(), Utility.createStagger(), Utility.round()

### Community 23 - "Community 23"
Cohesion: 0.20
Nodes (11): Themes.modify(), Icon:deselect(), Icon.new(), Icon:oneClick(), Icon:setOrder(), Icon:setState(), Icon:setTheme(), Icon:_setToggleItemsVisible() (+3 more)

### Community 24 - "Community 24"
Cohesion: 0.20
Nodes (3): castToGraph(), evaluate(), Observer()

### Community 25 - "Community 25"
Cohesion: 0.20
Nodes (10): Icon:modifyTheme(), Icon:setCornerRadius(), Icon:setImage(), Icon:setImageRatio(), Icon:setImageScale(), Icon:setLabel(), Icon:setTextColor(), Icon:setTextFont() (+2 more)

### Community 27 - "Community 27"
Cohesion: 0.25
Nodes (8): Icon:clipOutside(), Icon:getCollective(), Icon:getDropdown(), Icon:getInstanceOrCollective(), Icon:refresh(), Icon:refreshAppearance(), Icon:setBehaviour(), Icon:setDropdown()

### Community 28 - "Community 28"
Cohesion: 0.25
Nodes (8): Icon.getIcon(), Icon.getIconByUID(), Icon:joinDropdown(), Icon:joinMenu(), Icon:modifyChildTheme(), Icon:setEnabled(), Icon:updateParent(), Utility.joinFeature()

### Community 31 - "Community 31"
Cohesion: 0.60
Nodes (4): InputHandler.init(), createInputObjects(), Input.newContext(), Input.newInput()

### Community 32 - "Community 32"
Cohesion: 0.40
Nodes (6): Icon:addToJanitor(), Icon:convertLabelToNumberSpinner(), Icon:debounce(), Icon:getInstance(), Icon:lock(), Icon:unlock()

### Community 34 - "Community 34"
Cohesion: 0.40
Nodes (5): Icon:bindEvent(), Icon:freezeMenu(), Icon:select(), Icon:setFixedMenu(), Icon:setMenu()

### Community 39 - "Community 39"
Cohesion: 0.83
Nodes (3): VERSION.getAppVersion(), VERSION.getLatestVersion(), VERSION.isUpToDate()

### Community 42 - "Community 42"
Cohesion: 0.67
Nodes (3): Icon:clearNotices(), Icon:destroy(), Icon:leave()

## Knowledge Gaps
- **38 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `getSchema()` connect `Community 11` to `Community 4`?**
  _High betweenness centrality (0.158) - this node is a cross-community bridge._
- **Are the 4 inferred relationships involving `Icon.new()` (e.g. with `Signal.new()` and `Janitor.new()`) actually correct?**
  _`Icon.new()` has 4 INFERRED edges - model-reasoned connections that need verification._
- **Should `Community 0` be split into smaller, more focused modules?**
  _Cohesion score 0.06382978723404255 - nodes in this community are weakly interconnected._
- **Why does `QuickNet:register()` connect `Community 4` to `Community 11`?**
  _High betweenness centrality (0.158) - this node is a cross-community bridge._
- **Should `Community 1` be split into smaller, more focused modules?**
  _Cohesion score 0.05555555555555555 - nodes in this community are weakly interconnected._
- **Why does `Icon.new()` connect `Community 23` to `Community 32`, `Community 5`, `Community 7`, `Community 42`, `Community 27`, `Community 28`?**
  _High betweenness centrality (0.028) - this node is a cross-community bridge._
- **Should `Community 2` be split into smaller, more focused modules?**
  _Cohesion score 0.06976744186046512 - nodes in this community are weakly interconnected._