# Ghast Bot (Fabric, Minecraft Java 1.21.11)

Client-side mod. Press **G** (rebind in Controls > "Ghast Bot") to toggle.

When on, it:
1. looks for a ghast within 64 blocks
2. flies to it and hits it with a sword from your hotbar
3. flies over the dropped ghast tears / gunpowder to pick them up
4. sends `/ec`
5. shift-clicks all ghast tears and gunpowder into the chest, then closes it

It turns itself off if your health drops to 4 hearts, you have no sword, you can't fly,
the chest doesn't open, or the chest is full.

## Easiest way (Windows)
1. Extract this zip (do not run it from inside the zip)
2. Open the Minecraft Launcher once and press Play on any version, then close it
3. Double-click **INSTALL.bat**. It installs Java 21 (if needed), builds the mod, installs Fabric and Fabric API, and copies the mod into your mods folder
4. Start the "fabric-loader-1.21.11" profile and press **G** in game

If Windows shows "Windows protected your PC", click **More info** then **Run anyway**.

## Manual way
## Requirements
- You must be allowed to fly (creative mode, or a server that gives you /fly)
- A sword in your hotbar
- A server where `/ec` opens your ender chest

## Build
1. Install JDK 21
2. In this folder run:
   - Windows: `gradlew.bat build`
   - Mac/Linux: `./gradlew build`
3. The mod jar is `build/libs/ghastbot-1.0.0.jar` (not the `-sources` one)

## Install
Put these in your `.minecraft/mods` folder (Minecraft 1.21.11 with Fabric Loader):
- `ghastbot-1.0.0.jar`
- Fabric API for 1.21.11 (https://modrinth.com/mod/fabric-api)

## Tweak
All settings (range, speed, command, health cutoff...) are constants at the top of
`src/client/java/com/ghastbot/client/GhastBotClient.java`.

## Safety (read this before using it on a farm)
Built in:
- Turns itself off at 6 hearts (hearts + absorption). Set `PANIC_COMMAND` (e.g. "spawn") to also run a command then.
- Punches incoming ghast fireballs back instead of taking the hit.
- Hovers above dropped items so your feet never touch magma blocks.
- Turns off if you end up in lava or lose the ability to fly. Never hover over lava yourself.

Do these yourself (the mod can't):
- Drink **Fire Resistance** (it also stops magma block damage and fireball fire)
- Hold a **Totem of Undying** in your offhand
- Wear armor with **Blast Protection** (fireball explosions) and **Fire Protection**, and keep golden apples handy
- Test it first with a single ghast before leaving it running
