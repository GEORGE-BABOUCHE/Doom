# Character rig
- Players spawn with the default R15 avatar (the Rojo `StarterCharacter` was removed: Rojo cannot set Motor6D Part0/Part1, limbs vanished). Never re-add a Rojo-defined rig.
- Doom is `ch:ScaleTo(Config.Doom.Scale)` (2) and painted purple. Soldiers keep their avatar. AI soldiers and the dummy Doom come from `Players:CreateHumanoidModelFromDescription`.
- Rotating a walking humanoid: setting `root.CFrame`/`PivotTo` does not stick; use an `AlignOrientation` (see `DoomController` laser turn). Under `PlatformStand` (flight) setting CFrame does work.
